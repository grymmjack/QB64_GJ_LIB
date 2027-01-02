' UX-STATES.BAS - the mouse's events and the themes. hover= gives HOVER ENTER / LEAVE;
' on-mouseover= / on-mouseout= / on-mousedown= / on-mouseup= / on-dblclick= / on-focus= /
' on-blur= run their statements; on-change= reads the new value, for every kind of control;
' UX_theme% takes a name, a file or CSS text, keeps the form's values, and "" goes back to the
' default. Prints PASS / FAIL lines; exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG, OC_SEEN AS STRING
DIM html AS STRING, f AS LONG, ev AS STRING, x AS LONG, y AS LONG, t AS STRING, bg AS _UNSIGNED LONG, n AS LONG
DIM ff AS LONG

_DEST _NEWIMAGE(640, 480, 32)
ENVIRON "UX_THEME=": ENVIRON "UX_SCALE="
check "UX_start%", UX_start% <> 0, ""

html = "<style>body { padding: 4px; background-color: var(--ux-bg); } div.pad { display: block; width: 200px; height: 30px; margin-bottom: 4px; }" + _
       " button { width: 80px; }</style>" + _
       "<input type=hidden name=OVER value='OUT'><input type=hidden name=ENTERS value=0>" + _
       "<input type=hidden name=PRESS value='UP'><input type=hidden name=DOUBLES value=0><input type=hidden name=TYPING value='NO'>" + _
       "<div class=pad id=mo on-mouseover=" + CHR$(34) + "OVER = 'IN': ENTERS = ENTERS + 1" + CHR$(34) + " on-mouseout=" + CHR$(34) + "OVER = 'OUT'" + CHR$(34) + ">MOVE</div>" + _
       "<div class=pad id=cl on-mousedown=" + CHR$(34) + "PRESS = 'DOWN'" + CHR$(34) + " on-mouseup=" + CHR$(34) + "PRESS = 'UP'" + CHR$(34) + _
       " on-dblclick=" + CHR$(34) + "DOUBLES = DOUBLES + 1" + CHR$(34) + ">CLICK</div>" + _
       "<input type=text name=WHO value=ADA on-focus=" + CHR$(34) + "TYPING = 'YES'" + CHR$(34) + " on-blur=" + CHR$(34) + "TYPING = 'NO'" + CHR$(34) + ">" + _
       "<div><button name=NEWFILE hover>NEW</button><button name=OPENFILE hover>OPEN</button><span id=away>AWAY</span></div>"
DIM SHARED OLD_HTML AS STRING: OLD_HTML = html
f = UX_load_string%(html)
check "the form loads", f > 0, UX_LAST_ERROR
UX_size 320, 240: settle

' -- on-mouseover / on-mouseout
move_to "mo"
check "on-mouseover: OVER = IN, ENTERS = 1", UX_get$("OVER") = "IN" _ANDALSO UX_num#("ENTERS") = 1, UX_get$("OVER") + STR$(UX_num#("ENTERS"))
move_to "away"
check "on-mouseout: OVER = OUT", UX_get$("OVER") = "OUT", UX_get$("OVER")
move_to "mo"
check "in again: ENTERS = 2", UX_num#("ENTERS") = 2, STR$(UX_num#("ENTERS"))

' -- on-mousedown / on-mouseup / on-dblclick
centre "cl", x, y
UX_mouse x, y, 0: settle
UX_mouse x, y, 1: settle
check "on-mousedown: PRESS = DOWN", UX_get$("PRESS") = "DOWN", UX_get$("PRESS")
UX_mouse x, y, 0: settle
check "on-mouseup: PRESS = UP", UX_get$("PRESS") = "UP", UX_get$("PRESS")
UX_mouse x, y, 1: settle: UX_mouse x, y, 0: settle
check "on-dblclick: DOUBLES = 1", UX_num#("DOUBLES") = 1, STR$(UX_num#("DOUBLES"))

' -- on-focus / on-blur
centre "WHO", x, y
UX_mouse x, y, 0: UX_mouse x, y, 1: UX_mouse x, y, 0: settle
check "on-focus: TYPING = YES", UX_get$("TYPING") = "YES", UX_get$("TYPING")
centre "away", x, y
UX_mouse x, y, 0: UX_mouse x, y, 1: UX_mouse x, y, 0: settle
check "on-blur: TYPING = NO", UX_get$("TYPING") = "NO", UX_get$("TYPING")
ev = events$ ' (drop what the clicks queued)

