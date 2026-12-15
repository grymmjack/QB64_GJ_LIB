' UX-INSPECT.BAS - the inspector (UX-INSPECT.BI/BM) and its API (UX_tree$, UX_el_at&,
' UX_el_props$, UX_el_set%, UX_focused$): a target form's elements, a pick, its styles,
' a style set live (the box changes), taken away again, Enter in the fields = SET.
' Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
'$INCLUDE:'../UX-INSPECT.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM dest AS LONG, t AS LONG, s AS STRING, n AS LONG, k AS LONG, x AS LONG, y AS LONG
DIM w0 AS LONG, pr AS STRING
dest = _NEWIMAGE(400, 300, 32)
_DEST dest
t = UX_load_string%("<style>body { padding: 4px; } #box { width: 50px; height: 20px; background: #336699; }</style>" + _
                    "<div id='outer' class='wrap'><div id='box' class='a b'></div>" + _
                    "<input type='text' name='TAG' value='x'></div>")
UX_size 300, 200
k = UX_draw%
s = UX_tree$
check "UX_tree$ lists the elements", INSTR(s, CHR$(9) + "div#outer.wrap" + CHR$(9)) > 0 AND INSTR(s, CHR$(9) + "div#box.a.b" + CHR$(9)) > 0, s
n = 0
DO
    n = n + 1
    IF LEN(UXI_line$(s, n)) = 0 THEN n = 0: EXIT DO
    IF UXI_field$(UXI_line$(s, n), 3) = "div#box.a.b" THEN EXIT DO
LOOP
check "div#box is an element, one deeper than #outer", n > 0 _ANDALSO VAL(UXI_field$(UXI_line$(s, n), 2)) = VAL(UXI_field$(UXI_line$(s, n - 1), 2)) + 1, STR$(n)
x = VAL(UXI_field$(UXI_line$(s, n), 4)): y = VAL(UXI_field$(UXI_line$(s, n), 5))
w0 = VAL(UXI_field$(UXI_line$(s, n), 6))
check "its box: 50 x 20", w0 = 50 AND VAL(UXI_field$(UXI_line$(s, n), 7)) = 20, UXI_line$(s, n)
check "UX_el_at& finds it", UX_el_at&(x + 5, y + 5) = n, STR$(UX_el_at&(x + 5, y + 5))
check "UX_el_at& off the form: 0", UX_el_at&(-5, -5) = 0, STR$(UX_el_at&(-5, -5))
pr = UX_el_props$(n, 0)
check "UX_el_props$: width 50px, its own (L); color inherited (C)", INSTR(pr, "width" + CHR$(9) + "50px" + CHR$(9) + "L") > 0 AND INSTR(pr, "color" + CHR$(9)) > 0 AND INSTR(pr, CHR$(9) + "C" + CHR$(10)) > 0, pr
check "no defaults unless asked", INSTR(pr, CHR$(9) + "D" + CHR$(10)) = 0 AND INSTR(UX_el_props$(n, -1), CHR$(9) + "D" + CHR$(10)) > 0, ""
check "UX_el_set% width 120px", UX_el_set%(n, "width", "120px"), ""
k = UX_draw%
check "the box is 120 wide now, its own value (L)", VAL(UXI_field$(UXI_line$(UX_tree$, n), 6)) = 120 AND INSTR(UX_el_props$(n, 0), "width" + CHR$(9) + "120px" + CHR$(9) + "L") > 0, UXI_line$(UX_tree$, n)
check "a value that is no value: not taken", UX_el_set%(n, "width", "banana") = 0, ""
check "'' takes it away: 50 again", UX_el_set%(n, "width", ""), ""
k = UX_draw%
check "  (the box)", VAL(UXI_field$(UXI_line$(UX_tree$, n), 6)) = 50, UXI_line$(UX_tree$, n)
check "UX_focused$: none", UX_focused$ = "", UX_focused$
k = UX_focus%("[name=TAG]")
check "UX_focused$ = TAG after UX_focus%", UX_focused$ = "TAG", UX_focused$
UX_blur

' ---- the inspector form ----
UXI_open t
check "UXI_open makes the inspector's form", UXI.frm > 0 AND UXI.frm <> t, STR$(UXI.frm)
UX_use UXI.frm: UX_size 260, 400: k = UX_draw%
check "it lists the elements (EL options)", INSTR(UX_text$("[data-list=EL]"), "div#box.a.b") > 0, LEFT$(UX_text$("[data-list=EL]"), 300)
UXI_pick x + 5, y + 5
check "UXI_pick picks #box", UXI.sel = n AND UXI.want, STR$(UXI.sel)
UXI_tick
UX_use UXI.frm: k = UX_draw%
check "  the form made again: EL = it, its styles listed", UX_get$("EL") = _TRIM$(STR$(n)) AND INSTR(UX_text$("[data-list=PROP]"), "width: 50px") > 0, UX_get$("EL") + " / " + LEFT$(UX_text$("[data-list=PROP]"), 300)
check "  BOX tells its size", INSTR(UX_get$("BOX"), "50 x 20") > 0, UX_get$("BOX")
UX_set "PNAME", "height": UX_set "PVAL", "33px"
k = UX_focus%("[name=PVAL]")
check "Enter in VALUE = SET", UXI_key%(13), ""
UX_use t: k = UX_draw%
check "  the target's box is 33 high", VAL(UXI_field$(UXI_line$(UX_tree$, n), 7)) = 33, UXI_line$(UX_tree$, n)
UXI_tick
UX_use UXI.frm: k = UX_draw%
check "  the fields kept, VALUE has the keyboard again", UX_get$("PNAME") = "height" AND UX_focused$ = "PVAL", UX_get$("PNAME") + " / " + UX_focused$
check "  STATUS says it", INSTR(UX_get$("STATUS"), "height: 33px") > 0, UX_get$("STATUS")
UXI_close
check "UXI_close frees its form", UXI.frm = 0, ""
UX_use t: UX_free
UX_shutdown
SYSTEM fails

uxTestErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "ON LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 99

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-INSPECT.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
