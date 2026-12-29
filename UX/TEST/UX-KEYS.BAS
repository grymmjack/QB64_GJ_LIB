' UX-KEYS.BAS - the value keys (uxr_form_value_keys / UX_value_keys): the wheel steps a
' slider / number box (x10 with Shift) and turns a select, a middle-click or a double-click
' on a slider gives the first value, a double-click on the value beside a slider ASKs.
' Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED id AS LONG, img AS LONG, fails AS LONG
DIM html AS STRING, ev AS STRING, l AS STRING, r AS LONG, k AS STRING, i AS LONG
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
uxr_form_wheel id, -3, 0: frames 1
check "three notches in one frame: three choices back", txt("colors") = "RAINBOW", txt("colors")
uxr_form_wheel id, 3, 0: frames 1: ev = events$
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

uxr_form_answer id, "x" + CHR$(0)
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0
over "input[name=SPEED] + .ux-output", 1: over "input[name=SPEED] + .ux-output", 0: frames 1
ev = events$
uxr_form_answer id, "(2+1)*.5" + CHR$(0): frames 1
check "answer (2+1)*.5: 1.5", ABS(num("speed") - 1.5) < 0.0001, STR$(num("speed"))
ev = events$

' -- a sum typed into a number box: worked out when it is left
over "input[name=BANDS]", 1: over "input[name=BANDS]", 0: frames 1
FOR i = 1 TO 3
    l = STR$(uxr_form_keyhit(id, ASC("+1*", i), 0)): l = STR$(uxr_form_keyhit(id, -ASC("+1*", i), 0)): frames 1
NEXT i
check "2+1* is not finished: still 2", num("bands") = 2, STR$(num("bands"))
l = STR$(uxr_form_keyhit(id, 51, 0)): l = STR$(uxr_form_keyhit(id, -51, 0)): frames 1
DO: l = uxr_value_changed$(id): LOOP WHILE LEN(l) ' (what the typing changed)
l = STR$(uxr_form_keyhit(id, 13, 0)): l = STR$(uxr_form_keyhit(id, -13, 0)): frames 1
ev = events$
l = uxr_value_changed$(id): check "the worked-out sum is a change the user made: BANDS", l = "BANDS", l
check "2+1*3 + Enter: 5, CHANGE BANDS 5", num("bands") = 5 AND INSTR(ev, "CHANGE BANDS 5 |") > 0, STR$(num("bands")) + " / " + ev
uxr_value_set_num id, "bands" + CHR$(0), 2: frames 2: ev = events$

over "input[name=WAVES]", 0: frames 1
over "input[name=BANDS]", 1: over "input[name=BANDS]", 0: frames 1
l = STR$(uxr_form_keyhit(id, 97, 1)): l = STR$(uxr_form_keyhit(id, 8, 0))
FOR i = 1 TO 3: l = STR$(uxr_form_keyhit(id, ASC("8/2", i), 0)): NEXT i ' (no frame between the keys: fast typing)
frames 1
l = STR$(uxr_form_keyhit(id, 13, 0)): l = STR$(uxr_form_keyhit(id, -13, 0)): frames 1
ev = events$
check "8/2 typed within one frame + Enter: 4", num("bands") = 4, STR$(num("bands")) + " / " + ev
uxr_value_set_num id, "bands" + CHR$(0), 2: frames 2: ev = events$

' -- a typed number past max is put back in range
over "input[name=BANDS]", 1: over "input[name=BANDS]", 0: frames 1
l = STR$(uxr_form_keyhit(id, 57, 0)): l = STR$(uxr_form_keyhit(id, -57, 0)): frames 1
l = STR$(uxr_form_keyhit(id, 13, 0)): l = STR$(uxr_form_keyhit(id, -13, 0)): frames 1
ev = events$
check "type 9 after BANDS' 2 (29) + Enter: 6 (its max), CHANGE BANDS 6", num("bands") = 6 AND INSTR(ev, "CHANGE BANDS 6 |") > 0, STR$(num("bands")) + " / " + ev

' -- <select wheel-round>: the wheel goes on at the other end; without it the ends are stops
html = "<select name=ROUND wheel-round><option>ONE</option><option>TWO</option><option disabled>NO</option></select><select name=STOPS><option>ONE</option><option>TWO</option></select>"
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
uxr_form_value_keys id, -1: frames 3
over "select[name=ROUND]", 0
uxr_form_wheel id, -1, 0: frames 1
check "wheel-round: up from the first = the last that can be picked", txt("round") = "TWO", txt("round")
uxr_form_wheel id, 1, 0: frames 1
check "... and down from it = the first", txt("round") = "ONE", txt("round")
over "select[name=STOPS]", 0
uxr_form_wheel id, -1, 0: frames 1
check "without it: up from the first stays", txt("stops") = "ONE", txt("stops")
uxr_form_wheel id, 1, 0: uxr_form_wheel id, 1, 0: uxr_form_wheel id, 1, 0: frames 1
check "... and down stops at the last", txt("stops") = "TWO", txt("stops")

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
over ".ux-color-field", 1: frames 1: over ".ux-color-field", 0: frames 1
r = uxr_form_keyhit(id, 97, 1): r = uxr_form_keyhit(id, 8, 0): ev = events$
FOR i = 1 TO 6: r = uxr_form_keyhit(id, ASC("ffc040", i), 0): r = uxr_form_keyhit(id, -ASC("ffc040", i), 0): NEXT i
frames 1: r = uxr_form_keyhit(id, 13, 0): r = uxr_form_keyhit(id, -13, 0): frames 2: ev = events$
check "a colour typed without its #: #ffc040 as the field is done", txt("ink") = "#ffc040" AND INSTR(ev, "CHANGE INK #ffc040 |") > 0, txt("ink") + " / " + ev

