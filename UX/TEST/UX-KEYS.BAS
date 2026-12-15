' UX-KEYS.BAS - the value keys (uxr_form_value_keys / UX_value_keys): the wheel steps a
' slider / number box (x10 with Shift) and turns a select, a middle-click or a double-click
' on a slider gives the first value, a double-click on the value beside a slider ASKs.
' Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED id AS LONG, img AS LONG, fails AS LONG
DIM html AS STRING, ev AS STRING, l AS STRING, r AS LONG
img = _NEWIMAGE(400, 300, 32)
id = uxr_form_new(400, 300)
html = uxr_source_text_form$("'$UX:INPUT SPEED RANGE 0 4 1 0.1 " + CHR$(34) + "SPEED" + CHR$(34) + CHR$(10) + _
       "'$UX:INPUT WAVES RANGE 25 400 100 5 " + CHR$(34) + "WAVE SIZE" + CHR$(34) + CHR$(10) + _
       "'$UX:INPUT BANDS NUMBER 1 6 2 1 " + CHR$(34) + "BANDS" + CHR$(34) + CHR$(10) + _
       "'$UX:INPUT COLORS SELECT RAINBOW|FIRE|ICE|MONO RAINBOW " + CHR$(34) + "COLORS" + CHR$(34) + CHR$(10) + CHR$(0), "KEYS" + CHR$(0))
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3
ev = events$

' -- off by default: the wheel over a slider scrolls, the value stays
over "input[name=SPEED]", 0
uxr_form_wheel id, -1, 0: frames 1
check "value keys off: the wheel leaves SPEED at 1", num("speed") = 1, STR$(num("speed")) + " / " + events$

uxr_form_value_keys id, -1
' -- the wheel over a slider: a step, CHANGE at once
over "input[name=SPEED]", 0
uxr_form_wheel id, -1, 0: frames 1
ev = events$
check "wheel up over SPEED: 1.1, CHANGE SPEED 1.1", num("speed") = 1.1 AND INSTR(ev, "CHANGE SPEED 1.1 |") > 0, STR$(num("speed")) + " / " + ev
uxr_form_wheel id, 1, 0: uxr_form_wheel id, 1, 0: frames 1
ev = events$
check "two down: 0.9", ABS(num("speed") - 0.9) < 0.0001, STR$(num("speed")) + " / " + ev
uxr_form_wheel id, -1, 2: frames 1
ev = events$
check "Shift + up: ten steps (1.9)", ABS(num("speed") - 1.9) < 0.0001, STR$(num("speed")) + " / " + ev
uxr_form_wheel id, -1, 2: uxr_form_wheel id, -1, 2: uxr_form_wheel id, -1, 2: frames 1
ev = events$
check "past the end: stops at max 4", num("speed") = 4, STR$(num("speed"))
' -- over the value shown beside it
over "input[name=WAVES] + .ux-output", 0
uxr_form_wheel id, 1, 0: frames 1
ev = events$
check "wheel down over WAVE SIZE's value: 95", num("waves") = 95, STR$(num("waves")) + " / " + ev
' -- a number box
over "input[name=BANDS]", 0
uxr_form_wheel id, -1, 0: frames 1
ev = events$
check "wheel up over BANDS: 3, CHANGE BANDS 3", num("bands") = 3 AND INSTR(ev, "CHANGE BANDS 3 |") > 0, STR$(num("bands")) + " / " + ev
' -- a select
over "select[name=COLORS]", 0
uxr_form_wheel id, 1, 0: frames 1
ev = events$
check "wheel down over COLORS: FIRE, CHANGE COLORS FIRE", txt("colors") = "FIRE" AND INSTR(ev, "CHANGE COLORS FIRE |") > 0, txt("colors") + " / " + ev
uxr_form_wheel id, 1, 0: uxr_form_wheel id, 1, 0: uxr_form_wheel id, 1, 0: frames 1
ev = events$
check "past the last: MONO", txt("colors") = "MONO", txt("colors")
uxr_form_wheel id, -1, 0: frames 1
ev = events$
check "wheel up: ICE", txt("colors") = "ICE", txt("colors")
' -- a label is not a control: the wheel is the form's
over "label", 0
uxr_form_wheel id, -1, 0: frames 1
check "wheel over a label: nothing changes", events$ = "", ""

