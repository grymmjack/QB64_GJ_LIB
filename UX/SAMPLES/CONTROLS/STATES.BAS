' ============================================================================
' STATES.BAS - the mouse and the states of things, from QB64-PE.
'
' CSS :hover / :active / :focus / :disabled need no code, nor do on-mouseover= / on-mouseout= /
' on-mousedown= / on-mouseup= / on-click= / on-dblclick= / on-focus= / on-blur= (BASIC statements
' the form runs). An element with a name and the hover attribute sends the program HOVER
' events: value ENTER when the mouse comes onto it, LEAVE when it goes.
'
' Here: HOVER says what a button would do, before it is clicked; CLICK does it.
'
' The form:  states.html (open it in a browser to design it)
' Build:     qb64pe -x -o states STATES.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(520, 560, 32)
_TITLE "UX - MOUSE + STATES"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/states.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_HOVER
                IF UX_EVENT.value = "ENTER" THEN say what_it_does$(UX_EVENT.target) ELSE say ""
            CASE UX_EV_CLICK
                SELECT CASE UX_EVENT.target
                    CASE "NEWFILE", "OPENFILE", "SAVEFILE": say "CLICKED: " + what_it_does$(UX_EVENT.target)
                    CASE "LAUNCH": say "LIFT-OFF"
                END SELECT
        END SELECT
    LOOP
    _DISPLAY
    _LIMIT 60
LOOP UNTIL _EXIT
UX_shutdown
SYSTEM

' what a button would do: the help line while the mouse is on it
FUNCTION what_it_does$ (nm AS STRING)
    SELECT CASE nm
        CASE "NEWFILE": what_it_does$ = "NEW - AN EMPTY PICTURE"
        CASE "OPENFILE": what_it_does$ = "OPEN - A PICTURE FROM A FILE"
        CASE "SAVEFILE": what_it_does$ = "SAVE - THIS PICTURE TO ITS FILE"
    END SELECT
END FUNCTION

' the line at the bottom of the form
SUB say (text AS STRING)
    UX_set "SAID", text
END SUB

'$INCLUDE:'../../UX.BM'
'$INCLUDE:'../../UX-HOST-DEFAULT.BM'
