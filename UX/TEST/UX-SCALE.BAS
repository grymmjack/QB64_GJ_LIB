' UX-SCALE.BAS - UX_set_scale: every length a form gives grows with the scale, laid out again
' (not stretched). At 2x a form is its 1x picture with each pixel doubled (the built-in font
' too); at 1.5x the boxes are 1.5 times as large; back at 1x it is as before. Also: the
' UX_SCALE environment variable, rounding to halves, px written as dp, windows placed by
' x= / y=, and the inspector showing px. Prints PASS / FAIL lines; exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM html AS STRING, f AS LONG, one AS LONG, two AS LONG, again AS LONG, n AS LONG, r AS STRING, k AS LONG

_DEST _NEWIMAGE(640, 480, 32)

' -- UX_SCALE in the environment: the scale a program starts with
ENVIRON "UX_SCALE=1.5"
check "UX_SCALE=1.5 in the environment: UX_start% takes it", UX_start% <> 0 _ANDALSO UX_scale! = 1.5, STR$(UX_scale!)
UX_set_scale 1
check "UX_set_scale 1", UX_scale! = 1, STR$(UX_scale!)
check "a program's own scale beats UX_SCALE (UX_SCALE_SET)", UX_SCALE_SET <> 0, ""

' -- rounded to halves, 1 to 8
UX_set_scale 1.3: check "1.3 -> 1.5", UX_scale! = 1.5, STR$(UX_scale!)
UX_set_scale 2.2: check "2.2 -> 2", UX_scale! = 2, STR$(UX_scale!)
UX_set_scale 0.4: check "0.4 -> 1", UX_scale! = 1, STR$(UX_scale!)
UX_set_scale 20: check "20 -> 8", UX_scale! = 8, STR$(UX_scale!)
UX_set_scale 1

' -- px is written as dp (the default sheet, <style>, style=, a bound style); url() keeps its text
r = uxr_convert$("<style>#a { width: 40px; background: url(x-2px.png); }</style><div id=a style='height: 12px'></div>" + _
    "<input type=hidden name=W value=3><div id=b style='width: {W * 10}px'></div>" + CHR$(0), "" + CHR$(0))
check "width: 40px -> 40dp", INSTR(r, "width: 40dp") > 0, r
check "style='height: 12px' -> 12dp", INSTR(r, "height: 12dp") > 0, ""
check "url(x-2px.png) as written", INSTR(r, "x-2px.png") > 0, ""
check "{W * 10}px -> dp", INSTR(r, "'dp'") > 0, MID$(r, INSTR(r, "data-style-width"), 80)

' -- the same form at 1x and 2x: 2x = 1x with each pixel doubled
html = "<style>body { padding: 6px; } #box { width: 60px; height: 22px; border: 1px #ffffff; background-color: #336699; }" + _
       " #pic { display: block; margin-top: 4px; }</style>" + _
       "<div id=box></div><p>HELLO, SCALE 123</p>" + _
       "<button id=go>GO</button> <input type=checkbox name=ON checked> <input type=range name=V min=0 max=10 value=4>" + _
       "<img id=pic src='" + _STARTDIR$ + "/../SAMPLES/checker.png' width=24 height=12>"
f = UX_load_string%(html)
check "the form loads", f > 0, UX_LAST_ERROR
UX_size 240, 160: settle
one = _COPYIMAGE(UX_image&, 32)
check "1x: the box is 60 x 22", UX_box&("box", 2) = 60 AND UX_box&("box", 3) = 22, STR$(UX_box&("box", 2)) + STR$(UX_box&("box", 3))
k = UX_box&("pic", 2)

