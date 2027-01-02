// ux_events.cpp - a form's events, queued for the program.
//
// One capture-phase listener on the document sees every click, change, focus and blur.
//   click  on a button, a link, or anything with action= : CLICK (no action / "button"),
//          SUBMIT, CANCEL, RESET (the form's first values come back), CLOSE, or ACTION
//          (any other action - the program's host decides what it means; value = the action)
//   change on a range being dragged or a text field being typed in: INPUT (live); the
//          CHANGE follows when it is committed - the mouse lets go, the field loses the
//          keyboard, or Enter. Checkboxes, radios and selects: CHANGE at once.
//   focus  FOCUS
// For the host (UX_poll% hands them to UX_host_status / UX_host_sound, the program never sees them):
//   STATUS the hovered element's status= (or its nearest ancestor's) changed; value = the text
//   SOUND  a click on an element with sound= (or inside one); value = the name
// target: the element's name=, else its value binding, else its id, else its action - upper-case.
// value:  the bound value as text (or the element's value=), the action for ACTION.
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <ctime>
#include <filesystem>
#include <sys/stat.h>
#include <cstdlib>
#include <cctype>
#include <deque>
#include <map>
#include <random>
#include <memory>

namespace ux {

std::string ux_model_value_text(int id, const std::string& name, bool* found);
std::string ux_model_default_text(int id, const std::string& name, bool* found);
void ux_model_reset(int id);
bool ux_model_form_set(int id, const std::string& name, const std::string& v); // the form set it (a LIST): a change

enum { EV_CHANGE = 1, EV_INPUT, EV_CLICK, EV_SUBMIT, EV_CANCEL, EV_FOCUS, EV_OPEN, EV_CLOSE, EV_CANVAS, EV_ACTION, EV_RESET, EV_STATUS, EV_SOUND, EV_ASK, EV_PICK, EV_BROWSE, EV_KEYNAME, EV_HOVER, EV_ORDER };

struct Event { int kind = 0; std::string target, value, bound, label, detail; int x = 0, y = 0, button = 0; };
// bound: the value binding; its value is read when the program takes the event, because this
// listener (capture phase) runs before RmlUi's own controller has stored the new value

struct Listener;
struct Events {
    std::deque<Event> queue;
    Event current;
    Rml::ElementDocument* doc = nullptr;
    std::unique_ptr<Listener> listener;
    std::vector<Rml::ObserverPtr<Rml::Element>> pending; // live INPUT sent, CHANGE not yet
                                        // (observed: data-for can remove an element)
    int result = 0;                     // 1 submitted, 2 cancelled, 3 closed
    std::string status;                 // the status text last sent
    Rml::ObserverPtr<Rml::Element> asking; // the control an ASK is for (uxr_form_answer)
    Rml::ObserverPtr<Rml::Element> hov;    // the hover element (data-hover) the mouse is over: HOVER ENTER / LEAVE
    Rml::ObserverPtr<Rml::Element> last;   // the value keys' double-click: the last press's control,
    bool last_beside = false;              // on its value?, when, where (a slider stops RmlUi's own
    double last_t = 0; float last_x = 0, last_y = 0; // dblclick: its track takes the press)
    Rml::ObserverPtr<Rml::Element> spin;   // a number box's up / down button held down: repeats
    int spin_dir = 0, spin_mods = 0;       // +1 up / -1 down, Shift (x10)
    double spin_next = 0;                  // when it steps again
    Rml::ObserverPtr<Rml::Element> tip_of; // tooltips: the hovered element with title=, since when,
    double tip_since = 0;                  // the mouse, a press on it (no bubble until it is left),
    float tip_x = 0, tip_y = 0;            // the bubble shown
    bool tip_pressed = false;
    Rml::ObserverPtr<Rml::Element> tip;
    std::vector<Rml::ObserverPtr<Rml::Element>> menus; // the popup menus open (one, for now)
    Rml::ObserverPtr<Rml::Element> col;    // a TABLE header's right edge dragged: its start x and
    float col_x0 = 0, col_w0 = 0, col_t0 = 0; // width, the table's; moved (the click after it does not sort)
    bool col_moved = false;
    std::string menu_shut; double menu_shut_t = 0;     // the menu a press outside just closed
    struct View { bool fit = true; float z = 1, ox = 0, oy = 0; std::string shown; int lx = -1 << 30, ly = -1 << 30; float split = -1; };
    std::map<std::string, View> views;     // CANVAS: each one's zoom / pan (fit = the picture fits the box), the
    Rml::ObserverPtr<Rml::Element> cv;     // style last set, the pixel last sent; the canvas under the mouse /
    int cv_buttons = 0;                    // pressed (held: DRAG until let go), the buttons last frame,
    bool cv_held = false, cv_pan = false, cv_pan_moved = false; // a middle-button pan
    float pan_x0 = 0, pan_y0 = 0, pan_ox0 = 0, pan_oy0 = 0;
    Rml::ObserverPtr<Rml::Element> win;    // a window (<dialog> / <panel>) dragged: 1 = moved by its bar, else
    Rml::ObserverPtr<Rml::Element> ord, ord_item; // reorder=: the list whose item a .ux-grip drags, that item,
    int ord_from = 0, ord_to = 0; bool ord_moved = false; float ord_y0 = 0; // its place, the one under the mouse (1 = the top)
    int win_mode = 0, zc = 0;              // its edges resized (2 left 4 right 8 top 16 bottom); the z counter
    float win_x0 = 0, win_y0 = 0, win_l0 = 0, win_t0 = 0, win_w0 = 0, win_h0 = 0;
};

static std::map<int, std::unique_ptr<Events>> all;
static std::map<int, bool> value_keys;     // forms whose controls take the value keys (uxr_form_value_keys)

static std::string upper(std::string s) { for (auto& c : s) c = (char)std::toupper((unsigned char)c); return s; }
static std::string lower(std::string s) { for (auto& c : s) c = (char)std::tolower((unsigned char)c); return s; }

static std::string attr(Rml::Element* e, const char* name) { return e->GetAttribute<Rml::String>(name, ""); }

static std::string binding(Rml::Element* e) {
    std::string b = attr(e, "data-value");
    if (b.empty()) b = attr(e, "data-checked");
    if (b.empty()) b = attr(e, "data-list"); // (a LIST)
    if (b.empty()) b = attr(e, "data-table"); // (a TABLE)
    if (b.empty()) b = attr(e, "data-tree"); // (a TREE)
    return b;
}

static std::string target_of(Rml::Element* e) {
    std::string t = attr(e, "name");
    if (t.empty()) t = binding(e);
    if (t.empty()) t = attr(e, "data-browser"); // (a BROWSER: its OPEN / CLICK)
    if (t.empty()) t = e->GetId();
    if (t.empty()) t = attr(e, "action");
    if (t.empty()) t = e->GetTagName();
    return upper(t);
}

// a field whose change events are live while it is worked (range dragged, text typed)
static bool is_live(Rml::Element* e) {
    std::string tag = e->GetTagName();
    if (tag == "textarea") return true;
    if (tag != "input") return false;
    std::string ty = lower(attr(e, "type"));
    return ty.empty() || ty == "text" || ty == "password" || ty == "range" || ty == "number" ||
           ty == "search" || ty == "email" || ty == "url";
}

// ---- the value keys (uxr_form_value_keys): a host's conventions for value controls -
//   wheel over a slider / number box (or the value shown beside it): +/- one step, x10 with
//   Shift; over a select: the choice before / after, up to its ends (<select wheel-round>: round). Middle-click: the control's first value
//   (a COLOR, a role=segmented row and a check box too: middle_reset);
//   a double-click on a slider: the same. A double-click on the value beside a slider: ASK
//   (the host asks for a number: UX_poll% -> UX_host_ask$ -> uxr_form_answer).
static bool is_value_input(Rml::Element* e) {
    if (e->GetTagName() != "input") return false;
    std::string ty = lower(attr(e, "type"));
    return ty == "range" || ty == "number" || e->IsClassSet("ux-number-field") || e->IsClassSet("ux-number"); // (the converter's number box)
}

// a COLOR's field (<input type=color>: <span class=ux-color> a swatch button, the field)
// when b is its swatch
static Rml::Element* swatch_field(Rml::Element* b) {
    for (Rml::Element* e = b; e; e = e->GetParentNode()) {
        if (e->IsClassSet("ux-swatch")) {
            Rml::Element* p = e->GetParentNode();
            if (!p) return nullptr;
            for (int i = 0; i < p->GetNumChildren(); i++)
                if (p->GetChild(i)->IsClassSet("ux-color-field")) return p->GetChild(i);
            return nullptr;
        }
        if (e->GetTagName() == "body") break;
    }
    return nullptr;
}

static double now_s() { return Rml::GetSystemInterface() ? Rml::GetSystemInterface()->GetElapsedTime() : 0; }

// popup menus (<menu id> -> div.ux-menu): open at x, y (kept in the form by ux_events_tick)
static void menus_close(Events* E) {
    for (auto& m : E->menus) if (Rml::Element* e = m.get()) e->SetClass("ux-open", false);
    E->menus.clear();
}
static Rml::Element* menu_named(Events* E, const std::string& name) {
    if (!E->doc || name.empty()) return nullptr;
    Rml::Element* m = E->doc->GetElementById(name);
    return m && m->IsClassSet("ux-menu") && !m->IsClassSet("ux-submenu") ? m : nullptr;
}
static void menu_open(Events* E, Rml::Element* m, float x, float y) {
    menus_close(E);
    m->SetClass("ux-open", true);
    m->SetAttribute("data-want", std::to_string((int)x) + " " + std::to_string((int)y));
    m->SetAttribute("data-at", "");
    m->SetProperty("left", std::to_string((int)x) + "px");
    m->SetProperty("top", std::to_string((int)y) + "px");
    E->menus.push_back(m->GetObserverPtr());
}
static Rml::Element* up_with(Rml::Element* e, Rml::Element* stop, const char* a) {
    for (; e && e != stop; e = e->GetParentNode()) if (e->HasAttribute(a)) return e;
    return nullptr;
}

// ---- LIST (<select size=N> / multiple -> div.ux-list of div.ux-opt): the value is the chosen
// option's value, with multiple the chosen values joined by | (in the list's order)
static void push(Events* E, int kind, Rml::Element* e, const std::string& value);

// ---------------------------------------------------------------- CANVAS
static Rml::Element* canvas_of(Rml::Element* e, Rml::Element* stop) {
    for (; e && e != stop; e = e->GetParentNode()) if (e->IsClassSet("ux-canvas") && e->HasAttribute("data-canvas")) return e;
    return nullptr;
}
// its picture placed: fitted (whole pixels when pixelated and 1:1 or more) or as zoomed / panned
static void canvas_layout(Events* E, Rml::Element* c) {
    std::string nm = attr(c, "data-canvas");
    auto& v = E->views[nm];
    Rml::Element* img = c->GetFirstChild();
    if (!img) return;
    int iw = 0, ih = 0;
    std::string st;
    if (!ux_canvas_size(nm, iw, ih)) st = "none";
    else {
        Rml::Vector2f b = c->GetBox().GetSize(Rml::BoxArea::Content);
        if (v.fit && b.x > 0 && b.y > 0) {
            v.z = std::min(b.x / iw, b.y / ih);
            if (c->HasAttribute("data-pixelated") && v.z >= 1) v.z = std::floor(v.z);
            v.ox = std::floor((b.x - iw * v.z) / 2); v.oy = std::floor((b.y - ih * v.z) / 2);
        }
        st = std::to_string((int)std::lround(v.ox)) + " " + std::to_string((int)std::lround(v.oy)) + " " +
            std::to_string((int)std::lround(iw * v.z)) + " " + std::to_string((int)std::lround(ih * v.z)) + " " + std::to_string(v.split);
    }
    if (st == v.shown) return;
    v.shown = st;
    if (st == "none") { img->SetProperty("display", "none"); return; }
    int l, t, w, h;
    if (sscanf(st.c_str(), "%d %d %d %d", &l, &t, &w, &h) != 4) return;
    img->SetProperty("display", "block");
    img->SetProperty("left", std::to_string(l) + "px"); img->SetProperty("top", std::to_string(t) + "px");
    img->SetProperty("width", std::to_string(w) + "px"); img->SetProperty("height", std::to_string(h) + "px");
    // the before | after line (uxr_form_canvas_split): drawn here, not in the picture, so it is whole at every zoom
    Rml::Element* sp = c->GetNumChildren() > 1 ? c->GetChild(1) : nullptr;
    if (v.split < 0) { if (sp) sp->SetProperty("display", "none"); return; }
    if (!sp) {
        Rml::ElementPtr e = E->doc->CreateElement("div"); e->SetClass("ux-canvas-split", true);
        std::string grip;
        for (int y = -3; y <= 3; y++) grip += "<div class=\"ux-canvas-grip\"></div>";
        e->SetInnerRML(grip);
        sp = c->AppendChild(std::move(e));
    }
    const int u = std::max(1, (int)std::lround(ui_scale)), x = l + (int)std::lround(w * std::min(v.split, 1.f)) - u / 2;
    auto px = [](int n) { return std::to_string(n) + "px"; };
    sp->SetProperty("display", "block"); sp->SetProperty("left", px(x)); sp->SetProperty("top", px(t));
    sp->SetProperty("width", px(u)); sp->SetProperty("height", px(h));
    for (int i = 0; i < sp->GetNumChildren(); i++) { // its handle, a diamond
        Rml::Element* g = sp->GetChild(i); const int k = 3 - std::abs(i - 3);
        g->SetProperty("left", px(-k * u)); g->SetProperty("top", px(h / 2 + (i - 3) * u));
        g->SetProperty("width", px((2 * k + 1) * u)); g->SetProperty("height", px(u));
    }
}
static void canvas_px(Events* E, Rml::Element* c, float mx, float my, int& x, int& y) { // the mouse in picture px
    auto& v = E->views[attr(c, "data-canvas")];
    Rml::Vector2f o = c->GetAbsoluteOffset(Rml::BoxArea::Content);
    float z = v.z > 0 ? v.z : 1;
    x = (int)std::floor((mx - o.x - v.ox) / z); y = (int)std::floor((my - o.y - v.oy) / z);
}
static int button_no(int bits) { return bits & 1 ? 1 : bits & 2 ? 2 : bits & 4 ? 3 : 0; } // 1 left 2 right 3 middle
static void canvas_send(Events* E, Rml::Element* c, const char* what, int x, int y, int button) {
    Event ev; ev.kind = EV_CANVAS; ev.target = attr(c, "data-canvas"); ev.value = what; ev.x = x; ev.y = y; ev.button = button;
    E->queue.push_back(ev);
    if (E->queue.size() > 1000) E->queue.pop_front();
}
// the mouse over / pressed on a CANVAS: DOWN, DRAG (a new pixel, held), UP, MOVE (a new pixel), LEAVE;
// the middle button on a zoomable one pans it (a click without moving fits it again)
static void canvas_mouse(Events* E, Rml::Element* hover, float mx, float my, int buttons) {
    Rml::Element* over = hover ? canvas_of(hover, E->doc) : nullptr;
    int was = E->cv_buttons; E->cv_buttons = buttons;
    Rml::Element* cv = E->cv.get();
    int x = 0, y = 0;
    if (E->cv_pan) {
        if (!cv || !(buttons & 4)) {
            if (cv && !E->cv_pan_moved) { E->views[attr(cv, "data-canvas")].fit = true; canvas_layout(E, cv); }
            E->cv_pan = false;
            if (cv) E->views[attr(cv, "data-canvas")].lx = -1 << 30;
            if (cv && over != cv) canvas_send(E, cv, "LEAVE", -1, -1, 0);
            E->cv = over ? over->GetObserverPtr() : nullptr;
            return;
        }
        auto& v = E->views[attr(cv, "data-canvas")];
        if (std::fabs(mx - E->pan_x0) > 2 || std::fabs(my - E->pan_y0) > 2) E->cv_pan_moved = true;
        if (E->cv_pan_moved) { v.fit = false; v.ox = E->pan_ox0 + mx - E->pan_x0; v.oy = E->pan_oy0 + my - E->pan_y0; canvas_layout(E, cv); }
        return;
    }
    if (cv && E->cv_held) {
        auto& v = E->views[attr(cv, "data-canvas")];
        canvas_px(E, cv, mx, my, x, y);
        if (!(buttons & was)) { // the button that pressed it let go
            canvas_send(E, cv, "UP", x, y, button_no(was & ~buttons));
            E->cv_held = false; v.lx = v.ly = -1 << 30;
            if (over != cv) canvas_send(E, cv, "LEAVE", -1, -1, 0); // (let go off it)
            E->cv = over ? over->GetObserverPtr() : nullptr;
            return;
        }
        if (x != v.lx || y != v.ly) { v.lx = x; v.ly = y; canvas_send(E, cv, "DRAG", x, y, button_no(buttons)); }
        return;
    }
    if (over && buttons && !was) {
        auto& v = E->views[attr(over, "data-canvas")];
        if (buttons == 4 && over->HasAttribute("data-zoomable")) {
            E->cv = over->GetObserverPtr(); E->cv_pan = true; E->cv_pan_moved = false;
            E->pan_x0 = mx; E->pan_y0 = my; E->pan_ox0 = v.ox; E->pan_oy0 = v.oy;
            return;
        }
        canvas_px(E, over, mx, my, x, y);
        E->cv = over->GetObserverPtr(); E->cv_held = true; v.lx = x; v.ly = y;
        canvas_send(E, over, "DOWN", x, y, button_no(buttons));
        return;
    }
    if (over != cv) {
        if (cv) { E->views[attr(cv, "data-canvas")].lx = -1 << 30; canvas_send(E, cv, "LEAVE", -1, -1, 0); }
        E->cv = over ? over->GetObserverPtr() : nullptr;
    }
    if (over && !buttons) {
        auto& v = E->views[attr(over, "data-canvas")];
        canvas_px(E, over, mx, my, x, y);
        if (x != v.lx || y != v.ly) { v.lx = x; v.ly = y; canvas_send(E, over, "MOVE", x, y, 0); }
    }
}
// the wheel over a zoomable CANVAS: zoom about the mouse (pixelated: whole steps from 1:1 up)
static bool canvas_wheel(Events* E, Rml::Element* hover, float dy) {
    Rml::Element* c = canvas_of(hover, E->doc);
    if (!c || !c->HasAttribute("data-zoomable")) return false;
    auto& v = E->views[attr(c, "data-canvas")];
    int iw, ih;
    if (!ux_canvas_size(attr(c, "data-canvas"), iw, ih)) return true;
    Rml::Vector2f o = c->GetAbsoluteOffset(Rml::BoxArea::Content);
    float px = E->tip_x - o.x, py = E->tip_y - o.y, z = v.z > 0 ? v.z : 1, nz;
    float u = (px - v.ox) / z, w = (py - v.oy) / z;
    if (c->HasAttribute("data-pixelated") && (dy < 0 ? z >= 1 : z > 1)) nz = dy < 0 ? std::floor(z) + 1 : std::ceil(z) - 1;
    else nz = dy < 0 ? z * 1.25f : z / 1.25f;
    nz = std::clamp(nz, 0.05f, 64.f);
    v.fit = false; v.z = nz; v.ox = px - u * nz; v.oy = py - w * nz;
    canvas_layout(E, c);
    return true;
}

static Rml::Element* list_of(Rml::Element* e) {
    for (; e; e = e->GetParentNode()) { if (e->IsClassSet("ux-list")) return e; if (e->GetTagName() == "body") break; }
    return nullptr;
}
static void list_opts(Rml::Element* l, std::vector<Rml::Element*>& v) { // its rows that can be chosen
    v.clear();
    for (int i = 0; i < l->GetNumChildren(); i++) { Rml::Element* o = l->GetChild(i); if (o->IsClassSet("ux-opt") && !o->HasAttribute("disabled")) v.push_back(o); }
}
static std::vector<std::string> split_bar(const std::string& s) {
    std::vector<std::string> r; std::string t;
    if (s.empty()) return r;
    for (char c : s) { if (c == '|') { r.push_back(t); t.clear(); } else t += c; }
    r.push_back(t);
    return r;
}
static void list_show(Rml::Element* l, const std::string& v) { // the rows chosen = the value
    std::vector<std::string> on = split_bar(v);
    bool multi = l->IsClassSet("ux-multi");
    for (int i = 0; i < l->GetNumChildren(); i++) {
        Rml::Element* o = l->GetChild(i);
        if (!o->IsClassSet("ux-opt")) continue;
        std::string ov = o->GetAttribute<Rml::String>("data-opt", "");
        bool sel = multi ? std::find(on.begin(), on.end(), ov) != on.end() : (!v.empty() && ov == v);
        o->SetClass("ux-sel", sel);
    }
    l->SetAttribute("data-shown", v);
}
static void list_pick(int id, Events* E, Rml::Element* l, const std::vector<Rml::Element*>& opts, int at, bool shift, bool ctrl, bool toggle) {
    if (at < 0 || at >= (int)opts.size()) return;
    std::string name = attr(l, "data-list");
    bool found = false;
    std::string cur = ux_model_value_text(id, name, &found), nv;
    if (!l->IsClassSet("ux-multi")) nv = attr(opts[at], "data-opt");
    else {
        int anchor = std::atoi(attr(l, "data-anchor").c_str());
        std::vector<std::string> on = split_bar(cur);
        std::vector<bool> pick(opts.size(), false);
        for (size_t i = 0; i < opts.size(); i++) pick[i] = std::find(on.begin(), on.end(), attr(opts[i], "data-opt")) != on.end();
        if (shift && anchor >= 0 && anchor < (int)opts.size()) { // a range from the anchor (Ctrl: added to the rest)
            if (!ctrl) std::fill(pick.begin(), pick.end(), false);
            for (int i = std::min(anchor, at); i <= std::max(anchor, at); i++) pick[i] = true;
        } else if (toggle) { pick[at] = !pick[at]; l->SetAttribute("data-anchor", std::to_string(at)); }
        else if (!ctrl) { std::fill(pick.begin(), pick.end(), false); pick[at] = true; l->SetAttribute("data-anchor", std::to_string(at)); }
        for (size_t i = 0; i < opts.size(); i++) if (pick[i]) nv += (nv.empty() ? "" : "|") + attr(opts[i], "data-opt");
    }
    l->SetAttribute("data-cur", std::to_string(at));
    opts[at]->ScrollIntoView(Rml::ScrollIntoViewOptions(Rml::ScrollAlignment::Nearest, Rml::ScrollAlignment::Nearest, Rml::ScrollBehavior::Instant, Rml::ScrollParentage::Closest));
    if (!found || nv == cur) { list_show(l, cur); return; }
    if (ux_model_form_set(id, name, nv)) push(E, EV_CHANGE, l, nv);
    list_show(l, nv);
}



// ---- WINDOWS (<dialog> / <panel> -> div.ux-window: a bar, a close button, its body; a modal one
// has a div.ux-backdrop before it): shown / hidden, raised on a press, moved by the bar, resized
// by the edges (resizable), folded to the bar by a double-click on it, kept in the form
static Rml::Element* window_of(Rml::Element* e) {
    for (; e; e = e->GetParentNode()) { if (e->IsClassSet("ux-window")) return e; if (e->GetTagName() == "body") break; }
    return nullptr;
}
static bool within_class(Rml::Element* e, Rml::Element* stop, const char* cls) {
    for (; e && e != stop; e = e->GetParentNode()) if (e->IsClassSet(cls)) return true;
    return false;
}
static Rml::Element* backdrop_of(Events* E, Rml::Element* w) {
    if (!E->doc) return nullptr;
    Rml::ElementList bs; E->doc->QuerySelectorAll(bs, "div.ux-backdrop");
    for (Rml::Element* b : bs) if (attr(b, "data-backdrop") == w->GetId()) return b;
    return nullptr;
}
static void win_raise(Events* E, Rml::Element* w) {
    if (!E->doc) return;
    if (!w->IsClassSet("ux-front")) {
        Rml::ElementList ws; E->doc->QuerySelectorAll(ws, "div.ux-window.ux-front");
        for (Rml::Element* o : ws) o->SetClass("ux-front", false);
        w->SetClass("ux-front", true);
    }
    int k = std::min(++E->zc, 390);
    bool modal = w->IsClassSet("ux-modal");
    int z = modal ? 800 + 2 * (k % 50) : 10 + k; // (modal: below the menus at 900)
    w->SetProperty("z-index", std::to_string(z));
    if (modal) if (Rml::Element* b = backdrop_of(E, w)) b->SetProperty("z-index", std::to_string(z - 1));
}
static void win_show(Events* E, Rml::Element* w, bool show, bool tell) {
    if (w->IsClassSet("ux-open") == show) return;
    w->SetClass("ux-open", show);
    if (Rml::Element* b = backdrop_of(E, w)) b->SetClass("ux-open", show);
    if (show) { if (!w->HasAttribute("data-placed")) w->SetClass("ux-unplaced", true); win_raise(E, w); }
    else w->SetClass("ux-front", false);
    if (tell) { Event x; x.kind = show ? EV_OPEN : EV_CLOSE; x.target = upper(w->GetId()); E->queue.push_back(x); }
}
// the user closes it (its x, Esc): CLOSE (UX_run%'s window: the form's result too)
static void win_close_user(Events* E, Rml::Element* w, bool esc) {
    if (w->IsClassSet("ux-run")) {
        Event x; x.kind = esc ? EV_CANCEL : EV_CLOSE; x.target = upper(w->GetId()); E->queue.push_back(x);
        E->result = esc ? 2 : 3;
        return;
    }
    win_show(E, w, false, true);
}
static float bar_h(Rml::Element* w) {
    Rml::Element* b = w->GetNumChildren() ? w->GetChild(0) : nullptr;
    return b ? b->GetBox().GetSize(Rml::BoxArea::Border).y : 16.f;
}
// left / top kept so its bar stays in the form (40 px of it at least)
static void win_put(Events* E, Rml::Element* w, float l, float t) {
    Rml::Vector2i d = E->doc && E->doc->GetContext() ? E->doc->GetContext()->GetDimensions() : Rml::Vector2i(4096, 4096);
    float wd = w->GetBox().GetSize(Rml::BoxArea::Border).x;
    Rml::Vector2f po(0, 0); // (left / top are its offset parent's: kept in the form's own px)
    if (Rml::Element* op = w->GetOffsetParent()) po = op->GetAbsoluteOffset(Rml::BoxArea::Padding);
    const float keep = 40.f * ui_scale;
    l = std::clamp(l, std::min(keep - wd, 0.f) - po.x, std::max(0.f, (float)d.x - keep) - po.x);
    t = std::clamp(t, -po.y, std::max(0.f, (float)d.y - bar_h(w)) - po.y);
    std::string L = std::to_string((int)std::lround(l)) + "px", T = std::to_string((int)std::lround(t)) + "px";
    if (attr(w, "data-at") != L + " " + T) { w->SetProperty("left", L); w->SetProperty("top", T); w->SetAttribute("data-at", L + " " + T); }
}
static int win_edges(Rml::Element* w, float mx, float my) { // the edges under the mouse (resizable ones)
    if (!w->HasAttribute("data-resizable")) return 0;
    Rml::Vector2f o = w->GetAbsoluteOffset(Rml::BoxArea::Border), sz = w->GetBox().GetSize(Rml::BoxArea::Border);
    int m = 0; const float k = ui_scale;
    if (mx < o.x + 5 * k) m |= 2; else if (mx > o.x + sz.x - 6 * k) m |= 4;
    if (!w->IsClassSet("ux-min")) { if (my < o.y + 3 * k) m |= 8; else if (my > o.y + sz.y - 6 * k) m |= 16; }
    return m;
}
static const char* edge_cursor(int m) {
    if (m == (2 | 8) || m == (4 | 16)) return "nwse-resize";
    if (m == (4 | 8) || m == (2 | 16)) return "nesw-resize";
    if (m & 6) return "ew-resize";
    if (m & 24) return "ns-resize";
    return "";
}
static void win_fold(Rml::Element* w) { // a double-click on the bar: folded to it / back
    bool fold = !w->IsClassSet("ux-min");
    if (fold) {
        const Rml::Property* p = w->GetLocalProperty("height");
        w->SetAttribute("data-h", p ? p->ToString() : std::string(""));
        w->SetProperty("height", "auto");
    } else {
        std::string h = attr(w, "data-h");
        if (h.empty()) w->RemoveProperty("height"); else w->SetProperty("height", h);
    }
    w->SetClass("ux-min", fold);
}

static Rml::Element* top_modal(Events* E) { // the open modal window on top (Esc closes it)
    if (!E->doc) return nullptr;
    Rml::ElementList ws; E->doc->QuerySelectorAll(ws, "div.ux-window.ux-modal.ux-open");
    Rml::Element* best = nullptr; float bz = -1;
    for (Rml::Element* w : ws) { float z = w->GetProperty<float>("z-index"); if (z >= bz) { bz = z; best = w; } }
    return best;
}
static Rml::Element* window_named(Events* E, const std::string& name) {
    if (!E->doc || name.empty()) return nullptr;
    Rml::ElementList ws; E->doc->QuerySelectorAll(ws, "div.ux-window");
    for (Rml::Element* w : ws) if (upper(w->GetId()) == upper(name)) return w;
    return nullptr;
}
// placed once it has a size: x / y, else centred in the form; kept in it
static void windows_place(Events* E) {
    if (!E->doc) return;
    Rml::Vector2i d = E->doc->GetContext() ? E->doc->GetContext()->GetDimensions() : Rml::Vector2i(0, 0);
    Rml::ElementList ws; E->doc->QuerySelectorAll(ws, "div.ux-window.ux-open");
    for (Rml::Element* w : ws) {
        if (w->HasAttribute("data-placed")) continue;
        Rml::Vector2f sz = w->GetBox().GetSize(Rml::BoxArea::Border);
        if (sz.x <= 0 || d.x <= 0) continue;
        Rml::Vector2f po(0, 0);
        if (Rml::Element* op = w->GetOffsetParent()) po = op->GetAbsoluteOffset(Rml::BoxArea::Padding);
        float l = w->HasAttribute("data-x") ? std::floor((float)std::atof(attr(w, "data-x").c_str()) * ui_scale) : std::floor((d.x - sz.x) / 2);
        float tp = w->HasAttribute("data-y") ? std::floor((float)std::atof(attr(w, "data-y").c_str()) * ui_scale) : std::floor((d.y - sz.y) / 2);
        win_put(E, w, l - po.x, std::max(0.f, tp) - po.y);
        w->SetAttribute("data-placed", "1");
        w->SetClass("ux-unplaced", false);
        if (!w->HasAttribute("data-raised")) { w->SetAttribute("data-raised", "1"); win_raise(E, w); } // (open from the start: the last one in front)
    }
}

static std::string accept_patterns(const std::string& a);
// ---- BROWSER (<browser> -> div.ux-browser: a path bar, places, the files as a LIST keyed by
// path): the folder is listed here when its path / filter / view / sort changes
static std::vector<std::pair<std::string, std::string>> host_places; // the program's places (uxr_browser_place)
static Rml::Element* browser_of(Rml::Element* e) {
    for (; e; e = e->GetParentNode()) { if (e->IsClassSet("ux-browser")) return e; if (e->GetTagName() == "body") break; }
    return nullptr;
}
static Rml::Element* browser_part(Rml::Element* b, const char* cls) {
    Rml::ElementList v; b->GetElementsByClassName(v, cls);
    return v.empty() ? nullptr : v[0];
}
static std::string home_dir() {
    const char* h = std::getenv("HOME");
    if (!h || !*h) h = std::getenv("USERPROFILE");
    return h ? h : "";
}
static std::string norm_path(std::string p, const std::string& base = "") { // absolute (a relative one from base,
    if (p.empty()) return p;                                                  // else the working folder), "/"
    if (p[0] == '~') p = home_dir() + p.substr(1);                            // separators, no trailing "/" (but the root's)
    std::error_code ec;
    std::filesystem::path fp(p);
    if (!fp.is_absolute() && !base.empty()) fp = std::filesystem::path(base) / fp;
    if (!fp.is_absolute()) { auto a = std::filesystem::absolute(fp, ec); if (!ec) fp = a; }
    std::string r = fp.lexically_normal().generic_string();
    while (r.size() > 1 && r.back() == '/' && !(r.size() == 3 && r[1] == ':')) r.pop_back();
    return r;
}
static std::string parent_path(const std::string& p) {
    std::string r = std::filesystem::path(p).parent_path().generic_string();
    if (r.size() == 2 && r[1] == ':') r += "/";
    return r.empty() ? p : r;
}
static bool is_dir(const std::string& p) { std::error_code ec; return !p.empty() && std::filesystem::is_directory(p, ec); }
static bool glob_match(const char* p, const char* s) { // * and ?, case already folded
    for (; *p; p++, s++) {
        if (*p == '*') { while (p[1] == '*') p++; if (!p[1]) return true; for (; *s; s++) if (glob_match(p + 1, s)) return true; return false; }
        if (!*s || (*p != '?' && *p != *s)) return false;
    }
    return !*s;
}
static int natural_cmp(const std::string& a, const std::string& b) { // case folded, digit runs as numbers
    size_t i = 0, j = 0;
    while (i < a.size() && j < b.size()) {
        if (isdigit((unsigned char)a[i]) && isdigit((unsigned char)b[j])) {
            size_t i2 = i, j2 = j;
            while (i2 < a.size() && a[i2] == '0') i2++;
            while (j2 < b.size() && b[j2] == '0') j2++;
            size_t ie = i2, je = j2;
            while (ie < a.size() && isdigit((unsigned char)a[ie])) ie++;
            while (je < b.size() && isdigit((unsigned char)b[je])) je++;
            if (ie - i2 != je - j2) return ie - i2 < je - j2 ? -1 : 1;
            int c = a.compare(i2, ie - i2, b, j2, je - j2);
            if (c) return c;
            i = ie; j = je; continue;
        }
        int x = tolower((unsigned char)a[i]), y = tolower((unsigned char)b[j]);
        if (x != y) return x < y ? -1 : 1;
        i++; j++;
    }
    return (a.size() - i) == (b.size() - j) ? 0 : (a.size() - i) < (b.size() - j) ? -1 : 1;
}
static std::string esc_rml(const std::string& t) {
    std::string r;
    for (char c : t) { if (c == '&') r += "&amp;"; else if (c == '<') r += "&lt;"; else if (c == '>') r += "&gt;"; else if (c == '"') r += "&quot;"; else r += c; }
    return r;
}
static std::string size_text(long long n) {
    char b[32];
    if (n < 1024) std::snprintf(b, sizeof b, "%lld B", n);
    else if (n < 1024LL * 1024) std::snprintf(b, sizeof b, "%.0f KB", n / 1024.0);
    else if (n < 1024LL * 1024 * 1024) std::snprintf(b, sizeof b, "%.1f MB", n / 1048576.0);
    else std::snprintf(b, sizeof b, "%.1f GB", n / 1073741824.0);
    return b;
}
static bool is_picture(const std::string& ext) {
    return ext == ".png" || ext == ".jpg" || ext == ".jpeg" || ext == ".bmp" || ext == ".gif" || ext == ".tga" || ext == ".draw";
}
// to another folder (a click on a crumb / place / the up button / a folder; Backspace): OPEN
static void browser_go(Events* E, Rml::Element* b, const std::string& path, bool tell) {
    std::string p = norm_path(path, attr(b, "data-path")); // (a relative one: from the folder shown)
    if (!is_dir(p) || p == attr(b, "data-path")) return;
    b->SetAttribute("data-path", p);
    if (tell) { Event x; x.kind = EV_OPEN; x.target = target_of(b); x.value = p; E->queue.push_back(x); }
}
static void browser_fill(int id, Rml::Element* b) {
    bool found = false;
    std::string name = attr(b, "data-browser"), v = ux_model_value_text(id, name, &found);
    // the program set a path in another folder: go there
    if (found && attr(b, "data-vseen") != v) {
        b->SetAttribute("data-vseen", v);
        std::vector<std::string> on = split_bar(v);
        if (!on.empty() && !on[0].empty()) { std::string pp = parent_path(norm_path(on[0])); if (is_dir(pp)) b->SetAttribute("data-path", pp); }
    }
    std::string path = attr(b, "data-path");
    if (!b->HasAttribute("data-filled")) { // the first time: a relative path= is from the form's folder
        Rml::ElementDocument* d = b->GetOwnerDocument();
        std::string url = d ? d->GetSourceURL() : "";
        if (url.size() > 1 && url[1] == '|') url[1] = ':'; // (a drive, as RmlUi keeps it: doc_url)
        path = norm_path(path.empty() ? "." : path, url.empty() ? "" : std::filesystem::path(url).parent_path().generic_string());
    } else path = norm_path(path);
    if (!is_dir(path)) { std::error_code ec; path = norm_path(std::filesystem::current_path(ec).generic_string()); } // (none / gone: here)
    if (path != attr(b, "data-path")) b->SetAttribute("data-path", path);
    std::string view = attr(b, "data-view"), sort = attr(b, "data-sort"), accept = attr(b, "data-accept");
    int thumb = std::clamp(std::atoi(attr(b, "data-thumb").c_str()), 16, 512);
    bool hidden = b->HasAttribute("data-hidden");
    std::string key = path + "\n" + accept + "\n" + view + "\n" + sort + "\n" + std::to_string(thumb) + "@" + std::to_string(ui_scale) + (hidden ? "h" : "") + "\n" + attr(b, "data-serial");
    if (attr(b, "data-filled") == key) return;
    b->SetAttribute("data-filled", key);
    Rml::Element* files = browser_part(b, "ux-br-files");
    if (!files) return;
    // the folder's entries
    struct Item { std::string name, path, ext; bool dir; long long size; long long mt; };
    std::vector<Item> items;
    std::vector<std::string> pats = split_bar(accept_patterns(accept));
    bool unreadable = false;
    {
        std::error_code ec;
        std::filesystem::directory_iterator it(path, std::filesystem::directory_options::skip_permission_denied, ec), end;
        if (ec) unreadable = true;
        for (; !ec && it != end; it.increment(ec)) {
            Item m;
            m.name = it->path().filename().generic_string();
            if (m.name.empty() || (!hidden && m.name[0] == '.')) continue;
            m.path = it->path().generic_string();
            std::error_code e2;
            m.dir = it->is_directory(e2);
            m.ext = m.dir ? "" : lower(it->path().extension().generic_string());
            if (!m.dir && !pats.empty()) {
                std::string ln = lower(m.name); bool ok = false;
                for (auto& pt : pats) if (glob_match(pt.c_str(), ln.c_str())) { ok = true; break; }
                if (!ok) continue;
            }
            struct stat st;
            m.size = 0; m.mt = 0;
            if (stat(m.path.c_str(), &st) == 0) { m.size = m.dir ? 0 : (long long)st.st_size; m.mt = (long long)st.st_mtime; }
            items.push_back(std::move(m));
            if (items.size() >= 5000) break;
        }
    }
    std::string by = sort.substr(0, sort.find(' '));
    bool desc = sort.find("desc") != std::string::npos;
    std::stable_sort(items.begin(), items.end(), [&](const Item& a, const Item& c) {
        if (a.dir != c.dir) return a.dir; // folders first
        int r = 0;
        if (by == "size") r = a.size < c.size ? -1 : a.size > c.size ? 1 : 0;
        else if (by == "date") r = a.mt < c.mt ? -1 : a.mt > c.mt ? 1 : 0;
        else if (by == "type") r = a.ext.compare(c.ext);
        if (r == 0) r = natural_cmp(a.name, c.name);
        return desc ? r > 0 : r < 0;
    });
    // the path bar: the folders above, each a click away
    if (Rml::Element* cr = browser_part(b, "ux-br-crumbs")) {
        std::vector<std::pair<std::string, std::string>> parts; // label, path
        for (std::string p = path;;) {
            std::string pp = parent_path(p), lab = std::filesystem::path(p).filename().generic_string();
            if (lab.empty()) lab = p; // the root ("/", "C:/")
            parts.insert(parts.begin(), {lab, p});
            if (pp == p) break;
            p = pp;
        }
        std::string rml;
        for (size_t i = 0; i < parts.size(); i++) {
            if (i > 1 || (i == 1 && parts[0].first != "/")) rml += "<span class=\"ux-br-sep\">/</span>";
            rml += "<span class=\"ux-br-crumb\" data-go=\"" + esc_rml(parts[i].second) + "\">" + esc_rml(parts[i].first) + "</span>";
        }
        cr->SetInnerRML(rml);
    }
    // places: HOME and the root (drives), the program's, or the list given (LABEL=path|...)
    if (Rml::Element* pl = browser_part(b, "ux-br-places")) {
        std::vector<std::pair<std::string, std::string>> ps;
        std::string given = attr(b, "data-places");
        if (given.find('=') != std::string::npos) {
            for (auto& one : split_bar(given)) { size_t q = one.find('='); if (q != std::string::npos) ps.push_back({one.substr(0, q), one.substr(q + 1)}); }
        } else {
            if (!home_dir().empty()) ps.push_back({"HOME", home_dir()});
#ifdef _WIN32
            for (char d = 'A'; d <= 'Z'; d++) { std::string r = std::string(1, d) + ":/"; if (is_dir(r)) ps.push_back({std::string(1, d) + ":", r}); }
#else
            ps.push_back({"/", "/"});
#endif
        }
        for (auto& hp : host_places) ps.push_back(hp);
        std::string rml;
        for (auto& p : ps) rml += "<div class=\"ux-br-place\" data-go=\"" + esc_rml(norm_path(p.second)) + "\">" + esc_rml(p.first) + "</div>";
        pl->SetInnerRML(rml);
    }
    // details: the column headers (a click sorts; again: the other way)
    if (Rml::Element* hd = browser_part(b, "ux-br-head")) {
        std::string rml;
        if (view == "details") {
            auto col = [&](const char* k, const char* cls, const char* lab) {
                std::string mark = by == k ? (desc ? " \xE2\x96\xBC" : " \xE2\x96\xB2") : "";
                rml += std::string("<span class=\"ux-br-col ") + cls + "\" data-col=\"" + k + "\">" + lab + mark + "</span>";
            };
            col("name", "ux-br-name", "NAME"); col("size", "ux-br-size", "SIZE"); col("date", "ux-br-date", "DATE");
        }
        hd->SetInnerRML(rml);
        hd->SetClass("ux-br-shown", view == "details");
    }
    // the files
    std::string rml, th = std::to_string(thumb), thPx = std::to_string((int)std::lround(thumb * ui_scale)); // (the picture made at its size on screen)
    bool thumbs = view == "thumbs";
    auto row = [&](const std::string& p, const std::string& label, bool dir, const Item* m) {
        std::string cls = std::string("ux-opt ux-br-item") + (dir ? " ux-br-dir" : "") + (thumbs ? " ux-br-tile" : "");
        rml += "<div class=\"" + cls + "\" data-opt=\"" + esc_rml(p) + "\"" + (thumbs ? " style=\"width: " + th + "dp;\"" : "") + ">";
        const std::string icon = "<span class=\"ux-br-mark\"></span>"; // a folder (filled) / a file (outlined): boxes, not glyphs - any font draws them
        if (thumbs) {
            rml += "<div class=\"ux-br-pic\" style=\"width: " + th + "dp; height: " + th + "dp;\">";
            if (m && !dir && is_picture(m->ext)) rml += "<img src=\"ux-thumb:" + thPx + ":" + esc_rml(p) + "\"/>";
            else rml += "<span class=\"ux-br-icon\">" + icon + "</span>";
            rml += "</div><div class=\"ux-br-name\">" + esc_rml(label) + "</div>";
        } else {
            rml += "<span class=\"ux-br-icon\">" + icon + "</span><span class=\"ux-br-name\">" + esc_rml(label) + "</span>";
            if (view == "details") {
                std::string sz = m && !dir ? size_text(m->size) : "", dt;
                if (m && m->mt) { time_t t = (time_t)m->mt; char db[32]; if (std::strftime(db, sizeof db, "%Y-%m-%d %H:%M", std::localtime(&t))) dt = db; }
                rml += "<span class=\"ux-br-size\">" + sz + "</span><span class=\"ux-br-date\">" + dt + "</span>";
            }
        }
        rml += "</div>";
    };
    if (parent_path(path) != path) row(parent_path(path), "..", true, nullptr);
    if (unreadable) rml += "<div class=\"ux-optgroup\">CANNOT READ THIS FOLDER</div>";
    for (auto& m : items) row(m.path, m.name, m.dir, &m);
    files->SetInnerRML(rml);
    files->SetClass("ux-br-thumbs", thumbs);
    files->RemoveAttribute("data-shown"); files->RemoveAttribute("data-cur"); files->RemoveAttribute("data-anchor");
    files->SetScrollTop(0);
}
// a file chosen for good (a double-click / Enter): a folder is gone into, a file is a CLICK
static void browser_activate(Events* E, Rml::Element* b, Rml::Element* item) {
    if (!item) return;
    std::string p = attr(item, "data-opt");
    if (item->IsClassSet("ux-br-dir")) { browser_go(E, b, p, true); return; }
    Event x; x.kind = EV_CLICK; x.target = target_of(b); x.value = p; x.button = 1; E->queue.push_back(x);
}

// ---- TREE (<tree><node> -> div.ux-tree of div.ux-node: a row, its children): the value is
// the chosen node's key (value=, else its label)
static Rml::Element* tree_of(Rml::Element* e) {
    for (; e; e = e->GetParentNode()) { if (e->IsClassSet("ux-tree")) return e; if (e->GetTagName() == "body") break; }
    return nullptr;
}
static Rml::Element* node_of(Rml::Element* e, Rml::Element* tr) {
    for (; e && e != tr; e = e->GetParentNode()) if (e->IsClassSet("ux-node")) return e;
    return nullptr;
}
static Rml::Element* node_parent(Rml::Element* nd, Rml::Element* tr) { return nd ? node_of(nd->GetParentNode(), tr) : nullptr; }
static void tree_rows(Rml::Element* tr, std::vector<Rml::Element*>& v) { // the nodes shown (every parent open)
    v.clear();
    Rml::ElementList ns; tr->QuerySelectorAll(ns, "div.ux-node");
    for (Rml::Element* n : ns) {
        bool shown = true;
        for (Rml::Element* p = node_parent(n, tr); p; p = node_parent(p, tr)) if (!p->IsClassSet("ux-open")) { shown = false; break; }
        if (shown) v.push_back(n);
    }
}
static void tree_show(Rml::Element* tr, const std::string& key) { // the chosen node (its parents opened)
    Rml::ElementList ns; tr->QuerySelectorAll(ns, "div.ux-node");
    for (Rml::Element* n : ns) {
        bool sel = !key.empty() && attr(n, "data-key") == key;
        n->SetClass("ux-sel", sel);
        if (sel) for (Rml::Element* p = node_parent(n, tr); p; p = node_parent(p, tr)) p->SetClass("ux-open", true);
    }
    tr->SetAttribute("data-shown", key);
}
static void tree_pick(int id, Events* E, Rml::Element* tr, Rml::Element* nd) {
    if (!nd) return;
    std::string name = attr(tr, "data-tree"), key = attr(nd, "data-key");
    bool found = false;
    std::string cur = ux_model_value_text(id, name, &found);
    if (found && key != cur && ux_model_form_set(id, name, key)) push(E, EV_CHANGE, tr, key);
    tree_show(tr, key);
    if (nd->GetNumChildren() > 0) nd->GetChild(0)->ScrollIntoView(Rml::ScrollIntoViewOptions(Rml::ScrollAlignment::Nearest, Rml::ScrollAlignment::Nearest, Rml::ScrollBehavior::Instant, Rml::ScrollParentage::Closest));
}

// ---- TABLE (<table name> -> table.ux-table, tr.ux-row with data-key): the value is the
// chosen row's key; sortable headers (th.ux-sortable), resizable columns, data-rows
static Rml::Element* table_of(Rml::Element* e) {
    for (; e; e = e->GetParentNode()) { if (e->IsClassSet("ux-table")) return e; if (e->GetTagName() == "body") break; }
    return nullptr;
}
static void table_rows(Rml::Element* tb, std::vector<Rml::Element*>& v) {
    v.clear();
    Rml::ElementList rs; tb->QuerySelectorAll(rs, "tr.ux-row");
    for (Rml::Element* r : rs) if (table_of(r) == tb) v.push_back(r);
}
static void table_show(Rml::Element* tb, const std::string& key) {
    std::vector<Rml::Element*> rs; table_rows(tb, rs);
    for (Rml::Element* r : rs) r->SetClass("ux-sel", !key.empty() && attr(r, "data-key") == key);
    tb->SetAttribute("data-shown", key);
}
static void table_pick(int id, Events* E, Rml::Element* tb, Rml::Element* row) {
    if (!row) return;
    std::string name = attr(tb, "data-table"), key = attr(row, "data-key");
    bool found = false;
    std::string cur = ux_model_value_text(id, name, &found);
    row->ScrollIntoView(Rml::ScrollIntoViewOptions(Rml::ScrollAlignment::Nearest, Rml::ScrollAlignment::Nearest, Rml::ScrollBehavior::Instant, Rml::ScrollParentage::Closest));
    if (found && key != cur && ux_model_form_set(id, name, key)) push(E, EV_CHANGE, tb, key);
    table_show(tb, key);
}
static int cell_index(Rml::Element* c) { // a cell's column (its place among its row's cells)
    Rml::Element* p = c->GetParentNode();
    int n = 0;
    for (int i = 0; p && i < p->GetNumChildren(); i++) {
        Rml::Element* k = p->GetChild(i);
        if (k == c) return n;
        if (k->GetTagName() == "td" || k->GetTagName() == "th") n++;
    }
    return -1;
}
static std::string cell_text(Rml::Element* row, int col) {
    int n = 0;
    for (int i = 0; i < row->GetNumChildren(); i++) {
        Rml::Element* k = row->GetChild(i);
        if (k->GetTagName() != "td" && k->GetTagName() != "th") continue;
        if (n++ == col) { std::string t; k->GetInnerRML(t); return t; }
    }
    return "";
}
static void table_sort(Rml::Element* tb, int col, bool desc) { // each body's rows, by column col (numbers as numbers)
    std::vector<Rml::Element*> rs; table_rows(tb, rs);
    std::map<Rml::Element*, std::vector<Rml::Element*>> bodies;
    std::vector<Rml::Element*> order;
    for (Rml::Element* r : rs) { Rml::Element* p = r->GetParentNode(); if (!bodies.count(p)) order.push_back(p); bodies[p].push_back(r); }
    for (Rml::Element* p : order) {
        auto& v = bodies[p];
        std::stable_sort(v.begin(), v.end(), [&](Rml::Element* a, Rml::Element* b) {
            std::string x = cell_text(a, col), y = cell_text(b, col);
            char *ex = nullptr, *ey = nullptr;
            double nx = strtod(x.c_str(), &ex), ny = strtod(y.c_str(), &ey);
            bool num = !x.empty() && !y.empty() && ex && !*ex && ey && !*ey;
            int c = num ? (nx < ny ? -1 : nx > ny ? 1 : 0) : (lower(x) < lower(y) ? -1 : lower(x) > lower(y) ? 1 : 0);
            return desc ? c > 0 : c < 0;
        });
        for (Rml::Element* r : v) { Rml::ElementPtr keep = p->RemoveChild(r); if (keep) p->AppendChild(std::move(keep)); }
    }
}
static void table_sort_by(Rml::Element* tb, Rml::Element* th) { // a header click: ascending, again descending
    bool desc = th->IsClassSet("ux-asc");
    Rml::ElementList hs; tb->QuerySelectorAll(hs, "th.ux-th");
    for (Rml::Element* h : hs) { h->SetClass("ux-asc", false); h->SetClass("ux-desc", false); }
    th->SetClass(desc ? "ux-desc" : "ux-asc", true);
    table_sort(tb, cell_index(th), desc);
}
static void table_fill(int id, Rml::Element* tb) { // data-rows: the body from a value (LF rows, TAB cells)
    bool found = false;
    std::string v = ux_model_value_text(id, attr(tb, "data-rows"), &found);
    std::string h = std::to_string(std::hash<std::string>()(v)) + ":" + std::to_string(v.size());
    if (!found || attr(tb, "data-filled") == h) return;
    tb->SetAttribute("data-filled", h);
    Rml::Element* body = tb->QuerySelector("tbody");
    if (!body) return;
    auto esc = [](const std::string& t) { std::string r; for (char c : t) { if (c == '&') r += "&amp;"; else if (c == '<') r += "&lt;"; else if (c == '>') r += "&gt;"; else if (c == '"') r += "&quot;"; else if (c != '\r') r += c; } return r; };
    std::string rml, line;
    auto row = [&](const std::string& ln) {
        if (ln.empty()) return;
        std::vector<std::string> cells; std::string c;
        for (char ch : ln) { if (ch == '\t') { cells.push_back(c); c.clear(); } else c += ch; }
        cells.push_back(c);
        rml += "<tr class=\"ux-row\" data-key=\"" + esc(cells[0]) + "\">";
        for (auto& x : cells) rml += "<td>" + esc(x) + "</td>";
        rml += "</tr>";
    };
    for (char ch : v) { if (ch == '\n') { row(line); line.clear(); } else line += ch; }
    row(line);
    body->SetInnerRML(rml);
    Rml::ElementList hs; tb->QuerySelectorAll(hs, "th.ux-th"); // (sorted as it was)
    for (Rml::Element* th : hs) if (th->IsClassSet("ux-asc") || th->IsClassSet("ux-desc")) { table_sort(tb, cell_index(th), th->IsClassSet("ux-desc")); break; }
    tb->RemoveAttribute("data-shown");
}

// a FILE / FOLDER's field (<input type=file> / type=folder: <span class=ux-file> the field, a
// browse button) when b is its browse button
static Rml::Element* browse_field(Rml::Element* b) {
    for (Rml::Element* e = b; e; e = e->GetParentNode()) {
        if (e->IsClassSet("ux-browse")) {
            Rml::Element* p = e->GetParentNode();
            if (!p) return nullptr;
            for (int i = 0; i < p->GetNumChildren(); i++)
                if (p->GetChild(i)->IsClassSet("ux-file-field")) return p->GetChild(i);
            return nullptr;
        }
        if (e->GetTagName() == "body") break;
    }
    return nullptr;
}

// accept=".png, .jpg, image/gif" as patterns "*.png|*.jpg|*.gif" (a MIME type's subtype;
// image/* and the like: none, any file)
static std::string accept_patterns(const std::string& a) {
    std::string r, t;
    auto put = [&](std::string x) {
        while (!x.empty() && isspace((unsigned char)x.back())) x.pop_back();
        while (!x.empty() && isspace((unsigned char)x.front())) x.erase(0, 1);
        if (x.empty()) return;
        size_t sl = x.find('/');
        if (sl != std::string::npos) { x = x.substr(sl + 1); if (x.empty() || x == "*") return; x = "." + x; }
        if (x[0] == '.') x = "*" + x;
        if (x.find('*') == std::string::npos) x = "*." + x;
        r += (r.empty() ? "" : "|") + lower(x);
    };
    for (char c : a) { if (c == ',') { put(t); t.clear(); } else t += c; }
    put(t);
    return r;
}

// "#RGB" / "#RRGGBB" / "#RRGGBBAA" (the # optional) as an RCSS colour; "" = not one
static std::string css_color(std::string t) {
    while (!t.empty() && isspace((unsigned char)t.back())) t.pop_back();
    while (!t.empty() && isspace((unsigned char)t.front())) t.erase(0, 1);
    if (!t.empty() && t[0] == '#') t.erase(0, 1);
    if (t.size() != 3 && t.size() != 6 && t.size() != 8) return "";
    for (char c : t) if (!isxdigit((unsigned char)c)) return "";
    return "#" + t;
}

// a SPINNER's field (<input type=number>: <span class=ux-spin> field, up / down buttons)
// for its button b, and which way b goes (0: b is not one)
static Rml::Element* spin_field(Rml::Element* b, int* dir) {
    *dir = 0;
    for (Rml::Element* e = b; e; e = e->GetParentNode()) {
        if (e->IsClassSet("ux-spin-up")) *dir = 1;
        else if (e->IsClassSet("ux-spin-down")) *dir = -1;
        else if (e->IsClassSet("ux-spin")) {
            if (*dir == 0) return nullptr;
            for (int i = 0; i < e->GetNumChildren(); i++)
                if (e->GetChild(i)->IsClassSet("ux-number-field")) return e->GetChild(i);
            return nullptr;
        }
        if (e->GetTagName() == "body") break;
    }
    *dir = 0;
    return nullptr;
}

// the value control the element h is part of (*beside: h is the value shown beside it)
static Rml::Element* value_control(Rml::Element* h, Rml::Element* doc, bool* beside) {
    *beside = false;
    for (Rml::Element* e = h; e && e != doc; e = e->GetParentNode()) {
        const std::string& tag = e->GetTagName();
        if (tag == "selectbox") return nullptr; // an open select's list: the wheel scrolls it
        if (tag == "input") return is_value_input(e) ? e : nullptr;
        if (tag == "select") return e;
        if (tag == "textarea" || tag == "button") return nullptr;
        if (tag == "output" || e->IsClassSet("ux-output")) {
            for (Rml::Element* s = e->GetPreviousSibling(); s; s = s->GetPreviousSibling())
                if (is_value_input(s)) { *beside = true; return s; }
            return nullptr;
        }
    }
    return nullptr;
}

static bool is_disabled(Rml::Element* e) { return e->HasAttribute("disabled") || e->IsPseudoClassSet("disabled"); }

static double num_attr(Rml::Element* e, const char* name, double dflt) {
    std::string t = attr(e, name);
    if (t.empty()) return dflt;
    char* end = nullptr; double v = strtod(t.c_str(), &end);
    return end == t.c_str() ? dflt : v;
}

static std::string num_txt(double v) {
    v = std::round(v * 1e6) / 1e6;
    if (v == 0) v = 0; // (no "-0")
    char b[64]; snprintf(b, sizeof b, "%.10g", v);
    return b;
}

// A sum typed into a number box: + - * / ( ) and decimal numbers. False = it is none (or not finished).
static double sum_part(const char*& p, int level, bool& ok) {
    if (level < 2) {
        double r = sum_part(p, level + 1, ok);
        while (ok) {
            while (*p == ' ') p++;
            char c = *p;
            if (level == 0 ? c != '+' && c != '-' : c != '*' && c != '/') break;
            p++;
            double b = sum_part(p, level + 1, ok);
            if (c == '/' && b == 0) ok = false;
            if (ok) r = c == '+' ? r + b : c == '-' ? r - b : c == '*' ? r * b : r / b;
        }
        return r;
    }
    while (*p == ' ') p++;
    if (*p == '-' || *p == '+') { bool neg = *p++ == '-'; double r = sum_part(p, 2, ok); return neg ? -r : r; }
    if (*p == '(') { p++; double r = sum_part(p, 0, ok); while (*p == ' ') p++; if (*p == ')') p++; else ok = false; return r; }
    if (!isdigit((unsigned char)*p) && *p != '.') { ok = false; return 0; }
    std::string t; while (isdigit((unsigned char)*p) || *p == '.') t += *p++;
    char* end = nullptr; double r = strtod(t.c_str(), &end);
    if (end == t.c_str() || *end) ok = false;
    return r;
}
static bool sum_of(const std::string& t, double& v) {
    const char* p = t.c_str(); bool ok = true; double r = sum_part(p, 0, ok);
    while (*p == ' ') p++;
    if (!ok || *p || !std::isfinite(r)) return false;
    v = r; return true;
}

// v clamped to the control's min / max (and on a slider, on its steps)
static double fit(Rml::Element* e, double v) {
    bool range = lower(attr(e, "type")) == "range";
    double lo = num_attr(e, "min", range ? 0 : -1e300), hi = num_attr(e, "max", range ? 100 : 1e300);
    double st = num_attr(e, "step", 1);
    if (lo > hi) std::swap(lo, hi);
    if (range && st > 0) v = lo + std::round((v - lo) / st) * st;
    return std::min(hi, std::max(lo, v));
}

// a slider's numbers for its picture (ux_slider.cpp): where its default is, how far its ticks are
// apart, where the filled part starts. Its default is what a middle-click gives: UX_set_default,
// else the form's first value, else default=.
bool ux_slider_state(Rml::Element* e, SliderState& s) {
    auto* c = dynamic_cast<Rml::ElementFormControl*>(e);
    if (!c || lower(attr(e, "type")) != "range") return false;
    s.lo = num_attr(e, "min", 0); s.hi = num_attr(e, "max", 100);
    if (s.lo > s.hi) std::swap(s.lo, s.hi);
    if (!(s.hi > s.lo)) return false;
    s.value = std::clamp(strtod(c->GetValue().c_str(), nullptr), s.lo, s.hi);
    std::string b = binding(e), d;
    bool found = false;
    if (!b.empty()) d = ux_model_default_text(form_id(e->GetContext()), b, &found);
    if (!found && e->HasAttribute("default")) { d = attr(e, "default"); found = true; }
    double st = num_attr(e, "step", 1);
    if (st <= 0) st = 1;
    s.dflt = found ? fit(e, strtod(d.c_str(), nullptr)) : std::clamp(0.0, s.lo, s.hi);
    s.has_mark = found && lower(attr(e, "mark")) != "none";
    s.on_default = found && std::fabs(s.value - s.dflt) < std::min(st / 2, (s.hi - s.lo) / 2);
    std::string t = lower(attr(e, "ticks"));
    s.every_set = false; s.every = st; s.ticks_from = s.lo;
    if (t == "none") s.every = 0;
    else if (!t.empty() && t != "auto") {
        double n = strtod(t.c_str(), nullptr);
        if (n > 0) { s.every = n; s.every_set = true; s.ticks_from = 0; } // (10 = at 10, 20, 30 ...)
    }
    std::string f = lower(attr(e, "fill"));
    s.fill = f == "none" ? 0 : f == "left" ? 1 : f == "default" ? 2 : (s.lo < 0 && s.hi > 0) ? 2 : 1;
    return true;
}

// the control's label: a <label> before it in its row, else its name
static std::string label_of(Rml::Element* e) {
    for (Rml::Element* s = e->GetPreviousSibling(); s; s = s->GetPreviousSibling())
        if (s->GetTagName() == "label") {
            std::string r = s->GetInnerRML(), t; bool in = false;
            for (char c : r) { if (c == '<') in = true; else if (c == '>') in = false; else if (!in) t += c; }
            while (!t.empty() && isspace((unsigned char)t.back())) t.pop_back();
            while (!t.empty() && isspace((unsigned char)t.front())) t.erase(0, 1);
            if (!t.empty()) return t;
        }
    return target_of(e);
}

static bool putting = false; // commit() gives a control the value it put in range
static bool commit(int id, Events* E, Rml::Element* e, bool in_change = false);
static void user_set(int id, Events* E, Rml::Element* e, const std::string& v);

// a number control one step up (dir 1) or down (-1); Shift (mods & 2): ten steps. On the
// step from min (a number typed off the step: onto it), kept in min / max.
static void step_number(int id, Events* E, Rml::Element* c, int dir, int mods) {
    double st = num_attr(c, "step", 1);
    if (st <= 0) st = 1;
    std::string t = static_cast<Rml::ElementFormControl*>(c)->GetValue();
    char* end = nullptr;
    double cur = strtod(t.c_str(), &end);
    if (end == t.c_str()) cur = num_attr(c, "min", 0); // (empty / not a number: from min)
    double v = cur + dir * st * ((mods & 2) ? 10 : 1);
    if (c->HasAttribute("min") && lower(attr(c, "type")) != "range") { // onto the step from min
        double lo = num_attr(c, "min", 0);
        v = lo + std::round((v - lo) / st) * st;
    }
    user_set(id, E, c, num_txt(fit(c, v)));
}

// the control takes value v as if the user set it: the form's value follows, a CHANGE is queued
static void user_set(int id, Events* E, Rml::Element* e, const std::string& v) {
    if (e->GetTagName() == "select") {
        auto* sel = dynamic_cast<Rml::ElementFormControlSelect*>(e);
        if (!sel) return;
        for (int i = 0; i < sel->GetNumOptions(); i++) {
            Rml::Element* o = sel->GetOption(i);
            if (o && !o->HasAttribute("disabled") && (attr(o, "value") == v || (!o->HasAttribute("value") && o->GetInnerRML() == v))) {
                if (i != sel->GetSelection()) sel->SetSelection(i); // (its change event: a CHANGE)
                return;
            }
        }
        return;
    }
    auto* c = dynamic_cast<Rml::ElementFormControl*>(e);
    if (!c || c->GetValue() == v) return;
    c->SetValue(v);
    Rml::Dictionary p;
    if (is_value_input(e)) p["value"] = Rml::Variant((float)strtod(v.c_str(), nullptr));
    else p["value"] = Rml::Variant(v); // (a text field: the text - a COLOR's #RRGGBB)
    e->DispatchEvent(Rml::EventId::Change, p); // (setting it from code sends none: the binding needs one)
    commit(id, E, e);
}

// the control's first value: its binding's, else its default= attribute
static void reset_control(int id, Events* E, Rml::Element* e) {
    std::string b = binding(e), v;
    bool found = false;
    if (!b.empty()) v = ux_model_default_text(id, b, &found);
    if (!found && e->HasAttribute("default")) { v = attr(e, "default"); found = true; }
    if (!found) return;
    if (is_value_input(e)) v = num_txt(fit(e, strtod(v.c_str(), nullptr)));
    user_set(id, E, e, v);
}

static bool same_value(const std::string& a, const std::string& b) {
    if (a == b) return true;
    char *ea = nullptr, *eb = nullptr;
    double x = strtod(a.c_str(), &ea), y = strtod(b.c_str(), &eb);
    return ea != a.c_str() && *ea == 0 && eb != b.c_str() && *eb == 0 && x == y;
}

// a middle-click on a control the value keys do not cover: a COLOR, a role=segmented row, a
// check box back to its first value (TRUE: it was one of them)
static bool middle_reset(int id, Events* E, Rml::Element* t) {
    if (Rml::Element* f = swatch_field(t)) { if (!is_disabled(f)) reset_control(id, E, f); return true; }
    for (Rml::Element* e = t; e && e != E->doc; e = e->GetParentNode()) {
        if (e->GetTagName() == "input") {
            std::string ty = lower(attr(e, "type"));
            if (e->IsClassSet("ux-color-field")) { if (!is_disabled(e)) reset_control(id, E, e); return true; }
            if (ty == "checkbox") {
                std::string b = binding(e); bool f1 = false, f2 = false;
                if (b.empty() || is_disabled(e)) return true;
                std::string d = ux_model_default_text(id, b, &f1), v = ux_model_value_text(id, b, &f2);
                auto on = [](const std::string& s) { return !(s.empty() || s == "0" || lower(s) == "false"); };
                if (f1 && f2 && on(d) != on(v)) e->Click();
                return true;
            }
            return false;
        }
        if (e->IsClassSet("ux-segmented")) {
            std::string n = attr(e, "ux-seg"); bool found = false;
            if (n.empty()) return true;
            std::string d = ux_model_default_text(id, n, &found);
            if (!found) return true;
            for (int i = 0; i < e->GetNumChildren(); i++) {
                Rml::Element* k = e->GetChild(i);
                if (k->GetTagName() != "button" || is_disabled(k)) continue;
                std::string v = k->HasAttribute("value") ? attr(k, "value") : k->GetInnerRML();
                while (!v.empty() && isspace((unsigned char)v.back())) v.pop_back();
                while (!v.empty() && isspace((unsigned char)v.front())) v.erase(0, 1);
                if (same_value(v, d)) { k->Click(); break; }
            }
            return true;
        }
        bool segBtn = e->GetTagName() == "button" && e->GetParentNode() && e->GetParentNode()->IsClassSet("ux-segmented");
        if (!segBtn && (e->GetTagName() == "button" || e->GetTagName() == "select" || e->GetTagName() == "textarea")) return false;
    }
    return false;
}

struct Listener : Rml::EventListener {
    int id;
    explicit Listener(int i) : id(i) {}
    void ProcessEvent(Rml::Event& ev) override;
};

static void push(Events* E, int kind, Rml::Element* e, const std::string& value) {
    Event x; x.kind = kind; x.target = e ? target_of(e) : ""; x.value = value;
    if (e && (kind == EV_CHANGE || kind == EV_INPUT)) x.bound = binding(e);
    E->queue.push_back(x);
    if (E->queue.size() > 1000) E->queue.pop_front(); // a program that never polls
}

static std::string value_of(int id, Rml::Element* e, Rml::Event* ev) {
    std::string b = binding(e);
    bool found = false;
    if (!b.empty()) { std::string v = ux_model_value_text(id, b, &found); if (found) return v; }
    if (ev) {
        auto& p = ev->GetParameters();
        auto it = p.find("value");
        if (it != p.end()) return it->second.Get<Rml::String>();
    }
    return attr(e, "value");
}

static bool is_pending(Events* E, Rml::Element* e) {
    for (auto& p : E->pending) if (p.get() == e) return true;
    return false;
}

// FALSE while a number box being typed in holds less than a whole number ("", "-", "1.", "007"):
// its value stays as it was, so the box is not rewritten under the caret ("" -> 0) - commit()
// settles it when the box is left. TRUE for anything else.
static bool typed_number(Rml::Element* e) {
    if (!is_value_input(e) || lower(attr(e, "type")) == "range") return true;
    Rml::Context* cx = e->GetContext();
    if (!cx || cx->GetFocusElement() != e) return true;
    auto* c = dynamic_cast<Rml::ElementFormControl*>(e);
    if (!c) return true;
    std::string t = c->GetValue(); char* end = nullptr;
    double d = strtod(t.c_str(), &end);
    return end != t.c_str() && *end == 0 && num_txt(d) == t;
}

static bool commit(int id, Events* E, Rml::Element* e, bool in_change) { // TRUE: a typed number was put back in range; in_change: a change event of e is under way
    auto it = std::find_if(E->pending.begin(), E->pending.end(), [e](const Rml::ObserverPtr<Rml::Element>& p) { return p.get() == e; });
    if (it == E->pending.end()) return false;
    bool clamped = false; std::string put; // (put: the text it got, for its on-change= below)
    // a typed number is checked as the box is left: put back in range (and written as a number:
    // "007" 7, "1." 1); no number at all ("", "-") - the value it had (typing never changed it: typed_number)
    if (is_value_input(e) && lower(attr(e, "type")) != "range") {
        if (auto* c = dynamic_cast<Rml::ElementFormControl*>(e)) {
            std::string t = c->GetValue(), b = binding(e); char* end = nullptr;
            double d = strtod(t.c_str(), &end); bool sum = sum_of(t, d); double f = fit(e, d); // ("16+4": 20)
            if (end == t.c_str() && !sum) {
                bool found = false; std::string v = b.empty() ? "" : ux_model_value_text(id, b, &found);
                if (found && v != t) { c->SetValue(v); clamped = true; }
            } else if (num_txt(f) != t) {
                c->SetValue(num_txt(f));
                if (!b.empty()) ux_model_form_set(id, b, num_txt(f)); // the store too, as a change the user made: UX_changed$ (a change event here loses to the one under way)
                clamped = true; put = num_txt(f);
            }
        }
    } else if (e->IsClassSet("ux-color-field")) { // a colour typed without its # gets it as the field is left
        if (auto* c = dynamic_cast<Rml::ElementFormControl*>(e)) {
            std::string t = c->GetValue(), col = css_color(t), b = binding(e);
            if (!col.empty() && col != t) {
                c->SetValue(col);
                if (!b.empty()) ux_model_form_set(id, b, col); // (as a number's above)
                clamped = true; put = col;
            }
        }
    }
    E->pending.erase(it);
    if (!put.empty() && !in_change && e->HasAttribute("data-event-change")) { // on-change= saw only what was typed: once more, with what it became (no second INPUT: putting)
        Rml::Dictionary p; p["value"] = Rml::Variant(put); p["data-binding-override-value"] = Rml::Variant(put);
        putting = true; e->DispatchEvent(Rml::EventId::Change, p); putting = false;
    }
    push(E, EV_CHANGE, e, value_of(id, e, nullptr));
    return clamped;
}

void Listener::ProcessEvent(Rml::Event& ev) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    Rml::Element* t = ev.GetTargetElement();
    if (!t) return;
    const std::string& type = ev.GetType();
    // a change made while the context updates comes from the program (a value it set,
    // a reset, a data-event statement) reaching the form - not from the user
    // a slider beside a number box on the same value: while the box is typed in, the slider is
    // given each half-typed number and puts it in its range ("1" -> min 15) - that must not reach
    // the value, or the box is rewritten mid-typing. The box is checked when it is left (commit).
    if (type == "change" && t->GetTagName() == "input" && lower(attr(t, "type")) == "range") {
        Rml::Context* cx = t->GetContext();
        Rml::Element* f = cx ? cx->GetFocusElement() : nullptr;
        if (f && f != t && is_value_input(f) && lower(attr(f, "type")) != "range" && !binding(t).empty() && binding(f) == binding(t)) {
            // (a change event is not interruptible: the binding takes the box's own text instead)
            if (auto* fc = dynamic_cast<Rml::ElementFormControl*>(f))
                const_cast<Rml::Dictionary&>(ev.GetParameters())["data-binding-override-value"] = Rml::Variant(fc->GetValue());
            return;
        }
    }
    // a slider counts its steps in single precision (min -60, step .05: -4.9 comes back as -4.899998): the
    // value gets the step's own number, or a value the program set would come back as one the user changed
    if (type == "change" && t->GetTagName() == "input" && lower(attr(t, "type")) == "range") {
        double v = fit(t, ev.GetParameter<float>("value", 0.f));
        if (std::isfinite(v)) const_cast<Rml::Dictionary&>(ev.GetParameters())["data-binding-override-value"] = Rml::Variant(strtod(num_txt(v).c_str(), nullptr));
    }
    if (type == "change" && (in_update || putting)) return;
    if (type == "mousedown") {
        bool inMenu = false;
        for (Rml::Element* e = t; e && e != E->doc; e = e->GetParentNode()) if (e->IsClassSet("ux-menu")) { inMenu = true; break; }
        if (!inMenu && !E->menus.empty()) { // a press outside closes it (and does not reopen it: see click)
            Rml::Element* m0 = E->menus[0].get();
            E->menu_shut = m0 ? m0->GetId() : ""; E->menu_shut_t = now_s();
            menus_close(E);
        }
        if (Rml::Element* w = inMenu ? nullptr : window_of(t)) { // a WINDOW: raised; its bar moves it, its edges size it
            if (w->IsClassSet("ux-open") && !w->IsClassSet("ux-front")) win_raise(E, w);
            if (ev.GetParameter<int>("button", 0) == 0 && !within_class(t, w, "ux-win-close")) {
                float mx = ev.GetParameter<float>("mouse_x", 0.f), my = ev.GetParameter<float>("mouse_y", 0.f);
                int m = win_edges(w, mx, my);
                if (m || (within_class(t, w, "ux-win-bar") && w->HasAttribute("data-movable"))) {
                    Rml::Vector2f o = w->GetRelativeOffset(Rml::BoxArea::Border), sz = w->GetBox().GetSize(Rml::BoxArea::Border);
                    E->win = w->GetObserverPtr(); E->win_mode = m ? m : 1;
                    E->win_x0 = mx; E->win_y0 = my; E->win_l0 = o.x; E->win_t0 = o.y; E->win_w0 = sz.x; E->win_h0 = sz.y;
                    w->SetAttribute("data-placed", "1"); w->SetClass("ux-unplaced", false);
                    if (m) { ev.StopPropagation(); return; } // (an edge: not the content's press; the bar's goes on - a double-click folds it)
                    return;
                }
            }
        }
        if (ev.GetParameter<int>("button", 0) == 1 && !inMenu) { // a right press on contextmenu="ID"
            if (Rml::Element* o = up_with(t, E->doc, "contextmenu")) {
                Rml::Element* m = menu_named(E, attr(o, "contextmenu"));
                if (m && !is_disabled(o)) { menu_open(E, m, ev.GetParameter<float>("mouse_x", 0.f) + 1, ev.GetParameter<float>("mouse_y", 0.f) + 1); ev.StopPropagation(); return; }
            }
        }
        if (ev.GetParameter<int>("button", 0) == 0 && !inMenu) { // REORDER: a press on an item's .ux-grip
            bool grip = false;
            Rml::Element* item = nullptr, * box = nullptr;
            for (Rml::Element* e = t; e && e != E->doc; e = e->GetParentNode()) {
                if (e->IsClassSet("ux-grip")) grip = true;
                if (e->HasAttribute("data-reorder")) { box = e; break; }
                item = e;
            }
            if (grip && box && item && !is_disabled(box)) {
                E->ord = box->GetObserverPtr(); E->ord_item = item->GetObserverPtr(); E->ord_moved = false;
                E->ord_y0 = ev.GetParameter<float>("mouse_y", 0.f);
                E->ord_from = 0;
                for (int i = 0; i < box->GetNumChildren(); i++) if (box->GetChild(i) == item) E->ord_from = i + 1;
                E->ord_to = E->ord_from;
                ev.StopPropagation(); return;
            }
        }
        if (Rml::Element* tr = tree_of(t)) { // a TREE: the twisty opens / closes, the row is chosen
            if (ev.GetParameter<int>("button", 0) != 0 || is_disabled(tr)) return;
            tr->Focus();
            Rml::Element* nd = node_of(t, tr);
            if (!nd) return;
            bool twist = false;
            for (Rml::Element* e = t; e && e != nd; e = e->GetParentNode()) if (e->IsClassSet("ux-twist")) twist = true;
            if (twist && nd->IsClassSet("ux-branch")) nd->SetClass("ux-open", !nd->IsClassSet("ux-open"));
            else tree_pick(id, E, tr, nd);
            return;
        }
        if (Rml::Element* tb = table_of(t)) { // a TABLE: a header's right edge (resizable) drags its width; a row is chosen
            if (ev.GetParameter<int>("button", 0) != 0 || is_disabled(tb)) return;
            float mx = ev.GetParameter<float>("mouse_x", 0.f);
            Rml::Element* th = t;
            while (th && th != tb && th->GetTagName() != "th") th = th->GetParentNode();
            if (th && th != tb && tb->IsClassSet("ux-resizes")) {
                float right = th->GetAbsoluteOffset(Rml::BoxArea::Border).x + th->GetBox().GetSize(Rml::BoxArea::Border).x;
                if (mx >= right - 5 && mx <= right + 1) {
                    // every header keeps its width, the table grows with the one dragged
                    Rml::Element* hr = th->GetParentNode();
                    for (int i = 0; hr && i < hr->GetNumChildren(); i++) {
                        Rml::Element* h = hr->GetChild(i);
                        if (h->GetTagName() == "th" || h->GetTagName() == "td") h->SetProperty("width", std::to_string((int)h->GetBox().GetSize(Rml::BoxArea::Border).x) + "px"); // (the sheet: border-box)
                    }
                    E->col = th->GetObserverPtr(); E->col_x0 = mx; E->col_w0 = th->GetBox().GetSize(Rml::BoxArea::Border).x; E->col_moved = false;
                    E->col_t0 = tb->GetBox().GetSize(Rml::BoxArea::Border).x;
                    ev.StopPropagation();
                    return;
                }
            }
            Rml::Element* r = t;
            while (r && r != tb && !r->IsClassSet("ux-row")) r = r->GetParentNode();
            if (r && r != tb) { tb->Focus(); table_pick(id, E, tb, r); }
            return;
        }
        if (Rml::Element* b = browser_of(t)) { // a BROWSER: a crumb / place / the up button goes there, a
            // column header sorts; a file row is the LIST's (below)
            if (ev.GetParameter<int>("button", 0) != 0 || is_disabled(b)) return;
            Rml::Element* files = browser_part(b, "ux-br-files");
            if (Rml::Element* g = up_with(t, b, "data-go")) { browser_go(E, b, attr(g, "data-go"), true); if (files) files->Focus(); return; }
            for (Rml::Element* e = t; e && e != b; e = e->GetParentNode())
                if (e->IsClassSet("ux-br-up")) { browser_go(E, b, parent_path(attr(b, "data-path")), true); if (files) files->Focus(); return; }
            if (Rml::Element* c = up_with(t, b, "data-col")) {
                std::string k = attr(c, "data-col"), cur = attr(b, "data-sort");
                b->SetAttribute("data-sort", cur.substr(0, cur.find(' ')) == k && cur.find("desc") == std::string::npos ? k + " desc" : k);
                return;
            }
        }
        if (Rml::Element* l = list_of(t)) { // a LIST: a row (Ctrl: one more / less, Shift: a range); the list takes the keyboard
            if (ev.GetParameter<int>("button", 0) != 0 || is_disabled(l)) return;
            l->Focus();
            Rml::Element* o = t;
            while (o && o != l && !o->IsClassSet("ux-opt")) o = o->GetParentNode();
            if (!o || o == l || o->HasAttribute("disabled")) return;
            std::vector<Rml::Element*> opts; list_opts(l, opts);
            int at = (int)(std::find(opts.begin(), opts.end(), o) - opts.begin());
            bool ctrl = ev.GetParameter<int>("ctrl_key", 0) != 0, shift = ev.GetParameter<int>("shift_key", 0) != 0;
            list_pick(id, E, l, opts, at, shift, ctrl, ctrl && !shift);
            return;
        }
        int sd = 0;
        if (Rml::Element* sf = spin_field(t, &sd)) { // a SPINNER's up / down: a step now, repeating while held
            if (ev.GetParameter<int>("button", 0) != 0 || is_disabled(sf)) return;
            int mods = 0;
            if (ev.GetParameter<int>("shift_key", 0)) mods |= 2;
            step_number(id, E, sf, sd, mods);
            double now = Rml::GetSystemInterface() ? Rml::GetSystemInterface()->GetElapsedTime() : 0;
            E->spin = sf->GetObserverPtr(); E->spin_dir = sd; E->spin_mods = mods; E->spin_next = now + 0.4;
            return;
        }
        if (!value_keys[id]) return;
        // the middle button is the default value here: RmlUi would start its scroll-by-mouse mode with the same
        // press, and the form slid away under the next click
        if (ev.GetParameter<int>("button", 0) == 2) { ev.StopPropagation(); if (middle_reset(id, E, t)) return; }
        bool beside = false;
        Rml::Element* c = value_control(t, E->doc, &beside);
        if (!c || is_disabled(c)) { E->last = nullptr; return; }
        int button = ev.GetParameter<int>("button", 0);
        if (button == 2) { reset_control(id, E, c); return; }
        if (button != 0) return;
        double now = Rml::GetSystemInterface() ? Rml::GetSystemInterface()->GetElapsedTime() : 0;
        float mx = ev.GetParameter<float>("mouse_x", 0.f), my = ev.GetParameter<float>("mouse_y", 0.f);
        bool dbl = E->last.get() == c && E->last_beside == beside && now - E->last_t < 0.5 &&
                   std::fabs(mx - E->last_x) <= 4 && std::fabs(my - E->last_y) <= 4;
        if (!dbl) { E->last = c->GetObserverPtr(); E->last_beside = beside; E->last_t = now; E->last_x = mx; E->last_y = my; return; }
        E->last = nullptr;
        if (beside) {
            Event x; x.kind = EV_ASK; x.target = target_of(c); x.value = value_of(id, c, nullptr); x.label = label_of(c);
            { double lo = num_attr(c, "min", -1e300), hi = num_attr(c, "max", 1e300); if (lo > -1e299 && hi < 1e299) x.detail = num_txt(lo) + " " + num_txt(hi); } // (the host may say the range)
            E->asking = c->GetObserverPtr(); E->queue.push_back(x);
        } else if (lower(attr(c, "type")) == "range") reset_control(id, E, c);
        return;
    }
    if (type == "change") {
        if (is_live(t)) {
            if (ev.GetParameter<bool>("linebreak", false)) { // Enter commits
                if (commit(id, E, t, true)) { // clamped: this event (not interruptible) still carries the typed text to the
                    // binding after this listener - RmlUi's value controller takes an override first
                    const_cast<Rml::Dictionary&>(ev.GetParameters())["data-binding-override-value"] = is_value_input(t)
                        ? Rml::Variant(num_txt(fit(t, strtod(attr(t, "value").c_str(), nullptr)))) : Rml::Variant(attr(t, "value")); // (a colour: its text)
                }
                return;
            }
            if (!typed_number(t)) // half a number ("", "-", "1."): the value waits - the box keeps the text
                const_cast<Rml::Dictionary&>(ev.GetParameters())["data-binding-override-value"] = Rml::Variant();
            if (!is_pending(E, t)) E->pending.push_back(t->GetObserverPtr());
            push(E, EV_INPUT, t, value_of(id, t, &ev));
        } else push(E, EV_CHANGE, t, value_of(id, t, &ev));
    } else if (type == "keydown" && !E->menus.empty() && ev.GetParameter<int>("key_identifier", 0) == Rml::Input::KI_ESCAPE) {
        menus_close(E); ev.StopPropagation(); // (Esc: the menu closes, nothing else)
    } else if (type == "dblclick" && window_of(t) && within_class(t, window_of(t), "ux-win-bar") && !within_class(t, window_of(t), "ux-win-close")) {
        win_fold(window_of(t)); // a double-click on a window's bar: folded to it / back
    } else if (type == "dblclick") { // a TABLE row / TREE node: CLICK with its name and the key (a branch opens / closes)
        if (Rml::Element* b = browser_of(t)) { // a BROWSER's row: a folder is gone into, a file is a CLICK
            Rml::Element* r = t;
            while (r && r != b && !r->IsClassSet("ux-br-item")) r = r->GetParentNode();
            if (r && r != b && !is_disabled(b)) browser_activate(E, b, r);
        }
        if (Rml::Element* tr = tree_of(t)) {
            Rml::Element* nd = node_of(t, tr);
            bool twist = false;
            for (Rml::Element* e = t; nd && e && e != nd; e = e->GetParentNode()) if (e->IsClassSet("ux-twist")) twist = true;
            if (nd && !twist && !is_disabled(tr)) {
                if (nd->IsClassSet("ux-branch")) nd->SetClass("ux-open", !nd->IsClassSet("ux-open"));
                Event x; x.kind = EV_CLICK; x.target = target_of(tr); x.value = attr(nd, "data-key"); x.button = 1; E->queue.push_back(x);
            }
        }
        if (Rml::Element* tb = table_of(t)) {
            Rml::Element* r = t;
            while (r && r != tb && !r->IsClassSet("ux-row")) r = r->GetParentNode();
            if (r && r != tb && !is_disabled(tb)) { Event x; x.kind = EV_CLICK; x.target = target_of(tb); x.value = attr(r, "data-key"); x.button = 1; E->queue.push_back(x); }
        }
    } else if (type == "keydown" && tree_of(t) == t && t) { // a TREE with the keyboard: Up / Down / Home / End / PgUp /
        // PgDn move, Right opens (open: the first child), Left closes (closed: the parent), Space / Enter open / close
        std::vector<Rml::Element*> rs; tree_rows(t, rs);
        if (rs.empty() || is_disabled(t)) return;
        int k = ev.GetParameter<int>("key_identifier", 0), cur = -1;
        for (size_t i = 0; i < rs.size(); i++) if (rs[i]->IsClassSet("ux-sel")) { cur = (int)i; break; }
        Rml::Element* nd = cur >= 0 ? rs[cur] : nullptr;
        bool branch = nd && nd->IsClassSet("ux-branch"), open = nd && nd->IsClassSet("ux-open");
        using namespace Rml::Input;
        int at = -2;
        if (k == KI_UP) at = cur - 1; else if (k == KI_DOWN) at = cur + 1;
        else if (k == KI_HOME) at = 0; else if (k == KI_END) at = (int)rs.size() - 1;
        else if (k == KI_PRIOR) at = cur - 10; else if (k == KI_NEXT) at = cur + 10;
        else if (k == KI_RIGHT) { if (branch && !open) nd->SetClass("ux-open", true); else if (branch) at = cur + 1; }
        else if (k == KI_LEFT) { if (branch && open) nd->SetClass("ux-open", false); else if (Rml::Element* p = node_parent(nd, t)) tree_pick(id, E, t, p); }
        else if ((k == KI_SPACE || k == KI_RETURN) && branch) nd->SetClass("ux-open", !open);
        else return;
        if (at != -2) { at = std::max(0, std::min((int)rs.size() - 1, at)); tree_pick(id, E, t, rs[at]); }
        ev.StopPropagation();
    } else if (type == "keydown" && table_of(t) == t && t) { // a TABLE with the keyboard: Up / Down / Home / End / PgUp / PgDn
        std::vector<Rml::Element*> rs; table_rows(t, rs);
        if (rs.empty() || is_disabled(t)) return;
        int k = ev.GetParameter<int>("key_identifier", 0), cur = -1;
        for (size_t i = 0; i < rs.size(); i++) if (rs[i]->IsClassSet("ux-sel")) { cur = (int)i; break; }
        using namespace Rml::Input;
        int at;
        if (k == KI_UP) at = cur - 1; else if (k == KI_DOWN) at = cur + 1;
        else if (k == KI_HOME) at = 0; else if (k == KI_END) at = (int)rs.size() - 1;
        else if (k == KI_PRIOR) at = cur - 10; else if (k == KI_NEXT) at = cur + 10;
        else return;
        at = std::max(0, std::min((int)rs.size() - 1, at));
        table_pick(id, E, t, rs[at]);
        ev.StopPropagation();
    } else if (type == "keydown" && list_of(t) && list_of(t) == t) { // a LIST with the keyboard: Up / Down /
        // Home / End / PgUp / PgDn move (Shift: a range, Ctrl: the cursor only), Space: Ctrl+Space toggles
        Rml::Element* l = t;
        if (is_disabled(l)) return;
        std::vector<Rml::Element*> opts; list_opts(l, opts);
        if (opts.empty()) return;
        int k = ev.GetParameter<int>("key_identifier", 0);
        bool ctrl = ev.GetParameter<int>("ctrl_key", 0) != 0, shift = ev.GetParameter<int>("shift_key", 0) != 0;
        int cur = l->HasAttribute("data-cur") ? std::atoi(attr(l, "data-cur").c_str()) : -1;
        if (cur < 0 || cur >= (int)opts.size()) { // the cursor: the first row chosen
            cur = -1;
            for (size_t i = 0; i < opts.size(); i++) if (opts[i]->IsClassSet("ux-sel")) { cur = (int)i; break; }
        }
        using namespace Rml::Input;
        int step = 1; // (a BROWSER's thumbs: Up / Down a row of them, Left / Right one)
        bool thumbs = l->IsClassSet("ux-br-thumbs");
        if (Rml::Element* b = l->IsClassSet("ux-br-files") ? browser_of(l) : nullptr) { // a BROWSER: Enter opens, Backspace goes up
            if (k == KI_RETURN) { if (cur >= 0) browser_activate(E, b, opts[cur]); ev.StopPropagation(); return; }
            if (k == KI_BACK) { browser_go(E, b, parent_path(attr(b, "data-path")), true); ev.StopPropagation(); return; }
            if (thumbs) { float tw = opts[0]->GetBox().GetSize(Rml::BoxArea::Margin).x; if (tw > 0) step = std::max(1, (int)(l->GetClientWidth() / tw)); }
        }
        float rowH = opts[0]->GetBox().GetSize(Rml::BoxArea::Border).y;
        int page = rowH > 0 ? std::max(1, (int)(l->GetClientHeight() / rowH) - 1) * step : 5;
        int at = cur;
        if (k == KI_UP) at = cur < 0 ? 0 : cur - step;
        else if (k == KI_DOWN) at = cur + step;
        else if (thumbs && k == KI_LEFT) at = cur < 0 ? 0 : cur - 1;
        else if (thumbs && k == KI_RIGHT) at = cur + 1;
        else if (k == KI_HOME) at = 0;
        else if (k == KI_END) at = (int)opts.size() - 1;
        else if (k == KI_PRIOR) at = cur - page;
        else if (k == KI_NEXT) at = cur < 0 ? page : cur + page;
        else if (k == KI_SPACE && cur >= 0) { list_pick(id, E, l, opts, cur, false, true, l->IsClassSet("ux-multi")); ev.StopPropagation(); return; }
        else return;
        at = std::max(0, std::min((int)opts.size() - 1, at));
        bool multi = l->IsClassSet("ux-multi");
        if (multi && ctrl && !shift) { // the cursor moves, the choice stays
            l->SetAttribute("data-cur", std::to_string(at));
            opts[at]->ScrollIntoView(Rml::ScrollIntoViewOptions(Rml::ScrollAlignment::Nearest, Rml::ScrollAlignment::Nearest, Rml::ScrollBehavior::Instant, Rml::ScrollParentage::Closest));
        } else list_pick(id, E, l, opts, at, multi && shift, false, false);
        ev.StopPropagation();
    } else if (type == "keydown") {
        if (!t->IsClassSet("ux-number-field") || is_disabled(t)) return;
        int k = ev.GetParameter<int>("key_identifier", 0);
        int dir = k == Rml::Input::KI_UP ? 1 : k == Rml::Input::KI_DOWN ? -1 : 0;
        if (dir == 0) return;
        step_number(id, E, t, dir, ev.GetParameter<int>("shift_key", 0) ? 2 : 0);
        ev.StopPropagation();
    } else if (type == "blur") {
        commit(id, E, t);
    } else if (type == "focus") {
        std::string tag = t->GetTagName(); // controls only (a text field's inner parts take focus too)
        if (tag == "input" || tag == "textarea" || tag == "select" || tag == "button") push(E, EV_FOCUS, t, "");
    } else if (type == "click") {
        for (Rml::Element* s = t; s && s != E->doc; s = s->GetParentNode()) {
            if (!s->HasAttribute("sound")) continue;
            if (!s->IsPseudoClassSet("disabled") && !s->HasAttribute("disabled")) { Event x; x.kind = EV_SOUND; x.value = attr(s, "sound"); E->queue.push_back(x); }
            break;
        }
        if (within_class(t, nullptr, "ux-win-close")) { // a window's close button
            if (Rml::Element* w = window_of(t)) win_close_user(E, w, false);
            return;
        }
        int sd = 0;
        if (spin_field(t, &sd)) return; // (a SPINNER's button: it stepped on the press)
        if (Rml::Element* f = browse_field(t)) { // a FILE / FOLDER's browse: the host's dialog (UX_poll% -> UX_host_browse$)
            if (is_disabled(f)) return;
            Event x; x.kind = EV_BROWSE; x.target = target_of(f); x.value = value_of(id, f, nullptr);
            x.label = f->GetParentNode() ? label_of(f->GetParentNode()) : label_of(f);
            if (x.label.empty() || x.label == target_of(f->GetParentNode())) x.label = target_of(f);
            std::string k = attr(f, "data-browse");
            x.detail = (k.empty() ? std::string("OPEN") : k) + "\n" + accept_patterns(attr(f, "accept"));
            E->asking = f->GetObserverPtr(); E->queue.push_back(x);
            return;
        }
        if (Rml::Element* f = swatch_field(t)) { // a COLOR's swatch: the host picks a colour (UX_poll% -> UX_host_pick_color$)
            if (is_disabled(f)) return;
            Event x; x.kind = EV_PICK; x.target = target_of(f); x.value = value_of(id, f, nullptr);
            x.label = f->GetParentNode() ? label_of(f->GetParentNode()) : label_of(f);
            if (x.label.empty() || x.label == target_of(f->GetParentNode())) x.label = target_of(f);
            E->asking = f->GetObserverPtr(); E->queue.push_back(x);
            return;
        }
        if (Rml::Element* tb = table_of(t)) { // a TABLE's sortable header: sort by it (not after a width drag)
            Rml::Element* th = t;
            while (th && th != tb && th->GetTagName() != "th") th = th->GetParentNode();
            if (E->col_moved) { E->col_moved = false; return; }
            if (th && th != tb && th->IsClassSet("ux-sortable") && !is_disabled(tb)) { table_sort_by(tb, th); return; }
        }
        if (Rml::Element* o = up_with(t, E->doc, "menu")) { // menu="ID": its popup menu, under it
            Rml::Element* m = menu_named(E, attr(o, "menu"));
            if (m && !is_disabled(o)) {
                bool shut = E->menu_shut == m->GetId() && now_s() - E->menu_shut_t < 0.5; // (its press just closed it)
                E->menu_shut.clear();
                if (!shut) {
                    Rml::Vector2f p = o->GetAbsoluteOffset(Rml::BoxArea::Border), z = o->GetBox().GetSize(Rml::BoxArea::Border);
                    menu_open(E, m, p.x, p.y + z.y);
                }
                return;
            }
        }
        // the clickable this click is on: a button, a link, a menu item, or anything with action=
        Rml::Element* c = t;
        for (; c && c != E->doc; c = c->GetParentNode()) {
            std::string tag = c->GetTagName();
            std::string ty = lower(attr(c, "type"));
            if (tag == "button" || tag == "a" || c->HasAttribute("action") || c->IsClassSet("ux-item") ||
                (tag == "input" && (ty == "button" || ty == "submit" || ty == "reset"))) break;
        }
        if (!c || c == E->doc) return;
        if (is_disabled(c)) { ev.StopPropagation(); return; } // (greyed: nor its on-click / a segmented row's value, which RmlUi's data events would set)
        if (c->IsClassSet("ux-item")) { // a menu item: the menu closes; a submenu's row only opens it
            if (c->IsClassSet("ux-sub")) return;
            menus_close(E);
        }
        std::string action = lower(attr(c, "action"));
        if (action.empty()) {
            std::string ty = lower(attr(c, "type"));
            if (ty == "submit" || ty == "reset") action = ty;
            else if (c->GetTagName() == "a" && c->HasAttribute("href")) action = "open " + attr(c, "href");
        }
        Event x; x.target = target_of(c);
        Rml::Element* cw = window_of(c); // (in a window of the form - not UX_run%'s -: it closes the window, not the form)
        if (cw && cw->IsClassSet("ux-run")) cw = nullptr;
        bool ends = action == "submit" || action == "cancel" || action == "close";
        if (action.empty() || action == "button") x.kind = EV_CLICK;
        else if (action == "submit") { x.kind = EV_SUBMIT; if (!cw) E->result = 1; }
        else if (action == "cancel") { x.kind = EV_CANCEL; if (!cw) E->result = 2; }
        else if (action == "close") { x.kind = EV_CLOSE; if (!cw) E->result = 3; }
        else if (action == "reset") { x.kind = EV_RESET; ux_model_reset(id); }
        else { x.kind = EV_ACTION; x.value = attr(c, "action"); if (x.value.empty()) x.value = action; }
        x.button = ev.GetParameter<int>("button", 0) + 1;
        x.x = (int)ev.GetParameter<float>("mouse_x", 0.f);
        x.y = (int)ev.GetParameter<float>("mouse_y", 0.f);
        E->queue.push_back(x);
        if (cw && ends) { // the window closes: CLOSE, target its id, value the button
            win_show(E, cw, false, false);
            Event z; z.kind = EV_CLOSE; z.target = upper(cw->GetId()); z.value = x.target; E->queue.push_back(z);
        }
    }
}

