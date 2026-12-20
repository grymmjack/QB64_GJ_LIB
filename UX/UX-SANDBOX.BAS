' ============================================================================
' UX-SANDBOX.BAS - every UX control, live, to try in one window.
'
'   left    the examples: one page per control (SAMPLES/CONTROLS), all of them
'           in one form, whole forms (SAMPLES) - and OPEN... for your own
'   middle  the form, running: click it, type in it, drag it about
'   right   VALUES   what your program would read (UX_get$ / UX_num#), and set
'           EVENTS   what UX_poll% gives it
'           HTML     the form's source: change it, APPLY (Ctrl+Enter)
'           INSPECT  its elements and their styles, changed live (F12)
'
' F5 loads the file again, so an editor beside this window makes a live preview.
' SCALE (Ctrl+= / Ctrl+- / Ctrl+0) draws every form larger - UX_set_scale; UX_SCALE=2 in the
' environment starts it so.
'
' Build:  native/build.sh             (Windows: native\build.bat C:\path\to\qb64pe)
'         qb64pe -x -o ux-sandbox UX-SANDBOX.BAS
' Run:    ux-sandbox                  all controls
'         ux-sandbox slider           that example
'         ux-sandbox MYFORM.html      your own form
'
' UX_SANDBOX_SHOT=file.png: draw for a second, save the window to the file, quit (a
' check that needs no one at the screen); UX_SANDBOX_SIDE=EVENTS picks the right tab.
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
$RESIZE:ON
'$INCLUDE:'UX.BI'
'$INCLUDE:'UX-INSPECT.BI'
ON ERROR GOTO sandboxErr

CONST F5_KEY = 16128, F12_KEY = 34304, ENTER_KEY = 13

DIM SHARED desk AS LONG, stage AS LONG ' the two forms: this window's own, and the example
DIM SHARED file AS STRING, html AS STRING ' the example's file, and its text as shown
DIM SHARED note AS STRING, shown AS STRING ' the bottom line
DIM SHARED evRows AS STRING, vals AS STRING ' the EVENTS rows, the values last listed
DIM SHARED sx AS LONG, sy AS LONG, sw AS LONG, sh AS LONG ' #STAGE in the window
DIM SHARED ix AS LONG, iy AS LONG, iw AS LONG, ih AS LONG ' #INSPECTBOX (iw 0 = not shown)
DIM SHARED held AS LONG, keysTo AS LONG ' the form a press began on, and the one with the keyboard
DIM SHARED card AS LONG, cardIn AS STRING ' the test picture, the canvas names showing it
DIM SHARED hot AS LONG, pressed AS LONG, quit AS INTEGER
DIM shot AS STRING, frames AS LONG

SCREEN _NEWIMAGE(1280, 800, 32)
_TITLE "UX SANDBOX"
example_settings
desk = load_desk&
IF desk = 0 THEN SCREEN 0: PRINT "UX-SANDBOX: "; UX_LAST_ERROR: END
IF UX_scale! <> 1 THEN set_scale UX_scale!, 1 ' (UX_SCALE=2 ./ux-sandbox: the window larger too)
UX_use desk: UX_set "THEME", _IIF(UX_theme_name$ = "", "dark", UX_theme_name$) ' (UX_THEME=light ./ux-sandbox)
IF LEN(ENVIRON$("UX_SANDBOX_SIDE")) THEN UX_set "SIDE", UCASE$(ENVIRON$("UX_SANDBOX_SIDE"))
make_card
layout
IF INSTR(LCASE$(COMMAND$(1)), ".htm") THEN
    open_form _FULLPATH$(COMMAND$(1))
ELSE
    IF LEN(COMMAND$(1)) THEN UX_use desk: UX_set "EXAMPLE", LCASE$(COMMAND$(1))
    open_example
END IF
shot = ENVIRON$("UX_SANDBOX_SHOT")
_DISPLAY

DO
    IF _RESIZE THEN resize_window
    layout
    route_input
    stage_events
    desk_events
    example_tick
    show_values
    IF UXI.target THEN UXI_tick
    IF draw_all% _ORELSE frames < 2 THEN _DISPLAY ' (nothing changed: the screen shows what it did)
    _LIMIT 60
    frames = frames + 1
    IF LEN(shot) _ANDALSO frames >= 60 THEN _SAVEIMAGE shot, 0: quit = _TRUE
LOOP UNTIL quit _ORELSE _EXIT
UX_shutdown
SYSTEM

