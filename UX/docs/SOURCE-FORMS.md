# A form inside a `.bas` file

A QB64 source can declare its own inputs in comments. Another program - an editor, a launcher, an
effects host - then shows them as a form with `UX_from_source%`, without any HTML:

```basic
'$UX:INPUT SECTION "MOTION"
'$UX:INPUT SPEED   RANGE  1 100 40  "SPEED"
'$UX:INPUT WRAP    CHECK  TRUE      "WRAP AROUND"
'$UX:INPUT PALETTE SELECT FIRE|ICE
'$UX:INPUT TINT    COLOR  #FF8800
```

```basic
IF UX_from_source%("plasma.bas") = 0 THEN PRINT UX_LAST_ERROR
PRINT UX_num#("SPEED"), UX_get$("PALETTE")
```

QB64 itself sees only comments, so the program still compiles and runs by itself.

## `'$UX:INPUT NAME TYPE ... "LABEL"`

| Type | Control |
|---|---|
| `RANGE min max value [step]` | a slider |
| `NUMBER min max value [step]` | a number box |
| `CHECK TRUE` / `FALSE`, `SWITCH TRUE` / `FALSE` | a checkbox, a switch |
| `SELECT a\|b\|c [value]`, `RADIO a\|b\|c [value]` | a dropdown, radio buttons |
| `COLOR #RRGGBB` | a color |
| `TEXT "value"` | a text field |
| `FILE [filter]`, `FOLDER` | a path |
| `KEY [value]` | a keyboard shortcut |
| `SECTION "TITLE"` | starts a folding section for the lines after it |

The label is the last quoted word, else the name. Choices may hold spaces
(`SELECT FG/BG|TWO COLORS|GRAY TWO COLORS "LOOK"`): the first value is whatever follows the last
choice and names one. Quoting makes it plain: `SELECT "A|B C" "B C"`.

## Your own layout

The lines make a plain form: a column of labels and a column of controls. To lay it out yourself,
either

- put the HTML in the source. It may use the inputs' names; inputs it leaves out stay values:

  ```basic
  '$UX:FORM
  ' <form id="PLASMA"><p>SPEED <input type="range" name="SPEED" min="1" max="100"></p></form>
  '$UX:END FORM
  ```

- or keep a page beside it, `plasma.html` for `plasma.bas`. It wins over both. A `plasma.css` is
  added to whichever form is used. [`ux-gen --html`](../TOOLS/README.md) writes a first page from
  the `INPUT` lines. (For `PLASMA.x.bas` the names tried are `PLASMA.x.html`, then `PLASMA.html`.)

Lines it did not understand are in `UX_report$`.

(c) 2026 grymmjack — MIT License
