' ============================================================================
' EMOJI-TEST.BAS - checks EMOJI (emoji pictures from a folder of PNGs)
' Prints PASS/FAIL per check and exits with code 0 (all pass) or 1. Makes its
' own pictures in a temp folder. Console only - run it with no display.
' ============================================================================
$CONSOLE:ONLY
OPTION _EXPLICIT

'$INCLUDE:'EMOJI.BI'

DIM SHARED fails AS INTEGER, checks AS INTEGER
ON ERROR GOTO onErr

DIM tmp AS STRING, img AS LONG, scr AS LONG, w AS LONG, p AS LONG, s AS STRING, k AS STRING
DIM tree AS STRING, snow AS STRING, flag AS STRING, ghost AS STRING

tmp = _CWD$ + "/emoji-test-tmp"
IF _DIREXISTS(tmp) THEN SHELL _HIDE "rm -rf '" + tmp + "'"
MKDIR tmp
' the pictures: a green tree 8x8, a white snowman 8x8, a flag 12x8 (red | blue)
img = _NEWIMAGE(8, 8, 32): _DEST img: CLS , _RGB32(0, 200, 0): _SAVEIMAGE tmp + "/1F384 christmas tree.png", img: _FREEIMAGE img
img = _NEWIMAGE(8, 8, 32): _DEST img: CLS , _RGB32(255, 255, 255): _SAVEIMAGE tmp + "/26C4.png", img: _FREEIMAGE img
img = _NEWIMAGE(12, 8, 32): _DEST img: CLS , _RGB32(200, 0, 0): LINE (6, 0)-(11, 7), _RGB32(0, 0, 200), BF
_SAVEIMAGE tmp + "/1F1FA-1F1F8 flag usa.png", img: _FREEIMAGE img
img = _NEWIMAGE(8, 8, 32): _SAVEIMAGE tmp + "/notes.png", img: _FREEIMAGE img ' (not codepoints: skipped)
_DEST _CONSOLE

tree = EMOJI_utf8$(&H1F384&)
snow = EMOJI_utf8$(&H26C4&) + EMOJI_utf8$(&HFE0F&)
flag = EMOJI_utf8$(&H1F1FA&) + EMOJI_utf8$(&H1F1F8&)
ghost = EMOJI_utf8$(&H1F47B&)

' -- keys --
check EMOJI_key$("u+1f384") = "1F384", "key: u+1f384 -> 1F384"
check EMOJI_key$("1f1fa_1f1f8") = "1F1FA-1F1F8", "key: 1f1fa_1f1f8 -> 1F1FA-1F1F8"
check EMOJI_key$("26C4-FE0F") = "26C4", "key: FE0F is dropped"
check EMOJI_key$("0026C4") = "26C4", "key: leading zeros dropped"
check EMOJI_key$("snowman") = "", "key: a word is not codepoints"

' -- UTF-8 --
check tree = CHR$(&HF0) + CHR$(&H9F) + CHR$(&H8E) + CHR$(&H84), "utf8: U+1F384 is F0 9F 8E 84"
check EMOJI_utf8$(&HE9&) = CHR$(&HC3) + CHR$(&HA9), "utf8: U+00E9 is C3 A9"
p = 1: check EMOJI_cp&(tree, p) = &H1F384& _ANDALSO p = 5, "utf8: decodes U+1F384, 4 bytes"
check EMOJI_key_utf8$("1F1FA-1F1F8") = flag, "utf8: a key back to its emoji"

' -- clusters --
s = "A" + tree + "B"
p = 2: k = EMOJI_next$(s, p)
check k = "1F384" _ANDALSO p = 6, "next: the tree in A[tree]B, p past it (" + k + STR$(p) + ")"
p = 1: k = EMOJI_next$(s, p)
check k = "" _ANDALSO p = 1, "next: no emoji at 'A'"
p = 1: k = EMOJI_next$(snow, p)
check k = "26C4" _ANDALSO p = LEN(snow) + 1, "next: snowman + FE0F is one emoji (" + k + ")"
p = 1: k = EMOJI_next$(flag + flag, p)
check k = "1F1FA-1F1F8" _ANDALSO p = 9, "next: two regional indicators are one flag (" + k + STR$(p) + ")"
s = EMOJI_utf8$(&H1F468&) + EMOJI_utf8$(&H200D&) + EMOJI_utf8$(&H1F469&)
p = 1: k = EMOJI_next$(s, p)
check k = "1F468-200D-1F469" _ANDALSO p = LEN(s) + 1, "next: a ZWJ sequence (" + k + ")"
s = EMOJI_utf8$(&H1F44D&) + EMOJI_utf8$(&H1F3FD&)
p = 1: k = EMOJI_next$(s, p)
check k = "1F44D-1F3FD", "next: a skin tone joins on (" + k + ")"