sandboxErr:
_LOGERROR "UX-SANDBOX: error" + STR$(ERR) + " at line" + STR$(_ERRORLINE) + " " + _INCLERRORFILE$
RESUME NEXT


''
' This window's own form: UX-SANDBOX.html with the examples of index.txt in its tree.
'
' @return LONG the form, 0 = it did not load
'
FUNCTION load_desk& ()
    DIM t AS STRING, idx AS STRING, ln AS STRING, nodes AS STRING, nm AS STRING, f AS LONG
    DIM p AS LONG, e AS LONG, q AS LONG
    idx = UX_read_file$(UX_HOME + "/SAMPLES/CONTROLS/index.txt")
    p = 1
    DO WHILE p <= LEN(idx)
        e = INSTR(p, idx, CHR$(10)): IF e = 0 THEN e = LEN(idx) + 1
        ln = _TRIM$(MID$(idx, p, e - p)): p = e + 1
        q = INSTR(ln, ":")
        IF LEFT$(ln, 1) = "#" _ORELSE q = 0 THEN _CONTINUE
        nodes = nodes + "<node label='" + LEFT$(ln, q - 1) + "' value='+" + LEFT$(ln, q - 1) + "' open>"
        ln = _TRIM$(MID$(ln, q + 1)) + " "
        DO WHILE LEN(ln)
            q = INSTR(ln, " "): nm = LEFT$(ln, q - 1): ln = LTRIM$(MID$(ln, q + 1))
            nodes = nodes + "<node value='" + nm + "'>" + page_title$(nm) + "</node>"
        LOOP
        nodes = nodes + "</node>"
    LOOP
    t = UX_read_file$(UX_HOME + "/UX-SANDBOX.html")
    p = INSTR(t, "<!-- NODES -->")
    IF p THEN t = LEFT$(t, p - 1) + nodes + MID$(t, p + 14)
    idx = UX_themes$: nodes = "" ' the THEME list: THEMES/*.css
    DO WHILE LEN(idx)
        e = INSTR(idx, CHR$(10)): nm = LEFT$(idx, e - 1): idx = MID$(idx, e + 1)
        nodes = nodes + "<option value='" + nm + "'>" + UCASE$(nm) + "</option>"
    LOOP
    p = INSTR(t, "<!-- THEMES -->")
    IF p THEN t = LEFT$(t, p - 1) + nodes + MID$(t, p + 15)
    f = UX_new%(_WIDTH(0), _HEIGHT(0))
    IF f = 0 THEN EXIT FUNCTION
    IF UX_load_into%(f, t, UX_HOME, -1) THEN load_desk& = f
END FUNCTION


''
' An example's <title>.
'
' @param STRING nm the example's name in index.txt
' @return STRING its title, else the name
'
FUNCTION page_title$ (nm AS STRING)
    DIM t AS STRING, a AS LONG, b AS LONG
    page_title$ = UCASE$(nm)
    t = UX_read_file$(UX_HOME + "/SAMPLES/CONTROLS/" + nm + ".html")
    a = INSTR(t, "<title>"): b = INSTR(t, "</title>")
    IF a > 0 _ANDALSO b > a THEN page_title$ = MID$(t, a + 7, b - a - 7)
END FUNCTION


''
' Open the example the tree has chosen.
'
SUB open_example
    DIM nm AS STRING
    UX_use desk: nm = UX_get$("EXAMPLE")
    IF LEN(nm) = 0 _ORELSE LEFT$(nm, 1) = "+" THEN EXIT SUB ' (a group)
    open_form UX_HOME + "/SAMPLES/CONTROLS/" + nm + ".html"
END SUB


''
' Open a form file in the middle.
'
' @param STRING path$ the .html file
'
SUB open_form (path AS STRING)
    DIM t AS STRING, p AS LONG
    t = UX_read_file$(path)
    IF LEN(t) = 0 THEN note = "CANNOT READ " + path: EXIT SUB
    file = path: html = t
    p = INSTR(file, "/CONTROLS/../"): IF p THEN file = LEFT$(file, p) + MID$(file, p + 13)
    UX_use desk
    UX_set "HTML", html
    UX_set "FILENAME", MID$(file, LEN(UX_dir_of$(file)) + 2)
    show_form
END SUB


