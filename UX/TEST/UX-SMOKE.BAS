' UX-SMOKE.BAS - load a hand-written RML form, draw it into an image, save a PNG.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM id AS LONG, img AS LONG, m AS _MEM, rml AS STRING, i AS LONG, l AS STRING, t AS DOUBLE
img = _NEWIMAGE(320, 200, 32)
id = uxr_form_new(320, 200)
rml = "<rml><head><style>" + _
      "body { font-family: QB64 16; font-size: 16px; color: #d8d8d8; background-color: #1e1f24; padding: 8px; display: block; }" + _
      "div { display: block; } .row { display: flex; align-items: center; margin-bottom: 6px; } .row > span { width: 80px; }" + _
      "input.range { flex: 1 1 auto; height: 12px; } input.range slidertrack { background-color: #121317; border: 1px #4a4c55; }" + _
      "input.range sliderbar { width: 8px; background-color: #e08a2c; } input.range sliderarrowdec, input.range sliderarrowinc { width: 0; height: 0; }" + _
      ".big { font-family: QB64 8; font-size: 8px; color: #e08a2c; }" + _
      "</style></head><body>" + _
      "<div class='row'><span>SPEED</span><input type='range' min='0' max='100' value='40'/></div>" + _
      "<div>HELLO FROM RMLUI " + CHR$(226) + CHR$(128) + CHR$(162) + " QB64 16</div>" + _
      "<div class='big'>AND THE 8X8 FONT, 0123456789</div>" + _
      "</body></rml>"
t = TIMER(.001)
IF uxr_form_load_rml(id, rml + CHR$(0), "smoke.rml" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 1
FOR i = 1 TO 4
    m = _MEMIMAGE(img)
    PRINT "frame"; i; " changed"; uxr_form_render(id, m.OFFSET, 320, 200, 0); " requests"; uxr_requests; " fonts"; uxr_fonts
    _MEMFREE m
    UX_service
NEXT
PRINT USING "load + 4 frames: ##.# ms"; (TIMER(.001) - t) * 1000
_SAVEIMAGE "ux-smoke.png", img
DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
    PRINT "LOG: "; l
LOOP
IF LEN(UX_LAST_ERROR) THEN PRINT "UX_LAST_ERROR: "; UX_LAST_ERROR
SYSTEM

uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
