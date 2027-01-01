// ux_slider.cpp - what a slider shows inside its track: its outline, the filled part, a small tick per
// step, a large tick at its default; and the line on the knob while it stands on the default.
//
// Two decorators of our own (RmlUi has none that knows a slider's numbers), used by the
// default sheet:
//     input.range slidertrack { decorator: ux-slider(<outline> <fill> <tick> <mark>); }
//     input.range sliderbar   { decorator: ux-slider-knob(<line>); }
// A colour with alpha 0 leaves its piece away. On the <input type=range>:
//     ticks="N"     a tick every N (none = no ticks; else one per step while they are 4 px apart)
//     fill="left"   from its low end; "default" from its default; "none". Without it: from the
//                   default when it runs from minus to plus, else from the low end
//     mark="none"   no large tick, no line on the knob (a play position has no default)
#include "ux_rml_internal.h"
#include <RmlUi/Core/DecorationTypes.h>
#include <algorithm>
#include <cmath>
#include <cstring>

namespace ux {
namespace {

using Rml::Vector2f;

struct Look { // all that decides the picture: when it is the same, the same geometry is drawn
    int len, high;             // the track, along / across
    int fill1, fill2;          // the filled part, from - to
    int mark;                  // the default's place (-1: none)
    int px, tickLong;          // a line's thickness, a tick's length
    int vertical;
    float first, gap; int n;   // the ticks: the first's place, px between them, how many
    uint8_t c[5][4];           // fill, tick, tick over the fill, mark, outline
};

Rml::Element* slider_of(Rml::Element* part) {
    Rml::Element* e = part->GetParentNode();
    return e && e->GetTagName() == "input" ? e : nullptr;
}
float dp(Rml::Element* e) { Rml::Context* c = e->GetContext(); return c ? c->GetDensityIndependentPixelRatio() : 1.f; }
int px_of(float v, float r) { return std::max(1, (int)std::lround(v * r)); }

void put(uint8_t* to, Rml::Colourb c, float opacity) {
    to[0] = c.red; to[1] = c.green; to[2] = c.blue;
    to[3] = (uint8_t)std::lround(std::clamp(c.alpha * opacity, 0.f, 255.f));
}
Rml::ColourbPremultiplied colour(const uint8_t* c) { return Rml::Colourb(c[0], c[1], c[2], c[3]).ToPremultiplied(); }

void quad(Rml::Mesh& m, bool vertical, float along, float across, float l, float a, const uint8_t* c) {
    if (l <= 0 || a <= 0 || c[3] == 0) return;
    if (vertical) Rml::MeshUtilities::GenerateQuad(m, Vector2f(across, along), Vector2f(a, l), colour(c));
    else Rml::MeshUtilities::GenerateQuad(m, Vector2f(along, across), Vector2f(l, a), colour(c));
}

template <class L> struct Data { L look; bool made = false; Rml::Geometry geometry; };

class SliderDecorator : public Rml::Decorator {
public:
    Rml::Colourb outline, fill, tick, mark;
    Rml::DecoratorDataHandle GenerateElementData(Rml::Element*, Rml::BoxArea) const override {
        return reinterpret_cast<Rml::DecoratorDataHandle>(new Data<Look>());
    }
    void ReleaseElementData(Rml::DecoratorDataHandle h) const override { delete reinterpret_cast<Data<Look>*>(h); }
    void RenderElement(Rml::Element* track, Rml::DecoratorDataHandle h) const override {
        auto* d = reinterpret_cast<Data<Look>*>(h);
        Rml::Element* e = slider_of(track);
        SliderState s;
        if (!e || !ux_slider_state(e, s)) return;
        Rml::Element* knob = nullptr;
        for (int i = 0; i < e->GetNumChildren(true) && !knob; i++) if (e->GetChild(i)->GetTagName() == "sliderbar") knob = e->GetChild(i);
        if (!knob) return;
        const float r = dp(track);
        Look k; memset(&k, 0, sizeof k);
        k.vertical = e->GetAttribute<Rml::String>("orientation", "") == "vertical";
        const int ax = k.vertical ? 1 : 0;
        const Vector2f in = track->GetBox().GetSize(), bar = knob->GetBox().GetSize(Rml::BoxArea::Border);
        const Vector2f edge(track->GetBox().GetEdge(Rml::BoxArea::Border, Rml::BoxEdge::Left), track->GetBox().GetEdge(Rml::BoxArea::Border, Rml::BoxEdge::Top));
        // (as RmlUi places the knob: from the track's border on, over its content's length less its own)
        auto margin = [&](Rml::BoxEdge b) { return knob->GetBox().GetEdge(Rml::BoxArea::Margin, b); };
        const float before = margin(ax ? Rml::BoxEdge::Top : Rml::BoxEdge::Left), after = margin(ax ? Rml::BoxEdge::Bottom : Rml::BoxEdge::Right);
        const float way = in[ax] - bar[ax] - before - after, from = before + bar[ax] / 2 - edge[ax];
        k.len = (int)std::lround(in[ax]); k.high = (int)std::lround(in[1 - ax]);
        k.px = px_of(1, r);
        if (way < 1 || k.high < 4 * k.px) return;
        auto at = [&](double v) { return from + way * (float)((v - s.lo) / (s.hi - s.lo)); };
        k.tickLong = std::min(px_of(4, r), std::max(1, (k.high - 2 * k.px) / 3));
        const float o = track->GetComputedValues().opacity();
        put(k.c[0], fill, o); put(k.c[1], tick, o); put(k.c[3], mark, o); put(k.c[4], outline, o);
        // (a tick over the fill: most of the way to the large tick's colour, or it drowns)
        for (int i = 0; i < 3; i++) k.c[2][i] = (uint8_t)std::lround(k.c[1][i] + (k.c[3][i] - k.c[1][i]) * 0.72f);
        k.c[2][3] = k.c[1][3];
        k.mark = s.has_mark ? (int)std::lround(at(s.dflt) - k.px) : -1;
        // the fill
        const int here = (int)std::lround(at(s.value));
        if (s.fill == 1) { k.fill1 = k.px; k.fill2 = here; }
        else if (s.fill == 2) { int b = (int)std::lround(at(s.dflt)); k.fill1 = std::min(b, here); k.fill2 = std::max(b, here); }
        // the ticks
        if (s.every > 0) {
            const double first = s.ticks_from + std::ceil((s.lo - s.ticks_from) / s.every - 1e-6) * s.every;
            const int n = (int)std::floor((s.hi - first) / s.every + 1e-6) + 1;
            const float gap = way * (float)(s.every / (s.hi - s.lo));
            if (n > 1 && gap >= (s.every_set ? 2.f : 4.f) * r - 0.01f) { k.n = n; k.first = at(first); k.gap = gap; }
        }
        if (!d->made || memcmp(&k, &d->look, sizeof k) != 0) {
            d->look = k; d->made = true;
            Rml::Mesh m;
            const float t = (float)k.px, foot = (float)(k.high - k.px - k.tickLong), deep = (float)(k.high - 2 * k.px);
            quad(m, k.vertical, (float)k.fill1, t, (float)(k.fill2 - k.fill1), deep, k.c[0]);
            for (int i = 0; i < k.n; i++) {
                const int x = (int)std::floor(k.first + k.gap * i - t / 2 + 0.5f);
                if (k.mark >= 0 && x + k.px > k.mark && x < k.mark + 2 * k.px) continue; // (the large one stands there)
                if (x < k.px || x + 2 * k.px > k.len) continue;
                const bool over = k.c[0][3] > 0 && x >= k.fill1 && x + k.px <= k.fill2;
                quad(m, k.vertical, (float)x, foot, t, (float)k.tickLong, k.c[over ? 2 : 1]);
            }
            if (k.mark >= 0) quad(m, k.vertical, (float)k.mark, t, 2 * t, deep, k.c[3]);
            quad(m, k.vertical, 0, 0, (float)k.len, t, k.c[4]); // (the outline: four lines that do not overlap, it may be see-through)
            quad(m, k.vertical, 0, (float)k.high - t, (float)k.len, t, k.c[4]);
            quad(m, k.vertical, 0, t, t, deep, k.c[4]);
            quad(m, k.vertical, (float)k.len - t, t, t, deep, k.c[4]);
            d->geometry = m.indices.empty() ? Rml::Geometry() : track->GetRenderManager()->MakeGeometry(std::move(m));
        }
        if (d->geometry) d->geometry.Render((track->GetAbsoluteOffset(Rml::BoxArea::Border) + edge).Round());
    }
};

struct KnobLook { int w, h, on, vertical, px; uint8_t c[4]; };

class KnobDecorator : public Rml::Decorator {
public:
    Rml::Colourb line;
    Rml::DecoratorDataHandle GenerateElementData(Rml::Element*, Rml::BoxArea) const override {
        return reinterpret_cast<Rml::DecoratorDataHandle>(new Data<KnobLook>());
    }
    void ReleaseElementData(Rml::DecoratorDataHandle h) const override { delete reinterpret_cast<Data<KnobLook>*>(h); }
    void RenderElement(Rml::Element* knob, Rml::DecoratorDataHandle h) const override {
        auto* d = reinterpret_cast<Data<KnobLook>*>(h);
        Rml::Element* e = slider_of(knob);
        SliderState s;
        if (!e || !ux_slider_state(e, s) || !s.has_mark || !s.on_default) return;
        KnobLook k; memset(&k, 0, sizeof k);
        const Vector2f b = knob->GetBox().GetSize(Rml::BoxArea::Border);
        k.w = (int)std::lround(b.x); k.h = (int)std::lround(b.y); k.px = px_of(1, dp(knob));
        k.vertical = e->GetAttribute<Rml::String>("orientation", "") == "vertical";
        put(k.c, line, knob->GetComputedValues().opacity());
        if (!d->made || memcmp(&k, &d->look, sizeof k) != 0) {
            d->look = k; d->made = true;
            Rml::Mesh m;
            const int thick = k.vertical ? k.h : k.w, length = k.vertical ? k.w : k.h;
            const int w = thick >= 7 * k.px ? 2 * k.px : k.px, end = length >= 9 * k.px ? 3 * k.px : k.px;
            quad(m, k.vertical, (float)((thick - w) / 2), (float)end, (float)w, (float)(length - 2 * end), k.c);
            d->geometry = m.indices.empty() ? Rml::Geometry() : knob->GetRenderManager()->MakeGeometry(std::move(m));
        }
        if (d->geometry) d->geometry.Render(knob->GetAbsoluteOffset(Rml::BoxArea::Border).Round());
    }
};

class SliderInstancer : public Rml::DecoratorInstancer {
    Rml::PropertyId outline, fill, tick, mark;
public:
    SliderInstancer() {
        outline = RegisterProperty("outline-color", "transparent").AddParser("color").GetId();
        fill = RegisterProperty("fill-color", "transparent").AddParser("color").GetId();
        tick = RegisterProperty("tick-color", "transparent").AddParser("color").GetId();
        mark = RegisterProperty("mark-color", "transparent").AddParser("color").GetId();
        RegisterShorthand("decorator", "outline-color, fill-color, tick-color, mark-color", Rml::ShorthandType::FallThrough);
    }
    Rml::SharedPtr<Rml::Decorator> InstanceDecorator(const Rml::String&, const Rml::PropertyDictionary& p, const Rml::DecoratorInstancerInterface&) override {
        auto d = Rml::MakeShared<SliderDecorator>();
        d->outline = p.GetProperty(outline)->Get<Rml::Colourb>();
        d->fill = p.GetProperty(fill)->Get<Rml::Colourb>();
        d->tick = p.GetProperty(tick)->Get<Rml::Colourb>();
        d->mark = p.GetProperty(mark)->Get<Rml::Colourb>();
        return d;
    }
};
class KnobInstancer : public Rml::DecoratorInstancer {
    Rml::PropertyId line;
public:
    KnobInstancer() {
        line = RegisterProperty("line-color", "transparent").AddParser("color").GetId();
        RegisterShorthand("decorator", "line-color", Rml::ShorthandType::FallThrough);
    }
    Rml::SharedPtr<Rml::Decorator> InstanceDecorator(const Rml::String&, const Rml::PropertyDictionary& p, const Rml::DecoratorInstancerInterface&) override {
        auto d = Rml::MakeShared<KnobDecorator>();
        d->line = p.GetProperty(line)->Get<Rml::Colourb>();
        return d;
    }
};
std::unique_ptr<SliderInstancer> slider_instancer;
std::unique_ptr<KnobInstancer> knob_instancer;
} // namespace

void ux_slider_register() { // (after Rml::Initialise: the colour parser is there)
    slider_instancer = std::make_unique<SliderInstancer>();
    knob_instancer = std::make_unique<KnobInstancer>();
    Rml::Factory::RegisterDecoratorInstancer("ux-slider", slider_instancer.get());
    Rml::Factory::RegisterDecoratorInstancer("ux-slider-knob", knob_instancer.get());
}
void ux_slider_free() { slider_instancer.reset(); knob_instancer.reset(); } // (after Rml::Shutdown)
} // namespace ux
