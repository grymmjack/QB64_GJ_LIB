''
' GRYMMJACK'S LIB FOR QB64
'
' This is the master BI file, which includes the other BI files for the library.
'
' @author Rick Christy <grymmjack@gmail.com>
' @uses _GJ_LIB_COMMON.BI
' @uses DICT/DICT.BI
' @uses DUMP/DUMP.BI
' @uses ANSI/ANSI.BI
' @uses STRINGS/STRINGS.BI
' @uses PIPEPRINT/PIPEPRINT.BI
' @uses SYS/SYS.BI
' @uses IMGADJ/IMGADJ.BI
' @uses TEXT_INPUT/TEXT-INPUT.BI
' @uses MSG_BOX/MSG-BOX.BI
' @uses COLOR_PICKER/COLOR-PICKER.BI
' @uses FILE_DIALOG/FILE-DIALOG.BI
' @uses UX/UX.BI (opt in: $LET GJ_LIB_UX = TRUE before this file - build UX/native once first)
'
$INCLUDEONCE
'$INCLUDE:'_GJ_LIB_COMMON.BI'

' Unified testing
' $LET GJ_LIB_UNIFIED_TESTING = 1
' Enable and disable debugging by setting this variable to TRUE or FALSE:
DIM GJ_LIB_DEBUGGING AS INTEGER : GJ_LIB_DEBUGGING = TRUE

' Unified includes to use everything in the library from single BI include
'$INCLUDE:'DICT/DICT.BI'
'$INCLUDE:'DUMP/DUMP.BI'
'$INCLUDE:'INPUT/LIGHTBAR.BI'
'$INCLUDE:'INPUT/LIGHTBAR32.BI'
'$INCLUDE:'ANSI/ANSI.BI'
'$INCLUDE:'STRINGS/STRINGS.BI'
'$INCLUDE:'PIPEPRINT/PIPEPRINT.BI'
'$INCLUDE:'SYS/SYS.BI'
'$INCLUDE:'VECT2D/VECT2D.BI'
'$INCLUDE:'CONSOLE/CONSOLE.BI'
'$INCLUDE:'MISC/MISC.BI'
'$INCLUDE:'BBX/BBX.BI'
'$INCLUDE:'IMGADJ/IMGADJ.BI'
$LET GJ_LIB_TEXT_INPUT = TRUE
'$INCLUDE:'TEXT_INPUT/TEXT-INPUT.BI'
'$INCLUDE:'MSG_BOX/MSG-BOX.BI'
'$INCLUDE:'COLOR_PICKER/COLOR-PICKER.BI'
'$INCLUDE:'FILE_DIALOG/FILE-DIALOG.BI'

' UX - forms and windows in HTML + CSS. It has a C++ part to build once (UX/native/build.sh,
' on Windows UX\native\build.bat), so it comes in only when asked for, before this file:
'   $LET GJ_LIB_UX = TRUE
' _GJ_LIB.BM then brings UX.BM and its default host functions; a program with host
' functions of its own also sets $LET GJ_LIB_UX_OWN_HOST = TRUE. See UX/README.md.
$IF GJ_LIB_UX = TRUE THEN
    '$INCLUDE:'UX/UX.BI'
$END IF
