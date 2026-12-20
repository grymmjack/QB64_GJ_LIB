' ============================================================================
' BROWSER.BAS - the BROWSER control, from QB64-PE.
'
' A file browser inside the form: <browser name path accept view sort places multiple>. The value
' is the chosen path (several joined by |): one CHANGE each; a double-click on a file is a CLICK
' with its path, going into a folder an OPEN. UX_browser changes the folder, view, sort and filter.
'
' Here: UX_browser drives it; a double-click is a CLICK with the path.
'
' The form:  browser.html (open it in a browser to design it)
' Build:     qb64pe -x -o browser BROWSER.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - BROWSER"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/browser.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE
                IF UX_EVENT.target = "LOOK" THEN UX_browser "FILES", "VIEW", UX_EVENT.value
                IF UX_EVENT.target = "ONLYPNG" THEN UX_browser "FILES", "FILTER", _IIF(UX_num#("ONLYPNG"), ".png", "")
            CASE UX_EV_CLICK: IF UX_EVENT.target = "FILES" THEN say "OPEN " + UX_EVENT.value
            CASE UX_EV_OPEN: say "NOW IN " + UX_EVENT.value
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