''
' Show html as the form in the middle: what UX left out of it, and its canvases' picture.
'
SUB show_form
    DIM f AS LONG, l AS STRING, p AS LONG, e AS LONG, q AS LONG, nm AS STRING, rep AS STRING
    UXI_close: UXI.target = 0
    f = UX_new%(_MAX(sw, 1), _MAX(sh, 1))
    IF f = 0 THEN note = UX_LAST_ERROR: EXIT SUB
    UX_SOURCE_NOTES = ""
    IF UX_load_into%(f, html, UX_dir_of$(file), -1) = 0 THEN
        note = "IT DOES NOT LOAD: " + UX_LAST_ERROR
        UX_use f: UX_free
        EXIT SUB
    END IF
    IF stage THEN UX_use stage: UX_free
    stage = f: UX_use stage
    vals = CHR$(0): evRows = "" ' (list them again)
    rep = UX_report$
    IF LEN(rep) = 0 THEN rep = uxr_check$(html + CHR$(0), UX_dir_of$(file) + CHR$(0))
    IF LEN(rep) THEN note = "UX-CHECK: " + LEFT$(rep, INSTR(rep + CHR$(10), CHR$(10)) - 1) ELSE note = ""
    ' every <canvas name=...> shows the test picture
    cardIn = "": l = LCASE$(html): p = INSTR(l, "<canvas")
    DO WHILE p
        e = INSTR(p, l, ">"): q = INSTR(p, l, "name=")
        IF q > 0 _ANDALSO q < e THEN
            nm = MID$(html, q + 5, e - q - 5) + " "
            IF INSTR("'" + CHR$(34), LEFT$(nm, 1)) THEN nm = MID$(nm, 2, INSTR(2, nm, LEFT$(nm, 1)) - 2)
            nm = UCASE$(_TRIM$(nm)): q = INSTR(nm, " "): IF q THEN nm = LEFT$(nm, q - 1)
            cardIn = cardIn + nm + " ": UX_canvas nm, card
        END IF
        p = INSTR(p + 1, l, "<canvas")
    LOOP
    UX_use desk
    UX_set "EVENTROWS", ""
    UX_use stage: UX_value_keys desk_num%("VALUEKEYS")
END SUB


''
' A number of this window's own form, whichever form is current.
'
' @param STRING n$ the value's name
' @return INTEGER its value
'
FUNCTION desk_num% (n AS STRING)
    DIM keep AS LONG
    keep = UX_current%
    UX_use desk: desk_num% = UX_num#(n)
    UX_use keep
END FUNCTION


''
' Where the two holes in this window's form are now, and the forms in them that size.
'
SUB layout
    DIM r AS LONG, side AS STRING
    UX_use desk
    UX_size _WIDTH(0), _HEIGHT(0)
    r = UX_draw%
    sx = UX_box&("STAGE", 0) + 1: sy = UX_box&("STAGE", 1): sw = UX_box&("STAGE", 2) - 2: sh = UX_box&("STAGE", 3)
    side = UX_get$("SIDE")
    iw = 0
    IF side = "INSPECT" THEN ix = UX_box&("INSPECTBOX", 0): iy = UX_box&("INSPECTBOX", 1): iw = UX_box&("INSPECTBOX", 2): ih = UX_box&("INSPECTBOX", 3)
    IF stage = 0 THEN EXIT SUB
    UX_use stage: UX_size sw, sh
    IF iw > 0 _ANDALSO UXI.target <> stage THEN
        r = UX_draw%: UXI_open stage
    ELSEIF iw <= 0 _ANDALSO UXI.target <> 0 THEN
        UXI_close: UXI.target = 0
    END IF
    IF UXI.frm THEN UX_use UXI.frm: UX_size iw, ih
END SUB


''
' Every form at another scale (UX_set_scale), and this window as much larger or smaller,
' kept on the desktop.
'
' @param SINGLE k the new scale
' @param SINGLE was the scale the window's size is for
'
SUB set_scale (k AS SINGLE, was AS SINGLE)
    DIM w AS LONG, h AS LONG, old AS LONG
    UX_set_scale k
    UX_use desk: UX_set "SCALE", _TRIM$(STR$(UX_scale!))
    note = "UX_SET_SCALE" + STR$(UX_scale!)
    w = _WIDTH(0) * UX_scale! / was: h = _HEIGHT(0) * UX_scale! / was
    IF _DESKTOPWIDTH > 0 THEN w = _MIN(w, _DESKTOPWIDTH - 40): h = _MIN(h, _DESKTOPHEIGHT - 80)
    w = _MAX(w, 800): h = _MAX(h, 480)
    IF w = _WIDTH(0) _ANDALSO h = _HEIGHT(0) THEN EXIT SUB
    old = _DEST
    SCREEN _NEWIMAGE(w, h, 32)
    IF old < -1 THEN _FREEIMAGE old
