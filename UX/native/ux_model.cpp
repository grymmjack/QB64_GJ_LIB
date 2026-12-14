// ux_model.cpp - the value store behind a form.
//
// A form's values have no compiled struct: their names come from the form itself. Before
// a document loads, its RML is scanned for the names its data bindings use (data-value,
// data-checked, data-if, data-attr-*, data-event-* statements, {{ text }}), and each one
// is bound into the form's data model "ux" with a getter / setter onto the store below.
// Initial values come from the bound controls (value=, checked, the text of a textarea).
//
// The store is case-insensitive (BASIC names are): "Speed" and "speed" in one form are
// one value. A value is a number or text; its kind is set by its first value and kept -
// text set into a number is read the way VAL reads it. Numbers the form gets as text
// print like BASIC's STR$ without the leading space. TRUE is -1.
//
// The form's changes queue up for the program (uxr_value_changed); the program's sets
// are pushed to the form at the next update (ux_model_sync).
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <map>
#include <memory>
#include <set>

namespace ux {

enum { V_NONE = 0, V_NUM = 1, V_STR = 2 };

struct Value {
    int kind = V_NONE;
    double num = 0;
    std::string str;
    bool dirty = false;             // set by the program, not yet pushed to the form
    bool flag = false;              // a checkbox's data-checked: RmlUi gets a bool (else it
                                    // compares text with the box's value=, as for a radio)
};

struct Model {
    std::map<std::string, Value> values;            // by lower-case name
    std::vector<std::string> order;                 // lower-case names, first seen first
    std::map<std::string, std::set<std::string>> spellings; // lower -> names as the form writes them
    std::deque<std::string> changed;                // lower-case names the form changed
    std::map<std::string, Value> defaults;          // the form's first values (action="reset")
    Rml::DataModelHandle handle;
    bool bound = false;
};

static std::map<int, std::unique_ptr<Model>> models;

static std::string lower(const std::string& s) {
    std::string r(s);
    for (auto& c : r) c = (char)std::tolower((unsigned char)c);
    return r;
}

static Model* model_of(int id, bool make) {
    auto it = models.find(id);
    if (it != models.end()) return it->second.get();
    if (!make) return nullptr;
    auto m = std::make_unique<Model>();
    Model* p = m.get();
    models[id] = std::move(m);
    return p;
}

static Value& value_of(Model* m, const std::string& name) {
    std::string k = lower(name);
    auto it = m->values.find(k);
    if (it == m->values.end()) { m->order.push_back(k); return m->values[k]; }
    return it->second;
}

// BASIC's VAL: a leading number, else 0 (also &H hex, TRUE / FALSE)
static double val_of(const std::string& s) {
    size_t i = 0;
    while (i < s.size() && std::isspace((unsigned char)s[i])) i++;
    if (s.size() - i >= 2 && s[i] == '&' && (s[i + 1] == 'H' || s[i + 1] == 'h'))
        return (double)std::strtoll(s.c_str() + i + 2, nullptr, 16);
    std::string l = lower(s.substr(i));
    if (l == "true") return -1;
    if (l == "false") return 0;
    return std::strtod(s.c_str() + i, nullptr);
}

std::string num_text(double v) {
    if (std::isfinite(v) && v == std::floor(v) && std::fabs(v) < 1e15) {
        char b[32]; std::snprintf(b, sizeof b, "%.0f", v); return b;
    }
    char b[40]; std::snprintf(b, sizeof b, "%.7g", v);  // SINGLE-like, as STR$ prints
    std::string r(b);
    if (r.rfind("0.", 0) == 0) r.erase(0, 1);           // STR$(.5) = " .5"
    else if (r.rfind("-0.", 0) == 0) r.erase(1, 1);
    return r;
}

static bool is_number_text(const std::string& s) {
    if (s.empty()) return false;
    char* end = nullptr;
    std::strtod(s.c_str(), &end);
    while (end && *end && std::isspace((unsigned char)*end)) end++;
    return end && *end == 0 && !std::isspace((unsigned char)s[0]);
}

static void get_value(const Value& v, Rml::Variant& out) {
    if (v.flag) out = v.kind == V_STR ? val_of(v.str) != 0 : v.num != 0;
    else if (v.kind == V_STR) out = Rml::String(v.str);
    else out = v.num;
}

// the form set a value
static bool set_from_form(Model* m, const std::string& k, const Rml::Variant& in) {
    Value& v = m->values[k];
    double n = 0; std::string s; bool isnum = false;
    switch (in.GetType()) {
    case Rml::Variant::BOOL: n = in.Get<bool>() ? -1 : 0; isnum = true; break;
    case Rml::Variant::STRING: s = in.Get<Rml::String>(); break;
    case Rml::Variant::NONE: return false;
    default: n = in.Get<double>(); isnum = true; break;
    }
    if (v.kind == V_NONE) v.kind = isnum ? V_NUM : (is_number_text(s) ? V_NUM : V_STR);
    bool same;
    if (v.kind == V_NUM) {
        if (!isnum) n = val_of(s);
        same = v.num == n; v.num = n;
    } else {
        if (isnum) s = num_text(n);
        same = v.str == s; v.str = s;
    }
    if (same) return false;
    if (std::find(m->changed.begin(), m->changed.end(), k) == m->changed.end()) m->changed.push_back(k);
    return true;
}

// ------------------------------------------------------------------ scanning the RML
static std::string decode_entities(const std::string& s) {
    if (s.find('&') == std::string::npos) return s;
    std::string r; r.reserve(s.size());
    for (size_t i = 0; i < s.size(); i++) {
        if (s[i] == '&') {
            static const char* ent[][2] = {{"&lt;", "<"}, {"&gt;", ">"}, {"&amp;", "&"}, {"&quot;", "\""}, {"&apos;", "'"}};
            bool hit = false;
            for (auto& e : ent) {
                size_t n = std::strlen(e[0]);
                if (s.compare(i, n, e[0]) == 0) { r += e[1]; i += n - 1; hit = true; break; }
            }
            if (hit) continue;
        }
        r += s[i];
    }
    return r;
}

// the variable names an RmlUi data expression reads or writes
static void expr_names(const std::string& e, const std::set<std::string>& skip, std::set<std::string>& out) {
    size_t i = 0, n = e.size();
    bool after_pipe = false;
    while (i < n) {
        char c = e[i];
        if (c == '\'' || c == '"') { // a string literal
            char q = c; i++;
            while (i < n && e[i] != q) { if (e[i] == '\\') i++; i++; }
            i++; continue;
        }
        if (std::isdigit((unsigned char)c)) { while (i < n && (std::isalnum((unsigned char)e[i]) || e[i] == '.')) i++; continue; }
        if (std::isalpha((unsigned char)c) || c == '_') {
            size_t s = i;
            while (i < n && (std::isalnum((unsigned char)e[i]) || e[i] == '_')) i++;
            std::string id = e.substr(s, i - s);
            size_t j = i; while (j < n && std::isspace((unsigned char)e[j])) j++;
            bool member = j < n && (e[j] == '.' || e[j] == '[');
            bool call = j < n && e[j] == '(';
            if (!after_pipe && !member && !call && !skip.count(id) && id != "true" && id != "false" && id != "ev")
                out.insert(id);
            after_pipe = false;
            continue;
        }
        if (c == '|' && !(i + 1 < n && e[i + 1] == '|') && !(i > 0 && e[i - 1] == '|')) after_pipe = true;
        else if (!std::isspace((unsigned char)c)) after_pipe = false;
        i++;
    }
}

struct Tag { std::string name; std::vector<std::pair<std::string, std::string>> attrs; size_t end = 0; };

static bool read_tag(const std::string& r, size_t at, Tag& t) {
    size_t i = at + 1, n = r.size();
    if (i >= n || !(std::isalpha((unsigned char)r[i]))) return false;
    size_t s = i;
    while (i < n && (std::isalnum((unsigned char)r[i]) || r[i] == '-' || r[i] == '_' || r[i] == ':')) i++;
    t.name = lower(r.substr(s, i - s)); t.attrs.clear();
    for (;;) {
        while (i < n && std::isspace((unsigned char)r[i])) i++;
        if (i >= n) return false;
        if (r[i] == '>' || (r[i] == '/' && i + 1 < n && r[i + 1] == '>')) { t.end = r.find('>', i) + 1; return true; }
        s = i;
        while (i < n && !std::isspace((unsigned char)r[i]) && r[i] != '=' && r[i] != '>' && r[i] != '/') i++;
        std::string an = lower(r.substr(s, i - s)), av;
        if (an.empty()) { i++; continue; }
        while (i < n && std::isspace((unsigned char)r[i])) i++;
        if (i < n && r[i] == '=') {
            i++;
            while (i < n && std::isspace((unsigned char)r[i])) i++;
            if (i < n && (r[i] == '"' || r[i] == '\'')) {
                char q = r[i++]; s = i;
                while (i < n && r[i] != q) i++;
                av = decode_entities(r.substr(s, i - s)); i++;
            } else {
                s = i;
                while (i < n && !std::isspace((unsigned char)r[i]) && r[i] != '>') i++;
                av = decode_entities(r.substr(s, i - s));
            }
        }
        t.attrs.emplace_back(an, av);
    }
}

static const std::string* attr(const Tag& t, const char* name) {
    for (auto& a : t.attrs) if (a.first == name) return &a.second;
    return nullptr;
}

struct Initial { int kind; double num; std::string str; bool flag = false; };

static void scan(const std::string& rml, std::set<std::string>& names, std::map<std::string, Initial>& init) {
    std::set<std::string> skip = {"it", "it_index"};
    // data-for aliases first, so "item" in data-for="item, i : list" is not a value
    for (size_t at = rml.find('<'); at != std::string::npos; at = rml.find('<', at + 1)) {
        Tag t; if (!read_tag(rml, at, t)) continue;
        if (const std::string* f = attr(t, "data-for")) {
            size_t colon = f->find(':');
            if (colon != std::string::npos) {
                std::string lhs = f->substr(0, colon);
                std::set<std::string> a; expr_names(lhs, {}, a);
                skip.insert(a.begin(), a.end());
            }
        }
        for (auto& a : t.attrs) if (a.first.rfind("data-alias-", 0) == 0) skip.insert(a.first.substr(11));
    }
    for (size_t at = rml.find('<'); at != std::string::npos; at = rml.find('<', at + 1)) {
        Tag t; if (!read_tag(rml, at, t)) continue;
        for (auto& a : t.attrs) {
            if (a.first.rfind("data-", 0) != 0) continue;
            if (a.first == "data-model" || a.first == "data-for" || a.first.rfind("data-alias-", 0) == 0) continue;
            std::set<std::string> found;
            expr_names(a.second, skip, found);
            names.insert(found.begin(), found.end());
            // an initial value from the bound control
            if ((a.first == "data-value" || a.first == "data-checked") && found.size() == 1) {
                std::string nm = lower(*found.begin());
                if (init.count(nm)) continue;
                const std::string* type = attr(t, "type");
                std::string ty = type ? lower(*type) : "";
                const std::string* v = attr(t, "value");
                if (a.first == "data-checked") {
                    if (ty == "radio") { if (attr(t, "checked") && v) init[nm] = {is_number_text(*v) ? V_NUM : V_STR, val_of(*v), *v}; }
                    else init[nm] = {V_NUM, attr(t, "checked") ? -1.0 : 0.0, "", true};
                } else if (t.name == "textarea") {
                    size_t close = rml.find("</textarea", t.end);
                    std::string body = close == std::string::npos ? "" : decode_entities(rml.substr(t.end, close - t.end));
                    init[nm] = {V_STR, 0, body};
                } else if (t.name == "select") {
                    init[nm] = {V_STR, 0, ""};  // its selected option is read below
                } else {
                    bool text = t.name == "input" && (ty.empty() || ty == "text" || ty == "password" || ty == "search" || ty == "email" || ty == "url");
                    if (v) init[nm] = {(!text && is_number_text(*v)) ? V_NUM : (text ? V_STR : (is_number_text(*v) ? V_NUM : V_STR)), val_of(*v), *v};
                    else init[nm] = {text ? V_STR : V_NUM, 0, ""};
                }
            }
        }
    }
    // {{ expressions }} in text
    for (size_t a = rml.find("{{"); a != std::string::npos; a = rml.find("{{", a + 2)) {
        size_t b = rml.find("}}", a + 2);
        if (b == std::string::npos) break;
        expr_names(decode_entities(rml.substr(a + 2, b - a - 2)), skip, names);
    }
    // a select's value: its selected option (or the first)
    for (size_t at = rml.find("<select"); at != std::string::npos; at = rml.find("<select", at + 1)) {
        Tag t; if (!read_tag(rml, at, t)) continue;
        const std::string* dv = attr(t, "data-value");
        if (!dv) continue;
        std::string nm = lower(*dv);
        size_t close = rml.find("</select", t.end);
        std::string first, chosen; bool have = false;
        for (size_t o = rml.find("<option", t.end); o != std::string::npos && o < close; o = rml.find("<option", o + 1)) {
            Tag ot; if (!read_tag(rml, o, ot)) continue;
            const std::string* ov = attr(ot, "value");
            std::string val = ov ? *ov : "";
            if (!have) { first = val; have = true; }
            if (attr(ot, "selected")) chosen = val;
        }
        std::string v = chosen.empty() ? first : chosen;
        init[nm] = {is_number_text(v) ? V_NUM : V_STR, val_of(v), v};
    }
}

// ------------------------------------------------------------------ hooks
void ux_register_functions() {}

void ux_model_build(int id, Rml::Context* ctx, const char* rml) {
    Model* m = model_of(id, true);
    if (m->bound) { ctx->RemoveDataModel("ux"); m->bound = false; m->spellings.clear(); }
    std::set<std::string> names;
    std::map<std::string, Initial> init;
    scan(rml ? rml : "", names, init);
    if (names.empty()) return;
    Rml::DataModelConstructor c = ctx->CreateDataModel("ux");
    if (!c) { log("WARNING: the form's data model could not be made"); return; }
    for (auto& nm : names) {
        std::string k = lower(nm);
        Value& v = value_of(m, nm);
        auto it = init.find(k);
        if (it != init.end()) {
            if (v.kind == V_NONE) { v.kind = it->second.kind; v.num = it->second.num; v.str = it->second.str; }
            v.flag = it->second.flag;
            Value d; d.kind = it->second.kind; d.num = it->second.num; d.str = it->second.str;
            m->defaults[k] = d;
        }
        m->spellings[k].insert(nm);
        c.BindFunc(nm,
            [m, k](Rml::Variant& out) { get_value(m->values[k], out); },
            [m, k](const Rml::Variant& in) {
                if (set_from_form(m, k, in))
                    for (auto& sp : m->spellings[k]) m->handle.DirtyVariable(sp); // other spellings show it too
            });
    }
    m->handle = c.GetModelHandle();
    m->bound = true;
}

void ux_model_sync(int id) {
    Model* m = model_of(id, false);
    if (!m || !m->bound) return;
    for (auto& kv : m->values) {
        if (!kv.second.dirty) continue;
        kv.second.dirty = false;
        auto sp = m->spellings.find(kv.first);
        if (sp != m->spellings.end()) for (auto& s : sp->second) m->handle.DirtyVariable(s);
    }
}

void ux_model_free(int id) { models.erase(id); }

// a value as text, for an event
std::string ux_model_value_text(int id, const std::string& name, bool* found) {
    Model* m = model_of(id, false);
    *found = false;
    if (!m) return "";
    auto it = m->values.find(lower(name));
    if (it == m->values.end()) return "";
    *found = true;
    return it->second.kind == V_STR ? it->second.str : num_text(it->second.num);
}

// action="reset": the form's first values come back (pushed at the next update)
void ux_model_reset(int id) {
    Model* m = model_of(id, false);
    if (!m) return;
    for (auto& d : m->defaults) {
        Value& v = m->values[d.first];
        if (v.kind == d.second.kind && v.num == d.second.num && v.str == d.second.str) continue;
        v.kind = d.second.kind; v.num = d.second.num; v.str = d.second.str; v.dirty = true;
        if (std::find(m->changed.begin(), m->changed.end(), d.first) == m->changed.end()) m->changed.push_back(d.first);
    }
}

} // namespace ux

