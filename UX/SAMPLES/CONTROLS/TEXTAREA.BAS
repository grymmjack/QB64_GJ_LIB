' ============================================================================
' TEXTAREA.BAS - the TEXT AREA control, from QB64-PE.
'
' Several lines of text: <textarea>. Its value holds CHR$(10) between lines. INPUT per key, CHANGE
' when it loses the keyboard. Size it with CSS (or rows / cols).
'
' Here: the lines are separated by CHR$(10).
'
' The form:  textarea.html (open it in a browser to design it)
' Build:     qb64pe -x -o textarea TEXTAREA.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM i AS LONG, n AS LONG

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - TEXT AREA"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/textarea.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_INPUT _ANDALSO UX_EVENT.target = "NOTES" THEN
            n = 1
            FOR i = 1 TO LEN(UX_EVENT.value)
                IF ASC(UX_EVENT.value, i) = 10 THEN n = n + 1
            NEXT
            say _TRIM$(STR$(n)) + " LINES"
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
