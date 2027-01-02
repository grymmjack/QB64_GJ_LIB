# Every UX control

What each control looks like, how to write it, what its value is and what it tells the program.
Each has a page and a small program in [`SAMPLES/CONTROLS`](../SAMPLES/CONTROLS), and all of them
can be tried live in [`UX-SANDBOX.BAS`](../README.md#try-every-control).

**Value** is what `UX_num#("NAME")` / `UX_get$("NAME")` give and `{NAME}` shows. **Events** come from
`UX_poll%` ([the kinds](../README.md#events-ux_event)). Any control can also have `disabled`,
`enable-if=`, `show-if=`, `title=`, `status=` and `random="off"`.

| Group | Controls |
|---|---|
| Text | [Text](#text) · [Picture](#picture) |
| Buttons | [Button](#button) · [Menu](#menu) |
| Choices | [Checkbox](#checkbox) · [Switch](#switch) · [Radio buttons](#radio-buttons) · [Segmented buttons](#segmented-buttons) · [Dropdown](#dropdown) · [List](#list) |
| Numbers | [Slider](#slider) · [Number box](#number-box) · [Progress bar](#progress-bar) · [Meter](#meter) |
| Typing | [Text field](#text-field) · [Text area](#text-area) |
| Pickers | [Color](#color) · [File and folder](#file-and-folder) · [Keyboard shortcut](#keyboard-shortcut) |
| Data | [Tree](#tree) · [Table](#table) |
| Pictures | [Canvas](#canvas) · [Browser](#browser) |
| Groups | [Group box](#group-box) · [Folding section](#folding-section) · [Tabs](#tabs) · [Scroll box](#scroll-box) |
| Windows | [Floating panel](#floating-panel) · [Dialog](#dialog) · [Tooltip and status](#tooltip-and-status) |
| Mouse | [Mouse over, pressed, focused](#mouse-over-pressed-focused) |
| Logic | [Logic](#logic) · [The program's settings](#the-programs-settings) |

## Text controls

### Text

Headings, paragraphs, inline styles, lists, quotes, code and links. `{NAME}` in any text shows a value and follows it.

![Text](controls/text.png)

```html
<p>HELLO, <b>{WHO}</b>! ({LEN(WHO)} LETTERS)</p>
<ul><li>ONE</li><li>TWO</li></ul>
<a href="https://qb64phoenix.com">A LINK</a>
```

- **Value:** none.
- **Events:** A link is ACTION: `open` and its address. The program opens it.
- Bold is drawn for the built-in fonts; italic needs an italic `@font-face` file.

[text.html](../SAMPLES/CONTROLS/text.html) · [TEXT.BAS](../SAMPLES/CONTROLS/TEXT.BAS)

### Picture

A file beside the form (PNG, JPG, BMP, GIF, TGA), or one of the program's (`scheme:NAME`, see `UX_host_image&`). Scaled pictures keep sharp pixels.

![Picture](controls/image.png)

```html
<img src="hero.png" width="64" height="64">
```

- **Value:** none.
- **Events:** none.
- For a picture that changes, use a [canvas](#canvas).
- Put it in a `<button>` to make it clickable.

[image.html](../SAMPLES/CONTROLS/image.html) · [IMAGE.BAS](../SAMPLES/CONTROLS/IMAGE.BAS)

## Buttons

### Button

Sends a CLICK, or does something by itself with `action=` or `on-click=`.

![Button](controls/button.png)

```html
<button name="SAVE">SAVE</button>
<button class="primary" action="submit">OK</button>
<button toggle name="PINNED" checked>PINNED</button>
<button on-click="N = N + 1">ADD ONE</button>
```

- **Value:** none; a `toggle` button is TRUE (-1) while it is down.
- **Events:** CLICK (target: its name). `action="submit" / "cancel" / "reset"`: SUBMIT, CANCEL, RESET. Any other `action=`: ACTION. A toggle: CHANGE.
- `class="primary"` and `class="danger"` color it. `sound="click.ogg"` plays a file.
- Space and Enter press the focused one.

[button.html](../SAMPLES/CONTROLS/button.html) · [BUTTON.BAS](../SAMPLES/CONTROLS/BUTTON.BAS)

### Menu

A popup menu, hidden until something opens it: `menu="ID"` on a click, `contextmenu="ID"` on a right-click, `UX_menu` from the program. A `<menu label>` inside is a submenu, `<hr>` a line.

![Menu](controls/menu.png)

```html
<button menu="FILEMENU">FILE</button>
<menu id="FILEMENU">
  <li name="OPENFILE" shortcut="CTRL+O">OPEN...</li>
  <li type="checkbox" name="RULERS" checked>RULERS</li>
  <li type="radio" name="ZOOMTO" value="2">2X</li>
</menu>
```

- **Value:** `checkbox` and `radio` items are values.
- **Events:** CLICK (target: the item), or ACTION with `action=`. A checkbox / radio item: CHANGE.
- `shortcut=` is only shown. The program reads the key itself.
- `disabled` greys an item out.

[menu.html](../SAMPLES/CONTROLS/menu.html) · [MENU.BAS](../SAMPLES/CONTROLS/MENU.BAS)

## Choices

### Checkbox

Yes or no. Inside a `<label>`, the text can be clicked too.

![Checkbox](controls/checkbox.png)

```html
<label><input type="checkbox" name="SNAP" checked> SNAP TO GRID</label>
```

- **Value:** TRUE (-1) or 0.
- **Events:** CHANGE.
- `enable-if="SNAP"` or `show-if="SNAP"` on other elements makes them follow it.

[checkbox.html](../SAMPLES/CONTROLS/checkbox.html) · [CHECKBOX.BAS](../SAMPLES/CONTROLS/CHECKBOX.BAS)

### Switch

A checkbox drawn as a switch.

![Switch](controls/switch.png)

```html
<input type="checkbox" switch name="AUTOSAVE" checked>
```

- **Value:** TRUE (-1) or 0.
- **Events:** CHANGE.

[switch.html](../SAMPLES/CONTROLS/switch.html) · [SWITCH.BAS](../SAMPLES/CONTROLS/SWITCH.BAS)

### Radio buttons

One of a few, all in sight. The ones with the same `name=` belong together.

![Radio buttons](controls/radio.png)

```html
<label><input type="radio" name="SIZE" value="S"> S</label>
<label><input type="radio" name="SIZE" value="M" checked> M</label>
```

- **Value:** the chosen one's `value=`.
- **Events:** CHANGE.
- `<div role="radiogroup">` puts them in a row.

[radio.html](../SAMPLES/CONTROLS/radio.html) · [RADIO.BAS](../SAMPLES/CONTROLS/RADIO.BAS)

### Segmented buttons

One of a few, as joined buttons.

![Segmented buttons](controls/segmented.png)

```html
<div role="segmented" name="ALIGN">
  <button value="LEFT">LEFT</button>
  <button value="CENTER" checked>CENTER</button>
</div>
```

- **Value:** the pressed one's `value=`.
- **Events:** CHANGE.
- Without `checked` the first one is pressed.

[segmented.html](../SAMPLES/CONTROLS/segmented.html) · [SEGMENTED.BAS](../SAMPLES/CONTROLS/SEGMENTED.BAS)

### Dropdown

One of many, folded away.

![Dropdown](controls/dropdown.png)

```html
<select name="MODE">
  <option value="320x200">320 X 200 (VGA)</option>
  <option value="640x480" selected>640 X 480</option>
</select>
```

- **Value:** the option's `value=`, else its text.
- **Events:** CHANGE.
- `<optgroup label="CHIPS">` puts a heading over some.
- `UX_choices$("MODE")` lists the choices.
- The open list stays inside the form: a very short form cuts it off.

[dropdown.html](../SAMPLES/CONTROLS/dropdown.html) · [DROPDOWN.BAS](../SAMPLES/CONTROLS/DROPDOWN.BAS)

### List

One of many in a box that scrolls: `size=` is how many rows show. With `multiple`, several.

![List](controls/list.png)

```html
<select name="TAGS" multiple size="6">
  <option selected>SPRITE</option>
  <option>TILE</option>
</select>
```

- **Value:** the chosen one's `value=`; several joined by `|`, in the list's order.
- **Events:** CHANGE for each choice.
- Arrows, Home, End, PgUp and PgDn work while it has the keyboard. Ctrl+click adds one, Shift+click takes all between.

[list.html](../SAMPLES/CONTROLS/list.html) · [LIST.BAS](../SAMPLES/CONTROLS/LIST.BAS)

## Numbers

### Slider

A number by sliding.

![Slider](controls/slider.png)

```html
<input type="range" name="SPEED" min="1" max="100" step="1" value="40"> {SPEED}
```

- **Value:** the number, on its step.
- **Events:** INPUT while it moves, CHANGE when it is let go.
- `orient="vertical"` with a CSS width and height stands it up. The top is `min`.
- `max="{FRAMES}"`: its end follows another value.
- The arrow keys move it. With `UX_value_keys` the wheel does too, and a double-click or a middle-click puts its default back.
- **Its default:** `default="0"`, or its first value when there is none. It has a large tick, and the knob has a line down
  its middle while it stands there. From -100 to 100 with `default="0"`, the middle is the default.
- **Ticks:** one a step, when the steps are far enough apart to see. `ticks="10"` = one every 10 (steps stay as they are),
  `ticks="none"` = none. `mark="none"` leaves the large one out, for a place in a film or a list.
- **Filled part:** from the left to the knob. When it goes from below 0 to above 0: from the default
  to the knob. `fill="left"`, `fill="default"`, `fill="none"` say which.
- Its colors: `--ux-slider-...` in the [README](../README.md#themes).

[slider.html](../SAMPLES/CONTROLS/slider.html) · [SLIDER.BAS](../SAMPLES/CONTROLS/SLIDER.BAS)

### Number box

A number by typing or stepping.

![Number box](controls/spinner.png)

```html
<input type="number" name="COPIES" min="1" max="99" step="1" value="7">
```

- **Value:** the number, kept inside `min` and `max`. It types like any text field and is checked when you leave it (Tab, Enter, a click elsewhere): out of range is put in range, and a field left empty gets its value back. Until then, half a number (`""`, `-`, `1.`) leaves the value alone. A slider bound to the same name waits too.
- **Events:** INPUT while typing, CHANGE when it is done or stepped.
- Hold an arrow to keep going; Shift makes ten steps. Up and Down work in the field.

[spinner.html](../SAMPLES/CONTROLS/spinner.html) · [SPINNER.BAS](../SAMPLES/CONTROLS/SPINNER.BAS)

### Progress bar

How far along something is. It shows a number and never changes it.

![Progress bar](controls/progress.png)

```html
<progress value="{DONE}" max="100"></progress>
<input type="hidden" name="DONE" value="0">
```

- **Value:** none: give it `{NAME}` and set that with `UX_setn`.
- **Events:** none.
- Do a little of the work each frame, so the window stays alive (see `PROGRESS.BAS`).

[progress.html](../SAMPLES/CONTROLS/progress.html) · [PROGRESS.BAS](../SAMPLES/CONTROLS/PROGRESS.BAS)

### Meter

How good a measure is: green where the `optimum` is, amber next to it, red beyond.

![Meter](controls/meter.png)

```html
<meter min="0" max="100" low="20" high="50" optimum="100" value="{BATTERY}"></meter>
```

- **Value:** none: give it `{NAME}`.
- **Events:** none.
- `optimum` below `low` means less is better, as for a full disk.

[meter.html](../SAMPLES/CONTROLS/meter.html) · [METER.BAS](../SAMPLES/CONTROLS/METER.BAS)

## Typing

### Text field

One line of text. `type="password"` hides it.

![Text field](controls/textfield.png)

```html
<input type="text" name="TITLE" placeholder="UNTITLED" maxlength="40">
```

- **Value:** the text.
- **Events:** INPUT for each key, CHANGE at Enter or when it loses the keyboard.
- Selecting, Ctrl+C, Ctrl+X and Ctrl+V work.
- To check what was typed, show a message: `show-if="LEN(TITLE) = 0"`.
- `value-if="EXPRESSION"` makes a field that only shows something.

[textfield.html](../SAMPLES/CONTROLS/textfield.html) · [TEXTFIELD.BAS](../SAMPLES/CONTROLS/TEXTFIELD.BAS)

### Text area

Several lines of text.

![Text area](controls/textarea.png)

```html
<textarea name="NOTES" style="width: 100%; height: 120px">FIRST LINE</textarea>
```

- **Value:** the text, CHR$(10) between lines.
- **Events:** INPUT for each key, CHANGE when it loses the keyboard.

[textarea.html](../SAMPLES/CONTROLS/textarea.html) · [TEXTAREA.BAS](../SAMPLES/CONTROLS/TEXTAREA.BAS)

## Pickers

### Color

A swatch and its `#RRGGBB`. A click on the swatch opens the OS's color dialog, or the program's own (`UX_host_pick_color$`).

![Color](controls/color.png)

```html
<input type="color" name="INK" value="#33cc66">
```

- **Value:** `"#RRGGBB"`; `UX_color~&` makes it a QB64 color.
- **Events:** CHANGE.
- `style="background-color: {INK}"` on any element follows it.

[color.html](../SAMPLES/CONTROLS/color.html) · [COLOR.BAS](../SAMPLES/CONTROLS/COLOR.BAS)

### File and folder

A path and a `...` button, which opens the OS's dialog, or the program's own (`UX_host_browse$`).

![File and folder](controls/file.png)

```html
<input type="file" name="PICTURE" accept=".png,.jpg">
<input type="file" save name="EXPORTTO" accept=".png">
<input type="folder" name="SPRITEDIR">
```

- **Value:** the path.
- **Events:** CHANGE.
- A path can be typed, so check `_FILEEXISTS`.
- To list files inside the form, see [Browser](#browser).

[file.html](../SAMPLES/CONTROLS/file.html) · [FILE.BAS](../SAMPLES/CONTROLS/FILE.BAS)

### Keyboard shortcut

Click it, then press a key: that is its value.

![Keyboard shortcut](controls/key.png)

```html
<input type="key" name="KEYSAVE" value="CTRL+S">
```

- **Value:** `"CTRL+SHIFT+S"`, `"F5"`, `"PGUP"` ...
- **Events:** CHANGE.
- Esc leaves it as it was, Backspace clears it.
- `UX_host_keyname$` can rename a key, or refuse one.

[key.html](../SAMPLES/CONTROLS/key.html) · [KEY.BAS](../SAMPLES/CONTROLS/KEY.BAS)

## Data

### Tree

Things in things.

![Tree](controls/tree.png)

```html
<tree name="ASSET" style="height: 200px">
  <node label="SPRITES" open>
    <node value="hero/run">RUN</node>
    <node selected>SLIME</node>
  </node>
</tree>
```

- **Value:** the chosen node's `value=`, else its label.
- **Events:** CHANGE for each choice. A double-click is CLICK as well.
- Setting its value from the program opens the branches above it.
- Left and Right close and open a branch.

[tree.html](../SAMPLES/CONTROLS/tree.html) · [TREE.BAS](../SAMPLES/CONTROLS/TREE.BAS)

### Table

Rows and columns. `name=` makes the rows choosable, `sortable` sorts by a click on a heading, `resizable` lets a heading's right edge be dragged.

![Table](controls/table.png)

```html
<table name="LAYER" sortable resizable>
  <thead><tr><th>LAYER</th><th>OPACITY</th></tr></thead>
  <tbody><tr selected><td>SKY</td><td>100</td></tr></tbody>
</table>

<table name="SQUARE" data-rows="SQUAREROWS">
  <thead><tr><th>N</th><th>N * N</th></tr></thead>
</table>
```

- **Value:** the chosen row's `value=`, else its first cell.
- **Events:** CHANGE for each choice. A double-click is CLICK as well.
- `data-rows="NAME"`: the rows are the value NAME, set by the program: CHR$(9) between cells, CHR$(10) after each row.
- In a `<div>` with a height and `overflow-y: auto` it scrolls.

[table.html](../SAMPLES/CONTROLS/table.html) · [TABLE.BAS](../SAMPLES/CONTROLS/TABLE.BAS)

## Pictures

### Canvas

The program's own picture inside the form. `UX_canvas "NAME", img&` shows a copy of a QB64 image.

![Canvas](controls/canvas.png)

```html
<canvas name="VIEW" width="440" height="200" zoom pixelated></canvas>
```

- **Value:** none.
- **Events:** CANVAS: `.value` is DOWN, DRAG, UP, MOVE or LEAVE, `.x` and `.y` the picture's own pixels, `.button` 1, 2 or 3.
- `zoom`: the wheel zooms where the mouse is, the middle button pans, a middle-click fits it again.
- `pixelated`: whole steps from 1:1 up.
- Call `UX_canvas` again after drawing into the image.

[canvas.html](../SAMPLES/CONTROLS/canvas.html) · [CANVAS.BAS](../SAMPLES/CONTROLS/CANVAS.BAS)

### Browser

A file browser inside the form.

![Browser](controls/browser.png)

```html
<browser name="FILES" path="." places accept=".png,.gif" view="thumbs"></browser>
```

- **Value:** the chosen path; several joined by `|` with `multiple`.
- **Events:** CHANGE for each choice. CLICK (value: the path) for a double-click on a file, OPEN for going into a folder.
- `view="list / details / thumbs"`, `sort="name / date / size / type"`. `UX_browser` changes them, the folder and the filter.
- `places` lists home, the drives and what `UX_browser_place` adds.
- Paths come back with `/`, on Windows too: `C:/ART/FRAME2.PNG`. QB64-PE opens them as they are.

[browser.html](../SAMPLES/CONTROLS/browser.html) · [BROWSER.BAS](../SAMPLES/CONTROLS/BROWSER.BAS)

## Groups

### Group box

A box around what belongs together.

![Group box](controls/fieldset.png)

```html
<fieldset enable-if="USEGRID"><legend>GRID</legend>
  ...
</fieldset>
```

- **Value:** none.
- **Events:** none.
- `disabled` or `enable-if=` on it reaches every control inside.

[fieldset.html](../SAMPLES/CONTROLS/fieldset.html) · [FIELDSET.BAS](../SAMPLES/CONTROLS/FIELDSET.BAS)

### Folding section

A part that folds away.

![Folding section](controls/details.png)

```html
<details open><summary>MOTION</summary>
  ...
</details>
```

- **Value:** none.
- **Events:** none.
- The controls inside keep their values while it is folded.

[details.html](../SAMPLES/CONTROLS/details.html) · [DETAILS.BAS](../SAMPLES/CONTROLS/DETAILS.BAS)

### Tabs

Pages in one place.

![Tabs](controls/tabs.png)

```html
<tabs name="PAGE">
  <tab label="GENERAL"> ... </tab>
  <tab label="SOUND"> ... </tab>
</tabs>
```

- **Value:** the shown tab's `value=`, else its label.
- **Events:** CHANGE.
- `UX_set "PAGE", "SOUND"` switches it.
- Controls on hidden tabs keep their values.

[tabs.html](../SAMPLES/CONTROLS/tabs.html) · [TABS.BAS](../SAMPLES/CONTROLS/TABS.BAS)

### Scroll box

Any box that is smaller than what is in it.

![Scroll box](controls/scroll.png)

```html
<div style="height: 100px; overflow-y: auto"> ... </div>
```

- **Value:** none.
- **Events:** none.
- A form taller than its window scrolls by itself.

[scroll.html](../SAMPLES/CONTROLS/scroll.html) · [SCROLL.BAS](../SAMPLES/CONTROLS/SCROLL.BAS)

## Windows

### Floating panel

A window inside the form: drag its bar, size it at the edges, double-click the bar to fold it.

![Floating panel](controls/panel.png)

```html
<panel id="TOOLWIN" title="TOOLS" x="40" y="90" width="200" height="180"> ... </panel>
```

- **Value:** none.
- **Events:** CLOSE (target: its id) when the user closes it.
- `closed` starts it hidden. `UX_window_open` and `UX_window_close` show and hide it.
- `closable="off"`, `resizable="off"`, `movable="off"`.

[panel.html](../SAMPLES/CONTROLS/panel.html) · [PANEL.BAS](../SAMPLES/CONTROLS/PANEL.BAS)

### Dialog

A window that asks something. `modal` stops the form behind it.

![Dialog](controls/dialog.png)

```html
<dialog id="RENAMEBOX" title="RENAME LAYER" modal width="260">
  <input type="text" name="LAYERNAME" value="SKY">
  <button action="cancel" name="NO">CANCEL</button>
  <button action="submit" name="YES">OK</button>
</dialog>
```

- **Value:** none.
- **Events:** SUBMIT or CANCEL, then CLOSE (target: its id, value: the button).
- Open it with `UX_window_open "RENAMEBOX"`. Esc is CANCEL.
- A dialog in a file of its own, over the whole program: `UX_run%`.

[dialog.html](../SAMPLES/CONTROLS/dialog.html) · [DIALOG.BAS](../SAMPLES/CONTROLS/DIALOG.BAS)

### Tooltip and status

Help on any element.

![Tooltip and status](controls/tooltip.png)

```html
<button title="SAVES THE PICTURE&#10;CTRL+S">SAVE</button>
<button status="DRAWS FREEHAND">BRUSH</button>
```

- **Value:** none.
- **Events:** none.
- `title=` is a bubble after half a second. `&#10;` starts a new line.
- `status=` is for the program's status line: with the default host it is in `UX_STATUS`.

[tooltip.html](../SAMPLES/CONTROLS/tooltip.html) · [TOOLTIP.BAS](../SAMPLES/CONTROLS/TOOLTIP.BAS)

## Mouse

### Mouse over, pressed, focused

How a form answers the mouse, three ways: its look (CSS), its own values (statements), the program
(events).

![Mouse over, pressed, focused](controls/states.png)

```html
<style> .card:hover { background-color: var(--ux-accent); } .card:active { ... } .card:focus { ... } </style>
<div on-mouseover="OVER = 'IN': ENTERS = ENTERS + 1" on-mouseout="OVER = 'OUT'">MOVE THE MOUSE IN AND OUT</div>
<div on-mousedown="PRESS = 'DOWN'" on-mouseup="PRESS = 'UP'" on-dblclick="DOUBLES = DOUBLES + 1">CLICK</div>
<input type="text" name="WHO" on-focus="TYPING = 'YES'" on-blur="TYPING = 'NO'">
<button name="NEWFILE" hover>NEW</button>
```

- **Value:** what the statements set (`OVER`, `ENTERS`, ...: hidden inputs here).
- **Events:** `hover` gives HOVER with `ENTER` / `LEAVE`, `.target` the element's name. The
  statements send none: what they set comes by `UX_changed$`.
- `on-mouseover=` `on-mouseout=` `on-mousedown=` `on-mouseup=` `on-click=` `on-dblclick=`
  `on-focus=` `on-blur=` `on-change=` all take BASIC assignments, `:` between them.
- `on-change=` reads the new value: `<input type="range" name="A" on-change="B = A">`. It runs at
  every step (a slider dragged, each letter typed), and once more when a number typed out of range
  is put back. Not for toggle buttons, segmented buttons and tabs: `UX_changed$` tells of those.
- CSS `transition` fades a `:hover` color; `enable-if=` greys a button out until it is true.

[states.html](../SAMPLES/CONTROLS/states.html) · [STATES.BAS](../SAMPLES/CONTROLS/STATES.BAS)

## Logic controls

### Logic

What needs no program: expressions in text, attributes and styles, `show-if=`, `enable-if=`, `on-click=`.

![Logic](controls/logic.png)

```html
<div show-if="SHAPE = 'CIRCLE'"> ... </div>
<p>AREA: {IIF(SHAPE = "RECT", W * H, INT(3.14159 * R * R))}</p>
<div style="width: {MANY * 40}px"></div>
<button on-click="MANY = MIN(MANY + 1, 10)">MORE</button>
```

- **Value:** the names it uses.
- **Events:** from the controls only. What `on-click=` sets comes by `UX_changed$`, not as an event.
- [The operators and functions](SUPPORT.md#6-expressions).

[logic.html](../SAMPLES/CONTROLS/logic.html) · [LOGIC.BAS](../SAMPLES/CONTROLS/LOGIC.BAS)

### The program's settings

A control on a setting of the program's, read and written as it changes, with no `UX_get$` or `UX_set`.

![The program's settings](controls/hostvalue.png)

```html
<input type="range" host-value="VOLUME" min="0" max="10">
<p style="background-color: var(--brand, #336699)"> ... </p>
```

- **Value:** the setting: `UX_let` / `UX_let_get$`, or `UX_host_value$` / `UX_host_value_set`.
- **Events:** CHANGE, INPUT.
- `var(--NAME)` takes a color from the program. The part after the comma is used when it has none.

[hostvalue.html](../SAMPLES/CONTROLS/hostvalue.html) · [HOSTVALUE.BAS](../SAMPLES/CONTROLS/HOSTVALUE.BAS)
