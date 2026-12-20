' ============================================================================
' SLIDER.BAS - the SLIDER control, from QB64-PE.
'
' A number by sliding: <input type="range" min max step value>. INPUT while it moves, CHANGE when
' let go. The arrow keys move it while it has the keyboard; with UX_value_keys the wheel does too.
'
' Here: INPUT while it moves (follow it live), CHANGE when it is let go (do the slow work).
'
' The form:  slider.html (open it in a browser to design it)
' Build:     qb64pe -x -o slider SLIDER.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 420, 32)
_TITLE "UX - SLIDER"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/slider.html") = 0 THEN PRINT UX_LAST_ERROR: END
UX_value_keys _TRUE ' the wheel over a slider moves it, a double-click puts its first value back

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_INPUT: say UX_EVENT.target + " MOVING:" + STR$(UX_num#(UX_EVENT.target))
            CASE UX_EV_CHANGE: say UX_EVENT.target + " SET TO" + STR$(UX_num#(UX_EVENT.target))
        END SELECT
    LOOP
    _DISPLAY
    _LIMIT 60
LOOP UNTIL _EXIT
UX_shutdown
SYSTEM

' the line at the bottom of the form
SUB say (text AS STRING)
    UX_set "SAID", text
END SUB

'$INCLUDE:'../../UX.BM'
'$INCLUDE:'../../UX-HOST-DEFAULT.BM'