static const char* kinds[] = {"click", "change", "focus", "blur", "mousedown", "keydown", "dblclick"};

void ux_events_attach(int id, Rml::ElementDocument* doc) {
    auto& p = all[id];
    if (!p) p = std::make_unique<Events>();
    if (!p->listener) p->listener = std::make_unique<Listener>(id);
    p->doc = doc; p->pending.clear(); p->result = 0;
    for (auto k : kinds) doc->AddEventListener(k, p->listener.get(), true);
}

void ux_events_detach(int id) {
    auto it = all.find(id);
    if (it == all.end() || !it->second->doc) return;
    for (auto k : kinds) it->second->doc->RemoveEventListener(k, it->second->listener.get(), true);
    it->second->doc = nullptr; it->second->pending.clear();
}

// REORDER: the item dragged lands where the mouse is - the line on the item there
static void order_marks(Events* E, bool show) {
    Rml::Element* box = E->ord.get(), * item = E->ord_item.get();
    if (!box) return;
    for (int i = 0; i < box->GetNumChildren(); i++) {
        Rml::Element* c = box->GetChild(i);
        bool here = show && i + 1 == E->ord_to && E->ord_to != E->ord_from;
        c->SetClass("ux-drop-above", here && E->ord_to < E->ord_from);
        c->SetClass("ux-drop-below", here && E->ord_to > E->ord_from);
        c->SetClass("ux-dragged", show && c == item);
    }
}
static void order_move(Events* E, float my) {
    Rml::Element* box = E->ord.get(), * item = E->ord_item.get();
    if (!box || !item) { E->ord = nullptr; return; }
    if (std::fabs(my - E->ord_y0) > 2) E->ord_moved = true;
    if (!E->ord_moved) return;
    int to = 1;
    for (int i = 0; i < box->GetNumChildren(); i++) { // (the others whose middle is above the mouse go over it)
        Rml::Element* c = box->GetChild(i);
        if (c != item && my > c->GetAbsoluteOffset(Rml::BoxArea::Border).y + c->GetBox().GetSize(Rml::BoxArea::Border).y / 2) to++;
    }
    E->ord_to = to;
    order_marks(E, true);
}

