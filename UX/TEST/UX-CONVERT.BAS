' UX-CONVERT.BAS - HTML -> RML: BASIC expressions translated, expressions evaluated in a
' form, every sample in ../SAMPLES loaded with its values (run it from TEST). With an
' argument, also draws each sample into a PNG in that folder.
' Prints PASS / FAIL lines; the exit code is the number of failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO uxTestErr ' an error ends the test; it never becomes a dialog

DIM SHARED id AS LONG, img AS LONG, fails AS LONG
DIM outDir AS STRING, f AS STRING, i AS LONG, id2 AS LONG, n AS LONG, l AS STRING, s AS STRING, rep AS STRING
DIM samples(1 TO 9) AS STRING
outDir = COMMAND$(1)

' -- translation
tr "SPEED", "SPEED"
tr "MODE = 'WAVE' AND NOT WRAP", "((MODE == 'WAVE') && !(WRAP))"
tr "A <> B OR C >= 2", "((A != B) || (C >= 2))"
tr "SPEED MOD 10", "mod(SPEED, 10)"
tr "W / 2", "(W / 2)"
tr "-X + 2 ^ 3", "((0 - X) + pow(2, 3))"
tr "A \ 3 * 2", "idiv(A, (3 * 2))"
tr "NAME$ & " + CHR$(34) + "!" + CHR$(34), "join(NAME, '!')"
tr "IIF(A > 1, 'BIG', 'SMALL')", "((A > 1) ? 'BIG' : 'SMALL')"
tr "MIN(A, B, 3)", "min(A, B, 3)"
tr "UCASE$(T$)", "to_upper(T)"
tr "TRUE", "-1"
tr "&HFF", "255"
tr ".5 * x", "(0.5 * x)"
tr "1 +", "ERROR:"
tr "FOO(1)", "ERROR:"
check "statements: A = 1: B = A + 1", uxr_statements$("A = 1: B = A + 1" + CHR$(0)) = "A = 1; B = (A + 1)", uxr_statements$("A = 1: B = A + 1" + CHR$(0))

