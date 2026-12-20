// ux_check.cpp - what in an HTML form UX does not support, line by line (ux-check, UX_check$).
//
// CSS declarations are checked with RmlUi's own property parser, so a report names exactly
// what the engine would drop; selectors (pseudo-elements, pseudo-classes RmlUi never sets),
// elements and attributes from a table; the converter's own notes are added. --fix
// (uxr_check_fix) makes only safe rewrites, each marked with a comment:
//   display: grid / inline-grid  ->  display: flex; flex-wrap: wrap
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <RmlUi/Core/PropertyDictionary.h>
#include <RmlUi/Core/StyleSheetSpecification.h>
#include <algorithm>
#include <cctype>
#include <fstream>
#include <map>
#include <set>
#include <sstream>

namespace ux {

static std::string lower(std::string s) { for (auto& c : s) c = (char)std::tolower((unsigned char)c); return s; }
static std::string trim(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
    return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}
static int line_at(const std::string& s, size_t pos) { int n = 1; for (size_t i = 0; i < pos && i < s.size(); i++) if (s[i] == '\n') n++; return n; }

struct Checker {
    std::vector<std::pair<int, std::string>> notes; // line, text
    std::map<std::string, std::string> vars;
    std::string base_dir;

    void note(int line, const std::string& t) {
        for (auto& n : notes) if (n.first == line && n.second == t) return;
        notes.push_back({line, t});
    }

    static std::string strip_comments(const std::string& s) { // keeps newlines, so lines still count
        std::string r;
        for (size_t i = 0; i < s.size(); i++) {
            if (s.compare(i, 2, "/*") == 0) {
                size_t e = s.find("*/", i + 2); if (e == std::string::npos) e = s.size() - 2;
                for (size_t k = i; k < e + 2 && k < s.size(); k++) r += s[k] == '\n' ? '\n' : ' ';
                i = e + 1; continue;
            }
            r += s[i];
        }
        return r;
    }
    void collect(const std::string& css) {
        std::string s = strip_comments(css);
        for (size_t p = s.find("--"); p != std::string::npos; p = s.find("--", p + 2)) {
            if (p > 0 && !(std::isspace((unsigned char)s[p - 1]) || s[p - 1] == '{' || s[p - 1] == ';')) continue;
            size_t c = s.find(':', p), e = s.find_first_of(";}", p);
            if (c == std::string::npos || e == std::string::npos || c > e) continue;
            vars[trim(s.substr(p, c - p))] = trim(s.substr(c + 1, e - c - 1));
        }
    }
    std::string subst(std::string v, int depth = 0) {
        for (size_t p = v.find("var("); p != std::string::npos && depth < 20; p = v.find("var(", p)) {
            int lvl = 0; size_t e = p + 4;
            for (; e < v.size(); e++) { if (v[e] == '(') lvl++; else if (v[e] == ')') { if (lvl == 0) break; lvl--; } }
            if (e >= v.size()) break;
            std::string in = v.substr(p + 4, e - p - 4); size_t comma = in.find(',');
            std::string name = trim(in.substr(0, comma)), fb = comma == std::string::npos ? "" : trim(in.substr(comma + 1));
            auto it = vars.find(name);
            if (it == vars.end() && fb.empty()) return ""; // undefined: the converter reports it, the host may give it
            std::string rep = subst(it != vars.end() ? it->second : fb, depth + 1);
            v.replace(p, e - p + 1, rep); p += rep.size();
        }
        return v;
    }

