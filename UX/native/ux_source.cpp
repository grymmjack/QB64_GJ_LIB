// ux_source.cpp - a form declared in a QB64 source file.
//
//   '$UX:INPUT NAME TYPE ARGS ["LABEL"]   one input (the label defaults to the name)
//       RANGE min max value [step]        NUMBER min max value [step]
//       CHECK TRUE|FALSE                  SWITCH TRUE|FALSE
//       SELECT a|b|c [value]              RADIO a|b|c [value]
//       COLOR #RRGGBB                     TEXT "value"
//       FILE [filter]                     FOLDER
//   '$UX:INPUT SECTION "TITLE"            a disclosure for the inputs after it (also '$UX:SECTION)
//   '$UX:FORM ... '$UX:END FORM           the form as HTML, each line after a ' (the inputs'
//                                         names may be used; inputs it leaves out stay values)
// A sidecar beside the source overrides both: NAME.html, where NAME is the file name less
// its last extension, then less every extension (TOOL.bas, PLASMA.x.bas -> PLASMA.x.html,
// PLASMA.html); NAME.css (found the same way) is added to whichever form is used.
// The INPUT lines alone make a default form: a label column and a control column.
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <cctype>
#include <fstream>
#include <sstream>

namespace ux {

static std::string lower(std::string s) { for (auto& c : s) c = (char)std::tolower((unsigned char)c); return s; }
static std::string upper(std::string s) { for (auto& c : s) c = (char)std::toupper((unsigned char)c); return s; }
static std::string trim(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
    return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}
static std::string esc(const std::string& s) {
    std::string r;
    for (char c : s) {
        if (c == '&') r += "&amp;"; else if (c == '<') r += "&lt;"; else if (c == '>') r += "&gt;";
        else if (c == '"') r += "&quot;"; else r += c;
    }
    return r;
}
static bool read_file(const std::string& p, std::string& out) {
    std::ifstream f(p, std::ios::binary);
    if (!f) return false;
    std::stringstream ss; ss << f.rdbuf(); out = ss.str();
    return true;
}
static std::vector<std::string> split_lines(const std::string& s) {
    std::vector<std::string> r; std::string cur;
    for (char c : s) { if (c == '\n') { r.push_back(cur); cur.clear(); } else if (c != '\r') cur += c; }
    if (!cur.empty()) r.push_back(cur);
    return r;
}
// words, a "quoted string" as one word (its quotes kept, so a label is told from a value)
static std::vector<std::string> words(const std::string& s) {
    std::vector<std::string> r;
    for (size_t i = 0; i < s.size();) {
        if (std::isspace((unsigned char)s[i])) { i++; continue; }
        size_t e;
        if (s[i] == '"') { e = s.find('"', i + 1); e = e == std::string::npos ? s.size() : e + 1; }
        else { e = i; while (e < s.size() && !std::isspace((unsigned char)s[e])) e++; }
        r.push_back(s.substr(i, e - i)); i = e;
    }
    return r;
}
static bool is_quoted(const std::string& w) { return w.size() >= 1 && w[0] == '"'; }
static std::string unq(const std::string& w) {
    if (!is_quoted(w)) return w;
    std::string r = w.substr(1);
    if (!r.empty() && r.back() == '"') r.pop_back();
    return r;
}
static std::vector<std::string> split_bar(const std::string& s) {
    std::vector<std::string> r; size_t p = 0;
    while (true) { size_t e = s.find('|', p); r.push_back(s.substr(p, e == std::string::npos ? std::string::npos : e - p)); if (e == std::string::npos) break; p = e + 1; }
    return r;
}
static bool truthy(const std::string& v) { std::string u = upper(v); return u == "TRUE" || u == "-1" || u == "1" || u == "YES" || u == "ON"; }

// a '$UX: line: the directive after it ("INPUT ...", "FORM", "END FORM", ...), else ""
static bool ux_line(const std::string& line, std::string& rest) {
    std::string t = trim(line);
    if (t.size() < 5 || t[0] != '\'') return false;
    std::string u = upper(t.substr(1, 4));
    if (u != "$UX:") return false;
    rest = trim(t.substr(5));
    return true;
}

static std::string base_name(const std::string& path, bool every) {
    size_t slash = path.find_last_of("/\\");
    std::string dir = slash == std::string::npos ? "" : path.substr(0, slash + 1), f = path.substr(dir.size());
    size_t dot = every ? f.find('.') : f.rfind('.');
    if (dot != std::string::npos && dot > 0) f = f.substr(0, dot);
    return dir + f;
}

static std::string join_words(const std::vector<std::string>& w, size_t from, size_t to) {
    std::string r;
    for (size_t i = from; i < to && i < w.size(); i++) { if (i > from) r += " "; r += w[i]; }
    return r;
}
// a SELECT / RADIO's arguments (its label already taken off) -> its options and default.
// Quoted ("A|B C|D" "B C") is taken as written. Unquoted, an option may hold spaces:
// A|B C|D D - the default is the words after the last option that name an option, else
// the last word (a quoted default after unquoted options is fine too).
static void choice_args(const std::vector<std::string>& a, std::vector<std::string>& o, std::string& v) {
    o.clear(); v.clear();
    if (a.empty()) return;
    if (is_quoted(a[0])) {
        o = split_bar(unq(a[0]));
        v = a.size() > 1 ? unq(a[1]) : (o.empty() ? "" : o[0]);
        return;
    }
    size_t n = a.size();
    if (n > 1 && is_quoted(a[n - 1])) { o = split_bar(join_words(a, 0, n - 1)); v = unq(a[n - 1]); return; }
    std::string j = join_words(a, 0, n);
    size_t p = j.rfind('|');
    std::string head = p == std::string::npos ? "" : j.substr(0, p + 1);
    std::vector<std::string> tw = words(p == std::string::npos ? j : j.substr(p + 1));
    size_t k = tw.size();
    if (k < 2) { o = split_bar(j); v = o.empty() ? "" : o[0]; return; }
    size_t cut = k - 1;
    for (size_t s = 1; s < k; s++) {
        std::vector<std::string> oo = split_bar(head + join_words(tw, 0, s));
        std::string d = join_words(tw, s, k);
        bool found = false;
        for (auto& x : oo) if (x == d) { found = true; break; }
        if (found) { cut = s; break; }
    }
    o = split_bar(head + join_words(tw, 0, cut));
    v = join_words(tw, cut, k);
}

// the default form for the INPUT lines (each "NAME TYPE ARGS ["LABEL"]" or "SECTION "TITLE"")
std::string inputs_html(const std::vector<std::string>& inputs, const std::string& title, std::vector<std::string>& report) {
    std::string body; bool open = false; int n = 0;
    for (auto& line : inputs) {
        std::vector<std::string> w = words(line);
        if (w.empty()) continue;
        if (upper(w[0]) == "SECTION") {
            if (open) body += "</details>\n";
            body += "<details open><summary>" + esc(w.size() > 1 ? unq(w[1]) : "") + "</summary>\n";
            open = true; continue;
        }
        if (w.size() < 2) { report.push_back("'$UX:INPUT " + line + ": no type"); continue; }
        std::string name = w[0], ty = upper(w[1]);
        std::vector<std::string> a(w.begin() + 2, w.end());
        // the label: a quoted word left over after the type's own arguments
        size_t want = ty == "TEXT" ? 1 : 0;
        std::string label = name;
        if (!a.empty() && is_quoted(a.back()) && a.size() > want) { label = unq(a.back()); a.pop_back(); }
        auto arg = [&](size_t i, const std::string& d) { return i < a.size() ? unq(a[i]) : d; };
        std::string id = "ux-in-" + std::to_string(++n), ctl;
        std::string nm = " name=\"" + esc(name) + "\"";
        if (ty == "RANGE" || ty == "NUMBER") {
            std::string mn = arg(0, "0"), mx = arg(1, "100"), v = arg(2, mn), st = arg(3, "");
            ctl = "<input id=\"" + id + "\" type=\"" + lower(ty) + "\"" + nm + " min=\"" + esc(mn) + "\" max=\"" + esc(mx) + "\" value=\"" + esc(v) + "\"" +
                  (st.empty() ? "" : " step=\"" + esc(st) + "\"") + ">";
            if (ty == "RANGE") ctl += "<output>{" + name + "}</output>";
        } else if (ty == "CHECK" || ty == "SWITCH") {
            ctl = "<input id=\"" + id + "\" type=\"checkbox\"" + nm + (ty == "SWITCH" ? " switch" : "") + (truthy(arg(0, "FALSE")) ? " checked" : "") + ">";
        } else if (ty == "SELECT") {
            std::vector<std::string> o; std::string v;
            choice_args(a, o, v);
            ctl = "<select id=\"" + id + "\"" + nm + ">";
            for (auto& x : o) ctl += "<option" + std::string(x == v ? " selected" : "") + ">" + esc(x) + "</option>";
            ctl += "</select>";
        } else if (ty == "RADIO") {
            std::vector<std::string> o; std::string v;
            choice_args(a, o, v);
            ctl = "<span class=\"ux-radios\">";
            for (auto& x : o) ctl += "<label><input type=\"radio\"" + nm + " value=\"" + esc(x) + "\"" + (x == v ? " checked" : "") + "> " + esc(x) + "</label>";
            ctl += "</span>";
            id.clear(); // the label is for the group
        } else if (ty == "COLOR") {
            ctl = "<input id=\"" + id + "\" type=\"color\"" + nm + " value=\"" + esc(arg(0, "#000000")) + "\">";
        } else if (ty == "KEY") {
            ctl = "<input id=\"" + id + "\" type=\"key\"" + nm + " value=\"" + esc(arg(0, "")) + "\">";
        } else if (ty == "TEXT" || ty == "FILE" || ty == "FOLDER") {
            std::string extra = ty == "FILE" ? (a.empty() ? "" : " accept=\"" + esc(arg(0, "")) + "\"") : "";
            std::string v = ty == "TEXT" ? arg(0, "") : "";
            ctl = "<input id=\"" + id + "\" type=\"" + (ty == "TEXT" ? std::string("text") : "file") + "\"" + nm + " value=\"" + esc(v) + "\"" + extra + (ty == "FOLDER" ? " folder" : "") + ">";
        } else {
            report.push_back("'$UX:INPUT " + line + ": " + ty + " is not a type (RANGE NUMBER CHECK SWITCH SELECT RADIO COLOR TEXT FILE FOLDER KEY SECTION)");
            continue;
        }
        body += "<div class=\"ux-row\"><label" + (id.empty() ? std::string() : " for=\"" + id + "\"") + ">" + esc(label) + "</label>" + ctl + "</div>\n";
    }
    if (open) body += "</details>\n";
    return "<form id=\"" + esc(title) + "\" title=\"" + esc(title) + "\">\n"
           "<style>form { display: block; padding: 2px 4px; }\n.ux-row { display: flex; align-items: center; gap: var(--ux-gap); margin: 2px 0; }\n"
           ".ux-row > label { flex: 0 0 auto; width: 35%; overflow: hidden; white-space: nowrap; }\n"
           ".ux-row > input.range, .ux-row > input.text, .ux-row > input.number, .ux-row > input.file, .ux-row > select { flex: 1 1 0; width: 1px; min-width: 2em; }\n"
           ".ux-row > .ux-output { display: block; flex: 0 0 auto; width: 4em; overflow: hidden; white-space: nowrap; text-align: right; }\n"
           ".ux-radios { display: inline-flex; flex-wrap: wrap; gap: var(--ux-gap); }</style>\n" + body + "</form>\n";
}

// hidden values for the inputs a FORM block does not show
static std::string inputs_hidden(const std::vector<std::string>& inputs) {
    std::string r;
    for (auto& line : inputs) {
        std::vector<std::string> w = words(line);
        if (w.size() < 2 || upper(w[0]) == "SECTION") continue;
        std::string ty = upper(w[1]), v;
        std::vector<std::string> a(w.begin() + 2, w.end());
        auto arg = [&](size_t i) { return i < a.size() ? unq(a[i]) : std::string(); };
        if (ty == "RANGE" || ty == "NUMBER") v = a.size() > 2 ? arg(2) : arg(0);
        else if (ty == "CHECK" || ty == "SWITCH") v = truthy(arg(0)) ? "-1" : "0";
        else if (ty == "SELECT" || ty == "RADIO") {
            std::vector<std::string> b(a), o;
            if (!b.empty() && is_quoted(b.back())) b.pop_back(); // the label (as inputs_html takes it)
            choice_args(b, o, v);
        }
        else if (ty == "TEXT" || ty == "COLOR") v = arg(0);
        r += "<input type=\"hidden\" name=\"" + esc(w[0]) + "\" value=\"" + esc(v) + "\">\n";
    }
    return r;
}

struct SourceForm { std::string html, report; };

// the form in source text (no sidecar): the FORM block, else the INPUT lines, else ""
static SourceForm form_of_text(const std::string& text, const std::string& title) {
    SourceForm sf; std::vector<std::string> inputs, report; std::string block; bool in_block = false, had_block = false;
    for (auto& line : split_lines(text)) {
        std::string rest;
        if (in_block) {
            if (ux_line(line, rest) && upper(rest).rfind("END FORM", 0) == 0) { in_block = false; continue; }
            std::string t = line; size_t q = t.find('\'');
            if (q != std::string::npos && trim(t.substr(0, q)).empty()) t = t.substr(q + 1); // the ' (and what is before it)
            block += t + "\n";
            continue;
        }
        if (!ux_line(line, rest)) continue;
        std::string u = upper(rest);
        if (u == "FORM" || u.rfind("FORM ", 0) == 0) { in_block = true; had_block = true; continue; }
        if (u.rfind("INPUT ", 0) == 0) { inputs.push_back(trim(rest.substr(6))); continue; }
        if (u.rfind("SECTION", 0) == 0) { inputs.push_back(rest); continue; }
        report.push_back("'$UX:" + rest + ": not a UX directive");
    }
    if (in_block) report.push_back("'$UX:FORM has no '$UX:END FORM");
    if (had_block) sf.html = block + inputs_hidden(inputs);
    else if (!inputs.empty()) sf.html = inputs_html(inputs, title, report);
    for (auto& r : report) sf.report += r + "\n";
    return sf;
}

static std::string source_report;

} // namespace ux

