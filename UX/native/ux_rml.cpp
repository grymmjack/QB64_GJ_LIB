// ux_rml.cpp - QB64_GJ_LIB/UX's C++ side: RmlUi drawn into QB64-PE 32-bit images.
//
//   render interface  triangles -> a premultiplied ARGB buffer per form (software), copied
//                     out as straight alpha in QB64's pixel layout; a frame whose draw
//                     commands match the last one is not redrawn (idle forms cost nothing)
//   system interface  time, log, cursor, clipboard (through the BASIC side)
//   font engine       glyph atlases the BASIC side renders with QB64-PE's own fonts, so
//                     there is no second FreeType and any QB64 font works
//   images            files through stb_image; other sources ("scheme:NAME") are requests
//                     the BASIC side answers
//   input             QB64 mouse state and _KEYHIT values -> RmlUi
#include "ux_rml.h"
#include "ux_link.h"
#include <filesystem>
#include <fstream>
#include <sstream>

#include <RmlUi/Core.h>
#include <RmlUi/Core/CallbackTexture.h>
#include <RmlUi/Core/Elements/ElementFormControlInput.h>
#include <RmlUi/Core/Elements/ElementFormControlTextArea.h>
#include <RmlUi/Core/Elements/ElementFormControlSelect.h>
#include <RmlUi/Core/FontEngineInterface.h>
#include <RmlUi/Core/MeshUtilities.h>
#include <RmlUi/Core/StringUtilities.h>

#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstring>
#include <deque>
#include <memory>
#include <string>
#include <climits>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#define STB_IMAGE_STATIC
#define STB_IMAGE_IMPLEMENTATION
#define STBI_ONLY_PNG
#define STBI_ONLY_JPEG
#define STBI_ONLY_BMP
#define STBI_ONLY_GIF
#define STBI_ONLY_TGA
#include "stb_image.h"

#include "ux_rml_internal.h"

namespace ux {

// ======================================================================== shared state
std::deque<std::string> log_lines;
std::string last_error, clip_in, clip_out, cursor_name;
double fixed_time = -1;
std::chrono::steady_clock::time_point t0 = std::chrono::steady_clock::now();
std::vector<Request> requests;
bool fonts_changed = false, images_changed = false;

void log(const std::string& s) {
    log_lines.push_back(s);
    if (log_lines.size() > 200) log_lines.pop_front();
}
// a string handed to BASIC: a ring of buffers, because QB64 may make several calls in
// one expression (target$ + value$) before it copies any of their results
bool in_update = false;

const char* ret(const std::string& s) {
    static std::string ring[16];
    static int at = 0;
    at = (at + 1) % 16;
    ring[at] = s;
    return ring[at].c_str();
}
static std::string lower(std::string s) { for (auto& c : s) c = (char)tolower((unsigned char)c); return s; }
static std::string trim(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r\n\"'"), b = s.find_last_not_of(" \t\r\n\"'");
    return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}

void request(int kind, const std::string& name, const std::string& file, int size, int weight, int style) {
    for (auto& r : requests)
        if (r.kind == kind && r.name == name && r.size == size && r.weight == weight && r.style == style) return;
    requests.push_back({kind, name, file, size, weight, style});
}

// ======================================================================== rendering
// FNV-1a over bytes: what a geometry or a texture holds, so the same thing made again (RmlUi
// rebuilds the text of elements it did not change) is not taken for a change
static uint64_t fnv(uint64_t k, const void* p, size_t n) {
    const uint8_t* b = (const uint8_t*)p;
    for (size_t i = 0; i < n; i++) { k ^= b[i]; k *= 1099511628211ull; }
    return k;
}
static const uint64_t FNV0 = 1469598103934665603ull;
struct Geo { std::vector<Rml::Vertex> v; std::vector<int> i; float x1 = 0, y1 = 0, x2 = 0, y2 = 0; uint64_t hash = 0; }; // (its box: what a change of it can touch)
struct Tex { int w = 0, h = 0; std::vector<uint8_t> rgba; uint64_t hash = 0; }; // premultiplied RGBA

// one recorded draw command; a frame is a list of them
struct Cmd {
    enum Kind : uint8_t { GEOM, SCISSOR_ON, SCISSOR_OFF, SCISSOR_RECT, TRANSFORM, MASK_ON, MASK_OFF, MASK_GEOM } kind;
    uintptr_t geo = 0, tex = 0;
    float tx = 0, ty = 0;
    int r[4] = {0, 0, 0, 0}; // scissor rect / mask operation in r[0]
    bool has_m = false;
    float m[16] = {};
    bool operator==(const Cmd& o) const {
        return kind == o.kind && geo == o.geo && tex == o.tex && tx == o.tx && ty == o.ty && memcmp(r, o.r, sizeof r) == 0 &&
            has_m == o.has_m && (!has_m || memcmp(m, o.m, sizeof m) == 0);
    }
};

class Render : public Rml::RenderInterface {
public:
    std::unordered_map<uintptr_t, std::unique_ptr<Geo>> geos;
    std::unordered_map<uintptr_t, std::unique_ptr<Tex>> texs;
    std::unordered_map<uintptr_t, std::string> tex_src; // a host image's texture: its name (a CANVAS repaints it in place)
    uintptr_t next = 1;
    std::vector<Cmd>* rec = nullptr; // where Render() calls are recorded

    // raster target
    uint32_t* px = nullptr; uint8_t* mask = nullptr; int w = 0, h = 0;
    bool sc_on = false, mask_on = false, has_m = false;
    int cx1 = 0, cy1 = 0, cx2 = 0, cy2 = 0;
    Rml::Matrix4f M;

    Rml::CompiledGeometryHandle CompileGeometry(Rml::Span<const Rml::Vertex> v, Rml::Span<const int> i) override {
        auto g = std::make_unique<Geo>();
        g->v.assign(v.begin(), v.end()); g->i.assign(i.begin(), i.end());
        if (!g->v.empty()) {
            g->x1 = g->x2 = g->v[0].position.x; g->y1 = g->y2 = g->v[0].position.y;
            for (const auto& q : g->v) { g->x1 = std::min(g->x1, q.position.x); g->x2 = std::max(g->x2, q.position.x); g->y1 = std::min(g->y1, q.position.y); g->y2 = std::max(g->y2, q.position.y); }
        }
        g->hash = fnv(fnv(FNV0, g->v.data(), g->v.size() * sizeof(Rml::Vertex)), g->i.data(), g->i.size() * sizeof(int));
        uintptr_t id = next++; geos[id] = std::move(g); return id;
    }
    void ReleaseGeometry(Rml::CompiledGeometryHandle h) override { geos.erase(h); }
    void RenderGeometry(Rml::CompiledGeometryHandle h, Rml::Vector2f t, Rml::TextureHandle tex) override {
        if (rec) { Cmd c{Cmd::GEOM}; c.geo = h; c.tex = tex; c.tx = t.x; c.ty = t.y; rec->push_back(c); }
    }
    Rml::TextureHandle LoadTexture(Rml::Vector2i& dim, const Rml::String& source) override;
    Rml::TextureHandle GenerateTexture(Rml::Span<const Rml::byte> src, Rml::Vector2i dim) override {
        auto t = std::make_unique<Tex>(); t->w = dim.x; t->h = dim.y; t->rgba.assign(src.begin(), src.end());
        t->hash = fnv(fnv(FNV0, &dim, sizeof dim), t->rgba.data(), t->rgba.size());
        uintptr_t id = next++; texs[id] = std::move(t); return id;
    }
    void ReleaseTexture(Rml::TextureHandle h) override { texs.erase(h); tex_src.erase(h); }
    void EnableScissorRegion(bool e) override { if (rec) rec->push_back(Cmd{e ? Cmd::SCISSOR_ON : Cmd::SCISSOR_OFF}); }
    void SetScissorRegion(Rml::Rectanglei r) override {
        if (rec) { Cmd c{Cmd::SCISSOR_RECT}; c.r[0] = r.Left(); c.r[1] = r.Top(); c.r[2] = r.Right(); c.r[3] = r.Bottom(); rec->push_back(c); }
    }
    void SetTransform(const Rml::Matrix4f* m) override {
        if (!rec) return;
        Cmd c{Cmd::TRANSFORM};
        if (m) { c.has_m = true; memcpy(c.m, m->data(), sizeof c.m); }
        rec->push_back(c);
    }
    void EnableClipMask(bool e) override { if (rec) rec->push_back(Cmd{e ? Cmd::MASK_ON : Cmd::MASK_OFF}); }
    void RenderToClipMask(Rml::ClipMaskOperation op, Rml::CompiledGeometryHandle g, Rml::Vector2f t) override {
        if (rec) { Cmd c{Cmd::MASK_GEOM}; c.geo = g; c.tx = t.x; c.ty = t.y; c.r[0] = (int)op; rec->push_back(c); }
    }

