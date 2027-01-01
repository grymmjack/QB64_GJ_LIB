// ux_sheet.cpp - the default stylesheet every converted form starts with.
//
// RmlUi has no user-agent sheet (without one even <p> is inline), so this is HTML's
// defaults plus every control's parts, matching BROWSER-KIT/ux.css part for part so a
// form looks the same in the browser preview and in UX. A host maps its theme onto the
// --ux-* values (the converter substitutes them: RmlUi has no custom properties).
// RmlUi differences handled here: no ::before (the switch knob and the select arrow are
// text decorators - CP437 glyphs, so QB64's own VGA font has them; a checked radio is an
// accent disc with a bullet), no outline (focus
// shows on the border), scrollbars need explicit parts, inputs carry their type as a
// class (input.range).
#include "ux_rml_internal.h"

namespace ux {
const char* ux_default_sheet() {
    return R"CSS(
:root {
    --ux-font: QB64 16;
    --ux-font-size: 16px;
    --ux-bg: #1e1f24;
    --ux-fg: #d8d8d8;
    --ux-dim: #8a8a8a;
    --ux-field: #121317;
    --ux-border: #4a4c55;
    --ux-button: #33353d;
    --ux-button-hover: #40434d;
    --ux-shade-light: #ffffff00;
    --ux-shade-dark: #00000000;
    --ux-accent: #e08a2c;
    --ux-accent-fg: #000000;
    --ux-button-fg: var(--ux-fg);
    --ux-pressed: var(--ux-accent);
    --ux-pressed-fg: var(--ux-accent-fg);
    --ux-slider: var(--ux-accent);
    --ux-slider-hover: var(--ux-fg);
    --ux-slider-track: var(--ux-field);
    --ux-slider-outline: var(--ux-border);
    --ux-slider-fill: #5a5c66;
    --ux-slider-tick: var(--ux-dim);
    --ux-slider-mark: var(--ux-fg);
    --ux-slider-line: var(--ux-field);
    --ux-check: var(--ux-accent);
    --ux-check-fg: var(--ux-accent-fg);
    --ux-field-fg: var(--ux-fg);
    --ux-list-sel: var(--ux-accent);
    --ux-list-sel-fg: var(--ux-accent-fg);
    --ux-danger: #c04040;
    --ux-selection: #e08a2c66;
    --ux-good: #3cb371;
    --ux-fair: #e0b030;
    --ux-poor: #d04848;
    --ux-radius: 0px;
    --ux-gap: 6px;
    --ux-row-height: 20px;
    --ux-scrollbar: 10px;
    --ux-scroll-thumb: #9a9ca5;
}
* { box-sizing: border-box; }
body { display: block; width: 100%; height: 100%; box-sizing: border-box; overflow-y: auto; font-family: var(--ux-font); font-size: var(--ux-font-size); color: var(--ux-fg); background-color: var(--ux-bg); }
div, p, form, header, footer, aside, main, section, nav, article, fieldset, legend, h1, h2, h3, h4, h5, h6,
ul, ol, li, dl, dt, dd, pre, blockquote, hr, figure, figcaption, address { display: block; }
span, b, strong, i, em, u, code, kbd, small, sub, sup, label, a { display: inline; }
form { background-color: var(--ux-bg); }
h1, h2, h3, h4, h5, h6 { margin: 8px 0 4px 0; font-weight: bold; }
p { margin: 4px 0; }
b, strong { font-weight: bold; }
i, em { font-style: italic; }
u { text-decoration: underline; }
a { color: var(--ux-accent); text-decoration: underline; cursor: pointer; }
pre { white-space: pre; }
code, kbd { background-color: var(--ux-field); padding: 0 3px; }
kbd { border: 1px var(--ux-border); }
small { font-size: 0.85em; }
hr { height: 1px; background-color: var(--ux-border); margin: 6px 0; }
ul, ol { margin: 4px 0; padding-left: 20px; }
li { position: relative; }
span.ux-li { position: absolute; left: -14px; color: var(--ux-dim); } /* the bullet / number the converter adds */
ol > li > span.ux-li { left: -22px; width: 20px; text-align: right; }
ol { padding-left: 28px; }
blockquote { margin: 4px 0; padding-left: 8px; border-left: 2px var(--ux-border); color: var(--ux-dim); }
img { display: inline-block; }
table { display: table; }
tr { display: table-row; }
thead, tbody, tfoot { display: table-row-group; }
td, th { display: table-cell; padding: 1px 4px; }
th { font-weight: bold; }

/* buttons */
button, input.submit, input.button, input.reset { display: inline-block; color: var(--ux-button-fg); background-color: var(--ux-button);
    border: 1px var(--ux-border); border-radius: var(--ux-radius); padding: 1px 8px; min-height: var(--ux-row-height);
    text-align: center; vertical-align: middle; decorator: vertical-gradient(var(--ux-shade-light) var(--ux-shade-dark)); }
button:hover, input.submit:hover, input.button:hover { background-color: var(--ux-button-hover); }
button:active, button.checked, input.submit:active, input.button:active { background-color: var(--ux-pressed); color: var(--ux-pressed-fg); }
button:disabled, button[disabled], input:disabled { color: var(--ux-dim); background-color: var(--ux-button); }
[disabled] { opacity: 0.45; } /* enable-if false: a row, a checked box, a slider all dim */
button[disabled], input.submit[disabled], input.button[disabled] { opacity: 1; } /* (a button has its own dim look) */
button.primary, button[action=submit], input.submit { border-color: var(--ux-accent); }
button.danger { border-color: var(--ux-danger); }

/* fields */
input, select, textarea { display: inline-block; vertical-align: middle; }
input.text, input.password, textarea, select { color: var(--ux-field-fg); background-color: var(--ux-field); border: 1px var(--ux-border);
    border-radius: var(--ux-radius); padding: 1px 4px; min-height: var(--ux-row-height); width: 160px; }
input.text:focus, input.password:focus, textarea:focus, select:focus { border-color: var(--ux-accent); }
input.text:placeholder-shown, input.password:placeholder-shown, textarea:placeholder-shown { color: var(--ux-dim); }
input.text selection, input.password selection, textarea selection { background-color: var(--ux-selection); color: var(--ux-field-fg); }
input.text, input.password, textarea { cursor: text; }
span.ux-spin { display: inline-flex; vertical-align: middle; flex-direction: row; align-items: stretch; width: 6em; }
span.ux-spin > input.ux-number-field { flex: 1 1 0; width: 1px; min-width: 1em; }
span.ux-spin-btns { display: flex; flex-direction: row; flex: 0 0 auto; margin-left: 1px; } /* (side by side: a whole glyph each - the font is one size) */
span.ux-spin-btns > button { flex: 0 0 auto; width: 13px; padding: 0; margin: 0; display: flex; flex-direction: column; justify-content: center; }
/* the arrow: three bars (1 / 3 / 5 px) centred in an odd-width button - exactly in the middle at any
   scale (a font's triangle is centred by its advance, not its ink: a pixel off, either way) */
span.ux-tri { display: block; }
span.ux-tri > span { display: block; height: 1px; margin: 0 auto; background-color: var(--ux-dim); }
button.ux-spin-up span.ux-tri > span:first-child, button.ux-spin-down span.ux-tri > span:last-child { width: 1px; }
span.ux-tri > span:nth-child(2) { width: 3px; }
button.ux-spin-up span.ux-tri > span:last-child, button.ux-spin-down span.ux-tri > span:first-child { width: 5px; }
button.ux-spin-up:active span.ux-tri > span, button.ux-spin-down:active span.ux-tri > span { background-color: var(--ux-pressed-fg); }
button.ux-spin-up:hover, button.ux-spin-down:hover { background-color: var(--ux-button-hover); }
button.ux-spin-up:active, button.ux-spin-down:active { background-color: var(--ux-pressed); }
input.ux-number-field:disabled + span.ux-spin-btns { opacity: 0.4; }
span.ux-color { display: inline-flex; vertical-align: middle; flex-direction: row; align-items: stretch; width: 10em; }
span.ux-color > button.ux-swatch { flex: 0 0 auto; width: 20px; padding: 0; margin: 0 2px 0 0; border: 1px var(--ux-border); background-color: #000000; }
span.ux-color > button.ux-swatch:hover { border-color: var(--ux-fg); }
span.ux-color > input.ux-color-field { flex: 1 1 0; width: 1px; min-width: 2em; }
div.ux-tree { display: block; overflow-y: auto; min-width: 10em; background-color: var(--ux-field); border: 1px var(--ux-border); tab-index: auto; }
div.ux-tree:focus { border-color: var(--ux-accent); }
div.ux-node { display: block; }
div.ux-node-row { display: block; white-space: nowrap; padding-top: 1px; padding-bottom: 1px; padding-right: 4px; }
div.ux-node-row:hover { background-color: var(--ux-button-hover); }
div.ux-node.ux-sel > div.ux-node-row { background-color: var(--ux-list-sel); color: var(--ux-list-sel-fg); }
span.ux-twist { display: inline-block; width: 14px; }
span.ux-tw-o { display: none; }
div.ux-node.ux-open > div.ux-node-row span.ux-tw-o { display: inline; }
div.ux-node.ux-open > div.ux-node-row span.ux-tw-c { display: none; }
div.ux-node-kids { display: none; }
div.ux-node.ux-open > div.ux-node-kids { display: block; }
table.ux-table { tab-index: auto; border: 1px var(--ux-border); background-color: var(--ux-field); }
table.ux-table:focus { border-color: var(--ux-accent); }
table.ux-table th { text-align: left; background-color: var(--ux-button); border-right: 1px var(--ux-border); }
table.ux-table th.ux-sortable { padding-right: 14px; }
table.ux-table th.ux-sortable:hover { background-color: var(--ux-button-hover); }
table.ux-table th.ux-asc { decorator: text("▲" var(--ux-dim) right center); }
table.ux-table th.ux-desc { decorator: text("▼" var(--ux-dim) right center); }
table.ux-table tr.ux-row:hover { background-color: var(--ux-button-hover); }
table.ux-table tr.ux-row.ux-sel { background-color: var(--ux-list-sel); color: var(--ux-list-sel-fg); }
div.ux-list { display: block; overflow-y: auto; min-width: 8em; background-color: var(--ux-field); border: 1px var(--ux-border); tab-index: auto; }
div.ux-list:focus { border-color: var(--ux-accent); }
div.ux-list > div.ux-opt { display: block; padding: 1px 4px; white-space: nowrap; }
div.ux-list > div.ux-opt:hover { background-color: var(--ux-button-hover); }
div.ux-list > div.ux-opt.ux-sel { background-color: var(--ux-list-sel); color: var(--ux-list-sel-fg); }
div.ux-list > div.ux-opt.ux-disabled { color: var(--ux-dim); }
div.ux-list > div.ux-optgroup { display: block; padding: 1px 4px; color: var(--ux-dim); }
/* BROWSER: a path bar, places, the files (a LIST: list / details / thumbs) */
div.ux-browser { display: flex; flex-direction: column; width: 28em; height: 16em; background-color: var(--ux-field); border: 1px var(--ux-border); }
div.ux-br-bar { display: flex; flex-direction: row; align-items: center; flex: 0 0 auto; padding: 2px; border-bottom: 1px var(--ux-border); white-space: nowrap; overflow: hidden; }
button.ux-br-up { flex: 0 0 auto; min-width: 0; padding: 0 5px; margin-right: 4px; }
div.ux-br-crumbs { display: block; flex: 1 1 auto; overflow: hidden; white-space: nowrap; }
span.ux-br-crumb { padding: 0 2px; }
span.ux-br-crumb:hover { background-color: var(--ux-button-hover); }
span.ux-br-sep { color: var(--ux-dim); }
div.ux-br-main { display: flex; flex-direction: row; flex: 1 1 0; min-height: 0; }
div.ux-br-places { display: block; flex: 0 0 6em; overflow-y: auto; border-right: 1px var(--ux-border); }
div.ux-br-place { display: block; padding: 1px 4px; white-space: nowrap; overflow: hidden; }
div.ux-br-place:hover { background-color: var(--ux-button-hover); }
div.ux-br-pane { display: flex; flex-direction: column; flex: 1 1 0; min-width: 0; }
div.ux-br-head { display: none; flex: 0 0 auto; flex-direction: row; padding: 1px 4px; color: var(--ux-dim); border-bottom: 1px var(--ux-border); white-space: nowrap; }
div.ux-br-head.ux-br-shown { display: flex; }
span.ux-br-col:hover { color: var(--ux-fg); }
div.ux-list.ux-br-files { flex: 1 1 0; min-width: 0; min-height: 0; border-width: 0; }
div.ux-list.ux-br-files:focus { border-width: 0; }
div.ux-list > div.ux-opt.ux-br-item { display: flex; flex-direction: row; }
span.ux-br-icon { flex: 0 0 auto; width: 1.3em; display: flex; align-items: center; }
span.ux-br-mark { display: block; width: 0.5em; height: 0.65em; border: 1px var(--ux-dim); }
div.ux-br-dir span.ux-br-mark { width: 0.6em; height: 0.5em; border: 0px; background-color: var(--ux-accent); }
div.ux-sel span.ux-br-mark { border-color: var(--ux-list-sel-fg); }
div.ux-sel.ux-br-dir span.ux-br-mark { background-color: var(--ux-list-sel-fg); }
span.ux-br-name { display: block; flex: 1 1 0; min-width: 3em; overflow: hidden; }
div.ux-br-head span.ux-br-name { padding-left: 1.3em; }
span.ux-br-size { flex: 0 0 4.5em; text-align: right; overflow: hidden; }
span.ux-br-date { flex: 0 0 8.5em; padding-left: 6px; overflow: hidden; }
div.ux-list.ux-br-files.ux-br-thumbs { display: flex; flex-direction: row; flex-wrap: wrap; align-content: flex-start; }
div.ux-list > div.ux-opt.ux-br-tile { flex-direction: column; align-items: center; margin: 1px; padding: 2px; }
div.ux-br-pic { display: flex; align-items: center; justify-content: center; }
div.ux-br-pic span.ux-br-icon { width: auto; }
div.ux-br-pic span.ux-br-mark { width: 1.5em; height: 2em; }
div.ux-br-dir div.ux-br-pic span.ux-br-mark { width: 2em; height: 1.5em; }
div.ux-br-tile div.ux-br-name { display: block; width: 100%; overflow: hidden; text-align: center; }
div.ux-menu { display: none; position: fixed; z-index: 900; min-width: 8em; padding: 2px 0; background-color: var(--ux-field); border: 1px var(--ux-border); }
div.ux-menu.ux-open { display: block; }
div.ux-item { display: block; position: relative; padding: 2px 14px 2px 18px; white-space: nowrap; color: var(--ux-fg); }
div.ux-item:hover { background-color: var(--ux-accent); color: var(--ux-accent-fg); }
div.ux-item.ux-disabled, div.ux-item.ux-disabled:hover { background-color: transparent; color: var(--ux-dim); }
div.ux-item[disabled] { opacity: 1; } /* (its dim colour is enough) */
div.ux-item > span.ux-mark { position: absolute; left: 5px; top: 2px; visibility: hidden; }
div.ux-item.ux-on > span.ux-mark { visibility: visible; }
div.ux-item > span.ux-hint { float: right; margin-left: 2em; color: var(--ux-dim); }
div.ux-item:hover > span.ux-hint { color: var(--ux-accent-fg); }
div.ux-item > span.ux-arrow { float: right; margin-left: 1em; }
div.ux-sub > div.ux-menu { position: absolute; left: 100%; top: -3px; }
div.ux-sub:hover > div.ux-menu { display: block; }
div.ux-sep { display: block; height: 1px; margin: 3px 4px; background-color: var(--ux-border); }
/* windows (<dialog> / <panel>): page < floating panels (10+) < modal dialogs (800+, a backdrop
   under each) < popup menus (900) < tooltips (1000) */
div.ux-window { display: none; position: absolute; flex-direction: column; z-index: 10; min-width: 6em; background-color: var(--ux-bg); border: 1px var(--ux-border); }
div.ux-window.ux-open { display: flex; }
div.ux-window.ux-unplaced { visibility: hidden; }
div.ux-window.ux-modal { z-index: 800; }
div.ux-window.ux-front { border-color: var(--ux-accent); }
/* reorder= : the items, a line on the one the dragged item lands at */
[data-reorder] > * { border-top: 2px transparent; border-bottom: 2px transparent; }
[data-reorder] > *.ux-drop-above { border-top-color: var(--ux-accent); }
[data-reorder] > *.ux-drop-below { border-bottom-color: var(--ux-accent); }
.ux-grip { cursor: move; }
div.ux-win-bar { display: flex; flex-direction: row; align-items: center; flex: 0 0 auto; padding: 1px 2px 1px 6px; background-color: var(--ux-field); color: var(--ux-dim); white-space: nowrap; overflow: hidden; }
div.ux-window.ux-front > div.ux-win-bar { background-color: var(--ux-accent); color: var(--ux-accent-fg); }
span.ux-win-title { display: block; flex: 1 1 0; min-width: 0; overflow: hidden; }
button.ux-win-close { flex: 0 0 auto; min-width: 0; min-height: 0; padding: 0 4px; margin-left: 4px; border-width: 0; background-color: transparent; color: var(--ux-dim); }
div.ux-window.ux-front > div.ux-win-bar > button.ux-win-close { color: var(--ux-accent-fg); }
div.ux-window > div.ux-win-bar > button.ux-win-close:hover { background-color: var(--ux-danger); color: var(--ux-fg); }
div.ux-win-body { display: block; flex: 1 1 auto; min-height: 0; overflow: auto; padding: 6px; }
div.ux-window.ux-min > div.ux-win-body { display: none; }
div.ux-backdrop { display: none; position: fixed; left: 0; top: 0; width: 100%; height: 100%; z-index: 799; background-color: #00000073; }
div.ux-backdrop.ux-open { display: block; }
div.ux-tip { position: fixed; z-index: 1000; max-width: 24em; padding: 2px 5px; background-color: var(--ux-field); color: var(--ux-fg); border: 1px var(--ux-border); pointer-events: none; }
input.ux-key-field { width: 8em; }
input.ux-key-field:focus { color: transparent; caret-color: transparent; border-color: var(--ux-accent); decorator: text("PRESS A KEY..." var(--ux-accent) left center); }
span.ux-file { display: inline-flex; vertical-align: middle; flex-direction: row; align-items: stretch; width: 16em; }
span.ux-file > input.ux-file-field { flex: 1 1 0; width: 1px; min-width: 3em; }
span.ux-file > button.ux-browse { flex: 0 0 auto; width: 2em; padding: 0; margin: 0 0 0 2px; text-align: center; }
textarea { height: 64px; }

/* checkbox, radio, switch */
input.checkbox, input.radio { box-sizing: border-box; width: 14px; height: 14px; border: 1px var(--ux-border); background-color: var(--ux-field); margin-right: 4px; }
input.radio { border-radius: 7px; }
input.checkbox:hover, input.radio:hover { border-color: var(--ux-accent); }
input.checkbox:checked { background-color: var(--ux-check); border-color: var(--ux-check); }
input.radio:checked { background-color: var(--ux-check); border-color: var(--ux-check); decorator: text("•" var(--ux-check-fg) center center); } /* a disc with a dot (a thick border made it a square) */
input.checkbox.ux-switch { width: 32px; height: 16px; decorator: text("■" var(--ux-dim) left center); padding: 0 1px; }
input.checkbox.ux-switch:checked { background-color: var(--ux-check); decorator: text("■" var(--ux-check-fg) right center); }

/* range */
input.range { width: 160px; height: 14px; }
/* (the outline, the filled part, the steps' ticks, the default's large tick, the line on a knob that stands on it: ux_slider.cpp) */
input.range slidertrack { background-color: var(--ux-slider-track); decorator: ux-slider(var(--ux-slider-outline) var(--ux-slider-fill) var(--ux-slider-tick) var(--ux-slider-mark)); }
input.range sliderbar { width: 8px; background-color: var(--ux-slider); decorator: ux-slider-knob(var(--ux-slider-line)); }
input.range sliderbar:hover, input.range sliderbar:active { background-color: var(--ux-slider-hover); }
input.range[orientation=vertical] { width: 14px; height: 160px; }
input.range[orientation=vertical] sliderbar { width: 100%; height: 8px; }
input.range sliderarrowdec, input.range sliderarrowinc { width: 0px; height: 0px; }

/* select */
select selectvalue { display: block; overflow: hidden; white-space: nowrap; margin-right: 24px; } /* (a long choice stops short of the arrow: RmlUi sizes it from the border box, places it at the content box) */
select selectarrow { width: 14px; decorator: text("▼" var(--ux-dim) center center); }
select selectbox { background-color: var(--ux-field); border: 1px var(--ux-border); margin-top: 1px; }
select selectbox option { padding: 1px 4px; }
select selectbox option:hover, select selectbox option:checked { background-color: var(--ux-list-sel); color: var(--ux-list-sel-fg); }
select selectbox option.ux-optgroup, select selectbox option.ux-optgroup:hover { color: var(--ux-dim); background-color: transparent; font-weight: bold; padding-left: 2px; opacity: 1; }
select selectbox option.ux-optgroup ~ option { padding-left: 10px; } /* (a group's options sit in from its header) */

/* progress */
progress { display: inline-block; width: 160px; height: 12px; background-color: var(--ux-field); border: 1px var(--ux-border); }
progress fill { background-color: var(--ux-accent); }
progress.ux-meter.ux-good fill { background-color: var(--ux-good); }
progress.ux-meter.ux-fair fill { background-color: var(--ux-fair); }
progress.ux-meter.ux-poor fill { background-color: var(--ux-poor); }

/* groups */
fieldset { border: 1px var(--ux-border); margin: 6px 0; padding: 4px 8px; }
legend { padding: 0 4px; color: var(--ux-dim); }
.ux-details { margin: 4px 0; }
.ux-summary { padding: 2px 0; }
.ux-summary:hover { color: var(--ux-accent); }
.ux-twisty { color: var(--ux-dim); }
.ux-details-body { margin-left: 12px; }

/* segmented + radio groups */
.ux-segmented { display: inline-flex; }
.ux-segmented > button { margin-left: -1px; }
[role=radiogroup] { display: inline-flex; gap: var(--ux-gap); }
label { display: inline-block; }

/* tabs */
.ux-tabs { display: flex; flex-direction: column; }
.ux-tabbar { display: flex; flex-wrap: wrap; border-bottom: 1px var(--ux-border); flex: 0 0 auto; margin-bottom: 4px; }
.ux-tab { display: block; flex: 0 0 auto; white-space: nowrap; color: var(--ux-fg); background-color: var(--ux-button); border: 1px var(--ux-border); border-bottom-width: 0px;
    padding: 1px 8px; margin-right: 2px; min-height: var(--ux-row-height); }
.ux-tab:hover { background-color: var(--ux-button-hover); }
.ux-tab.active { background-color: var(--ux-bg); border-color: var(--ux-accent); }
.ux-tabpanel { display: block; flex: 1 1 auto; }

/* canvas: the program's picture (UX_canvas), placed by the library (fit / zoom / pan) */
.ux-canvas { display: block; box-sizing: content-box; position: relative; overflow: hidden; clip: always; /* (RmlUi does not count an absolute child as overflow: without this a zoomed picture is not clipped) */ background-color: var(--ux-field); border: 1px var(--ux-border); }
.ux-canvas-img { display: none; position: absolute; left: 0; top: 0; }
.ux-canvas-split { display: none; position: absolute; background-color: var(--ux-accent); }
.ux-canvas-grip { display: block; position: absolute; background-color: var(--ux-accent); }

/* scrollbars (overflow: auto / scroll) */
scrollbarvertical { width: var(--ux-scrollbar); }
scrollbarhorizontal { height: var(--ux-scrollbar); }
scrollbarvertical slidertrack, scrollbarhorizontal slidertrack { background-color: var(--ux-field); }
scrollbarvertical sliderbar, scrollbarhorizontal sliderbar { background-color: var(--ux-scroll-thumb); }
scrollbarvertical sliderbar:hover, scrollbarhorizontal sliderbar:hover, scrollbarvertical sliderbar:active, scrollbarhorizontal sliderbar:active { background-color: var(--ux-fg); }
scrollbarvertical sliderbar { min-height: 16px; }
scrollbarhorizontal sliderbar { min-width: 16px; }
scrollbarvertical sliderarrowdec, scrollbarvertical sliderarrowinc, scrollbarhorizontal sliderarrowdec, scrollbarhorizontal sliderarrowinc { width: 0px; height: 0px; }
scrollbarcorner { background-color: var(--ux-field); }
)CSS";
}
} // namespace ux
