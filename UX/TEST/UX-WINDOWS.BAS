' UX-WINDOWS.BAS - windows in a form (M4-1): <panel> / <dialog> placed, shown / hidden
' (UX_window_open / _close / _shown%), a modal one's backdrop and Esc, a dialog's buttons
' closing it, moved by the bar, sized by the edges, raised by a press, folded by a
' double-click on the bar, kept in the form; UX_run%'s form as a modal window of its own.
' Run from TEST/. Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM f AS LONG, h AS STRING, ev AS STRING, x0 AS LONG, y0 AS LONG, w0 AS LONG, h0 AS LONG, bh AS LONG, r AS LONG
_DEST _NEWIMAGE(480, 360, 32)
IF UX_start% = 0 THEN _DEST _CONSOLE: PRINT "UX_start% failed: "; UX_LAST_ERROR: SYSTEM 99

h = "<form id='APP'><button name='GO'>GO</button>"
h = h + "<panel id='TOOLS' title='TOOLS' x='10' y='40' width='120' height='80'><p>BODY</p></panel>"
h = h + "<dialog id='ASK' title='SURE?' modal width='160'><p>REALLY?</p><button type='submit' name='YES'>YES</button> <button action='cancel' name='NO'>NO</button></dialog>"
h = h + "<dialog id='INFO' title='INFO' open x='300' y='200' width='100'><p>HI</p></dialog>"
h = h + "<input type='text' name='NOTE' value='A'></form>"
f = UX_load_string%(h)
IF f = 0 THEN _DEST _CONSOLE: PRINT "the form did not load: "; UX_LAST_ERROR: SYSTEM 99
settle
ev = polled$

' -- placed, shown / hidden
check "values: NOTE only (no window settings)", UX_values$ = "NOTE=A" + CHR$(10), UX_values$
check "TOOLS (a panel): shown at x 10 y 40, 120 x 80", UX_box&("#TOOLS", 4) = 1 AND UX_box&("#TOOLS", 0) = 10 AND UX_box&("#TOOLS", 1) = 40 AND UX_box&("#TOOLS", 2) = 120 AND UX_box&("#TOOLS", 3) = 80, boxOf$("#TOOLS")
check "its bar has the title, a close button", UX_box&("#TOOLS .ux-win-title", 4) = 1 AND UX_box&("#TOOLS .ux-win-close", 4) = 1, ""
check "ASK (a dialog, not open): hidden, no backdrop", UX_box&("#ASK", 4) = 0 AND UX_window_shown%("ASK") = 0 AND UX_box&("div.ux-backdrop", 4) = 0, ""
check "INFO (open): shown at 300, 200", UX_window_shown%("info") AND UX_box&("#INFO", 0) = 300 AND UX_box&("#INFO", 1) = 200, boxOf$("#INFO")
check "no such window: not shown", UX_window_shown%("NOPE") = 0, ""

' -- a modal dialog: centred, a backdrop, in front; Esc closes it (CLOSE ASK)
UX_window_open "ask": settle: settle
w0 = UX_box&("#ASK", 2): h0 = UX_box&("#ASK", 3)
check "UX_window_open ASK: shown, centred", UX_window_shown%("ASK") AND ABS(UX_box&("#ASK", 0) - (480 - w0) \ 2) <= 1 AND ABS(UX_box&("#ASK", 1) - (360 - h0) \ 2) <= 1, boxOf$("#ASK")
check "its backdrop shows; it is in front", UX_box&("div.ux-backdrop", 4) = 1 AND UX_box&("#ASK.ux-front", 4) = 1 AND UX_box&("#TOOLS.ux-front", 4) = -1, ""
ev = polled$
check "the program opened it: no event", ev = "", ev
r = UX_key%(27): r = UX_key%(-27): settle
ev = polled$
check "Esc: it closes, CLOSE ASK, the backdrop goes", UX_window_shown%("ASK") = 0 AND ev = "KIND 8 ASK" AND UX_box&("div.ux-backdrop", 4) = 0, ev

' -- a dialog's buttons: SUBMIT YES, then CLOSE ASK (value YES); the form goes on
UX_window_open "ASK": settle: settle
click "#ASK button[name=YES]"
ev = allPolled$
check "YES: SUBMIT YES, CLOSE ASK YES; hidden; the form goes on", ev = "KIND 4 YES|KIND 8 ASK YES|" AND UX_window_shown%("ASK") = 0 AND UX_result% = 0, ev
UX_window_open "ASK": settle: settle
check "opened again: centred again (as placed)", UX_window_shown%("ASK"), ""
click "#ASK button[name=NO]"
ev = allPolled$
check "NO: CANCEL NO, CLOSE ASK NO", ev = "KIND 5 NO|KIND 8 ASK NO|" AND UX_window_shown%("ASK") = 0 AND UX_result% = 0, ev

