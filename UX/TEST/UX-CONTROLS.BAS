' UX-CONTROLS.BAS - the example of every control (SAMPLES/CONTROLS, listed in its index.txt):
'   each page     loads, converts with nothing left out, ux-check has nothing to say, it has
'                 its PAGE.BAS, RANDOMIZE / RESET work, and it looks as in docs/controls/PAGE.png
'                 (at most 0.2% of the pixels may differ; these are the README's pictures too)
'   all-controls  all-controls.html is what the pages make (all of them in one form, in tabs),
'                 and it loads with every value of every page in it
' Run from TEST/. UX_TEST_UPDATE=1 writes the pictures and all-controls.html instead (after an
' example was added or changed - look at them before committing). Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG, update AS INTEGER, shots AS STRING, dir AS STRING, card AS LONG
DIM index AS STRING, ln AS STRING, p AS LONG, e AS LONG, q AS LONG, grp AS STRING, pages AS STRING, nm AS STRING
DIM all AS STRING, f AS LONG, allValues AS STRING, v AS STRING, s AS STRING, cnt AS LONG, missing AS STRING
update = ENVIRON$("UX_TEST_UPDATE") = "1"
dir = _STARTDIR$ + "/../SAMPLES/CONTROLS/"
shots = _STARTDIR$ + "/../docs/controls/"
_DEST _NEWIMAGE(480, 360, 32)
make_card
UX_let "VOLUME", "8": UX_let "PLAYER", "ADA": UX_let "brand", "#2c6e49" ' hostvalue's settings
IF UX_start% = 0 THEN PRINT "UX_start% failed: "; UX_LAST_ERROR: SYSTEM 99

index = UX_read_file$(dir + "index.txt")
all = all_head$
p = 1
DO WHILE p <= LEN(index)
    e = INSTR(p, index, CHR$(10)): IF e = 0 THEN e = LEN(index) + 1
    ln = _TRIM$(MID$(index, p, e - p)): p = e + 1
    q = INSTR(ln, ":")
    IF LEFT$(ln, 1) = "#" _ORELSE q = 0 THEN _CONTINUE
    grp = LEFT$(ln, q - 1): pages = _TRIM$(MID$(ln, q + 1)) + " "
    all = all + "    <tab label=" + CHR$(34) + grp + CHR$(34) + ">" + CHR$(10)
    DO WHILE LEN(pages)
        q = INSTR(pages, " "): nm = LEFT$(pages, q - 1): pages = LTRIM$(MID$(pages, q + 1))
        cnt = cnt + 1
        all = all + page_part$(nm)
        allValues = allValues + one_page$(nm)
    LOOP
    all = all + "    </tab>" + CHR$(10)
LOOP
all = all + "  </tabs>" + CHR$(10) + "</form>" + CHR$(10) + "</body></html>" + CHR$(10)
check "index.txt lists the examples", cnt > 30, STR$(cnt)

' ------------------------------------------------------------------ all of them in one form
IF update THEN
    q = FREEFILE: OPEN dir + "all-controls.html" FOR OUTPUT AS #q: PRINT #q, all;: CLOSE #q
ELSE
    check "all-controls.html is what the pages make", UX_read_file$(dir + "all-controls.html") = all, "UX_TEST_UPDATE=1 writes it again"
END IF
f = UX_load%(dir + "all-controls.html")
IF f = 0 THEN
    check "all-controls loads", 0, UX_LAST_ERROR
ELSE
    UX_size 720, 600: settle
    v = UX_values$: p = 1
    DO WHILE p <= LEN(allValues)
        e = INSTR(p, allValues, CHR$(10)): ln = MID$(allValues, p, e - p + 1): p = e + 1
        IF LEFT$(ln, 5) = "SAID=" THEN _CONTINUE ' (the line the programs write to)
        IF INSTR(CHR$(10) + v, CHR$(10) + LEFT$(ln, INSTR(ln, "="))) = 0 THEN missing = missing + " " + LEFT$(ln, LEN(ln) - 1)
    LOOP
    check "all-controls: nothing left out", UX_report$ = "", UX_report$
    check "all-controls: every page's values are in it", missing = "", missing
    s = UX_choices$("SIZE")
    check "all-controls: a radio group's choices", s = "S" + CHR$(10) + "M" + CHR$(10) + "L" + CHR$(10), s
    UX_set "GROUP", "NUMBERS": settle
    check "all-controls: the NUMBERS tab shows the slider", UX_box&("input[name=SPEED]", 4) = 1 AND UX_box&("input[name=WHO]", 4) = 0, ""
    UX_free
END IF
UX_shutdown
_DEST _CONSOLE
PRINT "UX-CONTROLS: "; _TRIM$(STR$(fails)); " failed"
SYSTEM fails

uxTestErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "at line"; _ERRORLINE; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM oldDest AS LONG
    oldDest = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "  got: "; got: fails = fails + 1
    _DEST oldDest
END SUB

SUB settle ' draw until nothing changes (fonts, images and data bindings settle in a frame or two)
    DIM j AS LONG
    FOR j = 1 TO 5
        IF UX_draw% = 0 THEN EXIT FOR
    NEXT
END SUB

' one example: its checks and its picture; its values as NAME=value lines
FUNCTION one_page$ (nm AS STRING)
    DIM f AS LONG, v AS STRING, h AS LONG, r AS STRING, cv AS STRING, ln AS STRING
    f = UX_load%(dir + nm + ".html")
    IF f = 0 THEN check nm + ": loads", 0, UX_LAST_ERROR: EXIT FUNCTION
    check nm + ": nothing left out", UX_report$ = "", UX_report$
    check nm + ": ux-check", UX_check$(dir + nm + ".html") = "", UX_check$(dir + nm + ".html")
    check nm + ": has its program", _FILEEXISTS(dir + UCASE$(nm) + ".BAS"), dir + UCASE$(nm) + ".BAS"
    v = UX_values$
    cv = UX_attr$("div.ux-canvas", "data-canvas")
    IF LEN(cv) THEN UX_canvas cv, card
    UX_size 480, 900: settle
    h = UX_box&("form", 3) + 4: IF h < 100 THEN h = 100
    ' shown at their best: the list open, the windows up
    SELECT CASE nm
        CASE "dropdown": click "select[name=FRUIT]"
        CASE "menu": UX_menu "FILEMENU", 10, 54: settle
        CASE "dialog": UX_window_open "RENAMEBOX": h = 240
        CASE "panel": h = 300
        CASE "progress": UX_setn "DONE", 35
        CASE "table": UX_set "SQUAREROWS", "1" + CHR$(9) + "1" + CHR$(10) + "2" + CHR$(9) + "4" + CHR$(10) + "3" + CHR$(9) + "9" + CHR$(10) + "4" + CHR$(9) + "16"
        CASE "textfield": IF UX_focus%("[name=TITLE]") THEN settle
    END SELECT
    UX_size 480, h: settle
    r = ""
    DO: ln = uxr_log$: IF ln = "" THEN EXIT DO
        IF INSTR(ln, "cannot load") OR LEFT$(ln, 5) = "ERROR" OR LEFT$(ln, 7) = "WARNING" THEN r = r + ln + " "
    LOOP
    check nm + ": its pictures load, no error in the log", r = "", r
    IF nm = "radio" THEN check nm + ": the chosen one is round (its corner is the page behind it)", round_corner%("input[name=SIZE][value=M]"), ""
    IF nm <> "browser" _ORELSE update THEN same_image nm + ".png", UX_image& ' (a browser shows this checkout's folder and dates)
    UX_free
    f = UX_load%(dir + nm + ".html"): settle
    r = UX_random_values$(100, 7)
    UX_set_values r: settle
    UX_reset: settle
    IF nm = "spinner" THEN check nm + ": RANDOMIZE keeps whole numbers whole (no step= is 1)", INSTR(MID$(r, INSTR(r, "COPIES="), 10), ".") = 0, r
    check nm + ": RANDOMIZE, then RESET gives the first values back", UX_values$ = v, UX_values$
    UX_free
    one_page$ = v
END FUNCTION

' an example's part of all-controls.html: what is inside its <form>, less the line at its
' bottom; its panels are closed at first (they would float over every tab)
FUNCTION page_part$ (nm AS STRING)
    DIM t AS STRING, a AS LONG, b AS LONG, p AS LONG, e AS LONG, ln AS STRING, r AS STRING, title AS STRING
    t = UX_read_file$(dir + nm + ".html")
    a = INSTR(t, "<title>") + 7: title = MID$(t, a, INSTR(t, "</title>") - a)
    a = INSTR(t, "<form "): a = INSTR(a, t, CHR$(10)) + 1: b = INSTR(a, t, "</form>")
    r = "    <!-- " + nm + ".html -->" + CHR$(10) + "    <div class=" + CHR$(34) + "control" + CHR$(34) + "><h1 class=" + CHR$(34) + "name" + CHR$(34) + ">" + title + "</h1>" + CHR$(10)
    p = a
    DO WHILE p < b
        e = INSTR(p, t, CHR$(10)): ln = MID$(t, p, e - p + 1): p = e + 1
        IF INSTR(ln, "name=" + CHR$(34) + "SAID" + CHR$(34)) THEN _CONTINUE
        e = INSTR(ln, "<panel "): IF e THEN ln = LEFT$(ln, e + 6) + "closed " + MID$(ln, e + 7)
        r = r + ln
    LOOP
    page_part$ = r + "    </div>" + CHR$(10)
