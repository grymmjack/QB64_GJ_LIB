' UX-EVENTS.BAS - a form's events: live INPUT then a committed CHANGE, clicks, actions
' (submit / cancel / reset / anything for the host), data-event-click statements.
' Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED id AS LONG, img AS LONG, fails AS LONG
DIM rml AS STRING, l AS STRING, ev AS STRING, i AS LONG, x AS LONG, y AS LONG
img = _NEWIMAGE(400, 300, 32)
id = uxr_form_new(400, 300)
rml = "<rml><head><style>" + _
      "body { font-family: QB64 16; font-size: 16px; color: #ffffff; display: block; padding: 4px; }" + _
      "div { display: block; height: 20px; } button { display: inline-block; width: 60px; height: 20px; margin-right: 4px; }" + _
      "input.checkbox { width: 16px; height: 16px; } input.text { width: 150px; height: 20px; }" + _
      "input.range { width: 200px; height: 12px; } input.range slidertrack { height: 12px; } input.range sliderbar { width: 8px; height: 12px; }" + _
      "input.range sliderarrowdec, input.range sliderarrowinc { width: 0; height: 0; }" + _
      "</style></head><body data-model='ux'>" + _
      "<div><input id='spd' type='range' min='0' max='100' data-value='speed' value='40'/></div>" + _
      "<div><input id='wr' type='checkbox' data-checked='wrap'/></div>" + _
      "<div><input id='ti' type='text' data-value='title' value='Hi'/></div>" + _
      "<div><button id='go'>GO</button><button id='ok' action='submit'>OK</button>" + _
      "<button id='rs' action='reset'>RESET</button><button id='zm' name='zoom' action='cmd:42'>Z</button>" + _
      "<button id='pl' data-event-click='speed = speed + 5'>+5</button><button id='no' action='cancel'>NO</button><button id='dis' disabled='disabled' data-event-click='speed = 77'>D</button></div>" + _
      "<div><span id='inner'>not clickable</span></div>" + _
      "<div id='LISTBOX' style='height: auto;'></div>" + _
      "</body></rml>"