// the mouse let go: a dragged range commits
void ux_events_mouse_up(int id) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    E->spin = nullptr; E->spin_dir = 0; // (a SPINNER button stops repeating)
    E->col = nullptr;                   // (a TABLE column drag ends; col_moved stays for the click)
    E->win = nullptr;                   // (a window move / size ends)
    if (Rml::Element* box = E->ord.get()) { // (an item dragged: ORDER, from where to where - the program puts it there)
        order_marks(E, false);
        if (E->ord_moved && E->ord_to != E->ord_from && E->ord_from > 0) {
            Event x; x.kind = EV_ORDER; x.target = target_of(box); x.value = std::to_string(E->ord_from) + " " + std::to_string(E->ord_to); x.x = E->ord_from; x.y = E->ord_to;
            E->queue.push_back(x);
        }
        E->ord = nullptr; E->ord_item = nullptr;
    }
    E->pending.erase(std::remove_if(E->pending.begin(), E->pending.end(),
        [](const Rml::ObserverPtr<Rml::Element>& p) { return !p; }), E->pending.end());
    std::vector<Rml::Element*> done;
    for (auto& p : E->pending) if (lower(attr(p.get(), "type")) == "range") done.push_back(p.get());
    for (auto* e : done) commit(id, E, e);
}

// the mouse moved (hover = the element under it, nullptr = it left the form): the status text
// the tooltip bubble goes (the mouse left its element, a press, the form closing)
static void tip_hide(Events* E) {
    Rml::Element* b = E->tip.get();
    if (b && b->GetParentNode()) b->GetParentNode()->RemoveChild(b);
    E->tip = nullptr;
}

