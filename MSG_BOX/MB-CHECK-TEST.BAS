' MB-CHECK-TEST.BAS - headless test of MB-CHECK.BM (what may be typed into an input box).
'   qb64pe -w -x -o mb-check-test.run MB-CHECK-TEST.BAS && env -u DISPLAY ./mb-check-test.run
' Exit code = failures.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../_GJ_LIB_COMMON.BI'
'$INCLUDE:'MSG-BOX.BI'
DIM SHARED FAILS AS INTEGER, PASSES AS INTEGER, D AS STRING, F AS INTEGER

try "INT 1 100", "16+4", "20 = 20": try "INT 1 100", "7", "7 1 TO 100": try "INT 1 100", " 7 ", "7 1 TO 100"
try "INT 1 100", "007", "7 = 7": try "INT 1 100", "7.5", "8 = 8": try "INT 0 512 PIXELS", "(320 - 16) / 2", "152 = 152 PIXELS"
try "INT -20 20", "-8", "-8 -20 TO 20": try "INT -20 20", "-7.5", "-8 = -8": try "INT -20 20", "-", "no -20 TO 20"
try "INT 1 100", "2+3*4", "14 = 14": try "INT 1 100", "20-5-5", "10 = 10": try "INT 1 100", "2*-3+10", "4 = 4"
try "INT 1 100", "16+", "no THAT SUM IS NOT FINISHED": try "INT 1 100", "(16", "no THAT SUM IS NOT FINISHED"
try "INT 1 100", "5/0", "no THAT SUM IS NOT FINISHED": try "INT 1 100", "ten", "no A NUMBER, OR A SUM LIKE 16+4"
try "INT 1 100", "16 4", "no A NUMBER, OR A SUM LIKE 16+4": try "INT 1 100", "1.2.3", "no A NUMBER, OR A SUM LIKE 16+4"
try "INT 1 100", "16)", "no A NUMBER, OR A SUM LIKE 16+4": try "INT 1 100", "101", "no 1 TO 100": try "INT 1 100", "0", "no 1 TO 100"
try "INT 1 100", "", "no 1 TO 100": try "?INT 1 100", "", " 1 TO 100"
try "NUM 0 1", ".5", "0.5 = 0.5": try "NUM 0 1", "1/3", "0.3333 = 0.3333": try "NUM -1.5 1.5", "-.25", "-0.25 = -0.25"
try "SIZE 1 4096 PIXELS", "320x200", "320x200 320 X 200 PIXELS": try "SIZE 1 4096 PIXELS", "2*160 X 100+100", "320x200 320 X 200 PIXELS"
try "SIZE 1 4096 PIXELS", "320 200", "320x200 320 X 200 PIXELS": try "SIZE 1 4096 PIXELS", "320", "no WIDTH X HEIGHT, LIKE 320X200"
try "SIZE 1 4096 PIXELS", "320x", "no AND THE HEIGHT?": try "SIZE 1 4096 PIXELS", "320x9999", "no 1 TO 4096 PIXELS"
try "SIZE 1 400,2000 CELLS", "80x1000", "80x1000 80 X 1000 CELLS": try "SIZE 1 400,2000 CELLS", "1000x80", "no 1 TO 400 CELLS"
try "NAME NAME", "", "no IT NEEDS A NAME": try "NAME NAME", "  ", "no IT NEEDS A NAME": try "NAME NOTE", " hi ", "hi "
D = _CWD$ + "/": F = FREEFILE: OPEN D + "mbtest-One.uxp" FOR OUTPUT AS #F: CLOSE #F
try "NAME NAME@" + D + "mbtest-*.uxp", "One", "One THERE IS ONE WITH THIS NAME: OK REPLACES IT": try "NAME NAME@" + D + "mbtest-*.uxp", "Two", "Two "
try "NAME NAME!" + D + "mbtest-*.uxp|Two", "One", "no THERE IS ONE WITH THIS NAME": try "NAME NAME!" + D + "mbtest-*.uxp|One", "One", "One "
KILL D + "mbtest-One.uxp"
try "", "anything", "anything "
same "GJ_val#: a sum", STR$(GJ_val#("16*8")), " 128": same "GJ_val#: half typed", STR$(GJ_val#("16+")), " 16"
PRINT PASSES; "passed,"; FAILS; "failed"
SYSTEM FAILS

SUB try (rule AS STRING, t AS STRING, want AS STRING) ' wanted: "value what it says", "no why not"
    DIM s AS STRING, o AS STRING
    IF MB_check%(rule, t, s, o) = 0 THEN o = "no"
    same rule + " [" + t + "]", o + " " + s, want
END SUB

SUB same (n AS STRING, got AS STRING, want AS STRING)
    IF got = want THEN PASSES = PASSES + 1 ELSE FAILS = FAILS + 1: PRINT "FAIL "; n; ": got '"; got; "', wanted '"; want; "'"
END SUB
'$INCLUDE:'MSG-BOX.BM'
