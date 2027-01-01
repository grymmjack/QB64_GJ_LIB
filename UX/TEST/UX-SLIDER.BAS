' UX-SLIDER.BAS - what a slider shows in its track: the filled part, a tick per step, a large
' tick at its default, the line on the knob that stands on it; ticks= fill= mark= default=;
' alpha 0 leaves a piece away. Prints PASS / FAIL lines; the exit code is the failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

CONST CTRACK = &HFF101010~&, CFILL = &HFF0000FF~&, CTICK = &HFFFF0000~&, CMARK = &HFFFFFF00~&, CKNOB = &HFF00FF00~&, CLINE = &HFFFF00FF~&, CEDGE = &HFFFFFFFF~&
DIM SHARED fails AS LONG, css AS STRING
DIM f AS LONG, k AS LONG, n AS LONG
_DEST _NEWIMAGE(320, 260, 32)
css = "<style>body { padding: 0px; } div { height: 20px; display: flex; flex-direction: row; } input[type=range] { width: 110px; height: 14px; margin: 0; }" + _
      " :root { --ux-slider: #00ff00; --ux-slider-hover: #00ff00; --ux-slider-track: #101010; --ux-slider-outline: #ffffff; --ux-slider-fill: #0000ff; --ux-slider-tick: #ff0000; --ux-slider-mark: #ffff00; --ux-slider-line: #ff00ff; }</style>"
' the track is 110 px: the knob's middle goes from 4 (min) over 102 px to 106 (max)
f = UX_load_string%(css + _
    "<div><input type=range id=a name=A min=0 max=10 value=5></div>" + _
    "<div><input type=range id=b name=B min=-50 max=50 value=0></div>" + _
    "<div><input type=range id=c name=C min=0 max=100 value=20 ticks=20></div>" + _
    "<div><input type=range id=d name=D min=0 max=10 value=5 ticks=none></div>" + _
    "<div><input type=range id=e name=E min=0 max=10 value=5 fill=none></div>" + _
    "<div><input type=range id=f name=F min=0 max=10 value=5 mark=none></div>" + _
    "<div><input type=range id=g name=G min=0 max=10 value=8 default=2></div>" + _
    "<div><input type=range id=h name=H min=0 max=10 value=8 default=2 fill=default></div>" + _
    "<div style='height: 110px'><input type=range id=v name=V orientation=vertical min=0 max=10 value=5 style='width: 14px; height: 110px;'></div>")
check "loads", f > 0, UX_LAST_ERROR
check "nothing to report (default= works)", LEN(UX_report$) = 0, UX_report$
UX_size 320, 260
k = UX_draw%

check "on its default: the line down the knob", pxAt("a", 54, 7) = CLINE, HEX$(pxAt("a", 54, 7))
check "the knob beside the line", pxAt("a", 51, 7) = CKNOB, HEX$(pxAt("a", 51, 7))
check "the outline", pxAt("a", 30, 0) = CEDGE, HEX$(pxAt("a", 30, 0))
check "filled from the left", pxAt("a", 20, 2) = CFILL, HEX$(pxAt("a", 20, 2))
check "not filled past the knob", pxAt("a", 90, 2) = CTRACK, HEX$(pxAt("a", 90, 2))
n = rowHas("a", 60, 108, 11, CTICK)
check "a tick per step: 5 to the right of the knob", n = 5, STR$(n)
check "a tick stands at the foot only", rowHas("a", 60, 108, 4, CTICK) = 0, ""
UX_setn "A", 8: k = UX_draw%
check "off its default: the large tick, top to foot", pxAt("a", 54, 1) = CMARK AND pxAt("a", 54, 12) = CMARK, HEX$(pxAt("a", 54, 1)) + " " + HEX$(pxAt("a", 54, 12))
check "no line on the knob there", rowHas("a", 76, 94, 7, CLINE) = 0, ""
check "the fill went with the knob", pxAt("a", 70, 2) = CFILL, HEX$(pxAt("a", 70, 2))
UX_set_default "A", "2": k = UX_draw%
check "UX_set_default moves the large tick", pxAt("a", 24, 2) = CMARK AND pxAt("a", 54, 2) = CFILL, HEX$(pxAt("a", 24, 2)) + " " + HEX$(pxAt("a", 54, 2))