using namespace ux;

extern "C" {

// the form of a QB64 source file as HTML ("" = it has none: uxr_last_error says why)
const char* uxr_source_form(const char* path) {
    std::string p = path ? path : "", text, html, css;
    source_report.clear();
    if (!read_file(p, text)) { last_error = "cannot read " + p; return ret(""); }
    std::string b1 = base_name(p, false), b2 = base_name(p, true);
    std::string title = upper(b2.substr(b2.find_last_of("/\\") == std::string::npos ? 0 : b2.find_last_of("/\\") + 1));
    bool side = read_file(b1 + ".html", html) || read_file(b2 + ".html", html);
    if (!side) {
        SourceForm sf = form_of_text(text, title);
        html = sf.html; source_report = sf.report;
    }
    if (html.empty()) { last_error = p + " declares no form ('$UX:INPUT / '$UX:FORM, or a NAME.html beside it)"; return ret(""); }
    std::string cp = b1 + ".css";
    bool have_css = read_file(cp, css);
    if (!have_css) { cp = b2 + ".css"; have_css = read_file(cp, css); }
    std::string cname = cp.substr(cp.find_last_of("/\\") == std::string::npos ? 0 : cp.find_last_of("/\\") + 1);
    if (have_css && lower(html).find(lower(cname)) == std::string::npos) { // (a form that links it has it)
        std::string st = "\n<style>\n" + css + "\n</style>\n", lh = lower(html);
        size_t at = lh.find("</head>");
        if (at == std::string::npos) { at = lh.find("<body"); if (at != std::string::npos) at = lh.find('>', at); if (at != std::string::npos) at++; }
        if (at == std::string::npos) at = 0;
        html.insert(at, st);
    }
    return ret(html);
}

// the form in source text (no sidecar lookup); title for the default form
const char* uxr_source_text_form(const char* text, const char* title) {
    SourceForm sf = form_of_text(text ? text : "", title ? title : "");
    source_report = sf.report;
    if (sf.html.empty()) last_error = "no '$UX:INPUT / '$UX:FORM";
    return ret(sf.html);
}

// what the last source read did not understand (one note per line)
const char* uxr_source_report(void) { return ret(source_report); }

} // extern "C"