UX_set_scale 2
UX_size 480, 320: settle
check "2x: the box is 120 x 44", UX_box&("box", 2) = 120 AND UX_box&("box", 3) = 44, STR$(UX_box&("box", 2)) + STR$(UX_box&("box", 3))
check "2x: the picture's width= is doubled too", k = 24 _ANDALSO UX_box&("pic", 2) = 48, STR$(UX_box&("pic", 2)) + " /" + STR$(k)
two = _COPYIMAGE(UX_image&, 32)
n = differ_doubled&(one, two)
check "2x is the 1x picture with each pixel doubled (" + _TRIM$(STR$(n)) + " px differ)", n <= 240 * 160 \ 500, STR$(n)
_SAVEIMAGE _STARTDIR$ + "/build/ux-scale-2x.png", two: _SAVEIMAGE _STARTDIR$ + "/build/ux-scale-1x.png", one

UX_set_scale 1.5
UX_size 360, 240: settle
check "1.5x: the box is 90 x 33", UX_box&("box", 2) = 90 AND UX_box&("box", 3) = 33, STR$(UX_box&("box", 2)) + STR$(UX_box&("box", 3))
check "1.5x: text drawn (a font face for it)", UX_box&("p", 3) >= 22, STR$(UX_box&("p", 3))
_SAVEIMAGE _STARTDIR$ + "/build/ux-scale-1.5x.png", UX_image&

UX_set_scale 1
UX_size 240, 160: settle
again = _COPYIMAGE(UX_image&, 32)
n = differ&(one, again)
check "back to 1x: as it was (" + _TRIM$(STR$(n)) + " px differ)", n = 0, STR$(n)
UX_free

' -- a window's x= / y= grow with the scale; the inspector shows px as written
UX_set_scale 2
f = UX_load_string%("<style>#w { width: 50px; }</style><panel id=W title=T x=30 y=20 open><div id=w>A</div></panel>")
UX_size 400, 300: settle
check "2x: a window at x=30 y=20 is at 60, 40", UX_box&("div.ux-window", 0) = 60 AND UX_box&("div.ux-window", 1) = 40, STR$(UX_box&("div.ux-window", 0)) + STR$(UX_box&("div.ux-window", 1))
r = UX_el_props$(UX_el_at&(UX_box&("w", 0) + 2, UX_box&("w", 1) + 2), 0)
check "the inspector: width 50px (not dp)", INSTR(r, "width" + CHR$(9) + "50px") > 0, r
UX_free
UX_set_scale 1

_FREEIMAGE one: _FREEIMAGE two: _FREEIMAGE again
_DEST _CONSOLE
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 99

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB settle ' draw until nothing changes (fonts are asked for, then drawn)
    DIM j AS LONG
    FOR j = 1 TO 6
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

' pixels of a (w x h) whose 2 x 2 block in b (2w x 2h) differs - its top left and bottom right
' corners both (text centred in its line lands a whole pixel lower at 2x where 1x rounded half
' a pixel away: one of the two still matches)
FUNCTION differ_doubled& (a AS LONG, b AS LONG)
    DIM x AS LONG, y AS LONG, n AS LONG, c AS _UNSIGNED LONG, os AS LONG
    os = _SOURCE
    FOR y = 0 TO _HEIGHT(a) - 1
        FOR x = 0 TO _WIDTH(a) - 1
            _SOURCE a: c = POINT(x, y) AND &HFFFFFF
            _SOURCE b
            IF (POINT(2 * x, 2 * y) AND &HFFFFFF) <> c _ANDALSO (POINT(2 * x + 1, 2 * y + 1) AND &HFFFFFF) <> c THEN n = n + 1
        NEXT
    NEXT
    _SOURCE os
    differ_doubled& = n
END FUNCTION

FUNCTION differ& (a AS LONG, b AS LONG)
    DIM x AS LONG, y AS LONG, n AS LONG, os AS LONG, c AS _UNSIGNED LONG
    os = _SOURCE
    FOR y = 0 TO _HEIGHT(a) - 1
        FOR x = 0 TO _WIDTH(a) - 1
            _SOURCE a: c = POINT(x, y) AND &HFFFFFF
            _SOURCE b: IF (POINT(x, y) AND &HFFFFFF) <> c THEN n = n + 1
        NEXT
    NEXT
    _SOURCE os
    differ& = n
END FUNCTION

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