' -- FILE / FOLDER: <input type=file> = the path field + a browse button; a click on it is
'    BROWSE (UX_poll% hands it to UX_host_browse$ with the kind and the accept= patterns)
html = "<label>PICTURE</label><input type=file name=PIC accept='.png, image/jpeg' value=a.png>" + _
       "<label>OUT</label><input type=file save name=OUTF>" + _
       "<label>DIR</label><input type=file webkitdirectory name=DIR>" + _
       "<label>LIB</label><input type=file folder name=LIB>" ' (a '$UX:INPUT FOLDER)
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a FILE: span.ux-file with the field and a browse button", uxr_form_box(id, "span.ux-file .ux-file-field" + CHR$(0), 2) > 0 AND uxr_form_box(id, "span.ux-file .ux-browse" + CHR$(0), 2) > 0, ""
check "its field keeps the path (a.png)", txt("pic") = "a.png", txt("pic")
over ".ux-browse", 1: frames 1: over ".ux-browse", 0: frames 1
ev = events$
check "a click on browse: BROWSE PIC a.png [PICTURE] {OPEN *.png|*.jpeg}, no CLICK", INSTR(ev, "BROWSE PIC a.png [PICTURE] {OPEN" + CHR$(10) + "*.png|*.jpeg} |") > 0 AND INSTR(ev, "KIND 3") = 0, ev
uxr_form_answer id, "/tmp/b.png" + CHR$(0): frames 2
ev = events$
check "the answer: PIC /tmp/b.png, a CHANGE", txt("pic") = "/tmp/b.png" AND INSTR(ev, "CHANGE PIC /tmp/b.png |") > 0, txt("pic") + " / " + ev
over ".ux-file + label + .ux-file .ux-browse", 1: frames 1: over ".ux-file + label + .ux-file .ux-browse", 0: frames 1
ev = events$
check "save: BROWSE OUTF {SAVE}", INSTR(ev, "BROWSE OUTF [OUT] {SAVE" + CHR$(10) + "} |") > 0, ev
over ".ux-file + label + .ux-file + label + .ux-file .ux-browse", 1: frames 1: over ".ux-file + label + .ux-file + label + .ux-file .ux-browse", 0: frames 1
ev = events$
check "webkitdirectory: BROWSE DIR {FOLDER}", INSTR(ev, "BROWSE DIR [DIR] {FOLDER" + CHR$(10) + "} |") > 0, ev
check "folder (a '$UX:INPUT FOLDER): a FOLDER browse", uxr_form_attr$(id, "input[name=LIB]" + CHR$(0), "data-browse" + CHR$(0)) = "FOLDER", uxr_form_attr$(id, "input[name=LIB]" + CHR$(0), "data-browse" + CHR$(0))
uxr_form_answer id, "" + CHR$(0): frames 2
check "an empty answer to the last: no change", txt("dir") = "", txt("dir")

' -- KEYBIND: <input type=key>; focused, the next key (with its modifiers) is KEYNAME
'    (UX_poll% hands it to UX_host_keyname$), the answer its value; Esc leaves it,
'    Backspace clears it, Tab moves on
html = "<label>UNDO</label><input type=key name=UNDO value=CTRL+Z><label>NOTE</label><input type=text name=NOTE>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a KEYBIND: input.ux-key-field, its value CTRL+Z", uxr_form_box(id, "input.ux-key-field" + CHR$(0), 2) > 0 AND txt("undo") = "CTRL+Z", txt("undo")
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
check "a click gives it the keyboard", uxr_form_focused(id) = 1, ""
r = uxr_form_keyhit(id, 100306, 1): r = uxr_form_keyhit(id, 100304, 3)
r = uxr_form_keyhit(id, 115, 3): r = uxr_form_keyhit(id, -115, 3): frames 1
ev = events$
check "Ctrl+Shift+S: KEYNAME UNDO CTRL+SHIFT+S {83 3} [UNDO], no text typed", INSTR(ev, "KEYNAME UNDO CTRL+SHIFT+S {83 3} [UNDO] |") > 0 AND txt("undo") = "CTRL+Z", txt("undo") + " / " + ev
check "and it lets the keyboard go", uxr_form_focused(id) = 0, ""
uxr_form_answer id, "CTRL+SHIFT+S" + CHR$(0): frames 2
ev = events$
check "the answer: UNDO CTRL+SHIFT+S, a CHANGE", txt("undo") = "CTRL+SHIFT+S" AND INSTR(ev, "CHANGE UNDO CTRL+SHIFT+S |") > 0, txt("undo") + " / " + ev
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
r = uxr_form_keyhit(id, 19, 1): r = uxr_form_keyhit(id, -19, 1): frames 1
check "Ctrl+S as a control code (19): CTRL+S {83 1}", INSTR(events$, "KEYNAME UNDO CTRL+S {83 1}") > 0, ""
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
r = uxr_form_keyhit(id, 16128, 0): r = uxr_form_keyhit(id, -16128, 0): frames 1
check "F5: KEYNAME F5", INSTR(events$, "KEYNAME UNDO F5 {16128 0}") > 0, ""
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
r = uxr_form_keyhit(id, 27, 0): r = uxr_form_keyhit(id, -27, 0): frames 1
ev = events$
check "Esc: left as it was, no event, the keyboard let go", txt("undo") = "CTRL+SHIFT+S" AND INSTR(ev, "UNDO") = 0 AND uxr_form_focused(id) = 0, txt("undo") + " / " + ev
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
r = uxr_form_keyhit(id, 9, 0): r = uxr_form_keyhit(id, -9, 0): frames 1
check "Tab: on to the next field (NOTE), no KEYNAME", uxr_form_typing(id) = 1 AND INSTR(events$, "KEYNAME") = 0, ""
check "the controls with a value are counted", uxr_form_fields(id) > 1, STR$(uxr_form_fields(id))
over "input[name=UNDO]", 1: frames 1: over "input[name=UNDO]", 0: frames 1
r = uxr_form_keyhit(id, 8, 0): r = uxr_form_keyhit(id, -8, 0): frames 2
ev = events$
check "Backspace: cleared, a CHANGE", txt("undo") = "" AND INSTR(ev, "CHANGE UNDO") > 0, txt("undo") + " / " + ev

' -- tooltips: title= = a bubble after half a second over the element (lines: &#10;), gone
'    when the mouse leaves or presses; kept in the form at its edges
html = "<form id=TIPS title='THE WINDOW TITLE'><button name=SAVE title='SAVE THE FILE&#10;CTRL+S'>SAVE</button><p>PLAIN TEXT</p>" + _
       "<button name=EDGE title='A TIP NEAR THE EDGE OF THE FORM' style='position: absolute; right: 0px; bottom: 0px;'>EDGE</button></form>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
