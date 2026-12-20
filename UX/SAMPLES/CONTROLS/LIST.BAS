' ============================================================================
' LIST.BAS - the LIST control, from QB64-PE.
'
' One or several of many, in a box that scrolls: <select size="N">, with multiple for several.
' The value is the chosen one's; several are joined by | in the list's order. Each choice is one
' CHANGE. Arrows, Home / End, PgUp / PgDn work while it has the keyboard.
'
' Here: several chosen: split the value at |.
'
' The form:  list.html (open it in a browser to design it)
' Build:     qb64pe -x -o list LIST.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM i AS LONG, n AS LONG

SCREEN _NEWIMAGE(480, 400, 32)
_TITLE "UX - LIST"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/list.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            SELECT CASE UX_EVENT.target
                CASE "TOOL": say "TOOL: " + UX_EVENT.value
                CASE "TAGS" ' "SPRITE|DRAFT": count them
                    n = 0
                    IF LEN(UX_EVENT.value) THEN
                        n = 1
                        FOR i = 1 TO LEN(UX_EVENT.value)
                            IF MID$(UX_EVENT.value, i, 1) = "|" THEN n = n + 1
                        NEXT
                    END IF
                    say _TRIM$(STR$(n)) + " CHOSEN"
            END SELECT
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
