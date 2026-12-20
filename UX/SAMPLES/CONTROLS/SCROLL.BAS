' ============================================================================
' SCROLL.BAS - the SCROLL BOX control, from QB64-PE.
'
' More than fits: any box with overflow: auto (or overflow-y: auto) and a size. The wheel, the
' thumb, a press on the track. No value, no events.
'
' Here: nothing to do.
'
' The form:  scroll.html (open it in a browser to design it)
' Build:     qb64pe -x -o scroll SCROLL.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - SCROLL BOX"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/scroll.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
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
