' ============================================================================
' LOGIC.BAS - the LOGIC control, from QB64-PE.
'
' What needs no program: show-if / enable-if, {expressions} in text, attributes and styles, on-click /
' on-change statements, hidden values. BASIC-flavoured: = <> < > AND OR NOT MOD \ IIF() UCASE$() LEN()
' ... (docs/SUPPORT.md section 6).
'
' Here: the form does it all; the program reads the result.
'
' The form:  logic.html (open it in a browser to design it)
' Build:     qb64pe -x -o logic LOGIC.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 400, 32)
_TITLE "UX - LOGIC"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/logic.html") = 0 THEN PRINT UX_LAST_ERROR: END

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
