' ============================================================================
' PROGRESS.BAS - the PROGRESS control, from QB64-PE.
'
' How far along: <progress value max>. Shows a number, never changes it: value="{NAME}" follows a
' value the program sets.
'
' Here: UX_setn "DONE", ... each frame moves the bar.
'
' The form:  progress.html (open it in a browser to design it)
' Build:     qb64pe -x -o progress PROGRESS.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM busy AS INTEGER

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - PROGRESS"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/progress.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    IF busy THEN ' (the work: a little each frame, so the window stays alive)
        UX_setn "DONE", UX_num#("DONE") + 1
        IF UX_num#("DONE") >= 100 THEN busy = _FALSE: say "FINISHED"
    END IF
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CLICK _ANDALSO UX_EVENT.target = "START" THEN UX_setn "DONE", 0: busy = _TRUE: say "WORKING..."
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