void ux_events_hover(int id, Rml::Element* hover, float mx, float my, int buttons) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    // HOVER: the nearest element marked hover= the mouse is over - ENTER when it comes in,
    // LEAVE when it goes (to another, to none, off the form)
    {
        Rml::Element* h = nullptr;
        for (Rml::Element* e = hover; e && e != E->doc; e = e->GetParentNode()) if (e->HasAttribute("data-hover")) { h = e; break; }
        Rml::Element* was = E->hov.get();
        if (h != was) {
            if (was) { Event x; x.kind = EV_HOVER; x.target = target_of(was); x.value = "LEAVE"; x.x = (int)mx; x.y = (int)my; E->queue.push_back(x); }
            if (h) { Event x; x.kind = EV_HOVER; x.target = target_of(h); x.value = "ENTER"; x.x = (int)mx; x.y = (int)my; E->queue.push_back(x); }
            E->hov = h ? h->GetObserverPtr() : Rml::ObserverPtr<Rml::Element>();
        }
    }
    // tooltips (title=): the nearest element with one; a bubble after a moment (ux_events_tick)
    Rml::Element* t = nullptr;
    for (Rml::Element* e = hover; e && e != E->doc; e = e->GetParentNode()) {
        if (e->IsClassSet("ux-tip")) { t = E->tip_of.get(); break; } // (over the bubble: as it was)
        if (e->GetTagName() == "selectbox") break; // (an open list: a bubble would lie on its rows)
        std::string tg = e->GetTagName(); // (a form / dialog / panel's title= is its window title)
        if (tg != "form" && tg != "dialog" && tg != "panel" && e->HasAttribute("title") && !attr(e, "title").empty()) { t = e; break; }
    }
    if (t != E->tip_of.get()) { tip_hide(E); E->tip_of = t ? t->GetObserverPtr() : nullptr; E->tip_since = now_s(); E->tip_pressed = false; }
    if (buttons) { if (E->tip.get()) tip_hide(E); E->tip_pressed = true; }
    E->tip_x = mx; E->tip_y = my;
    if (E->ord.get()) order_move(E, my);
    if (Rml::Element* th = E->col.get()) { // a TABLE column's width, dragged
        if (!(buttons & 1)) E->col = nullptr;
        else {
            if (std::fabs(mx - E->col_x0) > 2) E->col_moved = true;
            float w = std::max(12.f, E->col_w0 + mx - E->col_x0);
            th->SetProperty("width", std::to_string((int)w) + "px");
            if (Rml::Element* tb = table_of(th)) tb->SetProperty("width", std::to_string((int)(E->col_t0 + w - E->col_w0)) + "px");
        }
    }
    if (Rml::Element* w = E->win.get()) { // a WINDOW moved by its bar / sized by its edges
        if (!(buttons & 1)) E->win = nullptr;
        else {
            float dx = mx - E->win_x0, dy = my - E->win_y0;
            int m = E->win_mode;
            if (m == 1) win_put(E, w, E->win_l0 + dx, E->win_t0 + dy);
            else {
                float l = E->win_l0, tp = E->win_t0, wd = E->win_w0, ht = E->win_h0, minh = bar_h(w) + 12;
                if (m & 4) wd = std::max(60.f, E->win_w0 + dx);
                if (m & 2) { wd = std::max(60.f, E->win_w0 - dx); l = E->win_l0 + E->win_w0 - wd; }
                if (m & 16) ht = std::max(minh, E->win_h0 + dy);
                if (m & 8) { ht = std::max(minh, E->win_h0 - dy); tp = E->win_t0 + E->win_h0 - ht; }
                if (m & 6) w->SetProperty("width", std::to_string((int)wd) + "px");
                if (m & 24) w->SetProperty("height", std::to_string((int)ht) + "px");
                if (m & 10) win_put(E, w, l, tp);
            }
        }
    }
    { // the edge under the mouse: its resize cursor
        Rml::Element* w = E->win.get() ? E->win.get() : window_of(hover);
        static Rml::ObserverPtr<Rml::Element> shown; // (the window whose cursor was set)
        if (Rml::Element* o = shown.get(); o && o != w) { o->RemoveProperty("cursor"); o->SetAttribute("data-edge", ""); shown = nullptr; }
        if (w) {
            std::string c = edge_cursor(E->win.get() && E->win_mode != 1 ? E->win_mode : win_edges(w, mx, my));
            if (attr(w, "data-edge") != c) { if (c.empty()) w->RemoveProperty("cursor"); else w->SetProperty("cursor", c); w->SetAttribute("data-edge", c); }
            shown = w->GetObserverPtr();
        }
    }
    canvas_mouse(E, hover, mx, my, buttons);
    std::string s;
    for (Rml::Element* e = hover; e && e != E->doc; e = e->GetParentNode())
        if (e->HasAttribute("status")) { s = attr(e, "status"); break; }
    if (s == E->status) return;
    E->status = s;
    Event x; x.kind = EV_STATUS; x.value = s; E->queue.push_back(x);
}

