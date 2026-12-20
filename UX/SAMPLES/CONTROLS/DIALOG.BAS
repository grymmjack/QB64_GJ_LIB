' ============================================================================
' DIALOG.BAS - the DIALOG control, from QB64-PE.
'
' A window that asks: <dialog id title modal>, hidden until UX_window_open (or open). modal: what is
' behind it waits. A button with action="submit" / "cancel" in it sends SUBMIT / CANCEL, then the
' dialog closes: CLOSE, .value the button. For a dialog in a file of its own, see UX_run%.
'
' Here: open it, then see which button closed it (Esc = CANCEL: put the old name back).
'
' The form:  dialog.html (open it in a browser to design it)
' Build:     qb64pe -x -o dialog DIALOG.BAS      (once first: ../../native/build.sh,
'            on Windows ..\..\native\build.bat)
'
' (c) 2026 grymmjack - MIT License
' ============================================================================
OPTION _EXPLICIT
'$INCLUDE:'../../UX.BI'
DIM oldName AS STRING

SCREEN _NEWIMAGE(480, 360, 32)
_TITLE "UX - DIALOG"
IF UX_load%(UX_HOME + "/SAMPLES/CONTROLS/dialog.html") = 0 THEN PRINT UX_LAST_ERROR: END

DO
    UX_frame ' the mouse and keys in, the form drawn
    DO WHILE UX_poll%
        SELECT CASE UX_EVENT.kind
            CASE UX_EV_CLICK
                IF UX_EVENT.target = "ASKNAME" THEN oldName = UX_get$("LAYERNAME"): UX_window_open "RENAMEBOX"
                IF UX_EVENT.target = "ASKABOUT" THEN UX_window_open "ABOUTBOX"
            CASE UX_EV_CLOSE
                IF UX_EVENT.target = "RENAMEBOX" THEN
                    IF UX_EVENT.value = "YES" THEN
                        say "RENAMED TO " + UX_get$("LAYERNAME")
                    ELSE
                        UX_set "LAYERNAME", oldName: say "LEFT AS IT WAS"
                    END IF
                END IF
        END SELECT
    LOOP
    _DISPLAY
    _LIMIT 60
LOOP UNTIL _EXIT
UX_shutdown
SYSTEM

' the line at the bottom of the form
SUB say (text AS STRING)
    UX_set "SAID", text
END SUB

'$INCLUDE:'../../UX.BM'
'$INCLUDE:'../../UX-HOST-DEFAULT.BM'