    // ---- what a recorded frame draws: an item per geometry, with everything that decides its
    // pixels (the key) and the box it can touch. Two frames' items compared give the part of
    // the picture that changed, and only that is drawn again.
    struct Item { uint64_t key; uintptr_t tex; int x1, y1, x2, y2; };
    typedef std::array<int, 4> Box; // x1, y1, x2, y2
    void items(const std::vector<Cmd>& cmds, int iw, int ih, std::vector<Item>& out) {
        out.clear();
        bool sc = false, mk = false, hm = false; int s[4] = {0, 0, iw, ih}; Rml::Matrix4f m;
        for (const Cmd& c : cmds) {
            switch (c.kind) {
            case Cmd::SCISSOR_ON: sc = true; break;
            case Cmd::SCISSOR_OFF: sc = false; break;
            case Cmd::SCISSOR_RECT: memcpy(s, c.r, sizeof s); break;
            case Cmd::TRANSFORM: hm = c.has_m; if (hm) memcpy(m.data(), c.m, sizeof c.m); break;
            case Cmd::MASK_ON: mk = true; break;
            case Cmd::MASK_OFF: mk = false; break;
            case Cmd::GEOM: case Cmd::MASK_GEOM: {
                auto gi = geos.find(c.geo); if (gi == geos.end()) break;
                const Geo& g = *gi->second;
                float bx[4] = {g.x1 + c.tx, g.x2 + c.tx, g.x1 + c.tx, g.x2 + c.tx}, by[4] = {g.y1 + c.ty, g.y1 + c.ty, g.y2 + c.ty, g.y2 + c.ty};
                float x1 = 1e9f, y1 = 1e9f, x2 = -1e9f, y2 = -1e9f;
                for (int k = 0; k < 4; k++) {
                    float X = bx[k], Y = by[k];
                    if (hm) { Rml::Vector4f q = m * Rml::Vector4f(X, Y, 0.f, 1.f); if (q.w != 0.f) { X = q.x / q.w; Y = q.y / q.w; } else { X = q.x; Y = q.y; } }
                    x1 = std::min(x1, X); y1 = std::min(y1, Y); x2 = std::max(x2, X); y2 = std::max(y2, Y);
                }
                Item it;
                it.tex = c.tex;
                it.x1 = std::max(0, (int)std::floor(x1) - 1); it.y1 = std::max(0, (int)std::floor(y1) - 1);
                it.x2 = std::min(iw, (int)std::ceil(x2) + 2); it.y2 = std::min(ih, (int)std::ceil(y2) + 2);
                if (sc) { it.x1 = std::max(it.x1, s[0]); it.y1 = std::max(it.y1, s[1]); it.x2 = std::min(it.x2, s[2]); it.y2 = std::min(it.y2, s[3]); }
                uint64_t th = 0;
                if (c.tex) { auto ti = texs.find(c.tex); th = ti != texs.end() ? ti->second->hash : (uint64_t)c.tex; }
                uint64_t k = FNV0;
                k = fnv(k, &c.kind, sizeof c.kind); k = fnv(k, &g.hash, sizeof g.hash); k = fnv(k, &th, sizeof th);
                k = fnv(k, &c.tx, sizeof c.tx); k = fnv(k, &c.ty, sizeof c.ty); k = fnv(k, &c.r[0], sizeof c.r[0]);
                k = fnv(k, &sc, 1); if (sc) k = fnv(k, s, sizeof s);
                k = fnv(k, &mk, 1); k = fnv(k, &hm, 1); if (hm) k = fnv(k, m.data(), sizeof(float) * 16);
                it.key = k;
                out.push_back(it);
            } break;
            }
        }
    }
    // boxes near each other made one, until at most cap are left (fewer, larger boxes: each
    // is a pass over the frame's commands; more, smaller ones: less drawn)
    static long long area(const Box& b) { return (long long)(b[2] - b[0]) * (b[3] - b[1]); }
    static Box join(const Box& a, const Box& b) { return {std::min(a[0], b[0]), std::min(a[1], b[1]), std::max(a[2], b[2]), std::max(a[3], b[3])}; }
    static void merge_boxes(std::vector<Box>& v, size_t cap) {
        if (v.size() > 256) { Box u = v[0]; for (auto& b : v) u = join(u, b); v.assign(1, u); return; }
        bool again = true;
        while (again) {
            again = false;
            for (size_t i = 0; i < v.size() && !again; i++)
                for (size_t j = i + 1; j < v.size(); j++) {
                    Box u = join(v[i], v[j]);
                    if (area(u) <= area(v[i]) + area(v[j]) + 4096) { v[i] = u; v.erase(v.begin() + j); again = true; break; }
                }
        }
        while (v.size() > cap) { // the two that add least when made one
            size_t bi = 0, bj = 1; long long best = LLONG_MAX;
            for (size_t i = 0; i < v.size(); i++)
                for (size_t j = i + 1; j < v.size(); j++) { long long d = area(join(v[i], v[j])) - area(v[i]) - area(v[j]); if (d < best) { best = d; bi = i; bj = j; } }
            v[bi] = join(v[bi], v[bj]); v.erase(v.begin() + bj);
        }
    }
    // the boxes two frames' items differ in
    static void changed_boxes(const std::vector<Item>& was, const std::vector<Item>& now, const std::unordered_set<uintptr_t>& texDirty, std::vector<Box>& out) {
        out.clear();
        auto add = [&](const Item& i) { if (i.x2 > i.x1 && i.y2 > i.y1) out.push_back({i.x1, i.y1, i.x2, i.y2}); };
        size_t a = 0, n = std::min(was.size(), now.size());
        while (a < n && was[a].key == now[a].key) a++;
        size_t e = 0;
        while (e < n - a && was[was.size() - 1 - e].key == now[now.size() - 1 - e].key) e++;
        // the middle: what is in one and not the other (a multiset: the same item moved in the
        // order still counts, below)
        std::unordered_map<uint64_t, int> left;
        for (size_t i = a; i < was.size() - e; i++) left[was[i].key]++;
        bool any = false;
        for (size_t i = a; i < now.size() - e; i++) { auto l = left.find(now[i].key); if (l != left.end() && l->second > 0) l->second--; else { add(now[i]); any = true; } }
        for (size_t i = a; i < was.size() - e; i++) { auto l = left.find(was[i].key); if (l != left.end() && l->second > 0) { l->second--; add(was[i]); any = true; } }
        if (!any) { for (size_t i = a; i < was.size() - e; i++) add(was[i]); for (size_t i = a; i < now.size() - e; i++) add(now[i]); } // (only the order changed)
        if (!texDirty.empty()) for (const Item& i : now) if (i.tex && texDirty.count(i.tex)) add(i); // a CANVAS repainted in place
    }

    // ---- rasterizing a recorded frame (within the box ax1..ax2, ay1..ay2)
    void raster(const std::vector<Cmd>& cmds, const std::vector<Item>& its, int ax1, int ay1, int ax2, int ay2) {
        size_t at = 0; // (the item of each GEOM / MASK_GEOM, in order: one outside the box is not drawn)
        auto outside = [&](const Cmd& c) {
            if (at >= its.size() || !geos.count(c.geo)) return false;
            const Item& i = its[at++];
            return i.x2 <= cx1 || i.x1 >= cx2 || i.y2 <= cy1 || i.y1 >= cy2;
        };
        sc_on = mask_on = has_m = false;
        int sx1 = 0, sy1 = 0, sx2 = w, sy2 = h;
        auto clip = [&] { if (sc_on) { cx1 = std::max(ax1, sx1); cy1 = std::max(ay1, sy1); cx2 = std::min(ax2, sx2); cy2 = std::min(ay2, sy2); }
                          else { cx1 = ax1; cy1 = ay1; cx2 = ax2; cy2 = ay2; } };
        clip();
        for (const Cmd& c : cmds) {
            switch (c.kind) {
            case Cmd::GEOM: if (!outside(c)) geom(c.geo, c.tx, c.ty, c.tex, -1); break;
            case Cmd::SCISSOR_ON: sc_on = true; clip(); break;
            case Cmd::SCISSOR_OFF: sc_on = false; clip(); break;
            case Cmd::SCISSOR_RECT: sx1 = c.r[0]; sy1 = c.r[1]; sx2 = c.r[2]; sy2 = c.r[3]; clip(); break;
            case Cmd::TRANSFORM: has_m = c.has_m; if (has_m) memcpy(M.data(), c.m, sizeof c.m); break;
            case Cmd::MASK_ON: mask_on = true; break;
            case Cmd::MASK_OFF: mask_on = false; break;
            case Cmd::MASK_GEOM: {
                if (at < its.size() && geos.count(c.geo)) at++; // (a mask is written whole: its effect reaches past its box)
                auto op = (Rml::ClipMaskOperation)c.r[0];
                bool save = mask_on; mask_on = false;
                if (op == Rml::ClipMaskOperation::Set) { memset(mask, 0, (size_t)w * h); geom(c.geo, c.tx, c.ty, 0, 1); }
                else if (op == Rml::ClipMaskOperation::SetInverse) { memset(mask, 1, (size_t)w * h); geom(c.geo, c.tx, c.ty, 0, 0); }
                else { // Intersect: keep only where the geometry is
                    for (int k = 0; k < w * h; k++) mask[k] = mask[k] ? 2 : 0;
                    geom(c.geo, c.tx, c.ty, 0, 3);
                    for (int k = 0; k < w * h; k++) mask[k] = mask[k] == 1 ? 1 : 0;
                }
                mask_on = save;
            } break;
            }
        }
    }

