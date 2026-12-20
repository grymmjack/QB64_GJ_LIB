' ============================================================================
' TEXTFIELD.BAS - the TEXT FIELD control, from QB64-PE.
'
' One line of text: <input type="text">, "password" (hidden as typed), "search" / "email" / "url" /
' "tel" (the same field). INPUT per key, CHANGE at Enter or when it loses the keyboard. Selection
' and the clipboard work as in any field.
'
' Here: INPUT per key, CHANGE once it is done.
'
' The form:  textfield.html (open it in a browser to design it)
' Build:     qb64pe -x -o textfield TEXTFIELD.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - TEXT FIELD"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/textfield.html") = 0 THEN PRINT UX_LAST_ERROR: END
IF UX_focus%("[name=FULLNAME]") THEN say "TYPE AWAY" ' the keyboard goes to NAME

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_INPUT: say "TYPING: " + UX_EVENT.value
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
