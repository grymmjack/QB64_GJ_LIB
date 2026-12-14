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
#include <cctype>
#include <deque>
#include <map>
#include <memory>

namespace ux {

std::string ux_model_value_text(int id, const std::string& name, bool* found);
void ux_model_reset(int id);

enum { EV_CHANGE = 1, EV_INPUT, EV_CLICK, EV_SUBMIT, EV_CANCEL, EV_FOCUS, EV_OPEN, EV_CLOSE, EV_CANVAS, EV_ACTION, EV_RESET, EV_STATUS, EV_SOUND };

struct Event { int kind = 0; std::string target, value, bound; int x = 0, y = 0, button = 0; };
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
};

static std::map<int, std::unique_ptr<Events>> all;

static std::string upper(std::string s) { for (auto& c : s) c = (char)std::toupper((unsigned char)c); return s; }
static std::string lower(std::string s) { for (auto& c : s) c = (char)std::tolower((unsigned char)c); return s; }

static std::string attr(Rml::Element* e, const char* name) { return e->GetAttribute<Rml::String>(name, ""); }

static std::string binding(Rml::Element* e) {
    std::string b = attr(e, "data-value");
    if (b.empty()) b = attr(e, "data-checked");
    return b;
}

static std::string target_of(Rml::Element* e) {
    std::string t = attr(e, "name");
    if (t.empty()) t = binding(e);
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

static void commit(int id, Events* E, Rml::Element* e) {
    auto it = std::find_if(E->pending.begin(), E->pending.end(), [e](const Rml::ObserverPtr<Rml::Element>& p) { return p.get() == e; });
    if (it == E->pending.end()) return;
    E->pending.erase(it);
    push(E, EV_CHANGE, e, value_of(id, e, nullptr));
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
    if (type == "change" && in_update) return;
    if (type == "change") {
        if (is_live(t)) {
            if (ev.GetParameter<bool>("linebreak", false)) { commit(id, E, t); return; } // Enter commits
            if (!is_pending(E, t)) E->pending.push_back(t->GetObserverPtr());
            push(E, EV_INPUT, t, value_of(id, t, &ev));
        } else push(E, EV_CHANGE, t, value_of(id, t, &ev));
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
        // the clickable this click is on: a button, a link, or anything with action=
        Rml::Element* c = t;
        for (; c && c != E->doc; c = c->GetParentNode()) {
            std::string tag = c->GetTagName();
            std::string ty = lower(attr(c, "type"));
            if (tag == "button" || tag == "a" || c->HasAttribute("action") ||
                (tag == "input" && (ty == "button" || ty == "submit" || ty == "reset"))) break;
        }
        if (!c || c == E->doc) return;
        if (c->IsPseudoClassSet("disabled") || c->HasAttribute("disabled")) return;
        std::string action = lower(attr(c, "action"));
        if (action.empty()) {
            std::string ty = lower(attr(c, "type"));
            if (ty == "submit" || ty == "reset") action = ty;
            else if (c->GetTagName() == "a" && c->HasAttribute("href")) action = "open " + attr(c, "href");
        }
        Event x; x.target = target_of(c);
        if (action.empty() || action == "button") x.kind = EV_CLICK;
        else if (action == "submit") { x.kind = EV_SUBMIT; E->result = 1; }
        else if (action == "cancel") { x.kind = EV_CANCEL; E->result = 2; }
        else if (action == "close") { x.kind = EV_CLOSE; E->result = 3; }
        else if (action == "reset") { x.kind = EV_RESET; ux_model_reset(id); }
        else { x.kind = EV_ACTION; x.value = attr(c, "action"); if (x.value.empty()) x.value = action; }
        x.button = ev.GetParameter<int>("button", 0) + 1;
        x.x = (int)ev.GetParameter<float>("mouse_x", 0.f);
        x.y = (int)ev.GetParameter<float>("mouse_y", 0.f);
        E->queue.push_back(x);
    }
}

static const char* kinds[] = {"click", "change", "focus", "blur"};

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

// the mouse let go: a dragged range commits
void ux_events_mouse_up(int id) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    E->pending.erase(std::remove_if(E->pending.begin(), E->pending.end(),
        [](const Rml::ObserverPtr<Rml::Element>& p) { return !p; }), E->pending.end());
    std::vector<Rml::Element*> done;
    for (auto& p : E->pending) if (lower(attr(p.get(), "type")) == "range") done.push_back(p.get());
    for (auto* e : done) commit(id, E, e);
}

// the mouse moved (hover = the element under it, nullptr = it left the form): the status text
void ux_events_hover(int id, Rml::Element* hover) {
    auto it = all.find(id);
    if (it == all.end()) return;
    Events* E = it->second.get();
    std::string s;
    for (Rml::Element* e = hover; e && e != E->doc; e = e->GetParentNode())
        if (e->HasAttribute("status")) { s = attr(e, "status"); break; }
    if (s == E->status) return;
    E->status = s;
    Event x; x.kind = EV_STATUS; x.value = s; E->queue.push_back(x);
}

void ux_events_free(int id) { ux_events_detach(id); all.erase(id); }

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

int32_t uxr_form_result(int32_t id) { auto it = all.find(id); return it == all.end() ? 0 : it->second->result; }

} // extern "C"