    // mode -1: paint; 0 / 1: write the mask; 3: intersect (2 -> 1)
    void geom(uintptr_t h, float tx, float ty, uintptr_t th, int mode) {
        auto gi = geos.find(h); if (gi == geos.end()) return;
        Tex* t = nullptr;
        if (th) { auto ti = texs.find(th); if (ti != texs.end()) t = ti->second.get(); }
        const Geo& g = *gi->second;
        for (size_t k = 0; k + 2 < g.i.size(); k += 3) tri(g.v[g.i[k]], g.v[g.i[k + 1]], g.v[g.i[k + 2]], tx, ty, t, mode);
    }
    Rml::Vector2f xf(Rml::Vector2f p) const {
        if (!has_m) return p;
        Rml::Vector4f q = M * Rml::Vector4f(p.x, p.y, 0.f, 1.f);
        return q.w != 0.f ? Rml::Vector2f(q.x / q.w, q.y / q.w) : Rml::Vector2f(q.x, q.y);
    }
    void tri(const Rml::Vertex& a, const Rml::Vertex& b, const Rml::Vertex& c, float tx, float ty, Tex* t, int mode) {
        Rml::Vector2f A = xf({a.position.x + tx, a.position.y + ty}), B = xf({b.position.x + tx, b.position.y + ty}),
                      C = xf({c.position.x + tx, c.position.y + ty});
        float area = (B.x - A.x) * (C.y - A.y) - (B.y - A.y) * (C.x - A.x);
        if (std::fabs(area) < 1e-6f) return;
        int x0 = std::max(cx1, (int)std::floor(std::min({A.x, B.x, C.x})));
        int x1 = std::min(cx2 - 1, (int)std::ceil(std::max({A.x, B.x, C.x})));
        int y0 = std::max(cy1, (int)std::floor(std::min({A.y, B.y, C.y})));
        int y1 = std::min(cy2 - 1, (int)std::ceil(std::max({A.y, B.y, C.y})));
        if (x0 > x1 || y0 > y1) return;
        const float inv = 1.f / area, e = 1e-5f;
        // a pixel centre on an edge two triangles share belongs to just one of them (or a
        // see-through quad shows a doubled diagonal): the one lying below / right of it
        auto owns = [](Rml::Vector2f P, Rml::Vector2f Q, Rml::Vector2f R) {
            float nx = -(Q.y - P.y), ny = Q.x - P.x;
            if (nx * (R.x - P.x) + ny * (R.y - P.y) < 0) { nx = -nx; ny = -ny; }
            return ny > 0 || (ny == 0 && nx > 0);
        };
        const bool own0 = owns(B, C, A), own1 = owns(C, A, B), own2 = owns(A, B, C);
        // flat colour + no texture: the common case (boxes, borders)
        bool flat = !t && a.colour == b.colour && b.colour == c.colour;
        for (int y = y0; y <= y1; y++) {
            float py = y + .5f;
            for (int x = x0; x <= x1; x++) {
                float pxf = x + .5f;
                float w0 = ((B.x - pxf) * (C.y - py) - (B.y - py) * (C.x - pxf)) * inv;
                float w1 = ((C.x - pxf) * (A.y - py) - (C.y - py) * (A.x - pxf)) * inv;
                float w2 = 1.f - w0 - w1;
                if (w0 < -e || w1 < -e || w2 < -e) continue;
                if ((w0 <= e && !own0) || (w1 <= e && !own1) || (w2 <= e && !own2)) continue;
                size_t o = (size_t)y * w + x;
                if (mode >= 0) {
                    if (mode == 3) { if (mask[o] == 2) mask[o] = 1; }
                    else mask[o] = (uint8_t)mode;
                    continue;
                }
                if (mask_on && !mask[o]) continue;
                int r, g, bl, al;
                if (flat) { r = a.colour.red; g = a.colour.green; bl = a.colour.blue; al = a.colour.alpha; }
                else {
                    float fr = w0 * a.colour.red + w1 * b.colour.red + w2 * c.colour.red;
                    float fg = w0 * a.colour.green + w1 * b.colour.green + w2 * c.colour.green;
                    float fb = w0 * a.colour.blue + w1 * b.colour.blue + w2 * c.colour.blue;
                    float fa = w0 * a.colour.alpha + w1 * b.colour.alpha + w2 * c.colour.alpha;
                    if (t && t->w > 0 && t->h > 0) {
                        float u = w0 * a.tex_coord.x + w1 * b.tex_coord.x + w2 * c.tex_coord.x;
                        float v = w0 * a.tex_coord.y + w1 * b.tex_coord.y + w2 * c.tex_coord.y;
                        int ix = std::clamp((int)std::floor(u * t->w), 0, t->w - 1), iy = std::clamp((int)std::floor(v * t->h), 0, t->h - 1);
                        const uint8_t* p = &t->rgba[((size_t)iy * t->w + ix) * 4];
                        fr = fr * p[0] / 255.f; fg = fg * p[1] / 255.f; fb = fb * p[2] / 255.f; fa = fa * p[3] / 255.f;
                    }
                    r = (int)(fr + .5f); g = (int)(fg + .5f); bl = (int)(fb + .5f); al = (int)(fa + .5f);
                }
                if (al <= 0) continue;
                uint32_t& d = px[o];
                if (al >= 255) { d = 0xFF000000u | (std::min(r, 255) << 16) | (std::min(g, 255) << 8) | std::min(bl, 255); continue; }
                int ia = 255 - al;
                int dr = (d >> 16) & 255, dg = (d >> 8) & 255, db = d & 255, da = d >> 24;
                dr = r + (dr * ia + 127) / 255; dg = g + (dg * ia + 127) / 255; db = bl + (db * ia + 127) / 255; da = al + (da * ia + 127) / 255;
                d = ((uint32_t)std::min(da, 255) << 24) | (std::min(dr, 255) << 16) | (std::min(dg, 255) << 8) | std::min(db, 255);
            }
        }
    }
};

// ======================================================================== images
struct HostImage { int w, h; std::vector<uint8_t> rgba; };
std::unordered_map<std::string, HostImage> host_images;

static bool has_scheme(const std::string& s) {
    size_t c = s.find(':');
    if (c == std::string::npos || c < 2) return false; // "C:" is a drive letter
    for (size_t i = 0; i < c; i++) if (!isalnum((unsigned char)s[i]) && s[i] != '-' && s[i] != '_') return false;
    return true;
}

Rml::TextureHandle Render::LoadTexture(Rml::Vector2i& dim, const Rml::String& source) {
    std::vector<uint8_t> rgba; int iw = 0, ih = 0;
    auto hi = host_images.find(source);
    if (hi != host_images.end()) { iw = hi->second.w; ih = hi->second.h; rgba = hi->second.rgba; }
    else if (source.rfind("ux-canvas:", 0) == 0) { dim = {0, 0}; return 0; } // a CANVAS the program has not filled yet
    else if (source.rfind("ux-thumb:", 0) == 0) { // "ux-thumb:SIZE:path": a picture shrunk to fit SIZE (a BROWSER's thumbs)
        size_t c = source.find(':', 9);
        int sz = c == std::string::npos ? 0 : std::atoi(source.substr(9, c - 9).c_str()), n = 0;
        stbi_uc* p = sz > 0 ? stbi_load(source.substr(c + 1).c_str(), &iw, &ih, &n, 4) : nullptr;
        if (!p) { dim = {0, 0}; return 0; }
        float k = std::min(1.f, (float)sz / std::max(iw, ih));
        int tw = std::max(1, (int)std::lround(iw * k)), th = std::max(1, (int)std::lround(ih * k));
        rgba.resize((size_t)tw * th * 4);
        for (int y = 0; y < th; y++) for (int x = 0; x < tw; x++) { // nearest (pixel art stays sharp), premultiplied
            const stbi_uc* q = p + ((size_t)std::min(ih - 1, (int)((y + 0.5f) * ih / th)) * iw + std::min(iw - 1, (int)((x + 0.5f) * iw / tw))) * 4;
            uint8_t* d = &rgba[((size_t)y * tw + x) * 4]; int a = q[3];
            d[0] = (uint8_t)((q[0] * a + 127) / 255); d[1] = (uint8_t)((q[1] * a + 127) / 255); d[2] = (uint8_t)((q[2] * a + 127) / 255); d[3] = (uint8_t)a;
        }
        stbi_image_free(p);
        iw = tw; ih = th;
    }
    else if (has_scheme(source)) { // the host's: a see-through pixel until it answers (RmlUi never asks again for one that failed)
        request(2, source, "", 0, 0, 0); iw = ih = 1; rgba.assign(4, 0);
    }
    else {
        int n = 0;
        stbi_uc* p = stbi_load(source.c_str(), &iw, &ih, &n, 4);
        if (!p) { log("image: cannot load " + source); dim = {0, 0}; return 0; }
        rgba.assign(p, p + (size_t)iw * ih * 4); stbi_image_free(p);
        for (size_t k = 0; k < rgba.size(); k += 4) { // premultiply
            int a = rgba[k + 3];
            rgba[k] = (uint8_t)((rgba[k] * a + 127) / 255); rgba[k + 1] = (uint8_t)((rgba[k + 1] * a + 127) / 255);
            rgba[k + 2] = (uint8_t)((rgba[k + 2] * a + 127) / 255);
        }
    }
    auto t = std::make_unique<Tex>(); t->w = iw; t->h = ih; t->rgba = std::move(rgba);
    t->hash = fnv(fnv(FNV0, &iw, sizeof iw), t->rgba.data(), t->rgba.size()) ^ (uint64_t)ih;
    dim = {iw, ih};
    uintptr_t id = next++; texs[id] = std::move(t);
    if (hi != host_images.end()) tex_src[id] = source;
    return id;
}

bool ux_canvas_size(const std::string& name, int& w, int& h) {
    auto hi = host_images.find("ux-canvas:" + name);
    if (hi == host_images.end()) return false;
    w = hi->second.w; h = hi->second.h; return true;
}