// a wheel turn over the form (hover = the element under the mouse): TRUE when a value
// control took it (with the value keys on), else the form should scroll
bool ux_events_wheel(int id, Rml::Element* hover, float dy, int mods) {
    auto it = all.find(id);
    if (it == all.end() || !hover || dy == 0) return false;
    Events* E = it->second.get();
    if (canvas_wheel(E, hover, dy)) return true;
    if (!value_keys[id]) return false;
    bool beside = false;
    Rml::Element* c = value_control(hover, E->doc, &beside);
    if (!c) return false;
    if (is_disabled(c)) return true;
    int dir = dy < 0 ? 1 : -1; // up = more
    // several notches in one slow frame are as many steps (a trackpad's flood is held at 8)
    int times = std::max(1, std::min(8, (int)std::lround(std::fabs(dy))));
    if (c->GetTagName() == "select") {
        auto* sel = dynamic_cast<Rml::ElementFormControlSelect*>(c);
        if (!sel) return true;
        int at = sel->GetSelection(), n = sel->GetNumOptions();
        for (int k = 0; k < times; k++) {
            int i = at - dir; // up = the one before
            while (i >= 0 && i < n && sel->GetOption(i) && sel->GetOption(i)->HasAttribute("disabled")) i -= dir; // (past group headers)
            if ((i < 0 || i >= n) && c->HasAttribute("wheel-round")) { // the host wants it to go on at the other end
                i = i < 0 ? n - 1 : 0;
                while (i >= 0 && i < n && sel->GetOption(i) && sel->GetOption(i)->HasAttribute("disabled")) i -= dir;
            }
            if (i < 0 || i >= n) break;
            at = i;
        }
        if (at != sel->GetSelection()) sel->SetSelection(at);
        return true;
    }
    for (int k = 0; k < times; k++) step_number(id, E, c, dir, mods);
    return true;
}

