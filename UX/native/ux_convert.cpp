// ux_convert.cpp - HTML + CSS forms -> RmlUi's RML + RCSS, BASIC expressions -> RmlUi's.
//
// Forms are written as plain HTML (they open in a browser with BROWSER-KIT/ux.js); this
// turns one into the markup RmlUi reads when it loads:
//   parse      forgiving HTML5: any case, unquoted / single-quoted / bare attributes, void
//              elements, optional end tags (p li option tr td th dt dd), entities, comments
//   values     name= on a control -> a binding (data-value / data-checked) + its first value
//              in the body's ux-init (hidden inputs are values only); <button toggle>,
//              role="segmented", <tabs>, <details> get bindings of their own
//   logic      show-if -> data-if, enable-if -> data-attrif-disabled, on-click / on-change
//              statements -> data-event-*, {expr} in text -> {{ }}, in attributes -> data-attr-*
//   structure  loose text beside elements wrapped in <span>, <output> -> <span>, <tabs> /
//              <details> built from divs, <canvas name> the program's picture (zoom / pan, CANVAS events), scripts dropped
//   css        var(--x) substituted (RmlUi has no custom properties), border styles
//              dropped (RmlUi draws solid borders only), linked sheets read and inlined,
//              selectors on a renamed element follow it (output -> span.ux-output,
//              meter -> progress.ux-meter)
// Everything it cannot carry over is reported (uxr_convert_report), never fatal.
//
// Expressions are BASIC-flavoured: = <> AND OR NOT XOR MOD \ ^ & (join), TRUE = -1,
// 'text' or "text", functions ABS INT FIX SGN SQR MIN MAX CLAMP ROUND FMT LEN UCASE LCASE
// LEFT RIGHT MID STR VAL HEX IIF / IF. RmlUi evaluates && || transforms and ?: left to
// right at one level, so every translated operation is parenthesised.
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <cctype>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <functional>
#include <map>
#include <memory>
#include <set>
#include <sstream>

namespace ux {

std::string num_text(double v);
const char* ux_default_sheet();
bool host_lookup(int kind, const std::string& name, std::string& out); // ux_host.cpp
bool host_known(int kind, const std::string& name);

// ------------------------------------------------------------------ names
// a BASIC name -> an RmlUi variable name: letters, digits, _ ; type sigils dropped
static bool rml_reserved(const std::string& lower_name) { // names RmlUi's data expressions keep for themselves
    static const std::set<std::string> reserved = {"it", "it_index", "ev", "true", "false", "size", "literal"};
    return reserved.count(lower_name) != 0;
}
std::string ux_name(const std::string& in) {
    std::string r;
    for (char c : in) {
        if (std::isalnum((unsigned char)c) || c == '_') r += c;
        else if (std::strchr("$%&!#~`", c)) continue;
        else r += '_';
    }
    if (r.empty() || !std::isalpha((unsigned char)r[0])) r = "v" + r;
    std::string l; for (char c : r) l += (char)std::tolower((unsigned char)c);
    if (rml_reserved(l)) r += "_";
    return r;
}

// the name a program sees for a store name: a reserved word's "_" taken off again
// (a form's SIZE is size_ inside RmlUi, SIZE to the program)
std::string ux_outer_name(const std::string& n) {
    if (n.size() < 2 || n.back() != '_') return n;
    std::string l; for (size_t i = 0; i + 1 < n.size(); i++) l += (char)std::tolower((unsigned char)n[i]);
    return rml_reserved(l) ? n.substr(0, n.size() - 1) : n;
}

static std::string lower(std::string s) { for (auto& c : s) c = (char)std::tolower((unsigned char)c); return s; }
static std::string upper(std::string s) { for (auto& c : s) c = (char)std::toupper((unsigned char)c); return s; }
static std::string trim(const std::string& s) {
    size_t a = 0, b = s.size();
    while (a < b && std::isspace((unsigned char)s[a])) a++;
    while (b > a && std::isspace((unsigned char)s[b - 1])) b--;
    return s.substr(a, b - a);
}
static bool is_number(const std::string& s) {
    std::string t = trim(s);
    if (t.empty()) return false;
    char* end = nullptr; std::strtod(t.c_str(), &end);
    return end && *end == 0;
}

// ------------------------------------------------------------------ expressions
struct Expr {
    std::string src; size_t i = 0; std::string err;
    explicit Expr(const std::string& s) : src(s) {}

    void ws() { while (i < src.size() && std::isspace((unsigned char)src[i])) i++; }
    bool kw(const char* k) { // a keyword (whole word, any case)
        ws(); size_t n = std::strlen(k);
        if (i + n > src.size()) return false;
        for (size_t j = 0; j < n; j++) if (std::toupper((unsigned char)src[i + j]) != k[j]) return false;
        if (i + n < src.size() && (std::isalnum((unsigned char)src[i + n]) || src[i + n] == '_')) return false;
        i += n; return true;
    }
    bool op(const char* o) {
        ws(); size_t n = std::strlen(o);
        if (src.compare(i, n, o) != 0) return false;
        i += n; return true;
    }
    void fail(const std::string& m) { if (err.empty()) err = m + " at '" + src.substr(std::min(i, src.size())) + "'"; }

