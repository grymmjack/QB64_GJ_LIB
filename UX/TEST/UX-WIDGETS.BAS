' UX-WIDGETS.BAS - SAMPLES/widgets.html (the M3 widgets) end to end, through the UX_ API
' only: menus, LIST, TREE, TABLE, CANVAS (UX_canvas / UX_canvas_zoom), BROWSER (UX_browser).
' The details of each widget are in UX-KEYS. Run from TEST/. Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM samplesDir AS STRING, f AS LONG, pic AS LONG, od AS LONG, ev AS STRING, k AS STRING
samplesDir = _STARTDIR$ + "/../SAMPLES/"
_DEST _NEWIMAGE(480, 360, 32)
IF UX_start% = 0 THEN _DEST _CONSOLE: PRINT "UX_start% failed: "; UX_LAST_ERROR: SYSTEM 99

f = UX_load%(samplesDir + "widgets.html")
IF f = 0 THEN _DEST _CONSOLE: PRINT "widgets.html did not load: "; UX_LAST_ERROR: SYSTEM 99
settle
ev = polled$

' -- the values each widget starts with
check "only the form's names (no TREE / LIST keys)", INSTR(UX_values$, "ASSETS=") = 0 AND INSTR(UX_values$, "BRUSH=") = 0 AND INSTR(UX_values$, "SKY=") = 0, UX_values$
check "values: TOOL LINE, TAGS SPRITE|UI, NODE PALETTES, SNAP on, MODE PAINT", UX_get$("TOOL") = "LINE" AND UX_get$("TAGS") = "SPRITE|UI" AND UX_get$("NODE") = "PALETTES" AND UX_num#("SNAP") = -1 AND UX_get$("MODE") = "PAINT", UX_values$

' -- the EDIT menu: hidden, a click on EDIT opens it under the button, an item is a CLICK
check "the EDIT menu is hidden", UX_box&("#EDIT", 4) = 0, ""
click "button[name=EDITB]"
check "a click on EDIT: the menu, under it", UX_box&("#EDIT", 4) = 1 AND UX_box&("#EDIT", 1) >= UX_box&("button[name=EDITB]", 1) + UX_box&("button[name=EDITB]", 3) - 2, STR$(UX_box&("#EDIT", 1))
click "#EDIT .ux-item[name=UNDO]"
ev = polled$
check "UNDO: a CLICK, the menu closed", ev = "CLICK UNDO" AND UX_box&("#EDIT", 4) = 0, ev

' -- LIST / TREE: a program set shows
UX_set "TOOL", "FILL": settle
check "UX_set TOOL FILL: its row chosen", UX_attr$("div[data-list=TOOL] .ux-sel", "data-opt") = "FILL", UX_attr$("div[data-list=TOOL] .ux-sel", "data-opt")
UX_set "NODE", "i32": settle
check "UX_set NODE i32: chosen, ICONS opened", UX_box&("div.ux-node[data-key=i32]", 4) = 1, ""

' -- TABLE: a header click sorts (OPACITY up: TREES first)
click "table[data-table=LAYER] th.ux-th + th.ux-th"
check "a click on OPACITY: TREES (65) first", UX_attr$("table[data-table=LAYER] tr.ux-row", "data-key") = "TREES", UX_attr$("table[data-table=LAYER] tr.ux-row", "data-key")

' -- CANVAS: UX_canvas shows a picture, fitted at whole pixels; UX_canvas_zoom
pic = _NEWIMAGE(107, 32, 32): od = _DEST: _DEST pic: CLS , _RGB32(40, 80, 200): _DEST od
UX_canvas "preview", pic: settle
check "UX_canvas: 107 x 32 fitted 2x (214 x 64)", UX_box&("div[data-canvas=PREVIEW] img", 2) = 214 AND UX_box&("div[data-canvas=PREVIEW] img", 3) = 64, STR$(UX_box&("div[data-canvas=PREVIEW] img", 2))
UX_canvas_zoom "preview", 1: settle
check "UX_canvas_zoom 1: 107 x 32, centred", UX_box&("div[data-canvas=PREVIEW] img", 2) = 107 AND UX_box&("div[data-canvas=PREVIEW] img", 0) - UX_box&("div[data-canvas=PREVIEW]", 0) - 1 = 53, STR$(UX_box&("div[data-canvas=PREVIEW] img", 0) - UX_box&("div[data-canvas=PREVIEW]", 0))
UX_canvas_zoom "preview", 0: settle
check "UX_canvas_zoom 0: fitted again", UX_box&("div[data-canvas=PREVIEW] img", 2) = 214, ""
_FREEIMAGE pic