' -- expressions evaluated by RmlUi through the transforms
img = _NEWIMAGE(480, 360, 32)
id = uxr_form_new(480, 360)
IF uxr_form_load_html(id, "<body><input type=hidden name=A value=17><input type=hidden name=T value='hello'>" + _
    "<div id=e1>{A MOD 5}</div><div id=e2>{A \ 5}</div><div id=e3>{2 ^ 10}</div><div id=e4>{UCASE$(T) & A}</div>" + _
    "<div id=e5>{IIF(A > 10, 'BIG', 'SMALL')}</div><div id=e6>{MID$(T, 2, 3)}</div><div id=e7>{A / 2}</div>" + _
    "<div id=e8 show-if='A = 17 AND NOT FALSE'>SHOWN</div><input type='color' name='PAINT' value='#ff0000' show-if='A = 17'><div id=e9>{HEX$(A * 15)}</div>" + _
    "<div id=e10>{IIF(A <> 3, 'NE', 'EQ')} and {IIF(A < 5, 'LOW', 'HIGH')}</div>" + _
    "<div id=e11 style='height: 4px; width: {A * 10}px'></div></body>" + CHR$(0), "" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
frames 2
ev "e1", "2": ev "e2", "3": ev "e3", "1024": ev "e4", "HELLO17": ev "e5", "BIG": ev "e6", "ell": ev "e7", "8.5": ev "e9", "FF"
ev "e10", "NE and HIGH" ' (a '<' that starts no tag is text: the expression is not cut there)
check "style='width: {A * 10}px' -> 170 px wide", uxr_form_box(id, "e11" + CHR$(0), 2) = 170, STR$(uxr_form_box(id, "e11" + CHR$(0), 2))
check "show-if='A = 17 AND NOT FALSE' shows", uxr_form_box(id, "e8" + CHR$(0), 4) = 1, ""
check "... a color's swatch too", uxr_form_box(id, ".ux-swatch" + CHR$(0), 4) = 1, ""
uxr_value_set_num id, "A" + CHR$(0), 3: frames 1
ev "e1", "3": ev "e5", "SMALL": ev "e10", "EQ and LOW"
check "A = 3: 30 px wide", uxr_form_box(id, "e11" + CHR$(0), 2) = 30, STR$(uxr_form_box(id, "e11" + CHR$(0), 2))

' -- a picture beside the form is looked for in the form's folder, whatever the path looks like
'    (none of these exist: the log says where each was looked for)
picture "/forms/sub", "a.png", "/forms/sub/a.png"
picture "/forms/sub", "../a.png", "/forms/a.png"
picture "C:/forms/sub", "a.png", "C:/forms/sub/a.png"
picture "C:/forms/sub", "../a.png", "C:/forms/a.png"
picture "C:/forms/test/../sub", "../pics/a.png", "C:/forms/pics/a.png"
$IF WINDOWS THEN
    picture "C:\forms\test/../sub", "../b.png", "C:/forms/b.png" ' (a name of its own: a missing picture is looked for once)
$END IF
check "A = 3: show-if hides", uxr_form_box(id, "e8" + CHR$(0), 4) = 0, ""
check "... a color's swatch with its field", uxr_form_box(id, ".ux-swatch" + CHR$(0), 4) = 0, ""

' -- a page's CSS on an element the conversion renames follows it (<output> is a span.ux-output,
'    <meter> a progress.ux-meter); a class / attribute / pseudo of the same name is left alone
f = uxr_convert$("<style>.r > output, meter.big { width: 30px; } .output { color: red; } input[name=output] { width: 1px; } p:not(output) { width: 2px; }</style><p>x</p>" + CHR$(0), "" + CHR$(0))
check "CSS: .r > output -> .r > span.ux-output", INSTR(f, ".r > span.ux-output, progress.ux-meter.big {") > 0, f
check "CSS: .output / [name=output] left alone", INSTR(f, ".output {") > 0 _ANDALSO INSTR(f, "input[name=output] {") > 0, f
check "CSS: :not(output) -> :not(span.ux-output)", INSTR(f, "p:not(span.ux-output) {") > 0, f
' -- \{ is a plain brace, in text and in attributes ({font} tokens in a tooltip)
f = uxr_convert$("<input type=hidden name=A value=7><p id=p1 title='TOKENS: \{font} \{FONT}'>SAMPLE \{Font} = {A}</p><p id=p2>\{x}</p>" + CHR$(0), "" + CHR$(0))
check "\{ in an attribute: plain (no data-attr)", INSTR(f, "title=" + CHR$(34) + "TOKENS: {font} {FONT}" + CHR$(34)) > 0 _ANDALSO INSTR(f, "data-attr-title") = 0, f
check "\{ in text beside an expression: SAMPLE {Font} = {{ str(A) }}", INSTR(f, "SAMPLE {Font} = {{") > 0, f
check "\{ alone in text: {x}", INSTR(f, ">{x}<") > 0, f

id2 = uxr_form_new(480, 360)
IF uxr_form_load_html(id2, "<style>.row { display: flex; width: 300px; } .row > input { flex: 1 1 auto; } .row > output { display: block; flex: 0 0 40px; }</style>" + _
    "<div class=row><input type=range id=r1 name=V1 min=0 max=100 value=5><output>{V1}</output></div>" + _
    "<div class=row><input type=range id=r2 name=V2 min=0 max=100 value=100><output>{V2}</output></div>" + CHR$(0), "" + CHR$(0)) = 0 THEN PRINT "LOAD FAILED: "; uxr_last_error$: SYSTEM 99
SWAP id, id2: frames 2: SWAP id, id2 ' (frames draws form id)
check "a slider beside an output { flex: 0 0 40px } keeps its width at 1 and 3 digits", uxr_form_box(id2, "r1" + CHR$(0), 2) = uxr_form_box(id2, "r2" + CHR$(0), 2) _ANDALSO uxr_form_box(id2, "r1" + CHR$(0), 2) > 200, STR$(uxr_form_box(id2, "r1" + CHR$(0), 2)) + STR$(uxr_form_box(id2, "r2" + CHR$(0), 2))
uxr_form_free id2


' -- the samples
samples(1) = "plasma": samples(2) = "effect-blur": samples(3) = "settings": samples(4) = "tool-app"
samples(5) = "dialog-confirm": samples(6) = "gallery": samples(7) = "scroll-list": samples(8) = "layout-flex": samples(9) = "layout-text"
FOR i = 1 TO 9
    f = _STARTDIR$ + "/../SAMPLES/" + samples(i) + ".html"
    uxr_form_free id
    id = uxr_form_new(480, 360)
    uxr_value_set_num id, "W" + CHR$(0), 480 ' a host variable (plasma's max="{W / 2}")
    IF uxr_form_load_file(id, f + CHR$(0)) = 0 THEN
        check samples(i) + " loads", 0, uxr_last_error$
    ELSE
        frames 3
        rep = uxr_convert_report$
        s = ""
        FOR n = 1 TO uxr_values(id): s = s + " " + uxr_value_name$(id, n) + "=" + uxr_value_str$(id, uxr_value_name$(id, n) + CHR$(0)): NEXT
        check samples(i) + " loads", -1, ""
        PRINT "      VALUES"; s
        DO WHILE LEN(rep): n = INSTR(rep, CHR$(10)): IF n = 0 THEN n = LEN(rep) + 1
            PRINT "      NOTE "; LEFT$(rep, n - 1): rep = MID$(rep, n + 1)
        LOOP
        IF LEN(outDir) THEN save outDir + "/" + samples(i)
    END IF
    DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
        PRINT "      LOG "; l
    LOOP
NEXT

PRINT: IF fails THEN PRINT fails; "FAILED" ELSE PRINT "ALL PASSED"
SYSTEM fails

uxTestErr:
PRINT "ERROR"; ERR; "AT LINE"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 98

SUB tr (basic AS STRING, want AS STRING)
    DIM got AS STRING
    got = uxr_expr$(basic + CHR$(0))
    IF want = "ERROR:" THEN check "translate " + basic + " -> an error", LEFT$(got, 6) = "ERROR:", got ELSE check "translate " + basic, got = want, got
END SUB

SUB ev (eid AS STRING, want AS STRING)
    DIM got AS STRING
    got = uxr_form_rml$(id, eid + CHR$(0))
    check "evaluates " + eid + " = " + want, got = want, got
END SUB

SUB check (what AS STRING, ok AS LONG, got AS STRING)
    IF ok THEN PRINT "PASS  "; what ELSE PRINT "FAIL  "; what; "   (got "; got; ")": fails = fails + 1
END SUB

SUB frames (k AS LONG)
    DIM j AS LONG, m AS _MEM, r AS LONG
    FOR j = 1 TO k
        m = _MEMIMAGE(img)
        r = uxr_form_render(id, m.OFFSET, 480, 360, 0)
        _MEMFREE m
        UX_service
    NEXT
END SUB

SUB picture (folder AS STRING, src AS STRING, want AS STRING)
    DIM id AS LONG, l AS STRING, got AS STRING
    DO: l = uxr_log$: LOOP UNTIL LEN(l) = 0
    id = uxr_form_new(100, 100)
    IF uxr_form_load_html(id, "<body><img src='" + src + "'></body>" + CHR$(0), folder + CHR$(0)) = 0 THEN got = uxr_last_error$
    uxr_form_update id
    DO: l = uxr_log$: IF LEN(l) = 0 THEN EXIT DO
        got = got + l + " "
    LOOP
    uxr_form_free id
    check "<img src=" + src + "> of a form in " + folder, INSTR(got, "image: cannot load " + want + " ") = 1, got
END SUB

SUB save (fileBase AS STRING)
    DIM m AS _MEM, r AS LONG
    m = _MEMIMAGE(img)
    r = uxr_form_render(id, m.OFFSET, 480, 360, -1)
    _MEMFREE m
    _SAVEIMAGE fileBase + ".png", img
END SUB

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
