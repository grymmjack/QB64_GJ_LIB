// ux_host.cpp - names the library does not know, answered by the program's host.
//
// C++ cannot call BASIC, so a load asks instead: whatever the conversion or the value
// store meets and cannot resolve is listed (uxr_host_asks), the BASIC side asks its host
// functions (UX_host_var$ / UX_host_color~&), hands the answers back (uxr_host_answer)
// and loads once more. Answers - found or not - are kept, so a name is asked once until
// the host says it changed (uxr_host_forget).
//   kind 1 VAR    a var(--NAME) the form's CSS does not define, a --ux-* the host may
//                 override, a name in an expression no control or ux-init gives a value
//   kind 2 COLOR  a colour name RmlUi does not know (color, background-color, border ...)
#include "ux_rml_internal.h"
#include "ux_rml.h"
#include <cctype>
#include <map>

namespace ux {

struct Answer { bool found = false; std::string value; };
static std::map<std::string, Answer> cache;          // "<kind>/<look>:<lower name>"
struct Ask { int kind; std::string name; };
static std::vector<Ask> asks;

static int look = 0;                                   // whose answers count now (uxr_host_look)

static std::string ckey(int kind, const std::string& name, int lk = look) {
    std::string k = std::to_string(kind) + "/" + std::to_string(lk) + ":";
    for (char c : name) k += (char)std::tolower((unsigned char)c);
    return k;
}

bool host_lookup(int kind, const std::string& name, std::string& out) {
    if (name.empty()) return false;
    std::string k = ckey(kind, name);
    auto it = cache.find(k);
    if (it != cache.end()) { if (it->second.found) out = it->second.value; return it->second.found; }
    for (auto& a : asks) if (ckey(a.kind, a.name) == k) return false;
    asks.push_back({kind, name});
    return false;
}

bool host_known(int kind, const std::string& name) { return cache.count(ckey(kind, name)) > 0; }

} // namespace ux

using namespace ux;

extern "C" {

int32_t uxr_host_asks(void) { return (int32_t)asks.size(); }
int32_t uxr_host_ask_kind(int32_t i) { return (i >= 1 && i <= (int32_t)asks.size()) ? asks[i - 1].kind : 0; }
const char* uxr_host_ask_name(int32_t i) { return ret((i >= 1 && i <= (int32_t)asks.size()) ? asks[i - 1].name : ""); }
void uxr_host_asks_clear(void) { asks.clear(); }

void uxr_host_answer(int32_t kind, const char* name, const char* value, int32_t found) {
    if (!name || !*name) return;
    Answer a; a.found = found != 0; a.value = value ? value : "";
    cache[ckey(kind, name)] = a;
}

// "" forgets every answer (the host's theme changed); else that name, every kind
void uxr_host_forget(const char* name) {
    std::string n = name ? name : "";
    if (n.empty()) { cache.clear(); return; }
    std::string tail = ckey(1, n).substr(ckey(1, "").size());
    for (auto it = cache.begin(); it != cache.end();)
        if (it->first.compare(it->first.find(':') + 1, std::string::npos, tail) == 0) it = cache.erase(it); else ++it;
}

// A host whose forms do not all look alike (a toolbar in other colors than a dialog) says
// which look it answers for now: the answers of each are kept apart. 0 = the usual one.
void uxr_host_look(int32_t n) { look = n; }

} // extern "C"