// a held SPINNER button repeats (each frame, before the context updates)
void ux_events_tick(int id) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    if (E->doc) { // a COLOR's swatch shows its field's colour (a colour it cannot read: as it was)
        Rml::ElementList sw;
        E->doc->QuerySelectorAll(sw, ".ux-swatch");
        for (Rml::Element* s : sw) {
            Rml::Element* f = swatch_field(s);
            auto* fc = f ? dynamic_cast<Rml::ElementFormControl*>(f) : nullptr;
            if (!fc) continue;
            std::string col = css_color(fc->GetValue());
            if (!col.empty() && attr(s, "data-shown") != col) { s->SetProperty("background-color", col); s->SetAttribute("data-shown", col); }
        }
        windows_place(E); // a window shown: placed once it has a size
        Rml::ElementList cvs; // a CANVAS's picture: placed as fitted / zoomed / panned
        E->doc->QuerySelectorAll(cvs, ".ux-canvas");
        for (Rml::Element* c : cvs) if (c->HasAttribute("data-canvas")) canvas_layout(E, c);
    }
    // a tooltip: its bubble after 0.5 s over the element, in the form (flipped above the
    // mouse / moved left at its edges); title= lines: a newline or &#10;
    Rml::Element* tf = E->tip_of.get();
    if (tf && !E->tip.get() && !E->tip_pressed && E->doc && now_s() - E->tip_since >= 0.5 && tf->IsVisible(true)) {
        std::string tt = attr(tf, "title"), rml;
        for (size_t p = 0; (p = tt.find("&#10;", p)) != std::string::npos;) tt.replace(p, 5, "\n");
        for (char ch : tt) {
            if (ch == '\n') rml += "<br/>"; else if (ch == '<') rml += "&lt;"; else if (ch == '>') rml += "&gt;";
            else if (ch == '&') rml += "&amp;"; else if (ch != '\r') rml += ch;
        }
        Rml::ElementPtr b = E->doc->CreateElement("div");
        b->SetClass("ux-tip", true);
        b->SetInnerRML(rml);
        b->SetProperty("left", std::to_string((int)(E->tip_x + 12 * ui_scale)) + "px");
        b->SetProperty("top", std::to_string((int)(E->tip_y + 18 * ui_scale)) + "px");
        E->tip = E->doc->AppendChild(std::move(b))->GetObserverPtr();
    }
    if (Rml::Element* b = E->tip.get()) { // kept in the form (its size is known after a layout)
        Rml::Vector2f sz = b->GetBox().GetSize(Rml::BoxArea::Border);
        Rml::Vector2i dim = E->doc->GetContext() ? E->doc->GetContext()->GetDimensions() : Rml::Vector2i(0, 0);
        if (sz.x > 0 && dim.x > 0) {
            int bx = (int)(E->tip_x + 12 * ui_scale), by = (int)(E->tip_y + 18 * ui_scale);
            if (bx + sz.x > dim.x - 2) bx = std::max(2, dim.x - 2 - (int)sz.x);
            if (by + sz.y > dim.y - 2) by = std::max(2, (int)E->tip_y - 4 - (int)sz.y);
            std::string L = std::to_string(bx) + "px", T = std::to_string(by) + "px";
            if (attr(b, "data-at") != L + T) { b->SetProperty("left", L); b->SetProperty("top", T); b->SetAttribute("data-at", L + T); }
        }
    }
    if (E->doc) { // a TREE shows its value (the program may have set it)
        Rml::ElementList ts;
        E->doc->QuerySelectorAll(ts, "div.ux-tree");
        for (Rml::Element* tr : ts) {
            bool found = false;
            std::string v = ux_model_value_text(id, attr(tr, "data-tree"), &found);
            if (found && (!tr->HasAttribute("data-shown") || attr(tr, "data-shown") != v)) tree_show(tr, v);
        }
    }
    if (E->doc) { // a TABLE: its rows from data-rows, its chosen row from its value
        Rml::ElementList ts;
        E->doc->QuerySelectorAll(ts, "table.ux-table");
        for (Rml::Element* tb : ts) {
            if (tb->HasAttribute("data-rows")) table_fill(id, tb);
            bool found = false;
            std::string v = ux_model_value_text(id, attr(tb, "data-table"), &found);
            if (found && (!tb->HasAttribute("data-shown") || attr(tb, "data-shown") != v)) table_show(tb, v);
        }
    }
    if (E->doc) { // a BROWSER lists its folder (when its path / filter / view / sort changed)
        Rml::ElementList bs;
        E->doc->QuerySelectorAll(bs, "div.ux-browser");
        for (Rml::Element* b : bs) {
            browser_fill(id, b);
            if (Rml::Element* cr = browser_part(b, "ux-br-crumbs")) { // the path bar shows its end
                float want = std::max(0.f, cr->GetScrollWidth() - cr->GetClientWidth());
                if (std::fabs(cr->GetScrollLeft() - want) > 0.5f) cr->SetScrollLeft(want);
            }
        }
    }
    if (E->doc) { // a LIST shows its value (the program may have set it)
        Rml::ElementList ls;
        E->doc->QuerySelectorAll(ls, ".ux-list");
        for (Rml::Element* l : ls) {
            bool found = false;
            std::string v = ux_model_value_text(id, attr(l, "data-list"), &found);
            if (found && (!l->HasAttribute("data-shown") || attr(l, "data-shown") != v)) list_show(l, v);
        }
    }
    for (auto& mp : E->menus) { // an open menu: kept in the form (its size is known after a layout)
        Rml::Element* m = mp.get();
        if (!m || !E->doc || !E->doc->GetContext()) continue;
        Rml::Vector2f sz = m->GetBox().GetSize(Rml::BoxArea::Border);
        Rml::Vector2i dim = E->doc->GetContext()->GetDimensions();
        if (sz.x <= 0) continue;
        int wx = 0, wy = 0;
        std::sscanf(attr(m, "data-want").c_str(), "%d %d", &wx, &wy);
        if (wx + sz.x > dim.x - 2) wx = std::max(2, dim.x - 2 - (int)sz.x);
        if (wy + sz.y > dim.y - 2) wy = std::max(2, dim.y - 2 - (int)sz.y);
        std::string at = std::to_string(wx) + " " + std::to_string(wy);
        if (attr(m, "data-at") != at) { m->SetProperty("left", std::to_string(wx) + "px"); m->SetProperty("top", std::to_string(wy) + "px"); m->SetAttribute("data-at", at); }
    }
    Rml::Element* c = E->spin.get();
    if (!c || E->spin_dir == 0) return;
    double now = now_s();
    if (now < E->spin_next) return;
    if (is_disabled(c)) { E->spin = nullptr; E->spin_dir = 0; return; }
    E->spin_next = now + 0.06;
    step_number(id, E, c, E->spin_dir, E->spin_mods);
}