over "button[name=SAVE]", 0: frames 2
check "no bubble at once", uxr_form_box(id, ".ux-tip" + CHR$(0), 2) < 0, ""
_DELAY 0.6: frames 3
check "after half a second: the bubble, two lines", uxr_form_box(id, ".ux-tip" + CHR$(0), 2) > 0 AND INSTR(uxr_form_rml$(id, ".ux-tip" + CHR$(0)), "<br") > 0 AND INSTR(uxr_form_rml$(id, ".ux-tip" + CHR$(0)), "CTRL+S") > 0, uxr_form_rml$(id, ".ux-tip" + CHR$(0))
check "below right of the mouse", uxr_form_box(id, ".ux-tip" + CHR$(0), 1) > uxr_form_box(id, "button[name=SAVE]" + CHR$(0), 1), STR$(uxr_form_box(id, ".ux-tip" + CHR$(0), 1))
over "p", 0: frames 2
check "the mouse leaves: gone", uxr_form_box(id, ".ux-tip" + CHR$(0), 2) < 0, ""
_DELAY 0.6: frames 3
check "the form's title= is its window title, never a tip", uxr_form_box(id, ".ux-tip" + CHR$(0), 2) < 0, uxr_form_rml$(id, ".ux-tip" + CHR$(0))
over "button[name=SAVE]", 1: frames 1: over "button[name=SAVE]", 0: _DELAY 0.6: frames 3
check "pressed: no bubble until it is left", uxr_form_box(id, ".ux-tip" + CHR$(0), 2) < 0, ""
ev = events$
over "button[name=EDGE]", 0: _DELAY 0.6: frames 3
r = uxr_form_box(id, ".ux-tip" + CHR$(0), 0) + uxr_form_box(id, ".ux-tip" + CHR$(0), 2)
check "at the corner: inside the form, above the mouse", r > 0 AND r <= 400 AND uxr_form_box(id, ".ux-tip" + CHR$(0), 1) + uxr_form_box(id, ".ux-tip" + CHR$(0), 3) <= uxr_form_box(id, "button[name=EDGE]" + CHR$(0), 1) + uxr_form_box(id, "button[name=EDGE]" + CHR$(0), 3), STR$(r) + STR$(uxr_form_box(id, ".ux-tip" + CHR$(0), 1))

' -- popup menus: <menu id> hidden until menu="ID" (click: under it) or contextmenu="ID" (a
'    right press: at the mouse); items CLICK / ACTION, check / radio items are values,
'    a submenu, a press outside / Esc close it
html = "<button name=FILEB menu=FM>FILE</button><p name=AREA contextmenu=FM style='height: 120px;'>RIGHT-CLICK HERE</p>" + _
       "<menu id=FM><li name=NEWF shortcut='CTRL+N'>NEW</li><li action='cmd:42'>OPEN</li><hr>" + _
       "<li type=checkbox name=SNAP checked>SNAP</li><li type=radio name=SIDE value=L>LEFT</li><li type=radio name=SIDE value=R checked>RIGHT</li>" + _
       "<li name=OFF disabled>NOT NOW</li><menu label='MORE'><li name=DEEP>DEEPER</li></menu></menu>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a menu: hidden at first; SNAP -1, SIDE R", uxr_form_box(id, "#FM" + CHR$(0), 4) = 0 AND num("snap") = -1 AND txt("side") = "R", STR$(num("snap")) + " " + txt("side")
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
check "a click on menu=FM: open, under the button", uxr_form_box(id, "#FM" + CHR$(0), 4) = 1 AND ABS(uxr_form_box(id, "#FM" + CHR$(0), 1) - (uxr_form_box(id, "button[name=FILEB]" + CHR$(0), 1) + uxr_form_box(id, "button[name=FILEB]" + CHR$(0), 3))) <= 1, STR$(uxr_form_box(id, "#FM" + CHR$(0), 1))
ev = events$
over "div[name=NEWF]", 1: frames 1: over "div[name=NEWF]", 0: frames 2
ev = events$
check "an item: CLICK NEWF, the menu closed", INSTR(ev, "KIND 3 NEWF") > 0 AND uxr_form_box(id, "#FM" + CHR$(0), 4) = 0, ev
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
over "#FM div.ux-item[action]", 1: frames 1: over "#FM div.ux-item[action]", 0: frames 2
ev = events$
check "action= on an item: ACTION cmd:42", INSTR(ev, "cmd:42") > 0, ev
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
over "div[name=SNAP]", 1: frames 1: over "div[name=SNAP]", 0: frames 2
ev = events$
l = "": DO: k = uxr_value_changed$(id): IF LEN(k) = 0 THEN EXIT DO
    l = l + k + " "
LOOP
check "a check item: SNAP 0, a CLICK, SNAP among the values changed (as a toggle button)", num("snap") = 0 AND INSTR(ev, "KIND 3 SNAP") > 0 AND INSTR(UCASE$(l), "SNAP") > 0, STR$(num("snap")) + " / " + ev + " / " + l
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
check "the check mark follows (SNAP off: no ux-on; RIGHT on)", uxr_form_box(id, "div[name=SNAP].ux-on" + CHR$(0), 2) < 0 AND uxr_form_box(id, "div[name=SIDE][data-radio].ux-on" + CHR$(0), 2) > 0, ""
over "div[name=SIDE]", 1: frames 1: over "div[name=SIDE]", 0: frames 2
check "a radio item: SIDE L", txt("side") = "L", txt("side")
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
ev = events$
over "div[name=OFF]", 1: frames 1: over "div[name=OFF]", 0: frames 2
ev = events$
check "a disabled item: nothing, still open", INSTR(ev, "OFF") = 0 AND uxr_form_box(id, "#FM" + CHR$(0), 4) = 1, ev
over "#FM .ux-sub", 0: frames 2
check "over MORE: its submenu shows", uxr_form_box(id, "div[name=DEEP]" + CHR$(0), 4) = 1, ""
over "div[name=DEEP]", 0: frames 1: over "div[name=DEEP]", 1: frames 1: over "div[name=DEEP]", 0: frames 2
ev = events$
check "a submenu item: CLICK DEEP, all closed", INSTR(ev, "KIND 3 DEEP") > 0 AND uxr_form_box(id, "#FM" + CHR$(0), 4) = 0, ev
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
over "button[name=FILEB]", 1: frames 1: over "button[name=FILEB]", 0: frames 2
check "the button again: closed (its press shut it, the click does not reopen)", uxr_form_box(id, "#FM" + CHR$(0), 4) = 0, ""
uxr_form_mouse id, 380, 290, 0, 0: uxr_form_mouse id, 380, 290, 2, 0: frames 1: uxr_form_mouse id, 380, 290, 0, 0: frames 1
over "p", 0: frames 1: over "p", 2: frames 1: over "p", 0: frames 2
r = uxr_form_box(id, "#FM" + CHR$(0), 0)
check "a right press on contextmenu=FM: open at the mouse", uxr_form_box(id, "#FM" + CHR$(0), 4) = 1 AND r > uxr_form_box(id, "p" + CHR$(0), 0), STR$(r)
r = uxr_form_keyhit(id, 27, 0): r = uxr_form_keyhit(id, -27, 0): frames 2
check "Esc closes it", uxr_form_box(id, "#FM" + CHR$(0), 4) = 0, ""
uxr_form_menu id, "FM" + CHR$(0), 390, 290: frames 3
r = uxr_form_box(id, "#FM" + CHR$(0), 0) + uxr_form_box(id, "#FM" + CHR$(0), 2)
check "uxr_form_menu at the corner: open, kept in the form", uxr_form_box(id, "#FM" + CHR$(0), 4) = 1 AND r <= 400 AND uxr_form_box(id, "#FM" + CHR$(0), 1) + uxr_form_box(id, "#FM" + CHR$(0), 3) <= 300, STR$(r)
uxr_form_mouse id, 5, 5, 1, 0: frames 1: uxr_form_mouse id, 5, 5, 0, 0: frames 2
check "a press outside closes it", uxr_form_box(id, "#FM" + CHR$(0), 4) = 0, ""