IF uxr_form_load_rml(id, rml + CHR$(0), "events.rml" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3
ev = events$
check "no events after loading", ev = "", ev

' -- a range: live while held, committed on release
x = uxr_form_box(id, "spd" + CHR$(0), 0): y = uxr_form_box(id, "spd" + CHR$(0), 1) + 6
uxr_form_mouse id, x + 150, y, 0, 0
uxr_form_mouse id, x + 150, y, 1, 0
frames 1
uxr_form_mouse id, x + 170, y, 1, 0
frames 1
ev = events$
check "dragging the range: INPUT events, no CHANGE yet", LEFT$(ev, 12) = "INPUT SPEED " AND INSTR(ev, "CHANGE") = 0, ev
uxr_form_mouse id, x + 170, y, 0, 0
frames 1
ev = events$
check "letting go: CHANGE SPEED <value>", ev = "CHANGE SPEED " + uxr_value_str$(id, "speed" + CHR$(0)) + " |", ev

' -- a checkbox: CHANGE at once
click "wr": frames 1
ev = events$
check "checkbox: CHANGE WRAP -1", ev = "CHANGE WRAP -1 |", ev

' -- a text field: INPUT per key, CHANGE on Enter
click "ti": frames 1
ev = events$
check "clicking the field: FOCUS TITLE", ev = "FOCUS TITLE |", ev
i = uxr_form_keyhit(id, 20224, 0): i = uxr_form_keyhit(id, ASC("!"), 0): frames 1
ev = events$
check "typing: INPUT TITLE Hi!", ev = "INPUT TITLE Hi! |", ev
i = uxr_form_keyhit(id, 13, 0): frames 1
ev = events$
check "Enter: CHANGE TITLE Hi!", ev = "CHANGE TITLE Hi! |", ev

' -- buttons and actions
uxr_value_set_num id, "speed" + CHR$(0), 10: frames 1
click "go": frames 1: ev = events$
check "a plain button: CLICK GO", ev = "CLICK GO |", ev
click "pl": frames 1: ev = events$
check "data-event-click='speed = speed + 5' -> 15", uxr_value_num(id, "speed" + CHR$(0)) = 15, uxr_value_str$(id, "speed" + CHR$(0)) + " / " + ev
click "dis": frames 1: ev = events$
check "a disabled button: no event, its statement does not run", ev = "" AND uxr_value_num(id, "speed" + CHR$(0)) = 15, uxr_value_str$(id, "speed" + CHR$(0)) + " / " + ev
click "zm": frames 1: ev = events$
check "action='cmd:42': ACTION ZOOM cmd:42 (for the host)", ev = "ACTION ZOOM cmd:42 |", ev
click "rs": frames 1: ev = events$
check "action='reset': RESET, speed back to 40", LEFT$(ev, 5) = "RESET" AND uxr_value_num(id, "speed" + CHR$(0)) = 40, uxr_value_str$(id, "speed" + CHR$(0)) + " / " + ev
check "reset: wrap back to FALSE, title back to Hi", uxr_value_num(id, "wrap" + CHR$(0)) = 0 AND uxr_value_str$(id, "title" + CHR$(0)) = "Hi", uxr_value_str$(id, "wrap" + CHR$(0)) + " / " + uxr_value_str$(id, "title" + CHR$(0))
click "inner": frames 1: ev = events$
check "a click on plain text: no event", ev = "", ev
' the inside of an element, new
DIM h AS STRING, t0 AS DOUBLE
h = "<a id='R1' class='q'>ROW <b>" + UX_html_text$("a<b> & {c} 'd'") + "</b></a><button id='R2'>TWO</button>"
check "UX_html%: no such element", uxr_form_html&(id, "NOPE" + CHR$(0), h + CHR$(0)) = 0, ""
check "UX_html%: the element is there", uxr_form_html&(id, "LISTBOX" + CHR$(0), h + CHR$(0)) = 1, ""
frames 2
check "... its text is as it was given", INSTR(uxr_form_rml$(id, "R1" + CHR$(0)), "a&lt;b&gt; &amp; ") > 0 AND INSTR(uxr_form_rml$(id, "R1" + CHR$(0)), "{c}") > 0, uxr_form_rml$(id, "R1" + CHR$(0))
ev = events$: click "R2": frames 1: ev = events$
check "... a click in it: CLICK R2", ev = "CLICK R2 |", ev
click "R1": frames 1: ev = events$
check "... on a link: CLICK R1", ev = "CLICK R1 |", ev
h = "": FOR i = 1 TO 450: h = h + "<a id='L" + _TRIM$(STR$(i)) + "' class='q'><span>NAME " + STR$(i) + "</span><span>KEY</span><button id='S" + _TRIM$(STR$(i)) + "'>SET</button></a>": NEXT i
t0 = TIMER(.001): i = uxr_form_html&(id, "LISTBOX" + CHR$(0), h + CHR$(0)): frames 1
PRINT "INFO  450 rows in"; CLNG((TIMER(.001) - t0) * 1000); "ms"
check "450 rows: the last is there", i = 1 AND uxr_form_box(id, "L450" + CHR$(0), 1) > uxr_form_box(id, "L1" + CHR$(0), 1), ""
i = uxr_form_html&(id, "LISTBOX" + CHR$(0), CHR$(0)): frames 1: ev = events$
check "nothing in it again", i = 1 AND uxr_form_box(id, "L1" + CHR$(0), 0) = -1, ""
check "still open", uxr_form_result(id) = 0, STR$(uxr_form_result(id))
click "ok": frames 1: ev = events$
check "action='submit': SUBMIT, result 1", LEFT$(ev, 6) = "SUBMIT" AND uxr_form_result(id) = 1, ev + STR$(uxr_form_result(id))
click "no": frames 1: ev = events$
check "action='cancel': CANCEL, result 2", LEFT$(ev, 6) = "CANCEL" AND uxr_form_result(id) = 2, ev + STR$(uxr_form_result(id))

DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
    PRINT "LOG: "; l
LOOP
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

' every waiting event as "KIND TARGET VALUE |" (FOCUS dropped unless it is the only kind)
uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

FUNCTION events$
    DIM k AS LONG, s AS STRING, n AS STRING, focusOnly AS STRING, other AS LONG
    DO
        k = uxr_event_next(id): IF k = 0 THEN EXIT DO
        SELECT CASE k
            CASE UX_EV_CHANGE: n = "CHANGE"
            CASE UX_EV_INPUT: n = "INPUT"
            CASE UX_EV_CLICK: n = "CLICK"
            CASE UX_EV_SUBMIT: n = "SUBMIT"
            CASE UX_EV_CANCEL: n = "CANCEL"
            CASE UX_EV_FOCUS: n = "FOCUS"
            CASE UX_EV_CLOSE: n = "CLOSE"
            CASE UX_EV_ACTION: n = "ACTION"
            CASE UX_EV_RESET: n = "RESET"
            CASE ELSE: n = "KIND" + STR$(k)
        END SELECT
        n = n + " " + uxr_event_target$(id)
        IF LEN(uxr_event_value$(id)) THEN n = n + " " + uxr_event_value$(id)
        n = n + " |"
        IF k = UX_EV_FOCUS THEN focusOnly = focusOnly + n ELSE s = s + n: other = -1
    LOOP
    IF other THEN events$ = s ELSE events$ = focusOnly
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
END SUB

SUB frames (n AS LONG)
    DIM k AS LONG, m AS _MEM, r AS LONG
    FOR k = 1 TO n
        m = _MEMIMAGE(img)
        r = uxr_form_render(id, m.OFFSET, 400, 300, 0)
        _MEMFREE m
        UX_service
    NEXT
END SUB

SUB click (eid AS STRING)
    DIM cx AS LONG, cy AS LONG
    cx = uxr_form_box(id, eid + CHR$(0), 0) + uxr_form_box(id, eid + CHR$(0), 2) \ 2
    cy = uxr_form_box(id, eid + CHR$(0), 1) + uxr_form_box(id, eid + CHR$(0), 3) \ 2
    uxr_form_mouse id, cx, cy, 0, 0
    uxr_form_mouse id, cx, cy, 1, 0
    uxr_form_mouse id, cx, cy, 0, 0
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
