' ============================================================================
' TREE.BAS - the TREE control, from QB64-PE.
'
' Things in things: <tree name> of <node label value open selected>, nested. The value is the
' chosen node's value= (else its label): one CHANGE each; a double-click is also a CLICK. The twisty,
' Left / Right or Space open and close.
'
' Here: a choice is a CHANGE, a double-click also a CLICK with the node in .value.
'
' The form:  tree.html (open it in a browser to design it)
' Build:     qb64pe -x -o tree TREE.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - TREE"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/tree.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: say "CHOSE " + UX_EVENT.value
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "SHOWRUN" THEN UX_set "ASSET", "hero/run"
                IF UX_EVENT.target = "ASSET" THEN say "OPEN " + UX_EVENT.value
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
