' ============================================================================
' IMAGE.BAS - the IMAGE control, from QB64-PE.
'
' A picture: <img src>. A file beside the form (PNG, JPG, BMP, GIF, TGA), sized by width / height
' or CSS. image-rendering: pixelated keeps pixel art sharp (the default). No value, no events.
'
' Here: a picture in a button: the button sends the CLICK.
'
' The form:  image.html (open it in a browser to design it)
' Build:     qb64pe -x -o image IMAGE.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - IMAGE"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/image.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CLICK THEN say "CLICK " + UX_EVENT.target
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
