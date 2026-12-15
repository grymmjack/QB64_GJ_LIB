# UX support table

What a form may use, and how UX handles each piece. Checked against **RmlUi 6.3**'s own
lists (`StyleSheetSpecification.cpp`, the element instancers, `DataViewDefault.cpp`) on
2026-12-14. The converter (`UX-CONVERT`) and `ux-check` are built from this table:
anything not listed is reported by `ux-check`.

| Mark | Meaning |
|------|---------|
| **NATIVE** | RmlUi does it as written; UX passes it through |
| **CONVERTED** | UX rewrites it into what RmlUi has when the form loads (the source stays standard HTML / CSS) |
| **UX** | UX implements it (a template, a custom element, drawing, or the BASIC side) |
| **HOST** | the program's host functions answer it (section 2.2 of the plan) |
| **LATER** | planned, not in the first release (milestone named) |
| **NO** | not supported; `ux-check` says what to use instead |

---

## 1. Document

| Feature | Mark | Notes |
|---------|------|-------|
| `<!DOCTYPE html>`, `<html>`, `<head>`, `<meta>`, `<title>` | CONVERTED | the head is read for `<title>`, `<style>` and `<link rel=stylesheet>`; the rest dropped |
| `<body>` | CONVERTED | becomes RmlUi's `<body>` (its root) |
| `<form>` | CONVERTED | the form's root box; `id` = the preset key, `title` = the window / panel title |
| `<style>` | NATIVE | RCSS; CSS features below |
| `<link rel="stylesheet" href>` | CONVERTED | loaded relative to the form; `ux.css` (the browser kit) is skipped - UX has its own sheet |
| `<script>` | NO | ignored; `ux.js` is skipped silently, any other script is reported (use `show-if`, `{expr}`, `action`) |
| Forgiving HTML5 syntax | CONVERTED | unquoted attributes, boolean attributes (`checked`), optional end tags (`<option>`, `<li>`, `<p>`, `<tr>`, `<td>`), void tags without `/` - written out as strict RML |
| Entities | CONVERTED | `&amp; &lt; &gt; &quot; &apos; &nbsp; &#10; &#xNN;` and the common named ones |
| Comments | NATIVE | |
| Loose text in a flex box | CONVERTED | RmlUi drops a bare text run inside a flex row; UX wraps it in a `<span>` |

## 2. Elements

### 2.1 Text and structure