' -- moved by its bar
x0 = UX_box&("#TOOLS .ux-win-title", 0) + 10: y0 = UX_box&("#TOOLS .ux-win-title", 1) + 3
drag x0, y0, x0 + 30, y0 + 20
check "TOOLS dragged by its bar 30, 20: at 40, 60", UX_box&("#TOOLS", 0) = 40 AND UX_box&("#TOOLS", 1) = 60, boxOf$("#TOOLS")
' -- sized by its bottom-right corner
x0 = UX_box&("#TOOLS", 0) + UX_box&("#TOOLS", 2) - 2: y0 = UX_box&("#TOOLS", 1) + UX_box&("#TOOLS", 3) - 2
drag x0, y0, x0 + 20, y0 + 10
check "its corner dragged 20, 10: 140 x 90, still at 40, 60", UX_box&("#TOOLS", 2) = 140 AND UX_box&("#TOOLS", 3) = 90 AND UX_box&("#TOOLS", 0) = 40 AND UX_box&("#TOOLS", 1) = 60, boxOf$("#TOOLS")
' -- its left edge: the right one stays
x0 = UX_box&("#TOOLS", 0) + 1: y0 = UX_box&("#TOOLS", 1) + 40
drag x0, y0, x0 - 10, y0
check "its left edge dragged -10: 150 wide at 30", UX_box&("#TOOLS", 2) = 150 AND UX_box&("#TOOLS", 0) = 30, boxOf$("#TOOLS")
' -- a dialog is not resizable unless it says so: INFO's edge moves nothing
x0 = UX_box&("#INFO", 0) + UX_box&("#INFO", 2) - 2: y0 = UX_box&("#INFO", 1) + UX_box&("#INFO", 3) - 2
w0 = UX_box&("#INFO", 2)
drag x0, y0, x0 + 30, y0 + 30
check "INFO (a dialog) is not sized by its edge", UX_box&("#INFO", 2) = w0 AND UX_box&("#INFO", 0) = 300, boxOf$("#INFO")

' -- raised by a press
click "#TOOLS p"
check "a press on TOOLS: it is in front, INFO is not", UX_box&("#TOOLS.ux-front", 4) = 1 AND UX_box&("#INFO.ux-front", 4) = -1, ""

' -- folded by a double-click on its bar, back by another
bh = UX_box&("#INFO .ux-win-bar", 3)
x0 = UX_box&("#INFO .ux-win-title", 0) + 5: y0 = UX_box&("#INFO .ux-win-title", 1) + 3
dblclick x0, y0
check "a double-click on INFO's bar: folded to it", UX_box&("#INFO .ux-win-body", 4) = 0 AND UX_box&("#INFO", 3) <= bh + 2, boxOf$("#INFO")
dblclick x0, y0
check "again: its body is back", UX_box&("#INFO .ux-win-body", 4) = 1 AND UX_box&("#INFO", 3) > bh + 10, boxOf$("#INFO")

' -- kept in the form: dragged far off, 40 px of it stay
x0 = UX_box&("#INFO .ux-win-title", 0) + 5: y0 = UX_box&("#INFO .ux-win-title", 1) + 3
drag x0, y0, x0 + 900, y0 + 900
check "dragged far right / down: its left at 440 (40 px in), its bar in the form", UX_box&("#INFO", 0) = 440 AND UX_box&("#INFO", 1) <= 360 - bh, boxOf$("#INFO")

'-- its close button: CLOSE TOOLS
click "#TOOLS .ux-win-close"
ev = polled$
check "TOOLS' close button: hidden, CLOSE TOOLS", UX_window_shown%("TOOLS") = 0 AND ev = "KIND 8 TOOLS", ev
UX_window_open "TOOLS": settle
check "UX_window_open TOOLS: back where it was", UX_window_shown%("TOOLS") AND UX_box&("#TOOLS", 0) = 30 AND UX_box&("#TOOLS", 1) = 60, boxOf$("#TOOLS")
UX_window_close "TOOLS": settle
check "UX_window_close TOOLS: hidden, no event", UX_window_shown%("TOOLS") = 0 AND polled$ = "", ""
UX_free