    std::string expr() { return x_xor(); }
    std::string x_xor() { std::string a = x_or(); while (err.empty() && kw("XOR")) { std::string b = x_or(); a = "xor(" + a + ", " + b + ")"; } return a; }
    std::string x_or() { std::string a = x_and(); while (err.empty() && kw("OR")) { std::string b = x_and(); a = "(" + a + " || " + b + ")"; } return a; }
    std::string x_and() { std::string a = x_not(); while (err.empty() && kw("AND")) { std::string b = x_not(); a = "(" + a + " && " + b + ")"; } return a; }
    std::string x_not() { if (kw("NOT")) return "!(" + x_not() + ")"; return x_rel(); }
    std::string x_rel() {
        std::string a = x_add();
        static const char* ops[][2] = {{"<>", "!="}, {"<=", "<="}, {">=", ">="}, {"=<", "<="}, {"=>", ">="}, {"==", "=="}, {"=", "=="}, {"<", "<"}, {">", ">"}};
        for (auto& o : ops) if (op(o[0])) { std::string b = x_add(); return "(" + a + " " + o[1] + " " + b + ")"; }
        return a;
    }
    std::string x_add() {
        std::string a = x_mod();
        for (;;) {
            if (err.size()) return a;
            if (op("+")) { std::string b = x_mod(); a = "(" + a + " + " + b + ")"; }
            else if (op("&")) { std::string b = x_mod(); a = "join(" + a + ", " + b + ")"; }
            else { ws(); if (i < src.size() && src[i] == '-') { i++; std::string b = x_mod(); a = "(" + a + " - " + b + ")"; } else return a; }
        }
    }
    std::string x_mod() { std::string a = x_idiv(); while (err.empty() && kw("MOD")) { std::string b = x_idiv(); a = "mod(" + a + ", " + b + ")"; } return a; }
    std::string x_idiv() { std::string a = x_mul(); while (err.empty() && op("\\")) { std::string b = x_mul(); a = "idiv(" + a + ", " + b + ")"; } return a; }
    std::string x_mul() {
        std::string a = x_unary();
        for (;;) {
            if (err.size()) return a;
            if (op("*")) { std::string b = x_unary(); a = "(" + a + " * " + b + ")"; }
            else if (op("/")) { std::string b = x_unary(); a = "(" + a + " / " + b + ")"; }
            else return a;
        }
    }
    std::string x_unary() {
        ws();
        if (i < src.size() && src[i] == '-') { i++; ws();
            if (i < src.size() && std::isdigit((unsigned char)src[i])) { std::string n = number(); return "-" + n; }
            return "(0 - " + x_unary() + ")"; }
        if (i < src.size() && src[i] == '+') { i++; return x_unary(); }
        return x_pow();
    }
    std::string x_pow() { std::string a = atom(); if (err.empty() && op("^")) { std::string b = x_unary(); a = "pow(" + a + ", " + b + ")"; } return a; }
    std::string number() {
        size_t s = i;
        while (i < src.size() && (std::isdigit((unsigned char)src[i]) || src[i] == '.')) i++;
        if (i < src.size() && (src[i] == 'e' || src[i] == 'E')) { i++; if (i < src.size() && (src[i] == '+' || src[i] == '-')) i++; while (i < src.size() && std::isdigit((unsigned char)src[i])) i++; }
        std::string n = src.substr(s, i - s);
        if (!n.empty() && n[0] == '.') n = "0" + n;
        while (i < src.size() && std::strchr("!#%&", src[i])) i++; // BASIC literal suffixes
        return n;
    }
    std::string atom() {
        ws();
        if (i >= src.size()) { fail("expected a value"); return "0"; }
        char c = src[i];
        if (c == '(') { i++; std::string a = expr(); if (!op(")")) fail("expected )"); return "(" + a + ")"; }
        if (c == '\'' || c == '"') {
            i++; std::string s;
            while (i < src.size() && src[i] != c) s += src[i++];
            if (i >= src.size()) { fail("a string without its closing quote"); return "''"; }
            i++;
            std::string q;
            for (char ch : s) { if (ch == '\'' || ch == '\\') q += '\\'; q += ch; }
            return "'" + q + "'";
        }
        if (std::isdigit((unsigned char)c) || c == '.') return number();
        if (c == '&' && i + 1 < src.size() && (src[i + 1] == 'H' || src[i + 1] == 'h')) {
            i += 2; size_t s = i;
            while (i < src.size() && std::isxdigit((unsigned char)src[i])) i++;
            return num_text((double)std::strtoll(src.substr(s, i - s).c_str(), nullptr, 16));
        }
        if (std::isalpha((unsigned char)c) || c == '_') {
            size_t s = i;
            while (i < src.size() && (std::isalnum((unsigned char)src[i]) || src[i] == '_')) i++;
            while (i < src.size() && std::strchr("$%&!#", src[i]) && !(src[i] == '&' && i + 1 < src.size() && std::isspace((unsigned char)src[i + 1]))) i++;
            std::string name = src.substr(s, i - s);
            std::string u = upper(name);
            while (!u.empty() && std::strchr("$%&!#", u.back())) u.pop_back();
            ws();
            if (i < src.size() && src[i] == '(') return call(u);
            if (u == "TRUE") return "-1";
            if (u == "FALSE") return "0";
            return ux_name(name);
        }
        fail(std::string("unexpected '") + c + "'");
        i++;
        return "0";
    }
    std::string call(const std::string& fn) {
        i++; // (
        std::vector<std::string> args;
        ws();
        if (i < src.size() && src[i] == ')') i++;
        else for (;;) {
            args.push_back(expr());
            if (err.size()) return "0";
            if (op(",")) continue;
            if (op(")")) break;
            fail("expected , or )"); return "0";
        }
        auto join = [&](const char* name) {
            std::string r = std::string(name) + "(";
            for (size_t k = 0; k < args.size(); k++) r += (k ? ", " : "") + args[k];
            return r + ")";
        };
        struct F { const char* basic; const char* rml; int lo, hi; };
        static const F fs[] = {
            {"ABS", "abs", 1, 1}, {"INT", "int", 1, 1}, {"FIX", "fix", 1, 1}, {"SGN", "sgn", 1, 1}, {"SQR", "sqr", 1, 1},
            {"MIN", "min", 2, 9}, {"MAX", "max", 2, 9}, {"CLAMP", "clamp", 3, 3}, {"ROUND", "round", 1, 1},
            {"FMT", "format", 2, 2}, {"FORMAT", "format", 2, 2}, {"LEN", "len", 1, 1}, {"UCASE", "to_upper", 1, 1},
            {"LCASE", "to_lower", 1, 1}, {"LEFT", "left", 2, 2}, {"RIGHT", "right", 2, 2}, {"MID", "mid", 2, 3},
            {"STR", "str", 1, 1}, {"VAL", "val", 1, 1}, {"HEX", "hex", 1, 1}};
        if (fn == "IIF" || fn == "IF") {
            if (args.size() != 3) { fail(fn + " takes 3 values"); return "0"; }
            return "(" + args[0] + " ? " + args[1] + " : " + args[2] + ")";
        }
        for (auto& f : fs) if (fn == f.basic) {
            if ((int)args.size() < f.lo || (int)args.size() > f.hi) { fail(fn + ": wrong number of values"); return "0"; }
            if (fn == "FMT" || fn == "FORMAT") return "format(" + args[0] + ", " + args[1] + ", false)";
            return join(f.rml);
        }
        fail("unknown function " + fn);
        return "0";
    }
};

std::string translate_expr(const std::string& basic, std::string& err) {
    Expr e(basic);
    std::string r = e.expr();
    e.ws();
    if (e.err.empty() && e.i < basic.size()) e.fail("unexpected text");
    err = e.err;
    return r;
}

// "A = 1: B = A + 1" -> "A = 1; B = (A + 1)"
std::string translate_statements(const std::string& basic, std::string& err) {
    std::vector<std::string> parts;
    std::string cur; char q = 0;
    for (char c : basic) {
        if (q) { cur += c; if (c == q) q = 0; continue; }
        if (c == '\'' || c == '"') { q = c; cur += c; continue; }
        if (c == ':' || c == ';') { parts.push_back(cur); cur.clear(); continue; }
        cur += c;
    }
    parts.push_back(cur);
    std::string out;
    err.clear();
    for (auto& p : parts) {
        std::string s = trim(p);
        if (s.empty()) continue;
        size_t eq = std::string::npos;
        for (size_t k = 0; k < s.size(); k++) { if (s[k] == '=' ) { eq = k; break; } if (s[k] == '\'' || s[k] == '"') break; }
        if (eq == std::string::npos || eq == 0) { err = "'" + s + "' is not NAME = value"; return ""; }
        std::string name = trim(s.substr(0, eq));
        if (!upper(name).compare(0, 4, "LET ")) name = trim(name.substr(4));
        std::string e2;
        std::string v = translate_expr(s.substr(eq + 1), e2);
        if (e2.size()) { err = e2; return ""; }
        if (!out.empty()) out += "; ";
        out += ux_name(name) + " = " + v;
    }
    return out;
}

// ------------------------------------------------------------------ HTML tree
struct Node {
    bool text = false;
    std::string tag, data;                                      // data: text, or raw content
    std::vector<std::pair<std::string, std::string>> attrs;
    std::set<std::string> bare;                                 // attributes written without a value
    std::vector<std::unique_ptr<Node>> kids;
    Node* parent = nullptr;
    int line = 0;
    const std::string* get(const char* n) const { for (auto& a : attrs) if (a.first == n) return &a.second; return nullptr; }
    bool has(const char* n) const { return get(n) != nullptr; }
    std::string val(const char* n, const std::string& d = "") const { auto p = get(n); return p ? *p : d; }
    void drop(const char* n) { for (size_t k = 0; k < attrs.size(); k++) if (attrs[k].first == n) { attrs.erase(attrs.begin() + k); return; } }
    void set(const char* n, const std::string& v) { for (auto& a : attrs) if (a.first == n) { a.second = v; return; } attrs.emplace_back(n, v); }
};

static std::string utf8(uint32_t cp) {
    std::string r;
    if (cp < 0x80) r += (char)cp;
    else if (cp < 0x800) { r += (char)(0xC0 | (cp >> 6)); r += (char)(0x80 | (cp & 63)); }
    else if (cp < 0x10000) { r += (char)(0xE0 | (cp >> 12)); r += (char)(0x80 | ((cp >> 6) & 63)); r += (char)(0x80 | (cp & 63)); }
    else { r += (char)(0xF0 | (cp >> 18)); r += (char)(0x80 | ((cp >> 12) & 63)); r += (char)(0x80 | ((cp >> 6) & 63)); r += (char)(0x80 | (cp & 63)); }
    return r;
}

static std::string entities(const std::string& s) {
    if (s.find('&') == std::string::npos) return s;
    static const std::map<std::string, uint32_t> named = {
        {"amp", '&'}, {"lt", '<'}, {"gt", '>'}, {"quot", '"'}, {"apos", '\''}, {"nbsp", 160}, {"copy", 169},
        {"reg", 174}, {"deg", 176}, {"plusmn", 177}, {"middot", 183}, {"times", 215}, {"divide", 247},
        {"ndash", 8211}, {"mdash", 8212}, {"lsquo", 8216}, {"rsquo", 8217}, {"ldquo", 8220}, {"rdquo", 8221},
        {"bull", 8226}, {"hellip", 8230}, {"larr", 8592}, {"uarr", 8593}, {"rarr", 8594}, {"darr", 8595},
        {"harr", 8596}, {"check", 10003}, {"trade", 8482}, {"euro", 8364}};
    std::string r;
    for (size_t i = 0; i < s.size(); i++) {
        if (s[i] == '&') {
            size_t semi = s.find(';', i);
            if (semi != std::string::npos && semi - i <= 10) {
                std::string e = s.substr(i + 1, semi - i - 1);
                if (!e.empty() && e[0] == '#') {
                    uint32_t cp = (e.size() > 1 && (e[1] == 'x' || e[1] == 'X')) ? (uint32_t)std::strtoul(e.c_str() + 2, nullptr, 16) : (uint32_t)std::strtoul(e.c_str() + 1, nullptr, 10);
                    if (cp) { r += utf8(cp); i = semi; continue; }
                } else {
                    auto it = named.find(e);
                    if (it != named.end()) { r += utf8(it->second); i = semi; continue; }
                }
            }
        }
        r += s[i];
    }
    return r;
}

static bool is_void(const std::string& t) {
    static const std::set<std::string> v = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"};
    return v.count(t) > 0;
}
static bool closes_p(const std::string& t) {
    static const std::set<std::string> v = {"address", "article", "aside", "blockquote", "details", "div", "dl", "fieldset", "footer", "form",
        "h1", "h2", "h3", "h4", "h5", "h6", "header", "hr", "main", "nav", "ol", "p", "pre", "section", "table", "ul", "tabs", "tab"};
    return v.count(t) > 0;
}

struct Parser {
    const std::string& s; size_t i = 0; int line = 1;
    std::vector<std::string>* report;
    explicit Parser(const std::string& src, std::vector<std::string>* rep) : s(src), report(rep) {}

    void adv(size_t n) { for (size_t k = 0; k < n && i < s.size(); k++) { if (s[i] == '\n') line++; i++; } }
    void note(int ln, const std::string& m) { report->push_back("line " + std::to_string(ln) + ": " + m); }