check "minus to plus on 0: nothing filled", rowHas("b", 2, 107, 2, CFILL) = 0, ""
check "100 steps in 100 px: no ticks", rowHas("b", 2, 107, 11, CTICK) = 0, ""
UX_setn "B", -30: k = UX_draw%
check "to the left: filled from the default to the knob", pxAt("b", 40, 2) = CFILL AND pxAt("b", 10, 2) = CTRACK AND pxAt("b", 70, 2) = CTRACK, HEX$(pxAt("b", 40, 2))
UX_setn "B", 30: k = UX_draw%
check "to the right: filled from the default", pxAt("b", 70, 2) = CFILL AND pxAt("b", 30, 2) = CTRACK, HEX$(pxAt("b", 70, 2))

n = rowHas("c", 32, 108, 11, CTICK)
check "ticks=20: at 40, 60, 80, 100", n = 4, STR$(n)
check "ticks=none", rowHas("d", 2, 107, 11, CTICK) = 0, ""
check "fill=none", rowHas("e", 2, 107, 2, CFILL) = 0, ""
check "mark=none: no line on the knob", rowHas("f", 2, 107, 7, CLINE) = 0, ""
UX_setn "F", 9: k = UX_draw%
check "mark=none: no large tick", rowHas("f", 2, 107, 2, CMARK) = 0, ""
check "default=: the large tick is there, not at value=", pxAt("g", 24, 2) = CMARK, HEX$(pxAt("g", 24, 2))
check "fill=default", pxAt("h", 50, 2) = CFILL AND pxAt("h", 10, 2) = CTRACK, HEX$(pxAt("h", 50, 2)) + " " + HEX$(pxAt("h", 10, 2))
check "upright: the line across the knob", pxAt("v", 7, 54) = CLINE, HEX$(pxAt("v", 7, 54))
check "upright: filled from its start", pxAt("v", 2, 20) = CFILL AND pxAt("v", 2, 90) = CTRACK, HEX$(pxAt("v", 2, 20)) + " " + HEX$(pxAt("v", 2, 90))
UX_reset: k = UX_draw%
check "a reset gives default=", UX_num#("G") = 2, UX_get$("G")
check "nothing changed: nothing drawn again", UX_draw% = 0, ""
UX_free

' alpha 0: the piece is gone
f = UX_load_string%(css + "<style>:root { --ux-slider-tick: #ff000000; --ux-slider-mark: #ffff0000; --ux-slider-fill: #0000ff00; }</style><div><input type=range id=a name=A min=0 max=10 value=5></div>")
UX_size 320, 260: UX_setn "A", 8: k = UX_draw%
check "ticks, large tick and fill at alpha 0 are gone", rowHas("a", 2, 76, 11, CTRACK) = 75 AND rowHas("a", 2, 76, 2, CTRACK) = 75, STR$(rowHas("a", 2, 76, 11, CTRACK)) + STR$(rowHas("a", 2, 76, 2, CTRACK))
UX_free
UX_shutdown

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

FUNCTION pxAt~& (eid AS STRING, x AS LONG, y AS LONG) ' a pixel of an element
    DIM id AS LONG, s AS LONG
    id = UX_FORMS(UX_current%).id
    s = _SOURCE: _SOURCE UX_image&
    pxAt~& = POINT(uxr_form_box(id, eid + CHR$(0), 0) + x, uxr_form_box(id, eid + CHR$(0), 1) + y)
    _SOURCE s
END FUNCTION

FUNCTION rowHas& (eid AS STRING, x1 AS LONG, x2 AS LONG, y AS LONG, c AS _UNSIGNED LONG) ' pixels of color c in a row of it
    DIM x AS LONG, r AS LONG
    FOR x = x1 TO x2
        IF pxAt(eid, x, y) = c THEN r = r + 1
    NEXT x
    rowHas& = r
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
