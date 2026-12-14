' UX-HOST.BAS - the host functions through UX-HOST-DEFAULT (its UX_let table): var() and
' --ux-* from the host, colour names, expression names, host-value= both ways, status=,
' action=. Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM f AS LONG, html AS STRING, s AS STRING, k AS LONG
_DEST _NEWIMAGE(320, 240, 32)
UX_let "W", "480"            ' an expression name: max="{W / 2}"
UX_let "ux-bg", "#102030"    ' the host's theme onto the library's --ux-bg
UX_let "panel", "#203040"    ' var(--panel), not defined by the form
UX_let "brand", "#FF8800"    ' a colour name
UX_let "FG", "7"             ' host-value="FG"
UX_let "SNAP", "0"           ' host-value="SNAP"
html = "<style>body { padding: 0px; } div { height: 20px; }</style>" + _
       "<div id=o>{W / 2}</div>" + _
       "<div id=p style='background-color: var(--panel)'></div>" + _
       "<div id=c style='background-color: brand'></div>" + _
       "<div id=q style='color: nosuch'>?</div>" + _
       "<div><input id=fg type=range name=PEN host-value=FG min=0 max=20 value=3></div>" + _
       "<div><input id=sn type=checkbox host-value=SNAP></div>" + _
       "<div id=st status='SNAP TO THE GRID'>HOVER</div>" + _
       "<div><button id=go action=frobnicate>GO</button></div>" + _
       "<div><input type=range name=SPEED min=0 max=100 value=40></div>"
f = UX_load_string%(html)
check "loads", f > 0, UX_LAST_ERROR
UX_size 320, 240
k = UX_draw%
check "expression name W from the host: {W / 2} = 240", rml$("o") = "240", rml$("o")
check "--ux-bg from the host", px(1, 1) = _RGB32(&H10, &H20, &H30), HEX$(px(1, 1))
check "var(--panel) from the host", boxpx("p") = _RGB32(&H20, &H30, &H40), HEX$(boxpx("p"))
check "colour name brand from the host", boxpx("c") = _RGB32(&HFF, &H88, &H00), HEX$(boxpx("c"))
check "an unknown colour is reported", INSTR(UX_report$, "colour nosuch is not known") > 0, UX_report$
check "host-value=FG: the host's 7, not the form's 3", UX_num#("PEN") = 7, UX_get$("PEN")
s = UX_values$
check "UX_values$ leaves out the host's (W, FG, SNAP)", INSTR(s, "SPEED=40") > 0 AND INSTR(s, "PEN=") = 0 AND INSTR(s, "W=") = 0 AND INSTR(s, "SNAP") = 0, s

click "sn"
s = polled$ ' UX_poll% writes host-value= changes through
check "host-value=SNAP clicked: written to the host", UX_let_get$("SNAP", k) = "-1", UX_let_get$("SNAP", k)
UX_let "FG", "12"
UX_host_refresh
k = UX_draw%
check "UX_host_refresh: PEN follows the host's FG", UX_num#("PEN") = 12, UX_get$("PEN")

hover "st"
check "status= while hovered", UX_STATUS = "SNAP TO THE GRID", UX_STATUS
hover "o"
check "status cleared off it", UX_STATUS = "", UX_STATUS

click "go"
check "action=frobnicate -> ACTION, value the action", polled$ = "ACTION GO frobnicate", ""

UX_free
UX_let "W", "100" ' forgets the kept answer
f = UX_load_string%("<div id=o>{W / 2}</div>")
k = UX_draw%
check "a changed UX_let is asked again: {W / 2} = 50", rml$("o") = "50", rml$("o")
UX_free
UX_shutdown

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

FUNCTION rml$ (eid AS STRING)
    rml$ = uxr_form_rml$(UX_FORMS(UX_current%).id, eid + CHR$(0))
END FUNCTION

FUNCTION px~& (x AS LONG, y AS LONG)
    DIM s AS LONG
    s = _SOURCE: _SOURCE UX_image&: px~& = POINT(x, y): _SOURCE s
END FUNCTION

FUNCTION boxpx~& (eid AS STRING) ' the pixel in the middle of an element
    DIM id AS LONG
    id = UX_FORMS(UX_current%).id
    boxpx~& = px(uxr_form_box(id, eid + CHR$(0), 0) + uxr_form_box(id, eid + CHR$(0), 2) \ 2, uxr_form_box(id, eid + CHR$(0), 1) + uxr_form_box(id, eid + CHR$(0), 3) \ 2)
END FUNCTION

' every waiting event as "KIND TARGET VALUE" (the last one, FOCUS skipped)
FUNCTION polled$
    DIM r AS STRING, n AS STRING
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_FOCUS THEN _CONTINUE
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: n = "CHANGE"
            CASE UX_EV_CLICK: n = "CLICK"
            CASE UX_EV_ACTION: n = "ACTION"
            CASE ELSE: n = "KIND" + STR$(UX_EVENT.kind)
        END SELECT
        r = n + " " + UX_EVENT.target
        IF LEN(UX_EVENT.value) THEN r = r + " " + UX_EVENT.value
    LOOP
    polled$ = r
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB hover (eid AS STRING)
    DIM id AS LONG, r AS STRING
    id = UX_FORMS(UX_current%).id
    UX_mouse uxr_form_box(id, eid + CHR$(0), 0) + 2, uxr_form_box(id, eid + CHR$(0), 1) + 2, 0
    r = polled$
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
