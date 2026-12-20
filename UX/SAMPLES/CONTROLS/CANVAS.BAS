' ============================================================================
' CANVAS.BAS - the CANVAS control, from QB64-PE.
'
' The program's own picture: <canvas name width height>, filled by UX_canvas "NAME", img&. The mouse
' on it is a CANVAS event (.value DOWN / DRAG / UP / MOVE / LEAVE, .x .y in the picture's pixels).
' zoom: the wheel zooms, the middle button pans; pixelated: whole pixels.
'
' Here: a small paint program: the form is the window, the canvas is the paper.
'
' The form:  canvas.html (open it in a browser to design it)
' Build:     qb64pe -x -o canvas CANVAS.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM SHARED paper AS LONG
DIM lastX AS LONG, lastY AS LONG, ink AS _UNSIGNED LONG, ok AS INTEGER

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - CANVAS"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/canvas.html") = 0 THEN PRINT UX_LAST_ERROR: END
paper = _NEWIMAGE(440, 200, 32)
_DEST paper: CLS , _RGB32(240, 236, 224): _DEST 0
UX_canvas "PAPERVIEW", paper

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CANVAS ' the mouse on the picture, in its own pixels
                IF (UX_EVENT.value = "DOWN" OR UX_EVENT.value = "DRAG") AND UX_EVENT.button = 1 THEN
                    ink = UX_color~&(UX_get$("BRUSHINK"), ok)
                    dab lastX, lastY, UX_EVENT.x, UX_EVENT.y, UX_num#("BRUSHSIZE") / 2, ink, UX_EVENT.value = "DOWN"
                    UX_canvas "PAPERVIEW", paper ' show what changed
                END IF
                lastX = UX_EVENT.x: lastY = UX_EVENT.y
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "CLEARPAPER" THEN
                    _DEST paper: CLS , _RGB32(240, 236, 224): _DEST 0
                    UX_canvas "PAPERVIEW", paper
                END IF
                IF UX_EVENT.target = "FITPAPER" THEN UX_canvas_zoom "PAPERVIEW", 0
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

' a brush stroke from x0, y0 to x1, y1 (isDot: just the one spot)
SUB dab (x0 AS LONG, y0 AS LONG, x1 AS LONG, y1 AS LONG, r AS DOUBLE, ink AS _UNSIGNED LONG, isDot AS INTEGER)
    DIM i AS LONG, n AS LONG, x AS DOUBLE, y AS DOUBLE, oldDest AS LONG
    oldDest = _DEST: _DEST paper
    n = _MAX(ABS(x1 - x0), ABS(y1 - y0)): IF isDot THEN n = 0
    FOR i = 0 TO n
        x = x1: y = y1
        IF n THEN x = x0 + (x1 - x0) * i / n: y = y0 + (y1 - y0) * i / n
        LINE (x - r, y - r)-(x + r - 1, y + r - 1), ink, BF
    NEXT
    _DEST oldDest
END SUB

'$INCLUDE:'../../UX.BM'
'$INCLUDE:'../../UX-HOST-DEFAULT.BM'