// ======================================================================== system
class System : public Rml::SystemInterface {
public:
    double GetElapsedTime() override {
        if (fixed_time >= 0) return fixed_time;
        return std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    }
    bool LogMessage(Rml::Log::Type type, const Rml::String& m) override {
        // A face asked of the host this frame is not missing yet: the host answers the
        // request and the next update lays the text out with it.
        if (type == Rml::Log::LT_WARNING && m.rfind("No font face defined", 0) == 0)
            for (auto& q : requests) if (q.kind == 1) return true;
        const char* k = type == Rml::Log::LT_ERROR ? "ERROR" : type == Rml::Log::LT_WARNING ? "WARNING" : type == Rml::Log::LT_ASSERT ? "ASSERT" : "INFO";
        log(std::string(k) + ": " + m);
        if (type == Rml::Log::LT_ERROR || type == Rml::Log::LT_ASSERT) last_error = m;
        return true;
    }
    void SetMouseCursor(const Rml::String& name) override { cursor_name = name; }
    void SetClipboardText(const Rml::String& t) override { clip_out = t; }
    void GetClipboardText(Rml::String& t) override { t = clip_in; }
    void JoinPath(Rml::String& out, const Rml::String& doc, const Rml::String& path) override {
        if (has_scheme(path) || path.empty() || path[0] == '/' || path[0] == '\\' || (path.size() > 1 && path[1] == ':')) { out = path; return; }
        Rml::SystemInterface::JoinPath(out, doc, path);
    }
};

// ======================================================================== fonts
struct Glyph { int x, y, w, h, adv; };
struct Face {
    std::string family; // lower case
    int style, weight, size, version = 1;
    Rml::FontMetrics metrics{};
    std::unordered_map<char32_t, Glyph> glyphs;
    int aw = 0, ah = 0;
    std::vector<Rml::byte> rgba; // premultiplied white
    std::unique_ptr<Rml::CallbackTextureSource> tex;
};

class Fonts : public Rml::FontEngineInterface {
public:
    std::vector<std::unique_ptr<Face>> faces;
    std::unordered_map<std::string, std::string> files; // family (lower) -> @font-face file

    void make_texture(Face* f) {
        f->tex = std::make_unique<Rml::CallbackTextureSource>([f](const Rml::CallbackTextureInterface& ti) -> bool {
            return ti.GenerateTexture(f->rgba, Rml::Vector2i(f->aw, f->ah));
        });
    }
    void Initialize() override {}
    void Shutdown() override { faces.clear(); }
    bool LoadFontFace(const Rml::String& file, int, bool, Rml::Style::FontWeight) override {
        std::string fam = file; size_t s = fam.find_last_of("/\\"); if (s != std::string::npos) fam = fam.substr(s + 1);
        size_t d = fam.find_last_of('.'); if (d != std::string::npos) fam = fam.substr(0, d);
        files[lower(fam)] = file; return true;
    }
    bool LoadFontFace(const Rml::String& file, int, const Rml::String& family, Rml::Style::FontStyle, Rml::Style::FontWeight, bool) override {
        files[lower(family)] = file; return true;
    }
    bool LoadFontFace(Rml::Span<const Rml::byte>, int, const Rml::String& family, Rml::Style::FontStyle, Rml::Style::FontWeight, bool) override {
        log("font: '" + family + "' from memory is drawn with the default face"); return true;
    }
    Face* find(const std::string& fam, int style, int weight, int size) {
        for (auto& f : faces) if (f->family == fam && f->style == style && f->weight == weight && f->size == size) return f.get();
        return nullptr;
    }
    Rml::FontFaceHandle handle_of(Face* f) {
        for (size_t i = 0; i < faces.size(); i++) if (faces[i].get() == f) return (Rml::FontFaceHandle)(i + 1);
        return 0;
    }
    Rml::FontFaceHandle GetFontFaceHandle(const Rml::String& family, Rml::Style::FontStyle fs, Rml::Style::FontWeight fw, int size) override {
        int style = fs == Rml::Style::FontStyle::Italic ? 1 : 0, weight = (int)fw >= 600 ? 700 : 400;
        std::vector<std::string> names;
        size_t p = 0; std::string fam = family;
        while (true) { size_t c = fam.find(',', p); std::string n = lower(trim(fam.substr(p, c == std::string::npos ? std::string::npos : c - p)));
                       if (!n.empty()) names.push_back(n); if (c == std::string::npos) break; p = c + 1; }
        for (auto& n : names) if (Face* f = find(n, style, weight, size)) return handle_of(f);
        // not loaded: ask the host for the first family, draw meanwhile with the nearest face
        if (!names.empty()) { auto fi = files.find(names[0]); request(1, names[0], fi == files.end() ? "" : fi->second, size, weight, style); }
        Face* best = nullptr; int bd = 1 << 30;
        for (auto& n : names) for (auto& f : faces) if (f->family == n) {
            int d = std::abs(f->size - size) * 4 + (f->style != style) * 2 + (f->weight != weight);
            if (d < bd) { bd = d; best = f.get(); } }
        if (!best) for (auto& f : faces) { int d = std::abs(f->size - size) * 4; if (d < bd) { bd = d; best = f.get(); } }
        return best ? handle_of(best) : 0;
    }
    Face* face(Rml::FontFaceHandle h) { return h >= 1 && h <= faces.size() ? faces[h - 1].get() : nullptr; }
    Rml::FontEffectsHandle PrepareFontEffects(Rml::FontFaceHandle, const Rml::FontEffectList&) override { return 0; }
    const Rml::FontMetrics& GetFontMetrics(Rml::FontFaceHandle h) override {
        static Rml::FontMetrics none{};
        Face* f = face(h); return f ? f->metrics : none;
    }
    const Glyph* glyph(Face* f, char32_t c) {
        auto it = f->glyphs.find(c); if (it != f->glyphs.end()) return &it->second;
        if (c < 32) return nullptr; // (a line's end, a tab: nothing to draw)
        it = f->glyphs.find(U'?'); return it != f->glyphs.end() ? &it->second : nullptr;
    }
    int GetStringWidth(Rml::FontFaceHandle h, Rml::StringView s, const Rml::TextShapingContext& ctx, Rml::Character) override {
        Face* f = face(h); if (!f) return 0;
        float w = 0;
        for (auto it = Rml::StringIteratorU8(s); it; ++it) { const Glyph* g = glyph(f, (char32_t)*it); if (g) w += g->adv + ctx.letter_spacing; }
        return (int)std::lround(w);
    }
    int GenerateString(Rml::RenderManager& rm, Rml::FontFaceHandle h, Rml::FontEffectsHandle, Rml::StringView s, Rml::Vector2f pos,
                       Rml::ColourbPremultiplied colour, float opacity, const Rml::TextShapingContext& ctx, Rml::TexturedMeshList& out) override {
        Face* f = face(h); if (!f) return 0;
        if (!f->tex) make_texture(f);
        out.resize(1);
        out[0].texture = f->tex->GetTexture(rm);
        Rml::Mesh& mesh = out[0].mesh;
        Rml::ColourbPremultiplied c = colour;
        if (opacity < 1.f) { c.red = (Rml::byte)(c.red * opacity); c.green = (Rml::byte)(c.green * opacity); c.blue = (Rml::byte)(c.blue * opacity); c.alpha = (Rml::byte)(c.alpha * opacity); }
        float x = pos.x;
        float top = pos.y - f->metrics.ascent;
        for (auto it = Rml::StringIteratorU8(s); it; ++it) {
            const Glyph* g = glyph(f, (char32_t)*it); if (!g) continue;
            if (g->w > 0 && g->h > 0)
                Rml::MeshUtilities::GenerateQuad(mesh, Rml::Vector2f(x, top).Round(), Rml::Vector2f((float)g->w, (float)g->h), c,
                    Rml::Vector2f((float)g->x / f->aw, (float)g->y / f->ah), Rml::Vector2f((float)(g->x + g->w) / f->aw, (float)(g->y + g->h) / f->ah));
            x += g->adv + ctx.letter_spacing;
        }
        return (int)std::lround(x - pos.x);
    }
    int GetVersion(Rml::FontFaceHandle h) override { Face* f = face(h); return f ? f->version : 0; }
    void ReleaseFontResources() override {}
};

// ======================================================================== forms
struct Form {
    Rml::Context* ctx = nullptr;
    Rml::ElementDocument* doc = nullptr;
    int w = 0, h = 0, buttons = 0;
    std::vector<uint32_t> px;
    std::vector<uint8_t> mask;
    std::vector<Cmd> last, cur;
    std::vector<Render::Item> lastItems, curItems;
    std::unordered_set<uintptr_t> texDirty; // textures repainted in place since the last frame (a CANVAS)
    intptr_t lastDst = 0; int lastDw = 0, lastDh = 0; // where the last frame went: it is there still
    int dirty[4] = {0, 0, 0, 0};                      // what the last drawn frame changed: x, y, w, h
    std::vector<std::array<int, 4>> pending;          // what the frames since uxr_form_pending_clear changed (boxes x1 y1 x2 y2)
    bool force = true;
};

Render* R = nullptr;
System* S = nullptr;
Fonts* F = nullptr;
bool ready = false;
std::vector<std::unique_ptr<Form>> forms;
int ctx_serial = 0;
float ui_scale = 1.f;

Form* form(int id) { return id >= 1 && id <= (int)forms.size() ? forms[id - 1].get() : nullptr; }
int form_id(Rml::Context* ctx) {
    for (size_t i = 0; i < forms.size(); i++) if (forms[i] && forms[i]->ctx == ctx) return (int)i + 1;
    return 0;
}
Rml::Context* form_context(int id) { Form* f = form(id); return f ? f->ctx : nullptr; }