' -- the folder --
w = EMOJI_load_dir&(tmp)
check w = 3, "load_dir: 3 pictures (notes.png skipped):" + STR$(w)
check EMOJI_find&("christmas tree") > 0, "find: by name"
check EMOJI_find&("CHRISTMAS TREE") = EMOJI_find&("1F384"), "find: name = codepoints"
check EMOJI_find&(tree) = EMOJI_find&("1F384"), "find: by the emoji itself"
check EMOJI_find&(snow) = EMOJI_find&("26c4"), "find: snowman + FE0F"
check EMOJI_find&(flag) = EMOJI_find&("flag usa") _ANDALSO EMOJI_find&(flag) > 0, "find: a flag"
check EMOJI_find&(ghost) = 0, "find: no picture for the ghost"

' -- drawing --
scr = _NEWIMAGE(80, 40, 32): _DEST scr: _SOURCE scr: CLS , _RGB32(0, 0, 0)
check EMOJI_snap_h%("christmas tree", 20) = 16, "snap: 20 -> 16 (8 px picture)"
check EMOJI_snap_h%("christmas tree", 5) = 5, "snap: under its height stays"
check EMOJI_snap_h%("1F47B", 13) = 13, "snap: no picture keeps h"
check EMOJI_width%(flag, 16) = 24, "width: the flag at 16 high is 24 wide"
w = EMOJI_draw%("christmas tree", 2, 2, 16)
check w = 16 _ANDALSO POINT(10, 10) = _RGB32(0, 200, 0), "draw: the tree, 16 px, green"
w = EMOJI_draw%(flag, 30, 2, 16)
check w = 24 _ANDALSO POINT(32, 10) = _RGB32(200, 0, 0) _ANDALSO POINT(52, 10) = _RGB32(0, 0, 200), "draw: the flag scaled, its halves in place"
check EMOJI_draw%(ghost, 0, 0, 16) = 0, "draw: no picture draws nothing"

CLS , _RGB32(0, 0, 0): COLOR _RGB32(255, 255, 0)
s = "A" + tree + "B"
w = EMOJI_print%(0, 0, s)
check w = _UPRINTWIDTH("A") + EMOJI_width%(tree, _UFONTHEIGHT) + _UPRINTWIDTH("B"), "print: text + emoji + text width" + STR$(w)
check POINT(_UPRINTWIDTH("A") + 2, 4) = _RGB32(0, 200, 0), "print: the tree drawn after the A"
check EMOJI_print_width%(s) = w, "print_width: measures the same"
check EMOJI_print_width%("X" + ghost) = _UPRINTWIDTH("X") + _UPRINTWIDTH("[1F47B]"), "print: no picture = [1F47B]"
check EMOJI_print_width%("caf" + EMOJI_utf8$(&HE9&)) = _UPRINTWIDTH("caf" + EMOJI_utf8$(&HE9&), 8), "print: other UTF-8 text is text"
_DEST _CONSOLE: _SOURCE _CONSOLE: _FREEIMAGE scr

EMOJI_clear
check EMOJI_N = 0 _ANDALSO EMOJI_find&("christmas tree") = 0, "clear: nothing held"

SHELL _HIDE "rm -rf '" + tmp + "'"
PRINT
PRINT checks; "checks,"; fails; "failed"
IF fails THEN SYSTEM 1 ELSE SYSTEM 0

onErr:
_DEST _CONSOLE
PRINT "ERROR"; ERR; "at line"; _ERRORLINE; ": "; _ERRORMESSAGE$
SYSTEM 1

SUB check (ok AS INTEGER, what AS STRING)
    DIM od AS LONG
    od = _DEST: _DEST _CONSOLE ' (a check made while drawing on an image)
    checks = checks + 1
    IF ok THEN
        PRINT "PASS "; what
    ELSE
        fails = fails + 1: PRINT "FAIL "; what
    END IF
    _DEST od
END SUB

'$INCLUDE:'EMOJI.BM'