using namespace ux;

// ------------------------------------------------------------------ C API
extern "C" {

int32_t uxr_values(int32_t id) { Model* m = model_of(id, false); return m ? (int32_t)m->order.size() : 0; }

const char* uxr_value_name(int32_t id, int32_t i) {
    Model* m = model_of(id, false);
    if (!m || i < 1 || i > (int32_t)m->order.size()) return "";
    const std::string& k = m->order[i - 1];
    auto sp = m->spellings.find(k);
    return ret((sp != m->spellings.end() && !sp->second.empty()) ? *sp->second.begin() : k);
}

int32_t uxr_value_type(int32_t id, const char* name) {
    Model* m = model_of(id, false);
    if (!m || !name) return 0;
    auto it = m->values.find(lower(name));
    return it == m->values.end() ? 0 : it->second.kind;
}

double uxr_value_num(int32_t id, const char* name) {
    Model* m = model_of(id, false);
    if (!m || !name) return 0;
    auto it = m->values.find(lower(name));
    if (it == m->values.end()) return 0;
    return it->second.kind == V_STR ? val_of(it->second.str) : it->second.num;
}

const char* uxr_value_str(int32_t id, const char* name) {
    Model* m = model_of(id, false);
    if (m && name) {
        auto it = m->values.find(lower(name));
        if (it != m->values.end()) return ret(it->second.kind == V_STR ? it->second.str : num_text(it->second.num));
    }
    return ret("");
}

void uxr_value_set_num(int32_t id, const char* name, double v) {
    if (!name || !*name) return;
    Model* m = model_of(id, true);
    Value& x = value_of(m, name);
    if (x.kind == V_NONE) x.kind = V_NUM;
    if (x.kind == V_NUM) { if (x.num == v) return; x.num = v; }
    else { std::string s = num_text(v); if (x.str == s) return; x.str = s; }
    x.dirty = true;
}

void uxr_value_set_str(int32_t id, const char* name, const char* s) {
    if (!name || !*name) return;
    Model* m = model_of(id, true);
    Value& x = value_of(m, name);
    std::string t = s ? s : "";
    if (x.kind == V_NONE) x.kind = V_STR;
    if (x.kind == V_STR) { if (x.str == t) return; x.str = t; }
    else { double v = val_of(t); if (x.num == v) return; x.num = v; }
    x.dirty = true;
}

const char* uxr_value_changed(int32_t id) {
    Model* m = model_of(id, false);
    if (m && !m->changed.empty()) {
        std::string k = m->changed.front(); m->changed.pop_front();
        auto sp = m->spellings.find(k);
        return ret((sp != m->spellings.end() && !sp->second.empty()) ? *sp->second.begin() : k);
    }
    return ret("");
}

} // extern "C"
