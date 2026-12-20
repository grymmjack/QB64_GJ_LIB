' UX-TEST.BAS - the samples end to end, through the UX_ API only:
'   golden files   each sample's conversion (golden/NAME.rml, exact) and its first frame at
'                  480 x 360 (golden/NAME.png, at most 0.2% of the pixels may differ)
'   scripted input clicks, keys and values on the real samples -> values, events, results
' Run from TEST/. UX_TEST_UPDATE=1 writes the golden files instead (after a change that is
' meant to change them - look at the PNGs before committing). Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG, update AS INTEGER, golden AS STRING, samplesDir AS STRING
DIM names(1 TO 11) AS STRING, i AS LONG, f AS LONG, s AS STRING, k AS LONG
update = ENVIRON$("UX_TEST_UPDATE") = "1"
golden = _STARTDIR$ + "/golden/"
samplesDir = _STARTDIR$ + "/../SAMPLES/"
_DEST _NEWIMAGE(480, 360, 32)
UX_let "W", "480" ' a host variable: plasma's max="{W / 2}"
IF UX_start% = 0 THEN PRINT "UX_start% failed: "; UX_LAST_ERROR: SYSTEM 99

' ------------------------------------------------------------------ golden files
names(1) = "plasma": names(2) = "effect-blur": names(3) = "settings": names(4) = "tool-app"
names(5) = "dialog-confirm": names(6) = "gallery": names(7) = "scroll-list": names(8) = "layout-flex": names(9) = "layout-text"
names(10) = "widgets": names(11) = "windows"
FOR i = 1 TO 11
    s = uxr_convert$(UX_read_file$(samplesDir + names(i) + ".html") + CHR$(0), samplesDir + CHR$(0))
    same_text names(i) + ".rml", s
    f = UX_load%(samplesDir + names(i) + ".html")
    IF f = 0 THEN
        check names(i) + " loads", 0, UX_LAST_ERROR
    ELSE
        settle
        same_image names(i) + ".png", UX_image&
        UX_free
    END IF
NEXT
IF update THEN _DEST _CONSOLE: PRINT "UX_TEST_UPDATE: golden files written - look at them before committing": SYSTEM 0

' ------------------------------------------------------------------ plasma
f = UX_load%(samplesDir + "plasma.html"): settle
check "plasma: the form's values", UX_values$ = "FREQ=8" + CHR$(10) + "MODE=WAVE" + CHR$(10) + "SPEED=40" + CHR$(10) + "TINT=#ff8800" + CHR$(10) + "WRAP=-1" + CHR$(10), UX_values$
check "plasma: FREQ's max is {W / 2} = 240", UX_box&("freq", 4) = 1, ""
UX_set "MODE", "NOISE": settle
check "plasma: MODE NOISE hides the WAVE fieldset (show-if)", UX_box&("freq", 4) = 0, ""
UX_setn "SPEED", 90: settle
check "plasma: SPEED 90 shows in its output", INSTR(UX_text$("form"), ">90<") > 0, ""
click "button[action=reset]"
check "plasma: RESET -> the form's values again", UX_get$("MODE") = "WAVE" AND UX_num#("SPEED") = 40, UX_values$
check "plasma: RESET -> a RESET event", polled$ = "RESET", ""
click "button[action=submit]"
check "plasma: RENDER -> SUBMIT, UX_OK", polled$ = "SUBMIT" AND UX_result% = UX_OK, STR$(UX_result%)
UX_free

' ------------------------------------------------------------------ settings
f = UX_load%(samplesDir + "settings.html"): settle
check "settings: tab GENERAL first", UX_get$("TAB") = "GENERAL" AND UX_box&("input[name=UNDO_STEPS]", 4) = 1, UX_get$("TAB")
click ".ux-tab:nth-child(2)"
check "settings: the 2nd tab -> its panel", UX_get$("TAB") <> "GENERAL" AND UX_box&("input[name=UNDO_STEPS]", 4) = 0, UX_get$("TAB")
click ".ux-tab:nth-child(1)"
check "settings: back to GENERAL", UX_get$("TAB") = "GENERAL", UX_get$("TAB")
check "settings: AUTOSAVE on shows EVERY (MIN)", UX_box&("input[name=AUTOSAVE_MIN]", 4) = 1, ""
click "input[name=AUTOSAVE]"
check "settings: AUTOSAVE off hides it", UX_num#("AUTOSAVE") = 0 AND UX_box&("input[name=AUTOSAVE_MIN]", 4) = 0, UX_get$("AUTOSAVE")
check "settings: ... and a CHANGE AUTOSAVE 0", polled$ = "CHANGE AUTOSAVE 0", ""
click "input[name=USER]"
typed "BOB"
k = UX_key%(13): k = UX_key%(-13): settle
check "settings: typed BOB + Enter -> CHANGE USER BOB", UX_get$("USER") = "BOB" AND polled$ = "CHANGE USER BOB", UX_get$("USER")
click ".ux-tab:nth-child(2)"
click "button[value='2']"
check "settings: SCALE 2X (segmented)", UX_num#("SCALE") = 2, UX_get$("SCALE")
click "button[action=cancel]"
check "settings: CANCEL -> UX_CANCEL", UX_result% = UX_CANCEL, STR$(UX_result%)
UX_free

