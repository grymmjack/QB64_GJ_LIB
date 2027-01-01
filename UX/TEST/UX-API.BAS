' UX-API.BAS - the UX_ API: load, values both ways, events, idle frames, placement on the
' destination, reset, free, a load that fails. Prints PASS / FAIL lines; the exit code is
' the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM dest AS LONG, f AS LONG, html AS STRING, s AS STRING, k AS LONG, c AS _UNSIGNED LONG
dest = _NEWIMAGE(400, 300, 32)
_DEST dest
CLS , _RGB32(0, 0, 0)
html = "<style>body { padding: 4px; } div { height: 20px; }</style>" + _
       "<div><input id=spd type=range name=SPEED min=0 max=100 value=40></div>" + _
       "<div><input id=wr type=checkbox name=WRAP></div>" + _
       "<div><input id=nm type=text name=TAG value=a></div>" + _
       "<div><input id=ps type=number name=POS min=-1000 max=1000 value=500 random-min=0 random-max=10></div>" + _
       "<div id=o>{SPEED * 2}</div>" + _
       "<div><button id=go>GO</button><button id=ok action=submit>OK</button></div>"
f = UX_load_string%(html)
check "UX_load_string% gives a form", f > 0 AND UX_current% = f, STR$(f) + " " + UX_LAST_ERROR
check "UX_num#(SPEED) = 40, UX_get$ any case", UX_num#("SPEED") = 40 AND UX_get$("speed") = "40", UX_get$("SPEED")
UX_size 300, 200
check "the first frame draws", UX_draw%, ""
check "an idle frame draws nothing", UX_draw% = 0, ""
check "{SPEED * 2} = 80", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0)) = "80", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0))
_SOURCE UX_image&
c = POINT(1, 1)
check "the form's background is drawn", c = _RGB32(&H1E, &H1F, &H24), HEX$(c)
_SOURCE dest

UX_setn "SPEED", 55
k = UX_draw%
check "UX_setn SPEED 55 -> {SPEED * 2} = 110", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0)) = "110", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0))

' another look: the values and what UX_html% put in stay
k = UX_html%("o", "<b id=in1>ONE</b>"): k = UX_html%("o", "<b id=in2>TWO</b>"): k = UX_html%("in2", "<i id=in3>THREE</i>")
UX_restyle: k = UX_draw%
check "UX_restyle keeps UX_html%'s content", uxr_form_rml$(UX_FORMS(f).id, "in3" + CHR$(0)) = "THREE", uxr_form_rml$(UX_FORMS(f).id, "o" + CHR$(0))
check "... the last one only", uxr_form_rml$(UX_FORMS(f).id, "in1" + CHR$(0)) = "", uxr_form_rml$(UX_FORMS(f).id, "in1" + CHR$(0))
check "... and the values", UX_num#("SPEED") = 55, UX_get$("SPEED")
DO WHILE UX_poll%: LOOP

click "wr"
check "click the checkbox -> UX_poll% CHANGE WRAP -1", polled$ = "CHANGE WRAP -1", ""
check "UX_changed$ = WRAP", UX_changed$ = "WRAP", ""
s = UX_values$
check "UX_values$ has SPEED=55 and WRAP=-1", INSTR(s, "SPEED=55" + CHR$(10)) > 0 AND INSTR(s, "WRAP=-1" + CHR$(10)) > 0, s
UX_set_values "SPEED=7" + CHR$(10) + "WRAP=0" + CHR$(10)
check "UX_set_values", UX_num#("SPEED") = 7 AND UX_num#("WRAP") = 0, UX_values$
UX_set "TAG", "A" + CHR$(10) + "B\n" + CHR$(13) + "C"
s = UX_values$
check "a value's line breaks stay on its line: TAG=A\nB\\n\rC", INSTR(s, "TAG=A\nB\\n\rC" + CHR$(10)) > 0, s
UX_set "TAG", "x"
UX_set_values s
check "and come back from UX_set_values", UX_get$("TAG") = "A" + CHR$(10) + "B\n" + CHR$(13) + "C", UX_get$("TAG")
check "UX_value_unesc$ keeps a lone \ (C:\DIR\x)", UX_value_unesc$("C:\DIR\x") = "C:\DIR\x", UX_value_unesc$("C:\DIR\x")
UX_reset
check "UX_reset: SPEED 40 again", UX_num#("SPEED") = 40, UX_get$("SPEED")
s = UX_random_values$(0, 7)
check "UX_random_values$ 0 %: SPEED stays 40, no text (TAG), no checkbox change", INSTR(s, "SPEED=40" + CHR$(10)) > 0 AND INSTR(s, "TAG=") = 0 AND INSTR(s, "WRAP=") = 0, s
s = UX_random_values$(100, 7)
k = VAL(MID$(s, INSTR(s, "SPEED=") + 6))
check "UX_random_values$ 100 %: SPEED in 0..100 on its step, nothing set yet", INSTR(s, "SPEED=") > 0 AND k >= 0 AND k <= 100 AND k = INT(k) AND UX_num#("SPEED") = 40, s
check "the same seed, the same values", UX_random_values$(100, 7) = s AND UX_random_values$(100, 8) <> s, s
check "random-min / -max: 0 % leaves POS at 500 (outside them)", INSTR(UX_random_values$(0, 7), "POS=500" + CHR$(10)) > 0, UX_random_values$(0, 7)
k = 0
FOR c = 1 TO 40
    s = UX_random_values$(25 + (c MOD 4) * 25, c)
    IF VAL(MID$(s, INSTR(s, "POS=") + 4)) < 0 OR VAL(MID$(s, INSTR(s, "POS=") + 4)) > 10 OR INSTR(s, "POS=") = 0 THEN k = k + 1
