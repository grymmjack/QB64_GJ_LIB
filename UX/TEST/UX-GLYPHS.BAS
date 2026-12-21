' UX-GLYPHS.BAS - a font the host draws itself (UX_host_glyph&: a bitmap font that is no
' QB64 font): built from its glyphs at whole-number scales of their height, bold a pixel
' wider; an unknown family still falls back to QB64's 8x16. Prints PASS / FAIL lines; the
' exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
$LET UX_HOST_GLYPH = 1
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG, asked AS LONG
DIM f AS LONG, html AS STRING, k AS LONG
_DEST _NEWIMAGE(320, 240, 32)
html = "<style>body { padding: 0px; background-color: #000000; color: #ffffff; } div { height: 20px; }</style>" + _
       "<div><span id=a style='font-family: TESTBMP; font-size: 16px'>HHH</span></div>" + _
       "<div><span id=b style='font-family: TESTBMP; font-size: 8px'>HHH</span></div>" + _
       "<div><span id=c style='font-family: TESTBMP; font-size: 16px; font-weight: bold'>HHH</span></div>" + _
       "<div><span id=d style='font-family: NOSUCH; font-size: 16px'>HHH</span></div>" + _
       "<div><span id=e style='font-family: TESTBMP; font-size: 16px'>##</span></div>" + _
       "<div><span id=f style='font-family: TESTBMP; font-size: 12px'>HHH</span></div>"
f = UX_load_string%(html)
check "loads", f > 0, UX_LAST_ERROR
UX_size 320, 240
k = UX_draw%
check "the host was asked for glyphs", asked > 0, STR$(asked)
check "6x8 glyphs at 16px: twice their size (3 x 12 = 36 px)", UX_box&("a", 2) = 36, STR$(UX_box&("a", 2))
check "... at 8px: their own size (18 px)", UX_box&("b", 2) = 18, STR$(UX_box&("b", 2))
check "... at 12px: the nearest whole scale, 2 (36 px - 1.5 rounds up)", UX_box&("f", 2) = 36, STR$(UX_box&("f", 2))
check "bold: a pixel wider each, scaled (3 x 14 = 42 px)", UX_box&("c", 2) = 42, STR$(UX_box&("c", 2))
check "an unknown family: QB64's 8x16 (3 x 8 = 24 px)", UX_box&("d", 2) = 24, STR$(UX_box&("d", 2))
check "a glyph's ink drawn (the middle of ## is a filled column)", boxpx("e") = _RGB32(255, 255, 255), HEX$(boxpx("e"))
UX_free
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

' The test font: 6x8 cells, ink white. H = two posts and a bar, x = a small cross, space =
' blank, the right arrow missing (-1); every other character a filled 5x7 block.
FUNCTION UX_host_glyph& (family$, cp AS LONG)
    DIM img AS LONG, d AS LONG, y AS LONG
    UX_host_glyph& = 0
    IF UCASE$(family$) <> "TESTBMP" THEN EXIT FUNCTION
    asked = asked + 1
    UX_host_glyph& = -1
    IF cp = 8594 THEN EXIT FUNCTION
    img = _NEWIMAGE(6, 8, 32)
    d = _DEST: _DEST img
    CLS , _RGBA32(0, 0, 0, 0)
    SELECT CASE cp
        CASE 72: LINE (0, 0)-(0, 6), _RGB32(255, 255, 255): LINE (4, 0)-(4, 6), _RGB32(255, 255, 255): LINE (0, 3)-(4, 3), _RGB32(255, 255, 255)
        CASE 120: FOR y = 3 TO 6: PSET (y - 3, y), _RGB32(255, 255, 255): PSET (6 - y, y), _RGB32(255, 255, 255): NEXT
        CASE 32
        CASE ELSE: LINE (0, 0)-(4, 6), _RGB32(255, 255, 255), BF
    END SELECT
    _DEST d
    UX_host_glyph& = img
END FUNCTION

FUNCTION px~& (x AS LONG, y AS LONG)
    DIM s AS LONG
    s = _SOURCE: _SOURCE UX_image&: px~& = POINT(x, y): _SOURCE s
END FUNCTION

FUNCTION boxpx~& (eid AS STRING) ' the pixel in the middle of an element
    boxpx~& = px(UX_box&(eid, 0) + UX_box&(eid, 2) \ 2, UX_box&(eid, 1) + UX_box&(eid, 3) \ 2)
END FUNCTION

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
