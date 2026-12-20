' ============================================================================
' MENU.BAS - the MENU control, from QB64-PE.
'
' A popup menu: <menu id> of <li>. menu="ID" on an element opens it on a click, contextmenu="ID"
' on a right-click; UX_menu opens one from the program. An item is a CLICK with its name (or an
' ACTION with action=); type="checkbox" / "radio" items are values.
'
' Here: an item is a CLICK by name, a checkbox / radio item a value.
'
' The form:  menu.html (open it in a browser to design it)
' Build:     qb64pe -x -o menu MENU.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - MENU"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/menu.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CLICK: IF LEN(UX_EVENT.target) THEN say "CHOSE " + UX_EVENT.target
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