    static std::string advice(const std::string& p, const std::string& v, bool known) { // known: the property is, the value is not
        std::string lv = lower(v);
        if (p == "display" && lv.find("grid") != std::string::npos) return "use flex rows (--fix: display: flex + flex-wrap: wrap)";
        if (lv.find("calc(") != std::string::npos) return "use a {BASIC expression} or flex-grow";
        if (p.rfind("grid", 0) == 0) return "use flex rows";
        if (lv.find("gradient(") != std::string::npos) return "decorator: horizontal-gradient(#f00 #00f) or vertical-gradient(...)";
        if (p.rfind("background", 0) == 0 && p != "background-color") return "a picture: an <img>, or decorator: image(file.png)";
        static const std::map<std::string, std::string> instead = {
            {"outline", "a border"}, {"accent-color", "style the parts: slidertrack, sliderbar, fill, input:checked"},
            {"scrollbar-width", "style scrollbarvertical / scrollbarhorizontal"}, {"scrollbar-color", "style scrollbarvertical / scrollbarhorizontal"},
            {"text-shadow", "draw the text in a <canvas>"}, {"object-fit", "width / height on the <img>"},
            {"image-rendering", "pictures are drawn with sharp pixels already"}, {"user-select", "text is never selected outside a field: leave it out"},
            {"order", "put the elements in that order"}, {"aspect-ratio", "width and height"}, {"list-style", "style .ux-li"},
            {"justify-items", "align-items on a flex box"}, {"place-items", "align-items + justify-content on a flex box"}};
        auto it = instead.find(p);
        if (it != instead.end()) return it->second;
        if (p == "position") return "static, relative, absolute or fixed";
        if (lv == "inherit" || lv == "initial" || lv == "unset" || lv == "currentcolor") return "write the value (text colors are inherited anyway)";
        if (known && (p.find("color") != std::string::npos || p == "background" || p.rfind("border", 0) == 0))
            return "not a color UX knows (fine if the program gives it: UX_host_color~&)";
        return "";
    }

    static std::string css_colors(const std::string& value) { // as the converter writes them
        std::string v = css_color_functions(value), out, w;
        auto flush = [&]() { std::string c = css_color_name(lower(w)); out += c.empty() ? w : c; w.clear(); };
        for (char c : v) { if (std::isalpha((unsigned char)c) || ((c == '#' || std::isalnum((unsigned char)c)) && !w.empty())) w += c; else { flush(); out += c; } }
        flush();
        return out;
    }

    void decl(int line, const std::string& prop, const std::string& value) {
        std::string p = lower(trim(prop)), raw = trim(value);
        if (p.empty() || p.rfind("--", 0) == 0) return;
        std::string v = subst(raw);
        if (v.empty() && !raw.empty()) return;
        size_t imp = lower(v).find("!important");
        if (imp != std::string::npos) v = trim(v.substr(0, imp));
        if (p.rfind("border", 0) == 0 && p.find("radius") == std::string::npos && p.find("color") == std::string::npos && p.find("width") == std::string::npos) {
            if (p.find("style") != std::string::npos) return; // the converter draws every border solid (and says so)
            static const std::set<std::string> styles = {"solid", "dashed", "dotted", "double", "groove", "ridge", "inset", "outset", "hidden"};
            std::istringstream in(v); std::string w, out;
            while (in >> w) { std::string lw = lower(w); if (styles.count(lw)) continue; out += (out.empty() ? "" : " ") + (lw == "none" ? std::string("0px") : w); }
            v = out;
        }
        if (p == "font-family") {
            std::string f = lower(trim(v.substr(0, v.find(','))));
            if (!f.empty() && (f[0] == '"' || f[0] == '\'')) f = f.substr(1, f.size() - 2);
            if (f.rfind("qb64", 0) != 0 && f != "monospace" && f.find(".ttf") == std::string::npos && f.find(".otf") == std::string::npos)
                note(line, "font-family: " + v + " - the host gives fonts: \"QB64 8\" / \"QB64 14\" / \"QB64 16\", or an @font-face file");
            return;
        }
        if (Rml::StyleSheetSpecification::GetPropertyId(p) == Rml::PropertyId::Invalid &&
            Rml::StyleSheetSpecification::GetShorthandId(p) == Rml::ShorthandId::Invalid) {
            std::string a = advice(p, v, false);
            note(line, p + " is not supported" + (a.empty() ? "" : ": " + a));
            return;
        }
        if (const char* use = css_not_drawn(p, v); *use) { note(line, p + " is not drawn: " + use); return; }
        if (p.find("color") != std::string::npos || p == "background" || p.rfind("border", 0) == 0) v = css_colors(v);
        else if (p == "decorator") v = css_color_functions(v);
        Rml::PropertyDictionary d;
        if (!Rml::StyleSheetSpecification::ParsePropertyDeclaration(d, p, v)) {
            std::string a = advice(p, v, true);
            note(line, p + ": " + v + " is not supported" + (a.empty() ? "" : ": " + a));
        }
    }

