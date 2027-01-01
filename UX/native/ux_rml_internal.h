// ux_rml_internal.h - shared between the parts of the C++ side (not for QB64)
#pragma once
#include <RmlUi/Core.h>
#include <string>
#include <vector>

namespace ux {
struct Request { int kind; std::string name, file; int size, weight, style; };
extern std::vector<Request> requests;
void request(int kind, const std::string& name, const std::string& file, int size, int weight, int style);
void log(const std::string& s);
const char* ret(const std::string& s);
extern std::string last_error;
extern bool in_update;                              // inside Context::Update (uxr_form_update)
Rml::Context* form_context(int id);

// conversion (ux_convert.cpp), the default sheet (ux_sheet.cpp)
std::string ux_name(const std::string& basic_name);  // a BASIC name -> an RmlUi variable name
std::string ux_outer_name(const std::string& n);     // and back: what the program sees (SIZE, not SIZE_)
std::string convert_html(const std::string& html, const std::string& base_dir);
const char* ux_default_sheet();
// CSS colours (ux_color.cpp)
std::string css_color_name(const std::string& w);      // a name RmlUi lacks -> #rrggbb, "" = not one
std::string css_color_functions(const std::string& v); // rgb() / rgba() -> #rrggbb[aa]
const char* css_not_drawn(const std::string& prop, const std::string& value); // what to use instead, "" = it is drawn
std::string css_px_to_dp(const std::string& v);        // 12px -> 12dp: lengths grow with the scale
extern float ui_scale;                                 // uxr_set_scale: 1 = as written, 1.5, 2 ...

// the value store + data model (ux_model.cpp)
void ux_register_functions();                       // transform / event functions, once
void ux_model_build(int id, Rml::Context* ctx, const char* rml); // before a document loads
void ux_model_asks(int id, const char* rml);       // before a load: what the host is asked
void ux_model_sync(int id);                         // push values the program set
void ux_model_free(int id);

// what a slider shows in its track (ux_slider.cpp)
struct SliderState { double lo, hi, value, dflt, every, ticks_from; int fill; bool every_set, has_mark, on_default; }; // fill: 0 none, 1 from the low end, 2 from the default
bool ux_slider_state(Rml::Element* slider, SliderState& s); // (ux_events.cpp) FALSE: not a slider, no range
void ux_slider_register();                          // after Rml::Initialise
void ux_slider_free();                              // after Rml::Shutdown
int form_id(Rml::Context* ctx);                     // (ux_rml.cpp) the form a context is, 0 = none

// events (ux_events.cpp)
void ux_events_attach(int id, Rml::ElementDocument* doc); // after a document loads
void ux_events_detach(int id);                            // before it closes
void ux_events_mouse_up(int id);                          // the left button let go
void ux_events_hover(int id, Rml::Element* hover, float x, float y, int buttons); // the mouse moved (nullptr: it left)
bool ux_events_wheel(int id, Rml::Element* hover, float dy, int mods); // the value keys' wheel: TRUE = taken
void ux_events_menu(int id, const std::string& name, float x, float y); // open a popup menu ("" closes it)
bool ux_events_keybind(int id, Rml::Element* focus, int k, int mods, bool down); // a KEYBIND has the keyboard: TRUE = taken
bool ux_events_escape(int id); // Esc: an open menu / the modal window on top closes - TRUE = taken
void ux_events_tick(int id);                              // each frame, before the context updates (a held SPINNER button)
void ux_events_free(int id);
bool ux_canvas_size(const std::string& name, int& w, int& h); // a CANVAS's picture (ux_rml.cpp): FALSE = none yet
} // namespace ux