' -- a middle-click: the first value
over "input[name=SPEED]", 0: over "input[name=SPEED]", 4: over "input[name=SPEED]", 0: frames 1
ev = events$
check "middle-click SPEED: back to 1, CHANGE SPEED 1", num("speed") = 1 AND INSTR(ev, "CHANGE SPEED 1 |") > 0, STR$(num("speed")) + " / " + ev
over "input[name=WAVES] + .ux-output", 4: over "input[name=WAVES] + .ux-output", 0: frames 1
ev = events$
check "middle-click WAVE SIZE's value: 100", num("waves") = 100, STR$(num("waves")) + " / " + ev
over "input[name=BANDS]", 4: over "input[name=BANDS]", 0: frames 1
ev = events$
check "middle-click BANDS: 2", num("bands") = 2, STR$(num("bands")) + " / " + ev
over "select[name=COLORS]", 4: over "select[name=COLORS]", 0: frames 1
ev = events$
check "middle-click COLORS: RAINBOW", txt("colors") = "RAINBOW", txt("colors") + " / " + ev

' -- a double-click on a slider's track: the first value
uxr_value_set_num id, "waves" + CHR$(0), 300: frames 1: ev = events$
over "input[name=WAVES]", 0
over "input[name=WAVES]", 1: over "input[name=WAVES]", 0
over "input[name=WAVES]", 1: over "input[name=WAVES]", 0: frames 1
ev = events$
check "double-click WAVE SIZE's track: 100", num("waves") = 100, STR$(num("waves")) + " / " + ev

' -- a double-click on the value beside a slider: ASK, answered
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0: frames 1
ev = events$
check "double-click SPEED's value: ASK SPEED 1 (label SPEED)", INSTR(ev, "ASK SPEED 1 [SPEED] |") > 0, ev
uxr_form_answer id, "2.75" + CHR$(0): frames 1
ev = events$
check "answer 2.75: on a step (2.8), CHANGE SPEED 2.8", ABS(num("speed") - 2.8) < 0.0001 AND INSTR(ev, "CHANGE SPEED 2.8 |") > 0, STR$(num("speed")) + " / " + ev
over "input[name=WAVES] + .ux-output", 1: over "input[name=WAVES] + .ux-output", 0
over "input[name=WAVES] + .ux-output", 1: over "input[name=WAVES] + .ux-output", 0: frames 1
ev = events$
check "the label goes with it: [WAVE SIZE]", INSTR(ev, "ASK WAVES 100 [WAVE SIZE] |") > 0, ev
uxr_form_answer id, "9999" + CHR$(0): frames 1
ev = events$
check "answer 9999: max 400", num("waves") = 400, STR$(num("waves")) + " / " + ev
uxr_form_answer id, "1" + CHR$(0): frames 1
check "a second answer to one ASK: nothing", num("waves") = 400 AND events$ = "", STR$(num("waves"))
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0: frames 1
ev = events$
uxr_form_answer id, "fast" + CHR$(0): frames 1
check "answer 'fast' (not a number): left alone", ABS(num("speed") - 2.8) < 0.0001 AND events$ = "", STR$(num("speed"))

' -- a typed number past max is put back in range
over "input[name=BANDS]", 1: over "input[name=BANDS]", 0: frames 1
l = STR$(uxr_form_keyhit(id, 57, 0)): l = STR$(uxr_form_keyhit(id, -57, 0)): frames 1
l = STR$(uxr_form_keyhit(id, 13, 0)): l = STR$(uxr_form_keyhit(id, -13, 0)): frames 1
ev = events$
check "type 9 after BANDS' 2 (29) + Enter: 6 (its max), CHANGE BANDS 6", num("bands") = 6 AND INSTR(ev, "CHANGE BANDS 6 |") > 0, STR$(num("bands")) + " / " + ev

' -- <optgroup label>: a header row the value never lands on
html = "<select name=CLIMATE><optgroup label=EARTH><option>TEMPERATE</option><option>DESERT</option></optgroup>" + _
       "<optgroup label=ALIEN><option>ICE</option></optgroup></select>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
