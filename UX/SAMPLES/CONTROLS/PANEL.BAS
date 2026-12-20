' ============================================================================
' PANEL.BAS - the PANEL control, from QB64-PE.
'
' A window that floats in the form: <panel id title x y width height>. Drag its bar, size its
' edges, double-click the bar to fold it, x to close it. UX_window_open / UX_window_close show and
' hide it; the user closing it is a CLOSE event. closed: hidden at first.
'
' Here: shown and hidden from the program; CLOSE when its x was pressed.
'
' The form:  panel.html (open it in a browser to design it)
' Build:     qb64pe -x -o panel PANEL.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - PANEL"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/panel.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "SHOWTOOLS" THEN UX_window_open "TOOLWIN"
                IF UX_EVENT.target = "HIDETOOLS" THEN UX_window_close "TOOLWIN"
            CASE UX_EV_CLOSE: say UX_EVENT.target + " WAS CLOSED"
            CASE UX_EV_CHANGE: say UX_EVENT.target + " = " + UX_EVENT.value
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