' -- LIST: <select size=N> / multiple = a scrolling list (div.ux-list); a click chooses (Ctrl
'    one more / less, Shift a range), the keys move, a program set shows; multiple = A|B
html = "<select name=FRUIT size=4><option>APPLE</option><option selected>BANANA</option><option disabled>CHERRY</option>" + _
       "<option value=D>DATE</option><option>ELDER</option><option>FIG</option></select>" + _
       "<select name=TAGS multiple size=7><optgroup label=COLORS><option>RED</option><option selected>GREEN</option></optgroup>" + _
       "<option>BLUE</option><option>GOLD</option><option>GREY</option></select>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "two lists; FRUIT BANANA, TAGS GREEN, BANANA shown chosen", uxr_form_box(id, "div.ux-list" + CHR$(0), 2) > 0 AND txt("fruit") = "BANANA" AND txt("tags") = "GREEN" AND uxr_form_attr$(id, "div.ux-list .ux-sel" + CHR$(0), "data-opt" + CHR$(0)) = "BANANA", txt("fruit") + " " + txt("tags")
overm "div[data-opt=APPLE]", 1, 0: overm "div[data-opt=APPLE]", 0, 0: frames 2
ev = events$
check "a click: FRUIT APPLE, a CHANGE, the list has the keyboard (typing: a host gives it the keys)", txt("fruit") = "APPLE" AND INSTR(ev, "CHANGE FRUIT APPLE |") > 0 AND uxr_form_focused(id) = 1 AND uxr_form_typing(id) = 1, txt("fruit") + " / " + ev
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 1
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 2
ev = events$
check "Down twice: past the disabled CHERRY to DATE (D)", txt("fruit") = "D" AND INSTR(ev, "CHANGE FRUIT D |") > 0, txt("fruit") + " / " + ev
r = uxr_form_keyhit(id, 20224, 0): r = uxr_form_keyhit(id, -20224, 0): frames 3
r = uxr_form_box(id, "div[data-opt=FIG]" + CHR$(0), 1) + uxr_form_box(id, "div[data-opt=FIG]" + CHR$(0), 3)
check "End: FIG, scrolled into view", txt("fruit") = "FIG" AND r <= uxr_form_box(id, "div.ux-list" + CHR$(0), 1) + uxr_form_box(id, "div.ux-list" + CHR$(0), 3) + 1, txt("fruit") + STR$(r)
uxr_value_set_str id, "FRUIT" + CHR$(0), "ELDER" + CHR$(0): frames 2
check "a program set (ELDER): shown chosen (the only one)", uxr_form_attr$(id, "div.ux-list .ux-sel" + CHR$(0), "data-opt" + CHR$(0)) = "ELDER" AND uxr_form_box(id, "div.ux-list .ux-sel + .ux-sel" + CHR$(0), 2) < 0, uxr_form_attr$(id, "div.ux-list .ux-sel" + CHR$(0), "data-opt" + CHR$(0))
ev = events$
overm "div[data-opt=RED]", 1, 0: overm "div[data-opt=RED]", 0, 0: frames 1
check "multiple, a click: TAGS RED", txt("tags") = "RED", txt("tags")
overm "div[data-opt=BLUE]", 1, 1: overm "div[data-opt=BLUE]", 0, 1: frames 1
check "Ctrl+click BLUE: RED|BLUE", txt("tags") = "RED|BLUE", txt("tags")
overm "div[data-opt=GREY]", 1, 2: overm "div[data-opt=GREY]", 0, 2: frames 1
check "Shift+click GREY: the range BLUE|GOLD|GREY", txt("tags") = "BLUE|GOLD|GREY", txt("tags")
overm "div[data-opt=GOLD]", 1, 1: overm "div[data-opt=GOLD]", 0, 1: frames 2
ev = events$
check "Ctrl+click GOLD: off again, BLUE|GREY, a CHANGE", txt("tags") = "BLUE|GREY" AND INSTR(ev, "CHANGE TAGS BLUE|GREY |") > 0, txt("tags") + " / " + ev
r = uxr_form_keyhit(id, 18432, 2): r = uxr_form_keyhit(id, -18432, 2): frames 1
check "Shift+Up from GOLD: the range BLUE|GOLD", txt("tags") = "BLUE|GOLD", txt("tags")

' -- TABLE: <table name> rows chosen by a click / keys (value: value= or the first cell),
'    sortable headers, resizable columns, a double-click = CLICK, data-rows from a value
html = "<table name=PICK sortable resizable><thead><tr><th>NAME</th><th>SIZE</th></tr></thead><tbody>" + _
       "<tr><td>BETA</td><td>20</td></tr><tr value=A1><td>ALPHA</td><td>100</td></tr><tr selected><td>GAMMA</td><td>3</td></tr></tbody></table>" + _
       "<table name=FILES data-rows=ROWS><thead><tr><th>FILE</th><th>KB</th></tr></thead></table>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a TABLE: PICK GAMMA (selected), its row shown", txt("pick") = "GAMMA" AND uxr_form_attr$(id, "table.ux-table tr.ux-sel" + CHR$(0), "data-key" + CHR$(0)) = "GAMMA", txt("pick")
