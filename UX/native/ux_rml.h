// ux_rml.h - the C side of QB64_GJ_LIB/UX, as QB64-PE's DECLARE LIBRARY "ux_rml" sees it.
// Prototypes only: the code (RmlUi + ux_rml.cpp) is in libux_rml.a, built by build.sh.
// Strings in are NUL-terminated (the BASIC side appends CHR$(0)); strings out are valid
// until the next call that returns a string. Pointers are intptr_t (_OFFSET).
#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// library
int32_t uxr_init(void);                         // 1 = ready (safe to call again)
void uxr_shutdown(void);
const char* uxr_version(void);
void uxr_set_time(double seconds);              // < 0 = the real clock (default); else a fixed time (tests)
const char* uxr_log(void);                      // the oldest unread log line, "" when none
const char* uxr_last_error(void);

// forms
int32_t uxr_form_new(int32_t w, int32_t h);     // a form id (1 ..), 0 = failed
void uxr_form_free(int32_t id);
void uxr_form_size(int32_t id, int32_t w, int32_t h);
int32_t uxr_form_load_rml(int32_t id, const char* rml, const char* base_url); // 1 = loaded
int32_t uxr_form_load_html(int32_t id, const char* html, const char* base_dir); // converted first (see uxr_convert)
int32_t uxr_form_load_file(int32_t id, const char* path);  // .rml as is, anything else as HTML
int32_t uxr_form_render(int32_t id, intptr_t dst, int32_t dw, int32_t dh, int32_t force); // 1 = pixels changed
int32_t uxr_form_dirty(int32_t id, int32_t what); // the part those were: 0 x, 1 y, 2 w, 3 h
int32_t uxr_form_pending(int32_t id, int32_t n, int32_t what); // the boxes changed since the clear (n -1: how many)
void uxr_form_pending_clear(int32_t id);
void uxr_form_update(int32_t id);
// element_id: an id, else a CSS selector (the first match), "" = the document
int32_t uxr_form_box(int32_t id, const char* element_id, int32_t what); // 0 x 1 y 2 w 3 h of an element (border box), 4 visible (1 / 0), -1 = none
int32_t uxr_form_drop(int32_t id, int32_t what);                          // the open dropdown's list: 0 x 1 y 2 w 3 h, -1 = none open
void uxr_form_drop_close(int32_t id);                                    // close it, nothing picked
const char* uxr_form_rml(int32_t id, const char* element_id);         // an element's content as RML ("" = none)
const char* uxr_form_attr(int32_t id, const char* element_id, const char* attr); // an element's attribute ("" = none)

// input (mods: 1 ctrl, 2 shift, 4 alt, 8 meta)
void uxr_form_mouse(int32_t id, int32_t x, int32_t y, int32_t buttons, int32_t mods); // buttons: 1 left 2 right 4 middle
void uxr_form_wheel(int32_t id, float dy, int32_t mods);
int32_t uxr_form_wheel_took(int32_t id, float dy, int32_t mods); // 1 = a value control took it (else the form scrolled)
void uxr_form_mouse_leave(int32_t id);
int32_t uxr_form_keyhit(int32_t id, int32_t k, int32_t mods); // a QB64 _KEYHIT value; 1 = a form field has the keyboard
int32_t uxr_form_hovering(int32_t id);          // 1 = the mouse is over an element of the form
int32_t uxr_form_focused(int32_t id);           // 1 = a form element has keyboard focus
int32_t uxr_form_typing(int32_t id);            // 1 = a text field has it (text, number, password, search ... / textarea)
int32_t uxr_form_fields(int32_t id);            // how many controls with a value the form shows (boxes, sliders, checkboxes, lists), off ones not counted
void    uxr_form_blur(int32_t id);              // the focused element lets go of the keyboard (a change it held is reported)
void    uxr_form_select_text(int32_t id);       // all the text of the focused field is selected
int32_t uxr_form_focus(int32_t id, const char* eid); // the element (an id, else a CSS selector) takes the keyboard: 1 = it has it
int32_t uxr_form_html(int32_t id, const char* eid, const char* html); // what is inside an element, new: 1 = done, 0 = no such element
int32_t uxr_form_scroll(int32_t id, const char* eid, int32_t to); // how far it is scrolled down (to >= 0: put it there first); "" = the form itself
int32_t uxr_form_reveal(int32_t id, const char* eid); // its scroller moved just enough to show it: 1 = found
const char* uxr_form_focused_name(int32_t id); // the focused element's name (else data-list / id); "" = none
// the inspector: elements numbered depth-first from 1
const char* uxr_form_tree(int32_t id);          // "n\tdepth\ttag#id.class[name=]\tx\ty\tw\th\tvisible\n" each element
int32_t uxr_form_el_at(int32_t id, int32_t x, int32_t y); // the element under a form point (0 = none)
const char* uxr_form_el_props(int32_t id, int32_t n, int32_t every); // "name\tvalue\tL|C|D\n" A-Z (every = 0: not the defaults)
int32_t uxr_form_el_set(int32_t id, int32_t n, const char* name, const char* value); // a property live ("" = remove); 1 = taken
const char* uxr_form_el_rml(int32_t id, int32_t n); // its inner RML
const char* uxr_cursor(void);                   // the cursor RmlUi asks for ("" = default)
void uxr_clipboard_in(const char* text);        // the host's clipboard, before a paste
const char* uxr_clipboard_out(void);            // text a copy / cut left ("" = none); reading clears it

