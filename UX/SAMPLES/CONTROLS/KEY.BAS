' ============================================================================
' KEY.BAS - the KEY control, from QB64-PE.
'
' A keyboard shortcut: <input type="key">. A click, then the next key with its Ctrl / Shift / Alt is
' the value ("CTRL+SHIFT+S"); Esc leaves it, Backspace clears it. One CHANGE. The host may name the
' key itself or keep it (UX_host_keyname$).
'
' Here: the value is the key's name.
'
' The form:  key.html (open it in a browser to design it)
' Build:     qb64pe -x -o key KEY.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - KEY"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/key.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            say UX_EVENT.target + _IIF(LEN(UX_EVENT.value), " IS " + UX_EVENT.value, " HAS NO KEY")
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
