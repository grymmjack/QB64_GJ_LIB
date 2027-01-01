$INCLUDEONCE
' ============================================================================
' UX.BI - forms, dialogs and windows in HTML + CSS for QB64-PE, on RmlUi
'
' Build the native library once (native/build.sh, on Windows native\build.bat
' C:\path\to\qb64pe); it writes native/ux_link.bi, which this file includes.
' Then, in a program:
'
'   at the top      UX.BI
'   at the bottom   UX.BM and UX-HOST-DEFAULT.BM (or host functions of your own)
'
' Start with README.md; every control: docs/CONTROLS.md, UX-SANDBOX.BAS.
'
' (c) 2026 grymmjack — MIT License
' ============================================================================



DECLARE LIBRARY "native/ux_rml"
    FUNCTION uxr_init& ()
    SUB uxr_shutdown ()
    FUNCTION uxr_version$ ()
    SUB uxr_set_time (BYVAL seconds AS DOUBLE)
    FUNCTION uxr_log$ ()
    FUNCTION uxr_last_error$ ()
    FUNCTION uxr_form_new& (BYVAL w AS LONG, BYVAL h AS LONG)
    SUB uxr_form_free (BYVAL id AS LONG)
    SUB uxr_form_size (BYVAL id AS LONG, BYVAL w AS LONG, BYVAL h AS LONG)
    FUNCTION uxr_form_load_rml& (BYVAL id AS LONG, rml AS STRING, base_url AS STRING)
    FUNCTION uxr_form_load_html& (BYVAL id AS LONG, html AS STRING, base_dir AS STRING)
    FUNCTION uxr_form_load_file& (BYVAL id AS LONG, path AS STRING)
    FUNCTION uxr_convert$ (html AS STRING, base_dir AS STRING)
    FUNCTION uxr_convert_report$ ()
    FUNCTION uxr_expr$ (basic AS STRING)
    FUNCTION uxr_statements$ (basic AS STRING)
    FUNCTION uxr_form_render& (BYVAL id AS LONG, BYVAL dst AS _OFFSET, BYVAL dw AS LONG, BYVAL dh AS LONG, BYVAL force AS LONG)
    FUNCTION uxr_form_dirty& (BYVAL id AS LONG, BYVAL what AS LONG)
    FUNCTION uxr_form_pending& (BYVAL id AS LONG, BYVAL n AS LONG, BYVAL what AS LONG)
    SUB uxr_form_pending_clear (BYVAL id AS LONG)
    SUB uxr_form_update (BYVAL id AS LONG)
    FUNCTION uxr_form_box& (BYVAL id AS LONG, element_id AS STRING, BYVAL what AS LONG)
    FUNCTION uxr_form_drop& (BYVAL id AS LONG, BYVAL what AS LONG)
    SUB uxr_form_drop_close (BYVAL id AS LONG)
    FUNCTION uxr_form_rml$ (BYVAL id AS LONG, element_id AS STRING)
    FUNCTION uxr_form_attr$ (BYVAL id AS LONG, element_id AS STRING, attr AS STRING)
    SUB uxr_form_mouse (BYVAL id AS LONG, BYVAL x AS LONG, BYVAL y AS LONG, BYVAL buttons AS LONG, BYVAL mods AS LONG)
    SUB uxr_form_wheel (BYVAL id AS LONG, BYVAL dy AS SINGLE, BYVAL mods AS LONG)
    FUNCTION uxr_form_wheel_took& (BYVAL id AS LONG, BYVAL dy AS SINGLE, BYVAL mods AS LONG)
    SUB uxr_form_mouse_leave (BYVAL id AS LONG)
    FUNCTION uxr_form_keyhit& (BYVAL id AS LONG, BYVAL k AS LONG, BYVAL mods AS LONG)
    FUNCTION uxr_form_hovering& (BYVAL id AS LONG)
    FUNCTION uxr_form_focused& (BYVAL id AS LONG)
    FUNCTION uxr_form_typing& (BYVAL id AS LONG)
    FUNCTION uxr_form_fields& (BYVAL id AS LONG)
    SUB uxr_form_blur (BYVAL id AS LONG)
    SUB uxr_form_select_text (BYVAL id AS LONG)
    FUNCTION uxr_form_focus& (BYVAL id AS LONG, element_id AS STRING)
    FUNCTION uxr_form_html& (BYVAL id AS LONG, element_id AS STRING, html AS STRING)
    FUNCTION uxr_form_scroll& (BYVAL id AS LONG, element_id AS STRING, BYVAL scrollTo AS LONG)
    FUNCTION uxr_form_reveal& (BYVAL id AS LONG, element_id AS STRING)
    FUNCTION uxr_form_focused_name$ (BYVAL id AS LONG)
    FUNCTION uxr_form_tree$ (BYVAL id AS LONG)
    FUNCTION uxr_form_el_at& (BYVAL id AS LONG, BYVAL x AS LONG, BYVAL y AS LONG)
    FUNCTION uxr_form_el_props$ (BYVAL id AS LONG, BYVAL n AS LONG, BYVAL every AS LONG)
    FUNCTION uxr_form_el_set& (BYVAL id AS LONG, BYVAL n AS LONG, prop_name AS STRING, prop_value AS STRING)
    FUNCTION uxr_form_el_rml$ (BYVAL id AS LONG, BYVAL n AS LONG)
    FUNCTION uxr_cursor$ ()
    SUB uxr_clipboard_in (text AS STRING)
    FUNCTION uxr_clipboard_out$ ()
    FUNCTION uxr_requests& ()
    FUNCTION uxr_request_kind& (BYVAL i AS LONG)
    FUNCTION uxr_request_name$ (BYVAL i AS LONG)
    FUNCTION uxr_request_file$ (BYVAL i AS LONG)
    FUNCTION uxr_request_size& (BYVAL i AS LONG)
    FUNCTION uxr_request_weight& (BYVAL i AS LONG)
    FUNCTION uxr_request_style& (BYVAL i AS LONG)
    SUB uxr_requests_clear ()
    SUB uxr_font_add (family AS STRING, BYVAL style AS LONG, BYVAL weight AS LONG, BYVAL size AS LONG, BYVAL atlas AS _OFFSET, BYVAL aw AS LONG, BYVAL ah AS LONG, glyphs AS STRING, BYVAL n AS LONG, BYVAL ascent AS LONG, BYVAL descent AS LONG, BYVAL line_spacing AS LONG, BYVAL x_height AS LONG, BYVAL ul_pos AS LONG, BYVAL ul_thick AS LONG)
    FUNCTION uxr_fonts& ()
    SUB uxr_set_scale (BYVAL s AS SINGLE)
    FUNCTION uxr_scale! ()
    SUB uxr_image_add (nm AS STRING, BYVAL pixels AS _OFFSET, BYVAL w AS LONG, BYVAL h AS LONG)
    SUB uxr_canvas_set (nm AS STRING, BYVAL pixels AS _OFFSET, BYVAL w AS LONG, BYVAL h AS LONG)
    FUNCTION uxr_check$ (html AS STRING, base_dir AS STRING)
    FUNCTION uxr_check_fix$ (html AS STRING)
    FUNCTION uxr_source_form$ (path AS STRING)
    FUNCTION uxr_source_text_form$ (text AS STRING, title AS STRING)
    FUNCTION uxr_source_report$ ()
    FUNCTION uxr_values& (BYVAL id AS LONG)
    FUNCTION uxr_value_name$ (BYVAL id AS LONG, BYVAL i AS LONG)
    FUNCTION uxr_value_type& (BYVAL id AS LONG, nm AS STRING)
    FUNCTION uxr_value_num# (BYVAL id AS LONG, nm AS STRING)
    FUNCTION uxr_value_str$ (BYVAL id AS LONG, nm AS STRING)
    SUB uxr_value_set_num (BYVAL id AS LONG, nm AS STRING, BYVAL v AS DOUBLE)
    SUB uxr_value_set_str (BYVAL id AS LONG, nm AS STRING, s AS STRING)
    SUB uxr_value_set_default (BYVAL id AS LONG, nm AS STRING, s AS STRING)
    FUNCTION uxr_value_changed$ (BYVAL id AS LONG)
    FUNCTION uxr_value_host& (BYVAL id AS LONG, nm AS STRING)
    FUNCTION uxr_value_host_name$ (BYVAL id AS LONG, nm AS STRING)
    FUNCTION uxr_form_prepare& (BYVAL id AS LONG, path AS STRING, html AS STRING, base_dir AS STRING)
    FUNCTION uxr_host_asks& ()
    FUNCTION uxr_host_ask_kind& (BYVAL i AS LONG)
    FUNCTION uxr_host_ask_name$ (BYVAL i AS LONG)
    SUB uxr_host_answer (BYVAL kind AS LONG, nm AS STRING, v AS STRING, BYVAL found AS LONG)
    SUB uxr_host_asks_clear ()
    SUB uxr_host_forget (nm AS STRING)
    SUB uxr_host_look (BYVAL n AS LONG)
    SUB uxr_form_reset (BYVAL id AS LONG)
    FUNCTION uxr_events& (BYVAL id AS LONG)
    FUNCTION uxr_event_next& (BYVAL id AS LONG)
    FUNCTION uxr_event_target$ (BYVAL id AS LONG)
    FUNCTION uxr_event_value$ (BYVAL id AS LONG)
    FUNCTION uxr_event_x& (BYVAL id AS LONG)
    FUNCTION uxr_event_y& (BYVAL id AS LONG)
    FUNCTION uxr_event_button& (BYVAL id AS LONG)
    FUNCTION uxr_event_label$ (BYVAL id AS LONG)
    FUNCTION uxr_event_detail$ (BYVAL id AS LONG)
    SUB uxr_form_value_keys (BYVAL id AS LONG, BYVAL keysOn AS LONG)
    SUB uxr_form_menu (BYVAL id AS LONG, menuName AS STRING, BYVAL x AS LONG, BYVAL y AS LONG)
    FUNCTION uxr_form_window& (BYVAL id AS LONG, winName AS STRING, BYVAL show AS LONG)
    SUB uxr_run_wrap (BYVAL wrapOn AS LONG)
    SUB uxr_form_canvas_view (BYVAL id AS LONG, canvasName AS STRING, BYVAL zoom AS SINGLE)
    SUB uxr_form_canvas_split (BYVAL id AS LONG, canvasName AS STRING, BYVAL at AS SINGLE)
    SUB uxr_form_browser (BYVAL id AS LONG, browserName AS STRING, what AS STRING, v AS STRING)
    SUB uxr_browser_place (label AS STRING, folder AS STRING)
    SUB uxr_form_answer (BYVAL id AS LONG, v AS STRING)
    FUNCTION uxr_form_random_values$ (BYVAL id AS LONG, BYVAL amount AS DOUBLE, BYVAL seed AS LONG)
    FUNCTION uxr_form_choices$ (BYVAL id AS LONG, nm AS STRING)
    FUNCTION uxr_form_result& (BYVAL id AS LONG)