over "tr[data-key=A1]", 1: frames 1: over "tr[data-key=A1]", 0: frames 2
ev = events$
check "a click on a row: PICK A1 (its value=), a CHANGE, the table takes the keys", txt("pick") = "A1" AND INSTR(ev, "CHANGE PICK A1 |") > 0 AND uxr_form_typing(id) = 1, txt("pick") + " / " + ev
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 2
check "Down: the next row, GAMMA", txt("pick") = "GAMMA", txt("pick")
over "th:last-child", 1: frames 1: over "th:last-child", 0: frames 2
check "a click on SIZE: sorted as numbers, GAMMA (3) .. A1 (100)", uxr_form_attr$(id, "table.ux-table tbody tr:first-child" + CHR$(0), "data-key" + CHR$(0)) = "GAMMA" AND uxr_form_attr$(id, "table.ux-table tbody tr:last-child" + CHR$(0), "data-key" + CHR$(0)) = "A1", uxr_form_attr$(id, "table.ux-table tbody tr:first-child" + CHR$(0), "data-key" + CHR$(0))
over "th:last-child", 1: frames 1: over "th:last-child", 0: frames 2
check "again: descending, A1 first", uxr_form_attr$(id, "table.ux-table tbody tr:first-child" + CHR$(0), "data-key" + CHR$(0)) = "A1" AND uxr_form_box(id, "th.ux-desc" + CHR$(0), 2) > 0, ""
over "th:first-child", 1: frames 1: over "th:first-child", 0: frames 2
check "NAME: ALPHA (A1), BETA, GAMMA", uxr_form_attr$(id, "table.ux-table tbody tr:first-child" + CHR$(0), "data-key" + CHR$(0)) = "A1" AND uxr_form_attr$(id, "table.ux-table tbody tr:last-child" + CHR$(0), "data-key" + CHR$(0)) = "GAMMA" AND uxr_form_box(id, "th.ux-asc" + CHR$(0), 2) > 0, ""
r = uxr_form_box(id, "th:first-child" + CHR$(0), 2)
k = STR$(uxr_form_box(id, "th:first-child" + CHR$(0), 0) + r - 2)
uxr_form_mouse id, VAL(k), uxr_form_box(id, "th:first-child" + CHR$(0), 1) + 4, 0, 0: frames 1
uxr_form_mouse id, VAL(k), uxr_form_box(id, "th:first-child" + CHR$(0), 1) + 4, 1, 0: frames 1
uxr_form_mouse id, VAL(k) + 30, uxr_form_box(id, "th:first-child" + CHR$(0), 1) + 4, 1, 0: frames 1
uxr_form_mouse id, VAL(k) + 30, uxr_form_box(id, "th:first-child" + CHR$(0), 1) + 4, 0, 0: frames 2
check "a drag at NAME's right edge: 30 px wider, no sort", uxr_form_box(id, "th:first-child" + CHR$(0), 2) >= r + 25 AND uxr_form_box(id, "th.ux-asc" + CHR$(0), 2) > 0 AND uxr_form_attr$(id, "table.ux-table tbody tr:first-child" + CHR$(0), "data-key" + CHR$(0)) = "A1", STR$(r) + STR$(uxr_form_box(id, "th:first-child" + CHR$(0), 2))
ev = events$
over "tr[data-key=BETA]", 1: frames 1: over "tr[data-key=BETA]", 0: frames 1: over "tr[data-key=BETA]", 1: frames 1: over "tr[data-key=BETA]", 0: frames 2
ev = events$
check "a double-click on a row: CLICK PICK BETA", INSTR(ev, "KIND 3 PICK BETA") > 0, ev
uxr_value_set_str id, "ROWS" + CHR$(0), "a.png" + CHR$(9) + "12" + CHR$(10) + "b.png" + CHR$(9) + "7" + CHR$(10): frames 3
check "data-rows: the body from ROWS (two rows)", uxr_form_attr$(id, "table[data-table=FILES] tr.ux-row" + CHR$(0), "data-key" + CHR$(0)) = "a.png" AND uxr_form_box(id, "table[data-table=FILES] tr.ux-row + tr.ux-row" + CHR$(0), 2) > 0, uxr_form_rml$(id, "table[data-table=FILES]" + CHR$(0))
over "table[data-table=FILES] tr.ux-row + tr.ux-row", 1: frames 1: over "table[data-table=FILES] tr.ux-row + tr.ux-row", 0: frames 2
check "a click on its row: FILES b.png", txt("files") = "b.png", txt("files")