    std::unique_ptr<Node> parse() {
        auto root = std::make_unique<Node>();
        root->tag = "#root";
        std::vector<Node*> open{root.get()};
        auto add = [&](std::unique_ptr<Node> n) { Node* p = open.back(); n->parent = p; Node* raw = n.get(); p->kids.push_back(std::move(n)); return raw; };
        auto close_to = [&](const std::string& t) { // pop to t if it is open
            for (size_t k = open.size(); k-- > 1;) if (open[k]->tag == t) { open.resize(k); return true; }
            return false;
        };
        while (i < s.size()) {
            if (s.compare(i, 4, "<!--") == 0) { size_t e = s.find("-->", i + 4); adv((e == std::string::npos ? s.size() : e + 3) - i); continue; }
            if (s.compare(i, 2, "<!") == 0 || s.compare(i, 2, "<?") == 0) { size_t e = s.find('>', i); adv((e == std::string::npos ? s.size() : e + 1) - i); continue; }
            if (s[i] == '<' && i + 1 < s.size() && s[i + 1] == '/') {
                size_t e = s.find('>', i);
                std::string t = lower(trim(s.substr(i + 2, (e == std::string::npos ? s.size() : e) - i - 2)));
                int ln = line;
                adv((e == std::string::npos ? s.size() : e + 1) - i);
                if (!close_to(t) && !is_void(t) && t != "html" && t != "head" && t != "body") note(ln, "</" + t + "> closes nothing (ignored)");
                continue;
            }
            if (s[i] == '<' && i + 1 < s.size() && std::isalpha((unsigned char)s[i + 1])) {
                auto n = std::make_unique<Node>();
                n->line = line;
                size_t k = i + 1;
                while (k < s.size() && (std::isalnum((unsigned char)s[k]) || s[k] == '-' || s[k] == '_' || s[k] == ':')) k++;
                n->tag = lower(s.substr(i + 1, k - i - 1));
                adv(k - i);
                bool selfclose = false;
                for (;;) { // attributes
                    while (i < s.size() && std::isspace((unsigned char)s[i])) adv(1);
                    if (i >= s.size()) break;
                    if (s[i] == '>') { adv(1); break; }
                    if (s[i] == '/' && i + 1 < s.size() && s[i + 1] == '>') { selfclose = true; adv(2); break; }
                    size_t a = i;
                    while (i < s.size() && !std::isspace((unsigned char)s[i]) && s[i] != '=' && s[i] != '>' && !(s[i] == '/' && i + 1 < s.size() && s[i + 1] == '>')) adv(1);
                    std::string an = lower(s.substr(a, i - a));
                    if (an.empty()) { adv(1); continue; }
                    while (i < s.size() && std::isspace((unsigned char)s[i])) adv(1);
                    if (i < s.size() && s[i] == '=') {
                        adv(1);
                        while (i < s.size() && std::isspace((unsigned char)s[i])) adv(1);
                        std::string v;
                        if (i < s.size() && (s[i] == '"' || s[i] == '\'')) {
                            char q = s[i]; adv(1); size_t b = i;
                            while (i < s.size() && s[i] != q) adv(1);
                            v = s.substr(b, i - b); adv(1);
                        } else {
                            size_t b = i;
                            while (i < s.size() && !std::isspace((unsigned char)s[i]) && s[i] != '>') adv(1);
                            v = s.substr(b, i - b);
                        }
                        if (!n->has(an.c_str())) n->attrs.emplace_back(an, entities(v));
                    } else if (!n->has(an.c_str())) { n->attrs.emplace_back(an, ""); n->bare.insert(an); }
                }
                const std::string t = n->tag;
                // optional end tags
                if (closes_p(t) && open.back()->tag == "p") open.pop_back();
                if (t == "li") { for (size_t q = open.size(); q-- > 1;) { if (open[q]->tag == "li") { open.resize(q); break; } if (open[q]->tag == "ul" || open[q]->tag == "ol") break; } }
                if (t == "option") { if (open.back()->tag == "option") open.pop_back(); }
                if (t == "dt" || t == "dd") { if (open.back()->tag == "dt" || open.back()->tag == "dd") open.pop_back(); }
                if (t == "tr") { for (size_t q = open.size(); q-- > 1;) { if (open[q]->tag == "tr") { open.resize(q); break; } if (open[q]->tag == "table") break; } }
                if (t == "td" || t == "th") { for (size_t q = open.size(); q-- > 1;) { if (open[q]->tag == "td" || open[q]->tag == "th") { open.resize(q); break; } if (open[q]->tag == "tr" || open[q]->tag == "table") break; } }
                if (t == "script" || t == "style" || t == "textarea" || t == "title") { // raw content
                    std::string endtag = "</" + t;
                    size_t e = i;
                    for (;;) {
                        e = s.find("</", e);
                        if (e == std::string::npos || lower(s.substr(e, endtag.size())) == endtag) break;
                        e += 2;
                    }
                    if (e == std::string::npos) e = s.size();
                    n->data = s.substr(i, e - i);
                    if (t == "textarea" || t == "title") n->data = entities(n->data);
                    adv(e - i);
                    size_t gt = s.find('>', i);
                    adv((gt == std::string::npos ? s.size() : gt + 1) - i);
                    add(std::move(n));
                    continue;
                }
                Node* raw = add(std::move(n));
                if (!is_void(t) && !selfclose) open.push_back(raw);
                continue;
            }
            // text
            size_t e = s.find('<', i + 1);
            if (s[i] != '<') e = s.find('<', i);
            if (e == std::string::npos) e = s.size();
            std::string piece = entities(s.substr(i, e - i));
            int ln = line;
            adv(e - i);
            Node* p = open.back(); // a '<' that starts no tag ({A <> B}, a < b) is text: one node with what came before
            if (!p->kids.empty() && p->kids.back()->text) { p->kids.back()->data += piece; continue; }
            auto n = std::make_unique<Node>();
            n->text = true; n->line = ln; n->data = piece;
            add(std::move(n));
        }
        return root;
    }
};

// ------------------------------------------------------------------ CSS
// a selector's type names for the elements the conversion renames (<output> is a
// span.ux-output, <meter> a progress.ux-meter), so a page's own `output { }` still
// finds them: a name that is a type selector only - not a .class / #id / :pseudo /
// [attribute] / function name
static std::string css_renamed_tags(const std::string& sel) {
    static const char* from[] = { "output", "meter" };
    static const char* to[] = { "span.ux-output", "progress.ux-meter" };
    std::string out;
    int brackets = 0;
    size_t i = 0;
    while (i < sel.size()) {
        char c = sel[i];
        if (c == '"' || c == '\'') { // a quoted string: as it is
            size_t e = sel.find(c, i + 1);
            if (e == std::string::npos) e = sel.size() - 1;
            out += sel.substr(i, e - i + 1); i = e + 1; continue;
        }
        if (c == '[') brackets++;
        else if (c == ']' && brackets > 0) brackets--;
        if (brackets == 0 && std::isalpha((unsigned char)c)) {
            size_t e = i;
            while (e < sel.size() && (std::isalnum((unsigned char)sel[e]) || sel[e] == '-' || sel[e] == '_')) e++;
            std::string w = sel.substr(i, e - i);
            char before = i > 0 ? sel[i - 1] : ' ';
            bool typeSel = std::isspace((unsigned char)before) || before == '>' || before == '+' || before == '~' || before == ',' || before == '(';
            if (typeSel && (e >= sel.size() || sel[e] != '(')) {
                std::string lw = lower(w);
                for (size_t k = 0; k < sizeof(from) / sizeof(from[0]); k++)
                    if (lw == from[k]) { w = to[k]; break; }
            }
            out += w; i = e; continue;
        }
        out += c; i++;
    }
    return out;
}

struct Css {
    std::map<std::string, std::string> vars;
    std::vector<std::string>* report;
    std::string where;