NEXT c
check "random-min / -max: 25..100 %, 40 seeds - POS always in 0..10 (clamped in from 500)", k = 0, STR$(k) + " outside: " + s
check "UX_attr$(spd, max) = 100", UX_attr$("spd", "max") = "100", UX_attr$("spd", "max")
UX_setn "SPEED", 66
check "UX_preset_save% writes a preset", UX_preset_save%(_STARTDIR$ + "/build/api-test.uxp", "a test preset"), ""
s = UX_preset_read$(_STARTDIR$ + "/build/api-test.uxp")
check "UX_preset_read$: the values, no note line", INSTR(CHR$(10) + s, CHR$(10) + "SPEED=66" + CHR$(10)) > 0 AND INSTR(s, ";") = 0, s
UX_reset
check "UX_preset_load% puts them back", UX_preset_load%(_STARTDIR$ + "/build/api-test.uxp") AND UX_num#("SPEED") = 66, UX_get$("SPEED")
check "UX_preset_load% of no file: FALSE", UX_preset_load%(_STARTDIR$ + "/build/no-such.uxp") = 0, ""
UX_reset
k = UX_draw%
click "spd"
check "a slider with focus is not typing", UX_typing% = 0, ""
click "nm"
check "a text field with focus is typing", UX_typing%, ""
k = UX_key%(98): k = UX_key%(-98)
UX_blur
check "UX_blur: not typing, the edit is a CHANGE", UX_typing% = 0 AND INSTR(polled_all$, "|" + _TRIM$(STR$(UX_EV_CHANGE)) + " TAG ab") > 0, UX_get$("TAG")
check "UX_focus%: the text field takes the keyboard again", UX_focus%("nm") AND UX_typing%, ""
UX_blur
check "UX_focus% of no such element: FALSE", UX_focus%("no-such-id") = 0 AND UX_typing% = 0, ""
click "go"
check "a plain button -> CLICK GO", polled$ = "CLICK GO", ""
check "still open", UX_result% = 0, ""
click "ok"
s = polled$
check "action=submit -> SUBMIT, UX_result% = UX_OK", s = "SUBMIT OK" AND UX_result% = UX_OK, s + STR$(UX_result%)

UX_place 10, 20
k = UX_draw%
_PUTIMAGE (10, 20), UX_image&
check "placed at 10, 20 on the destination", POINT(12, 22) = _RGB32(&H1E, &H1F, &H24) AND POINT(5, 5) = _RGB32(0, 0, 0), HEX$(POINT(12, 22))

UX_free
check "UX_free: no current form", UX_current% = 0 AND UX_num#("SPEED") = 0, ""
f = UX_load_string%("<style>body { padding: 4px; } div { height: 20px; }</style>" + _
    "<div class=row enable-if=ON><label>Y</label><input id=y type=checkbox name=Y></div>" + _
    "<div><input id=on type=checkbox name=ON></div>")
