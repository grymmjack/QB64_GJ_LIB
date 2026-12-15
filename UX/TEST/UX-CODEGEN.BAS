' UX-CODEGEN.BAS - UX-GEN.BM (ux-gen --bi / --bm): source/gen.html's values as QB64 code.
' The code it makes now = golden/QAGEN.BI + QAGEN.BM (UX_TEST_UPDATE=1 rewrites them), and
' this program includes those: they compile, and QAGEN_get / QAGEN_put move the values.
' Names that are QB64 words get _V (COLOR, width); the form's own renames (my-name, 2X) hold.
' Run from TEST/. Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
'$INCLUDE:'golden/QAGEN.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG, update AS INTEGER, golden AS STRING
DIM f AS LONG, src AS STRING, v AS QAGEN_VALUES
update = ENVIRON$("UX_TEST_UPDATE") = "1"
golden = _STARTDIR$ + "/golden/"
src = _STARTDIR$ + "/source/gen.html"
_DEST _NEWIMAGE(320, 240, 32)
IF UX_start% = 0 THEN _DEST _CONSOLE: PRINT "UX_start% failed: "; UX_LAST_ERROR: SYSTEM 99
f = UX_load%(src)
IF f = 0 THEN _DEST _CONSOLE: PRINT "gen.html did not load: "; UX_LAST_ERROR: SYSTEM 99

' -- the code made now is the code this program was built with
same_text "QAGEN.BI", UX_gen_bi$("", src)
same_text "QAGEN.BM", UX_gen_bm$("", src)
check "a prefix of its own: TYPE MINE_VALUES, CONST MINE_SPEED, SUB MINE_get", INSTR(UX_gen_bi$("mine", src), "TYPE MINE_VALUES") > 0 AND INSTR(UX_gen_bi$("mine", src), "CONST MINE_SPEED") > 0 AND INSTR(UX_gen_bm$("mine", src), "SUB MINE_get (v AS MINE_VALUES)") > 0, ""
check "QB64 words get _V: COLOR_V, WIDTH_V", INSTR(UX_gen_bi$("", src), "COLOR_V AS STRING") > 0 AND INSTR(UX_gen_bi$("", src), "WIDTH_V AS DOUBLE") > 0, ""
check "UX_gen_field$: my-name MY_NAME, 2X N2X, line LINE_V, a_b A_B", UX_gen_field$("my-name") = "MY_NAME" AND UX_gen_field$("2X") = "N2X" AND UX_gen_field$("line") = "LINE_V" AND UX_gen_field$("a_b") = "A_B", UX_gen_field$("2X")
check "the form's id names it: QAGEN_FORM_ID", QAGEN_FORM_ID = UX_form_id$, UX_form_id$

' -- the generated code at work
QAGEN_get v
check "QAGEN_get: SPEED 40, COLOR #FF8800, WIDTH 320, MY_NAME SKY 2, NOTE 123 (text), 2X -1, MODE ERASE", v.SPEED = 40 AND v.COLOR_V = "#FF8800" AND v.WIDTH_V = 320 AND v.MY_NAME = "SKY 2" AND v.NOTE = "123" AND v.V2X = -1 AND v.MODE = "ERASE", STR$(v.SPEED) + " " + v.COLOR_V + STR$(v.WIDTH_V) + " " + v.MY_NAME
v.SPEED = 75: v.MY_NAME = "HILLS": v.V2X = 0: v.MODE = "PAINT"
QAGEN_put v: settle
check "QAGEN_put: the form shows SPEED 75, my-name HILLS, 2X off, MODE PAINT", UX_num#(QAGEN_SPEED) = 75 AND UX_get$(QAGEN_MY_NAME) = "HILLS" AND UX_num#("v2X") = 0 AND UX_get$("MODE") = "PAINT", UX_values$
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

SUB same_text (file AS STRING, t AS STRING)
    DIM fh AS LONG, g AS STRING, p AS LONG
    IF update THEN
        fh = FREEFILE: OPEN golden + file FOR OUTPUT AS #fh: PRINT #fh, t;: CLOSE #fh
        EXIT SUB
    END IF
    g = UX_read_file$(golden + file)
    IF g = t THEN check file + " = golden (the code this test runs)", -1, "": EXIT SUB
    FOR p = 1 TO LEN(t) ' where they part
        IF MID$(t, p, 1) <> MID$(g, p, 1) THEN EXIT FOR
    NEXT
    check file + " = golden", 0, "differs at byte" + STR$(p) + ": ..." + MID$(t, p, 60)
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
'$INCLUDE:'../UX-GEN.BM'
'$INCLUDE:'golden/QAGEN.BM'