// a KEYBIND (<input type=key>) names a key: CTRL+ / ALT+ / SHIFT+ / META+ and the key, upper case
static std::string key_name(int k, int mods) {
    std::string s;
    if (mods & 1) s += "CTRL+";
    if (mods & 4) s += "ALT+";
    if (mods & 2) s += "SHIFT+";
    if (mods & 8) s += "META+";
    std::string n;
    switch (k) {
        case 8: n = "BACKSPACE"; break; case 9: n = "TAB"; break; case 13: n = "ENTER"; break;
        case 27: n = "ESC"; break; case 32: n = "SPACE"; break; case 127: n = "DEL"; break;
        case 18432: n = "UP"; break; case 20480: n = "DOWN"; break; case 19200: n = "LEFT"; break;
        case 19712: n = "RIGHT"; break; case 18176: n = "HOME"; break; case 20224: n = "END"; break;
        case 18688: n = "PGUP"; break; case 20736: n = "PGDN"; break; case 20992: n = "INS"; break;
        case 21248: n = "DEL"; break; case 34048: n = "F11"; break; case 34304: n = "F12"; break;
        default:
            if (k >= 15104 && k <= 17408 && (k & 255) == 0) n = "F" + std::to_string((k >> 8) - 58);
            else if (k >= 'a' && k <= 'z') n = std::string(1, (char)(k - 32));
            else if (k > 32 && k < 127) n = std::string(1, (char)k);
            else n = "KEY" + std::to_string(k);
    }
    return s + n;
}

