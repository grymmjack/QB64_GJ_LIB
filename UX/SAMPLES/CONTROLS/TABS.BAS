' ============================================================================
' TABS.BAS - the TABS control, from QB64-PE.
'
' Pages in one place: <tabs name> of <tab label>. The value is the shown tab's value= (else its
' label): a click is one CHANGE, and the program can switch by setting it.
'
' Here: UX_set "PAGE", "SOUND" shows that tab.
'
' The form:  tabs.html (open it in a browser to design it)
' Build:     qb64pe -x -o tabs TABS.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - TABS"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/tabs.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE: say UX_EVENT.target + " = " + UX_EVENT.value
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "NEXTPAGE" THEN
                    SELECT CASE UX_get$("PAGE")
                        CASE "GENERAL": UX_set "PAGE", "SOUND"
                        CASE "SOUND": UX_set "PAGE", "ABOUT"
                        CASE ELSE: UX_set "PAGE", "GENERAL"
                    END SELECT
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
