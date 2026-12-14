' ux-check - what UX does not support in an HTML form, line by line.
'   ux-check FORM.html          the report (exit 0 = nothing, 1 = something, 2 = error)
'   ux-check --fix FORM.html    also writes FORM.ux.html with the safe rewrites (never over FORM.html)
' Build: qb64pe -x -o ux-check UX-CHECK.BAS (after ../native/build.sh)
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO toolErr

DIM a AS STRING, i AS LONG, doFix AS INTEGER, file AS STRING, r AS STRING, outFile AS STRING
DIM n AS LONG, fh AS LONG, fixed AS STRING, p AS LONG, shown AS STRING
FOR i = 1 TO _COMMANDCOUNT
    a = COMMAND$(i)
    SELECT CASE LCASE$(a)
        CASE "--fix": doFix = -1
        CASE "-h", "--help": usage: SYSTEM 0
        CASE ELSE: file = a
    END SELECT
NEXT
IF file = "" THEN usage: SYSTEM 2
shown = file: file = from_start$(file)
r = UX_check$(file)
IF LEN(UX_LAST_ERROR) THEN PRINT "ux-check: "; UX_LAST_ERROR: SYSTEM 2
IF r = "" THEN
    PRINT shown; ": OK"
ELSE
    p = 1
    DO WHILE p <= LEN(r)
        i = INSTR(p, r, CHR$(10)): IF i = 0 THEN i = LEN(r) + 1
        PRINT shown; ": "; MID$(r, p, i - p)
        n = n + 1: p = i + 1
    LOOP
END IF
IF doFix THEN
    outFile = file
    i = _INSTRREV(outFile, ".")
    IF i > _INSTRREV(outFile, "/") AND i > _INSTRREV(outFile, "\") THEN outFile = LEFT$(outFile, i - 1)
    outFile = outFile + ".ux.html"
    fixed = UX_check_fix$(UX_read_file$(file))
    fh = FREEFILE
    OPEN outFile FOR OUTPUT AS #fh
    PRINT #fh, fixed;
    CLOSE #fh
    PRINT "ux-check: wrote "; MID$(outFile, LEN(file) - LEN(shown) + 1); " ("; _TRIM$(STR$(count_of&(fixed, "ux-check --fix:"))); " rewrites)"
END IF
UX_shutdown
IF n THEN SYSTEM 1
SYSTEM 0

toolErr:
PRINT "ux-check: error"; ERR; "at line"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 2

SUB usage
    PRINT "ux-check [--fix] FORM.html - what UX does not support in an HTML form, line by line"
    PRINT "  --fix  also write FORM.ux.html with the safe rewrites (display: grid -> flex rows)"
END SUB

' a path as given on the command line (the program runs in its own folder)
FUNCTION from_start$ (f$)
    DIM d AS STRING
    d = _STARTDIR$: IF RIGHT$(d, 1) <> "/" AND RIGHT$(d, 1) <> "\" THEN d = d + "/"
    IF LEFT$(f$, 1) = "/" OR LEFT$(f$, 1) = "\" OR MID$(f$, 2, 1) = ":" THEN from_start$ = f$ ELSE from_start$ = d + f$
END FUNCTION

FUNCTION count_of& (s$, w$)
    DIM p AS LONG, c AS LONG
    p = INSTR(s$, w$)
    DO WHILE p: c = c + 1: p = INSTR(p + 1, s$, w$): LOOP
    count_of& = c
END FUNCTION

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
