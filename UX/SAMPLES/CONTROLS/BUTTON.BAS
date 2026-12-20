' ============================================================================
' BUTTON.BAS - the BUTTON control, from QB64-PE.
'
' A button: <button>. CLICK (target = its name), or with action= an ACTION / SUBMIT / CANCEL /
' RESET event. toggle: a button that stays down, its value TRUE (-1) or 0.
'
' Here: CLICK by name, ACTION by action, and the toggles as values.
'
' The form:  button.html (open it in a browser to design it)
' Build:     qb64pe -x -o button BUTTON.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 420, 32)
_TITLE "UX - BUTTON"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/button.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CLICK
                SELECT CASE UX_EVENT.target
                    CASE "GO": say "OFF WE GO"
                    CASE "SAVE": say "SAVED"
                    CASE "REMOVE": say "REMOVED"
                END SELECT
            CASE UX_EV_CHANGE: say UX_EVENT.target + " IS NOW " + _IIF(UX_num#(UX_EVENT.target), "DOWN", "UP") ' (a toggle)
            CASE UX_EV_ACTION: say "ACTION " + UX_EVENT.value
            CASE UX_EV_SUBMIT: say "OK"
            CASE UX_EV_CANCEL: say "CANCEL"
            CASE UX_EV_RESET: say "THE FIRST VALUES ARE BACK"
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
