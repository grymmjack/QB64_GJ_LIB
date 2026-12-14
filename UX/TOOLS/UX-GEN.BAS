' ux-gen - forms from QB64 sources.
'   ux-gen --html SOURCE.bas [--kit DIR] > SOURCE.html
'       the source's '$UX:INPUT lines (or its '$UX:FORM block) as an HTML page with the
'       browser kit linked: open it in a browser, restyle it, keep it as the sidecar.
'       --kit: where ux.css / ux.js are (default: this library's BROWSER-KIT/)
' (The .BI generator - a TYPE per form - comes later.)
' Build: qb64pe -x -o ux-gen UX-GEN.BAS (after ../native/build.sh)
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../UX.BI'
ON ERROR GOTO toolErr

DIM a AS STRING, i AS LONG, html AS INTEGER, file AS STRING, kit AS STRING, text AS STRING
DIM title AS STRING, form AS STRING, notes AS STRING
FOR i = 1 TO _COMMANDCOUNT
    a = COMMAND$(i)
    SELECT CASE LCASE$(a)
        CASE "--html": html = -1
        CASE "--kit": i = i + 1: kit = COMMAND$(i)
        CASE "-h", "--help": usage: SYSTEM 0
        CASE ELSE: file = a
    END SELECT
NEXT
IF html = 0 THEN usage: PRINT "ux-gen: only --html so far": SYSTEM 2
IF file = "" THEN usage: SYSTEM 2
file = from_start$(file)
text = UX_read_file$(file)
IF LEN(UX_LAST_ERROR) THEN PRINT "ux-gen: "; UX_LAST_ERROR: SYSTEM 2
' the title: the file name up to its first dot
title = MID$(file, LEN(UX_dir_of$(file)) + 1)
IF LEFT$(title, 1) = "/" OR LEFT$(title, 1) = "\" THEN title = MID$(title, 2)
IF INSTR(title, ".") > 1 THEN title = LEFT$(title, INSTR(title, ".") - 1)
title = UCASE$(title)
form = uxr_source_text_form$(text + CHR$(0), title + CHR$(0))
IF LEN(form) = 0 THEN PRINT "ux-gen: "; file; " has no '$UX:INPUT lines or '$UX:FORM block": SYSTEM 1
notes = uxr_source_report$
IF kit = "" THEN kit = file_url$(UX_HOME + "/BROWSER-KIT") ELSE kit = file_url$(from_start$(kit))
PRINT "<!DOCTYPE html>"
PRINT "<html><head><meta charset=" + quoted$("utf-8") + "><title>" + title + "</title>"
PRINT "<link rel=" + quoted$("stylesheet") + " href=" + quoted$(kit + "/ux.css") + ">"
PRINT "<script src=" + quoted$(kit + "/ux.js") + " defer></script>"
PRINT "</head><body>"
IF LEN(notes) THEN PRINT "<!-- ux-gen: " + CHR$(10) + notes + "-->"
PRINT form;
PRINT "</body></html>"
SYSTEM 0

toolErr:
PRINT "ux-gen: error"; ERR; "at line"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 2

SUB usage
    PRINT "ux-gen --html SOURCE.bas [--kit DIR] > SOURCE.html - a source's '$UX:INPUT lines as an HTML page"
END SUB

FUNCTION quoted$ (s$)
    quoted$ = CHR$(34) + s$ + CHR$(34)
END FUNCTION

' a path as given on the command line (the program runs in its own folder)
FUNCTION from_start$ (f$)
    DIM d AS STRING
    d = _STARTDIR$: IF RIGHT$(d, 1) <> "/" AND RIGHT$(d, 1) <> "\" THEN d = d + "/"
    IF LEFT$(f$, 1) = "/" OR LEFT$(f$, 1) = "\" OR MID$(f$, 2, 1) = ":" THEN from_start$ = f$ ELSE from_start$ = d + f$
END FUNCTION

' a folder as a file:// URL (C:\x -> file:///C:/x)
FUNCTION file_url$ (d$)
    DIM s AS STRING, i AS LONG
    s = d$
    FOR i = 1 TO LEN(s)
        IF MID$(s, i, 1) = "\" THEN MID$(s, i, 1) = "/"
    NEXT
    IF LEFT$(s, 1) = "/" THEN file_url$ = "file://" + s ELSE file_url$ = "file:///" + s
END FUNCTION

'$INCLUDE:'../UX.BM'
'$INCLUDE:'../UX-HOST-DEFAULT.BM'
