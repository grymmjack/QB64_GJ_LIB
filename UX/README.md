# UX - declarative forms for QB64-PE

> Work in progress (branch `ux`). The design: DRAW's `PLANS/DRAW GUI SDK.md`.

Write a form as plain **HTML + CSS**, load it from QB64-PE, and read its values by name:

```basic
'$INCLUDE:'QB64_GJ_LIB/UX/UX.BI'
SCREEN _NEWIMAGE(800, 600, 32)
IF UX_load%("TOOL.html") = 0 THEN PRINT UX_LAST_ERROR: END
DO
    UX_frame
    DO WHILE UX_poll%
        IF UX_EVENT.target = "RENDER" THEN render_now UX_num#("SPEED"), UX_get$("MODE")
    LOOP
    _DISPLAY: _LIMIT 60
LOOP
'$INCLUDE:'QB64_GJ_LIB/UX/UX.BM'
```

The same file opens in a browser (with `BROWSER-KIT/ux.css` + `ux.js` for the custom parts),
so a form is designed there and used unchanged.

Underneath, UX runs [RmlUi](https://github.com/mikke89/RmlUi) (MIT): layout (block, flex,
positioned), CSS, controls, scrolling and data binding. UX adds the HTML conversion, the
BASIC-flavoured expressions, a default look, the QB64 API and host functions - nothing in
it knows about the program that uses it.

## API

