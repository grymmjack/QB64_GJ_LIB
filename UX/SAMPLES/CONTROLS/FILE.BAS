' ============================================================================
' FILE.BAS - the FILE + FOLDER control, from QB64-PE.
'
' A path: <input type="file"> (accept= which), with save for a file to write, type="folder" for a
' folder. A field and a "..." button; the button asks the host (UX_host_browse$, the OS's dialogs
' unless the program has its own). The value is the path; a choice is one CHANGE.
'
' Here: the value is a path - typed, or chosen in the dialog.
'
' The form:  file.html (open it in a browser to design it)
' Build:     qb64pe -x -o file FILE.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - FILE + FOLDER"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/file.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            IF UX_EVENT.target = "PICTURE" _ANDALSO _FILEEXISTS(UX_EVENT.value) = 0 THEN
                say "NO SUCH FILE"
            ELSE
                say UX_EVENT.target + " = " + UX_EVENT.value
            END IF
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
