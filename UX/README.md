# QB64_GJ_LIB UX

Windows, dialogs and tool panels for QB64-PE programs, written as plain **HTML + CSS**.

You write a form as a web page, load it with one line, and read its values by name. The
library lays it out, draws it into a 32-bit image and handles the mouse and the keyboard:

- **Every control a tool needs**: buttons, menus, checkboxes, switches, dropdowns, lists,
  sliders, number boxes, text fields, color / file / shortcut pickers, trees, tables, tabs,
  a file browser, floating panels, dialogs and tooltips.
- **Your own drawing inside the form**: a `<canvas>` shows any QB64 image, with zoom and pan,
  and reports the mouse in the picture's pixels.
- **Logic without code**: `show-if="MODE = 'FIRE'"`, `{WIDTH * 2} PX`, `on-click="N = N + 1"`,
  in BASIC.
- **Design it in a browser**: the same file opens there and works there.
- **One executable**: no DLL, no browser and no runtime to ship.

It is for Windows, macOS and Linux, and draws in software, so it works in any 32-bit `SCREEN`.

![UX-SANDBOX: every control, live](docs/ux-sandbox.png)

*`UX-SANDBOX.BAS`: every control to try, its values and events live beside it, its HTML to edit.*

## Contents

- [Quick start](#quick-start)
- [Setting it up](#setting-it-up)
- [Try every control](#try-every-control)
- [Writing a form](#writing-a-form)
- [API](#api)
- [Answering for the program: the host](#answering-for-the-program-the-host)
- [Shipping a program](#shipping-a-program)
- [Larger: the scale](#larger-the-scale)
- [Themes](#themes)
- [Tips](#tips)
- [How it works](#how-it-works)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)

More: **[every control](docs/CONTROLS.md)** (markup, value, events, picture) ·
[what HTML and CSS works](docs/SUPPORT.md) · [a form inside a `.bas` file](docs/SOURCE-FORMS.md) ·
[the tools](TOOLS/README.md) · [the samples](SAMPLES/README.md)

## Quick start

`tool.html`:

```html
<form id="TOOL" title="MY TOOL">
  <p>SIZE <input type="range" name="SIZE" min="10" max="180" value="90"> {SIZE}</p>
  <p>INK <input type="color" name="INK" value="#ff8800"></p>
  <button name="SAVE">SAVE PICTURE</button>
</form>
```

`tool.bas`:

```basic
'$INCLUDE:'QB64_GJ_LIB/UX/UX.BI'
DIM ok AS INTEGER
SCREEN _NEWIMAGE(720, 400, 32)
IF UX_load%("tool.html") = 0 THEN PRINT UX_LAST_ERROR: END
UX_place 400, 0: UX_size 320, 400              ' the form: the right part of the window
DO
    CLS
    CIRCLE (200, 200), UX_num#("SIZE"), UX_color~&(UX_get$("INK"), ok)
    UX_frame                                   ' mouse and keys in, the form on the screen
    DO WHILE UX_poll%                          ' what happened
        IF UX_EVENT.kind = UX_EV_CLICK _ANDALSO UX_EVENT.target = "SAVE" THEN _SAVEIMAGE "out.png", 0
    LOOP
    _DISPLAY: _LIMIT 60
LOOP UNTIL _EXIT
UX_shutdown
SYSTEM
'$INCLUDE:'QB64_GJ_LIB/UX/UX.BM'
'$INCLUDE:'QB64_GJ_LIB/UX/UX-HOST-DEFAULT.BM'
```

![UX-EXAMPLE](docs/ux-example.png)

*`UX-EXAMPLE.BAS`: this program with a few more controls, ready to compile.*

## Setting it up

UX has a C++ part. **Build it once** after cloning, before compiling a program that uses it.
It needs nothing that QB64-PE does not need already.

| OS | Once | Needs |
|---|---|---|
| **Windows** | `native\build.bat C:\path\to\qb64pe` | Nothing else: it uses QB64-PE's own compiler. From Git Bash, `QB64PE=/c/path/to/qb64pe native/build.sh` does the same. |
| **macOS** | `native/build.sh` | Xcode's command line tools (QB64-PE needs them too). |
| **Linux** | `native/build.sh` | `g++` (QB64-PE needs it too). |

The first build compiles about 200 files: 20 to 40 seconds on a fast PC, a few minutes on an old
one. Run it again after pulling a new version (only what changed is compiled) and after **moving
the folder**: it writes `native/ux_link.bi`, which tells QB64-PE where the library is. A program's
makefile can simply run it every time.

Then compile as always. There are no compiler flags:

```bash
cd QB64_GJ_LIB/UX
qb64pe -x -o "$PWD/ux-example" UX-EXAMPLE.BAS && ./ux-example
```

Include `UX.BI` at the top of a program, and `UX.BM` and `UX-HOST-DEFAULT.BM` at the bottom, as
in the quick start. Tested with QB64-PE v4.8.1.

**With the rest of QB64_GJ_LIB:** the unified `_GJ_LIB.BI` / `_GJ_LIB.BM` bring UX in only when
asked, so that a program that does not use it needs no build step:

```basic
' before the include: UX.BI comes in here, UX.BM + the default host in _GJ_LIB.BM
$LET GJ_LIB_UX = TRUE
'$INCLUDE:'QB64_GJ_LIB/_GJ_LIB.BI'
' ... your program ...
'$INCLUDE:'QB64_GJ_LIB/_GJ_LIB.BM'
```

A program with [host functions](#answering-for-the-program-the-host) of its own also sets
`$LET GJ_LIB_UX_OWN_HOST = TRUE` and includes its host file after `_GJ_LIB.BM`.

## Try every control

**All of them at once**, without writing a line:

```bash
cd QB64_GJ_LIB/UX
qb64pe -x -o "$PWD/ux-sandbox" UX-SANDBOX.BAS && ./ux-sandbox
```

| In the sandbox | |
|---|---|
| The tree on the left | Pick a control, or ALL CONTROLS for one form with everything in it. |
| VALUES | Every value as the program sees it. Set one by name at the bottom. |
| EVENTS | What `UX_poll%` gives, newest first. |
| HTML | The form's source. Change it and press APPLY (Ctrl+Enter); SAVE AS writes it to a file. |
| INSPECT (F12) | Click an element: its size and styles, and set a style live. |
| OPEN... , RELOAD (F5) | Your own form: edit it in your editor, press F5. `ux-sandbox my.html` opens it at start. |
| RESET, RANDOMIZE, AS DIALOG, VALUE KEYS | `UX_reset`, `UX_random_values$`, `UX_run%` and `UX_value_keys`. |
| SCALE (Ctrl+= / Ctrl+- / Ctrl+0) | Every form larger: `UX_set_scale` ([the scale](#larger-the-scale)). `UX_SCALE=2 ./ux-sandbox` starts so. |
| THEME | Every form in another look: `UX_theme%` ([themes](#themes)). `UX_THEME=light ./ux-sandbox` starts so. |

**One at a time**: [`SAMPLES/CONTROLS`](SAMPLES/CONTROLS) has a page and a small program for each
control (`slider.html` + `SLIDER.BAS`, 33 pairs). They are meant to be copied from.
[docs/CONTROLS.md](docs/CONTROLS.md) shows them all.

**In a browser**: double-click any of the `.html` files.

## Writing a form

A form is an ordinary page with one `<form>`. To make it look right in a browser too, link the
browser kit; UX itself skips those two lines:

```html
<link rel="stylesheet" href="BROWSER-KIT/ux.css">
<script src="BROWSER-KIT/ux.js" defer></script>
```

**`name=` makes a value.** `<input type="range" name="SPEED">` is `UX_num#("SPEED")` in the
program and `{SPEED}` in the form. Names are the same in any case. Checkboxes are TRUE (-1) or 0.
`<input type="hidden" name="X" value="0">` is a value with nothing to see.

**`{ }` shows or follows one**, in text, attributes and styles:

```html
<output>{SPEED} PX / S</output>
<input type="range" name="FRAME" min="1" max="{FRAMES}">
<div style="background-color: {INK}; width: {SPEED * 2}px"></div>
```

A brace that is only text is written `\{`: `title="TOKENS: \{font} \{NumGlyphs}"` shows `{font}` and
`{NumGlyphs}`.

An `<output>` beside a slider is as wide as its text: give it a width (`.row > output { flex: 0 0 3em;
text-align: right; }`) so the slider stays put as the number goes from one digit to three.

**A few attributes** replace most event code:

| Attribute | Does |
|---|---|
| `show-if="MODE = 'FIRE' AND SPEED > 10"` | The element is there only while this is true. |
| `enable-if="SNAP"` | It (and everything in it) is disabled while this is false. |
| `on-click="N = N + 1: MODE = 'ICE'"` | BASIC assignments, run on a click. Also `on-dblclick=` `on-mouseover=` `on-mouseout=` `on-mousedown=` `on-mouseup=` `on-focus=` `on-blur=` `on-change=`. `UX_changed$` tells the program. |
| `hover` | A HOVER event when the mouse comes onto the element (`ENTER`) and leaves it (`LEAVE`): a hint, a preview. |
| `value-if=`, `checked-if=` | A control shows an expression and never changes it. |
| `action="submit / cancel / reset / close"` | What a button does. Any other word is an ACTION event for the program. |
| `reorder="ORDER"` | The elements in it can be dragged up and down by anything in them with `class="ux-grip"`. A line shows where one lands (`ux-drop-above` / `ux-drop-below` on the item there), then an ORDER event: the program puts it there. |
| `menu="ID"`, `contextmenu="ID"` | A click, or a right-click, opens that `<menu id="ID">`. |
| `title="..."`, `status="..."` | A tooltip; a hint for the program's status line. |
| `random="off"` | `UX_random_values$` leaves it alone. |
| `random-min=`, `random-max=` | Where `UX_random_values$` may put a slider's or number box's value (inside `min` / `max`; a value outside it is clamped in). Typing still has the whole `min` / `max`. |

The operators and functions are BASIC's: `= <> < > AND OR NOT MOD \ ^`, `IIF`, `MIN`, `MAX`,
`CLAMP`, `INT`, `ROUND`, `LEN`, `UCASE$`, `LEFT$`, `MID$`, `FORMAT$(X, 2)` and more
([the list](docs/SUPPORT.md#6-expressions)).

**Laying it out**: use flex boxes. A row of a tool panel is usually

```html
<div style="display: flex; gap: 8px; align-items: center"><label>SPEED</label> ... </div>
```

**The look** comes from a built-in dark style sheet. Change it in your `<style>` through its
variables, or give every form another look from the program with a [theme](#themes):

```css
body { --ux-bg: #f0f0f0; --ux-fg: #202020; --ux-dim: #707070; --ux-field: #ffffff; --ux-border: #b0b0b0;
       --ux-button: #dddddd; --ux-button-hover: #cccccc; --ux-accent: #0066cc; --ux-accent-fg: #ffffff; }
```

`--ux-bg`, `-fg`, `-dim`, `-field`, `-border`, `-button`, `-button-hover`, `-accent`, `-accent-fg`,
`-danger`, `-selection`, `-good` / `-fair` / `-poor` (a `<meter>`), `-radius`, `-font`, `-font-size`,
`-row-height`, `-scrollbar` (its width), `-scroll-thumb`, `-shade-light` and `-shade-dark` (over a
button's fill, top to bottom: `#ffffff30` and `#00000030` round it; both clear by default).

**Mouse over, pressed, focused**: CSS `:hover`, `:active` and `:focus` change the look; `on-mouseover=`
and the others above run assignments; `hover` tells the program.
[`SAMPLES/CONTROLS/states.html`](SAMPLES/CONTROLS/states.html) shows each.

**What works and what does not**: most of CSS does; grid, shadows and `::before` do not. Run
[`ux-check`](TOOLS/README.md) on a form: it names each thing that would be ignored, by line, and
what to use instead. [docs/SUPPORT.md](docs/SUPPORT.md) is the full list.

## API

Every routine works on the **current form**: the one loaded last, or picked with `UX_use`. Each is
described in full, with its parameters, above its code in [UX.BM](UX.BM).

### Forms

| Routine | Does |
|---|---|
| `UX_load%(file$)` | Loads a form and makes it current. Its handle, or 0 (`UX_LAST_ERROR` says why). |
| `UX_load_string%(html$)` | The same from text. |
| `UX_from_source%(file$)` | The form a `.bas` file declares ([how](docs/SOURCE-FORMS.md)). |
| `UX_report$` | What the last load had to leave out, a line each. |
| `UX_use f`, `UX_current%`, `UX_alive%` | Make form `f` current; which one is; is there one. |
| `UX_place x, y`, `UX_size w, h` | Where `UX_frame` puts it, and how large it is. A new form is as large as the screen. |
| `UX_free`, `UX_shutdown` | Free the current form; free everything at the end of the program. |
| `UX_set_scale s!`, `UX_scale!`, `UX_auto_scale!` | Every form larger: 1, 1.5, 2, 2.5 ... ([the scale](#larger-the-scale)). |
| `UX_theme%(t$)`, `UX_theme_name$`, `UX_themes$` | Every form in another look: a theme's name, a `.css` file or CSS text; `""` is the default. Which one; the names in `THEMES/` ([themes](#themes)). |
| `UX_restyle` | Loads the open forms again, values kept: after `UX_let` changed a `--ux-*` variable. |

### Each frame

| Routine | Does |
|---|---|
| `UX_frame` | Reads the mouse and keyboard, updates the form, draws it on the screen. |
| `UX_poll%` | Takes the next event into `UX_EVENT`. FALSE when there is none. |
| `UX_draw%`, `UX_image&` | Without `UX_frame`: update and draw the form into its image (TRUE: pixels changed); the image. |
| `UX_put_changed%(x, y)`, `UX_dirty&(what)`, `UX_dirty_box&(n, what)` | Put only what changed since the last call; where that is ([your own input loop](#your-own-input-loop)). |

`UX_frame` reads `_MOUSEINPUT` and `_KEYHIT`. If the program needs those itself, see
[your own input loop](#your-own-input-loop).

### Events: `UX_EVENT`

`.kind` is one of these, `.target` the element's `name=` (else its `id`) in capitals, `.value` a
string, `.x` / `.y` / `.button` (1 left, 2 right, 3 middle) the mouse.

| Kind | When | `.value` |
|---|---|---|
| `UX_EV_INPUT` | A value is changing: each step of a drag, each letter typed. | the value |
| `UX_EV_CHANGE` | A value changed for good: let go, chosen, Enter. | the value |
| `UX_EV_CLICK` | A button or menu item. Also a double-click on a tree, table or browser row. | the row |
| `UX_EV_ACTION` | A button with your own `action=`, or a link (`open` and its address). | the action |
| `UX_EV_SUBMIT`, `UX_EV_CANCEL`, `UX_EV_RESET` | A button with that `action=`; Esc in a dialog is CANCEL. | |
| `UX_EV_CLOSE` | The user closed a `<panel>` or `<dialog>` (target: its id). | the button, if one did |
| `UX_EV_OPEN` | A `<browser>` went into a folder. | the folder |
| `UX_EV_CANVAS` | The mouse on a `<canvas>`; `.x` `.y` are the picture's pixels. | `DOWN` `DRAG` `UP` `MOVE` `LEAVE` |
| `UX_EV_FOCUS` | An element got the keyboard. | |
| `UX_EV_HOVER` | The mouse came onto an element marked `hover`, or left it. | `ENTER` `LEAVE` |
| `UX_EV_ORDER` | An item of a `reorder=` list was dragged by its grip and let go: `.x` where it was, `.y` where it goes (1 = the top). | `3 1` |

### Values

| Routine | Does |
|---|---|
| `UX_num#(name$)`, `UX_get$(name$)` | A value as a number, as text. |
| `UX_set name$, v$`, `UX_setn name$, v#` | Sets one. The control shows it; no event comes back. |
| `UX_color~&(text$, ok%)` | `"#RRGGBB"` as a QB64 color. |
| `UX_changed$` | The next name that changed since the last call, `""` when none is left. An alternative to events. |
| `UX_values$`, `UX_set_values s$` | All of them as `NAME=value` lines: save, compare, put back. |
| `UX_reset` | The form's first values again (or each one's `UX_set_default`). |
| `UX_set_default name$, v$` | The value a reset puts back - `UX_reset`, a RESET button, and with `UX_value_keys` a middle-click - when the program's defaults are not the form's. |
| `UX_random_values$(amount!, seed&)` | The values moved toward random ones by `amount!` percent. Sets nothing: pass the result to `UX_set_values`. |
| `UX_choices$(name$)` | The options of a dropdown or radio group, a line each. |
| `UX_preset_save%(file$, note$)`, `UX_preset_load%(file$)` | The values to a text file and back. `UX_preset_read$` / `UX_preset_write%` do it without a form. |

### Dialogs, windows, menus

| Routine | Does |
|---|---|
| `UX_run%(file$)` | Shows a form as a **modal dialog** over the program and waits: `UX_OK`, `UX_CANCEL` or `UX_CLOSED`. Read its values, then `UX_free`. |
| `UX_window_open id$`, `UX_window_close id$`, `UX_window_shown%(id$)` | A `<panel>` or `<dialog>` inside the form. |
| `UX_menu id$, x&, y&` | Opens a `<menu>` there; `""` closes it. |
| `UX_result%` | How a dialog was answered, when the program runs it in its own loop. |

### Pictures and files

| Routine | Does |
|---|---|
| `UX_canvas name$, img&` | Shows a copy of a 32-bit image in `<canvas name>`. Call it again after drawing into the image. |
| `UX_canvas_zoom name$, zoom!` | 1 = 1:1, 0 = fit. |
| `UX_canvas_split name$, at!` | A before / after line at that share of the picture's width (0..1), whole at every zoom; below 0 takes it away. Color: `.ux-canvas-split`. |
| `UX_browser name$, what$, v$` | Tells a `<browser>`: `PATH`, `VIEW`, `SORT`, `FILTER`, `THUMB`, `HIDDEN` or `REFRESH`. |
| `UX_browser_place label$, path$` | Adds a folder to the places every browser lists. |

### The keyboard

| Routine | Does |
|---|---|
| `UX_scroll&(sel$, y)`, `UX_reveal%(sel$)` | How far an element is scrolled down (`y` 0 or more: scroll it there first; -1: only ask); scroll just enough to show an element. A form that is loaded again starts at the top: ask before, put it back after. |
| `UX_focus%(sel$)`, `UX_focused$`, `UX_blur` | Give an element the keyboard, ask which has it, take it away. |
| `UX_select_text` | Select all the text of the field that has the keyboard: what is typed next takes its place. |
| `UX_typing%` | TRUE while a text field is being edited: leave the program's own shortcuts alone. |
| `UX_fields&` | How many controls with a value (boxes, sliders, checkboxes, lists) the form shows (hidden and disabled ones not counted): with one, Enter in it can be OK. |
| `UX_value_keys on%` | Extras for tool panels, off by default: the wheel changes the slider or number under it (Shift: ten steps), a middle-click puts its first value back (a colour, a `role=segmented` row and a check box too), a double-click on a slider's number asks for one. |

### Your own input loop

A program that has its own input and drawing loop does not call `UX_frame`:

```basic
UX_mouse _MOUSEX - panelX, _MOUSEY - panelY, buttons&     ' 1 left + 2 right + 4 middle
IF wheel THEN UX_wheel wheel
IF k& THEN used% = UX_key%(k&)                            ' TRUE: a field took it
IF UX_draw% THEN redraw% = TRUE                           ' TRUE: its pixels changed
_PUTIMAGE (panelX, panelY), UX_image&
```

**A program that scrolls the form itself** (the form laid out at its full height inside a scrolling
view) asks `UX_wheel_took%(wheel)` instead of calling `UX_wheel`: TRUE means a value control under the
mouse took the turn ([`UX_value_keys`](#the-keyboard)), so the program should not scroll as well.

**A screen that is not cleared each frame** can take only what changed, and stay still for free:

```basic
r = UX_draw%
IF UX_put_changed%(panelX, panelY) THEN _DISPLAY            ' FALSE: nothing changed, nothing to show
```

`UX_put_changed%` puts the few boxes the form changed since its last call (`UX_dirty_box&` lists
them, `UX_dirty&` is one box around them). The sandbox works this way: at 2x, 2560 x 1600, a still
window takes under 1 ms a frame and a hover 1 to 4 ms.

`UX_drop_box&(what&)` says where an open dropdown list is, for a form that is only as tall as its
controls: make it taller (`UX_size`) while the list is open. `UX_drop_close` closes it.

**Several forms on one screen:** a list can open over another form, which is drawn after it and
covers it (`z-index` orders a form's own elements, not forms). Draw the forms, then
`UX_put_drop x, y` for the form with the list (`x, y` = where the form is); and before handing
out the mouse, `UX_drop_hit%(mx, my)` tells whether it is on that list. The sandbox does both.

### Looking inside

| Routine | Does |
|---|---|
| `UX_box&(sel$, what&)` | Where an element is: 0 x, 1 y, 2 width, 3 height, 4 visible. |
| `UX_attr$(sel$, name$)`, `UX_text$(sel$)`, `UX_form_id$` | An attribute, the markup inside, the form's id. `sel$` is an id or a CSS selector. |
| `UX_html%(sel$, html$)`, `UX_html_text$(t$)` | What is inside an element, new: a list that changes while the form is open. Clicks, `status=` and classes work as in the form; fields with a `name=` belong in the form itself. It stays when the theme changes. `UX_html_text$` makes text safe for it. |
| `UX_tree$`, `UX_el_at&`, `UX_el_props$`, `UX_el_set%`, `UX_el_rml$` | Every element with its box and styles, and setting one live. |
| `UX-INSPECT.BI` / `.BM` | A ready inspector on top of those: `UXI_open form`, `UXI_tick` each frame. The sandbox uses it. |

## Answering for the program: the host

QB64 has no function pointers, so when a form needs something only the program knows, UX calls a
function with a fixed name. `UX-HOST-DEFAULT.BM` has all of them, good enough for most programs.
To change one, copy the file, edit it, and include the copy instead.

| Function | Asked for | The default |
|---|---|---|
| `UX_host_font&` | a CSS font | `QB64 8` / `14` / `16`, and `@font-face` files |
| `UX_host_glyph&` | one glyph of a font the program draws itself (a bitmap font that is no QB64 font), when `UX_host_font&` gave 0: UX builds the font from them, at whole-number scales of the glyph height | none (to answer only this one: write it and `$LET UX_HOST_GLYPH = 1` before the includes - `TEST/UX-GLYPHS.BAS`) |
| `UX_host_image&` | `<img src="scheme:NAME">` | none |
| `UX_host_var$` | `var(--NAME)` or `{NAME}` the form does not define, and each `--ux-*` of the look | `UX_let` |
| `UX_host_color~&` | a color name CSS does not have | `UX_let` |
| `UX_host_value$`, `UX_host_value_set` | `host-value="NAME"`: a control on one of the program's settings | `UX_let` |
| `UX_host_status` | `status="..."` under the mouse | kept in `UX_STATUS` |
| `UX_host_sound` | `sound="NAME"` on a click | plays that file |
| `UX_host_action` | an `action=` of your own (it is an event as well) | logged |
| `UX_host_pick_color$` | the swatch of a color field | the OS's color dialog |
| `UX_host_browse$` | the `...` button of a file field | the OS's file dialogs |
| `UX_host_keyname$` | the name of a key in a shortcut field | `CTRL+SHIFT+S` |
| `UX_host_ask$` | a slider's value, typed (`UX_ASK_RANGE` = its "min max"; a sum such as `16+4` counts) | the OS's input box |

With the default host, `UX_let` is all it takes to **theme every form** from the program, or to
bind controls to its settings:

```basic
UX_let "ux-accent", "#3cb371"                   ' before loading
UX_let "VOLUME", "8"                            ' <input type="range" host-value="VOLUME" ...>
...
v = VAL(UX_let_get$("VOLUME", found%))          ' always current
```

UX keeps the answers. After a change call `UX_host_forget ""` (variables and colors: forms loaded
from then on ask again; `UX_restyle` loads the open ones again) or `UX_host_refresh` (the current
form's `host-value=` controls). A program whose forms do not all look alike calls `UX_host_look n`
before it loads or updates one: the answers of each look are kept apart. A [theme](#themes) is a set of these `UX_let`s.

`--ux-accent` colors every control at once. One kind of control alone: `--ux-button-fg`,
`--ux-pressed` / `-fg`, `--ux-slider`, `--ux-check` / `-fg`, `--ux-field-fg`, `--ux-list-sel` / `-fg`
(each follows the general one until it is set).

A slider has a color for each of its parts, and each may be partly see-through (`rgba(200, 200, 200, 128)`)
or `transparent`, which leaves that part out: `--ux-slider` (the knob), `--ux-slider-hover`, `--ux-slider-track`,
`--ux-slider-outline`, `--ux-slider-fill`, `--ux-slider-tick` (its steps), `--ux-slider-mark` (the large tick at
its default), `--ux-slider-line` (down the knob's middle when it stands on the default).

## Shipping a program

The library is linked into the executable (about 8 MB). Only the forms are separate files. Ship
them beside the program, or put them **inside** it:

```basic
$EMBED:'./tool.html','tool'
IF UX_load_string%(_EMBEDDED$("tool")) = 0 THEN PRINT UX_LAST_ERROR: END
```

Files a form names (`<img src>`, `<link>`, `@font-face`) are looked for beside the form; from
`UX_load_string%`, in the current folder. The samples use `UX_HOME`, the UX folder on **your**
machine: handy here, wrong in a program you ship.

## Larger: the scale

One call makes every form larger, for a high-resolution screen or for eyes that like it big:

```basic
UX_set_scale 2      ' 1 = as written, 1.5, 2, 2.5 ... up to 8 (rounded to halves); 0 = from the screen
```

- **Everything grows together:** text, padding, borders, controls, pictures, windows, tooltips and
  your own CSS. A form says `width: 120px` and is 240 real pixels wide at 2x. The "CSS magic":
  every `px` a form gives is read as `dp`, a unit RmlUi multiplies by the scale. Write `px` as you
  always do; it works in a browser too.
- **It is laid out again, not stretched.** At 2x a form is exactly its 1x picture with each pixel
  doubled; at 1.5x the text wraps and the rows fit as they would in a browser zoomed to 150%.
- **Fonts stay sharp.** A font file (`@font-face`) is loaded at the larger size. QB64's built-in
  fonts come in one size each, so they are drawn larger as pixels: sharp at 2x, 3x, 4x; at 1.5x and
  2.5x some pixel rows are doubled - use a font file if that matters.
- **The program's numbers stay in real pixels:** `UX_size`, `UX_place`, `UX_box&`, mouse
  positions, `UX_menu x, y` and a canvas's picture. The form's own numbers (CSS, `<panel x= y=>`,
  `<browser thumb=>`) grow. Make the window larger as well - the [sandbox](UX-SANDBOX.BAS) does
  it in `set_scale`.
- **Any UX program, larger, without changing it:** `UX_SCALE=2 ./tool` (Windows:
  `set UX_SCALE=2`). A program that calls `UX_set_scale` itself decides instead; a program that
  makes its whole window larger by itself calls `UX_set_scale 1` so forms do not grow twice.
- Change it any time; forms take it on their next frame. Try it in the sandbox: SCALE, or
  Ctrl+= / Ctrl+- / Ctrl+0.

## Themes

A theme is a CSS file of the look's `--ux-*` variables. One call gives every form that look:

![The nine themes on the sandbox's ALL CONTROLS page](docs/themes.png)

*The nine themes on the sandbox's ALL CONTROLS page. Full size, each on another control:*
*[dark](docs/themes/dark.png) · [light](docs/themes/light.png) ·*
*[qb64pe](docs/themes/qb64pe.png) · [c64](docs/themes/c64.png) · [amber](docs/themes/amber.png) ·*
*[green](docs/themes/green.png) · [contrast](docs/themes/contrast.png) · [paper](docs/themes/paper.png) ·*
*[midnight](docs/themes/midnight.png).*

```basic
IF UX_theme%("light") = 0 THEN PRINT UX_LAST_ERROR   ' a name from THEMES/, a .css file, or CSS text
ok% = UX_theme%("")                                   ' the default (dark) look again
```

| Theme | |
|---|---|
| `dark` | The default: dark grey, an orange accent. |
| `light` | White fields on pale grey, a blue accent, softly rounded. |
| `qb64pe` | QB64-PE's IDE: light grey on deep blue, cyan and yellow highlights. |
| `c64` | The Commodore 64's start screen: light blue on blue. |
| `amber`, `green` | Monochrome monitors. |
| `contrast` | High contrast: white on black, a yellow accent, strong borders. |
| `paper` | Ink brown on cream, a rust accent. |
| `midnight` | Blue-grey night, a teal accent. |

- **Make one:** copy a file in [`THEMES/`](THEMES), change the colors, keep the name lowercase.
  `UX_themes$` lists what is there (the sandbox's THEME list comes from it). A theme names only the
  variables it changes; the others keep the default.
- **Open forms change at once.** They are loaded again (`UX_restyle`) with their values kept.
- **A form's own `:root { --ux-... }` still wins**, so a form that sets its colors keeps them.
- **The theme is the host's.** It goes through `UX_let` and the default `UX_host_var$`: a program
  with its own host answers `--ux-*` itself (and can ignore themes).
- **Any UX program, themed, without changing it:** `UX_THEME=light ./tool` (Windows:
  `set UX_THEME=light`). A program that calls `UX_theme%` itself decides instead.
- **In a browser:** `<link rel="stylesheet" href="THEMES/light.css">` after `ux.css`.

## Tips

- **Follow a slider with INPUT, do slow work on CHANGE.** INPUT comes for every step of a drag.
- **Draw behind the form first**, then `UX_frame`. The form is put on top each frame; it is only
  redrawn when something in it changed.
- **Keep the HTML in a file while you work on it**, with the sandbox open: save, F5, look.
  `$EMBED` it at the end.
- **A typo in a name reads as 0**, not as an error. [`ux-gen`](TOOLS/README.md) writes `CONST`s and
  a `TYPE` for a form's values, so the compiler catches it.
- **Check `UX_typing%`** before acting on a letter key, or typing a name fires your shortcuts.
- **Windows inside the form or around it?** `<dialog>` and `<panel>` live in the form and can be
  shown any time. `UX_run%` stops the program until it is answered, like a message box.
- **Pixel art** stays sharp: pictures scale without smoothing, and `<canvas pixelated>` uses whole
  steps.

## How it works

Underneath is [RmlUi](https://github.com/mikke89/RmlUi), a C++ library for game interfaces: layout,
CSS, text fields, scrolling. It is kept in `native/rmlui` and compiled by the build script. UX adds
what makes it plain HTML and BASIC:

1. **The converter** (`native/ux_convert.cpp`) turns an HTML page into RmlUi's own language: it
   forgives what HTML forgives, rewrites the elements RmlUi has no equivalent for (CSS written
   for them follows: `output { }` styles the `span.ux-output` an `<output>` becomes, `meter { }`
   the `progress.ux-meter`), replaces `var(--x)`, and translates BASIC expressions.
2. **The values** (`native/ux_model.cpp`) are one list of names that the controls, the `{ }`
   expressions and the program all read and write.
3. **The controls** RmlUi lacks - lists, trees, tables, the browser, menus, windows, the canvas -
   and all events are in `native/ux_events.cpp`.
4. **Drawing** (`native/ux_rml.cpp`) is a software rasterizer that writes straight into the form's
   QB64 image. Nothing touches OpenGL, so it cannot get in the way of the program's own. Each frame
   is recorded as a list of draw commands and compared with the last one; only the boxes where they
   differ are drawn again (a hover is a button, not the whole form), and none when nothing changed.
5. **Text** is drawn with QB64-PE's fonts. `UX.BM` prints each font into an image once and hands it
   over, so the built-in fonts and every `_LOADFONT` font work and no font library is linked.
6. **The default look** is a style sheet, `native/ux_sheet.cpp`.

| Path | Contents |
|---|---|
| `UX.BI`, `UX.BM` | The library |
| `UX-HOST-DEFAULT.BM` | The host functions for a program of its own |
| `UX-INSPECT.BI`, `UX-INSPECT.BM` | The inspector |
| `UX-GEN.BM` | Code generation, used by `ux-gen` |
| `UX-EXAMPLE.BAS`, `UX-SANDBOX.BAS` | The quick start; the sandbox |
| `SAMPLES/` | [Forms and programs](SAMPLES/README.md), `SAMPLES/CONTROLS` one per control |
| `TOOLS/` | [`ux-check` and `ux-gen`](TOOLS/README.md) |
| `BROWSER-KIT/` | `ux.css` and `ux.js`, for designing in a browser |
| `docs/` | The reference |
| `native/` | The C++ part and its build scripts |
| `TEST/` | The tests |

## Testing

```bash
TEST/run.sh              # every test, no display needed
TEST/run.sh UX-KEYS      # one
TEST/samples.sh          # builds every example and, on Linux with Xvfb, starts each one
```

| Test | Checks |
|---|---|
| `UX-CONTROLS` | Every page in `SAMPLES/CONTROLS` loads with nothing left out, has its program, and looks like its picture in `docs/controls`. |
| `UX-TEST` | The sample forms against stored conversions and pictures (`TEST/golden`), and scripted input. |
| `UX-API`, `UX-VALUES`, `UX-EVENTS`, `UX-KEYS`, `UX-WIDGETS`, `UX-WINDOWS`, `UX-HOST`, `UX-GLYPHS` | The routines, values, events, keyboard, controls, windows, host functions and host-drawn fonts. |
| `UX-CONVERT`, `UX-SOURCE`, `UX-CHECK`, `UX-CODEGEN`, `UX-INSPECT`, `UX-SMOKE` | The converter, forms in a source, the tools, the inspector. |
| `UX-SCALE`, `UX-STATES` | The scale; the mouse's events (`on-mouseover=` ..., `hover`), `on-change=` for every kind of control, and themes. |
| `UX-SLIDER` | Sliders: ticks, the large tick, the filled part, their default. |
| `UX-PICTURE` | A host picture that arrives after the layout, and boxes that scroll (`UX_scroll&`, `UX_reveal%`). |
| `UX-DIRTY` | Drawing only what changed: every frame of a long session equals drawing the whole form. |

After a change that is meant to alter the look, run the test program with `UX_TEST_UPDATE=1` to
store the new pictures, and look at them.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `File native/ux_link.bi not found` | Run `native/build.sh` (Windows: `native\build.bat`) once. |
| `LIBRARY not found in line 2 of ... ux_link.bi` | The folder was moved or copied: run the build script again. |
| `Illegal string-number conversion in ... UX.BM`, with `UX_HOST_FONT&` in it | Include `UX-HOST-DEFAULT.BM` (or your own copy) after `UX.BM`. |
| `UX_load%` returns 0 | Print `UX_LAST_ERROR`. Usually the path: it is relative to the current folder. |
| Part of the form is missing or looks wrong | `PRINT UX_report$`, or run `ux-check` on it. |
| A value is always 0 or empty | The `name=` is different, or the control has none. `PRINT UX_values$` lists them. |
| Text turns up in the wrong font | `UX_host_font&` got a family it does not know (and `UX_host_glyph&` had no glyphs for it). Use `"QB64 8"`, `"QB64 14"`, `"QB64 16"`, an `@font-face` file, or a font your host answers. |
| The program's own keys stopped working | `UX_frame` reads `_KEYHIT`. Use [your own input loop](#your-own-input-loop), or `_KEYDOWN`. |
| The dropdown list is cut off | It cannot leave the form's image: make the form taller. |
| It looks different in a browser | Link the browser kit. Fonts and text widths still differ a little. |

## Licenses

RmlUi 6.3 is MIT (`native/rmlui/LICENSE.txt`; its debugger and containers carry their own notices
beside them). `native/vendor.sh` fetched it from
[grymmjack/RmlUi](https://github.com/grymmjack/RmlUi), an unchanged copy of the 6.3 release.
`native/stb_image.h` is public domain / MIT.

(c) 2026 grymmjack — MIT License
