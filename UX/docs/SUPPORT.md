# What HTML and CSS works in UX

UX takes ordinary HTML and CSS, but it is not a browser. This is what works, what works
differently, and what does not work. [`ux-check`](../TOOLS/README.md) applies these rules to a form
and names every line that would be ignored.

[1 The page](#1-the-page) · [2 Elements](#2-elements) · [3 Attributes](#3-attributes) ·
[4 CSS](#4-css) · [5 Fonts](#5-fonts) · [6 Expressions](#6-expressions) · [7 Not supported](#7-not-supported)

## 1. The page

| Feature | |
|---|---|
| `<!DOCTYPE>`, `<html>`, `<head>`, `<meta>`, `<body>` | Read, and not needed: a bare `<form>` is enough. |
| `<title>`, `<form title="...">` | The window title for `UX_run%`. |
| `<form id="...">` | `UX_form_id$`: a name for its presets. |
| `<style>`, `<link rel="stylesheet">` | Both work. A linked file is looked for beside the form. `ux.css` is skipped: UX has that look built in. |
| `<script>` | Never run. `ux.js` is skipped quietly. Use `show-if=`, `on-click=`, or the program. |
| Forgiving HTML | Unquoted attributes, `checked` without a value, missing `</li>` `</p>` `</option>` `</td>`, `&nbsp;` and other entities. |

## 2. Elements

**Text and structure:** `div` `section` `header` `footer` `nav` `main` `aside` `article` `p` `h1`-`h4`
`pre` `blockquote` `hr` `br` `ul` `ol` `li` `span` `b` `strong` `i` `em` `u` `s` `small` `code` `kbd`
`label` `a` `img` `output` `table` `thead` `tbody` `tr` `th` `td`.

Any other element is a plain inline box: give it a `display` in your style sheet. (`sub`, `sup`,
`mark`, `h5`, `dl` and friends have no look of their own.)

**Controls:** [docs/CONTROLS.md](CONTROLS.md) has them all. What HTML does not have:

| Element | Is |
|---|---|
| `<input type="checkbox" switch>` | a switch |
| `<input type="key">` | a keyboard shortcut |
| `<input type="file" save>`, `<input type="folder">` | a file to write, a folder |
| `<button toggle>` | a button that stays down |
| `<div role="segmented" name>` | joined buttons |
| `<tabs>` + `<tab label>` | tabs |
| `<tree>` + `<node label>` | a tree |
| `<browser>` | a file browser |
| `<panel>` | a floating window |
| `<menu id>` + `<li>` | a popup menu |
| `<table name>` | a table whose rows can be chosen |

In a browser, `BROWSER-KIT/ux.js` makes these work too.

`<input type="email / url / tel / search / date / time">` is a text field.

## 3. Attributes

| Attribute | |
|---|---|
| `id` `class` `style` `hidden` `disabled` `value` `checked` `selected` `placeholder` `maxlength` `size` `rows` `cols` `min` `max` `step` `width` `height` | As in HTML. `disabled` on a `<fieldset>` reaches everything inside. |
| `name` | The value's name. The same in any case. |
| `title` | A tooltip. On a `<form>`, `<dialog>` or `<panel>`: its title bar. |
| `show-if` `enable-if` `value-if` `checked-if` | Follow an [expression](#6-expressions). |
| `on-click` `on-dblclick` `on-change` `on-mouseover` `on-mouseout` `on-mousedown` `on-mouseup` `on-focus` `on-blur` | BASIC assignments. |
| `hover` | HOVER events for the program: `ENTER`, `LEAVE`. |
| `reorder` | Its items are dragged by their `class="ux-grip"`: ORDER events. |
| `action` | `submit` `cancel` `reset` `close`, or a word for the program. |
| `menu` `contextmenu` | Open a `<menu id>`. |
| `status` `sound` `host-value` | Go to [the host](../README.md#answering-for-the-program-the-host). |
| `random="off"` | Left alone by `UX_random_values$`; on a row, everything in it. |
| `random-min` `random-max` | `UX_random_values$` keeps a slider's / number box's value in them (clamped in); `min` / `max` still bound typing. |
| `default` | What a reset, a double-click or a middle-click (`UX_value_keys`) gives; without it the first value does. |
| `ticks` `mark` `fill` | A slider's ticks (`none`, or one every N), its large tick at the default (`none`), its filled part (`left` `default` `none`). |
| `orient="vertical"` | An upright slider, `min` at the top. |
| `{expression}` in any attribute or in `style=` | Follows the values. |
| `data-x-...` | Yours: `UX_attr$` reads it. Other `data-` names belong to RmlUi. |
| `readonly` `required` `pattern` `accesskey` `autofocus` `tabindex` `default` `draggable` `list` | Nothing yet. `ux-check` says what to do instead. |
| `onclick` and other handlers | Never run. |

## 4. CSS

### Selectors and rules

| Works | Does not |
|---|---|
| `tag` `.class` `#id` `*`, lists with `,` | `::before` `::after` `::placeholder` `::selection`: use an element |
| `a b`, `a > b`, `a + b`, `a ~ b` | `:is()` `:where()` `:has()` `:focus-within` |
| `[attr]` `[attr=v]` `^=` `$=` `*=` | `:enabled` `:read-only` `:required` `:invalid` `:open` |
| `:hover` `:active` `:focus` `:focus-visible` `:checked` `:disabled` `:placeholder-shown` | nested rules |
| `:first-child` `:last-child` `:only-child` `:nth-child()` `:nth-last-child()`, the `-of-type` ones, `:empty` `:not()` | `@import` `@supports` `@layer` |
| `@media` (width, height), `@keyframes`, `@font-face`, `!important` | |
| `--name: value` and `var(--name, fallback)` | Variables are per form, not per element: the last definition wins. |

### Values

| Works | Does not |
|---|---|
| `px` `%` `em` `rem` `vw` `vh` `pt`, `auto`; `px` grows with [the scale](../README.md#larger-the-scale) (it is read as RmlUi's `dp`) | `calc()` `min()` `max()`, `ch` `ex`: use a `{expression}` in `style=`, or flex |
| `#RGB` `#RRGGBB` `#RRGGBBAA` `rgb()` `rgba()` `hsl()` `hsla()` | `currentColor` `inherit` `initial` `unset`: text color and font are inherited anyway |
| All CSS color names, and [the program's own](../README.md#answering-for-the-program-the-host) | |

### Properties

| Works | Does not |
|---|---|
| **Size:** `width` `height` `min-*` `max-*` `padding` `margin` `box-sizing` (it is `border-box`) | `aspect-ratio` |
| **Layout:** `display: block / inline / inline-block / flex / inline-flex / table / none`, everything of flex, `gap`, `float` | `grid` (`ux-check --fix` makes flex rows), `order`, `justify-items` |
| **Place:** `position: relative / absolute / fixed`, `top` ... `left`, `inset`, `z-index` | `position: sticky` |
| **Border:** `border*`, a color per side, `border-radius` | `border-style`: always solid. `border-image` `outline` |
| **Fill:** `background-color`, `decorator: image(file.png)`, `decorator: horizontal-gradient(#f00 #00f)` / `vertical-gradient(...)`, `image-color` (a tint) | `background-image` `linear-gradient()` |
| **Effects:** `opacity`, `visibility`, `transform`, `transition`, `animation` | `box-shadow` `text-shadow` `filter` `backdrop-filter` `mask-image` `clip-path` `mix-blend-mode` |
| **Text:** `color` `font*` `line-height` `letter-spacing` `text-align` `text-decoration` `text-transform` `text-overflow: ellipsis` `white-space` `word-break` `vertical-align` | `text-indent` `line-clamp` |
| **Scrolling:** `overflow` `overflow-x` `overflow-y` | `scrollbar-*`: style `scrollbarvertical` / `scrollbarhorizontal` and their `sliderbar` |
| **Mouse:** `cursor`, `pointer-events` | `user-select`: text is never selected outside a field |

Two things differ from a browser: loose text directly in a flex box is wrapped in a `<span>`, and
pictures scale with sharp pixels.

## 5. Fonts

| | |
|---|---|
| `font-family: "QB64 8"`, `"QB64 14"`, `"QB64 16"` | QB64's built-in fonts, crisp at 8, 14 and 16 px - and at 2x, 3x ... [the scale](../README.md#larger-the-scale). `"QB64 16"` is the default. |
| `@font-face { font-family: X; src: url(x.ttf) }` | Any TTF or OTF, beside the form. |
| Any other family | The program is asked (`UX_host_font&`); else the built-in 8 x 16. |
| Bold | Drawn for the built-in fonts. For others load the bold file too. |
| Italic | Load the italic file; else the text stays upright. |

## 6. Expressions

BASIC, in `{ }`, `show-if=`, `enable-if=`, `value-if=`, `checked-if=`, and after a `=` in `on-click=`.

| | |
|---|---|
| Arithmetic | `+ - * /` `\` `MOD` `^` `( )` |
| Comparing | `=` `<>` `<` `>` `<=` `>=` |
| Logic | `AND` `OR` `NOT` `XOR`, `TRUE` `FALSE`. `AND`, `OR` and `NOT` mean true or false, never bits. |
| Text | `"TEXT"` or `'TEXT'` (handy inside an attribute), `A + B` joins |
| Choosing | `IIF(CONDITION, A, B)` |
| Numbers | `ABS` `INT` `FIX` `ROUND` `SGN` `SQR` `MIN` `MAX` (2 to 9 values), `CLAMP(X, LOW, HIGH)`, `VAL`, `HEX$` |
| Strings | `LEN` `UCASE$` `LCASE$` `LEFT$` `RIGHT$` `MID$` `STR$`, `FORMAT$(X, 2)` (two decimals) |

A name is a value of the form, else a variable of the program (`UX_let`). `on-click=` takes several
assignments with `:` between: `N = N + 1: MODE = 'ICE'`.

## 7. Not supported

`<iframe>` `<video>` `<audio>` `<svg>` `<object>`, JavaScript, remote files and web fonts by URL,
posting a form.

(c) 2026 grymmjack — MIT License