END DECLARE
' The archive itself, by absolute path: native/build.sh writes this file.
'$INCLUDE:'native/ux_link.bi'

CONST UX_REQ_FONT = 1
CONST UX_REQ_IMAGE = 2
CONST UX_EV_CHANGE = 1, UX_EV_INPUT = 2, UX_EV_CLICK = 3, UX_EV_SUBMIT = 4, UX_EV_CANCEL = 5, UX_EV_FOCUS = 6
CONST UX_EV_OPEN = 7, UX_EV_CLOSE = 8, UX_EV_CANVAS = 9, UX_EV_ACTION = 10, UX_EV_RESET = 11 ' OPEN: a BROWSER went into a folder (value)
CONST UX_EV_STATUS = 12, UX_EV_SOUND = 13 ' UX_poll% gives these to UX_host_status / UX_host_sound
CONST UX_EV_ASK = 14 ' UX_poll% gives it to UX_host_ask$ (the value keys: a double-click on a slider's value)
CONST UX_EV_PICK = 15 ' UX_poll% gives it to UX_host_pick_color$ (a click on a COLOR's swatch)
CONST UX_EV_BROWSE = 16 ' UX_poll% gives it to UX_host_browse$ (a click on a FILE / FOLDER's browse button)
CONST UX_EV_KEYNAME = 17 ' UX_poll% gives it to UX_host_keyname$ (a KEYBIND took a key)
CONST UX_EV_HOVER = 18 ' the mouse came onto (value ENTER) / left (LEAVE) an element marked hover
CONST UX_EV_ORDER = 19 ' an item of a reorder= list dragged by its .ux-grip: value "from to", x from, y to (1 = the top)
CONST UX_ASK_VAR = 1, UX_ASK_COLOR = 2    ' what a load asks the host (UX_host_var$ / UX_host_color~&)