' -- hover: HOVER ENTER / LEAVE with the element's name
move_to "NEWFILE": ev = events$
check "onto NEWFILE: HOVER NEWFILE ENTER", ev = "HOVER NEWFILE ENTER |", ev
move_to "OPENFILE": ev = events$
check "to OPENFILE: LEAVE NEWFILE, then ENTER OPENFILE", ev = "HOVER NEWFILE LEAVE | HOVER OPENFILE ENTER |", ev
centre "OPENFILE", x, y
UX_mouse x + 2, y, 0: settle: ev = events$
check "moving within it: no event", ev = "", ev
move_to "away": ev = events$
check "off it: HOVER OPENFILE LEAVE", ev = "HOVER OPENFILE LEAVE |", ev
move_to "mo": ev = events$
check "an element without hover: no HOVER event", ev = "", ev

' -- reorder=: an item dragged by its grip
UX_free
html = "<style>body { padding: 4px; } div.it { display: block; width: 100px; height: 20px; } span.ux-grip { display: inline-block; width: 12px; height: 12px; }</style><div reorder=LANES>" + _
       "<div class=it id=i1><span class=ux-grip id=g1>=</span><button name=B1>A</button></div><div class=it id=i2><span class=ux-grip id=g2>=</span>B</div><div class=it id=i3><span class=ux-grip id=g3>=</span>C</div></div>"
f = UX_load_string%(html): UX_size 320, 240: settle
check "drag the first below the last: ORDER 1 3", order$("g1", "i3", 8) = "LANES 1 3 1 3", ""
check "the last above the first: 3 1", order$("g3", "i1", -8) = "LANES 3 1 3 1", ""
check "the first a little past the second's middle: 1 2", order$("g1", "i2", 4) = "LANES 1 2 1 2", ""
check "let go over its own place: nothing", order$("g2", "i2", 6) = "", ""
check "not by its other parts", order$("B1", "i3", 8) = "", ""
UX_free: f = UX_load_string%(OLD_HTML): UX_size 320, 240: settle: move_to "mo": ev = events$

