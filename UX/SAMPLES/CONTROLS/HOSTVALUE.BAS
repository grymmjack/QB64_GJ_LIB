' ============================================================================
' HOSTVALUE.BAS - the HOST VALUES control, from QB64-PE.
'
' The program's own settings in a form: host-value="NAME" shows one and writes it back as it
' changes (UX_host_value$ / UX_host_value_set); {NAME} and var(--NAME) ask the program too
' (UX_host_var$). With the default host all of them are UX_let / UX_let_get$.
'
' Here: the settings are set before the form loads, and are current after every change.
'
' The form:  hostvalue.html (open it in a browser to design it)
' Build:     qb64pe -x -o hostvalue HOSTVALUE.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM found AS INTEGER

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - HOST VALUES"
UX_let "VOLUME", "8": UX_let "PLAYER", "ADA": UX_let "brand", "#2c6e49"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/hostvalue.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CHANGE THEN say "VOLUME IS " + UX_let_get$("VOLUME", found) + ", PLAYER IS " + UX_let_get$("PLAYER", found)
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