CONST UX_OK = 1, UX_CANCEL = 2, UX_CLOSED = 3 ' UX_run% (and uxr_form_result)

' an event UX_poll% took (kind: UX_EV_*)
TYPE UX_EVENT_OBJ
    kind AS INTEGER
    target AS STRING  ' the element's name=, else its id (upper-case)
    value AS STRING   ' the value as text; ACTION: the action
    x AS LONG         ' clicks: the mouse in form px; CANVAS: in the picture's px
    y AS LONG
    button AS INTEGER ' 1 left 2 right 3 middle (CANVAS: DOWN / UP the one pressed / let go, DRAG the one held)
END TYPE

' a form (the handle UX_ routines take is its slot here; 0 = none)
TYPE UX_FORM_OBJ
    id AS LONG        ' the C side's form (0 = a free slot)
    img AS LONG       ' the form's pixels (32-bit, w x h)
    x AS LONG         ' where UX_frame puts it on the destination
    y AS LONG
    w AS LONG
    h AS LONG
    inside AS INTEGER ' the mouse was over it last frame
    buttons AS LONG   ' the buttons it was last given
    src AS STRING     ' what it was loaded from (UX_restyle loads it again): a file, or the HTML
    dir AS STRING     ' (HTML) the folder its files are in
    isText AS INTEGER ' src is the HTML itself
    put AS STRING     ' what UX_html% put in since then, so UX_restyle keeps it (each: two lengths, sel, html)
