' ============================================================================
' SPINNER.BAS - the SPINNER control, from QB64-PE.
'
' A number by typing or stepping: <input type="number" min max step value>. The arrows beside it
' (held: again and again), Up / Down, Shift for ten steps. INPUT while typing, CHANGE when it is
' done; what is typed past min / max is brought back inside.
'
' Here: the number, kept inside min and max.
'
' The form:  spinner.html (open it in a browser to design it)
' Build:     qb64pe -x -o spinner SPINNER.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - SPINNER"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/spinner.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN say UX_EVENT.target + " =" + STR$(UX_num#(UX_EVENT.target))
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