' -- themes
t = UX_themes$
n = count_lines&(t)
check "UX_themes$ lists the shipped themes (" + _TRIM$(STR$(n)) + ")", n >= 9 _ANDALSO INSTR(CHR$(10) + t + CHR$(10), CHR$(10) + "light" + CHR$(10)) > 0, t
check "no theme to begin with", UX_theme_name$ = "", UX_theme_name$
bg = px_bg~&
UX_set "WHO", "GRACE": settle
n = UX_num#("ENTERS") ' (the mouse is still over the on-mouseover pad: a reload must not count it again)
check "UX_theme% " + CHR$(34) + "qb64pe" + CHR$(34), UX_theme%("qb64pe") <> 0 _ANDALSO UX_theme_name$ = "qb64pe", UX_theme_name$
settle
check "the qb64pe theme: --ux-bg is #000080", letv$("ux-bg") = "#000080", letv$("ux-bg")
check "the form is drawn with it (blue)", px_bg~& = _RGB32(0, 0, 128), HEX$(px_bg~&)
check "a theme keeps the form's values", UX_get$("WHO") = "GRACE" _ANDALSO UX_num#("ENTERS") = n, UX_get$("WHO") + STR$(UX_num#("ENTERS"))
check "the light theme by file name", UX_theme%(UX_HOME + "/THEMES/light.css") <> 0 _ANDALSO UX_theme_name$ = "light", UX_theme_name$
check "light leaves no qb64pe value behind", letv$("ux-bg") <> "#000080" _ANDALSO LEN(letv$("ux-bg")) > 0, letv$("ux-bg")
check "CSS text: a theme of one value", UX_theme%("/* --ux-accent in a comment */ :root { --ux-bg: #102030; }") <> 0, ""
settle
check "CSS text: --ux-bg #102030 drawn", px_bg~& = _RGB32(16, 32, 48), HEX$(px_bg~&)
check "CSS text: nothing taken from its comment", letv$("ux-accent") = "", letv$("ux-accent")
check "a theme that is not there: 0, the last one kept", UX_theme%("no-such-theme") = 0 _ANDALSO px_bg~& = _RGB32(16, 32, 48), UX_LAST_ERROR
ff = UX_theme%("")
settle
check "UX_theme% " + CHR$(34) + CHR$(34) + ": the default again", ff <> 0 _ANDALSO UX_theme_name$ = "" _ANDALSO px_bg~& = bg _ANDALSO letv$("ux-bg") = "", HEX$(px_bg~&) + " / " + HEX$(bg)
' -- on-change=: its statements read the value the change stored, never the one before it. C + the
' control's letter takes its value; every kind of control has one.
UX_free
html = "<style>body { padding: 4px; } input[type=range] { width: 200px; } div { display: block; margin-bottom: 4px; }</style>"
html = html + oc$("<input type=range name=A min=0 max=100 value=0 ", "A", ">") + oc$("<input type=number name=B min=0 max=50 value=5 ", "B", ">")
html = html + oc$("<input type=text name=D value='' ", "D", ">") + oc$("<textarea name=E rows=2 ", "E", "></textarea>")
html = html + oc$("<select name=F ", "F", "><option value=1>ONE</option><option value=2>TWO</option><option value=3>THREE</option></select>")
html = html + oc$("<input type=checkbox name=G ", "G", ">") + oc$("<input type=checkbox switch name=H ", "H", ">")
html = html + "<div>" + oc$("<input type=radio name=I value=1 checked ", "I", ">") + oc$("<input type=radio id=I2 name=I value=2 ", "I", ">") + "</div><div id=away>AWAY</div>"
f = UX_load_string%(html): UX_size 320, 400: settle
check "on-change: the form loads", f > 0, UX_LAST_ERROR
n = UX_box&("[name=A]", 0): centre "A", x, y
UX_mouse n + 50, y, 0: settle: UX_mouse n + 50, y, 1: settle
check "on-change, a slider pressed: the new value", UX_num#("A") > 0 _ANDALSO same%("A"), both$("A")
t = UX_get$("A"): UX_mouse n + 120, y, 1: settle
check "... while it is dragged: each step's own", UX_get$("A") <> t _ANDALSO same%("A"), both$("A")
t = UX_get$("A"): UX_mouse n + 180, y, 1: settle
check "... and the next", UX_get$("A") <> t _ANDALSO same%("A"), both$("A")
UX_mouse n + 180, y, 0: settle
check "... and let go", same%("A"), both$("A")
press "B": wipe: typed "42"
check "on-change, a number box typed in: 42", UX_num#("B") = 42 _ANDALSO same%("B"), both$("B")
wipe: typed "90": press "away"
check "... 90 typed, 50 as it is left: 50", UX_num#("B") = 50 _ANDALSO same%("B"), both$("B")
press "B": wipe: typed "77": typed CHR$(13)
check "... 77 and Enter: 50", UX_num#("B") = 50 _ANDALSO same%("B"), both$("B")
press "D": typed "HEY"
check "on-change, a text field: HEY", UX_get$("D") = "HEY" _ANDALSO same%("D"), both$("D")
press "E": typed "TWO"
check "on-change, a text area: TWO", UX_get$("E") = "TWO" _ANDALSO same%("E"), both$("E")
ff = UX_focus%("[name=F]"): settle: f = UX_key%(20480): settle
check "on-change, a dropdown: 2", UX_num#("F") = 2 _ANDALSO same%("F"), both$("F")
press "G": check "on-change, a checkbox: on", UX_num#("G") = -1 _ANDALSO same%("G"), both$("G")
press "G": check "... and off", UX_num#("G") = 0 _ANDALSO same%("G"), both$("G")
press "H": check "on-change, a switch: on", UX_num#("H") = -1 _ANDALSO same%("H"), both$("H")
press "I2": check "on-change, a radio button: 2", UX_num#("I") = 2 _ANDALSO same%("I"), both$("I")
UX_free
_SAVEIMAGE _STARTDIR$ + "/build/ux-states.png", _DEST
_DEST _CONSOLE
PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

