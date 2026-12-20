' ============================================================================
' UX-EXAMPLE.BAS - a picture with its controls beside it: the smallest useful
' UX program. The form is UX-EXAMPLE.html; the program reads its values by name
' every frame and draws.
'
' Build:  native/build.sh             (Windows: native\build.bat C:\path\to\qb64pe)
'         qb64pe -x -o ux-example UX-EXAMPLE.BAS
'
' Every control by itself: SAMPLES/CONTROLS. All of them to try: UX-SANDBOX.BAS.
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'UX.BI'

DIM ink AS _UNSIGNED LONG, ok AS INTEGER, r AS LONG

SCREEN _NEWIMAGE(720, 400, 32)
_TITLE "UX EXAMPLE"
IF UX_load%(UX_HOME + "/UX-EXAMPLE.html") = 0 THEN PRINT UX_LAST_ERROR: END
UX_place 400, 0 ' the form takes the right part of the window ...
UX_size 320, 400

DO
    CLS , _RGB32(16, 18, 24) ' ... and the program draws in the rest
    ink = UX_color~&(UX_get$("INK"), ok)
    r = UX_num#("SIZE")
    IF UX_get$("SHAPE") = "CIRCLE" THEN
        CIRCLE (200, 200), r, ink
        IF UX_num#("FILLED") THEN PAINT (200, 200), ink
    ELSEIF UX_num#("FILLED") THEN
        LINE (200 - r, 200 - r)-(200 + r, 200 + r), ink, BF
    ELSE
        LINE (200 - r, 200 - r)-(200 + r, 200 + r), ink, B
    END IF

    UX_frame ' the mouse and keys to the form, the form on the screen
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_CLICK _ANDALSO UX_EVENT.target = "SAVE" THEN
            _SAVEIMAGE "UX-EXAMPLE.png", 0
            UX_set "SAVED", "-1"
        END IF
    LOOP
    _DISPLAY
    _LIMIT 60
LOOP UNTIL _EXIT
UX_shutdown
SYSTEM

'$INCLUDE:'UX.BM'
'$INCLUDE:'UX-HOST-DEFAULT.BM'
