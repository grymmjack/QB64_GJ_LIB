' VIEWER.BAS - a standalone app on a UX form (viewer.html): a picture viewer. The browser
' picks a picture, the canvas shows it (the wheel zooms about the mouse, the middle button
' pans, a middle click fits it), FILE / VIEW menus, a floating ADJUST panel (brightness,
' contrast, invert, gray - live), a modal ABOUT dialog, a status line from the program.
' Build (after ../../native/build.sh): qb64pe -x -o viewer VIEWER.BAS
' UX_APP_SHOT=file.png: open SAMPLES/checker.png inverted with ADJUST shown, save the window
' to the file after a second, quit (a check that needs no one at the screen).
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
ON ERROR GOTO appErr

DIM SHARED orig AS LONG, shown AS LONG ' the picture as loaded, as adjusted
DIM f AS LONG, picked AS STRING, cur AS STRING, d AS STRING, shot AS STRING, frames AS LONG, quit AS INTEGER

SCREEN _NEWIMAGE(960, 600, 32)
_TITLE "PICTURE VIEWER"
f = UX_load%(UX_HOME + "/SAMPLES/APP/viewer.html")
IF f = 0 THEN SCREEN 0: PRINT "VIEWER: "; UX_LAST_ERROR: END
UX_browser "files", "PATH", UX_HOME + "/SAMPLES" ' (the library's samples: a picture or two)
shot = ENVIRON$("UX_APP_SHOT")
IF LEN(shot) THEN
    UX_set "FILES", UX_HOME + "/SAMPLES/checker.png"
    UX_setn "INVERT", -1
    UX_window_open "ADJUST"
END IF
_DISPLAY
DO
    ' a picture chosen (a click in the browser, or the program setting FILES)
    cur = UX_get$("FILES")
    IF cur <> picked THEN picked = cur: open_picture picked
    UX_frame
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CHANGE
                SELECT CASE UX_EVENT.target
                    CASE "BRIGHT", "CONTRAST", "INVERT", "GRAY": adjust
                    CASE "DETAILS": UX_browser "files", "VIEW", _IIF(UX_num#("DETAILS"), "DETAILS", "LIST")
                END SELECT
            CASE UX_EV_CLICK
                SELECT CASE UX_EVENT.target
                    CASE "OPENDIR"
                        d = _SELECTFOLDERDIALOG$("OPEN FOLDER")
                        IF LEN(d) THEN UX_browser "files", "PATH", d
                    CASE "SAVEAS"
                        IF shown < -1 THEN
                            d = _SAVEFILEDIALOG$("SAVE ADJUSTED AS PNG", "adjusted.png", "*.png", "PNG")
                            IF LEN(d) THEN _SAVEIMAGE d, shown, "PNG": UX_set "STATUS", "SAVED " + d
                        END IF
                    CASE "QUIT": quit = -1
                    CASE "FIT": UX_canvas_zoom "pic", 0
                    CASE "ONE": UX_canvas_zoom "pic", 1
                    CASE "TWO": UX_canvas_zoom "pic", 2
                    CASE "ADJUSTB": UX_window_open "ADJUST"
                    CASE "ABOUTB": UX_window_open "ABOUT"
                    CASE "RESETADJ"
                        UX_setn "BRIGHT", 0: UX_setn "CONTRAST", 0: UX_setn "INVERT", 0: UX_setn "GRAY", 0
                        adjust
                END SELECT
        END SELECT
    LOOP
    _DISPLAY
    _LIMIT 60
    frames = frames + 1
    IF LEN(shot) _ANDALSO frames >= 60 THEN _SAVEIMAGE shot, 0: quit = -1
LOOP UNTIL quit _ORELSE _EXIT
UX_shutdown
SYSTEM

appErr:
_LOGERROR "VIEWER: error" + STR$(ERR) + " at line" + STR$(_ERRORLINE)
RESUME NEXT

' load file$ (a picture or not), show it, say so on the status line
SUB open_picture (file$)
    DIM img AS LONG, nm AS STRING, i AS LONG
    IF LEN(file$) = 0 THEN EXIT SUB
    IF _FILEEXISTS(file$) = 0 THEN EXIT SUB ' (a folder)
    img = _LOADIMAGE(file$, 32)
    nm = file$
    FOR i = LEN(nm) TO 1 STEP -1
        IF MID$(nm, i, 1) = "/" OR MID$(nm, i, 1) = "\" THEN nm = MID$(nm, i + 1): EXIT FOR
    NEXT
    IF img >= -1 THEN UX_set "STATUS", UCASE$(nm) + ": NOT A PICTURE THIS PROGRAM CAN READ": EXIT SUB
    IF orig < -1 THEN _FREEIMAGE orig
    orig = img
    UX_set "STATUS", nm + "   " + _TRIM$(STR$(_WIDTH(orig))) + " X " + _TRIM$(STR$(_HEIGHT(orig))) + "   WHEEL: ZOOM   MIDDLE: PAN / FIT"
    adjust
    UX_canvas_zoom "pic", 0
END SUB

' the shown picture: orig with the ADJUST panel's values, on the canvas
SUB adjust
    DIM m AS _MEM, o AS _OFFSET, e AS _OFFSET, c AS _UNSIGNED LONG, r AS SINGLE, g AS SINGLE, b AS SINGLE
    DIM br AS SINGLE, ct AS SINGLE, inv AS INTEGER, gray AS INTEGER, y AS SINGLE
    IF orig >= -1 THEN EXIT SUB
    IF shown < -1 THEN _FREEIMAGE shown
    shown = _COPYIMAGE(orig, 32)
    br = UX_num#("BRIGHT") * 2.55: ct = (UX_num#("CONTRAST") + 100) / 100: ct = ct * ct
    inv = UX_num#("INVERT") <> 0: gray = UX_num#("GRAY") <> 0
    IF br <> 0 OR ct <> 1 OR inv OR gray THEN
        m = _MEMIMAGE(shown): o = m.OFFSET: e = o + m.SIZE
        DO WHILE o < e
            c = _MEMGET(m, o, _UNSIGNED LONG)
            r = _RED32(c): g = _GREEN32(c): b = _BLUE32(c)
            IF gray THEN y = r * .299 + g * .587 + b * .114: r = y: g = y: b = y
            r = (r - 128) * ct + 128 + br: g = (g - 128) * ct + 128 + br: b = (b - 128) * ct + 128 + br
            IF inv THEN r = 255 - r: g = 255 - g: b = 255 - b
            _MEMPUT m, o, _RGBA32(_CLAMP(r, 0, 255), _CLAMP(g, 0, 255), _CLAMP(b, 0, 255), _ALPHA32(c)) AS _UNSIGNED LONG
            o = o + 4
        LOOP
        _MEMFREE m
    END IF
    UX_canvas "pic", shown
END SUB

'$INCLUDE:'../../UX.BM'
'$INCLUDE:'../../UX-HOST-DEFAULT.BM'