END SUB


''
' The window changed size: so does the screen.
'
SUB resize_window
    DIM w AS LONG, h AS LONG, old AS LONG
    w = _MAX(_RESIZEWIDTH, 800): h = _MAX(_RESIZEHEIGHT, 480)
    IF w = _WIDTH(0) _ANDALSO h = _HEIGHT(0) THEN EXIT SUB
    old = _DEST
    SCREEN _NEWIMAGE(w, h, 32)
    IF old < -1 THEN _FREEIMAGE old
END SUB


''
' The mouse and keys to the form they are for. UX_frame does this for a program with one
' form; with several, the program reads them and hands them out (UX_mouse / UX_wheel /
' UX_key%): a press keeps the mouse on its form until it is let go.
'
SUB route_input
    DIM x AS LONG, y AS LONG, b AS LONG, wheel AS SINGLE, k AS LONG, over AS LONG, r AS INTEGER, newPress AS INTEGER
    STATIC ctrlDown AS INTEGER
    DO WHILE _MOUSEINPUT: wheel = wheel + _MOUSEWHEEL: LOOP
    x = _MOUSEX: y = _MOUSEY
    IF _MOUSEBUTTON(1) THEN b = b OR 1
    IF _MOUSEBUTTON(2) THEN b = b OR 2
    IF _MOUSEBUTTON(3) THEN b = b OR 4
    over = desk
    IF stage > 0 _ANDALSO x >= sx _ANDALSO y >= sy _ANDALSO x < sx + sw _ANDALSO y < sy + sh THEN over = stage
    IF UXI.frm > 0 _ANDALSO iw > 0 _ANDALSO x >= ix _ANDALSO y >= iy _ANDALSO x < ix + iw _ANDALSO y < iy + ih THEN over = UXI.frm
    UX_use desk: IF UX_drop_hit%(x, y) THEN over = desk ' (this window's open list lies over the example)
    newPress = b <> 0 _ANDALSO pressed = 0
    pressed = b
    IF newPress THEN
        held = over
        IF keysTo <> over _ANDALSO keysTo > 0 THEN UX_use keysTo: UX_blur
        keysTo = over
    END IF
    IF held THEN over = held
    ' picking an element for the inspector: the form itself does not see the click
    hot = 0
    IF over = stage _ANDALSO UXI.target = stage _ANDALSO desk_num%("PICKING") <> 0 THEN
        hot = UXI_at&(x - sx, y - sy)
        IF newPress THEN UXI_pick x - sx, y - sy
        b = 0: wheel = 0: over = -1
    END IF
    UX_use desk: IF over = desk THEN UX_mouse x, y, b ELSE UX_mouse -1, -1, 0
    IF stage THEN UX_use stage: IF over = stage THEN UX_mouse x - sx, y - sy, b ELSE UX_mouse -1, -1, 0
    IF UXI.frm THEN UX_use UXI.frm: IF over = UXI.frm THEN UX_mouse x - ix, y - iy, b ELSE UX_mouse -1, -1, 0
    IF over > 0 THEN
        UX_use over
        IF wheel <> 0 THEN UX_wheel wheel
        UX_cursor
    END IF
    IF b = 0 _ANDALSO pressed = 0 THEN held = 0

    DO
        k = _KEYHIT: IF k = 0 THEN EXIT DO
        IF k = F5_KEY THEN open_form file: _CONTINUE
        IF k = 100305 _ORELSE k = 100306 THEN ctrlDown = _TRUE ELSE IF k = -100305 _ORELSE k = -100306 THEN ctrlDown = _FALSE
        IF ctrlDown _ORELSE (UX_mods% AND 1) <> 0 THEN ' Ctrl+= / Ctrl+- / Ctrl+0: the scale (Ctrl as the key stream has it: a quick press is over before _KEYDOWN looks)
            SELECT CASE k
                CASE 61, 43: set_scale UX_scale! + 0.5, UX_scale!: _CONTINUE
                CASE 45, 95: set_scale UX_scale! - 0.5, UX_scale!: _CONTINUE
                CASE 48: set_scale 1, UX_scale!: _CONTINUE
            END SELECT
        END IF
        IF k = F12_KEY THEN UX_use desk: UX_set "SIDE", _IIF(UX_get$("SIDE") = "INSPECT", "VALUES", "INSPECT"): _CONTINUE
        IF k = ENTER_KEY _ANDALSO (UX_mods% AND 1) <> 0 THEN
            UX_use desk
            IF UX_focused$ = "HTML" THEN apply_html: _CONTINUE
        END IF
        IF UXI_key%(k) THEN _CONTINUE
        IF keysTo = 0 THEN keysTo = stage
        IF keysTo > 0 THEN UX_use keysTo: r = UX_key%(k)
    LOOP