| Element | Mark | Notes |
|---------|------|-------|
| `<div>`, `<section>`, `<header>`, `<footer>`, `<nav>`, `<main>`, `<aside>`, `<article>` | NATIVE + UX sheet | RmlUi has no default sheet: UX's sheet makes them `display:block` |
| `<span>`, `<b>`, `<strong>`, `<i>`, `<em>`, `<u>`, `<s>`, `<small>`, `<code>`, `<kbd>`, `<sub>`, `<sup>` | NATIVE + UX sheet | inline, styled by the sheet (bold / italic need a bold / italic face, see fonts) |
| `<p>`, `<h1>`-`<h4>`, `<pre>`, `<blockquote>` | NATIVE + UX sheet | block + margins + sizes from the sheet |
| `<br>` | NATIVE | |
| `<hr>` | NATIVE + UX sheet | a 1 px rule (also the separator in menus) |
| `<label>` | NATIVE | `for` focuses / toggles the input (RmlUi does this) |
| `<ul>`, `<ol>`, `<li>` | NATIVE + UX sheet | no list markers in RmlUi: the sheet draws `•` / numbers are LATER |
| `<a href>` | UX | an `action` / link: `href` goes to `UX_host_action "open", href` |
| `<output>` | CONVERTED | its `{expr}` text becomes `{{ }}` |
| `<img>` | NATIVE / HOST | `src`: a file path (PNG etc. through the texture loader), `ux-canvas:NAME` (a `<canvas>`'s picture), any other `scheme:NAME` -> `UX_host_image&` |
| `<table>`, `<tr>`, `<td>`, `<th>`, `<thead>`, `<tbody>`, `<col>` | NATIVE (layout) | RmlUi lays tables out (`thead` / `tbody` / `tfoot` are row groups in the UX sheet) |
| `<table name>` (TABLE) | UX | `table.ux-table`: its rows (`tr.ux-row`, `data-key` = the row's `value=`, else its first cell) are chosen by a click or Up / Down / Home / End / PgUp / PgDn (the table takes the keys); its value is the chosen row's key (`selected` on a `<tr>` = at first), each choice one CHANGE; a double-click on a row = CLICK (target the table, value the key). `sortable`: a click on a header sorts the rows by that column (numbers as numbers; again = descending; `th.ux-asc` / `.ux-desc`). `resizable`: a header's right edge drags that column's width (the table grows). `data-rows="NAME"`: the body comes from value NAME - rows by LF, cells by TAB - and follows it |

### 2.2 Controls

| Element | Mark | Notes |
|---------|------|-------|
| `<input type="text">`, `password` | NATIVE | text editing, selection, clipboard, `maxlength`, `size`, `readonly` |
| `<input type="search">`, `email`, `url`, `tel` | CONVERTED | -> `text` |
| `<input type="checkbox">` | NATIVE | |
| `<input type="radio">` | NATIVE | grouped by `name` |
| `<input type="range">` | NATIVE | `min`, `max`, `step`, `orientation`; parts slidertrack / sliderbar / sliderarrowdec / sliderarrowinc. `orient="vertical"` CONVERTED to `orientation` |
| `<input type="submit">`, `button` | NATIVE | |
| `<button>` | NATIVE + UX | RmlUi treats `<button>` as a plain element: UX gives it the button role (click, Enter / Space when focused, `type`) |
| `<textarea>` | NATIVE | `rows`, `cols`, `wrap`, `maxlength`, `readonly` |
| `<select>`, `<option>` | NATIVE | the dropdown list floats over the form (seen in the spike); `<optgroup label>` CONVERTED to a disabled header option (dim, bold; the value never lands on it - first real option chosen, the wheel steps past) |
| `<select size="N">` (N > 1), `multiple` (LIST) | UX | RmlUi's select is a dropdown only: `div.ux-list` (N rows high, scrolls) of `div.ux-opt` rows (`data-opt` = the value, `.ux-sel` chosen, `disabled`), `<optgroup label>` a header row. The value: the chosen option's, with `multiple` the chosen ones joined by `\|` in the list's order (`""` = none). A click chooses (Ctrl+click one more / less, Shift+click a range); with the keyboard Up / Down / Home / End / PgUp / PgDn (Shift: a range; Ctrl: the cursor only, Ctrl+Space toggles); a program set shows. Each choice is one CHANGE |
| `<progress>` | NATIVE | `value`, `max`, `direction` |
| `<meter>` | CONVERTED | -> `<progress class="ux-meter">`: value less `min` of `max` less `min`; a class for how good the value's region is (below `low`, `low`..`high`, above `high`): the region with `optimum` in it `ux-good` (green), the next `ux-fair` (amber), the far one `ux-poor` (red); `value="{expr}"` follows the values |
| `<input type="number">` (SPINNER) | UX | `<span class="ux-number ux-spin">` around the field (`input.ux-number-field`) and ▲ / ▼ buttons (`.ux-spin-up` / `.ux-spin-down`): a press steps once, held it repeats; Up / Down on the field; Shift = ten steps; on the step from `min`, kept in `min` / `max`; a typed value past min / max is clamped when it commits (Enter / blur). The wheel steps it with the value keys on. Size the whole spinner with `.ux-number` rules; the buttons send no CLICK |
| `<input type="color">` (COLOR) | UX + HOST | `<span class="ux-color">` around a swatch button (`.ux-swatch`, showing the field's colour; one it cannot read leaves it as it was) and the `#RRGGBB` field (`input.ux-color-field`); a click on the swatch is the host's picker (`UX_host_pick_color$`; the default: an input box for the hex), its answer one CHANGE. Size the whole thing with `.ux-color` rules |
| `<input type="file">` (FILE), `type="folder"` / `webkitdirectory` / `directory` / `folder` (FOLDER), `save` (a save dialog) | UX + HOST | `<span class="ux-file">` around the path field (`input.ux-file-field`, `data-browse` = OPEN / SAVE / FOLDER) and a browse button (`.ux-browse`, "..."); a click on it is the host's dialog (`UX_host_browse$` with the kind and `accept=` as patterns - `.png, image/jpeg` -> `*.png\|*.jpeg`; the default: the OS's dialogs), its answer one CHANGE. Size the whole thing with `.ux-file` rules |
| `<input type="key">` (KEYBIND) | UX + HOST | `input.ux-key-field`: a click gives it the keyboard (PRESS A KEY... where the value was); the next key with its modifiers is its value, named by the host (`UX_host_keyname$(code, mods, name$)`; the default: UX's `CTRL+SHIFT+S` / `F5` / `PGUP` ...) - one CHANGE. Esc leaves it, Backspace / Delete clear it, Tab moves on (Ctrl+Tab is a key). `'$UX:INPUT NAME KEY "CTRL+Z"` |
| `<input type="checkbox" switch>` | UX | a checkbox drawn by the sheet as a track + knob |
| `<input type="hidden">` | UX | a value in the store, nothing drawn |
| `<datalist>` | LATER | slider ticks / input suggestions (M3) |

### 2.3 Containers

| Element | Mark | Notes |
|---------|------|-------|
| `<details>` + `<summary>` | CONVERTED | RmlUi has no `<details>`: a header row with a twisty + a body bound to an open value (`data-if`); `open` is a value kept with the form; `name` = accordion group (UX) |
| `<fieldset>` + `<legend>` | NATIVE + UX sheet | a bordered box with the legend on top (the legend does not cut the border line - drawn as a header); `disabled` on it disables the inputs inside (UX) |
| `<tabs>` + `<tab label>` | CONVERTED | -> RmlUi's `<tabset><tab>..</tab><panel>..</panel></tabset>`; the active tab is a value |
| `role="segmented"`, `role="radiogroup"` | UX | button groups; arrows move inside a radio group |
| `<panel>` | UX | a floating window (`div.ux-window ux-panel`): a title bar (`title`; drag it, kept in the form; a double-click folds it), a close button (`closable="off"`: none), its edges size it (`resizable="off"`: not), a press raises it; `x` `y` (else centred) `width` `height`; shown unless `closed`. `dock` is kept (`data-dock`) for a host that docks. `UX_window_open` / `_close` / `_shown%`; the user closing it is a CLOSE (target its id) |
| `<dialog>` | UX | a window as `<panel>`, shown when `open`; `modal`: a backdrop (`div.ux-backdrop`) stops the form behind it and Esc closes the one on top; resizable only with `resizable`. A submit / cancel / close button in it sends that event, then the dialog closes (CLOSE, value the button). `UX_run%` puts its whole form in such a window |
| `<menu id>` + `<li>` / `<menuitem>` | UX | a popup menu (`div.ux-menu`, hidden; on top while open): items (`div.ux-item`) - `action=` = ACTION, else CLICK with `name=` / `id`; `disabled`; `shortcut="CTRL+S"` (shown at the right); `type=checkbox name=` / `type=radio name= value=` are values (as toggle buttons: the click flips the value, `uxr_value_changed`), `checked` = on (`.ux-on`: a check mark / dot); `<hr>` a separator; a `<menu label>` inside = a submenu (on hover). An item closes it, so do a press outside and Esc; it is kept in the form. A program opens one with `UX_menu name$, x, y` |
| `<tree name>` + `<node>` (TREE) | UX | `div.ux-tree` (scrolls) of `div.ux-node` (nested): `<node label= value= open selected>` - the label may be the node's own text. A row shows a twisty when it has children: a click on it, a double-click, Right / Left or Space / Enter open and close it; a click or Up / Down / Home / End / PgUp / PgDn choose a node (Right on an open one: its first child, Left on a closed one: its parent). The value: the chosen node's `value=`, else its label - each choice one CHANGE; a program set chooses it and opens its parents; a double-click is also CLICK (target the tree, value the key) |
| `<canvas>` | UX | `name=`: the program's picture (`UX_canvas`), fitted (`pixelated`: whole pixels), `zoom`: the wheel / middle-button pan; the mouse = CANVAS events in picture px (DOWN / DRAG / UP / MOVE / LEAVE). `width` / `height` = its inside (as HTML). No name: an empty box |
| `<browser>` | UX | a file browser: `path` (relative: from the form's folder; none: the form's folder), `accept` (patterns, as `<input type=file>`), `view` list / details / thumbs (`thumb-size`, pictures shrunk sharp), `sort` name / date / size / type [desc] (details: a header click), `show-hidden`, `places` (HOME + root / drives + `UX_browser_place`, or `LABEL=path\|...`), `path-bar=off`, `multiple`. Value: the chosen path(s), `\|`-joined; a click chooses, a double-click / Enter opens (a folder: OPEN with it, a file: CLICK), Backspace / up / a crumb go up; the program setting a path elsewhere goes there. `UX_browser` sets PATH / VIEW / SORT / FILTER / THUMB / HIDDEN / REFRESH |

## 3. Attributes

| Attribute | Mark | Notes |
|-----------|------|-------|
| `id`, `class`, `style` | NATIVE | |
| `title` (tooltip) | UX | a bubble (`div.ux-tip`, on top) half a second after the mouse stops over the element, below right of it and kept in the form (above the mouse at the bottom edge); a press or leaving it ends it. `&#10;` (or a newline) = a new line. A `<form>` / `<dialog>` / `<panel>` title= is its window title, not a tip |
| `hidden` | CONVERTED | -> `style="display:none"` |
| `disabled` | NATIVE | `:disabled`; on a fieldset: UX passes it down |
| `readonly` | NATIVE | inputs / textarea |
| `tabindex` | CONVERTED | -> RCSS `tab-index: auto / none` (RmlUi has no numbered order: document order, `-1` = none) |
| `accesskey`, `hotkey` | UX | keys handled by the UX input layer |
| `name` | CONVERTED | the value's name: `data-value="NAME"` (`data-checked` for checkboxes / radios), the store gets NAME |
| `value`, `checked`, `selected` | CONVERTED | the store's starting value (the attribute is removed; the binding sets it) |
| `default` | UX | RESET / double-click target |
| `min`, `max`, `step` | NATIVE / CONVERTED | `{expr}` values -> `data-attr-max="..."` |
| `placeholder` | NATIVE (6.x) | `:placeholder-shown` |
| `maxlength`, `size`, `rows`, `cols` | NATIVE | |
| `pattern`, `required`, `allowed`, `case` | UX | validation in the store; `:invalid` / `:required` as classes |
| `show-if="expr"` | CONVERTED | -> `data-if` (removed from layout while false) |
| `enable-if="expr"` | CONVERTED | -> `data-attrif-disabled="!(expr)"`; on a container (a row, a fieldset) it reaches every element inside (AND-ed with their own); `[disabled]` dims to .45 |
| `checked-if`, `value-if` | CONVERTED | one way, the control shows an expression and never writes back: `checked-if` -> `data-attrif-checked` (a checkbox / radio on while it is true), `value-if` -> `data-attr-value` (a field showing its text) - for read-only indicators |
| `{expr}` in text | CONVERTED | -> `{{ expr }}` (translated, section 6) |
| `{expr}` in an attribute | CONVERTED | -> `data-attr-NAME="expr"` |
| `{expr}` in `style=` | CONVERTED | each declaration with `{}` -> `data-style-PROP="expr"` (`style="background-color: {INK}"` - a live swatch); the rest stays CSS |
| `random="off"` | UX | `UX_random_values$` leaves this control (or every control in this row) alone |
| `action` | UX | `submit` / `cancel` / `reset` / `close`, else `UX_host_action` |
| `on-click="SPEED = 40"` (statements) | CONVERTED | -> `data-event-click` with the assignments translated |
| `live` | UX | send values while dragging (input) or only on change |
| `status`, `tooltip-key`, `sound` | UX + HOST | `UX_host_status`, `UX_host_keyname$`, `UX_host_sound` |
| `host-value` | UX + HOST | the value lives in the host: `UX_host_value$` / `_set` |
| `data-*` | NATIVE | kept; readable with `UX_attr$`. (RmlUi's own `data-` binding attributes are reserved: a form's `data-value` etc. are passed through as RmlUi bindings, so plain data should use other names, e.g. `data-x-...`) |
| `<host>-*` (`draw-*`) | UX | kept, ignored by UX, readable by the host |
| `draggable`, `drop` | LATER | RmlUi has `drag:` (drag / drag-drop / clone); UX maps `draggable` onto it in M3 |
| `contextmenu`, `menu` | UX | `menu="ID"`: a click opens `<menu id=ID>` under the element (a click while it is open closes it); `contextmenu="ID"`: a right press opens it at the mouse |
| `busy` | UX | a class `.busy` + input refused |

## 4. CSS

### 4.1 Selectors and rules

| Feature | Mark | Notes |
|---------|------|-------|
| type, `.class`, `#id`, `*` | NATIVE | |
| descendant, `>`, `+`, `~` | NATIVE | |
| `[attr]`, `[attr=v]`, `^=`, `$=`, `*=`, `~=`, `\|=` | NATIVE | |
| `:hover`, `:active`, `:focus`, `:focus-visible`, `:checked`, `:disabled`, `:selected` | NATIVE | |
| `:first-child`, `:last-child`, `:only-child`, `:nth-child()`, `:nth-last-child()`, `:*-of-type`, `:empty`, `:not()` | NATIVE | |
| `:enabled`, `:read-only`, `:required`, `:invalid`, `:changed`, `:open`, `:busy` | CONVERTED | -> classes UX sets (`:not(:disabled)` for `:enabled`) |
| `::before`, `::after`, `::placeholder`, `::selection` | NO | `::placeholder` -> style the input's `:placeholder-shown`; selection colour via `--ux-selection` |
| `@media` | NATIVE | RmlUi supports width / height / orientation / resolution queries |
| `@keyframes`, `animation`, `transition` | NATIVE | (the plan had these LATER - RmlUi has them) |
| `@font-face` | NATIVE | `src` = a font file; bitmap fonts by name (section 5) |
| `!important` | NATIVE | |
| `var(--x)` custom properties | CONVERTED | RmlUi has no CSS variables: UX substitutes `var(--name[, fallback])` from `:root` / `body` / the host's variables when the form loads (not per element - variables are global per form) |
| `calc()` | CONVERTED (simple) | constant-folds `calc(10px + 2px)`; mixed units (`100% - 8px`) are reported (use flex grow) |
| `inherit` | NATIVE | `initial` / `unset` are reported |

### 4.2 Units and colours

| Feature | Mark | Notes |
|---------|------|-------|
| `px`, `%`, `em`, `rem`, `vw`, `vh`, `deg`, `rad`, `pt` ... | NATIVE | RmlUi also has `dp` (density-independent px): UX uses plain `px` = window px, scaled by the host's UI scale |
| `ch`, `ex` | CONVERTED | -> `em` (0.5em) |
| `#RGB`, `#RGBA`, `#RRGGBB`, `#RRGGBBAA`, `rgb()`, `rgba()`, `hsl()`, `hsla()`, names | NATIVE | |
| `transparent`, `currentColor` | NATIVE / CONVERTED | `currentColor` -> the element's `color` where resolvable at load |
| an unknown colour name | HOST | `UX_host_color~&` (e.g. DRAW's `fg`, `bg`, `pal-N`) |

### 4.3 Properties

| Property (plan name) | CSS | Mark | Notes |
|---------------------|-----|------|-------|
| WIDTH / HEIGHT / MIN / MAX | `width` ... `max-height` | NATIVE | |
| ASPECT_RATIO | `aspect-ratio` | LATER | not in RmlUi; UX computes the height for fixed widths (M3) |
| BOX_SIZING | `box-sizing` | NATIVE | UX's sheet sets `border-box` everywhere |
| PADDING / MARGIN | `padding*`, `margin*` | NATIVE | margins collapse in RmlUi block flow like browsers (the plan's "no collapsing" is dropped: browser behaviour wins) |
| BORDER_WIDTH / COLOR | `border*` | NATIVE | |
| BORDER_STYLE | `border-style` | CONVERTED | RmlUi draws solid borders only: `solid` / `none` pass; `inset` / `outset` / `ridge` / `groove` become two-tone border colours (light top-left, dark bottom-right); `dotted` / `dashed` / `double` -> solid (reported) |
| BORDER_RADIUS | `border-radius` | NATIVE | anti-aliased by RmlUi's geometry; crisp at small radii is checked in M1 |
| BORDER_IMAGE | `border-image` | CONVERTED | -> RmlUi `decorator: ninepatch(...)` with an `@spritesheet` |
| OUTLINE | `outline*` | CONVERTED | -> `box-shadow` spread ring (RmlUi 6 has box-shadow) |
| BOX_SHADOW | `box-shadow` | NATIVE | blur included |
| POSITION, TOP / RIGHT / BOTTOM / LEFT, `inset` | `position` ... | NATIVE | `static` / `relative` / `absolute` / `fixed` |
| Z_INDEX | `z-index` | NATIVE | |
| DISPLAY | `display` | NATIVE | `none`, `block`, `inline`, `inline-block`, `flow-root`, `flex`, `inline-flex`, `table*`; `grid` reported (`--fix`: simple column grids -> flex wrap rows) |
| FLOAT / CLEAR | `float`, `clear` | NATIVE | RmlUi has floats (decision 6 dropped IS_FLOAT from the plan; it works anyway) |
| VISIBILITY / OPACITY | | NATIVE | |
| FLEX container | `flex-direction`, `flex-wrap`, `flex-flow`, `justify-content`, `align-items`, `align-content`, `gap` / `row-gap` / `column-gap` | NATIVE | |
| FLEX item | `flex`, `flex-grow`, `flex-shrink`, `flex-basis`, `align-self` | NATIVE | |
| ORDER | `order` | NO | RmlUi has no `order`; reported (reorder the markup) |
| `justify-items`, `justify-self`, `place-*` | NO | grid properties |
| OVERFLOW | `overflow`, `overflow-x/y` | NATIVE | scrollbars are elements (`scrollbarvertical` ...) styled by the sheet |
| SCROLLBAR_WIDTH / COLOR | `scrollbar-width`, `scrollbar-color` | CONVERTED | -> widths / colours on RmlUi's scrollbar parts |
| `overscroll-behavior` | | NATIVE | |
| FONT_FACE / SIZE / STYLE / WEIGHT | `font-*`, `font` | NATIVE | weights: RmlUi picks the nearest loaded face |
| FONT_COLOR | `color` | NATIVE | |
| TEXT_DECORATION | `text-decoration` | NATIVE | underline / overline / line-through |
| LINE_HEIGHT, LETTER_SPACING | | NATIVE | |
| TEXT_ALIGN | `text-align` | NATIVE | left / right / center / justify |
| VERTICAL_ALIGN | `vertical-align` | NATIVE | |
| TEXT_TRANSFORM | `text-transform` | NATIVE | none / capitalize / uppercase / lowercase |
| WHITE_SPACE, WORD_BREAK | | NATIVE | |
| TEXT_OVERFLOW | `text-overflow` | NATIVE | clip / ellipsis; `ellipsis-middle` UX (M3, for paths) |
| LINE_CLAMP | `line-clamp` | NO | reported |
| TEXT_SHADOW | `text-shadow` | CONVERTED | -> RmlUi `font-effect: shadow(x y colour)` |
| USER_SELECT | `user-select` | NO | text selection exists only in inputs in RmlUi |
| BG_COLOR | `background-color` | NATIVE | |
| BG_IMAGE | `background-image`, `background` with an image / gradient | CONVERTED | -> `decorator: image(...)` / `linear-gradient(...)` (RmlUi 6 gradients); `checker` -> a tiled checker image UX makes |
| BG_REPEAT / POSITION / SIZE | `background-*` | CONVERTED | -> `image()` / `tiled-*` decorator options; integer scales for pixel art |
| FG_COLOR | `accent-color` | CONVERTED | -> the sheet's colours on the control parts (fill, check, thumb) |
| IMAGE_RENDERING | `image-rendering: pixelated` | UX | UX's texture filtering per image (nearest by default: pixel art) |
| SELECTION_COLOR, TINT | `--ux-selection`, `--ux-tint` | CONVERTED / NATIVE | `image-color` is RmlUi's tint for images |
| CURSOR | `cursor` | UX + HOST | RmlUi reports the name; UX sets the OS cursor (`_MOUSECURSOR` where the host allows) |
| `pointer-events` | | NATIVE | |
| `transform`, `transform-origin`, `perspective` | | NATIVE | |
| `filter`, `backdrop-filter` | | NATIVE | blur / brightness / grayscale ... (software path: checked in M1) |
| `mask-image` | | NATIVE | |
| `clip-path`, `mix-blend-mode`, `object-fit` | | NO | `object-fit` on `<img>`: UX (M3) - `integer` scale for pixel art |

## 5. Fonts

| Feature | Mark | Notes |
|---------|------|-------|
| A TTF / OTF file | NATIVE | `@font-face { font-family: X; src: url(x.ttf) }` or loaded by the program |
| QB64's built-in 8x8 / 8x16 | UX | font family names `"QB64 8"` and `"QB64 16"`, drawn as bitmaps, crisp at 1x |
| A host's own fonts | HOST | `UX_host_font&` |
| Bold / italic when only a regular face exists | NO | RmlUi does not fake them: load the face or the text stays regular |

## 6. Expressions (decision 26)

Written BASIC-style in `show-if`, `enable-if`, `{...}`, `on-*`; translated to RmlUi's data
expression syntax.

| BASIC | RmlUi | Notes |
|-------|-------|-------|
| `=` / `<>` | `==` / `!=` | in a statement (`on-click`) `=` is an assignment |
| `AND` / `OR` / `NOT` | `&&` / `\|\|` / `!` | logical, not bitwise (the forms' meaning) |
| `MOD`, `\` | `\| mod(b)` / `\| idiv(b)` | transform functions UX registers |
| `+ - * /`, `< > <= >=`, `( )` | same | |
| `"text"`, `'text'` | `'text'` | |
| `TRUE` / `FALSE` | `true` / `false` | values: -1 / 0 in the store |
| `A$ + B$` | `A + B` | string concatenation |
| `IIF(c, a, b)` | `c ? a : b` | |
| `ABS INT FIX SGN SQR MIN MAX CLAMP LEN UCASE$ LCASE$ LEFT$ RIGHT$ MID$ STR$ VAL HEX$ FORMAT$` | `\| abs` ... transform functions | UX registers each |
| Names | data variables | `SPEED`, `MODE`; case-insensitive in the markup, one name in the store |

## 7. Not planned

`<iframe>`, `<video>`, `<audio>`, `<svg>` (an SVG plugin exists in RmlUi: maybe later),
`<form action>` posting, `@import` of remote URLs, web fonts by URL, JavaScript.
