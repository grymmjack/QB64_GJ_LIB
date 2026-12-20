' ============================================================================
' TOOLTIP.BAS - the TOOLTIP + STATUS control, from QB64-PE.
'
' Help on any element: title="..." is a bubble half a second after the mouse stops, status="..." a
' line for the program to show at once (UX_host_status; the default host keeps it in UX_STATUS).
'
' Here: status= text arrives in UX_STATUS: the form shows it in {HELPLINE}.
'
' The form:  tooltip.html (open it in a browser to design it)
' Build:     qb64pe -x -o tooltip TOOLTIP.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - TOOLTIP + STATUS"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/tooltip.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    IF UX_get$("HELPLINE") <> UX_STATUS THEN UX_set "HELPLINE", UX_STATUS
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CLICK THEN say "CLICK"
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