' -- UX_run%'s form: a modal window of its own (a title bar, x, Esc = CANCEL)
uxr_run_wrap 1
f = UX_load_string%("<form id='RUNME' title='PICK ONE'><p>HELLO</p><button type='submit' name='OK'>OK</button></form>")
uxr_run_wrap 0
settle: settle
check "the form in a modal window: shown, centred, its title", UX_box&("#UXRUN", 4) = 1 AND UX_box&("div.ux-backdrop", 4) = 1 AND ABS(UX_box&("#UXRUN", 0) - (480 - UX_box&("#UXRUN", 2)) \ 2) <= 1 AND INSTR(UX_text$("#UXRUN .ux-win-title"), "PICK ONE") > 0, UX_text$("#UXRUN .ux-win-title")
_SOURCE UX_image&
check "the screen behind it shows: dimmed at the corner, the window itself solid", _ALPHA32(POINT(2, 2)) > 0 AND _ALPHA32(POINT(2, 2)) < 200 AND _ALPHA32(POINT(UX_box&("#UXRUN", 0) + 5, UX_box&("#UXRUN", 1) + 5)) = 255, STR$(_ALPHA32(POINT(2, 2)))
r = UX_key%(27): r = UX_key%(-27): settle
check "Esc: CANCEL (the result 2), the window stays for UX_run% to end", UX_result% = UX_CANCEL, STR$(UX_result%)
UX_free
f = UX_load_string%("<form id='PLAIN'><p>X</p></form>"): settle
check "the next form is not wrapped", UX_box&("#UXRUN", 4) = -1, ""
UX_free

' -- a dialog whose id is a value's name too: its backdrop is still there
f = UX_load_string%("<form><dialog id='MODE' title='MODE' modal open><p>X</p></dialog><input type='text' name='MODE' value='A'></form>"): settle
check "a value named as the dialog: its backdrop shows", UX_box&("div.ux-backdrop", 4) = 1, STR$(UX_box&("div.ux-backdrop", 4))
UX_free

_DEST _CONSOLE: PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

SUB settle ' draw until nothing changes
    DIM j AS LONG
    FOR j = 1 TO 6
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

FUNCTION boxOf$ (sel AS STRING)
    boxOf$ = STR$(UX_box&(sel, 0)) + STR$(UX_box&(sel, 1)) + STR$(UX_box&(sel, 2)) + STR$(UX_box&(sel, 3))
END FUNCTION

' one event as "KIND TARGET [VALUE]" (FOCUS / INPUT skipped), "" = none
FUNCTION oneEvent$
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_FOCUS OR UX_EVENT.kind = UX_EV_INPUT THEN _CONTINUE
        oneEvent$ = "KIND" + STR$(UX_EVENT.kind) + " " + UX_EVENT.target + _IIF(LEN(UX_EVENT.value), " " + UX_EVENT.value, "")
        EXIT FUNCTION
    LOOP
END FUNCTION

' the last waiting event
FUNCTION polled$
    DIM r AS STRING, n AS STRING
    DO
        n = oneEvent$
        IF n = "" THEN EXIT DO
        r = n
    LOOP
    polled$ = r
END FUNCTION

' every waiting event, each followed by |
FUNCTION allPolled$
    DIM r AS STRING, n AS STRING
    DO
        n = oneEvent$
        IF n = "" THEN EXIT DO
        r = r + n + "|"
    LOOP
    allPolled$ = r
END FUNCTION

SUB click (sel AS STRING)
    DIM cx AS LONG, cy AS LONG
    IF UX_box&(sel, 0) < 0 THEN check "click " + sel + ": the element is there", 0, "": EXIT SUB
    cx = UX_box&(sel, 0) + UX_box&(sel, 2) \ 2
    cy = UX_box&(sel, 1) + UX_box&(sel, 3) \ 2
    UX_mouse cx, cy, 0: settle: UX_mouse cx, cy, 1: settle: UX_mouse cx, cy, 0
    settle
END SUB

SUB drag (ax AS LONG, ay AS LONG, bx AS LONG, by AS LONG)
    UX_mouse ax, ay, 0: settle: UX_mouse ax, ay, 1: settle
    UX_mouse (ax + bx) \ 2, (ay + by) \ 2, 1: settle
    UX_mouse bx, by, 1: settle: UX_mouse bx, by, 0
    settle
END SUB

SUB dblclick (ax AS LONG, ay AS LONG)
    UX_mouse ax, ay, 0: settle
    UX_mouse ax, ay, 1: settle: UX_mouse ax, ay, 0: settle
    UX_mouse ax, ay, 1: settle: UX_mouse ax, ay, 0: settle
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
