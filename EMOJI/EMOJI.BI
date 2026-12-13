''
' QB64_GJ_LIB
' GRYMMJACK'S EMOJI LIB
'
' Emoji as pictures. QB64-PE's font engine draws only mono / grey glyphs, so a
' colour emoji font (Noto Color Emoji, Segoe UI Emoji) shows nothing; this lib
' draws emoji from a folder of PNG files instead - pixel art or any other.
'
' A file is named for the emoji's codepoints in hex, then an optional name:
'
'   1F384 christmas tree.png      U+1F384
'   26C4 snowman.png              U+26C4 (a U+FE0F after it is ignored)
'   1F1FA-1F1F8 flag usa.png      a sequence: codepoints joined by "-"
'   1F47B.png                     no name: found by its codepoints only
'
' Any size; EMOJI_draw scales it (nearest neighbour - pixel art stays sharp;
' EMOJI_snap_h% gives the nearest whole multiple of its own height).
' An emoji is found by its codepoints ("1F384", "U+1F384", "1f1fa-1f1f8"), by
' its name ("christmas tree", case ignored), or by the emoji itself in UTF-8.
' EMOJI_print draws text with emoji in it; an emoji without a picture is
' printed as its name in brackets ("[CHRISTMAS TREE]") - or "[1F384]".
' Pictures load the first time they are drawn.
'
' USAGE:
'   Insert '$INCLUDE:'path_to_GJ_LIB/EMOJI/EMOJI.BI' at the top of file
'   Insert '$INCLUDE:'path_to_GJ_LIB/EMOJI/EMOJI.BM' at the bottom of file
'
'   n& = EMOJI_load_dir&("ASSETS/EMOJI")              ' the pictures in a folder
'   w% = EMOJI_draw%("christmas tree", 10, 10, 16)    ' 16 px high; 0 = none
'   w% = EMOJI_print%(10, 40, "MERRY " + EMOJI_utf8$(&H1F384&)) ' text + emoji
'   IF EMOJI_find&("1F383") THEN ...                  ' is there a picture?
'
' @author Rick Christy <grymmjack@gmail.com>
'
$INCLUDEONCE

TYPE EMOJI_ENTRY
    key  AS STRING ' codepoints, upper-case hex joined by "-", no FE0F ("1F384", "1F1FA-1F1F8")
    nm   AS STRING ' its name, upper case ("CHRISTMAS TREE"); "" = none
    path AS STRING ' the picture file
    img  AS LONG   ' the picture once loaded (0 = not yet, -1 = it did not load)
END TYPE

REDIM SHARED EMOJI(1 TO 1) AS EMOJI_ENTRY
DIM SHARED EMOJI_N AS LONG    ' entries in EMOJI()
DIM SHARED EMOJI_DIR AS STRING ' the folder EMOJI_load_dir& read last