    static std::string strip_comments(const std::string& s) {
        std::string r;
        for (size_t i = 0; i < s.size(); i++) {
            if (s.compare(i, 2, "/*") == 0) { size_t e = s.find("*/", i + 2); if (e == std::string::npos) break; i = e + 1; continue; }
            r += s[i];
        }
        return r;
    }
    std::string subst(const std::string& v, int depth = 0) {
        std::string r = v;
        for (size_t p = r.find("var("); p != std::string::npos && depth < 20; p = r.find("var(", p)) {
            int lvl = 0; size_t e = p + 4;
            for (; e < r.size(); e++) { if (r[e] == '(') lvl++; else if (r[e] == ')') { if (lvl == 0) break; lvl--; } }
            if (e >= r.size()) break;
            std::string inside = r.substr(p + 4, e - p - 4);
            size_t comma = inside.find(',');
            std::string name = trim(inside.substr(0, comma)), fb = comma == std::string::npos ? "" : trim(inside.substr(comma + 1));
            auto it = vars.find(name);
            std::string rep, hv;
            if (it != vars.end()) rep = it->second;
            else if (host_lookup(1, name.rfind("--", 0) == 0 ? name.substr(2) : name, hv)) rep = hv; // the host's
            else { rep = fb; if (fb.empty()) report->push_back(where + ": var(" + name + ") is not defined"); }
            rep = subst(rep, depth + 1);
            r.replace(p, e - p + 1, rep);
            p += rep.size();
        }
        return r;
    }
    // colour names RmlUi does not know, from the host (a property that takes a colour)
    std::string colours(const std::string& v) {
        static const std::set<std::string> known = {"black", "silver", "gray", "grey", "white", "maroon", "red",
            "orange", "purple", "fuchsia", "green", "lime", "olive", "yellow", "navy", "blue", "teal", "aqua",
            "transparent", "inherit", "initial", "unset", "currentcolor", "none", "auto", "thin", "medium", "thick",
            "solid", "hidden"};
        auto word = [](char c) { return std::isalnum((unsigned char)c) || c == '-' || c == '_'; };
        std::string out; int depth = 0;
        for (size_t i = 0; i < v.size();) {
            char c = v[i];
            if (c == '(') depth++; else if (c == ')') depth--;
            if (depth == 0 && std::isalpha((unsigned char)c) && (i == 0 || !(word(v[i - 1]) || v[i - 1] == '#' || v[i - 1] == '.'))) {
                size_t e = i; while (e < v.size() && word(v[e])) e++;
                std::string w = v.substr(i, e - i), hv;
                if (e < v.size() && v[e] == '(') { out += w; i = e; continue; } // rgb( ... )
                if (!known.count(lower(w))) {
                    std::string css = css_color_name(lower(w));
                    if (!css.empty()) w = css;
                    else if (host_lookup(2, w, hv)) w = hv;
                    else if (host_known(2, w)) report->push_back(where + ": color " + w + " is not known");
                }
                out += w; i = e; continue;
            }
            out += c; i++;
        }
        return out;
    }
    static bool takes_colour(const std::string& p) {
        return p == "color" || (p.size() > 6 && p.compare(p.size() - 6, 6, "-color") == 0) || p == "background" ||
               p == "border" || p == "border-top" || p == "border-right" || p == "border-bottom" || p == "border-left" || p == "outline";
    }
    std::string decl(const std::string& prop, const std::string& value) {
        std::string p = lower(trim(prop)), v = subst(trim(value));
        if (p.rfind("border", 0) == 0 && p.find("radius") == std::string::npos && p.find("color") == std::string::npos && p.find("width") == std::string::npos) {
            if (p.size() > 6 && p.find("style") != std::string::npos) return ""; // border-style: solid only
            std::istringstream in(v); std::string w, out;
            static const std::set<std::string> styles = {"solid", "dashed", "dotted", "double", "groove", "ridge", "inset", "outset", "hidden"};
            while (in >> w) {
                std::string lw = lower(w);
                if (styles.count(lw)) { if (lw != "solid") report->push_back(where + ": " + p + ": " + lw + " borders are drawn solid"); continue; }
                if (lw == "none") w = "0px";
                out += (out.empty() ? "" : " ") + w;
            }
            v = out;
        }
        if (const char* use = css_not_drawn(p, v); *use) { report->push_back(where + ": " + p + " is not drawn - " + use); return ""; }
        if (takes_colour(p)) v = colours(css_color_functions(v));
        else if (p == "decorator") v = css_color_functions(v);
        return p + ": " + css_px_to_dp(v) + ";";
    }
    std::string block(const std::string& body) { // declarations
        std::string out; std::string cur; int lvl = 0;
        auto flush = [&]() {
            std::string d = trim(cur); cur.clear();
            if (d.empty()) return;
            size_t c = d.find(':');
            if (c == std::string::npos) return;
            std::string p = trim(d.substr(0, c));
            if (p.rfind("--", 0) == 0) return; // custom properties were collected
            std::string x = decl(p, d.substr(c + 1));
            if (!x.empty()) out += (out.empty() ? "" : " ") + x;
        };
        for (char ch : body) {
            if (ch == '(') lvl++; else if (ch == ')') lvl--;
            if (ch == ';' && lvl == 0) flush(); else cur += ch;
        }
        flush();
        return out;
    }
    void collect(const std::string& css) { // custom properties anywhere (last wins)
        std::string s = strip_comments(css);
        for (size_t p = s.find("--"); p != std::string::npos; p = s.find("--", p + 2)) {
            if (p > 0 && !(std::isspace((unsigned char)s[p - 1]) || s[p - 1] == '{' || s[p - 1] == ';')) continue;
            size_t c = s.find(':', p), e = s.find_first_of(";}", p);
            if (c == std::string::npos || e == std::string::npos || c > e) continue;
            vars[trim(s.substr(p, c - p))] = trim(s.substr(c + 1, e - c - 1));
        }
    }
    std::string sheet(const std::string& css) {
        std::string s = strip_comments(css), out;
        size_t i = 0;
        while (i < s.size()) {
            size_t ob = s.find('{', i);
            if (ob == std::string::npos) break;
            std::string sel = trim(s.substr(i, ob - i));
            int lvl = 1; size_t e = ob + 1;
            for (; e < s.size() && lvl; e++) { if (s[e] == '{') lvl++; else if (s[e] == '}') lvl--; }
            std::string body = s.substr(ob + 1, e - ob - 2);
            i = e;
            if (sel.rfind("@media", 0) == 0) { std::string inner = sheet(body); if (!inner.empty()) out += css_px_to_dp(sel) + " {\n" + inner + "}\n"; continue; }
            if (sel.rfind("@keyframes", 0) == 0) { out += sel + " {" + css_px_to_dp(body) + "}\n"; continue; }
            if (sel.rfind("@font-face", 0) == 0) { out += sel + " {" + body + "}\n"; continue; }
            if (sel.rfind("@", 0) == 0) { report->push_back(where + ": " + sel.substr(0, sel.find(' ')) + " is not supported (dropped)"); continue; }
            std::string decls = block(body);
            if (decls.empty()) continue;
            out += css_renamed_tags(sel) + " { " + decls + " }\n";
        }
        return out;
    }
};

// ------------------------------------------------------------------ the conversion
extern bool run_wrap;
struct Converter {
    std::vector<std::string> report;
    std::vector<std::string> init;      // NAME=k:value entries
    std::vector<std::string> hosts;     // NAME=HOST-VALUE entries
    std::set<std::string> init_names;
    std::string head_title, styles, base_dir;
    int serial = 0;
    bool wrapped = false, wrapped_open = false; // UX_run%: the first <form> wrapped as a modal window
    Css css;

    Converter() { css.report = &report; css.where = "<style>"; }

    void note(const Node* n, const std::string& m) { report.push_back("line " + std::to_string(n ? n->line : 0) + ": " + m); }

    static std::string esc_attr(const std::string& s) {
        std::string r;
        for (char c : s) { if (c == '&') r += "&amp;"; else if (c == '<') r += "&lt;"; else if (c == '"') r += "&quot;"; else r += c; }
        return r;
    }
    static std::string esc_text(const std::string& s) {
        std::string r;
        for (char c : s) { if (c == '&') r += "&amp;"; else if (c == '<') r += "&lt;"; else if (c == '>') r += "&gt;"; else r += c; }
        return r;
    }
    static std::string pct(const std::string& s) {
        std::string r; char b[4];
        for (unsigned char c : s) { if (c == '%' || c == ';' || c < 32) { std::snprintf(b, sizeof b, "%%%02X", c); r += b; } else r += (char)c; }
        return r;
    }
    void value(const std::string& name, bool num, const std::string& v) {
        std::string k = lower(name);
        if (init_names.count(k)) return;
        init_names.insert(k);
        init.push_back(name + "=" + (num ? "n:" : "s:") + pct(num ? (is_number(v) ? trim(v) : "0") : v));
    }
    std::string lit(const std::string& v) {
        if (is_number(v)) return trim(v);
        std::string q; for (char ch : v) { if (ch == '\'' || ch == '\\') q += '\\'; q += ch; }
        return "'" + q + "'";
    }
    std::string expr(const Node* n, const std::string& what, const std::string& src) {
        std::string err, r = translate_expr(src, err);
        if (!err.empty()) { note(n, what + "=\"" + src + "\": " + err); return ""; }
        return r;
    }
    std::string text_of(const Node* n) {
        if (n->text) return n->data;
        std::string r; for (auto& k : n->kids) r += text_of(k.get());
        return r;
    }

    // "{A} PX" -> an RmlUi expression giving the text; plain = no braces
    // (\{ is a plain brace: "\{font}" shows {font})
    std::string templ(const Node* n, const std::string& what, const std::string& s, bool& plain) {
        plain = s.find('{') == std::string::npos;
        if (plain) return "";
        if (unbraced(s, plain)) return "";
        std::string out; size_t i = 0;
        auto add = [&](const std::string& piece) { out = out.empty() ? piece : "(" + out + " + " + piece + ")"; };
        while (i < s.size()) {
            size_t a = s.find('{', i);
            if (a == std::string::npos) { add(lit_str(s.substr(i))); break; }
            if (a > i && s[a - 1] == '\\') { add(lit_str(s.substr(i, a - 1 - i) + "{")); i = a + 1; continue; }
            if (a > i) add(lit_str(s.substr(i, a - i)));
            size_t b = s.find('}', a);
            if (b == std::string::npos) { add(lit_str(s.substr(a))); break; }
            std::string e = expr(n, what, s.substr(a + 1, b - a - 1));
            add(e.empty() ? "''" : (s.size() == b - a + 1 ? e : "str(" + e + ")"));
            i = b + 1;
        }
        return out;
    }
    // every brace in s escaped (\{): plain text - set plain and the caller writes s without them
    static bool unbraced(const std::string& s, bool& plain) {
        for (size_t a = s.find('{'); a != std::string::npos; a = s.find('{', a + 1))
            if (a == 0 || s[a - 1] != '\\') return false;
        plain = true;
        return true;
    }
    static std::string unescape_braces(const std::string& s) {
        std::string r; r.reserve(s.size());
        for (size_t i = 0; i < s.size(); i++) { if (s[i] == '\\' && i + 1 < s.size() && s[i + 1] == '{') continue; r += s[i]; }
        return r;
    }
    static std::string lit_str(const std::string& v) {
        std::string q; for (char ch : v) { if (ch == '\'' || ch == '\\') q += '\\'; q += ch; }
        return "'" + q + "'";
    }

    // text with {expr} -> text with {{ }}
    std::string text(const Node* n, const std::string& s) {
        std::string out; size_t i = 0;
        while (i < s.size()) {
            size_t a = s.find('{', i);
            if (a == std::string::npos) { out += esc_text(s.substr(i)); break; }
            if (a > i && s[a - 1] == '\\') { out += esc_text(s.substr(i, a - 1 - i)) + "{"; i = a + 1; continue; } // \{ = a plain brace
            out += esc_text(s.substr(i, a - i));
            size_t b = s.find('}', a);
            if (b == std::string::npos) { out += esc_text(s.substr(a)); break; }
            std::string e = expr(n, "{...}", s.substr(a + 1, b - a - 1));
            out += e.empty() ? esc_text(s.substr(a, b - a + 1)) : "{{ str(" + e + ") }}";
            i = b + 1;
        }
        return out;
    }