UX_size 200, 100: k = UX_draw%
click "y"
check "enable-if on a row: the checkbox inside is off while ON = 0", UX_num#("Y") = 0, UX_get$("Y")
UX_setn "ON", -1: k = UX_draw%
click "y"
check "and works once ON = -1", UX_num#("Y") = -1, UX_get$("Y")
UX_free
' value-if / checked-if (one way) and <meter> (a progress bar coloured by its region)
f = UX_load_string%("<div><input id=place type=text readonly value-if=S*2>" + _
    "<input id=hs type=checkbox disabled checked-if=S=80>" + _
    "<meter id=m min=0 max=100 low=30 high=70 optimum=100 value={S}></meter>" + _
    "<meter id=m2 min=10 max=20 value=15></meter><input type=number name=S value=5></div>")
UX_size 200, 100: k = UX_draw%
check "value-if: the field shows the expression", UX_attr$("#place", "value") = "10", UX_attr$("#place", "value")
check "checked-if: off while S <> 80", UX_attr$("#hs", "checked") = "", UX_attr$("#hs", "checked")
check "meter: a progress bar, value S - min", UX_attr$("#m", "value") = "5" AND UX_attr$("#m", "max") = "100", UX_attr$("#m", "value") + "/" + UX_attr$("#m", "max")
check "meter: below low with the optimum high = ux-poor", INSTR(UX_attr$("#m", "class"), "ux-poor") > 0 AND INSTR(UX_attr$("#m", "class"), "ux-good") = 0, UX_attr$("#m", "class")
check "a plain meter: value - min of max - min, its region's class", UX_attr$("#m2", "value") = "5" AND UX_attr$("#m2", "max") = "10" AND INSTR(UX_attr$("#m2", "class"), "ux-good") > 0, UX_attr$("#m2", "value") + "/" + UX_attr$("#m2", "max") + " " + UX_attr$("#m2", "class")
UX_setn "S", 50: k = UX_draw%
check "meter: between low and high = ux-fair", INSTR(UX_attr$("#m", "class"), "ux-fair") > 0 AND INSTR(UX_attr$("#m", "class"), "ux-poor") = 0, UX_attr$("#m", "class")
UX_setn "S", 80: k = UX_draw%
check "meter: in the optimum's region = ux-good", INSTR(UX_attr$("#m", "class"), "ux-good") > 0, UX_attr$("#m", "class")
check "value-if follows: 160", UX_attr$("#place", "value") = "160", UX_attr$("#place", "value")
check "checked-if follows: on", UX_attr$("#hs", "checked") = "checked", UX_attr$("#hs", "checked")
UX_free
f = UX_load%("no-such-form.html")
check "UX_load% of a missing file: 0 + UX_LAST_ERROR", f = 0 AND LEN(UX_LAST_ERROR) > 0, UX_LAST_ERROR
UX_shutdown

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

' every waiting event as "KIND TARGET VALUE" (the last one)
FUNCTION polled$
    DIM r AS STRING, n AS STRING
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_FOCUS THEN _CONTINUE
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: n = "CHANGE"
            CASE UX_EV_CLICK: n = "CLICK"
            CASE UX_EV_SUBMIT: n = "SUBMIT"
            CASE ELSE: n = "KIND" + STR$(UX_EVENT.kind)
        END SELECT
        r = n + " " + UX_EVENT.target
        IF LEN(UX_EVENT.value) THEN r = r + " " + UX_EVENT.value
    LOOP
    polled$ = r
END FUNCTION

' every waiting event as "KIND TARGET VALUE", joined by "|"
FUNCTION polled_all$
    DIM r AS STRING
    DO WHILE UX_poll%
        r = r + "|" + _TRIM$(STR$(UX_EVENT.kind)) + " " + UX_EVENT.target + " " + UX_EVENT.value
    LOOP
    polled_all$ = r
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE ' the test draws into an image; the report goes to the console
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB click (eid AS STRING)
    DIM cx AS LONG, cy AS LONG, id AS LONG, r AS INTEGER
    id = UX_FORMS(UX_current%).id
    cx = uxr_form_box(id, eid + CHR$(0), 0) + uxr_form_box(id, eid + CHR$(0), 2) \ 2
    cy = uxr_form_box(id, eid + CHR$(0), 1) + uxr_form_box(id, eid + CHR$(0), 3) \ 2
    UX_mouse cx, cy, 0
    UX_mouse cx, cy, 1
    UX_mouse cx, cy, 0
    r = UX_draw%
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
