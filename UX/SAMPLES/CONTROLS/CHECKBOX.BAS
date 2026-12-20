' ============================================================================
' CHECKBOX.BAS - the CHECKBOX control, from QB64-PE.
'
' Yes or no: <input type="checkbox">. Its value is TRUE (-1) or 0; each click is one CHANGE.
' Inside a <label> the text is clickable too.
'
' Here: UX_num#() is TRUE (-1) while it is checked.
'
' The form:  checkbox.html (open it in a browser to design it)
' Build:     qb64pe -x -o checkbox CHECKBOX.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - CHECKBOX"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/checkbox.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            IF UX_num#(UX_EVENT.target) THEN say UX_EVENT.target + " IS ON" ELSE say UX_EVENT.target + " IS OFF"
        END IF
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