    void head(Node* n) {
        for (auto& k : n->kids) {
            Node* c = k.get();
            if (c->text) continue;
            if (c->tag == "title") head_title = trim(c->data);
            else if (c->tag == "style") styles += css.sheet(c->data);
            else if (c->tag == "link") link(c);
            else if (c->tag == "script") script(c);
            else if (c->tag == "meta" || c->tag == "base") {}
            else if (c->tag == "head") head(c);
            else note(c, "<" + c->tag + "> in <head> is ignored");
        }
    }
    void script(Node* c) {
        std::string src = lower(c->val("src"));
        if (src.size() >= 5 && src.compare(src.size() - 5, 5, "ux.js") == 0) return; // the browser kit
        note(c, "<script> is ignored (forms use show-if / {expr} / action)");
    }
    void link(Node* c) {
        if (lower(c->val("rel")) != "stylesheet") return;
        std::string href = c->val("href"), lh = lower(href);
        if (lh.size() >= 6 && lh.compare(lh.size() - 6, 6, "ux.css") == 0) return; // the default sheet stands in
        std::string path = href;
        if (!(path.size() && (path[0] == '/' || (path.size() > 2 && path[1] == ':'))) && !base_dir.empty()) path = base_dir + "/" + href;
        std::ifstream f(path, std::ios::binary);
        if (!f) { note(c, "stylesheet " + href + " not found"); return; }
        std::stringstream ss; ss << f.rdbuf();
        std::string old = css.where; css.where = href;
        css.collect(ss.str());
        styles += css.sheet(ss.str());
        css.where = old;
    }

    // show-if of an input that gets a box round it (swatch, browse, spinner): it goes on the box, or the
    // buttons stay when the field goes
    std::string show_out(Node* n) {
        if (!n->has("show-if")) return "";
        std::string e = expr(n, "show-if", n->val("show-if"));
        n->drop("show-if");
        return e.empty() ? "" : " data-if=\"" + esc_attr(e) + "\"";
    }

    std::string attrs_out(Node* n) {
        std::string out;
        for (auto& a : n->attrs) {
            const std::string& k = a.first; const std::string& v = a.second;
            if (k == "show-if") { std::string e = expr(n, k, v); if (!e.empty()) out += " data-if=\"" + esc_attr(e) + "\""; continue; }
            if (k == "enable-if") { std::string e = expr(n, k, v); if (!e.empty()) out += " data-attrif-disabled=\"" + esc_attr("!(" + e + ")") + "\""; continue; }
            if (k == "reorder") { out += " data-reorder=\"1\""; if (!n->has("name") && !v.empty()) out += " name=\"" + esc_attr(v) + "\""; continue; } // its items dragged by their .ux-grip: ORDER
            if (k == "hover") { out += " data-hover=\"1\""; continue; } // HOVER ENTER / LEAVE events (ux_events_hover)
            if (k == "on-click" || k == "on-change" || k == "on-dblclick" || k == "on-mouseover" || k == "on-mouseout" ||
                k == "on-mousedown" || k == "on-mouseup" || k == "on-focus" || k == "on-blur") {
                std::string err, st = translate_statements(v, err);
                if (!err.empty()) { note(n, k + "=\"" + v + "\": " + err); continue; }
                out += " data-event-" + k.substr(3) + "=\"" + esc_attr(st) + "\"";
                continue;
            }
            // one-way: the expression shows in the control, a click / typing never writes back
            if (k == "checked-if") { std::string e = expr(n, k, v); if (!e.empty()) out += " data-attrif-checked=\"" + esc_attr(e) + "\""; continue; }
            if (k == "value-if") { std::string e = expr(n, k, v); if (!e.empty()) out += " data-attr-value=\"" + esc_attr("str(" + e + ")") + "\""; continue; }
            if (k == "hidden") { out += " style=\"display: none;\""; continue; }
            if (k == "style") {
                // a declaration with {expr} in it is bound (data-style-PROP), the rest is CSS
                std::string plain_css;
                for (size_t p0 = 0; p0 < v.size();) {
                    size_t sc = p0; int depth = 0;
                    for (; sc < v.size(); sc++) { if (v[sc] == '{') depth++; else if (v[sc] == '}') depth--; else if (v[sc] == ';' && depth <= 0) break; }
                    std::string d = v.substr(p0, sc - p0); p0 = sc + 1;
                    size_t colon = d.find(':');
                    if (d.find('{') == std::string::npos || colon == std::string::npos) { plain_css += d + ";"; continue; }
                    std::string prop = lower(trim(d.substr(0, colon)));
                    bool pl; std::string t = templ(n, "style " + prop, css_px_to_dp(trim(d.substr(colon + 1))), pl);
                    if (!t.empty()) out += " data-style-" + prop + "=\"" + esc_attr(t) + "\"";
                }
                std::string old = css.where; css.where = "style=\"" + v + "\"";
                std::string blk = css.block(plain_css);
                if (!trim(blk).empty()) out += " style=\"" + esc_attr(blk) + "\"";
                css.where = old; continue;
            }
            if (k.rfind("data-", 0) == 0) { out += " " + k + "=\"" + esc_attr(v) + "\""; continue; }
            bool plain;
            std::string t = templ(n, k, v, plain);
            if (!plain) { if (!t.empty()) out += " data-attr-" + k + "=\"" + esc_attr(t) + "\""; continue; }
            out += " " + k + "=\"" + esc_attr(n->bare.count(k) ? k : unescape_braces(v)) + "\""; // (\{ = a plain brace)
        }
        return out;
    }

    // <meter min max low high optimum value> -> <progress class="ux-meter ux-good|ux-fair|ux-poor">:
    // its value less min over max less min; the class says how good the value's region is, as
    // a browser colours it - the region (below low, low..high, above high) with the optimum in
    // it is good, the next one fair, the far one poor. value="{expr}" follows the values.
    void meter(Node* n) {
        auto num = [&](const char* a, double d) { return n->has(a) && is_number(n->val(a)) ? std::atof(n->val(a).c_str()) : d; };
        double lo = num("min", 0), hi = num("max", 1);
        if (hi <= lo) hi = lo + 1;
        double low = num("low", lo), high = num("high", hi), opt = num("optimum", (lo + hi) / 2);
        auto region = [&](double x) { return x < low ? 0 : (x > high ? 2 : 1); };
        int optR = region(opt);
        std::string v = n->val("value", "0");
        bool plain; std::string e = templ(n, "value", v, plain);
        n->tag = "progress";
        klass(n, "ux-meter");
        n->set("max", num_text(hi - lo));
        if (plain) {
            double x = std::atof(v.c_str());
            if (x < lo) x = lo;
            if (x > hi) x = hi;
            int d = std::abs(region(x) - optR);
            klass(n, d == 0 ? "ux-good" : d == 1 ? "ux-fair" : "ux-poor");
            n->set("value", num_text(x - lo));
        } else if (!e.empty()) {
            std::string x = "(" + e + ")";
            std::string r = "(" + x + " < " + num_text(low) + " ? 0 : (" + x + " > " + num_text(high) + " ? 2 : 1))";
            std::string dd = "((" + r + " - " + std::to_string(optR) + ") * (" + r + " - " + std::to_string(optR) + "))";
            n->set("data-attr-value", lo == 0 ? x : "(" + x + " - " + num_text(lo) + ")");
            n->set("data-class-ux-good", dd + " == 0");
            n->set("data-class-ux-fair", dd + " == 1");
            n->set("data-class-ux-poor", dd + " == 4");
            n->drop("value");
        }
        for (const char* a : {"min", "low", "high", "optimum"}) n->drop(a);
    }

    void klass(Node* n, const std::string& c) { std::string k = trim(n->val("class") + " " + c); n->set("class", k); }

