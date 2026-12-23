' UX-PICTURE.BAS - an <img src="scheme:NAME"> the host answers after the form was laid out (it
' takes its own size then), and a box that scrolls: UX_scroll&, UX_reveal%. Prints PASS /
' FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED fails AS LONG
DIM f AS LONG, id AS LONG, i AS LONG, n AS LONG, r AS LONG, pic AS LONG, out32 AS LONG, m AS _MEM, m2 AS _MEM, h AS STRING
_DEST _NEWIMAGE(320, 240, 32)
h = "<style>body { padding: 0px; } #L { height: 40px; width: 100px; overflow-y: auto; } #L div { height: 20px; }</style><button id=b><img id=p src='theme:A PICTURE.png'></button><div id=L>"
FOR i = 1 TO 10: h = h + "<div id=r" + _TRIM$(STR$(i)) + ">ROW</div>": NEXT i
f = UX_load_string%(h + "</div>")
check "loads", f > 0, UX_LAST_ERROR
UX_size 320, 240
id = UX_FORMS(UX_CUR).id
pic = _NEWIMAGE(32, 24, 32): _DEST pic: CLS , _RGB32(255, 0, 0): _DEST 0
out32 = _NEWIMAGE(320, 240, 32)
m2 = _MEMIMAGE(out32)
r = uxr_form_render(id, m2.OFFSET, 320, 240, 0)
FOR i = 1 TO uxr_requests
    IF uxr_request_kind(i) = UX_REQ_IMAGE THEN
        n = n + 1: h = uxr_request_name$(i)
        m = _MEMIMAGE(pic): uxr_image_add h + CHR$(0), m.OFFSET, 32, 24: _MEMFREE m
    END IF
NEXT i
check "the picture is asked for by its name", n = 1 AND h = "theme:A PICTURE.png", STR$(n) + " " + h
uxr_requests_clear
r = uxr_form_render(id, m2.OFFSET, 320, 240, 0): r = uxr_form_render(id, m2.OFFSET, 320, 240, 0)
check "answered: it has its own size", UX_box&("p", 2) = 32 AND UX_box&("p", 3) = 24, STR$(UX_box&("p", 2)) + STR$(UX_box&("p", 3))
_SOURCE out32
check "... and shows", POINT(UX_box&("p", 0) + 16, UX_box&("p", 1) + 12) = _RGB32(255, 0, 0), HEX$(POINT(UX_box&("p", 0) + 16, UX_box&("p", 1) + 12))
_MEMFREE m2
check "a box starts at its top", UX_scroll&("L", -1) = 0, STR$(UX_scroll&("L", -1))
check "UX_scroll& puts it somewhere", UX_scroll&("L", 60) = 60, STR$(UX_scroll&("L", -1))
check "a row in sight moves nothing", UX_reveal%("r5") AND UX_scroll&("L", -1) = 60, STR$(UX_scroll&("L", -1))
check "one below: just enough", UX_reveal%("r8") AND UX_scroll&("L", -1) = 120, STR$(UX_scroll&("L", -1))
check "one above", UX_reveal%("r1") AND UX_scroll&("L", -1) = 0, STR$(UX_scroll&("L", -1))
check "no such element", UX_reveal%("nosuch") = 0, ""
UX_free
SYSTEM fails

uxTestErr:
_DEST _CONSOLE: PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    DIM d AS LONG
    d = _DEST: _DEST _CONSOLE
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
    _DEST d
END SUB

'$INCLUDE:'../UX-HOST-DEFAULT.BM'
'$INCLUDE:'../UX.BM'