uxr_form_value_keys id, -1
frames 3: ev = events$
check "optgroups: the first option is the value (TEMPERATE)", txt("climate") = "TEMPERATE", txt("climate")
over "select[name=CLIMATE]", 0
uxr_form_wheel id, 1, 0: frames 1
uxr_form_wheel id, 1, 0: frames 1
check "the wheel steps past the ALIEN header: DESERT -> ICE", txt("climate") = "ICE", txt("climate")
uxr_form_wheel id, -1, 0: frames 1
check "and back past it: DESERT", txt("climate") = "DESERT", txt("climate")
check "uxr_form_choices$: the options, not the headers", uxr_form_choices$(id, "CLIMATE" + CHR$(0)) = "TEMPERATE" + CHR$(10) + "DESERT" + CHR$(10) + "ICE" + CHR$(10), uxr_form_choices$(id, "CLIMATE" + CHR$(0))

' -- a radio group's choices
html = "<input type=radio name=ALIGN value=LEFT checked><input type=radio name=ALIGN value=MIDDLE><input type=radio name=ALIGN value=RIGHT><input type=range name=LEVEL>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 2
check "uxr_form_choices$ of a radio group: its values in order", uxr_form_choices$(id, "align" + CHR$(0)) = "LEFT" + CHR$(10) + "MIDDLE" + CHR$(10) + "RIGHT" + CHR$(10), uxr_form_choices$(id, "align" + CHR$(0))
check "uxr_form_choices$ of a slider: none", uxr_form_choices$(id, "LEVEL" + CHR$(0)) = "", uxr_form_choices$(id, "LEVEL" + CHR$(0))

' -- SPINNER: <input type=number> has up / down buttons (whatever the value keys), Up / Down
'    on the field; a step on the press, repeating while held, in min / max
html = "<input type=number name=COUNT min=0 max=9 step=1 value=4><input type=number name=FINE min=0 max=1 step=0.25 value=0.5>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a number box is a SPINNER: span.ux-spin with up / down buttons", uxr_form_box(id, ".ux-spin .ux-spin-up" + CHR$(0), 2) > 0 AND uxr_form_box(id, ".ux-spin .ux-spin-down" + CHR$(0), 2) > 0, ""
over ".ux-spin-up", 1: frames 1: over ".ux-spin-up", 0: frames 1
ev = events$
check "up: COUNT 5, a CHANGE, no CLICK", num("count") = 5 AND INSTR(ev, "CHANGE COUNT 5 |") > 0 AND INSTR(ev, "CLICK") = 0, STR$(num("count")) + " / " + ev
over ".ux-spin-down", 1: frames 1: over ".ux-spin-down", 0: frames 1
ev = events$
check "down: COUNT 4", num("count") = 4, STR$(num("count")) + " / " + ev
over ".ux-spin-up", 1: frames 1
_DELAY 0.6: frames 1: _DELAY 0.1: frames 1
check "held: it repeats (COUNT past 5)", num("count") > 5, STR$(num("count"))
_DELAY 1: frames 1: _DELAY 0.1: frames 1
over ".ux-spin-up", 0: frames 1
check "held long: it stops at max (9)", num("count") = 9, STR$(num("count"))
_DELAY 0.2: frames 2
check "let go: no more steps", num("count") = 9, STR$(num("count"))
over "input[name=COUNT]", 1: frames 1: over "input[name=COUNT]", 0: frames 1
ev = events$
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 1
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 1
check "Down twice on the field: COUNT 7", num("count") = 7, STR$(num("count")) + " / " + events$
r = uxr_form_keyhit(id, 18432, 2): r = uxr_form_keyhit(id, -18432, 2): frames 1
check "Shift + Up: ten steps, kept at max (9)", num("count") = 9, STR$(num("count"))
r = uxr_form_keyhit(id, 9, 0): r = uxr_form_keyhit(id, -9, 0): frames 1 ' (Tab: the next field)
over ".ux-spin + .ux-spin .ux-spin-down", 1: frames 1: over ".ux-spin + .ux-spin .ux-spin-down", 0: frames 1
check "the second spinner's down: FINE 0.25 (its step)", ABS(num("fine") - 0.25) < 0.0001, STR$(num("fine"))