    void element(Node* n, std::string& out) {
        const std::string t = n->tag;
        if (t == "script") { script(n); return; }
        if (t == "style") { styles += css.sheet(n->data); return; }
        if (t == "link") { link(n); return; }
        if (t == "meta" || t == "title" || t == "head") { if (t == "head") head(n); else if (t == "title") head_title = trim(n->data); return; }
        if (t == "html" || t == "body" || t == "#root") { children(n, out); return; }

        if (n->has("host-value") && !n->has("name")) n->set("name", n->val("host-value"));
        std::string name = n->has("name") ? ux_name(n->val("name")) : "";
        if (!name.empty() && n->has("host-value")) hosts.push_back(name + "=" + pct(n->val("host-value")));
        if (t == "input") {
            std::string ty = lower(n->val("type", "text"));
            if (ty == "hidden") { if (!name.empty()) value(name, is_number(n->val("value")), n->val("value")); return; }
            if (!name.empty()) {
                if (ty == "range" && n->has("orient")) { n->set("orientation", n->val("orient")); n->drop("orient"); } // (Firefox's name for it)
                if (ty == "range") { value(name, true, n->val("value", n->has("min") && n->has("max") ? num_text((std::atof(n->val("min").c_str()) + std::atof(n->val("max").c_str())) / 2) : "50")); n->set("data-value", name); }
                else if (ty == "checkbox") { value(name, true, n->has("checked") ? "-1" : "0"); n->set("data-checked", name); if (n->has("switch")) { n->drop("switch"); klass(n, "ux-switch"); } }
                else if (ty == "radio") { if (n->has("checked")) value(name, false, n->val("value")); n->set("data-checked", name); }
                else if (ty == "submit" || ty == "button" || ty == "reset") {}
                else {
                    bool num = ty == "number";
                    if (ty != "text" && ty != "password") {
                        if (ty == "number") klass(n, "ux-number-field"); // (in a SPINNER: see below)
                        else if (ty == "color") klass(n, "ux-color-field"); // (in a COLOR: see below)
                        else if (ty == "key") klass(n, "ux-key-field"); // a KEYBIND: focused, the next key is its value
                        else if (ty == "file" || ty == "folder") { // (in a FILE: see below) what the browse button opens
                            klass(n, "ux-file-field");
                            bool folder = ty == "folder" || n->has("webkitdirectory") || n->has("directory") || n->has("folder");
                            n->set("data-browse", folder ? "FOLDER" : n->has("save") ? "SAVE" : "OPEN");
                            n->drop("webkitdirectory"); n->drop("directory"); n->drop("folder"); n->drop("save"); n->drop("multiple");
                        }
                        else note(n, "<input type=\"" + ty + "\"> is a text field for now");
                        n->set("type", "text");
                    }
                    value(name, num, n->val("value"));
                    n->set("data-value", name);
                }
                if (n->has("checked") && ty != "checkbox" && ty != "radio") n->drop("checked");
            }
            if ((ty == "file" || ty == "folder") && !name.empty()) { // a FILE / FOLDER: the path field and a browse
                // button (a click = the host's file / folder dialog) in one box, class ux-file (.ux-file rules size it)
                std::string box = show_out(n);
                out += "<span class=\"ux-file\"" + box + "><input" + attrs_out(n) + "/><button class=\"ux-browse\" tab-index=\"none\">...</button></span>";
                return;
            }
            if (ty == "color" && !name.empty()) { // a COLOR: a swatch (its colour, a click = the host's picker) and
                // the #RRGGBB field in one box, which takes class ux-color (an author's .ux-color rules size it)
                std::string box = show_out(n);
                out += "<span class=\"ux-color\"" + box + "><button class=\"ux-swatch\" tab-index=\"none\"></button><input" + attrs_out(n) + "/></span>";
                return;
            }
            if (ty == "number" && !name.empty()) { // a SPINNER: the field and up / down buttons in one box,
                // which takes class ux-number (an author's .ux-number rules size the whole thing)
                std::string box = show_out(n);
                out += "<span class=\"ux-number ux-spin\"" + box + "><input" + attrs_out(n) + "/><span class=\"ux-spin-btns\">"
                       "<button class=\"ux-spin-up\" tab-index=\"none\"><span class=\"ux-tri\"><span></span><span></span><span></span></span></button><button class=\"ux-spin-down\" tab-index=\"none\"><span class=\"ux-tri\"><span></span><span></span><span></span></span></button></span></span>";
                return;
            }
            out += "<input" + attrs_out(n) + "/>";
            return;
        }
        if (t == "select" && !name.empty() && (n->has("multiple") || std::atoi(n->val("size", "0").c_str()) > 1)) { list(n, name, out); return; }
        if (t == "select" && !name.empty()) {
            std::string first, chosen; bool have = false; Node* firstNode = nullptr;
            std::function<void(Node*)> opts = [&](Node* p) {
                for (auto& k : p->kids) {
                    if (k->text) continue;
                    if (k->tag == "option") {
                        if (!k->has("value")) k->set("value", trim(text_of(k.get())));
                        if (!have) { first = k->val("value"); have = true; firstNode = k.get(); }
                        if (k->has("selected")) chosen = k->val("value");
                    } else opts(k.get());
                }
            };
            opts(n);
            if (chosen.empty() && firstNode && n->kids.size() && n->kids[0].get() != firstNode) firstNode->set("selected", "selected"); // (not a group header)
            value(name, false, chosen.empty() ? first : chosen);
            n->set("data-value", name);
            // <optgroup label> -> a header row (a disabled option, never picked) + its options:
            // RmlUi's select lists only its own <option> children
            std::vector<std::unique_ptr<Node>> flat;
            for (auto& k : n->kids) {
                if (k->text || k->tag != "optgroup") { flat.push_back(std::move(k)); continue; }
                auto h = std::make_unique<Node>();
                h->tag = "option"; h->line = k->line; h->parent = n;
                h->set("value", ""); h->set("disabled", "disabled"); h->set("class", "ux-optgroup");
                auto tx = std::make_unique<Node>(); tx->text = true; tx->data = k->val("label"); tx->parent = h.get();
                h->kids.push_back(std::move(tx));
                flat.push_back(std::move(h));
                for (auto& o : k->kids) { o->parent = n; flat.push_back(std::move(o)); }
            }
            n->kids = std::move(flat);
        }
        if (t == "textarea") {
            if (!name.empty()) { value(name, false, n->data); n->set("data-value", name); }
            out += "<textarea" + attrs_out(n) + "></textarea>";
            return;
        }
        if (t == "button" && n->has("toggle")) {
            if (name.empty()) name = "uxB" + std::to_string(++serial);
            value(name, true, (n->has("checked") || n->has("pressed")) ? "-1" : "0");
            n->drop("toggle"); n->drop("pressed"); n->drop("checked");
            n->set("data-event-click", name + " = !" + name);
            n->set("data-class-checked", name);
            klass(n, "ux-toggle");
        }
        if (lower(n->val("role")) == "segmented") {
            if (name.empty()) name = "uxS" + std::to_string(++serial);
            std::string first, chosen;
            for (auto& k : n->kids) {
                if (k->text || k->tag != "button") continue;
                std::string v = k->has("value") ? k->val("value") : trim(text_of(k.get()));
                if (first.empty()) first = v;
                if (k->has("checked") || k->has("selected")) { chosen = v; k->drop("checked"); k->drop("selected"); }
                k->set("data-event-click", name + " = " + lit(v));
                k->set("data-class-checked", name + " == " + lit(v));
            }
            std::string v0 = chosen.empty() ? first : chosen;
            value(name, is_number(v0), v0);
            n->set("ux-seg", name); // (its value's name: a middle-click puts its first choice back)
            klass(n, "ux-segmented");
        }
        if (t == "output") { n->tag = "span"; klass(n, "ux-output"); }
        if (t == "meter") meter(n);
        if (t == "details") { details(n, out); return; }
        if (t == "menu" && n->has("id")) { menu(n, out, false); return; }
        if (t == "table" && !name.empty()) table(n, name); // a TABLE (then written as any element)
        if (t == "tree") { tree(n, name, out); return; }
        if (t == "browser") { browser(n, name, out); return; }
        if (t == "dialog" || t == "panel") { window(n, t == "dialog", out); return; }
        if (t == "form" && run_wrap && !wrapped) { // (UX_run%: the form is a modal window of its own)
            wrapped = true;
            std::string title = n->has("title") ? n->val("title") : head_title;
            out += "<div class=\"ux-backdrop ux-open\" data-backdrop=\"UXRUN\"></div>";
            out += "<div id=\"UXRUN\" class=\"ux-window ux-dialog ux-modal ux-open ux-run\" data-movable=\"1\" data-closable=\"1\">";
            out += "<div class=\"ux-win-bar\"><span class=\"ux-win-title\">" + esc_text(title) + "</span><button class=\"ux-win-close\" tab-index=\"none\">x</button></div>";
            out += "<div class=\"ux-win-body\">";
            wrapped_open = true;
        }
        if (t == "tabs") { tabs(n, name, out); return; }
        if (t == "canvas") { // a named one shows the program's picture (UX_canvas); its mouse = CANVAS events
            std::string st = "width: " + n->val("width", "300") + "px; height: " + n->val("height", "150") + "px;";
            std::string cn = upper(trim(n->val("name")));
            n->drop("width"); n->drop("height");
            n->set("style", st + " " + n->val("style"));
            n->tag = "div"; klass(n, "ux-canvas");
            if (cn.empty()) note(n, "<canvas> without a name is an empty box");
            else {
                n->set("data-canvas", cn);
                if (n->has("zoom")) { n->drop("zoom"); n->set("data-zoomable", "1"); }
                if (n->has("pixelated")) { n->drop("pixelated"); n->set("data-pixelated", "1"); }
                n->kids.clear(); // (fallback content)
                out += "<div" + attrs_out(n) + "><img class=\"ux-canvas-img\" src=\"ux-canvas:" + cn + "\"/></div>";
                return;
            }
        }
        if (n->has("name") && t != "input" && t != "select" && t != "textarea" && t != "button" && t != "a") n->drop("name");
        out += "<" + n->tag + attrs_out(n);
        if (is_void(n->tag)) { out += "/>"; return; }
        out += ">";
        if (t == "li" && n->parent && (n->parent->tag == "ul" || n->parent->tag == "ol")) { // (RmlUi draws no list markers)
            int nr = 1;
            if (n->parent->tag == "ol") {
                if (n->parent->has("start")) nr = std::atoi(n->parent->val("start").c_str());
                for (auto& k : n->parent->kids) { if (k.get() == n) break; if (!k->text && k->tag == "li") nr++; }
            }
            out += "<span class=\"ux-li\">" + (n->parent->tag == "ol" ? std::to_string(nr) + "." : std::string("\xE2\x80\xA2")) + "</span>";
        }
        children(n, out);
        out += "</" + n->tag + ">";
        if (t == "form" && wrapped_open) { wrapped_open = false; out += "</div></div>"; }
    }

    // <menu id> = a popup menu, hidden until a menu="ID" (click) or contextmenu="ID" (right
    // press) opens it: <li> / <menuitem> items (action=, name=, disabled, shortcut="CTRL+S";
    // type=checkbox / radio with name= are values, checked = on), <hr> separators, a <menu
    // label> inside = a submenu
    void menu(Node* n, std::string& out, bool sub) {
        std::string label = n->val("label");
        n->drop("label");
        n->tag = "div";
        klass(n, sub ? "ux-menu ux-submenu" : "ux-menu");
        if (sub) out += "<div class=\"ux-item ux-sub\"><span class=\"ux-arrow\">\xE2\x96\xBA</span>" + esc_text(label);
        out += "<div" + attrs_out(n) + ">";
        for (auto& k : n->kids) // a radio group's value: its checked item (else its first, below)
            if (!k->text && (k->tag == "li" || k->tag == "menuitem") && lower(k->val("type")) == "radio" && k->has("checked") && k->has("name"))
                value(ux_name(k->val("name")), is_number(k->has("value") ? k->val("value") : trim(text_of(k.get()))), k->has("value") ? k->val("value") : trim(text_of(k.get())));
        for (auto& k : n->kids) {
            if (k->text) continue;
            if (k->tag == "hr") { out += "<div class=\"ux-sep\"></div>"; continue; }
            if (k->tag == "menu") { menu(k.get(), out, true); continue; }
            if (k->tag != "li" && k->tag != "menuitem") { element(k.get(), out); continue; }
            Node* it = k.get();
            std::string ty = lower(it->val("type")), nm = it->has("name") ? ux_name(it->val("name")) : "";
            bool on = it->has("checked");
            it->drop("checked"); it->drop("type");
            if (ty == "checkbox" && !nm.empty()) {
                value(nm, true, on ? "-1" : "0");
                it->set("data-event-click", nm + " = !" + nm);
                it->set("data-class-ux-on", nm);
            } else if (ty == "radio" && !nm.empty()) {
                std::string v = it->has("value") ? it->val("value") : trim(text_of(it));
                value(nm, is_number(v), v); // (the checked one is set already: this is kept only for the first)
                it->set("data-event-click", nm + " = " + lit(v));
                it->set("data-class-ux-on", nm + " == " + lit(v));
                it->set("data-radio", "1");
            } else if (on) klass(it, "ux-on");
            if (!nm.empty()) it->set("name", nm);
            std::string sc = it->val("shortcut");
            it->drop("shortcut");
            it->tag = "div";
            klass(it, "ux-item");
            if (it->has("disabled")) klass(it, "ux-disabled");
            out += "<div" + attrs_out(it) + "><span class=\"ux-mark\">" + std::string(ty == "radio" ? "\xE2\x80\xA2" : "\xE2\x88\x9A") + "</span>";
            if (!sc.empty()) out += "<span class=\"ux-hint\">" + esc_text(sc) + "</span>"; // (before the text: it floats right on its line)
            children(it, out);
            out += "</div>";
        }
        out += "</div>";
        if (sub) out += "</div>";
    }