' -- TREE: <tree name><node ...> nested; twisty / Right / Left / a double-click open and
'    close, a click / Up / Down choose (value: value=, else the label)
html = "<tree name=PICKT><node label=ASSETS open><node label=FONTS><node value=f1>COURIER</node></node><node selected>ICONS</node></node><node>README</node></tree>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
check "a TREE: PICKT ICONS shown, FONTS closed (COURIER hidden)", txt("pickt") = "ICONS" AND uxr_form_attr$(id, "div.ux-node.ux-sel" + CHR$(0), "data-key" + CHR$(0)) = "ICONS" AND uxr_form_box(id, "div[data-key=f1]" + CHR$(0), 4) = 0, txt("pickt")
over "div[data-key=README] > .ux-node-row", 1: frames 1: over "div[data-key=README] > .ux-node-row", 0: frames 2
ev = events$
check "a click on README: PICKT README, a CHANGE, the tree takes the keys", txt("pickt") = "README" AND INSTR(ev, "CHANGE PICKT README |") > 0 AND uxr_form_typing(id) = 1, txt("pickt") + " / " + ev
r = uxr_form_keyhit(id, 18432, 0): r = uxr_form_keyhit(id, -18432, 0): frames 1
r = uxr_form_keyhit(id, 18432, 0): r = uxr_form_keyhit(id, -18432, 0): frames 1
check "Up twice: FONTS", txt("pickt") = "FONTS", txt("pickt")
r = uxr_form_keyhit(id, 19712, 0): r = uxr_form_keyhit(id, -19712, 0): frames 2
check "Right: FONTS opens (COURIER shows)", uxr_form_box(id, "div[data-key=f1]" + CHR$(0), 4) = 1 AND txt("pickt") = "FONTS", txt("pickt")
r = uxr_form_keyhit(id, 19712, 0): r = uxr_form_keyhit(id, -19712, 0): frames 1
check "Right again: its first child, f1", txt("pickt") = "f1", txt("pickt")
r = uxr_form_keyhit(id, 19200, 0): r = uxr_form_keyhit(id, -19200, 0): frames 1
r = uxr_form_keyhit(id, 19200, 0): r = uxr_form_keyhit(id, -19200, 0): frames 2
check "Left on a leaf: its parent FONTS; Left again: FONTS closes", txt("pickt") = "FONTS" AND uxr_form_box(id, "div[data-key=f1]" + CHR$(0), 4) = 0, txt("pickt")
over "div[data-key=ASSETS] > .ux-node-row > .ux-twist", 1: frames 1: over "div[data-key=ASSETS] > .ux-node-row > .ux-twist", 0: frames 2
check "a click on ASSETS' twisty: closed (ICONS hidden), the choice kept", uxr_form_box(id, "div[data-key=ICONS]" + CHR$(0), 4) = 0 AND txt("pickt") = "FONTS", txt("pickt")
uxr_value_set_str id, "PICKT" + CHR$(0), "f1" + CHR$(0): frames 3
check "a program set (f1): chosen, its parents opened", uxr_form_attr$(id, "div.ux-node.ux-sel" + CHR$(0), "data-key" + CHR$(0)) = "f1" AND uxr_form_box(id, "div[data-key=f1]" + CHR$(0), 4) = 1, ""
ev = events$
over "div[data-key=FONTS] > .ux-node-row", 1: frames 1: over "div[data-key=FONTS] > .ux-node-row", 0: frames 1: over "div[data-key=FONTS] > .ux-node-row", 1: frames 1: over "div[data-key=FONTS] > .ux-node-row", 0: frames 2
ev = events$
check "a double-click on FONTS: CLICK PICKT FONTS, it closes", INSTR(ev, "KIND 3 PICKT FONTS") > 0 AND uxr_form_box(id, "div[data-key=f1]" + CHR$(0), 4) = 0, ev

' -- CANVAS: <canvas name> shows the program's picture (UX_canvas), fitted (pixelated: whole
'    pixels); the mouse on it = CANVAS events in picture px; zoom: the wheel, a middle click fits
DIM pic AS LONG, cx0 AS LONG, cy0 AS LONG, od AS LONG
pic = _NEWIMAGE(20, 10, 32): od = _DEST: _DEST pic: CLS , _RGB32(0, 0, 255): PSET (5, 3), _RGB32(255, 0, 0): _DEST od
html = "<canvas name=pic width=200 height=100 zoom pixelated></canvas>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 2
check "a CANVAS with no picture yet: nothing shown", uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 4) = 0, ""
UX_canvas "pic", pic: frames 3: ev = events$
cx0 = uxr_form_box(id, "div.ux-canvas" + CHR$(0), 0) + 1: cy0 = uxr_form_box(id, "div.ux-canvas" + CHR$(0), 1) + 1
check "UX_canvas: shown fitted, 10x (200 x 100)", uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2) = 200 AND uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 3) = 100, STR$(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2))
check "its pixels drawn (5,3 red, 0,0 blue)", shown~&(cx0 + 55, cy0 + 35) = _RGB32(255, 0, 0) AND shown~&(cx0 + 5, cy0 + 5) = _RGB32(0, 0, 255), HEX$(shown~&(cx0 + 55, cy0 + 35))
uxr_form_mouse id, cx0 + 55, cy0 + 35, 0, 0: frames 1
uxr_form_mouse id, cx0 + 57, cy0 + 36, 0, 0: frames 1
ev = events$
check "the mouse over it: one MOVE for the pixel (5,3)", ev = "KIND 9 PIC MOVE @5,3 b0 |", ev
uxr_form_mouse id, cx0 + 55, cy0 + 35, 1, 0: frames 1
uxr_form_mouse id, cx0 + 75, cy0 + 35, 1, 0: frames 1
uxr_form_mouse id, cx0 + 250, cy0 + 35, 1, 0: frames 1
uxr_form_mouse id, cx0 + 250, cy0 + 35, 0, 0: frames 1
ev = events$
check "press, drag (past its edge), let go there: DOWN, DRAG, DRAG, UP, LEAVE", ev = "KIND 9 PIC DOWN @5,3 b1 |KIND 9 PIC DRAG @7,3 b1 |KIND 9 PIC DRAG @25,3 b1 |KIND 9 PIC UP @25,3 b1 |KIND 9 PIC LEAVE @-1,-1 b0 |", ev
_DEST pic: PSET (5, 3), _RGB32(0, 255, 0): _DEST od
UX_canvas "pic", pic: frames 1
check "UX_canvas again (same size): repainted", shown~&(cx0 + 55, cy0 + 35) = _RGB32(0, 255, 0), HEX$(shown~&(cx0 + 55, cy0 + 35))
uxr_form_mouse id, cx0 + 55, cy0 + 35, 0, 0: frames 1: ev = events$
uxr_form_wheel id, -1, 0: frames 2
check "the wheel up: 11x about the mouse (220 wide, 5,3 still under it)", uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2) = 220 AND shown~&(cx0 + 55, cy0 + 35) = _RGB32(0, 255, 0), STR$(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2))
FOR r = 1 TO 12: uxr_form_wheel id, -1, 0: frames 1: NEXT r: frames 1
check "zoomed far in: the picture stays inside the canvas's box (none right of it / below it)", shown~&(cx0 + 215, cy0 + 50) <> _RGB32(0, 0, 255) AND shown~&(cx0 + 100, cy0 + 115) <> _RGB32(0, 0, 255) AND shown~&(cx0 - 8, cy0 + 50) <> _RGB32(0, 0, 255), HEX$(shown~&(cx0 + 215, cy0 + 50)) + " " + HEX$(shown~&(cx0 + 100, cy0 + 115))
FOR r = 1 TO 12: uxr_form_wheel id, 1, 0: frames 1: NEXT r: frames 1
uxr_form_mouse id, cx0 + 55, cy0 + 35, 4, 0: frames 1
uxr_form_mouse id, cx0 + 85, cy0 + 45, 4, 0: frames 1
uxr_form_mouse id, cx0 + 85, cy0 + 45, 0, 0: frames 2
check "a middle drag pans it (+30, +10: left 30 - 5.5)", ABS(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0) - cx0 - 24.5) <= 1 AND shown~&(cx0 + 85, cy0 + 45) = _RGB32(0, 255, 0), STR$(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0) - cx0)
uxr_form_mouse id, cx0 + 85, cy0 + 45, 4, 0: frames 1
uxr_form_mouse id, cx0 + 85, cy0 + 45, 0, 0: frames 2
check "a middle click: fitted again", uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2) = 200 AND uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0) = cx0, STR$(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0))
ev = events$
check "pans send no events", INSTR(ev, "DOWN") = 0, ev
uxr_form_canvas_view id, "pic" + CHR$(0), 2: frames 2
check "uxr_form_canvas_view 2: 40 x 20, centred", uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 2) = 40 AND uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0) = cx0 + 80, STR$(uxr_form_box(id, "img.ux-canvas-img" + CHR$(0), 0) - cx0)
uxr_form_mouse id, cx0 + 300, cy0 + 150, 0, 0: frames 1
ev = events$
check "the mouse off it: LEAVE", ev = "KIND 9 PIC LEAVE @-1,-1 b0 |", ev
_FREEIMAGE pic