| Routine | Does |
|---------|------|
| `UX_load%(file$)`, `UX_load_string%(html$)` | Load a form (HTML is converted, `.rml` loads as is); the handle, 0 + `UX_LAST_ERROR` on failure. It becomes the current form |
| `UX_from_source%(file$)` | The form a QB64 source declares (below) |
| `UX_use f`, `UX_current%`, `UX_free`, `UX_shutdown` | Pick / ask / free the current form; end UX |
| `UX_place x, y`, `UX_size w, h`, `UX_image&` | Where `UX_frame` puts the form, its size, the image it is drawn into |
| `UX_frame` | Input from QB64 (mouse, wheel, keys, clipboard, cursor shape) + draw + put on the destination |
| `UX_mouse x, y, buttons`, `UX_wheel dy`, `UX_key%(k)`, `UX_draw%` | For a host with its own input loop: feed input in form pixels, draw (TRUE if anything changed) |
| `UX_poll%` + `UX_EVENT` | The next event: `.kind` (`UX_EV_CHANGE` / `INPUT` / `CLICK` / `SUBMIT` / `CANCEL` / `FOCUS` / `CLOSE` / `ACTION` / `RESET` / `CANVAS` / `OPEN` - a browser went into a folder), `.target` (name= / id, upper case), `.value`, `.x` `.y` `.button` |
| `UX_num#(n$)`, `UX_get$(n$)`, `UX_set n$, v$`, `UX_setn n$, v#` | Values by name (any case). Checkboxes are TRUE (-1) / 0 |
| `UX_values$`, `UX_set_values s$`, `UX_changed$`, `UX_reset` | All values as `NAME=value` lines (save / restore a preset), the ones changed since the last ask, back to the form's own (a value's line breaks and `\` are escaped `\n` `\r` `\\` so each stays on its line; `UX_value_esc$` / `UX_value_unesc$`) |
| `UX_random_values$(amount!, seed&)` | RANDOMIZE: `NAME=value` lines with every value moved toward a random one by `amount!` % (sliders / numbers in min / max on their step, choices / checkboxes changed with that chance, colours mixed); text, disabled and `random="off"` controls left alone. Sets nothing - `UX_set_values` it. `seed&` 0 = the clock |
| `UX_choices$(name$)` | A dropdown's (`<select>`) or radio group's choices: the value of each option that is not disabled, a line feed after each, in order; `""` for any other control (a host keys a choice by its place in this list) |
| `UX_preset_save%(file$, note$)`, `UX_preset_load%(file$)`, `UX_preset_read$(file$)`, `UX_preset_write%(file$, note$, vals$)` | Presets: `NAME=value` files (`.uxp`; `;` `'` `#` lines are notes) wherever the host keeps them - save / load the current form's values, read one's lines, write lines kept elsewhere |
| `UX_form_id$`, `UX_attr$(sel$, attr$)` | The `<form id>` (a source's default form: its file name, upper case) - what a host names a presets folder by; any element's attribute (an id, else a CSS selector) |
| `UX_menu name$, x&, y&` | Opens the current form's popup menu `<menu id="name$">` at x, y (form px) - a right-click on the program's own picture, say; `""` closes it. Its items are CLICK / ACTION events (`menu=` / `contextmenu=` open menus without code) |
| `UX_canvas name$, img&`, `UX_canvas_zoom name$, zoom!` | A `<canvas name="name$" width height>` shows a copy of `img&` (fitted to its box; `pixelated`: whole pixels from 1:1 up) - call it again whenever the picture changes (the same size repaints in place). The mouse on it: `UX_EV_CANVAS` events, `.target` the name, `.value` `DOWN` / `DRAG` / `UP` / `MOVE` / `LEAVE`, `.x` `.y` in the picture's px (DRAG goes on past its edge until let go), `.button` 1 / 2 / 3. `<canvas zoom>`: the wheel zooms about the mouse, the middle button pans, a middle click fits it again. `UX_canvas_zoom` sets the zoom (0 = fit) |
| `UX_browser name$, what$, v$`, `UX_browser_place label$, path$` | A `<browser name>`: `PATH` (go there), `VIEW` (`LIST` / `DETAILS` / `THUMBS`), `SORT` (`NAME` / `DATE` / `SIZE` / `TYPE`, + ` DESC`), `FILTER` (as `accept=`), `THUMB` (px), `HIDDEN` (1 / 0), `REFRESH`. Its value is the chosen path (several `\|`-joined with `multiple`); a double-click / Enter on a file is a CLICK with its path, going into a folder an OPEN. `UX_browser_place` adds a place every browser with `places` lists (a host's own folders; `""` clears them) |
| `UX_value_keys on%` | The value keys for the current form (off by default): the wheel over a slider or a number box (or the value beside a slider) moves it a step, ten with Shift; over a select, the choice before / after. A middle-click gives a control its first value (so does a double-click on a slider); a double-click on the value beside a slider asks for one (`UX_host_ask$`). Each is one CHANGE |
| `UX_window_open name$`, `UX_window_close name$`, `UX_window_shown%(name$)` | A window of the current form - `<panel id title x y width height>` (shown unless `closed`; resizable unless `resizable="off"`) or `<dialog id title open modal>` (shown when `open`; `modal` = a backdrop stops the form behind it; resizable only with `resizable`). Each has a title bar (drag it - it stays in the form -, a double-click folds the window to it), a close button (`closable="off"`: none; `movable="off"`: it stays put), a press raises it. Placed at `x` / `y`, else centred. The user closing it (its x, Esc on the modal on top) is a CLOSE, `.target` its id; a submit / cancel / close button in it is that event, then the window closes - CLOSE, `.value` the button. The program showing / hiding one sends nothing |
| `UX_run%(file$)` | A modal dialog: its form in a window of its own (a title bar from the form's `title` / the page's `<title>` to move it by; x = `UX_CLOSED`, Esc = `UX_CANCEL`), the screen behind kept. `UX_OK` / `UX_CANCEL` / `UX_CLOSED` (0 = did not load); the form stays current so its values can be read, then `UX_free` |
| `UX_result%` | 0 while open, else what `UX_run%` would return |
| `UX_let n$, v$`, `UX_let_get$(n$, found%)` | The program's own variables, which the default host answers from |
| `UX_focus%(sel$)`, `UX_focused$`, `UX_typing%`, `UX_blur` | Give an element the keyboard (an id, else a CSS selector; TRUE when it has it); the name of the one that has it (its `name=`, a LIST's / TABLE's / TREE's name, else its id); a text field or a list has it; let go of it |
| `UX_drop_box&(what)`, `UX_drop_close` | The open dropdown's list: 0 x, 1 y, 2 w, 3 h (-1 = none open) - a list cannot draw past its form, so a host with a short form makes it taller (`UX_size`) while one is open; close it, nothing picked |
| `UX_tree$`, `UX_el_at&(x, y)`, `UX_el_props$(n, every%)`, `UX_el_set%(n, prop$, value$)`, `UX_el_rml$(n)` | Devtools on the current form: its elements numbered depth-first from 1, a line each (`n` TAB depth TAB `tag#id.class[name=]` TAB x y w h TAB visible); the one under a point; element n's styles A-Z (`name` TAB value TAB `L` its own - a rule for it or set on it -, `C` inherited, `D` the default when `every%`); a style set live (`""` takes it away; FALSE = not a value for it); its inner RML. `UX-INSPECT.BI/BM` builds an inspector on them (below) |

## A form in a QB64 source

```basic
'$UX:INPUT SECTION "MOTION"
'$UX:INPUT SPEED   RANGE  1 100 40  "SPEED"
'$UX:INPUT WRAP    CHECK  TRUE      "WRAP AROUND"
'$UX:INPUT PALETTE SELECT FIRE|ICE
'$UX:INPUT TINT    COLOR  #FF8800
```

Types: `RANGE min max value [step]`, `NUMBER min max value [step]`, `CHECK` / `SWITCH TRUE|FALSE`,
`SELECT a|b|c [value]`, `RADIO a|b|c [value]`, `COLOR #RRGGBB`, `TEXT "value"`, `FILE [filter]`,
`FOLDER`, `KEY [value]`; `SECTION "TITLE"` starts a disclosure. The label is the last quoted word (else the
name). A choice may hold spaces: `SELECT FG/BG|TWO COLOURS|GRAY TWO COLOURS "LOOK"` - the value is the
words after the last choice that name a choice (else the last word); quoting (`"A|B C" "B C"`) also works. The lines make a default form - a label column and a control column. A
`'$UX:FORM` ... `'$UX:END FORM` block (HTML, each line after a `'`) replaces it and may use the
inputs' names; inputs it leaves out stay values. A sidecar beside the source overrides both:
`NAME.html`, NAME being the file name less its last extension, then less every extension
(`PLASMA.x.bas` -> `PLASMA.x.html`, then `PLASMA.html`); `NAME.css` is added to whichever form is used.

## Tools (`TOOLS/`)

Build after `native/build.sh`: `qb64pe -x -o ux-check UX-CHECK.BAS`, `qb64pe -x -o ux-gen UX-GEN.BAS`.

- **`ux-check [--fix] FORM.html`** - what UX does not support in a form, line by line (also its
  linked style sheets). CSS goes through RmlUi's own property parser, so the report names exactly
  what the engine would drop, with what to use instead. `--fix` writes `FORM.ux.html` (never over
  the original) with the safe rewrites, each marked by a comment: so far `display: grid` -> flex rows.
  Exit 0 = nothing to report. In code: `UX_check$(file$)`, `UX_check_fix$(html$)`.
- **`ux-gen --html SOURCE.bas [--kit DIR] > NAME.html`** - a source's `'$UX:INPUT` lines (or its
  `'$UX:FORM` block) as an HTML page with the browser kit linked: open it in a browser, restyle it,
  keep it beside the source as its sidecar.
- **`ux-gen --bi FORM [--prefix P] > P.BI`**, **`ux-gen --bm FORM [--prefix P] > P.BM`** - a form's
  values as QB64 code, so a typo in a name is a compile error, not a silent 0. FORM: an `.html`
  form, or a source (its `'$UX:INPUT` lines / `'$UX:FORM` block / sidecar). `P.BI`: `CONST P_FORM_ID`,
  a `CONST P_NAME = "NAME"` per value and `TYPE P_VALUES` (a `STRING` field per text / choice /
  colour, `DOUBLE` per number / slider / checkbox); `P.BM`: `P_get v` (the current form -> `v`) and
  `P_put v` (back). P: the form's id. A name that is a QB64 word gets `_V` (`COLOR` -> `COLOR_V`).
  Include `P.BI` after `UX.BI` and `P.BM` after `UX.BM`; run ux-gen again when the form changes.
  In code: `UX-GEN.BM`'s `UX_gen_bi$(prefix$, src$)` / `UX_gen_bm$` (the current form).

```basic
'$INCLUDE:'SETTINGS.BI'                 ' ux-gen --bi settings.html > SETTINGS.BI
DIM v AS SETTINGS_VALUES
f = UX_load%("settings.html")
SETTINGS_get v: PRINT v.SPEED, v.TINT   ' typed, by name
v.SPEED = 50: SETTINGS_put v
'$INCLUDE:'SETTINGS.BM'                 ' ux-gen --bm settings.html > SETTINGS.BM
```

## The host

QB64 has no function pointers, so UX calls functions the program defines. A standalone
program includes `UX-HOST-DEFAULT.BM` after `UX.BM`; a program with its own fonts, theme
and settings (DRAW) defines them itself.

| Function | Asked for | `UX-HOST-DEFAULT` |
|----------|-----------|-------------------|
| `UX_host_font&(family$, file$, sizePx%, weight%, italic%)` | a CSS font: a QB64 font handle | `QB64 8 / 14 / 16`, an `@font-face` file |
| `UX_host_image&(src$)` | an image source UX cannot load (`scheme:NAME`) | none |
| `UX_host_var$(name$, found%)` | `var(--NAME)` the form does not define (also each `--ux-*`, so a host can map its theme onto them), a name in an expression nothing in the form sets (`max="{W / 2}"`) | `UX_let` |
| `UX_host_color~&(name$, found%)` | a colour name RmlUi does not know (`color: brand`) | `UX_let` (`"#RRGGBB"`) |
| `UX_host_value$(name$)`, `UX_host_value_set name$, v$` | `host-value="NAME"`: a control shows a host setting and writes it back as it changes | `UX_let` |
| `UX_host_status text$` | the hovered element's `status="..."` (`""` = none) | `UX_STATUS` |
| `UX_host_sound name$` | a click on `sound="NAME"` | plays the file |
| `UX_host_action action$, target$` | an `action=` UX does not know (the program gets the ACTION event too) | logged |
| `UX_host_pick_color$(label$, value$)` | a click on a COLOR's swatch (`<input type=color>`): the colour picked as `#RRGGBB` (`""` = leave it) | `_INPUTBOX$` for the hex |
| `UX_host_browse$(kind$, label$, value$, filter$)` | a click on a FILE / FOLDER's browse button: `kind$` `OPEN` / `SAVE` / `FOLDER`, `filter$` the `accept=` patterns (`*.png\|*.jpg`, `""` = any); the path chosen (`""` = leave it) | `_OPENFILEDIALOG$` / `_SAVEFILEDIALOG$` / `_SELECTFOLDERDIALOG$` |
| `UX_host_keyname$(code&, mods%, name$)` | a KEYBIND (`<input type=key>`) took a key: its `_KEYHIT` code (letters upper case), mods 1 Ctrl + 2 Shift + 4 Alt + 8 Meta, UX's name for it; the value (`""` = leave it - a key the host keeps) | `name$` |
| `UX_host_ask$(label$, value$)` | the value keys' double-click on a slider's value: the value typed (`""` = leave it; not a number = left alone; clamped to the slider) | `_INPUTBOX$` |

A load asks once per name and keeps the answers; `UX_host_forget ""` after the host's theme
changes, `UX_host_refresh` after its settings change (the current form's `host-value=`
controls read them again). The widget hosts still to come (palette, eyedropper) come with
those widgets.

## Layout

| Path | Contents |
|------|----------|
| `UX.BI` / `UX.BM` | The QB64 API (`UX_`) |
| `UX-HOST-DEFAULT.BM` | Host functions for a standalone program |
| `UX-INSPECT.BI` / `.BM` | The inspector (`UXI_`): a form of its own for another form - its elements (a click on the form picks one: `UXI_pick`), the picked one's box and styles, a style set live (NAME + VALUE + SET / Enter, CLEAR). The host draws both forms, routes the mouse and keys (`UXI_key%` first for Enter), calls `UXI_tick` each frame and outlines `UXI_box%` of `UXI.sel` / `UXI_at&` over the target. Test `UX-INSPECT` |
| `native/` | The C++ side: `vendor.sh` (RmlUi at a pinned release), `build.sh` (the archive `libux_link.a` + `ux_link.bi`, which names it by absolute path - run it once per checkout), the wrapper `ux_rml.*` |
| `docs/SUPPORT.md` | What HTML / CSS is supported, converted, drawn by UX or not supported |
| `SAMPLES/` | Sample forms (each opens in a browser; `widgets.html` the M3 widgets, `windows.html` panels and dialogs); `DEMO.BAS`, a standalone program whose form drives a live plasma; `APP/VIEWER.BAS`, a picture viewer app (browser, canvas, menus, a panel, a dialog) |
| `BROWSER-KIT/` | `ux.css` + `ux.js` for designing forms in a browser |
| `TOOLS/` | `ux-check`, `ux-gen` (below) |
| `TEST/` | Headless tests: `TEST/run.sh [NAME...]` builds and runs them (each a `$CONSOLE:ONLY` program, exit code = failures). `UX-TEST.BAS` checks every sample against `TEST/golden/` (its RML exactly, its first frame within 0.2% of the pixels) and drives the samples with scripted input; after a change meant to alter them, `UX_TEST_UPDATE=1` rewrites the goldens - look at the PNGs before committing |

## Licences

UX: MIT, like the rest of QB64_GJ_LIB. RmlUi 6.3: MIT (`native/rmlui/LICENSE.txt`; its debugger and
containers carry their own MIT notices beside them). RmlUi is vendored from
[grymmjack/RmlUi](https://github.com/grymmjack/RmlUi) by `native/vendor.sh` (pinned tag + sha256).
The font engine's licence is listed here once it is chosen.