    void selector(int line, const std::string& sel) {
        static const std::set<std::string> known = {"hover", "active", "focus", "focus-visible", "checked", "disabled",
            "selected", "placeholder-shown", "drag", "empty", "first-child", "first-of-type", "last-child", "last-of-type",
            "not", "nth-child", "nth-last-child", "nth-last-of-type", "nth-of-type", "only-child", "only-of-type"};
        if (sel.find("::") != std::string::npos) { note(line, sel + ": pseudo-elements (::before ...) are not supported - use an element"); return; }
        for (size_t p = sel.find(':'); p != std::string::npos; p = sel.find(':', p + 1)) {
            size_t e = p + 1; while (e < sel.size() && (std::isalnum((unsigned char)sel[e]) || sel[e] == '-')) e++;
            std::string pc = lower(sel.substr(p + 1, e - p - 1));
            if (!pc.empty() && !known.count(pc)) note(line, sel + ": :" + pc + " never matches in UX");
        }
    }

    static bool only_vars(const std::string& body) { // --NAME: value declarations only (:root { --x: 1px })
        std::istringstream in(body); std::string d;
        while (std::getline(in, d, ';')) { d = trim(d); if (!d.empty() && d.compare(0, 2, "--") != 0) return false; }
        return true;
    }

    // a style sheet; first_line = the line its text starts on in the form
    void sheet(const std::string& css, int first_line) {
        std::string s = strip_comments(css);
        size_t i = 0;
        while (i < s.size()) {
            size_t ob = s.find('{', i);
            if (ob == std::string::npos) break;
            std::string sel = trim(s.substr(i, ob - i));
            int lvl = 1; size_t e = ob + 1;
            for (; e < s.size() && lvl; e++) { if (s[e] == '{') lvl++; else if (s[e] == '}') lvl--; }
            std::string body = s.substr(ob + 1, e - ob - 2);
            int sl = first_line + line_at(s, s.find_first_not_of(" \t\r\n", i)) - 1; // the selector's line
            i = e;
            if (sel.rfind("@media", 0) == 0) { sheet(body, first_line + line_at(s, ob) - 1); continue; }
            if (sel.rfind("@font-face", 0) == 0 || sel.rfind("@keyframes", 0) == 0) continue;
            if (sel.rfind("@", 0) == 0) { note(sl, sel.substr(0, sel.find(' ')) + " is not supported (dropped)"); continue; }
            std::string one; std::istringstream ss(sel); bool any = false;
            while (std::getline(ss, one, ',')) { if (trim(one) != ":root" || !only_vars(body)) selector(sl, trim(one)); if (one.find("::") == std::string::npos) any = true; }
            if (any) declarations(body, first_line + line_at(s, ob) - 1); // (a pseudo-element's rule is said once)
        }
    }
    void declarations(const std::string& body, int first_line) {
        size_t p = 0; int lvl = 0; size_t start = 0;
        for (; p <= body.size(); p++) {
            char c = p < body.size() ? body[p] : ';';
            if (c == '(') lvl++; else if (c == ')') lvl--;
            if (c == ';' && lvl == 0) {
                std::string d = body.substr(start, p - start);
                size_t colon = d.find(':');
                if (colon != std::string::npos && d.find('{', colon) == std::string::npos) { // ({expr} in style= follows a value: bound, not CSS)
                    size_t at = start + d.find_first_not_of(" \t\r\n");
                    decl(first_line + line_at(body, at) - 1, d.substr(0, colon), d.substr(colon + 1));
                }
                start = p + 1;
            }
        }
    }