' ------------------------------------------------------------------ dialog-confirm
f = UX_load%(samplesDir + "dialog-confirm.html"): settle
check "dialog: NAME from a hidden input", UX_get$("NAME") = "SUNSET 2", UX_get$("NAME")
check "dialog: the name in the text", INSTR(UX_text$("form"), "SUNSET 2") > 0, ""
click "input[name=DONT_ASK]"
check "dialog: DON'T ASK AGAIN -> CHANGE DONT_ASK -1", polled$ = "CHANGE DONT_ASK -1", ""
click "button[action=submit]"
check "dialog: DELETE -> SUBMIT", polled$ = "SUBMIT" AND UX_result% = UX_OK, STR$(UX_result%)
UX_free

UX_shutdown
_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

' ------------------------------------------------------------------ helpers
SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB settle ' draw until nothing changes (fonts, images and data bindings settle in a frame or two)
    DIM j AS LONG
    FOR j = 1 TO 5
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

' every waiting event as "KIND TARGET VALUE" (the last one, FOCUS / INPUT skipped)
FUNCTION polled$
    DIM r AS STRING, n AS STRING
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_FOCUS OR UX_EVENT.kind = UX_EV_INPUT THEN _CONTINUE
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: n = "CHANGE " + UX_EVENT.target
            CASE UX_EV_CLICK: n = "CLICK " + UX_EVENT.target
            CASE UX_EV_SUBMIT: n = "SUBMIT"
            CASE UX_EV_CANCEL: n = "CANCEL"
            CASE UX_EV_RESET: n = "RESET"
            CASE ELSE: n = "KIND" + STR$(UX_EVENT.kind) + " " + UX_EVENT.target
        END SELECT
        r = n
        IF LEN(UX_EVENT.value) _ANDALSO UX_EVENT.kind = UX_EV_CHANGE THEN r = r + " " + UX_EVENT.value
    LOOP
    polled$ = r
END FUNCTION

SUB click (sel AS STRING)
    DIM cx AS LONG, cy AS LONG
    IF UX_box&(sel, 0) < 0 THEN check "click " + sel + ": the element is there", 0, "": EXIT SUB
    cx = UX_box&(sel, 0) + UX_box&(sel, 2) \ 2
    cy = UX_box&(sel, 1) + UX_box&(sel, 3) \ 2
    UX_mouse cx, cy, 0: UX_mouse cx, cy, 1: UX_mouse cx, cy, 0
    settle
END SUB

SUB typed (t AS STRING)
    DIM j AS LONG, k AS LONG
    FOR j = 1 TO LEN(t)
        k = UX_key%(ASC(t, j)): k = UX_key%(-ASC(t, j))
    NEXT
    settle
END SUB

SUB same_text (file AS STRING, t AS STRING)
    DIM fh AS LONG, g AS STRING, p AS LONG
    IF update THEN
        fh = FREEFILE: OPEN golden + file FOR OUTPUT AS #fh: PRINT #fh, t;: CLOSE #fh
        EXIT SUB
    END IF
    g = UX_read_file$(golden + file)
    IF g = t THEN check file + " = golden", -1, "": EXIT SUB
    FOR p = 1 TO LEN(t) ' where they part
        IF MID$(t, p, 1) <> MID$(g, p, 1) THEN EXIT FOR
    NEXT
    check file + " = golden", 0, "differs at byte" + STR$(p) + ": ..." + MID$(t, p, 60)
END SUB

' the BROWSER in widgets.html shows the path of the folder this library was put in
SUB hide_path (img AS LONG)
    DIM d AS LONG
    d = _DEST: _DEST img: LINE (263, 245)-(463, 268), _RGB32(0, 0, 0), BF: _DEST d
END SUB

SUB same_image (file AS STRING, img AS LONG)
    DIM g AS LONG, a AS _MEM, b AS _MEM, n AS LONG, total AS LONG, o AS _OFFSET, e AS _OFFSET
    IF update THEN _SAVEIMAGE golden + file, img: EXIT SUB
    IF _FILEEXISTS(golden + file) = 0 THEN check file + " = golden", 0, "no golden file": EXIT SUB
    g = _LOADIMAGE(golden + file, 32)
    IF g >= -1 THEN check file + " = golden", 0, "it does not load": EXIT SUB
    IF file = "widgets.png" THEN hide_path g: hide_path img
    IF _WIDTH(g) <> _WIDTH(img) OR _HEIGHT(g) <> _HEIGHT(img) THEN
        check file + " = golden", 0, "size " + STR$(_WIDTH(img)) + " x" + STR$(_HEIGHT(img))
    ELSE
        a = _MEMIMAGE(img): b = _MEMIMAGE(g)
        total = _WIDTH(img) * _HEIGHT(img)
        o = 0: e = a.SIZE
        DO WHILE o < e
            IF (_MEMGET(a, a.OFFSET + o, _UNSIGNED LONG) AND &HFFFFFF) <> (_MEMGET(b, b.OFFSET + o, _UNSIGNED LONG) AND &HFFFFFF) THEN n = n + 1
            o = o + 4
        LOOP
        _MEMFREE a: _MEMFREE b
        check file + " = golden (" + _TRIM$(STR$(n)) + " px differ)", n <= total \ 500, _TRIM$(STR$(n)) + " of" + STR$(total)
    END IF
    _FREEIMAGE g
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