' -- BROWSER: <browser> lists a folder (folders first, accept= filters, natural order); a click
'    chooses, a double-click / Enter opens (a folder: OPEN, a file: CLICK), Backspace / a crumb go up
DIM bd AS STRING, ff AS INTEGER
bd = _CWD$: IF RIGHT$(bd, 1) = "/" OR RIGHT$(bd, 1) = "\" THEN bd = LEFT$(bd, LEN(bd) - 1)
bd = bd + "/ux-brtest" ' (a scratch folder where the test runs)
FOR ff = 1 TO LEN(bd): IF MID$(bd, ff, 1) = "\" THEN MID$(bd, ff, 1) = "/"
NEXT ' (a BROWSER's paths have / on Windows too)
IF _DIREXISTS(bd) = 0 THEN MKDIR bd
IF _DIREXISTS(bd + "/sub") = 0 THEN MKDIR bd + "/sub"
pic = _NEWIMAGE(128, 64, 32)
_SAVEIMAGE bd + "/a.png", pic: _SAVEIMAGE bd + "/frame10.png", pic: _SAVEIMAGE bd + "/frame2.png", pic: _SAVEIMAGE bd + "/sub/in.png", pic
_FREEIMAGE pic
ff = FREEFILE: OPEN bd + "/b.txt" FOR OUTPUT AS #ff: PRINT #ff, "x": CLOSE #ff
ff = FREEFILE: OPEN bd + "/.hid.png" FOR OUTPUT AS #ff: PRINT #ff, "x": CLOSE #ff
html = "<browser name=pick path='" + bd + "' accept='.png' view=details places style='height: 260px'></browser>"
id = uxr_form_new(400, 300)
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3: ev = events$
k = uxr_form_rml$(id, "div.ux-br-files" + CHR$(0))
r = INSTR(k, "/sub" + CHR$(34))
check "a BROWSER: .., sub, a, frame2, frame10 (b.txt / .hid out)", INSTR(k, ">..<") > 0 AND r > INSTR(k, ">..<") AND INSTR(k, "/a.png") > r AND INSTR(k, "/frame2.png") > INSTR(k, "/a.png") AND INSTR(k, "/frame10.png") > INSTR(k, "/frame2.png") AND INSTR(k, "b.txt") = 0 AND INSTR(k, ".hid") = 0, k
check "the path bar and places (HOME, /), details headers", INSTR(uxr_form_rml$(id, "div.ux-br-crumbs" + CHR$(0)), ">ux-brtest<") > 0 AND INSTR(uxr_form_rml$(id, "div.ux-br-places" + CHR$(0)), ">HOME<") > 0 AND uxr_form_box(id, "span.ux-br-col[data-col=size]" + CHR$(0), 4) = 1, uxr_form_rml$(id, "div.ux-br-crumbs" + CHR$(0))
over "div.ux-br-item[data-opt$=" + CHR$(34) + "frame2.png" + CHR$(34) + "]", 1: frames 1: over "div.ux-br-item[data-opt$=" + CHR$(34) + "frame2.png" + CHR$(34) + "]", 0: frames 2
ev = events$
check "a click on frame2: PICK = its path, a CHANGE, it takes the keys", txt("pick") = bd + "/frame2.png" AND INSTR(ev, "CHANGE PICK " + bd + "/frame2.png |") > 0 AND uxr_form_typing(id) = 1, txt("pick") + " / " + ev
r = uxr_form_keyhit(id, 20480, 0): r = uxr_form_keyhit(id, -20480, 0): frames 1
r = uxr_form_keyhit(id, 13, 0): r = uxr_form_keyhit(id, -13, 0): frames 2
ev = events$
check "Down, Enter: frame10 chosen, CLICK with its path", txt("pick") = bd + "/frame10.png" AND INSTR(ev, "KIND 3 PICK " + bd + "/frame10.png |") > 0, ev
over "div.ux-br-item[data-opt$=" + CHR$(34) + "/sub" + CHR$(34) + "]", 1: frames 1: over "div.ux-br-item[data-opt$=" + CHR$(34) + "/sub" + CHR$(34) + "]", 0: frames 1: over "div.ux-br-item[data-opt$=" + CHR$(34) + "/sub" + CHR$(34) + "]", 1: frames 1: over "div.ux-br-item[data-opt$=" + CHR$(34) + "/sub" + CHR$(34) + "]", 0: frames 3
ev = events$
check "a double-click on sub: OPEN, in.png listed", INSTR(ev, "KIND 7 PICK " + bd + "/sub |") > 0 AND INSTR(uxr_form_rml$(id, "div.ux-br-files" + CHR$(0)), "/sub/in.png") > 0, ev
r = uxr_form_keyhit(id, 8, 0): r = uxr_form_keyhit(id, -8, 0): frames 3
ev = events$
check "Backspace: back up (OPEN ux-brtest)", INSTR(ev, "KIND 7 PICK " + bd + " |") > 0 AND INSTR(uxr_form_rml$(id, "div.ux-br-files" + CHR$(0)), "/frame2.png") > 0, ev
over "span.ux-br-col[data-col=size]", 1: frames 1: over "span.ux-br-col[data-col=size]", 0: frames 2
check "a click on SIZE sorts by size", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-sort" + CHR$(0)) = "size", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-sort" + CHR$(0))
over "span.ux-br-col[data-col=size]", 1: frames 1: over "span.ux-br-col[data-col=size]", 0: frames 2
check "again: size desc", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-sort" + CHR$(0)) = "size desc", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-sort" + CHR$(0))
uxr_value_set_str id, "PICK" + CHR$(0), bd + "/sub/in.png" + CHR$(0): frames 3
check "the program sets a file in sub: it goes there, the file chosen", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-path" + CHR$(0)) = bd + "/sub" AND uxr_form_box(id, "div.ux-br-item.ux-sel[data-opt$=" + CHR$(34) + "in.png" + CHR$(34) + "]" + CHR$(0), 4) = 1, uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-path" + CHR$(0))
over "span.ux-br-crumb[data-go$=" + CHR$(34) + "/ux-brtest" + CHR$(34) + "]", 1: frames 1: over "span.ux-br-crumb[data-go$=" + CHR$(34) + "/ux-brtest" + CHR$(34) + "]", 0: frames 2
ev = events$
check "a click on the ux-brtest crumb (the bar shows its end): there (OPEN)", uxr_form_attr$(id, "div.ux-browser" + CHR$(0), "data-path" + CHR$(0)) = bd AND INSTR(ev, "KIND 7 PICK " + bd + " |") > 0, ev
uxr_form_browser id, "pick" + CHR$(0), "VIEW" + CHR$(0), "thumbs" + CHR$(0): frames 4
check "VIEW thumbs: tiles, a 128x64 picture as a 64x32 thumb", uxr_form_box(id, "div.ux-br-item[data-opt$=" + CHR$(34) + "a.png" + CHR$(34) + "] img" + CHR$(0), 2) = 64 AND uxr_form_box(id, "div.ux-br-item[data-opt$=" + CHR$(34) + "a.png" + CHR$(34) + "] img" + CHR$(0), 3) = 32 AND uxr_form_box(id, "div.ux-br-head" + CHR$(0), 4) = 0, STR$(uxr_form_box(id, "div.ux-br-item[data-opt$=" + CHR$(34) + "a.png" + CHR$(34) + "] img" + CHR$(0), 2))
uxr_form_browser id, "pick" + CHR$(0), "FILTER" + CHR$(0), ".txt" + CHR$(0): frames 3
k = uxr_form_rml$(id, "div.ux-br-files" + CHR$(0))
check "FILTER .txt: b.txt, no pngs", INSTR(k, "/b.txt") > 0 AND INSTR(k, ".png") = 0, k

