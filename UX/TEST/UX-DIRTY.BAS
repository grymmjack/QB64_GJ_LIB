' UX-DIRTY.BAS - a frame draws again only the part of the form that changed. After each step
' of a long session (the mouse over every control, clicks, tabs, the wheel, typing, random
' values, a canvas repainted) the picture must be exactly what drawing the whole form gives,
' at 1x and 2x; and UX_dirty& must say where the change was. Prints PASS / FAIL lines; exit
' code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED lastD(3) AS LONG, fails AS LONG, ref AS LONG, steps AS LONG, partial AS LONG, worst AS LONG, worstAt AS STRING
DIM k AS LONG, f AS LONG, scl AS SINGLE, w AS LONG, h AS LONG, x AS LONG, y AS LONG, n AS LONG
DIM d AS LONG, i AS LONG, t AS STRING, c AS LONG, pic AS LONG, rr AS INTEGER

_DEST _NEWIMAGE(640, 480, 32)
ENVIRON "UX_THEME=": ENVIRON "UX_SCALE="
check "UX_start%", UX_start% <> 0, ""
uxr_set_time 1 ' (the clock stands: a transition looks the same in both pictures)

FOR k = 1 TO 2
    scl = k: UX_set_scale scl
    w = 480 * scl: h = 600 * scl
    f = UX_load%(UX_HOME + "/SAMPLES/CONTROLS/all-controls.html")
    check "all-controls.html loads at" + STR$(scl) + "x", f > 0, UX_LAST_ERROR
    UX_size w, h
    ref = _NEWIMAGE(w, h, 32): _DONTBLEND ref
    steps = 0: partial = 0: worst = 0: worstAt = ""
    settle "first"

    ' each tab's page: the mouse over all of it (every control's hover look comes and goes),
    ' clicks down the page, the wheel down and up
    t = "TEXT BUTTONS CHOICES NUMBERS TYPING PICKERS DATA PICTURES GROUPS WINDOWS MOUSE LOGIC"
    DO WHILE LEN(t)
        i = INSTR(t, " "): IF i = 0 THEN i = LEN(t) + 1
        UX_set "GROUP", LEFT$(t, i - 1): settle "tab " + LEFT$(t, i - 1)
        FOR y = 4 TO h - 4 STEP 29 * scl
            FOR x = 4 TO w - 4 STEP 53 * scl
                UX_mouse x, y, 0: settle "hover" + STR$(x) + STR$(y) + " on " + LEFT$(t, i - 1)
            NEXT
        NEXT
        FOR y = 60 * scl TO h - 10 STEP 41 * scl
            UX_mouse w \ 3, y, 1: settle "click" + STR$(y) + " on " + LEFT$(t, i - 1)
            UX_mouse w \ 3, y, 0: settle "let go" + STR$(y)
        NEXT
        UX_mouse w \ 2, h \ 2, 0
        FOR d = 1 TO 3: UX_wheel 3: settle "wheel down": NEXT
        FOR d = 1 TO 3: UX_wheel -3: settle "wheel up": NEXT
        t = MID$(t, i + 1)
    LOOP
    ' values from the program: some at random, then typing into the focused field
    FOR i = 1 TO 6
        UX_set_values UX_random_values$(60, i): settle "random values" + STR$(i)
    NEXT
    t = "HELLO"
    FOR i = 1 TO LEN(t): c = UX_key%(ASC(t, i)): settle "typing": NEXT
    check STR$(scl) + "x: every one of" + STR$(steps) + " frames is the whole form's picture (worst" + STR$(worst) + " px)", worst = 0, worstAt
    check STR$(scl) + "x: most frames drew only a part (" + _TRIM$(STR$(partial)) + " of" + STR$(steps) + ")", partial * 2 > steps, STR$(partial)
    _FREEIMAGE ref
    UX_free
NEXT

' UX_dirty&: a change in one place is reported there, and nothing when nothing changed
UX_set_scale 1
f = UX_load_string%("<style>body { padding: 0; } #a, #b { display: block; width: 200px; height: 20px; background-color: #202020; }" + _
    " #b { margin-top: 200px; }</style><div id=a>{W}</div><div id=b>{V}</div><input type=hidden name=V value=1><input type=hidden name=W value=1>")
UX_size 300, 300
ref = _NEWIMAGE(300, 300, 32): _DONTBLEND ref
settle "load"
n = UX_draw%
check "nothing changed: UX_draw% FALSE, UX_dirty&(2) = 0, UX_put_changed% FALSE", n = 0 _ANDALSO UX_dirty&(2) = 0 _ANDALSO UX_put_changed%(0, 0) = 0, STR$(n) + STR$(UX_dirty&(2))
UX_set "V", "2": n = UX_draw%
UX_set "V", "3": n = UX_draw%
check "two changes in #b, two draws: the part to put is about #b", UX_dirty&(1) >= 200 _ANDALSO UX_dirty&(1) <= 222 _ANDALSO UX_dirty&(3) <= 40 _ANDALSO UX_dirty&(2) < 300, _
    STR$(UX_dirty&(0)) + STR$(UX_dirty&(1)) + STR$(UX_dirty&(2)) + STR$(UX_dirty&(3))
rr = UX_put_changed%(0, 0)
UX_set "V", "4444444444": n = UX_draw%
UX_set "W", "5555555555": n = UX_draw%
check "then #b and #a: the part to put spans both", UX_dirty&(1) <= 2 _ANDALSO UX_dirty&(1) + UX_dirty&(3) >= 220, STR$(UX_dirty&(1)) + STR$(UX_dirty&(3))
check "... as two boxes, not one around both", UX_dirty_box&(-1, 0) = 2 _ANDALSO UX_dirty_box&(0, 3) + UX_dirty_box&(1, 3) < 80, STR$(UX_dirty_box&(-1, 0))
check "UX_put_changed% puts it once", UX_put_changed%(0, 0) <> 0 _ANDALSO UX_put_changed%(0, 0) = 0, ""

UX_free
_FREEIMAGE ref

' a canvas repainted in place: its part is drawn again, and the picture is right
f = UX_load_string%("<style>body { padding: 0; } p { height: 100px; }</style><p>ABOVE</p><canvas name=PIC width=40 height=30></canvas><p>BELOW {V}</p><input type=hidden name=V value=1>")
UX_size 300, 300
ref = _NEWIMAGE(300, 300, 32): _DONTBLEND ref
pic = _NEWIMAGE(40, 30, 32)
_DEST pic: CLS , _RGB32(200, 0, 0): _DEST 0
UX_canvas "PIC", pic
steps = 0: partial = 0: worst = 0
settle "the canvas filled"
FOR i = 1 TO 5
    _DEST pic: LINE (i * 5, 3)-STEP(4, 20), _RGB32(0, 40 * i, 255), BF: _DEST 0
    UX_canvas "PIC", pic: settle "canvas painted" + STR$(i)
    check "canvas painted" + STR$(i) + ": drawn again about the canvas only", lastD(1) >= 90 _ANDALSO lastD(3) <= 40 _ANDALSO lastD(2) <= 60, _
        STR$(lastD(0)) + STR$(lastD(1)) + STR$(lastD(2)) + STR$(lastD(3))
NEXT
check "the canvas: every frame the whole form's picture (worst" + STR$(worst) + " px)", worst = 0 _ANDALSO steps >= 5, worstAt + STR$(steps)
UX_free

_DEST _CONSOLE
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

' frames as the program draws them (only what changed) until nothing changes, and only the
' changed part put on a screen of its own (UX_put_changed%), never cleared; then the whole
' form drawn: the screen must be that picture
SUB settle (what AS STRING)
    DIM j AS LONG, r AS INTEGER, m AS _MEM, n AS LONG, rr AS LONG, drawn AS INTEGER, od AS LONG
    FOR j = 1 TO 8
        r = UX_draw%
        IF r = 0 THEN EXIT FOR
        drawn = -1: steps = steps + 1
    NEXT
    IF drawn = 0 THEN EXIT SUB
    FOR j = 0 TO 3: lastD(j) = UX_dirty&(j): NEXT
    IF lastD(2) * lastD(3) < _WIDTH(UX_image&) * _HEIGHT(UX_image&) THEN partial = partial + 1
    od = _DEST: _DEST ref: rr = UX_put_changed%(0, 0): _DEST od
    m = _MEMIMAGE(UX_image&)
    rr = uxr_form_render(UX_FORMS(UX_CUR).id, m.OFFSET, _WIDTH(UX_image&), _HEIGHT(UX_image&), -1)
    _MEMFREE m
    uxr_form_pending_clear UX_FORMS(UX_CUR).id ' (that whole draw was the test's, not a change to put)
    n = differ&(ref, UX_image&)
    IF n > worst THEN worst = n: worstAt = what: _SAVEIMAGE _STARTDIR$ + "/build/ux-dirty-got.png", ref: _SAVEIMAGE _STARTDIR$ + "/build/ux-dirty-want.png", UX_image&
END SUB

FUNCTION differ& (a AS LONG, b AS LONG)
    DIM ma AS _MEM, mb AS _MEM, o AS _OFFSET, e AS _OFFSET, n AS LONG
    ma = _MEMIMAGE(a): mb = _MEMIMAGE(b)
    IF ma.SIZE <> mb.SIZE THEN differ& = -1: EXIT FUNCTION
    e = ma.SIZE
    FOR o = 0 TO e - 4 STEP 4
        IF _MEMGET(ma, ma.OFFSET + o, _UNSIGNED LONG) <> _MEMGET(mb, mb.OFFSET + o, _UNSIGNED LONG) THEN n = n + 1
    NEXT
    _MEMFREE ma: _MEMFREE mb
    differ& = n
END FUNCTION

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