FUNCTION oc$ (head AS STRING, nm AS STRING, tail AS STRING) ' a control whose on-change= copies its value to C + nm
    DIM h AS STRING
    IF INSTR(OC_SEEN, nm) = 0 THEN OC_SEEN = OC_SEEN + nm: h = "<input type=hidden name=C" + nm + " value='-'>"
    oc$ = h + "<div>" + head + "on-change=" + CHR$(34) + "C" + nm + " = " + nm + CHR$(34) + tail + "</div>"
END FUNCTION

FUNCTION same% (nm AS STRING) ' the copy is the value
    same% = (UX_get$("C" + nm) = UX_get$(nm))
END FUNCTION

FUNCTION both$ (nm AS STRING)
    both$ = nm + " = " + UX_get$(nm) + ", ITS COPY = " + UX_get$("C" + nm)
END FUNCTION

SUB press (sel AS STRING) ' a click on it
    DIM cx AS LONG, cy AS LONG
    centre sel, cx, cy
    UX_mouse cx, cy, 0: settle: UX_mouse cx, cy, 1: settle: UX_mouse cx, cy, 0: settle
END SUB

SUB wipe ' the field's text away
    DIM i AS LONG, r AS INTEGER
    FOR i = 1 TO 6: r = UX_key%(20224): r = UX_key%(8): settle
    NEXT
END SUB

SUB typed (s AS STRING) ' keys, one at a time
    DIM i AS LONG, r AS INTEGER
    FOR i = 1 TO LEN(s): r = UX_key%(ASC(s, i)): settle
    NEXT
END SUB

SUB settle ' draw until nothing changes
    DIM j AS LONG
    FOR j = 1 TO 6
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

SUB centre (sel AS STRING, cx AS LONG, cy AS LONG) ' an element's middle (by id, or its name)
    DIM s AS STRING
    s = sel: IF UX_box&(s, 2) <= 0 THEN s = "[name=" + sel + "]"
    cx = UX_box&(s, 0) + UX_box&(s, 2) \ 2: cy = UX_box&(s, 1) + UX_box&(s, 3) \ 2
END SUB

SUB move_to (sel AS STRING)
    DIM cx AS LONG, cy AS LONG
    centre sel, cx, cy
    UX_mouse cx, cy, 0: settle
END SUB

FUNCTION order$ (grip AS STRING, onto AS STRING, dy AS LONG) ' drag grip to onto's middle + dy: the ORDER event
    DIM x AS LONG, y AS LONG, s AS STRING
    centre grip, x, y: UX_mouse x, y, 0: settle: UX_mouse x, y, 1: settle
    centre onto, x, y: UX_mouse x, y + dy \ 2, 1: settle: UX_mouse x, y + dy, 1: settle: UX_mouse x, y + dy, 0: settle
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_ORDER THEN s = s + UX_EVENT.target + " " + UX_EVENT.value + STR$(UX_EVENT.x) + STR$(UX_EVENT.y)
    LOOP
    order$ = s
END FUNCTION

FUNCTION events$ ' every waiting event, "KIND TARGET VALUE |" (HOVER only; the others are dropped)
    DIM s AS STRING
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_HOVER THEN
            IF LEN(s) THEN s = s + " "
            s = s + "HOVER " + UX_EVENT.target + " " + UX_EVENT.value + " |"
        END IF
    LOOP
    events$ = s
END FUNCTION

FUNCTION px_bg~& ' the form's background, a corner pixel
    DIM os AS LONG
    os = _SOURCE: _SOURCE UX_image&
    px_bg~& = POINT(_WIDTH(UX_image&) - 2, _HEIGHT(UX_image&) - 2) OR &HFF000000
    _SOURCE os
END FUNCTION

FUNCTION letv$ (k AS STRING) ' a value UX_let gave (a theme's, without its --)
    DIM found AS INTEGER
    letv$ = UX_let_get$(k, found)
END FUNCTION

FUNCTION count_lines& (s AS STRING)
    DIM i AS LONG, n AS LONG
    IF LEN(s) = 0 THEN EXIT FUNCTION
    n = 1
    FOR i = 1 TO LEN(s): IF ASC(s, i) = 10 THEN n = n + 1
    NEXT
    IF RIGHT$(s, 1) = CHR$(10) THEN n = n - 1
    count_lines& = n
END FUNCTION

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