' -- BROWSER: path "." is the form's folder (SAMPLES), accept=.png: checker.png, no .html
k = UX_attr$("div[data-browser=FILE]", "data-path")
check "the browser's path . = the form's folder", RIGHT$(k, 8) = "/SAMPLES", k
check "it lists checker.png and no .html", UX_box&("div.ux-br-item[data-opt$=" + CHR$(34) + "checker.png" + CHR$(34) + "]", 4) = 1 AND UX_box&("div.ux-br-item[data-opt$=" + CHR$(34) + ".html" + CHR$(34) + "]", 4) = -1, ""
click "div.ux-br-item[data-opt$=" + CHR$(34) + "checker.png" + CHR$(34) + "]"
ev = polled$
check "a click on it: FILE = its path, a CHANGE", UX_get$("FILE") = k + "/checker.png" AND ev = "CHANGE FILE " + k + "/checker.png", ev
UX_browser "file", "FILTER", ".html": settle
check "UX_browser FILTER .html: the html files, no png", UX_box&("div.ux-br-item[data-opt$=" + CHR$(34) + "widgets.html" + CHR$(34) + "]", 4) = 1 AND UX_box&("div.ux-br-item[data-opt$=" + CHR$(34) + "checker.png" + CHR$(34) + "]", 4) = -1, ""
UX_browser "file", "PATH", "..": settle
check "UX_browser PATH ..: the folder above (UX)", RIGHT$(UX_attr$("div[data-browser=FILE]", "data-path"), 3) = "/UX", UX_attr$("div[data-browser=FILE]", "data-path")
UX_free

' -- UX_drop_box&: a form only as tall as its select has no room for the list; made taller
'    while it is open, the whole list is there
f = UX_load_string%("<form><select name='S'><option value='1'>ONE</option><option value='2'>TWO</option><option value='3'>THREE</option><option value='4'>FOUR</option><option value='5'>FIVE</option><option value='6'>SIX</option></select></form>")
UX_size 120, 24: settle
check "no list open: -1", UX_drop_box&(3) = -1, STR$(UX_drop_box&(3))
click "select"
check "a click: the list is open", UX_drop_box&(3) >= 0, STR$(UX_drop_box&(1)) + STR$(UX_drop_box&(3))
UX_size 120, 200: settle
check "the form taller: the whole list", UX_drop_box&(3) >= 6 * 8, STR$(UX_drop_box&(3))
DIM top AS LONG, under AS LONG, scr AS LONG, ly AS LONG, c AS _UNSIGNED LONG, r AS INTEGER
top = UX_current%
' -- UX_put_drop: a second form drawn after it, where the list is, covers the list; the list put
'    again on top shows it, and UX_drop_hit% gives the mouse there to the first form
under = UX_load_string%("<style>body { background-color: #ff00ff; }</style>")
UX_size 120, 160: settle
scr = _NEWIMAGE(120, 200, 32)
UX_use top: r = UX_draw%: _PUTIMAGE (0, 0), UX_image&, scr
UX_use under: r = UX_draw%: _PUTIMAGE (0, 40), UX_image&, scr
UX_use top: ly = UX_drop_box&(1) + UX_drop_box&(3) - 4
_SOURCE scr: c = POINT(10, ly): _SOURCE 0
check "the form drawn after covers the list", c = _RGB32(255, 0, 255), HEX$(c)
od = _DEST: _DEST scr: UX_put_drop 0, 0: _DEST od
_SOURCE scr: c = POINT(10, ly): _SOURCE 0
check "UX_put_drop: the list on top", c <> _RGB32(255, 0, 255), HEX$(c)
check "UX_drop_hit%: on the list yes, beside it no", UX_drop_hit%(10, ly) _ANDALSO UX_drop_hit%(10, 199) = 0, STR$(ly)
_FREEIMAGE scr
UX_use under: UX_free
UX_use top
UX_drop_close: settle
check "UX_drop_close: closed, ONE still", UX_drop_box&(3) = -1 AND UX_get$("S") = "1", UX_get$("S")
UX_free

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB settle ' draw until nothing changes
    DIM j AS LONG
    FOR j = 1 TO 6
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

' the last waiting event as "KIND TARGET [VALUE]" (FOCUS / INPUT / STATUS skipped)
FUNCTION polled$
    DIM r AS STRING, n AS STRING
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_FOCUS OR UX_EVENT.kind = UX_EV_INPUT THEN _CONTINUE
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: n = "CHANGE " + UX_EVENT.target + " " + UX_EVENT.value
            CASE UX_EV_CLICK: n = "CLICK " + UX_EVENT.target
            CASE ELSE: n = "KIND" + STR$(UX_EVENT.kind) + " " + UX_EVENT.target
        END SELECT
        r = n
    LOOP
    polled$ = r
END FUNCTION

SUB click (sel AS STRING)
    DIM cx AS LONG, cy AS LONG
    IF UX_box&(sel, 0) < 0 THEN check "click " + sel + ": the element is there", 0, "": EXIT SUB
    cx = UX_box&(sel, 0) + UX_box&(sel, 2) \ 2
    cy = UX_box&(sel, 1) + UX_box&(sel, 3) \ 2
    UX_mouse cx, cy, 0: settle: UX_mouse cx, cy, 1: settle: UX_mouse cx, cy, 0
    settle
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