// QB64 _KEYHIT -> RmlUi key
static Rml::Input::KeyIdentifier key_of(int k, bool ctrl) {
    using namespace Rml::Input;
    switch (k) {
    case 8: return KI_BACK; case 9: return KI_TAB; case 13: return KI_RETURN; case 27: return KI_ESCAPE; case 32: return KI_SPACE;
    case 18432: return KI_UP; case 20480: return KI_DOWN; case 19200: return KI_LEFT; case 19712: return KI_RIGHT;
    case 18176: return KI_HOME; case 20224: return KI_END; case 18688: return KI_PRIOR; case 20736: return KI_NEXT;
    case 20992: return KI_INSERT; case 21248: return KI_DELETE; case 34048: return KI_F11; case 34304: return KI_F12;
    case '-': return KI_OEM_MINUS; case '=': case '+': return KI_OEM_PLUS; case ',': return KI_OEM_COMMA; case '.': return KI_OEM_PERIOD;
    case '/': return KI_OEM_2; case ';': return KI_OEM_1; case '[': return KI_OEM_4; case ']': return KI_OEM_6; case '\\': return KI_OEM_5;
    case '\'': return KI_OEM_7; case '`': return KI_OEM_3;
    }
    if (k >= 15104 && k <= 17408 && (k - 15104) % 256 == 0) return (KeyIdentifier)(KI_F1 + (k - 15104) / 256);
    if (k >= 'a' && k <= 'z') return (KeyIdentifier)(KI_A + (k - 'a'));
    if (k >= 'A' && k <= 'Z') return (KeyIdentifier)(KI_A + (k - 'A'));
    if (k >= '0' && k <= '9') return (KeyIdentifier)(KI_0 + (k - '0'));
    if (ctrl && k >= 1 && k <= 26) return (KeyIdentifier)(KI_A + (k - 1));
    return KI_UNKNOWN;
}
static int mods_of(int m) {
    int r = 0;
    if (m & 1) r |= Rml::Input::KM_CTRL; if (m & 2) r |= Rml::Input::KM_SHIFT; if (m & 4) r |= Rml::Input::KM_ALT; if (m & 8) r |= Rml::Input::KM_META;
    return r;
}

} // namespace ux

using namespace ux;

