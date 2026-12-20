' UX-CHECK.BAS - ux-check (UX_check$ / UX_check_fix$) on TEST/source/bad.html and the samples.
' Run from TEST/. Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM r AS STRING, fx AS STRING
r = UX_check$(_STARTDIR$ + "/source/bad.html")
check "display: grid, with the fix named", INSTR(r, "line 5: display: grid is not supported: use flex rows") > 0, r
check "calc()", INSTR(r, "line 6: width: calc(100% - 8px) is not supported") > 0, r
check "a pseudo-element, said once", INSTR(r, "line 7: p::before: pseudo-elements") > 0 AND INSTR(r, "content is not supported") = 0, r
check "a pseudo-class RmlUi never sets", INSTR(r, "line 8: a:visited: :visited never matches") > 0, r
check "a web font", INSTR(r, "line 9: font-family: Arial") > 0, r
check "an unknown property (RmlUi's parser)", INSTR(r, "line 9: colour is not supported") > 0, r
check "an unknown colour: the host may give it", INSTR(r, "line 10: color: brandish") > 0 AND INSTR(r, "UX_host_color") > 0, r
check "onclick=", INSTR(r, "line 13: onclick= does not run") > 0, r
check "<video>", INSTR(r, "line 14: <video> not supported") > 0, r
check "<script> (once)", INSTR(r, "line 17: <script>") > 0 AND INSTR(INSTR(r, "line 17: <script>") + 1, r, "line 17: <script>") = 0, r
check "the kit's ux.css is not checked", INSTR(r, "ux.css") = 0, r
r = UX_check$(_STARTDIR$ + "/../SAMPLES/plasma.html")
check "plasma.html: nothing (its colour field is a COLOR now; plasma.css checked too)", r = "", r
r = UX_check$(_STARTDIR$ + "/../SAMPLES/layout-flex.html")
check "layout-flex.html: nothing", r = "", r
r = UX_check$(_STARTDIR$ + "/source/missing.html")
check "a missing file: UX_LAST_ERROR", r = "" AND INSTR(UX_LAST_ERROR, "cannot read") > 0, UX_LAST_ERROR
fx = UX_check_fix$(".a { display:grid; gap: 4px } .b { display: inline-grid }")
check "--fix: grids -> flex rows, marked", INSTR(fx, ".a { display: flex; flex-wrap: wrap /* ux-check --fix: was display: grid */; gap: 4px }") > 0 AND INSTR(fx, "was display: inline-grid") > 0, fx
r = UX_check$(_STARTDIR$ + "/source/css.html")
check "box-shadow / filter: RmlUi reads them, nothing draws them - said once", INSTR(r, "line 4: box-shadow is not drawn") > 0 AND INSTR(r, "line 5: filter is not drawn") > 0 AND INSTR(r, "<style>") = 0, r
check "outline: what to use instead", INSTR(r, "line 6: outline is not supported: a border") > 0, r
check ":root with variables, a CSS color name, rgba(): nothing", INSTR(r, "line 3:") = 0 AND INSTR(r, "line 7:") = 0 AND INSTR(r, "line 8:") = 0, r
UX_shutdown

PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