    // <tree name> of <node label= value= open selected> (nested) = a TREE: rows with a twisty
    // (a click on it / a double-click / Left / Right open and close), a click or Up / Down
    // chooses one (its value: value=, else the label)
    void tree(Node* n, const std::string& name, std::string& out) {
        std::string tn = name.empty() ? "uxT" + std::to_string(++serial) : name, chosen;
        std::function<void(Node*, int)> nodes = [&](Node* p, int depth) {
            for (auto& k : p->kids) {
                if (k->text || k->tag != "node") continue;
                Node* nd = k.get();
                std::string label = nd->val("label");
                if (label.empty()) for (auto& c : nd->kids) if (c->text) label += c->data;
                label = trim(label);
                std::string key = nd->has("value") ? nd->val("value") : label;
                bool kids = false;
                for (auto& c : nd->kids) if (!c->text && c->tag == "node") kids = true;
                std::string cls = "ux-node";
                if (kids) cls += " ux-branch";
                if (kids && nd->has("open")) cls += " ux-open";
                if (nd->has("selected") && chosen.empty()) { chosen = key; cls += " ux-sel"; }
                char pad[48]; std::snprintf(pad, sizeof pad, "padding-left: %ddp;", 2 + depth * 14);
                out += "<div class=\"" + cls + "\" data-key=\"" + esc_attr(key) + "\"><div class=\"ux-node-row\" style=\"" + pad + "\">";
                if (kids) out += "<span class=\"ux-twist\"><span class=\"ux-tw-c\">\xE2\x96\xBA</span><span class=\"ux-tw-o\">\xE2\x96\xBC</span></span>";
                else out += "<span class=\"ux-twist\"></span>";
                out += esc_text(label) + "</div>";
                if (kids) { out += "<div class=\"ux-node-kids\">"; nodes(nd, depth + 1); out += "</div>"; }
                out += "</div>";
            }
        };
        n->drop("name");
        n->tag = "div";
        klass(n, "ux-tree");
        n->set("data-tree", tn);
        out += "<div" + attrs_out(n) + ">";
        nodes(n, 0);
        out += "</div>";
        value(tn, false, chosen);
    }

    // <dialog> / <panel> = a window in the form (UX-WINDOWS): a title bar (drag it; a double-click
    // folds it to the bar), a close button, its body; resizable = its edges drag its size. A
    // dialog is shown by open= (else UX_window_open), modal = a backdrop stops the page behind;
    // a panel is shown unless closed=. x / y = its place (else centred), width / height.
    void window(Node* n, bool dialog, std::string& out) {
        std::string wid = n->has("id") ? n->val("id") : "uxW" + std::to_string(++serial);
        std::string title = n->val("title");
        auto off = [&](const char* a) { std::string v = lower(trim(n->val(a))); return n->has(a) && (v == "off" || v == "false" || v == "0" || v == "no"); };
        bool modal = dialog && n->has("modal") && !off("modal");
        bool open = dialog ? n->has("open") : !n->has("closed");
        bool resizable = n->has("resizable") ? !off("resizable") : !dialog;
        bool closable = !off("closable"), movable = !off("movable");
        std::string cls = std::string("ux-window ") + (dialog ? "ux-dialog" : "ux-panel") + (modal ? " ux-modal" : "") + (open ? " ux-open" : "");
        n->set("id", wid);
        klass(n, cls);
        if (movable) n->set("data-movable", "1");
        if (closable) n->set("data-closable", "1");
        if (resizable) n->set("data-resizable", "1");
        if (n->has("x")) n->set("data-x", n->val("x"));
        if (n->has("y")) n->set("data-y", n->val("y"));
        if (n->has("dock")) n->set("data-dock", lower(n->val("dock"))); // (a host that docks may take it; here it floats)
        std::string st;
        if (n->has("width")) st += "width: " + n->val("width") + (is_number(n->val("width")) ? "px; " : "; ");
        if (n->has("height")) st += "height: " + n->val("height") + (is_number(n->val("height")) ? "px; " : "; ");
        if (!st.empty()) n->set("style", st + n->val("style"));
        for (const char* a : {"title", "open", "modal", "closed", "resizable", "closable", "movable", "x", "y", "width", "height", "dock", "name"}) n->drop(a);
        n->tag = "div";
        if (modal) out += "<div class=\"ux-backdrop" + std::string(open ? " ux-open" : "") + "\" data-backdrop=\"" + esc_attr(wid) + "\"></div>";
        out += "<div" + attrs_out(n) + "><div class=\"ux-win-bar\"><span class=\"ux-win-title\">" + esc_text(title) + "</span>";
        if (closable) out += "<button class=\"ux-win-close\" tab-index=\"none\">x</button>";
        out += "</div><div class=\"ux-win-body\">";
        children(n, out);
        out += "</div></div>";
    }

    // <browser name path accept view sort thumb-size show-hidden places path-bar multiple> = a
    // BROWSER: a path bar (up + the folders above), places, the files as a LIST (div.ux-list of
    // div.ux-opt keyed by the path); the library lists the folder (ux_events.cpp)
    void browser(Node* n, const std::string& name, std::string& out) {
        std::string bn = name.empty() ? "uxB" + std::to_string(++serial) : name;
        bool multi = n->has("multiple");
        std::string view = lower(trim(n->val("view", "list")));
        if (view != "details" && view != "thumbs") view = "list";
        std::string bar = lower(trim(n->val("path-bar")));
        bool noBar = n->has("path-bar") && (bar == "off" || bar == "false" || bar == "0" || bar == "no");
        bool places = n->has("places") && lower(trim(n->val("places"))) != "off";
        n->set("data-browser", bn);
        n->set("data-path", n->val("path"));
        n->set("data-accept", n->val("accept"));
        n->set("data-view", view);
        n->set("data-thumb", n->val("thumb-size", "64"));
        n->set("data-sort", lower(trim(n->val("sort", "name"))));
        if (n->has("show-hidden")) n->set("data-hidden", "1");
        if (places) n->set("data-places", n->val("places"));
        std::string first = n->val("value");
        for (const char* a : {"name", "path", "accept", "view", "thumb-size", "sort", "show-hidden", "places", "path-bar", "multiple", "value"}) n->drop(a);
        n->tag = "div"; klass(n, "ux-browser");
        n->kids.clear();
        out += "<div" + attrs_out(n) + ">";
        if (!noBar) out += "<div class=\"ux-br-bar\"><button class=\"ux-br-up\" tab-index=\"none\">\xE2\x86\x91</button><div class=\"ux-br-crumbs\"></div></div>";
        out += "<div class=\"ux-br-main\">";
        if (places) out += "<div class=\"ux-br-places\"></div>";
        out += "<div class=\"ux-br-pane\"><div class=\"ux-br-head\"></div><div class=\"ux-list ux-br-files";
        out += multi ? " ux-multi" : "";
        out += "\" data-list=\"" + esc_attr(bn) + "\"></div></div></div></div>";
        value(bn, false, first);
    }

    // <table name> = a TABLE: rows chosen by a click / Up / Down (its value: the row's value=,
    // else its first cell), sortable = a click on a header sorts, resizable = a header's right
    // edge drags its width, data-rows="NAME" = its body from value NAME (rows: LF, cells: TAB)
    void table(Node* n, const std::string& name) {
        std::string chosen;
        std::function<void(Node*, bool)> rows = [&](Node* p, bool head) {
            for (auto& k : p->kids) {
                if (k->text) continue;
                if (k->tag == "thead") { rows(k.get(), true); continue; }
                if (k->tag == "tbody" || k->tag == "tfoot") { rows(k.get(), false); continue; }
                if (k->tag != "tr") continue;
                bool isHead = head;
                for (auto& c : k->kids) if (!c->text && c->tag == "th") { isHead = true; break; }
                for (auto& c : k->kids) {
                    if (c->text || c->tag != "th") continue;
                    klass(c.get(), "ux-th");
                    if (n->has("sortable")) klass(c.get(), "ux-sortable");
                }
                if (isHead) continue;
                std::string key = k->val("value");
                if (key.empty()) for (auto& c : k->kids) if (!c->text && c->tag == "td") { key = trim(text_of(c.get())); break; }
                k->drop("value");
                k->set("data-key", key);
                klass(k.get(), "ux-row");
                if (k->has("selected") && chosen.empty()) { chosen = key; klass(k.get(), "ux-sel"); }
                k->drop("selected");
            }
        };
        rows(n, false);
        value(name, false, chosen);
        if (n->has("data-rows")) {
            std::string r = ux_name(n->val("data-rows"));
            n->set("data-rows", r);
            value(r, false, "");
            bool body = false;
            for (auto& k : n->kids) if (!k->text && k->tag == "tbody") body = true;
            if (!body) { auto b = std::make_unique<Node>(); b->tag = "tbody"; b->parent = n; b->line = n->line; n->kids.push_back(std::move(b)); }
        }
        if (n->has("sortable")) { n->drop("sortable"); klass(n, "ux-sorts"); }
        if (n->has("resizable")) { n->drop("resizable"); klass(n, "ux-resizes"); }
        klass(n, "ux-table");
        n->set("data-table", name);
        n->drop("name");
    }

