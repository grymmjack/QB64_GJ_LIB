// ux_color.cpp - CSS values as RmlUi takes them: colours, and px as dp (the scale). RmlUi knows 18 colour names and reads rgba()'s
// alpha as 0 .. 255; CSS has 148 names and an alpha of 0 .. 1 (or %), so both are written out
// as #RRGGBB[AA] before RmlUi sees them. Used by the converter and by ux-check.
#include "ux_rml_internal.h"
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <map>

namespace ux {

// a CSS colour name RmlUi lacks (lower case) -> "#rrggbb", "" = not one
std::string css_color_name(const std::string& w) {
    static const std::map<std::string, const char*> names = {
        {"aliceblue", "#f0f8ff"}, {"antiquewhite", "#faebd7"}, {"aquamarine", "#7fffd4"}, {"azure", "#f0ffff"},
        {"beige", "#f5f5dc"}, {"bisque", "#ffe4c4"}, {"blanchedalmond", "#ffebcd"}, {"blueviolet", "#8a2be2"},
        {"brown", "#a52a2a"}, {"burlywood", "#deb887"}, {"cadetblue", "#5f9ea0"}, {"chartreuse", "#7fff00"},
        {"chocolate", "#d2691e"}, {"coral", "#ff7f50"}, {"cornflowerblue", "#6495ed"}, {"cornsilk", "#fff8dc"},
        {"crimson", "#dc143c"}, {"cyan", "#00ffff"}, {"darkblue", "#00008b"}, {"darkcyan", "#008b8b"},
        {"darkgoldenrod", "#b8860b"}, {"darkgray", "#a9a9a9"}, {"darkgreen", "#006400"}, {"darkgrey", "#a9a9a9"},
        {"darkkhaki", "#bdb76b"}, {"darkmagenta", "#8b008b"}, {"darkolivegreen", "#556b2f"},
        {"darkorange", "#ff8c00"}, {"darkorchid", "#9932cc"}, {"darkred", "#8b0000"}, {"darksalmon", "#e9967a"},
        {"darkseagreen", "#8fbc8f"}, {"darkslateblue", "#483d8b"}, {"darkslategray", "#2f4f4f"},
        {"darkslategrey", "#2f4f4f"}, {"darkturquoise", "#00ced1"}, {"darkviolet", "#9400d3"},
        {"deeppink", "#ff1493"}, {"deepskyblue", "#00bfff"}, {"dimgray", "#696969"}, {"dimgrey", "#696969"},
        {"dodgerblue", "#1e90ff"}, {"firebrick", "#b22222"}, {"floralwhite", "#fffaf0"}, {"forestgreen", "#228b22"},
        {"gainsboro", "#dcdcdc"}, {"ghostwhite", "#f8f8ff"}, {"gold", "#ffd700"}, {"goldenrod", "#daa520"},
        {"greenyellow", "#adff2f"}, {"honeydew", "#f0fff0"}, {"hotpink", "#ff69b4"}, {"indianred", "#cd5c5c"},
        {"indigo", "#4b0082"}, {"ivory", "#fffff0"}, {"khaki", "#f0e68c"}, {"lavender", "#e6e6fa"},
        {"lavenderblush", "#fff0f5"}, {"lawngreen", "#7cfc00"}, {"lemonchiffon", "#fffacd"}, {"lightblue", "#add8e6"},
        {"lightcoral", "#f08080"}, {"lightcyan", "#e0ffff"}, {"lightgoldenrodyellow", "#fafad2"},
        {"lightgray", "#d3d3d3"}, {"lightgreen", "#90ee90"}, {"lightgrey", "#d3d3d3"}, {"lightpink", "#ffb6c1"},
        {"lightsalmon", "#ffa07a"}, {"lightseagreen", "#20b2aa"}, {"lightskyblue", "#87cefa"},
        {"lightslategray", "#778899"}, {"lightslategrey", "#778899"}, {"lightsteelblue", "#b0c4de"},
        {"lightyellow", "#ffffe0"}, {"limegreen", "#32cd32"}, {"linen", "#faf0e6"}, {"magenta", "#ff00ff"},
        {"mediumaquamarine", "#66cdaa"}, {"mediumblue", "#0000cd"}, {"mediumorchid", "#ba55d3"},
        {"mediumpurple", "#9370db"}, {"mediumseagreen", "#3cb371"}, {"mediumslateblue", "#7b68ee"},
        {"mediumspringgreen", "#00fa9a"}, {"mediumturquoise", "#48d1cc"}, {"mediumvioletred", "#c71585"},
        {"midnightblue", "#191970"}, {"mintcream", "#f5fffa"}, {"mistyrose", "#ffe4e1"}, {"moccasin", "#ffe4b5"},
        {"navajowhite", "#ffdead"}, {"oldlace", "#fdf5e6"}, {"olivedrab", "#6b8e23"}, {"orangered", "#ff4500"},
        {"orchid", "#da70d6"}, {"palegoldenrod", "#eee8aa"}, {"palegreen", "#98fb98"}, {"paleturquoise", "#afeeee"},
        {"palevioletred", "#db7093"}, {"papayawhip", "#ffefd5"}, {"peachpuff", "#ffdab9"}, {"peru", "#cd853f"},
        {"pink", "#ffc0cb"}, {"plum", "#dda0dd"}, {"powderblue", "#b0e0e6"}, {"rebeccapurple", "#663399"},
        {"rosybrown", "#bc8f8f"}, {"royalblue", "#4169e1"}, {"saddlebrown", "#8b4513"}, {"salmon", "#fa8072"},
        {"sandybrown", "#f4a460"}, {"seagreen", "#2e8b57"}, {"seashell", "#fff5ee"}, {"sienna", "#a0522d"},
        {"skyblue", "#87ceeb"}, {"slateblue", "#6a5acd"}, {"slategray", "#708090"}, {"slategrey", "#708090"},
        {"snow", "#fffafa"}, {"springgreen", "#00ff7f"}, {"steelblue", "#4682b4"}, {"tan", "#d2b48c"},
        {"thistle", "#d8bfd8"}, {"tomato", "#ff6347"}, {"turquoise", "#40e0d0"}, {"violet", "#ee82ee"},
        {"wheat", "#f5deb3"}, {"whitesmoke", "#f5f5f5"}, {"yellowgreen", "#9acd32"},
    };
    auto it = names.find(w);
    return it == names.end() ? "" : it->second;
}

// rgb() / rgba() in a value, old and new syntax (commas, or spaces and a /), as #rrggbb[aa].
// An alpha above 1 without a % is RmlUi's own 0 .. 255. Anything it cannot read stays as it is.
std::string css_color_functions(const std::string& v) {
    std::string out; size_t i = 0;
    while (i < v.size()) {
        size_t p = v.find("rgb", i);
        if (p == std::string::npos) break;
        size_t o = p + 3; if (o < v.size() && v[o] == 'a') o++;
        size_t e = v.find(')', o);
        bool word = p > 0 && (std::isalnum((unsigned char)v[p - 1]) || v[p - 1] == '-' || v[p - 1] == '_');
        if (word || o >= v.size() || v[o] != '(' || e == std::string::npos) { out += v.substr(i, p + 3 - i); i = p + 3; continue; }
        std::string in = v.substr(o + 1, e - o - 1); for (char& c : in) if (c == ',' || c == '/') c = ' ';
        double n[4] = {0, 0, 0, 1}; int k = 0; bool ok = true;
        for (const char* s = in.c_str(); ok;) {
            while (*s == ' ' || *s == '\t' || *s == '\n' || *s == '\r') s++;
            if (!*s) break;
            char* end; double x = std::strtod(s, &end);
            if (end == s || k > 3) { ok = false; break; }
            bool pc = *end == '%'; if (pc) end++;
            if (*end && *end != ' ' && *end != '\t' && *end != '\n' && *end != '\r') { ok = false; break; }
            if (k < 3) n[k] = pc ? x * 2.55 : x;
            else n[k] = pc ? x / 100 : x > 1 ? x / 255 : x;
            k++; s = end;
        }
        out += v.substr(i, p - i);
        if (!ok || k < 3) out += v.substr(p, e + 1 - p);
        else {
            auto b = [](double x) { return (int)std::lround(x < 0 ? 0 : x > 255 ? 255 : x); };
            char t[16]; std::snprintf(t, sizeof t, "#%02x%02x%02x", b(n[0]), b(n[1]), b(n[2])); out += t;
            if (k == 4) { std::snprintf(t, sizeof t, "%02x", b(n[3] * 255)); out += t; }
        }
        i = e + 1;
    }
    return out + v.substr(i);
}

// a property RmlUi reads and this renderer cannot draw (it needs RmlUi's layers / shaders, which
// a software renderer does not have): what to use instead, "" = it is drawn
const char* css_not_drawn(const std::string& p, const std::string& v) {
    if (p == "box-shadow") return "a border, or a second box behind it";
    if (p == "filter" || p == "backdrop-filter" || p == "mask-image") return "opacity, or draw it in a <canvas>";
    if (p == "font-effect") return "draw the text in a <canvas>";
    if (p == "decorator" && (v.find("linear-gradient") != std::string::npos || v.find("radial-gradient") != std::string::npos ||
                             v.find("conic-gradient") != std::string::npos || v.find("shader") != std::string::npos))
        return "decorator: horizontal-gradient(#f00 #00f) or vertical-gradient(...)";
    return "";
}

// "12px" -> "12dp" (also "{A * 10}px", a bound size): a form's lengths are in dp, which RmlUi
// multiplies by the scale (uxr_set_scale) - at 1 they are the same. url(...) and quoted text
// are left as they are.
std::string css_px_to_dp(const std::string& v) {
    std::string out; out.reserve(v.size());
    char quote = 0; int url = 0;
    for (size_t i = 0; i < v.size(); i++) {
        char c = v[i];
        if (quote) { out += c; if (c == quote) quote = 0; continue; }
        if (c == '"' || c == '\'') { quote = c; out += c; continue; }
        if (url) { out += c; if (c == '(') url++; else if (c == ')') url--; continue; }
        if ((c == 'u' || c == 'U') && i + 3 < v.size() && (v.compare(i, 4, "url(") == 0 || v.compare(i, 4, "URL(") == 0)) { out += v.substr(i, 4); i += 3; url = 1; continue; }
        if ((c == 'p' || c == 'P') && i + 1 < v.size() && (v[i + 1] == 'x' || v[i + 1] == 'X') && i > 0 &&
            (std::isdigit((unsigned char)v[i - 1]) || v[i - 1] == '.' || v[i - 1] == '}') &&
            (i + 2 >= v.size() || !(std::isalnum((unsigned char)v[i + 2]) || v[i + 2] == '-' || v[i + 2] == '_'))) {
            out += "dp"; i++; continue;
        }
        out += c;
    }
    return out;
}

} // namespace ux