END FUNCTION

FUNCTION all_head$
    DIM q AS STRING, l AS STRING
    q = CHR$(34): l = CHR$(10)
    all_head$ = "<!DOCTYPE html>" + l + "<html><head><meta charset=" + q + "utf-8" + q + "><title>ALL CONTROLS</title>" + l + _
        "<link rel=" + q + "stylesheet" + q + " href=" + q + "../../BROWSER-KIT/ux.css" + q + ">" + l + _
        "<script src=" + q + "../../BROWSER-KIT/ux.js" + q + " defer></script>" + l + _
        "<link rel=" + q + "stylesheet" + q + " href=" + q + "controls.css" + q + ">" + l + "</head><body>" + l + _
        "<!-- Every example in one form. Written from the other pages by TEST/UX-CONTROLS" + l + _
        "     (UX_TEST_UPDATE=1): change them, not this. -->" + l + _
        "<form id=" + q + "ALL_CONTROLS" + q + " title=" + q + "ALL CONTROLS" + q + ">" + l + "  <tabs name=" + q + "GROUP" + q + ">" + l
END FUNCTION

' the picture a canvas example shows here
SUB make_card
    DIM x AS LONG, y AS LONG, oldDest AS LONG
    card = _NEWIMAGE(440, 200, 32)
    oldDest = _DEST: _DEST card
    FOR y = 0 TO 199
        FOR x = 0 TO 439: PSET (x, y), _RGB32(x * 255 \ 439, y * 255 \ 199, 128): NEXT
    NEXT
    CIRCLE (220, 100), 70, _RGB32(255, 255, 255)
    _DEST oldDest
END SUB

SUB click (sel AS STRING)
    DIM cx AS LONG, cy AS LONG
    IF UX_box&(sel, 0) < 0 THEN check "click " + sel + ": the element is there", 0, "": EXIT SUB
    cx = UX_box&(sel, 0) + UX_box&(sel, 2) \ 2
    cy = UX_box&(sel, 1) + UX_box&(sel, 3) \ 2
    UX_mouse cx, cy, 0: UX_mouse cx, cy, 1: UX_mouse cx, cy, 0
    settle
END SUB

' the corner 3 px of the element's box are not its own colour, its left edge's middle is
FUNCTION round_corner% (sel AS STRING)
    DIM x AS LONG, y AS LONG, h AS LONG, oldS AS LONG, back AS _UNSIGNED LONG
    x = UX_box&(sel, 0): y = UX_box&(sel, 1): h = UX_box&(sel, 3)
    IF x < 3 OR h < 8 THEN EXIT FUNCTION
    oldS = _SOURCE: _SOURCE UX_image&
    back = POINT(x - 2, y)
    round_corner% = (POINT(x, y) = back AND POINT(x + 1, y) = back AND POINT(x, y + 1) = back AND POINT(x + 1, y + h \ 2) <> back)
    _SOURCE oldS
END FUNCTION

SUB same_image (file AS STRING, img AS LONG)
    DIM g AS LONG, a AS _MEM, b AS _MEM, n AS LONG, total AS LONG, o AS _OFFSET, e AS _OFFSET
    IF update THEN _SAVEIMAGE shots + file, img: EXIT SUB
    IF _FILEEXISTS(shots + file) = 0 THEN check file + " = docs/controls", 0, "no picture": EXIT SUB
    g = _LOADIMAGE(shots + file, 32)
    IF g >= -1 THEN check file + " = docs/controls", 0, "it does not load": EXIT SUB
    IF _WIDTH(g) <> _WIDTH(img) OR _HEIGHT(g) <> _HEIGHT(img) THEN
        check file + " = docs/controls", 0, "size " + STR$(_WIDTH(img)) + " x" + STR$(_HEIGHT(img))
    ELSE
        a = _MEMIMAGE(img): b = _MEMIMAGE(g)
        total = _WIDTH(img) * _HEIGHT(img)
        o = 0: e = a.SIZE
        DO WHILE o < e
            IF (_MEMGET(a, a.OFFSET + o, _UNSIGNED LONG) AND &HFFFFFF) <> (_MEMGET(b, b.OFFSET + o, _UNSIGNED LONG) AND &HFFFFFF) THEN n = n + 1
            o = o + 4
        LOOP
        _MEMFREE a: _MEMFREE b
        check file + " = docs/controls (" + _TRIM$(STR$(n)) + " px differ)", n <= total \ 500, _TRIM$(STR$(n)) + " of" + STR$(total)
    END IF
    _FREEIMAGE g
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
