' ============================================================================
' COLOR.BAS - the COLOR control, from QB64-PE.
'
' A color: <input type="color">. A swatch beside its #RRGGBB; a click on the swatch asks the host
' (UX_host_pick_color$, the OS's dialog unless the program has its own). Its value is the text
' "#RRGGBB"; UX_color~& makes it a QB64 color. A choice is one CHANGE.
'
' Here: UX_color~& turns "#RRGGBB" into a color to draw with.
'
' The form:  color.html (open it in a browser to design it)
' Build:     qb64pe -x -o color COLOR.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM c AS _UNSIGNED LONG, ok AS INTEGER

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - COLOR"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/color.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            c = UX_color~&(UX_get$("INK"), ok)
            IF ok THEN say "RED" + STR$(_RED32(c)) + ", GREEN" + STR$(_GREEN32(c)) + ", BLUE" + STR$(_BLUE32(c))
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