// ======================================================================== C API
extern "C" {

int32_t uxr_init(void) {
    if (ready) return 1;
    R = new Render(); S = new System(); F = new Fonts();
    Rml::SetRenderInterface(R); Rml::SetSystemInterface(S); Rml::SetFontEngineInterface(F);
    if (!Rml::Initialise()) { last_error = "RmlUi did not start"; return 0; }
    ux_register_functions();
    ux_slider_register();
    ready = true; return 1;
}
void uxr_shutdown(void) {
    if (!ready) return;
    for (size_t i = 0; i < forms.size(); i++) if (forms[i]) { ux_events_free((int)i + 1); ux_model_free((int)i + 1); }
    for (auto& f : forms) if (f && f->ctx) Rml::RemoveContext(f->ctx->GetName());
    forms.clear();
    Rml::Shutdown();
    ux_slider_free();
    delete F; delete S; delete R; F = nullptr; S = nullptr; R = nullptr; ready = false;
}
const char* uxr_version(void) { return "UX 0.1 / RmlUi 6.3"; }
int32_t uxr_link_anchor(void) { return 1; }  // see ux_link.h
void uxr_set_time(double s) { fixed_time = s; }
const char* uxr_log(void) {
    if (log_lines.empty()) return "";
    std::string l = log_lines.front(); log_lines.pop_front(); return ret(l);
}
const char* uxr_last_error(void) { return last_error.c_str(); }

int32_t uxr_form_new(int32_t w, int32_t h) {
    if (!ready && !uxr_init()) return 0;
    auto f = std::make_unique<Form>();
    f->w = std::max(1, w); f->h = std::max(1, h);
    f->ctx = Rml::CreateContext("ux" + std::to_string(++ctx_serial), Rml::Vector2i(f->w, f->h));
    if (!f->ctx) { last_error = "cannot make a context"; return 0; }
    f->ctx->SetDensityIndependentPixelRatio(ui_scale);
    f->px.assign((size_t)f->w * f->h, 0); f->mask.assign((size_t)f->w * f->h, 0);
    for (size_t i = 0; i < forms.size(); i++) if (!forms[i]) { forms[i] = std::move(f); return (int32_t)i + 1; }
    forms.push_back(std::move(f)); return (int32_t)forms.size();
}
void uxr_form_free(int32_t id) {
    Form* f = form(id); if (!f) return;
    ux_events_free(id);
    ux_model_free(id);
    if (f->ctx) Rml::RemoveContext(f->ctx->GetName());
    forms[id - 1].reset();
}
void uxr_form_size(int32_t id, int32_t w, int32_t h) {
    Form* f = form(id); if (!f) return;
    f->w = std::max(1, w); f->h = std::max(1, h);
    f->ctx->SetDimensions(Rml::Vector2i(f->w, f->h));
    f->px.assign((size_t)f->w * f->h, 0); f->mask.assign((size_t)f->w * f->h, 0); f->force = true;
    f->pending.clear(); // (the next frame is all of it)
}
// A document's address as RmlUi keeps it: "C:/forms/a.rml" is "C|/forms/a.rml" there (it takes
// what stands before a ':' for a protocol, and a form with no address finds no picture).
static std::string doc_url(const char* path) {
    std::string u = path && *path ? path : "form.rml";
    if (u.size() > 1 && isalpha((unsigned char)u[0]) && u[1] == ':') {
        u[1] = '|';
        for (auto& c : u) if (c == '\\') c = '/';
    }
    return u;
}
int32_t uxr_form_load_rml(int32_t id, const char* rml, const char* base_url) {
    Form* f = form(id); if (!f) { last_error = "no such form"; return 0; }
    if (f->doc) { ux_events_detach(id); f->doc->Close(); f->doc = nullptr; f->ctx->Update(); }
    last_error.clear();
    ux_model_build(id, f->ctx, rml);
    f->doc = f->ctx->LoadDocumentFromMemory(rml, doc_url(base_url));
    if (!f->doc) { if (last_error.empty()) last_error = "the form did not load"; return 0; }
    ux_events_attach(id, f->doc);
    f->doc->Show(Rml::ModalFlag::None, Rml::FocusFlag::None);
    f->force = true;
    return 1;
}
int32_t uxr_form_load_html(int32_t id, const char* html, const char* base_dir) {
    std::string dir = base_dir ? base_dir : "";
    if (!dir.empty()) dir = std::filesystem::path(dir).lexically_normal().generic_string(); // RmlUi's JoinPath mishandles ".."
    while (dir.size() > 1 && dir.back() == '/') dir.pop_back();
    std::string rml = convert_html(html ? html : "", dir);
    std::string url = (dir.empty() ? std::string(".") : dir) + "/form.rml"; // relative sources resolve from the form's folder
    return uxr_form_load_rml(id, rml.c_str(), url.c_str());
}
// a dry run before a load: what the form would ask the host (uxr_host_asks), no document made.
// path: a file (.rml / .html), or "" with html + base_dir
int32_t uxr_form_prepare(int32_t id, const char* path, const char* html, const char* base_dir) {
    std::string p = path ? path : "", text = html ? html : "", dir = base_dir ? base_dir : "", rml;
    if (!p.empty()) {
        std::ifstream f(p, std::ios::binary);
        if (!f) return uxr_host_asks();
        std::stringstream ss; ss << f.rdbuf(); text = ss.str();
        size_t slash = p.find_last_of("/\\");
        dir = slash == std::string::npos ? "." : p.substr(0, slash);
        std::string ext = p.size() >= 4 ? p.substr(p.size() - 4) : "";
        for (auto& c : ext) c = (char)std::tolower((unsigned char)c);
        if (ext == ".rml") rml = text;
    }
    if (rml.empty()) rml = convert_html(text, dir);
    ux_model_asks(id, rml.c_str());
    return uxr_host_asks();
}
int32_t uxr_form_load_file(int32_t id, const char* path) {
    std::string p = path ? path : "";
    std::ifstream f(p, std::ios::binary);
    if (!f) { last_error = "cannot read " + p; return 0; }
    std::stringstream ss; ss << f.rdbuf();
    size_t slash = p.find_last_of("/\\");
    std::string dir = slash == std::string::npos ? "." : p.substr(0, slash);
    std::string ext = p.size() >= 4 ? p.substr(p.size() - 4) : "";
    for (auto& c : ext) c = (char)std::tolower((unsigned char)c);
    if (ext == ".rml") return uxr_form_load_rml(id, ss.str().c_str(), p.c_str());
    return uxr_form_load_html(id, ss.str().c_str(), dir.c_str());
}
// an <img> the host has just answered had no size when it was laid out: its src set again measures it
static void host_imgs_again(Form* f) {
    if (!f->doc) return;
    Rml::ElementList l; f->doc->GetElementsByTagName(l, "img");
    for (Rml::Element* e : l) {
        Rml::String s = e->GetAttribute<Rml::String>("src", "");
        if (has_scheme(s) && s.rfind("ux-", 0) != 0) e->SetAttribute("src", s);
    }
}
void uxr_form_update(int32_t id) {
    Form* f = form(id); if (!f) return;
    if (fonts_changed) { fonts_changed = false; Rml::ReleaseFontResources(); }
    if (images_changed) { images_changed = false; Rml::ReleaseTextures(); for (auto& g : forms) if (g) { g->force = true; host_imgs_again(g.get()); } }
    ux_model_sync(id);
    ux_events_tick(id); // (a held SPINNER button: its step is the user's, so before in_update)
    in_update = true;
    f->ctx->Update();
    in_update = false;
}
int32_t uxr_form_render(int32_t id, intptr_t dst, int32_t dw, int32_t dh, int32_t force) {
    Form* f = form(id); if (!f) return 0;
    uxr_form_update(id);
    f->cur.clear();
    R->rec = &f->cur;
    f->ctx->Render();
    R->rec = nullptr;
    if (!force && !f->force && f->cur == f->last && f->texDirty.empty()) return 0;
    R->items(f->cur, f->w, f->h, f->curItems);
    // only what changed is drawn again: the boxes the items that differ cover (all of it when
    // forced, the first time, or a different size)
    std::vector<Render::Box> boxes;
    bool whole = force || f->force || f->lastItems.empty() || f->px.size() != (size_t)f->w * f->h;
    if (whole) boxes.push_back({0, 0, f->w, f->h});
    else {
        Render::changed_boxes(f->lastItems, f->curItems, f->texDirty, boxes);
        for (auto& b : boxes) { b[0] = std::max(0, b[0]); b[1] = std::max(0, b[1]); b[2] = std::min(f->w, b[2]); b[3] = std::min(f->h, b[3]); }
        boxes.erase(std::remove_if(boxes.begin(), boxes.end(), [](const Render::Box& b) { return b[2] <= b[0] || b[3] <= b[1]; }), boxes.end());
        Render::merge_boxes(boxes, 8);
    }
    f->texDirty.clear();
    f->last.swap(f->cur); f->lastItems.swap(f->curItems); f->force = false;
    if (boxes.empty()) return 0; // (nothing that shows)
    R->px = f->px.data(); R->mask = f->mask.data(); R->w = f->w; R->h = f->h;
    for (const auto& b : boxes) {
        for (int y = b[1]; y < b[3]; y++) std::fill(f->px.begin() + (size_t)y * f->w + b[0], f->px.begin() + (size_t)y * f->w + b[2], 0u);
        R->raster(f->last, f->lastItems, b[0], b[1], b[2], b[3]);
    }
    R->px = nullptr; R->mask = nullptr;
    // the image the frame goes to: the boxes only, if the last frame went there; else all of it
    if (dst != f->lastDst || dw != f->lastDw || dh != f->lastDh) boxes.assign(1, {0, 0, f->w, f->h});
    f->lastDst = dst; f->lastDw = dw; f->lastDh = dh;
    Render::Box u = boxes[0];
    for (const auto& b : boxes) u = Render::join(u, b);
    f->dirty[0] = u[0]; f->dirty[1] = u[1]; f->dirty[2] = u[2] - u[0]; f->dirty[3] = u[3] - u[1];
    f->pending.insert(f->pending.end(), boxes.begin(), boxes.end());
    Render::merge_boxes(f->pending, 16);
    if (dst) { // to QB64's layout: 0xAARRGGBB, straight alpha
        uint32_t* out = (uint32_t*)dst;
        for (const auto& b : boxes) {
            int cw = std::min({dw, f->w, b[2]}), ch = std::min({dh, f->h, b[3]});
            for (int y = b[1]; y < ch; y++) {
                const uint32_t* s = &f->px[(size_t)y * f->w];
                uint32_t* d = &out[(size_t)y * dw];
                for (int x = b[0]; x < cw; x++) {
                    uint32_t p = s[x]; uint32_t a = p >> 24;
                    if (a == 255 || a == 0) { d[x] = p; continue; }
                    uint32_t r = ((p >> 16) & 255) * 255 / a, g = ((p >> 8) & 255) * 255 / a, bl = (p & 255) * 255 / a;
                    d[x] = (a << 24) | (std::min(r, 255u) << 16) | (std::min(g, 255u) << 8) | std::min(bl, 255u);
                }
            }
        }
    }
    return 1;
}
// the part of the form the last frame drawn changed, all its boxes in one (what 0 x, 1 y,
// 2 w, 3 h)
int32_t uxr_form_dirty(int32_t id, int32_t what) { Form* f = form(id); return f && what >= 0 && what <= 3 ? f->dirty[what] : 0; }
// what the frames drawn since uxr_form_pending_clear changed: a few boxes (n = -1: how many;
// what 0 x, 1 y, 2 w, 3 h). A program copies just those to the screen.
int32_t uxr_form_pending(int32_t id, int32_t n, int32_t what) {
    Form* f = form(id); if (!f) return 0;
    if (n < 0) return (int32_t)f->pending.size();
    if (n >= (int32_t)f->pending.size() || what < 0 || what > 3) return 0;
    const auto& b = f->pending[n];
    return what == 0 ? b[0] : what == 1 ? b[1] : what == 2 ? b[2] - b[0] : b[3] - b[1];
}
void uxr_form_pending_clear(int32_t id) { if (Form* f = form(id)) f->pending.clear(); }
// an element by id, else the first a CSS selector matches ("" = the document)
static Rml::Element* find_el(Form* f, const char* eid) {
    if (!eid || !*eid) return f->doc;
    if (Rml::Element* e = f->doc->GetElementById(eid)) return e;
    return f->doc->QuerySelector(eid);
}
int32_t uxr_form_box(int32_t id, const char* eid, int32_t what) {
    Form* f = form(id); if (!f || !f->doc) return -1;
    Rml::Element* e = find_el(f, eid); if (!e) return -1;
    Rml::Vector2f p = e->GetAbsoluteOffset(Rml::BoxArea::Border);
    Rml::Vector2f s = e->GetBox().GetSize(Rml::BoxArea::Border);
    switch (what) { case 0: return (int)p.x; case 1: return (int)p.y; case 2: return (int)s.x; case 3: return (int)s.y; case 4: return e->IsVisible(true) ? 1 : 0; }
    return -1;
}
// the select whose list is open (RmlUi keeps the list, <selectbox>, out of the DOM: no
// selector finds it) - for a host whose form is smaller than its lists (it makes room)
static Rml::ElementFormControlSelect* open_select(Form* f) {
    if (!f || !f->doc) return nullptr;
    Rml::ElementList ss; f->doc->QuerySelectorAll(ss, "select");
    for (Rml::Element* e : ss) {
        auto* s = dynamic_cast<Rml::ElementFormControlSelect*>(e);
        if (s && s->IsSelectBoxVisible()) return s;
    }
    return nullptr;
}
int32_t uxr_form_drop(int32_t id, int32_t what) {
    auto* s = open_select(form(id)); if (!s) return -1;
    for (int i = s->GetNumChildren(true) - 1; i >= 0; i--) {
        Rml::Element* b = s->GetChild(i); if (b->GetTagName() != "selectbox") continue;
        Rml::Vector2f p = b->GetAbsoluteOffset(Rml::BoxArea::Border), z = b->GetBox().GetSize(Rml::BoxArea::Border);
        int x = (int)std::floor(p.x), y = (int)std::floor(p.y); // (every pixel it touches: its far border too)
        switch (what) { case 0: return x; case 1: return y; case 2: return (int)std::ceil(p.x + z.x) - x; case 3: return (int)std::ceil(p.y + z.y) - y; }
    }
    return -1;
}
void uxr_form_drop_close(int32_t id) { if (auto* s = open_select(form(id))) s->CancelSelectBox(); }
const char* uxr_form_rml(int32_t id, const char* eid) {
    Form* f = form(id); if (!f || !f->doc) return ret("");
    Rml::Element* e = find_el(f, eid); if (!e) return ret("");
    return ret(e->GetInnerRML());
}
const char* uxr_form_attr(int32_t id, const char* eid, const char* attr) {
    Form* f = form(id); if (!f || !f->doc || !attr) return ret("");
    Rml::Element* e = find_el(f, eid); if (!e) return ret("");
    if (Rml::String(attr) == "class") return ret(e->GetClassNames()); // (live: data-class-* bindings too)
    Rml::String v = e->GetAttribute<Rml::String>(attr, "");
    if (v.empty() && e->HasAttribute(attr)) v = attr; // a bare one (checked): its own name, as HTML's checked="checked"
    return ret(v);
}

void uxr_form_mouse(int32_t id, int32_t x, int32_t y, int32_t buttons, int32_t mods) {
    Form* f = form(id); if (!f) return;
    int m = mods_of(mods);
    f->ctx->ProcessMouseMove(x, y, m);
    ux_events_hover(id, f->ctx->GetHoverElement(), (float)x, (float)y, buttons);
    static const int bit[3] = {1, 2, 4};
    for (int b = 0; b < 3; b++) {
        bool now = (buttons & bit[b]) != 0, was = (f->buttons & bit[b]) != 0;
        if (now && !was) f->ctx->ProcessMouseButtonDown(b, m);
        if (!now && was) { f->ctx->ProcessMouseButtonUp(b, m); if (b == 0) ux_events_mouse_up(id); }
    }
    f->buttons = buttons;
}
int32_t uxr_form_wheel_took(int32_t id, float dy, int32_t mods) {
    Form* f = form(id); if (!f) return 0;
    if (ux_events_wheel(id, f->ctx->GetHoverElement(), dy, mods)) return 1; // a value control took it
    f->ctx->ProcessMouseWheel(Rml::Vector2f(0.f, dy), mods_of(mods));
    return 0;
}
void uxr_form_wheel(int32_t id, float dy, int32_t mods) { uxr_form_wheel_took(id, dy, mods); }
void uxr_form_mouse_leave(int32_t id) { Form* f = form(id); if (f) { f->ctx->ProcessMouseLeave(); ux_events_hover(id, nullptr, -1, -1, 0); } }
int32_t uxr_form_keyhit(int32_t id, int32_t k, int32_t mods) {
    Form* f = form(id); if (!f || k == 0) return uxr_form_focused(id);
    bool down = k > 0; int kk = down ? k : -k;
    if (ux_events_keybind(id, f->ctx->GetFocusElement(), kk, mods, down)) return 1; // (a KEYBIND waiting for a key)
    if (down && kk == 27 && !(mods & (1 | 2 | 4 | 8)) && ux_events_escape(id)) return 1; // (a menu / a modal window closes)
    if (kk >= 100000) return uxr_form_focused(id); // modifier keys: the mods argument carries them
    int m = mods_of(mods);
    Rml::Input::KeyIdentifier ki = key_of(kk, (mods & 1) != 0);
    if (down) {
        // several keys can come in one frame: the value the last one made is shown first, or "16+" would be put
        // back to the 16 that is still on its way to the box
        if (Rml::Element* e = f->ctx->GetFocusElement(); e && e->IsClassSet("ux-number-field")) uxr_form_update(id);
        if (ki != Rml::Input::KI_UNKNOWN) f->ctx->ProcessKeyDown(ki, m);
        bool extended = kk >= 256 && kk <= 65535 && (kk & 255) == 0; // QB64's special-key codes
        bool text = kk >= 32 && kk != 127 && !(kk >= 128 && kk < 160) && !extended && kk < 0x110000;
        if (text && !(mods & (1 | 4))) f->ctx->ProcessTextInput((Rml::Character)kk);
        if (kk == 13 && !(mods & (1 | 4))) f->ctx->ProcessTextInput((Rml::Character)'\n');
    } else if (ki != Rml::Input::KI_UNKNOWN) f->ctx->ProcessKeyUp(ki, m);
    return uxr_form_focused(id);
}
int32_t uxr_form_hovering(int32_t id) {
    Form* f = form(id); if (!f) return 0;
    Rml::Element* e = f->ctx->GetHoverElement();
    return e && e != f->ctx->GetRootElement() ? 1 : 0;
}
int32_t uxr_form_focused(int32_t id) {
    Form* f = form(id); if (!f) return 0;
    Rml::Element* e = f->ctx->GetFocusElement();
    if (!e || e == f->doc || e == f->ctx->GetRootElement()) return 0;
    const std::string& tag = e->GetTagName();
    return (tag == "input" || tag == "textarea" || tag == "select" || e->IsClassSet("ux-list") || e->IsClassSet("ux-table") || e->IsClassSet("ux-tree")) ? 1 : 0;
}
int32_t uxr_form_typing(int32_t id) {
    Form* f = form(id); if (!f) return 0;
    Rml::Element* e = f->ctx->GetFocusElement();
    if (!e || e == f->doc || e == f->ctx->GetRootElement()) return 0;
    const std::string& tag = e->GetTagName();
    if (tag == "textarea" || e->IsClassSet("ux-list") || e->IsClassSet("ux-table") || e->IsClassSet("ux-tree")) return 1; // (a LIST / TABLE / TREE takes the arrow keys)
    if (tag != "input") return 0;
    std::string t = e->GetAttribute<Rml::String>("type", "text");
    return (t == "text" || t == "number" || t == "password" || t == "search" || t == "email" || t == "url" || t == "tel") ? 1 : 0;
}
static int32_t count_fields(Rml::Element* e) {
    if (!e->IsVisible() || e->IsPseudoClassSet("disabled")) return 0;
    const std::string& tag = e->GetTagName();
    if (tag == "textarea" || tag == "select" || e->IsClassSet("ux-list") || e->IsClassSet("ux-table") || e->IsClassSet("ux-tree")) return 1;
    if (tag == "input") {
        std::string t = e->GetAttribute<Rml::String>("type", "text");
        return (t == "hidden" || t == "button" || t == "submit") ? 0 : 1;
    }
    int32_t n = 0;
    for (int i = 0; i < e->GetNumChildren(); i++) n += count_fields(e->GetChild(i));
    return n;
}
int32_t uxr_form_fields(int32_t id) {
    Form* f = form(id); return (f && f->doc) ? count_fields(f->doc) : 0;
}
void uxr_form_blur(int32_t id) {
    Form* f = form(id); if (!f) return;
    Rml::Element* e = f->ctx->GetFocusElement();
    if (e && e != f->doc && e != f->ctx->GetRootElement()) e->Blur();
}
void uxr_form_select_text(int32_t id) {
    Form* f = form(id); if (!f) return;
    Rml::Element* e = f->ctx->GetFocusElement();
    if (auto* i = dynamic_cast<Rml::ElementFormControlInput*>(e)) i->Select();
    else if (auto* t = dynamic_cast<Rml::ElementFormControlTextArea*>(e)) t->Select();
}
int32_t uxr_form_focus(int32_t id, const char* eid) {
    Form* f = form(id); if (!f || !f->doc || !eid || !*eid) return 0;
    Rml::Element* e = find_el(f, eid); if (!e) return 0;
    e->Focus();
    return f->ctx->GetFocusElement() == e ? 1 : 0;
}

// the inside of an element, new, from HTML: text, elements, clicks, status= and classes work as in the form;
// fields with a name= belong in the form itself (their values are bound when it loads)
int32_t uxr_form_html(int32_t id, const char* eid, const char* html) {
    Form* f = form(id); if (!f || !f->doc || !eid || !*eid) return 0;
    Rml::Element* e = find_el(f, eid); if (!e || e == f->doc) return 0;
    std::string dir = f->doc->GetSourceURL();
    size_t cut = dir.find_last_of('/');
    std::string r = convert_html(html ? html : "", cut == std::string::npos ? "." : dir.substr(0, cut));
    size_t a = r.find("<body"), b = r.rfind("</body>");
    if (a != std::string::npos) a = r.find('>', a);
    if (a == std::string::npos || b == std::string::npos || b <= a) return 0;
    e->SetInnerRML(r.substr(a + 1, b - a - 1));
    f->force = true;
    return 1;
}
// how far an element that scrolls is scrolled; to < 0 only asks. An element's reveal scrolls its scroller just enough
int32_t uxr_form_scroll(int32_t id, const char* eid, int32_t to) {
    Form* f = form(id); if (!f || !f->doc || !eid) return 0; // ("" = the form itself)
    Rml::Element* e = find_el(f, eid); if (!e) return 0;
    if (to >= 0) { f->ctx->Update(); e->SetScrollTop((float)to); }
    return (int32_t)std::lround(e->GetScrollTop());
}
int32_t uxr_form_reveal(int32_t id, const char* eid) {
    Form* f = form(id); if (!f || !f->doc || !eid || !*eid) return 0;
    Rml::Element* e = find_el(f, eid); if (!e) return 0;
    f->ctx->Update();
    e->ScrollIntoView(Rml::ScrollIntoViewOptions(Rml::ScrollAlignment::Nearest, Rml::ScrollAlignment::Nearest, Rml::ScrollBehavior::Instant, Rml::ScrollParentage::Closest));
    return 1;
}

// the focused element's name= (else its data-list / -table / -tree / -canvas, else its id); "" = none
const char* uxr_form_focused_name(int32_t id) {
    Form* f = form(id); if (!f) return ret("");
    Rml::Element* e = f->ctx->GetFocusElement();
    if (!e || e == f->doc || e == f->ctx->GetRootElement()) return ret("");
    for (const char* a : {"name", "data-list", "data-table", "data-tree", "data-canvas"}) {
        std::string v = e->GetAttribute<Rml::String>(a, "");
        if (!v.empty()) return ret(v);
    }
    return ret(e->GetId());
}

// ---- the inspector (devtools): a form's elements by number (depth-first from the
// document, 1 = the first), their boxes, their properties, a property set live ----
static void tree_walk(Rml::Element* e, int depth, std::vector<std::pair<Rml::Element*, int>>& out) {
    for (int i = 0; i < e->GetNumChildren(); i++) {
        Rml::Element* c = e->GetChild(i);
        if (!c || c->GetTagName() == "#text") continue;
        out.push_back({c, depth});
        tree_walk(c, depth + 1, out);
    }
}
static std::vector<std::pair<Rml::Element*, int>> tree_of(Form* f) {
    std::vector<std::pair<Rml::Element*, int>> v;
    if (f && f->doc) tree_walk(f->doc, 0, v);
    return v;
}
static std::string el_label(Rml::Element* e) {
    std::string s = e->GetTagName();
    if (!e->GetId().empty()) s += "#" + e->GetId();
    std::string cls = e->GetClassNames();
    for (char& ch : cls) if (ch == ' ') ch = '.';
    if (!cls.empty()) s += "." + cls;
    std::string nm = e->GetAttribute<Rml::String>("name", "");
    if (!nm.empty()) s += "[name=" + nm + "]";
    return s;
}
const char* uxr_form_tree(int32_t id) {
    Form* f = form(id); if (!f || !f->doc) return ret("");
    auto v = tree_of(f);
    std::string o;
    for (size_t i = 0; i < v.size(); i++) {
        Rml::Element* e = v[i].first;
        Rml::Vector2f p = e->GetAbsoluteOffset(Rml::BoxArea::Border);
        Rml::Vector2f s = e->GetBox().GetSize(Rml::BoxArea::Border);
        o += std::to_string(i + 1) + "\t" + std::to_string(v[i].second) + "\t" + el_label(e) + "\t" +
             std::to_string((int)p.x) + "\t" + std::to_string((int)p.y) + "\t" + std::to_string((int)s.x) + "\t" +
             std::to_string((int)s.y) + "\t" + (e->IsVisible(true) ? "1" : "0") + "\n";
    }
    return ret(o);
}
int32_t uxr_form_el_at(int32_t id, int32_t x, int32_t y) {
    Form* f = form(id); if (!f || !f->doc) return 0;
    Rml::Element* hit = f->ctx->GetElementAtPoint(Rml::Vector2f((float)x, (float)y));
    while (hit && hit->GetTagName() == "#text") hit = hit->GetParentNode();
    if (!hit) return 0;
    auto v = tree_of(f);
    for (size_t i = 0; i < v.size(); i++) if (v[i].first == hit) return (int32_t)(i + 1);
    return 0;
}
static Rml::Element* el_nth(Form* f, int32_t n) {
    auto v = tree_of(f);
    return n >= 1 && n <= (int)v.size() ? v[n - 1].first : nullptr;
}
// "name\tvalue\tL" lines, A-Z: L = the element's own (a style sheet's rule for it, style= or
// the inspector), C = inherited, differing from the default; every = 1 adds the default ones (D)
const char* uxr_form_el_props(int32_t id, int32_t n, int32_t every) {
    Form* f = form(id); Rml::Element* e = f ? el_nth(f, n) : nullptr; if (!e) return ret("");
    std::vector<std::string> rows;
    for (Rml::PropertyId pid : Rml::StyleSheetSpecification::GetRegisteredProperties()) {
        const Rml::Property* p = e->GetProperty(pid); if (!p) continue;
        const std::string& nm = Rml::StyleSheetSpecification::GetPropertyName(pid);
        std::string val = p->ToString(), kind;
        if (val.empty()) continue;
        if (e->GetLocalProperty(pid)) kind = "L";
        else {
            const Rml::PropertyDefinition* d = p->definition;
            const Rml::Property* dv = d ? d->GetDefaultValue() : nullptr;
            kind = (dv && dv->ToString() == val) ? "D" : "C";
        }
        if (kind == "D" && !every) continue;
        if (p->unit == Rml::Unit::DP && val.size() > 2) val.replace(val.size() - 2, 2, "px"); // (as the form wrote it: dp is the scale's)
        rows.push_back(nm + "\t" + val + "\t" + kind);
    }
    std::sort(rows.begin(), rows.end());
    std::string o;
    for (auto& r : rows) o += r + "\n";
    return ret(o);
}
// element n's property name = value, live (value "" = take the element's own value away);
// 1 = taken
int32_t uxr_form_el_set(int32_t id, int32_t n, const char* name, const char* value) {
    Form* f = form(id); Rml::Element* e = f ? el_nth(f, n) : nullptr; if (!e || !name || !*name) return 0;
    bool ok = true;
    if (!value || !*value) e->RemoveProperty(name); else ok = e->SetProperty(name, css_px_to_dp(value));
    f->force = true;
    return ok ? 1 : 0;
}
// element n's markup as RML (its inner part)
const char* uxr_form_el_rml(int32_t id, int32_t n) {
    Form* f = form(id); Rml::Element* e = f ? el_nth(f, n) : nullptr;
    return ret(e ? e->GetInnerRML() : "");
}
const char* uxr_cursor(void) { return cursor_name.c_str(); }
void uxr_clipboard_in(const char* t) { clip_in = t ? t : ""; }
const char* uxr_clipboard_out(void) { std::string c = clip_out; clip_out.clear(); return ret(c); }

int32_t uxr_requests(void) { return (int32_t)requests.size(); }
int32_t uxr_request_kind(int32_t i) { return i >= 1 && i <= (int)requests.size() ? requests[i - 1].kind : 0; }
const char* uxr_request_name(int32_t i) { return ret(i >= 1 && i <= (int)requests.size() ? requests[i - 1].name : ""); }
const char* uxr_request_file(int32_t i) { return ret(i >= 1 && i <= (int)requests.size() ? requests[i - 1].file : ""); }
int32_t uxr_request_size(int32_t i) { return i >= 1 && i <= (int)requests.size() ? requests[i - 1].size : 0; }
int32_t uxr_request_weight(int32_t i) { return i >= 1 && i <= (int)requests.size() ? requests[i - 1].weight : 0; }
int32_t uxr_request_style(int32_t i) { return i >= 1 && i <= (int)requests.size() ? requests[i - 1].style : 0; }
void uxr_requests_clear(void) { requests.clear(); }

void uxr_font_add(const char* family, int32_t style, int32_t weight, int32_t size, intptr_t atlas, int32_t aw, int32_t ah,
                  const char* glyphs, int32_t n, int32_t ascent, int32_t descent, int32_t line_spacing, int32_t x_height,
                  int32_t ul_pos, int32_t ul_thick) {
    if (!ready && !uxr_init()) return;
    std::string fam = lower(trim(family ? family : ""));
    int wgt = weight >= 600 ? 700 : 400, st = style ? 1 : 0;
    Face* f = F->find(fam, st, wgt, size);
    if (!f) { F->faces.push_back(std::make_unique<Face>()); f = F->faces.back().get(); f->family = fam; f->style = st; f->weight = wgt; f->size = size; }
    else f->version++;
    f->aw = aw; f->ah = ah;
    f->rgba.assign((size_t)aw * ah * 4, 0);
    const uint32_t* src = (const uint32_t*)atlas;
    for (size_t k = 0; k < (size_t)aw * ah; k++) {
        uint8_t cov = (uint8_t)((src[k] >> 16) & 255); // red = coverage (white glyphs on black)
        f->rgba[k * 4] = f->rgba[k * 4 + 1] = f->rgba[k * 4 + 2] = f->rgba[k * 4 + 3] = cov;
    }
    f->glyphs.clear();
    for (int i = 0; i < n; i++) {
        const unsigned char* r = (const unsigned char*)glyphs + (size_t)i * 14;
        int32_t cp; int16_t v[5];
        memcpy(&cp, r, 4); memcpy(v, r + 4, 10);
        f->glyphs[(char32_t)cp] = Glyph{v[0], v[1], v[2], v[3], v[4]};
    }
    Rml::FontMetrics& m = f->metrics;
    m.size = size; m.ascent = (float)ascent; m.descent = (float)descent; m.line_spacing = (float)line_spacing;
    m.x_height = (float)x_height; m.underline_position = (float)ul_pos; m.underline_thickness = (float)std::max(1, ul_thick);
    m.has_ellipsis = f->glyphs.count(U'…') > 0;
    F->make_texture(f);
    fonts_changed = true;
    for (auto& g : forms) if (g) g->force = true;
}
int32_t uxr_fonts(void) { return F ? (int32_t)F->faces.size() : 0; }

// every form's scale: its lengths (written in px, kept as dp) times s. The fonts are asked for
// again at their new sizes; the forms lay out again on their next update.
void uxr_set_scale(float s) {
    if (!(s > 0)) s = 1;
    s = std::clamp(s, 0.25f, 8.f);
    if (s == ui_scale) return;
    ui_scale = s;
    if (!ready) return;
    F->faces.clear(); // (a built-in font's faces were drawn at the old scale)
    fonts_changed = true;
    for (auto& g : forms) if (g) { g->ctx->SetDensityIndependentPixelRatio(s); g->force = true; }
}
float uxr_scale(void) { return ui_scale; }

static HostImage host_image_of(intptr_t pixels, int32_t w, int32_t h) { // QB64's 0xAARRGGBB -> premultiplied RGBA
    HostImage im{w, h, std::vector<uint8_t>((size_t)w * h * 4)};
    const uint32_t* s = (const uint32_t*)pixels;
    for (size_t k = 0; k < (size_t)w * h; k++) {
        uint32_t p = s[k]; uint32_t a = p >> 24;
        im.rgba[k * 4] = (uint8_t)((((p >> 16) & 255) * a + 127) / 255);
        im.rgba[k * 4 + 1] = (uint8_t)((((p >> 8) & 255) * a + 127) / 255);
        im.rgba[k * 4 + 2] = (uint8_t)(((p & 255) * a + 127) / 255);
        im.rgba[k * 4 + 3] = (uint8_t)a;
    }
    return im;
}
void uxr_image_add(const char* name, intptr_t pixels, int32_t w, int32_t h) {
    host_images[name ? name : ""] = host_image_of(pixels, w, h);
    images_changed = true;
}
// a CANVAS's picture: its textures repainted where they are (the same size), else loaded again
void uxr_canvas_set(const char* name, intptr_t pixels, int32_t w, int32_t h) {
    if (!pixels || w < 1 || h < 1) return;
    std::string src = std::string("ux-canvas:") + (name ? name : "");
    auto old = host_images.find(src);
    bool fresh = old == host_images.end() || old->second.w != w || old->second.h != h;
    HostImage& im = host_images[src] = host_image_of(pixels, w, h);
    if (fresh) { images_changed = true; return; } // (its element asked for it and got nothing / another size)
    if (!R) return;
    for (auto& [tid, ts] : R->tex_src)
        if (ts == src) {
            auto t = R->texs.find(tid);
            if (t != R->texs.end() && t->second->w == w && t->second->h == h) { t->second->rgba = im.rgba; for (auto& g : forms) if (g) g->texDirty.insert(tid); }
        }
}

} // extern "C"