END TYPE

DIM SHARED UX_LAST_ERROR AS STRING
DIM SHARED UX_ASK_RANGE AS STRING ' while UX_host_ask$ runs: the value's "min max" ("" = it has none)
DIM SHARED UX_EVENT AS UX_EVENT_OBJ
REDIM SHARED UX_FORMS(0) AS UX_FORM_OBJ
DIM SHARED UX_CUR AS LONG          ' the form UX_ routines work on (UX_use)
DIM SHARED UX_READY AS INTEGER
DIM SHARED UX_SCALE_SET AS INTEGER ' UX_set_scale was called: UX_SCALE in the environment is not used
DIM SHARED UX_THEME_SET AS INTEGER ' UX_theme% was called: UX_THEME in the environment is not used
DIM SHARED UX_THEME_NOW AS STRING ' the theme in use ("" = the default look)
DIM SHARED UX_THEME_KEYS AS STRING ' the variables it set, "|ux-bg|ux-fg|" (taken away by the next one)
DIM SHARED UX_CURSOR_SHOWN AS STRING

' the program's own variables (UX_let): the default host answers var() / color names /
' host-value= from them
TYPE UX_LET_OBJ
    nm AS STRING
    v AS STRING
END TYPE
REDIM SHARED UX_LETS(0) AS UX_LET_OBJ
DIM SHARED UX_SOURCE_NOTES AS STRING ' UX_from_source%: the '$UX: lines it did not understand
DIM SHARED UX_STATUS AS STRING ' the default host's status hint (the hovered status=, "" = none)