END SUB


''
' This window's own buttons.
'
SUB desk_events
    DIM t AS STRING, v AS STRING, k AS INTEGER, r AS INTEGER
    UX_use desk
    DO WHILE UX_poll%
        k = UX_EVENT.kind: t = UX_EVENT.target: v = UX_EVENT.value
        IF k = UX_EV_CHANGE THEN
            SELECT CASE t
                CASE "EXAMPLE": open_example
                CASE "SCALE": IF VAL(v) <> UX_scale! THEN set_scale VAL(v), UX_scale!
                CASE "THEME" ' every form again in its colors (UX_restyle: their values kept)
                    IF v <> UX_theme_name$ THEN
                        IF UX_theme%(v) THEN note = "UX_THEME% " + CHR$(34) + v + CHR$(34) ELSE note = UX_LAST_ERROR
                        UX_use desk: UX_set "THEME", v
                    END IF
                CASE "VALUEKEYS": IF stage THEN UX_use stage: UX_value_keys VAL(v) <> 0
                CASE "VALUE" ' a row of VALUES: its name and value in the two fields
                    UX_set "SETNAME", v
                    IF stage THEN UX_use stage: v = UX_get$(v): UX_use desk: UX_set "SETVALUE", v
            END SELECT
        ELSEIF k = UX_EV_CLICK THEN
            SELECT CASE t
                CASE "OPENFORM"
                    v = _OPENFILEDIALOG$("OPEN A FORM", UX_dir_of$(file) + "/", "*.html|*.htm", "HTML forms", 0)
                    IF LEN(v) THEN open_form v
                CASE "RELOAD": open_form file
                CASE "APPLYIT": apply_html
                CASE "SAVEIT"
                    v = _SAVEFILEDIALOG$("SAVE THE FORM", "my-form.html", "*.html", "HTML forms")
                    IF LEN(v) THEN save_text v, UX_get$("HTML"): note = "SAVED " + v
                CASE "NOEVENTS": evRows = "": UX_set "EVENTROWS", ""
                CASE "SETIT"
                    t = UX_get$("SETNAME"): v = UX_get$("SETVALUE")
                    IF LEN(t) > 0 _ANDALSO stage > 0 THEN UX_use stage: UX_set t, v
                CASE "TORESET": IF stage THEN UX_use stage: UX_reset
                CASE "TORANDOM": IF stage THEN UX_use stage: UX_set_values UX_random_values$(100, 0)
                CASE "ASDIALOG"
                    r = UX_run%(file)
                    SELECT CASE r
                        CASE UX_OK: note = "UX_RUN% = UX_OK"
                        CASE UX_CANCEL: note = "UX_RUN% = UX_CANCEL"
                        CASE UX_CLOSED: note = "UX_RUN% = UX_CLOSED"
                        CASE ELSE: note = UX_LAST_ERROR
                    END SELECT
                    IF r THEN UX_free
                    pressed = 0: held = 0
            END SELECT
        END IF
        UX_use desk
    LOOP
END SUB


''
' APPLY: the HTML box's text as the form.
'
SUB apply_html
    UX_use desk
    html = UX_get$("HTML")
    show_form
END SUB


''
' Write a text file.
'
' @param STRING path$ where
' @param STRING t$ the text
'
SUB save_text (path AS STRING, t AS STRING)
    DIM fh AS LONG
    fh = FREEFILE
    OPEN path FOR OUTPUT AS #fh
    PRINT #fh, t;
    CLOSE #fh
END SUB