    void run(const std::string& html) {
        std::string lh = lower(html);
        // custom properties first (the default sheet's, then the form's)
        collect(ux_default_sheet());
        for (size_t p = lh.find("<style"); p != std::string::npos; p = lh.find("<style", p + 1)) {
            size_t b = lh.find('>', p), e = lh.find("</style", p);
            if (b != std::string::npos && e != std::string::npos && b < e) collect(html.substr(b + 1, e - b - 1));
        }
        static const std::map<std::string, std::string> tags = {
            {"iframe", "not supported"}, {"video", "not supported"}, {"audio", "not supported - sound= on a control, played by the host"},
            {"svg", "not supported - an <img>"}, {"object", "not supported"}, {"embed", "not supported"},
            {"picture", "use an <img>"}, {"marquee", "not supported"}};
        for (size_t p = lh.find('<'); p != std::string::npos; p = lh.find('<', p + 1)) {
            if (lh.compare(p, 4, "<!--") == 0) { size_t e = lh.find("-->", p); if (e == std::string::npos) break; p = e; continue; }
            size_t e = p + 1; while (e < lh.size() && (std::isalnum((unsigned char)lh[e]) || lh[e] == '-')) e++;
            std::string tag = lh.substr(p + 1, e - p - 1);
            if (tag.empty()) continue;
            size_t close = lh.find('>', e); if (close == std::string::npos) break;
            int line = line_at(html, p);
            std::string attrs = html.substr(e, close - e), la = lh.substr(e, close - e);
            auto t = tags.find(tag);
            if (t != tags.end()) note(line, "<" + tag + "> " + t->second);
            // on* handlers, and attributes that are HTML's (or planned) and do nothing in UX yet
            static const std::map<std::string, std::string> idle = {
                {"readonly", "show the text with value-if=, or disabled"}, {"required", "check the value in the program"},
                {"pattern", "check the value in the program"}, {"accesskey", "read the key in the program"},
                {"hotkey", "read the key in the program"}, {"autofocus", "UX_focus% after loading"},
                {"default", "RESET goes back to value="}, {"tabindex", "CSS tab-index: none keeps Tab off it"}, {"draggable", "a <canvas>'s CANVAS events"}, {"list", "a <select>"}};
            for (size_t a = 0; a < la.size();) { // (names only: a quoted value is stepped over)
                if (la[a] == '"' || la[a] == '\'') { size_t q = la.find(la[a], a + 1); if (q == std::string::npos) break; a = q + 1; continue; }
                if (!std::isalpha((unsigned char)la[a])) { a++; continue; }
                size_t n = a; while (n < la.size() && (std::isalnum((unsigned char)la[n]) || la[n] == '-')) n++;
                auto it = idle.find(la.substr(a, n - a));
                std::string an = la.substr(a, n - a);
                static const std::set<std::string> runs = {"on-click", "on-change", "on-dblclick", "on-mouseover", "on-mouseout",
                                                           "on-mousedown", "on-mouseup", "on-focus", "on-blur"};
                if (an.size() > 2 && an.compare(0, 2, "on") == 0 && !runs.count(an))
                    note(line, an + "= does not run - use on-click= / on-mouseover= ... (BASIC statements), action=, hover or show-if=");
                if (it != idle.end()) note(line, "<" + tag + " " + it->first + "> does nothing yet - " + it->second);
                a = n; while (a < la.size() && std::isspace((unsigned char)la[a])) a++;
                if (a < la.size() && la[a] == '=') { a++; while (a < la.size() && std::isspace((unsigned char)la[a])) a++; // (its value)
                    if (a < la.size() && la[a] != '"' && la[a] != '\'') while (a < la.size() && !std::isspace((unsigned char)la[a])) a++; }
            }
            if (tag == "style") {
                size_t end = lh.find("</style", close);
                if (end != std::string::npos) sheet(html.substr(close + 1, end - close - 1), line_at(html, close + 1));
            }
            if (tag == "link" && la.find("stylesheet") != std::string::npos) {
                size_t h = la.find("href=");
                if (h != std::string::npos) {
                    size_t q = h + 5; char qc = la[q]; std::string href;
                    if (qc == '"' || qc == '\'') { size_t qe = attrs.find(qc, q + 1); href = attrs.substr(q + 1, qe - q - 1); }
                    else { size_t qe = q; while (qe < attrs.size() && !std::isspace((unsigned char)attrs[qe])) qe++; href = attrs.substr(q, qe - q); }
                    if (href.find("ux.css") == std::string::npos) {
                        std::ifstream f(base_dir.empty() ? href : base_dir + "/" + href, std::ios::binary);
                        if (f) { std::stringstream ss; ss << f.rdbuf(); collect(ss.str()); std::string css = ss.str();
                                 Checker sub; sub.vars = vars; sub.sheet(css, 1); for (auto& n : sub.notes) note(line, href + ":" + std::to_string(n.first) + ": " + n.second); }
                        else note(line, href + " cannot be read");
                    }
                }
            }
            // style="..."
            size_t st = la.find("style=");
            while (st != std::string::npos && st > 0 && !std::isspace((unsigned char)la[st - 1])) st = la.find("style=", st + 1);
            if (st != std::string::npos && st + 6 < attrs.size()) {
                char qc = attrs[st + 6];
                if (qc == '"' || qc == '\'') { size_t qe = attrs.find(qc, st + 7); if (qe != std::string::npos) declarations(attrs.substr(st + 7, qe - st - 7), line); }
            }
            p = close;
        }
    }
};

static std::string fix_grid(const std::string& html) {
    std::string r, l = lower(html);
    size_t i = 0;
    while (i < html.size()) {
        size_t p = l.find("display", i);
        if (p == std::string::npos) break;
        size_t c = p + 7; while (c < l.size() && std::isspace((unsigned char)l[c])) c++;
        if (c < l.size() && l[c] == ':') {
            size_t v = c + 1; while (v < l.size() && std::isspace((unsigned char)l[v])) v++;
            size_t ve = v; while (ve < l.size() && (std::isalnum((unsigned char)l[ve]) || l[ve] == '-')) ve++;
            std::string val = l.substr(v, ve - v);
            if (val == "grid" || val == "inline-grid") {
                r += html.substr(i, p - i) + "display: flex; flex-wrap: wrap /* ux-check --fix: was display: " + val + " */";
                i = ve; continue;
            }
        }
        r += html.substr(i, p + 7 - i); i = p + 7;
    }
    return r + html.substr(i);
}

} // namespace ux

using namespace ux;

extern "C" {

// what UX does not support in an HTML form, one "line N: ..." per line ("" = nothing).
// Needs uxr_init (RmlUi's property parser).
const char* uxr_check(const char* html, const char* base_dir) {
    std::string h = html ? html : "", dir = base_dir ? base_dir : "";
    Checker c; c.base_dir = dir; c.run(h);
    convert_html(h, dir);
    std::string conv_report = uxr_convert_report();
    std::stable_sort(c.notes.begin(), c.notes.end(), [](const std::pair<int, std::string>& a, const std::pair<int, std::string>& b) { return a.first < b.first; });
    std::string r;
    for (auto& n : c.notes) r += "line " + std::to_string(n.first) + ": " + n.second + "\n";
    // the converter's notes that say something the checks above did not
    std::istringstream in(conv_report); std::string l;
    while (std::getline(in, l))
        if (!l.empty() && l.find("(dropped)") == std::string::npos && l.find(" is not drawn - ") == std::string::npos && r.find(l) == std::string::npos) r += l + "\n"; // (@rules: said above)
    return ret(r);
}

// the form with the safe rewrites (see the top of this file)
const char* uxr_check_fix(const char* html) { return ret(fix_grid(html ? html : "")); }

} // extern "C"