// host requests: fonts and images UX cannot make itself
int32_t uxr_requests(void);                     // how many are waiting
int32_t uxr_request_kind(int32_t i);            // 1 font, 2 image
const char* uxr_request_name(int32_t i);        // font family / image source
const char* uxr_request_file(int32_t i);        // a font's @font-face file ("" = none)
int32_t uxr_request_size(int32_t i);            // font px
int32_t uxr_request_weight(int32_t i);          // 400 normal, 700 bold
int32_t uxr_request_style(int32_t i);           // 0 normal, 1 italic
void uxr_requests_clear(void);

// a font as a glyph atlas the BASIC side rendered (32-bit image: white glyphs, coverage in red)
// glyphs: n records of 14 bytes: codepoint (LONG), x, y, w, h, advance (INTEGER)
void uxr_font_add(const char* family, int32_t style, int32_t weight, int32_t size,
                  intptr_t atlas, int32_t aw, int32_t ah, const char* glyphs, int32_t n,
                  int32_t ascent, int32_t descent, int32_t line_spacing, int32_t x_height,
                  int32_t underline_pos, int32_t underline_thick);
int32_t uxr_fonts(void);                        // faces loaded
void uxr_set_scale(float s);           // every form's scale: lengths written in px grow s times (1 = as written)
float uxr_scale(void);
// an image for a source UX asked for (32-bit QB64 image memory, straight alpha)
void uxr_image_add(const char* name, intptr_t pixels, int32_t w, int32_t h);
void uxr_canvas_set(const char* name, intptr_t pixels, int32_t w, int32_t h); // a CANVAS's picture (0xAARRGGBB)

// HTML -> RML (the last conversion's report: one line per thing outside the subset)
const char* uxr_convert(const char* html, const char* base_dir);
const char* uxr_convert_report(void);
const char* uxr_expr(const char* basic);                // a BASIC expression in RmlUi's form ("ERROR: ..." when wrong)
const char* uxr_statements(const char* basic);          // "A = 1: B = 2" -> "A = 1; B = 2"

// ux-check (ux_check.cpp): what UX does not support in an HTML form, "line N: ..." lines
// ("" = nothing; RmlUi's own property parser decides, so uxr_init first), and --fix's rewrites
const char* uxr_check(const char* html, const char* base_dir);
const char* uxr_check_fix(const char* html);

// a form declared in a QB64 source (ux_source.cpp): a sidecar NAME.html, the '$UX:FORM block,
// or the '$UX:INPUT lines as a default form - as HTML ("" = none: uxr_last_error says why)
const char* uxr_source_form(const char* path);
const char* uxr_source_text_form(const char* text, const char* title); // no sidecar lookup
const char* uxr_source_report(void);                    // the '$UX: lines it did not understand