''
' The example's events: listed, and answered as its program in SAMPLES/CONTROLS would.
'
SUB stage_events
    DIM all AS INTEGER, k AS INTEGER, n AS STRING, p AS LONG, added AS INTEGER
    IF stage = 0 THEN EXIT SUB
    all = desk_num%("ALLEVENTS")
    UX_use stage
    DO WHILE UX_poll%
        k = UX_EVENT.kind
        IF all = 0 _ANDALSO (k = UX_EV_FOCUS _ORELSE (k = UX_EV_CANVAS _ANDALSO (UX_EVENT.value = "MOVE" _ORELSE UX_EVENT.value = "LEAVE"))) THEN _CONTINUE
        n = UX_EVENT.value
        IF k = UX_EV_CANVAS THEN n = n + STR$(UX_EVENT.x) + "," + STR$(UX_EVENT.y)
        evRows = event_name$(k) + CHR$(9) + UX_EVENT.target + CHR$(9) + one_line$(n) + CHR$(10) + evRows
        IF LEN(evRows) > 8000 THEN ' (a few hundred are plenty)
            p = _INSTRREV(7000, evRows, CHR$(10)): evRows = LEFT$(evRows, p)
        END IF
        added = _TRUE
        example_answers
        UX_use stage
    LOOP
    IF added THEN UX_use desk: UX_set "EVENTROWS", evRows
END SUB


''
' An event's name as UX.BI has it, without the UX_EV_.
'
' @param INTEGER k% UX_EVENT.kind
' @return STRING the name
'
FUNCTION event_name$ (k AS INTEGER)
    SELECT CASE k
        CASE UX_EV_CHANGE: event_name$ = "CHANGE"
        CASE UX_EV_INPUT: event_name$ = "INPUT"
        CASE UX_EV_CLICK: event_name$ = "CLICK"
        CASE UX_EV_SUBMIT: event_name$ = "SUBMIT"
        CASE UX_EV_CANCEL: event_name$ = "CANCEL"
        CASE UX_EV_FOCUS: event_name$ = "FOCUS"
        CASE UX_EV_OPEN: event_name$ = "OPEN"
        CASE UX_EV_CLOSE: event_name$ = "CLOSE"
        CASE UX_EV_CANVAS: event_name$ = "CANVAS"
        CASE UX_EV_ACTION: event_name$ = "ACTION"
        CASE UX_EV_HOVER: event_name$ = "HOVER"
        CASE UX_EV_RESET: event_name$ = "RESET"
        CASE ELSE: event_name$ = _TRIM$(STR$(k))
    END SELECT
END FUNCTION


''
' A value on one line of a table: line breaks and tabs as \n and \t, its first 200 letters.
'
' @param STRING v$ the value
' @return STRING the line
'
FUNCTION one_line$ (v AS STRING)
    DIM r AS STRING, i AS LONG
    FOR i = 1 TO _MIN(LEN(v), 200)
        SELECT CASE ASC(v, i)
            CASE 9: r = r + "\t"
            CASE 10: r = r + "\n"
            CASE 13
            CASE ELSE: r = r + MID$(v, i, 1)
        END SELECT
    NEXT
    one_line$ = r
END FUNCTION


''
' VALUES: the example's values, listed again when one changed.
'
SUB show_values
    DIM v AS STRING, rows AS STRING, p AS LONG, e AS LONG, q AS LONG, l AS STRING
    IF stage = 0 THEN EXIT SUB
    UX_use stage: v = UX_values$
    UX_use desk
    IF v <> vals THEN
        vals = v: p = 1
        DO WHILE p <= LEN(v)
            e = INSTR(p, v, CHR$(10)): l = MID$(v, p, e - p): p = e + 1
            q = INSTR(l, "=")
            rows = rows + LEFT$(l, q - 1) + CHR$(9) + one_line$(MID$(l, q + 1)) + CHR$(10)
        LOOP
        UX_set "VALUEROWS", rows
    END IF
    l = note: IF LEN(UX_STATUS) THEN l = UX_STATUS
    IF l <> shown THEN shown = l: UX_set "NOTE", l
END SUB


