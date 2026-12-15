' UX-SOURCE.BAS - forms declared in QB64 sources (TEST/source/): '$UX:INPUT lines as a
' default form, a '$UX:FORM block (+ inputs it leaves out), a sidecar NAME.html + NAME.css,
' a source with none. Run from TEST/. Prints PASS / FAIL lines; the exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM dir AS STRING, f AS LONG, k AS LONG, s AS STRING
_DEST _NEWIMAGE(400, 400, 32)
dir = _STARTDIR$ + "/source/"

' -- '$UX:INPUT lines
f = UX_from_source%(dir + "inputs.bas")
check "inputs.bas: a default form", f > 0, UX_LAST_ERROR
k = UX_draw%
IF LEN(ENVIRON$("UX_TEST_OUT")) THEN _SAVEIMAGE ENVIRON$("UX_TEST_OUT") + "/inputs.png", UX_image& ' (to look at)
s = UX_values$
check "RANGE 1 100 40 -> SPEED=40", UX_num#("SPEED") = 40, s
check "CHECK TRUE -> WRAP=-1", UX_num#("WRAP") = -1, s
check "NUMBER 0 10 3 1 -> STEPS=3", UX_num#("STEPS") = 3, s
check "SELECT FIRE|ICE -> PALETTE=FIRE", UX_get$("PALETTE") = "FIRE", s
check "RADIO A|B|C B -> MODE=B", UX_get$("MODE") = "B", s
check "COLOR #FF8800 -> TINT", UX_get$("TINT") = "#FF8800", s
check "TEXT " + CHR$(34) + "hi there" + CHR$(34) + " + a label -> CAPTION", UX_get$("CAPTION") = "hi there", s
check "KEY CTRL+Z -> UNDOKEY, a KEYBIND", UX_get$("UNDOKEY") = "CTRL+Z" AND INSTR(rmltext$, "ux-key-field") > 0, s
check "SWITCH FALSE -> SOFT=0", UX_num#("SOFT") = 0 AND INSTR(s, "SOFT=0") > 0, s
check "a name RmlUi keeps (SIZE) reads back as SIZE, not SIZE_", UX_num#("SIZE") = 9 AND INSTR(s, "SIZE=9") > 0 AND INSTR(s, "SIZE_") = 0, s
check "SELECT options with spaces, unquoted: LOOKS=TWO COLOURS", UX_get$("LOOKS") = "TWO COLOURS", s
check "SELECT A|B C|D D: BLEND=ADD", UX_get$("BLEND") = "ADD", s
check "SELECT with spaces, no default: the first", UX_get$("PLAIN") = "NORMAL", s
check "SELECT quoted: QUOTED=B C", UX_get$("QUOTED") = "B C", s
check "RADIO default with a space: WAY=LEFT SIDE", UX_get$("WAY") = "LEFT SIDE", s
check "a bad type is reported", INSTR(UX_report$, "WOBBLE is not a type") > 0, UX_report$
check "labels: the given one, else the name", INSTR(rmltext$, "WRAP AROUND") > 0 AND INSTR(rmltext$, "STEPS") > 0, ""
check "SECTION -> a disclosure", INSTR(rmltext$, "MOTION") > 0 AND INSTR(rmltext$, "LOOK") > 0, ""
check "UX_form_id$ = the source's name, INPUTS (presets are kept under it)", UX_form_id$ = "INPUTS", UX_form_id$
UX_free

' -- a '$UX:FORM block
f = UX_from_source%(dir + "block.bas")
check "block.bas: the FORM block", f > 0, UX_LAST_ERROR
k = UX_draw%
check "the block's control wins: SPEED=55", UX_num#("SPEED") = 55, UX_values$
check "{SPEED * 2} in the block = 110", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0)) = "110", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0))
check "an input the block leaves out stays a value: EXTRA=7", UX_num#("EXTRA") = 7, UX_values$
UX_free

' -- a sidecar
f = UX_from_source%(dir + "side.layer.bas")
check "side.layer.bas: side.html beside it", f > 0, UX_LAST_ERROR
k = UX_draw%
check "the sidecar's form, not the INPUT lines", UX_num#("FROM_SIDECAR") = -1 AND INSTR(UX_values$, "IGNORED") = 0, UX_values$
check "side.css applies", edgepx("box") = _RGB32(&H33, &H66, &H99), HEX$(edgepx("box"))
UX_free

' -- none
f = UX_from_source%(dir + "none.bas")
check "none.bas: 0 + why", f = 0 AND INSTR(UX_LAST_ERROR, "declares no form") > 0, UX_LAST_ERROR
f = UX_from_source%(dir + "missing.bas")
check "a missing file: 0 + why", f = 0 AND INSTR(UX_LAST_ERROR, "cannot read") > 0, UX_LAST_ERROR

' -- text without a file
s = uxr_source_text_form$("'$UX:INPUT GAIN RANGE 0 1 0.5" + CHR$(10) + CHR$(0), "T" + CHR$(0))
check "uxr_source_text_form: a form with GAIN", INSTR(s, "name=" + CHR$(34) + "GAIN" + CHR$(34)) > 0 AND INSTR(s, "value=" + CHR$(34) + "0.5") > 0, s
UX_shutdown

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

' the current form's document as RML (labels, summaries)
FUNCTION rmltext$
    rmltext$ = uxr_form_rml$(UX_FORMS(UX_current%).id, CHR$(0))
END FUNCTION

FUNCTION edgepx~& (eid AS STRING) ' a pixel just inside an element's right edge (past its content)
    DIM id AS LONG, sv AS LONG
    id = UX_FORMS(UX_current%).id
    sv = _SOURCE: _SOURCE UX_image&
    edgepx~& = POINT(uxr_form_box(id, eid + CHR$(0), 0) + uxr_form_box(id, eid + CHR$(0), 2) - 3, uxr_form_box(id, eid + CHR$(0), 1) + 2)
    _SOURCE sv
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
