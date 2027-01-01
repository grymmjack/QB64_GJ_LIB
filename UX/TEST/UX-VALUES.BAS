' UX-VALUES.BAS - the value store: names from the form, initial values, program sets
' shown by the form, the form's changes queued for the program. Prints PASS / FAIL
' lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED id AS LONG, img AS LONG, fails AS LONG
DIM rml AS STRING, l AS STRING, ch AS STRING, i AS LONG
img = _NEWIMAGE(320, 240, 32)
id = uxr_form_new(320, 240)
rml = "<rml><head><style>" + _
      "body { font-family: QB64 16; font-size: 16px; color: #ffffff; display: block; padding: 4px; }" + _
      "div { display: block; height: 18px; } input.checkbox { width: 16px; height: 16px; }" + _
      "input.text { width: 150px; height: 20px; } input.range { width: 100px; height: 12px; }" + _
      "</style></head><body data-model='ux'>" + _
      "<input id='spd' type='range' min='0' max='100' data-value='speed' value='40'/>" + _
      "<input id='wr' type='checkbox' data-checked='wrap' checked='checked'/>" + _
      "<input id='ti' type='text' data-value='title' value='Hello'/>" + _
      "<select id='mo' data-value='mode'><option value='GRID'>GRID</option><option value='WAVE' selected='selected'>WAVE</option></select>" + _
      "<div id='out'>{{ Speed * 2 }}</div>" + _
      "<div id='w' data-if='wrap'>WRAP ON</div>" + _
      "<div id='tt'>{{ title }}</div>" + _
      "</body></rml>"
IF uxr_form_load_rml(id, rml + CHR$(0), "values.rml" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3

' -- names and initial values from the form
check "four names (speed / Speed are one value)", uxr_values(id) = 4, STR$(uxr_values(id))
check "speed is a number, 40", uxr_value_type(id, "speed" + CHR$(0)) = 1 AND uxr_value_num(id, "speed" + CHR$(0)) = 40, uxr_value_str$(id, "speed" + CHR$(0))
check "wrap checked = TRUE (-1)", uxr_value_num(id, "wrap" + CHR$(0)) = -1, uxr_value_str$(id, "wrap" + CHR$(0))
check "title is text, Hello", uxr_value_type(id, "title" + CHR$(0)) = 2 AND uxr_value_str$(id, "title" + CHR$(0)) = "Hello", uxr_value_str$(id, "title" + CHR$(0))
check "mode = the selected option, WAVE", uxr_value_str$(id, "mode" + CHR$(0)) = "WAVE", uxr_value_str$(id, "mode" + CHR$(0))
check "the form shows {{ Speed * 2 }} = 80", uxr_form_rml$(id, "out" + CHR$(0)) = "80", uxr_form_rml$(id, "out" + CHR$(0))
check "names are case-insensitive", uxr_value_num(id, "SPEED" + CHR$(0)) = 40, ""
check "nothing changed yet", uxr_value_changed$(id) = "", ""

' -- the program sets, the form shows
uxr_value_set_num id, "speed" + CHR$(0), 55
uxr_value_set_str id, "Title" + CHR$(0), "World" + CHR$(0)
frames 1
check "set speed 55 -> the form shows 110", uxr_form_rml$(id, "out" + CHR$(0)) = "110", uxr_form_rml$(id, "out" + CHR$(0))
check "set title -> {{ title }} = World", uxr_form_rml$(id, "tt" + CHR$(0)) = "World", uxr_form_rml$(id, "tt" + CHR$(0))
check "a program set is not a form change", uxr_value_changed$(id) = "", ""
uxr_value_set_num id, "speed" + CHR$(0), .5
check "a number as text like STR$: .5", uxr_value_str$(id, "speed" + CHR$(0)) = ".5", uxr_value_str$(id, "speed" + CHR$(0))
uxr_value_set_str id, "speed" + CHR$(0), "12abc" + CHR$(0)
check "text into a number reads like VAL: 12", uxr_value_num(id, "speed" + CHR$(0)) = 12, uxr_value_str$(id, "speed" + CHR$(0))
frames 1

' -- the form changes, the program hears
check "data-if='wrap' shows its element", uxr_form_box(id, "w" + CHR$(0), 4) = 1, STR$(uxr_form_box(id, "w" + CHR$(0), 4))
click "wr"
frames 1
check "click the checkbox -> 'wrap' changed", uxr_value_changed$(id) = "wrap", ""
check "wrap is now FALSE (0)", uxr_value_num(id, "wrap" + CHR$(0)) = 0, uxr_value_str$(id, "wrap" + CHR$(0))
check "data-if hides its element", uxr_form_box(id, "w" + CHR$(0), 4) = 0, STR$(uxr_form_box(id, "w" + CHR$(0), 4))
click "ti"
frames 1
i = uxr_form_keyhit(id, 20224, 0) ' End
i = uxr_form_keyhit(id, 33, 0) ' "!"
frames 1
ch = uxr_value_changed$(id)
check "typing in the text box -> 'title' changed", ch = "title", ch
check "title is World!", uxr_value_str$(id, "title" + CHR$(0)) = "World!", uxr_value_str$(id, "title" + CHR$(0))
check "{{ title }} follows", uxr_form_rml$(id, "tt" + CHR$(0)) = "World!", uxr_form_rml$(id, "tt" + CHR$(0))

' -- a reset: the form's first values, or what the program set as the default
uxr_value_set_default id, "SPEED" + CHR$(0), "7" + CHR$(0)
uxr_value_set_default id, "title" + CHR$(0), "Start" + CHR$(0)
uxr_form_reset id
frames 1
check "reset: speed = the default set (7)", uxr_value_num(id, "speed" + CHR$(0)) = 7, uxr_value_str$(id, "speed" + CHR$(0))
check "reset: title = the default set (Start)", uxr_value_str$(id, "title" + CHR$(0)) = "Start", uxr_value_str$(id, "title" + CHR$(0))
check "reset: mode = its first value (WAVE)", uxr_value_str$(id, "mode" + CHR$(0)) = "WAVE", uxr_value_str$(id, "mode" + CHR$(0))

DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
    PRINT "LOG: "; l
LOOP
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
' -- a slider with a fine step: a value the program sets stays that number (the slider counts in single precision)
uxr_form_free id
id = uxr_form_new(320, 240)
rml = "<rml><head><style>body { font-family: QB64 16; font-size: 16px; display: block; } input.range { width: 100px; height: 12px; }</style></head><body data-model='ux'>" + _
      "<input id='cl' type='range' min='-60' max='120' step='0.05' data-value='clock' value='3'/></body></rml>"
IF uxr_form_load_rml(id, rml + CHR$(0), "steps.rml" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 2
ch = uxr_value_changed$(id): l = ""
FOR i = -60 TO 98
    uxr_value_set_num id, "clock" + CHR$(0), i / 10
    frames 2
    ch = uxr_value_changed$(id)
    IF LEN(ch) _ORELSE ABS(uxr_value_num(id, "clock" + CHR$(0)) - i / 10) > .0000001# THEN l = l + " " + uxr_value_str$(id, "clock" + CHR$(0))
NEXT
check "min -60 step .05: -6 to 9.8 set in tenths come back as they were, no change told", l = "", l

SYSTEM fails

uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
END SUB

SUB frames (n AS LONG)
    DIM k AS LONG, m AS _MEM, r AS LONG
    FOR k = 1 TO n
        m = _MEMIMAGE(img)
        r = uxr_form_render(id, m.OFFSET, 320, 240, 0)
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