''
' What the window shows: this window's form, the example, the inspector, the picked element.
' Only what changed is put on the screen (UX_put_changed%): a still window costs next to
' nothing, and a hover or a typed letter costs its own few pixels.
'
' @return INTEGER TRUE when the screen changed (it needs a _DISPLAY)
'
FUNCTION draw_all%
    STATIC was AS STRING
    DIM r AS INTEGER, x AS LONG, y AS LONG, w AS LONG, h AS LONG, k AS STRING, whole AS INTEGER, shown AS INTEGER
    DIM n AS LONG, i AS LONG, j AS LONG
    _DEST 0
    ' all of it again when the layout or the open list moved, and while the inspector marks
    ' an element over the example (each frame: the marks go on top)
    UX_use desk
    k = STR$(_WIDTH(0)) + STR$(_HEIGHT(0)) + STR$(sx) + STR$(sy) + STR$(sw) + STR$(sh) + STR$(stage) + STR$(UX_scale!) + _
        STR$(UX_drop_box&(0)) + STR$(UX_drop_box&(1)) + STR$(UX_drop_box&(2)) + STR$(UX_drop_box&(3))
    whole = k <> was _ORELSE UXI.target <> 0
    was = k
    r = UX_draw%
    IF whole THEN
        shown = UX_put_changed%(0, 0): _PUTIMAGE (0, 0), UX_image& ' (the changed part, then all of it: nothing is left to put)
        IF stage THEN UX_use stage: r = UX_draw%: shown = UX_put_changed%(sx, sy): _PUTIMAGE (sx, sy), UX_image&
        IF UXI.target THEN
            IF UXI_box%(hot, x, y, w, h) THEN LINE (sx + x, sy + y)-STEP(w - 1, h - 1), _RGBA32(224, 138, 44, 70), BF
            IF UXI_box%(UXI.sel, x, y, w, h) THEN LINE (sx + x, sy + y)-STEP(w - 1, h - 1), _RGB32(224, 138, 44), B
            IF UXI.frm THEN UX_use UXI.frm: r = UX_draw%: shown = UX_put_changed%(ix, iy): _PUTIMAGE (ix, iy), UX_image&
        END IF
        shown = -1
    ELSE
        ' this window's changed parts; where one lies over the example, the example again on top
        n = UX_dirty_box&(-1, 0)
        REDIM b(4 * n) AS LONG
        FOR i = 0 TO n - 1: FOR j = 0 TO 3: b(i * 4 + j) = UX_dirty_box&(i, j): NEXT: NEXT
        IF UX_put_changed%(0, 0) THEN
            shown = -1
            FOR i = 0 TO n - 1
                x = b(i * 4): y = b(i * 4 + 1): w = b(i * 4 + 2): h = b(i * 4 + 3)
                IF stage _ANDALSO x < sx + sw _ANDALSO y < sy + sh _ANDALSO x + w > sx _ANDALSO y + h > sy THEN
                    w = _MIN(x + w, sx + sw) - _MAX(x, sx): h = _MIN(y + h, sy + sh) - _MAX(y, sy)
                    x = _MAX(x, sx): y = _MAX(y, sy)
                    UX_use stage: _PUTIMAGE (x, y), UX_image&, , (x - sx, y - sy)-STEP(w - 1, h - 1)
                END IF
            NEXT
        END IF
        IF stage THEN UX_use stage: r = UX_draw%: IF UX_put_changed%(sx, sy) THEN shown = -1
    END IF
    IF shown THEN UX_use desk: UX_put_drop 0, 0 ' (this window's open list - SCALE - over the example)
    draw_all% = shown
END FUNCTION


''
' The picture canvases show: something with detail to zoom into and draw on.
'
SUB make_card
    DIM x AS LONG, y AS LONG, oldDest AS LONG
    oldDest = _DEST
    IF card >= -1 THEN card = _NEWIMAGE(320, 200, 32)
    _DEST card
    FOR y = 0 TO 199
        FOR x = 0 TO 319
            IF ((x \ 20) + (y \ 20)) AND 1 THEN PSET (x, y), _RGB32(x * 200 \ 319, y * 200 \ 199, 120) ELSE PSET (x, y), _RGB32(x * 255 \ 319, y * 255 \ 199, 160)
        NEXT
    NEXT
    FOR x = 10 TO 90 STEP 20: CIRCLE (160, 100), x, _RGB32(255, 255, 255): NEXT
    _DEST oldDest
END SUB