    // <select size=N> (N > 1) / <select multiple> = a LIST: a scrolling box of rows (div.ux-list,
    // div.ux-opt), N rows high; its value is the chosen option's value (none: ""), with
    // multiple the chosen values joined by | in the list's order. <optgroup label> = a header row
    void list(Node* n, const std::string& name, std::string& out) {
        bool multi = n->has("multiple");
        int rows = std::max(2, std::atoi(n->val("size", multi ? "4" : "2").c_str()));
        std::string chosen;
        std::string body;
        std::function<void(Node*)> opts = [&](Node* p) {
            for (auto& k : p->kids) {
                if (k->text) continue;
                if (k->tag == "optgroup") { body += "<div class=\"ux-optgroup\">" + esc_text(k->val("label")) + "</div>"; opts(k.get()); continue; }
                if (k->tag != "option") continue;
                std::string v = k->has("value") ? k->val("value") : trim(text_of(k.get()));
                bool sel = k->has("selected") && (multi || chosen.empty());
                if (sel) chosen += (chosen.empty() ? "" : "|") + v;
                std::string cls = "ux-opt";
                if (sel) cls += " ux-sel";
                if (k->has("disabled")) cls += " ux-disabled";
                body += "<div class=\"" + cls + "\" data-opt=\"" + esc_attr(v) + "\"" + std::string(k->has("disabled") ? " disabled=\"disabled\"" : "") + ">";
                children(k.get(), body);
                body += "</div>";
            }
        };
        opts(n);
        value(name, false, chosen);
        n->drop("multiple"); n->drop("size"); n->drop("name");
        n->tag = "div";
        klass(n, multi ? "ux-list ux-multi" : "ux-list");
        n->set("data-list", name);
        char hb[32]; std::snprintf(hb, sizeof hb, "%.1f", rows * 1.3 + 0.3);
        n->set("style", std::string("height: ") + hb + "em; " + n->val("style"));
        out += "<div" + attrs_out(n) + ">" + body + "</div>";
    }

    void details(Node* n, std::string& out) {
        std::string v = "uxD" + std::to_string(++serial);
        value(v, true, n->has("open") ? "-1" : "0");
        n->drop("open");
        klass(n, "ux-details");
        n->tag = "div";
        out += "<div" + attrs_out(n) + ">";
        Node* summary = nullptr;
        for (auto& k : n->kids) if (!k->text && k->tag == "summary") { summary = k.get(); break; }
        out += "<div class=\"ux-summary\" data-class-open=\"" + v + "\" data-event-click=\"" + v + " = !" + v + "\">";
        out += "<span class=\"ux-twisty\" data-if=\"!" + v + "\">\xE2\x96\xBA </span><span class=\"ux-twisty\" data-if=\"" + v + "\">\xE2\x96\xBC </span>";
        if (summary) children(summary, out); else out += "DETAILS";
        out += "</div><div class=\"ux-details-body\" data-if=\"" + v + "\">";
        for (auto& k : n->kids) if (k.get() != summary) node(k.get(), out, n);
        out += "</div></div>";
    }

    void tabs(Node* n, std::string name, std::string& out) {
        if (name.empty()) name = "uxT" + std::to_string(++serial);
        std::vector<Node*> tabs;
        for (auto& k : n->kids) if (!k->text && k->tag == "tab") tabs.push_back(k.get());
        std::string first, chosen;
        for (auto* tb : tabs) {
            std::string v = tb->has("value") ? tb->val("value") : tb->val("label");
            if (first.empty()) first = v;
            if (tb->has("selected") || tb->has("checked")) chosen = v;
        }
        std::string v0 = chosen.empty() ? first : chosen;
        value(name, is_number(v0), v0);
        n->drop("name");
        klass(n, "ux-tabs");
        n->tag = "div";
        out += "<div" + attrs_out(n) + "><div class=\"ux-tabbar\">";
        for (auto* tb : tabs) {
            std::string v = tb->has("value") ? tb->val("value") : tb->val("label");
            out += "<div class=\"ux-tab\" data-class-active=\"" + esc_attr(name + " == " + lit(v)) + "\" data-event-click=\"" + esc_attr(name + " = " + lit(v)) + "\">" + esc_text(tb->val("label", v)) + "</div>";
        }
        out += "</div>";
        for (auto* tb : tabs) {
            std::string v = tb->has("value") ? tb->val("value") : tb->val("label");
            tb->drop("label"); tb->drop("value"); tb->drop("selected"); tb->drop("checked");
            klass(tb, "ux-tabpanel");
            tb->tag = "div";
            tb->set("data-if", name + " == " + lit(v));
            out += "<div" + attrs_out(tb) + ">";
            children(tb, out);
            out += "</div>";
        }
        out += "</div>";
    }

    void node(Node* k, std::string& out, Node* parent) {
        if (k->text) {
            bool ws = trim(k->data).empty();
            bool siblings = false;
            for (auto& s : parent->kids) if (!s->text) { siblings = true; break; }
            if (!ws && siblings && parent->tag != "#root") out += "<span>" + text(k, k->data) + "</span>";
            else out += text(k, k->data);
            return;
        }
        element(k, out);
    }
    void children(Node* n, std::string& out) { for (auto& k : n->kids) node(k.get(), out, n); }

    std::string run(const std::string& html) {
        Parser p(html, &report);
        auto root = p.parse();
        // the custom properties first: every sheet and style attribute uses them
        css.collect(ux_default_sheet());
        for (auto& kv : css.vars) { std::string hv; if (host_lookup(1, kv.first.substr(2), hv)) kv.second = hv; }
        std::function<void(Node*)> pre = [&](Node* n) {
            if (n->tag == "style") css.collect(n->data);
            for (auto& k : n->kids) pre(k.get());
        };
        pre(root.get());
        // where the body is (a fragment is all body)
        std::function<Node*(Node*)> find = [&](Node* n) -> Node* {
            if (n->tag == "body") return n;
            for (auto& k : n->kids) if (!k->text) { if (Node* b = find(k.get())) return b; }
            return nullptr;
        };
        std::function<Node*(Node*)> findh = [&](Node* n) -> Node* {
            if (n->tag == "head") return n;
            for (auto& k : n->kids) if (!k->text && k->tag != "body") { if (Node* b = findh(k.get())) return b; }
            return nullptr;
        };
        Node* h = findh(root.get());
        if (h) head(h);
        Node* body = find(root.get());
        // enable-if on a container (a row, a fieldset, a label) reaches every control
        // inside it: RmlUi disables only the element that carries the attribute
        std::function<void(Node*, const std::string&)> enables = [&](Node* n, const std::string& anc) {
            if (n->text) return;
            std::string own = n->val("enable-if"), all = anc;
            if (!own.empty()) all = anc.empty() ? own : "(" + anc + ") AND (" + own + ")";
            if (!anc.empty()) n->set("enable-if", all);
            for (auto& k : n->kids) enables(k.get(), all);
        };
        enables(root.get(), "");
        std::string content;
        if (body) children(body, content);
        else for (auto& k : root->kids) if (k->tag != "head" && k->tag != "html") node(k.get(), content, root.get()); else if (k->tag == "html") { for (auto& c : k->kids) if (c->tag != "head") node(c.get(), content, k.get()); }
        std::string body_attrs = body ? attrs_out(body) : "";
        std::string init_s;
        for (auto& e : init) init_s += (init_s.empty() ? "" : ";") + e;
        std::string r = "<rml>\n<head>\n";
        if (!head_title.empty()) r += "<title>" + esc_text(head_title) + "</title>\n";
        css.where = "the default sheet";
        r += "<style>\n" + css.sheet(ux_default_sheet()) + "</style>\n";
        if (!styles.empty()) r += "<style>\n" + styles + "</style>\n";
        if (wrapped) r += "<style>body { background-color: transparent; }</style>\n"; // (UX_run%: the program's screen shows round the dialog)
        r += "</head>\n<body data-model=\"ux\"" + body_attrs;
        if (!init_s.empty()) r += " ux-init=\"" + esc_attr(init_s) + "\"";
        std::string host_s;
        for (auto& e : hosts) host_s += (host_s.empty() ? "" : ";") + e;
        if (!host_s.empty()) r += " ux-host=\"" + esc_attr(host_s) + "\"";
        r += ">\n" + content + "\n</body>\n</rml>\n";
        return r;
    }
};

static std::string last_report;

bool run_wrap = false; // uxr_run_wrap: the next loads wrap their form in a modal window (UX_run%)
std::string convert_html(const std::string& html, const std::string& base_dir) {
    Converter c;
    c.base_dir = base_dir;
    std::string r = c.run(html);
    last_report.clear();
    for (auto& l : c.report) last_report += l + "\n";
    return r;
}

} // namespace ux

using namespace ux;

extern "C" {

const char* uxr_convert(const char* html, const char* base_dir) {
    return ret(convert_html(html ? html : "", base_dir ? base_dir : ""));
}
const char* uxr_convert_report(void) { return ret(last_report); }
void uxr_run_wrap(int32_t on) { run_wrap = on != 0; }
const char* uxr_expr(const char* basic) {
    std::string err, r = translate_expr(basic ? basic : "", err);
    return ret(err.empty() ? r : "ERROR: " + err);
}
const char* uxr_statements(const char* basic) {
    std::string err, r = translate_statements(basic ? basic : "", err);
    return ret(err.empty() ? r : "ERROR: " + err);
}

} // extern "C"