' -- COLOR: <input type=color> = a swatch showing the colour + the #RRGGBB field; a click
'    on the swatch is PICK (UX_poll% hands it to UX_host_pick_color$), the answer sets it
html = "<label>INK</label><input type=color name=INK value=#102030>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a COLOR: span.ux-color with a swatch and the field", uxr_form_box(id, "span.ux-color .ux-swatch" + CHR$(0), 2) > 0 AND uxr_form_box(id, "span.ux-color .ux-color-field" + CHR$(0), 2) > 0, ""
check "the swatch shows the colour (#102030)", uxr_form_attr$(id, ".ux-swatch" + CHR$(0), "data-shown" + CHR$(0)) = "#102030", uxr_form_attr$(id, ".ux-swatch" + CHR$(0), "data-shown" + CHR$(0))
over ".ux-swatch", 1: frames 1: over ".ux-swatch", 0: frames 1
ev = events$
check "a click on the swatch: PICK INK #102030 [INK], no CLICK", INSTR(ev, "PICK INK #102030 [INK] |") > 0 AND INSTR(ev, "KIND 3") = 0, ev
uxr_form_answer id, "#FF8000" + CHR$(0): frames 2
ev = events$
check "the answer: INK #FF8000, a CHANGE, the swatch follows", txt("ink") = "#FF8000" AND INSTR(ev, "CHANGE INK #FF8000 |") > 0 AND uxr_form_attr$(id, ".ux-swatch" + CHR$(0), "data-shown" + CHR$(0)) = "#FF8000", txt("ink") + " / " + ev
uxr_value_set_str id, "INK" + CHR$(0), "#XYZ" + CHR$(0): frames 2
check "a colour it cannot read: the swatch stays (#FF8000)", uxr_form_attr$(id, ".ux-swatch" + CHR$(0), "data-shown" + CHR$(0)) = "#FF8000", uxr_form_attr$(id, ".ux-swatch" + CHR$(0), "data-shown" + CHR$(0))

DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
    PRINT "LOG: "; l
LOOP
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

FUNCTION num# (n AS STRING)
    num# = uxr_value_num(id, n + CHR$(0))
END FUNCTION

FUNCTION txt$ (n AS STRING)
    txt$ = uxr_value_str$(id, n + CHR$(0))
END FUNCTION

' every waiting event but INPUT / FOCUS / STATUS as "KIND TARGET VALUE |" (ASK adds [label])
FUNCTION events$
    DIM k AS LONG, s AS STRING, n AS STRING
    DO
        k = uxr_event_next(id): IF k = 0 THEN EXIT DO
        SELECT CASE k
            CASE UX_EV_CHANGE: n = "CHANGE"
            CASE UX_EV_ASK: n = "ASK"
            CASE UX_EV_PICK: n = "PICK"
            CASE UX_EV_INPUT, UX_EV_FOCUS, UX_EV_STATUS: _CONTINUE
            CASE ELSE: n = "KIND" + STR$(k)
        END SELECT
        n = n + " " + uxr_event_target$(id)
        IF LEN(uxr_event_value$(id)) THEN n = n + " " + uxr_event_value$(id)
        IF k = UX_EV_ASK OR k = UX_EV_PICK THEN n = n + " [" + uxr_event_label$(id) + "]"
        s = s + n + " |"
    LOOP
    events$ = s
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

' the mouse to the middle of the element sel$ matches, buttons held (1 left 2 right 4 middle)
SUB over (sel AS STRING, buttons AS LONG)
    DIM cx AS LONG, cy AS LONG
    cx = uxr_form_box(id, sel + CHR$(0), 0) + uxr_form_box(id, sel + CHR$(0), 2) \ 2
    cy = uxr_form_box(id, sel + CHR$(0), 1) + uxr_form_box(id, sel + CHR$(0), 3) \ 2
    uxr_form_mouse id, cx, cy, buttons, 0
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