' ----------------------------------------------------------------------------
' The examples' programs (SAMPLES/CONTROLS/*.BAS), as far as their forms need one here

''
' The settings hostvalue.html binds to, and plasma.html's W.
'
SUB example_settings
    UX_let "VOLUME", "8": UX_let "PLAYER", "ADA": UX_let "brand", "#2c6e49": UX_let "W", "320"
END SUB


''
' Every frame: a progress bar under way, the status line of tooltip.html.
'
SUB example_tick
    DIM d AS DOUBLE
    IF stage = 0 THEN EXIT SUB
    UX_use stage
    d = UX_num#("DONE")
    IF d > 0 _ANDALSO d < 100 THEN UX_setn "DONE", d + 1
    IF INSTR(vals, "HELPLINE=") > 0 _ANDALSO UX_get$("HELPLINE") <> UX_STATUS THEN UX_set "HELPLINE", UX_STATUS
END SUB


''
' The event just taken (UX_EVENT): what the example's own program would do.
'
SUB example_answers
    DIM i AS LONG, t AS STRING, c AS _UNSIGNED LONG, ok AS INTEGER, r AS DOUBLE, oldDest AS LONG
    DIM n AS LONG, x AS DOUBLE, y AS DOUBLE
    STATIC penX AS LONG, penY AS LONG
    SELECT CASE UX_EVENT.kind
        CASE UX_EV_HOVER ' (states.html: what a button would do)
            SELECT CASE UX_EVENT.target
                CASE "NEWFILE", "OPENFILE", "SAVEFILE": UX_set "SAID", _IIF(UX_EVENT.value = "ENTER", UX_EVENT.target + " - THE MOUSE IS ON IT", "")
            END SELECT
        CASE UX_EV_CLICK
            SELECT CASE UX_EVENT.target
                CASE "LAUNCH": UX_set "SAID", "LIFT-OFF"
                CASE "SHOWTOOLS": UX_window_open "TOOLWIN": UX_window_open "TOOLS"
                CASE "HIDETOOLS": UX_window_close "TOOLWIN"
                CASE "SHOWABOUT": UX_window_open "ABOUT"
                CASE "ASKNAME": UX_window_open "RENAMEBOX"
                CASE "ASKABOUT": UX_window_open "ABOUTBOX"
                CASE "START": UX_setn "DONE", 1
                CASE "SHOWRUN": UX_set "ASSET", "hero/run"
                CASE "FILLROWS"
                    FOR i = 1 TO 20: t = t + _TRIM$(STR$(i)) + CHR$(9) + _TRIM$(STR$(i * i)) + CHR$(10): NEXT
                    UX_set "SQUAREROWS", t
                CASE "NEXTPAGE"
                    SELECT CASE UX_get$("PAGE")
                        CASE "GENERAL": UX_set "PAGE", "SOUND"
                        CASE "SOUND": UX_set "PAGE", "ABOUT"
                        CASE ELSE: UX_set "PAGE", "GENERAL"
                    END SELECT
                CASE "CLEARPAPER": make_card: UX_canvas "PAPERVIEW", card
                CASE "FITPAPER": UX_canvas_zoom "PAPERVIEW", 0
            END SELECT
        CASE UX_EV_CHANGE
            IF UX_EVENT.target = "LOOK" THEN UX_browser "FILES", "VIEW", UX_EVENT.value
            IF UX_EVENT.target = "ONLYPNG" THEN UX_browser "FILES", "FILTER", _IIF(UX_num#("ONLYPNG"), ".png", "")
        CASE UX_EV_CANVAS ' draw on it
            IF UX_EVENT.button = 1 _ANDALSO (UX_EVENT.value = "DOWN" _ORELSE UX_EVENT.value = "DRAG") THEN
                c = UX_color~&(UX_get$("BRUSHINK"), ok): IF ok = 0 THEN c = _RGB32(255, 255, 255)
                r = UX_num#("BRUSHSIZE") / 2: IF r <= 0 THEN r = 2
                IF UX_EVENT.value = "DOWN" THEN penX = UX_EVENT.x: penY = UX_EVENT.y
                oldDest = _DEST: _DEST card
                n = _MAX(ABS(UX_EVENT.x - penX), ABS(UX_EVENT.y - penY)) ' (from where it was: no gaps)
                FOR i = 0 TO n
                    x = UX_EVENT.x: y = UX_EVENT.y
                    IF n THEN x = penX + (x - penX) * i / n: y = penY + (y - penY) * i / n
                    LINE (x - r, y - r)-(x + r, y + r), c, BF
                NEXT
                penX = UX_EVENT.x: penY = UX_EVENT.y
                _DEST oldDest
                UX_canvas UX_EVENT.target, card
            END IF
    END SELECT
END SUB

'$INCLUDE:'UX.BM'
'$INCLUDE:'UX-INSPECT.BM'
'$INCLUDE:'UX-HOST-DEFAULT.BM'
