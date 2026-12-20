' ============================================================================
' TABLE.BAS - the TABLE control, from QB64-PE.
'
' Rows and columns: <table name>. The value is the chosen row's value= (else its first cell): one
' CHANGE each; a double-click is also a CLICK. sortable: a click on a heading sorts. resizable: a
' heading's right edge drags. data-rows="NAME": the rows come from the program - a line per row,
' CHR$(9) between its cells.
'
' Here: data-rows: the program sets every row in one go.
'
' The form:  table.html (open it in a browser to design it)
' Build:     qb64pe -x -o table TABLE.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM i AS LONG, rows AS STRING

SCREEN _NEWIMAGE(480, 400, 32)
_TITLE "UX - TABLE"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/table.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: say UX_EVENT.target + ": " + UX_EVENT.value
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "FILLROWS" THEN
                    rows = ""
                    FOR i = 1 TO 20
                        rows = rows + _TRIM$(STR$(i)) + CHR$(9) + _TRIM$(STR$(i * i)) + CHR$(10)
                    NEXT
                    UX_set "SQUAREROWS", rows
                    say "20 ROWS"
                END IF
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