// values: the form's data model "ux" - names from its bindings, case-insensitive
int32_t uxr_values(int32_t id);                         // how many
const char* uxr_value_name(int32_t id, int32_t i);      // 1 .. uxr_values, as the form writes it
int32_t uxr_value_type(int32_t id, const char* name);   // 0 none, 1 number, 2 text
double uxr_value_num(int32_t id, const char* name);     // text is read like VAL
const char* uxr_value_str(int32_t id, const char* name); // a number like STR$, no leading space
void uxr_value_set_num(int32_t id, const char* name, double v);
void uxr_value_set_str(int32_t id, const char* name, const char* s);
void uxr_value_set_default(int32_t id, const char* name, const char* s);
void uxr_form_reset(int32_t id);                        // the form's first values come back
const char* uxr_value_changed(int32_t id);              // the next name the form changed, "" = none (reading takes it)
int32_t uxr_value_host(int32_t id, const char* name);   // 0 the form's, 1 a host variable, 2 bound to host-value=
const char* uxr_value_host_name(int32_t id, const char* name); // its host-value name

// the host (ux_host.cpp): names a load met and could not resolve - 1 VAR (var(--NAME), a --ux-*
// the host may override, an expression name) 2 COLOR. Answer each, then load again; answers
// are kept until forgotten ("" = all, after the host's theme changed)
int32_t uxr_form_prepare(int32_t id, const char* path, const char* html, const char* base_dir); // a dry run: how many asks
int32_t uxr_host_asks(void);
int32_t uxr_host_ask_kind(int32_t i);                   // 1 .. uxr_host_asks
const char* uxr_host_ask_name(int32_t i);
void uxr_host_answer(int32_t kind, const char* name, const char* value, int32_t found); // a colour as #RRGGBBAA
void uxr_host_asks_clear(void);
void uxr_host_forget(const char* name);
void uxr_host_look(int32_t n);

// events: 1 CHANGE (committed) 2 INPUT (live) 3 CLICK 4 SUBMIT 5 CANCEL 6 FOCUS 7 OPEN 8 CLOSE
//         9 CANVAS 10 ACTION (any other action=; value = the action) 11 RESET
//         12 STATUS (the hovered status= text) 13 SOUND (a sound= clicked) - for the host
//         18 HOVER 19 ORDER (a reorder= item dragged: "from to")
int32_t uxr_events(int32_t id);                         // how many are waiting
int32_t uxr_event_next(int32_t id);                     // take the next: its kind, 0 = none
const char* uxr_event_target(int32_t id);               // the taken event's target (upper-case)
const char* uxr_event_value(int32_t id);
int32_t uxr_event_x(int32_t id);
int32_t uxr_event_y(int32_t id);
int32_t uxr_event_button(int32_t id);                   // 1 left 2 right 3 middle
const char* uxr_event_label(int32_t id);                // ASK: the control's label
const char* uxr_event_detail(int32_t id);               // BROWSE: "OPEN" / "SAVE" / "FOLDER", LF, the patterns ("*.png|*.jpg"); KEYNAME: "code mods"; ASK: "min max"
void uxr_form_value_keys(int32_t id, int32_t on);       // wheel steps, middle-click resets, double-click asks
void uxr_form_menu(int32_t id, const char* name, int32_t x, int32_t y); // open the popup menu <menu id=name> at x, y ("": close it)
int32_t uxr_form_window(int32_t id, const char* name, int32_t show); // a window <dialog> / <panel>: 1 show, 0 hide, -1 ask -> 1 shown / 0 hidden / -1 none
void uxr_run_wrap(int32_t on); // the next loads: the first <form> wrapped as a modal window (UX_run%)
void uxr_form_canvas_view(int32_t id, const char* name, float zoom); // a CANVAS's zoom (0 = fit the box)
void uxr_form_canvas_split(int32_t id, const char* name, float at); // its before | after line (share of the width, < 0 = none)
void uxr_form_browser(int32_t id, const char* name, const char* what, const char* value); // a BROWSER: PATH / VIEW / SORT / FILTER / THUMB / HIDDEN / REFRESH
void uxr_browser_place(const char* label, const char* path); // a place for BROWSERs (label "": none)
void uxr_form_answer(int32_t id, const char* v);        // the answer to the last ASK
const char* uxr_form_random_values(int32_t id, double amount, int32_t seed); // RANDOMIZE: NAME=value lines (amount 0..1)
const char* uxr_form_choices(int32_t id, const char* name); // a select's / radio group's values, one a line ("" = neither)
int32_t uxr_form_result(int32_t id);                    // 0 open, 1 submitted, 2 cancelled, 3 closed

#ifdef __cplusplus
}
#endif