' -- a middle press is the default value: the box under it must not start scrolling with the mouse
html = "<!DOCTYPE html><html><body><div id='box' style='height:120px;overflow-y:auto'><input type='range' name='MID' min='0' max='10' value='5' style='width:100px'>"
FOR i = 1 TO 40: html = html + "<p id='m" + _TRIM$(STR$(i)) + "'>ROW</p>": NEXT i
html = html + "</div></body></html>"
IF uxr_form_load_html(id, html + CHR$(0), "." + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 3
uxr_form_value_keys id, -1
uxr_value_set_num id, "MID" + CHR$(0), 8: frames 2
over "input[name=MID]", 4: frames 1: over "input[name=MID]", 0: frames 1
check "a middle-click on MID: 5 again", num("mid") = 5, STR$(num("mid"))
r = uxr_form_box(id, "#m1" + CHR$(0), 1)
uxr_form_mouse id, 50, 115, 0, 0
FOR i = 1 TO 10: frames 1: _DELAY .02: NEXT i
check "the mouse moved after it: the box stands still", uxr_form_box(id, "#m1" + CHR$(0), 1) = r, STR$(r) + STR$(uxr_form_box(id, "#m1" + CHR$(0), 1))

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
            CASE UX_EV_BROWSE: n = "BROWSE"
            CASE UX_EV_KEYNAME: n = "KEYNAME"
            CASE UX_EV_INPUT, UX_EV_FOCUS, UX_EV_STATUS: _CONTINUE
            CASE ELSE: n = "KIND" + STR$(k)
        END SELECT
        n = n + " " + uxr_event_target$(id)
        IF LEN(uxr_event_value$(id)) THEN n = n + " " + uxr_event_value$(id)
        IF k = UX_EV_ASK OR k = UX_EV_PICK OR k = UX_EV_BROWSE THEN n = n + " [" + uxr_event_label$(id) + "]"
        IF k = UX_EV_BROWSE OR k = UX_EV_KEYNAME THEN n = n + " {" + uxr_event_detail$(id) + "}"
        IF k = UX_EV_KEYNAME THEN n = n + " [" + uxr_event_label$(id) + "]"
        IF k = UX_EV_CANVAS THEN n = n + " @" + _TRIM$(STR$(uxr_event_x(id))) + "," + _TRIM$(STR$(uxr_event_y(id))) + " b" + _TRIM$(STR$(uxr_event_button(id)))
        s = s + n + " |"
    LOOP
    events$ = s
END FUNCTION

' the rendered form's pixel at x, y
FUNCTION shown~& (x AS LONG, y AS LONG)
    DIM os AS LONG
    os = _SOURCE: _SOURCE img: shown~& = POINT(x, y): _SOURCE os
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
SUB overm (sel AS STRING, buttons AS LONG, mods AS LONG) ' over, with modifiers held (1 Ctrl, 2 Shift)
    DIM cx AS LONG, cy AS LONG
    cx = uxr_form_box(id, sel + CHR$(0), 0) + uxr_form_box(id, sel + CHR$(0), 2) \ 2
    cy = uxr_form_box(id, sel + CHR$(0), 1) + uxr_form_box(id, sel + CHR$(0), 3) \ 2
    uxr_form_mouse id, cx, cy, buttons, mods
    frames 1
END SUB

SUB over (sel AS STRING, buttons AS LONG)
    DIM cx AS LONG, cy AS LONG
    cx = uxr_form_box(id, sel + CHR$(0), 0) + uxr_form_box(id, sel + CHR$(0), 2) \ 2
    cy = uxr_form_box(id, sel + CHR$(0), 1) + uxr_form_box(id, sel + CHR$(0), 3) \ 2
    uxr_form_mouse id, cx, cy, buttons, 0
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
