' ============================================================================
' DROPDOWN.BAS - the DROPDOWN control, from QB64-PE.
'
' One of many, folded away: <select> of <option>. The value is the option's value= (else its
' text); a choice is one CHANGE. <optgroup label> puts a heading over some.
'
' Here: the value, and UX_choices$ for the list of them.
'
' The form:  dropdown.html (open it in a browser to design it)
' Build:     qb64pe -x -o dropdown DROPDOWN.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 420, 32)
_TITLE "UX - DROPDOWN"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/dropdown.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN say UX_EVENT.target + " = " + UX_EVENT.value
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