// a key while a KEYBIND has the keyboard (uxr_form_keyhit, before RmlUi sees it): TRUE =
// taken. A key (with its modifiers) is KEYNAME - UX_poll% hands it to UX_host_keyname$,
// whose answer is the value -; Esc leaves it, Backspace / Delete clear it, Tab moves on.
// the program opens a popup menu (<menu id>) at x, y in the form; "" closes the open one
void ux_events_menu(int id, const std::string& name, float x, float y) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    if (name.empty()) { menus_close(E); return; }
    if (Rml::Element* m = menu_named(E, name)) menu_open(E, m, x, y);
}

// Esc (no modifiers): an open popup menu closes, else the modal window on top (UX_run%'s: CANCEL);
// TRUE when it was taken (sent here before the context: with nothing focused its keydown
// would reach the root, not the form)
bool ux_events_escape(int id) {
    auto it = all.find(id);
    if (it == all.end()) return false;
    Events* E = it->second.get();
    if (!E->menus.empty()) { menus_close(E); return true; }
    if (Rml::Element* w = top_modal(E)) { win_close_user(E, w, true); return true; }
    return false;
}
bool ux_events_keybind(int id, Rml::Element* f, int k, int mods, bool down) {
    if (!f || !f->IsClassSet("ux-key-field") || is_disabled(f)) return false;
    auto it = all.find(id);
    if (it == all.end()) return false;
    Events* E = it->second.get();
    if (k >= 100000) return true; // a modifier alone: it comes with the next key
    if (k == 9 && !(mods & (1 | 4 | 8))) return false; // (Tab / Shift+Tab: the next / last control)
    if (!down) return true;
    int plain = !(mods & (1 | 2 | 4 | 8));
    if (k == 27 && plain) { f->Blur(); return true; }
    if ((k == 8 || k == 21248 || k == 127) && plain) { user_set(id, E, f, ""); f->Blur(); return true; }
    if ((mods & 1) && k >= 1 && k <= 26 && k != 8 && k != 9 && k != 13) k = 'A' + k - 1; // (Ctrl+letter as a control code)
    if (k >= 'a' && k <= 'z') k -= 32;
    Event x; x.kind = EV_KEYNAME; x.target = target_of(f); x.value = key_name(k, mods); x.label = label_of(f);
    x.detail = std::to_string(k) + " " + std::to_string(mods & 15);
    E->asking = f->GetObserverPtr(); E->queue.push_back(x);
    f->Blur();
    return true;
}

void ux_events_free(int id) { ux_events_detach(id); all.erase(id); value_keys.erase(id); }

} // namespace ux

using namespace ux;

extern "C" {

int32_t uxr_events(int32_t id) { auto it = all.find(id); return it == all.end() ? 0 : (int32_t)it->second->queue.size(); }

int32_t uxr_event_next(int32_t id) {
    auto it = all.find(id);
    if (it == all.end() || it->second->queue.empty()) return 0;
    Events* E = it->second.get();
    E->current = E->queue.front(); E->queue.pop_front();
    if (!E->current.bound.empty()) {
        bool found = false;
        std::string v = ux_model_value_text(id, E->current.bound, &found);
        if (found) E->current.value = v;
    }
    return E->current.kind;
}

static Event* cur(int32_t id) { auto it = all.find(id); return it == all.end() ? nullptr : &it->second->current; }

const char* uxr_event_target(int32_t id) { Event* e = cur(id); return ret(e ? e->target : ""); }
const char* uxr_event_value(int32_t id) { Event* e = cur(id); return ret(e ? e->value : ""); }
int32_t uxr_event_x(int32_t id) { Event* e = cur(id); return e ? e->x : 0; }
int32_t uxr_event_y(int32_t id) { Event* e = cur(id); return e ? e->y : 0; }
int32_t uxr_event_button(int32_t id) { Event* e = cur(id); return e ? e->button : 0; }
const char* uxr_event_label(int32_t id) { Event* e = cur(id); return ret(e ? e->label : ""); }
const char* uxr_event_detail(int32_t id) { Event* e = cur(id); return ret(e ? e->detail : ""); }

void uxr_form_value_keys(int32_t id, int32_t on) { value_keys[id] = on != 0; }
// a window (<dialog> / <panel> id): show 1 shows it, 0 hides it, -1 asks; it answers 1 shown / 0 hidden / -1 none
int32_t uxr_form_window(int32_t id, const char* name, int32_t show) {
    auto it = all.find(id);
    if (it == all.end()) return -1;
    Events* E = it->second.get();
    Rml::Element* w = window_named(E, name ? name : "");
    if (!w) return -1;
    if (show >= 0) win_show(E, w, show != 0, false);
    return w->IsClassSet("ux-open") ? 1 : 0;
}
void uxr_form_menu(int32_t id, const char* name, int32_t x, int32_t y) { ux_events_menu(id, name ? name : "", (float)x, (float)y); }
// a BROWSER: PATH (go there), VIEW (list / details / thumbs), SORT (name / date / size / type
// [desc]), FILTER (accept=), THUMB (px), HIDDEN (1 / 0), REFRESH (list it again)
void uxr_form_browser(int32_t id, const char* name, const char* what, const char* value) {
    auto it = all.find(id);
    if (it == all.end() || !it->second->doc || !name || !what) return;
    Events* E = it->second.get();
    std::string w = upper(what), v = value ? value : "", nm = upper(name);
    Rml::ElementList bs; E->doc->QuerySelectorAll(bs, "div.ux-browser");
    for (Rml::Element* b : bs) {
        if (upper(attr(b, "data-browser")) != nm) continue;
        if (w == "PATH") browser_go(E, b, v, false);
        else if (w == "VIEW") b->SetAttribute("data-view", lower(v) == "details" || lower(v) == "thumbs" ? lower(v) : std::string("list"));
        else if (w == "SORT") b->SetAttribute("data-sort", lower(v));
        else if (w == "FILTER") b->SetAttribute("data-accept", v);
        else if (w == "THUMB") b->SetAttribute("data-thumb", v);
        else if (w == "HIDDEN") { if (v == "1" || upper(v) == "TRUE" || v == "-1") b->SetAttribute("data-hidden", "1"); else b->RemoveAttribute("data-hidden"); }
        else if (w == "REFRESH") b->SetAttribute("data-serial", std::to_string(std::atoi(attr(b, "data-serial").c_str()) + 1));
    }
}
// a place every BROWSER with places lists (a label "" clears them)
void uxr_browser_place(const char* label, const char* path) {
    std::string l = label ? label : "";
    if (l.empty()) { host_places.clear(); return; }
    host_places.push_back({l, path ? path : ""});
}
// a CANVAS's view: zoom 0 = fit the box, else that zoom with the picture centred
void uxr_form_canvas_view(int32_t id, const char* name, float zoom) {
    auto it = all.find(id);
    if (it == all.end() || !name) return;
    Events* E = it->second.get();
    std::string nm = upper(name);
    auto& v = E->views[nm];
    v.fit = zoom <= 0;
    if (!v.fit && E->doc) {
        Rml::ElementList cvs; E->doc->QuerySelectorAll(cvs, ".ux-canvas");
        int iw, ih;
        for (Rml::Element* c : cvs) if (attr(c, "data-canvas") == nm && ux_canvas_size(nm, iw, ih)) {
            Rml::Vector2f b = c->GetBox().GetSize(Rml::BoxArea::Content);
            v.z = std::clamp(zoom, 0.05f, 64.f); v.ox = std::floor((b.x - iw * v.z) / 2); v.oy = std::floor((b.y - ih * v.z) / 2);
        }
    }
    v.shown.clear();
}
// a CANVAS's line between two halves of its picture, at a share of its width (below 0 = none)
void uxr_form_canvas_split(int32_t id, const char* name, float at) {
    auto it = all.find(id);
    if (it == all.end() || !name) return;
    it->second->views[upper(name)].split = at;
}

// the answer to the last ASK: the control takes it (clamped) as if the user set it
void uxr_form_answer(int32_t id, const char* v) {
    auto it = all.find(id);
    if (it == all.end() || !v) return;
    Events* E = it->second.get();
    Rml::Element* c = E->asking.get();
    E->asking = nullptr;
    if (!c) return;
    std::string t = v;
    char* end = nullptr; double d = strtod(t.c_str(), &end);
    if (is_value_input(c)) { if (!sum_of(t, d) && end == t.c_str()) return; t = num_txt(fit(c, d)); }
    user_set(id, E, c, t);
}

// RANDOMIZE: every value the user can set moved toward a random one by amount (0..1; 1 =
// any value) - a slider / number box within min / max on its step, a choice (select,
// radio group) or a checkbox changed with that chance, a colour mixed toward a random
// one. Left alone: text, disabled controls, a control (or a row around it) with
// random="off". Nothing is set: NAME=value lines for the program to apply.
static bool random_off(Rml::Element* e, Rml::Element* doc) {
    for (Rml::Element* s = e; s && s != doc; s = s->GetParentNode())
        if (lower(attr(s, "random")) == "off" || lower(attr(s, "random")) == "no") return true;
    return false;
}
// The choices of the value named name (as the form gives it outward): a select's options
// (not disabled - an optgroup header is one), a radio group's values; one a line, in the
// form's order. "" when it is neither.
const char* uxr_form_choices(int32_t id, const char* name) {
    auto it = all.find(id);
    if (it == all.end() || !it->second->doc || !name) return ret("");
    Rml::ElementDocument* doc = it->second->doc;
    std::string want = lower(name), out;
    Rml::ElementList els;
    doc->GetElementsByTagName(els, "select");
    for (Rml::Element* e : els) {
        if (lower(ux_outer_name(binding(e))) != want) continue;
        auto* sel = dynamic_cast<Rml::ElementFormControlSelect*>(e);
        if (!sel) continue;
        for (int i = 0; i < sel->GetNumOptions(); i++) { Rml::Element* o = sel->GetOption(i); if (o && !o->HasAttribute("disabled")) out += attr(o, "value") + "\n"; }
        return ret(out);
    }
    els.clear();
    doc->GetElementsByTagName(els, "input");
    for (Rml::Element* e : els)
        if (lower(attr(e, "type")) == "radio" && lower(ux_outer_name(binding(e))) == want) out += attr(e, "value") + "\n";
    return ret(out);
}

static std::string hex2(int v) { char b[4]; snprintf(b, sizeof b, "%02X", std::clamp(v, 0, 255)); return b; }

const char* uxr_form_random_values(int32_t id, double amount, int32_t seed) {
    auto it = all.find(id);
    if (it == all.end() || !it->second->doc) return ret("");
    Rml::ElementDocument* doc = it->second->doc;
    amount = std::clamp(amount, 0.0, 1.0);
    std::mt19937 rng((uint32_t)seed);
    std::uniform_real_distribution<double> U(0.0, 1.0);
    std::string out;
    std::map<std::string, std::vector<std::string>> radios; std::vector<std::string> radio_order;
    auto add = [&](const std::string& b, const std::string& v) { out += ux_outer_name(b) + "=" + v + "\n"; };
    Rml::ElementList els;
    doc->GetElementsByTagName(els, "input");
    Rml::ElementList sels; doc->GetElementsByTagName(sels, "select");
    els.insert(els.end(), sels.begin(), sels.end());
    for (Rml::Element* e : els) {
        std::string b = binding(e);
        if (b.empty() || (b.size() > 1 && lower(b.substr(0, 2)) == "ux")) continue;
        if (is_disabled(e) || random_off(e, doc)) continue;
        std::string ty = lower(attr(e, "type"));
        if (e->GetTagName() == "select") {
            auto* sel = dynamic_cast<Rml::ElementFormControlSelect*>(e);
            if (!sel || U(rng) >= amount) continue;
            std::vector<std::string> ch;
            for (int i = 0; i < sel->GetNumOptions(); i++) { Rml::Element* o = sel->GetOption(i); if (o && !o->HasAttribute("disabled")) ch.push_back(attr(o, "value")); }
            if (!ch.empty()) add(b, ch[(size_t)(U(rng) * ch.size()) % ch.size()]);
        } else if (ty == "radio") {
            if (!radios.count(b)) radio_order.push_back(b);
            radios[b].push_back(attr(e, "value"));
        } else if (ty == "checkbox") {
            if (U(rng) < amount) add(b, U(rng) < 0.5 ? "-1" : "0");
        } else if (is_value_input(e)) {
            bool found = false; std::string now = ux_model_value_text(id, b, &found); // (the store: the element may not have caught up)
            auto* c = dynamic_cast<Rml::ElementFormControl*>(e);
            double cur = strtod(found ? now.c_str() : (c ? c->GetValue().c_str() : "0"), nullptr);
            bool range = ty == "range";
            double lo = num_attr(e, "min", range ? 0 : cur - 10), hi = num_attr(e, "max", range ? 100 : cur + 10);
            if (lo > hi) std::swap(lo, hi);
            // random-min / random-max: where a random value may go (inside min / max) - and a
            // value outside it now is clamped into it, so the result is always in it
            double rlo = std::clamp(num_attr(e, "random-min", lo), lo, hi), rhi = std::clamp(num_attr(e, "random-max", hi), lo, hi);
            if (rlo > rhi) std::swap(rlo, rhi);
            double v = cur + amount * (rlo + U(rng) * (rhi - rlo) - cur), st = num_attr(e, "step", 1);
            if (st > 0) v = lo + std::round((v - lo) / st) * st;
            if (amount > 0) v = std::min(rhi, std::max(rlo, v));
            add(b, num_txt(std::min(hi, std::max(lo, v))));
        } else if (e->IsClassSet("ux-color-field") || e->IsClassSet("ux-color")) {
            bool found = false; std::string t = ux_model_value_text(id, b, &found);
            if (!found) { auto* c = dynamic_cast<Rml::ElementFormControl*>(e); t = c ? c->GetValue() : ""; }
            if (!t.empty() && t[0] == '#') t.erase(0, 1);
            if (t.size() == 3) t = std::string() + t[0] + t[0] + t[1] + t[1] + t[2] + t[2];
            unsigned long rgb = t.size() >= 6 ? strtoul(t.substr(0, 6).c_str(), nullptr, 16) : 0x808080;
            std::string r = "#";
            for (int sh = 16; sh >= 0; sh -= 8) { int ch = (int)((rgb >> sh) & 255); r += hex2((int)std::lround(ch + amount * (U(rng) * 255 - ch))); }
            add(b, r);
        }
    }
    for (auto& b : radio_order) {
        auto& ch = radios[b];
        if (!ch.empty() && U(rng) < amount) add(b, ch[(size_t)(U(rng) * ch.size()) % ch.size()]);
    }
    return ret(out);
}

int32_t uxr_form_result(int32_t id) { auto it = all.find(id); return it == all.end() ? 0 : it->second->result; }

} // extern "C"
