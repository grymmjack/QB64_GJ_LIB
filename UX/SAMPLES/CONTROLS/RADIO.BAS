' ============================================================================
' RADIO.BAS - the RADIO control, from QB64-PE.
'
' One of a few, all in sight: <input type="radio"> with the same name=. The value is the chosen
' one's value=; each choice is one CHANGE.
'
' Here: UX_get$() is the chosen value.
'
' The form:  radio.html (open it in a browser to design it)
' Build:     qb64pe -x -o radio RADIO.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - RADIO"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/radio.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN
            SELECT CASE UX_EVENT.target
                CASE "SIZE": say "SIZE " + UX_get$("SIZE")
                CASE "BLEND": say "BLEND: " + UX_EVENT.value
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
