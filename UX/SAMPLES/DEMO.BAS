' DEMO.BAS - a standalone program with a UX form: plasma.html drives a plasma, live.
' Build (after ../native/build.sh): qb64pe -x -o ux-demo DEMO.BAS. ESC or the window's close
' button quits; RESET puts the form's values back; RENDER saves the picture as plasma.png.
' UX_DEMO_SHOT=file.png: draw a second of frames, save the window to the file, quit (a check
' that needs no one at the screen).
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO demoErr

CONST PW = 160, PH = 160 ' the plasma's own pixels (scaled up 3x)
DIM SHARED pic AS LONG
DIM f AS LONG, t AS DOUBLE, frames AS LONG, shot AS STRING, saved AS STRING

SCREEN _NEWIMAGE(800, 480, 32)
_TITLE "UX DEMO - PLASMA"
pic = _NEWIMAGE(PW, PH, 32)
UX_let "W", "480" ' the form's FREQ goes up to {W / 2}
f = UX_load%(UX_HOME + "/SAMPLES/plasma.html")
IF f = 0 THEN SCREEN 0: PRINT "UX DEMO: "; UX_LAST_ERROR: END
UX_size 320, 480
UX_place 480, 0
shot = ENVIRON$("UX_DEMO_SHOT")
_DISPLAY
DO
    t = t + (UX_num#("SPEED") / 1000)
    plasma t
    _PUTIMAGE (0, 0)-(479, 479), pic
    UX_frame
    DO WHILE UX_poll%
        IF UX_EVENT.kind = UX_EV_SUBMIT THEN
            _SAVEIMAGE _STARTDIR$ + "/plasma.png", pic
            saved = "SAVED PLASMA.PNG"
        END IF
    LOOP
    IF LEN(saved) THEN _PRINTSTRING (8, 8), saved
    _DISPLAY
    _LIMIT 60
    frames = frames + 1
    IF LEN(shot) _ANDALSO frames >= 60 THEN _SAVEIMAGE shot, 0: SYSTEM
LOOP UNTIL _KEYDOWN(27) OR _EXIT
UX_shutdown
SYSTEM

demoErr:
_LOGERROR "UX DEMO: error" + STR$(ERR) + " at line" + STR$(_ERRORLINE)
SYSTEM 98

' the plasma for the form's MODE / FREQ / TINT / WRAP at time tm
SUB plasma (tm AS DOUBLE)
    DIM x AS LONG, y AS LONG, v AS DOUBLE, fq AS DOUBLE, md AS STRING, tint AS _UNSIGNED LONG
    DIM ok AS INTEGER, m AS _MEM, o AS _OFFSET, k AS DOUBLE, dx AS DOUBLE, dy AS DOUBLE, wrap AS INTEGER
    md = UX_get$("MODE"): fq = UX_num#("FREQ") / 8: wrap = UX_num#("WRAP") <> 0
    tint = UX_color~&(UX_get$("TINT"), ok): IF ok = 0 THEN tint = _RGB32(255, 136, 0)
    m = _MEMIMAGE(pic): o = m.OFFSET
    FOR y = 0 TO PH - 1
        FOR x = 0 TO PW - 1
            SELECT CASE md
                CASE "NOISE": v = SIN(x * 0.31 + tm * 3) * COS(y * 0.27 - tm * 2) + SIN((x + y) * 0.11 + tm)
                CASE "RINGS": dx = x - PW / 2: dy = y - PH / 2: v = SIN(SQR(dx * dx + dy * dy) * 0.25 - tm * 4)
                CASE ELSE: v = SIN(x * fq * 0.1 + tm) + SIN(y * fq * 0.07 - tm * 1.3)
            END SELECT
            IF wrap THEN k = ABS(v - INT(v / 2) * 2 - 1) ELSE k = (v + 2) / 4
            IF k < 0 THEN k = 0
            IF k > 1 THEN k = 1
            _MEMPUT m, o, _RGB32(_RED32(tint) * k, _GREEN32(tint) * k, _BLUE32(tint) * k) AS _UNSIGNED LONG
            o = o + 4
        NEXT
    NEXT
    _MEMFREE m
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
