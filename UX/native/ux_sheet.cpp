// ux_sheet.cpp - the default stylesheet every converted form starts with (RmlUi has no
// user-agent sheet: without this even <p> is inline). UX-12 fills in every control's parts;
// the --ux-* values are substituted by the converter (RmlUi has no custom properties).
#include "ux_rml_internal.h"

namespace ux {
const char* ux_default_sheet() {
    return R"CSS(
:root {
    --ux-font: QB64 16; --ux-font-size: 16px;
    --ux-fg: #d8d8d8; --ux-bg: #1e1f24; --ux-muted: #8a8c94; --ux-accent: #e08a2c;
    --ux-field: #121317; --ux-border: #4a4c55; --ux-hover: #2c2e36; --ux-gap: 4px;
}
body { display: block; font-family: var(--ux-font); font-size: var(--ux-font-size); color: var(--ux-fg); background-color: var(--ux-bg); padding: 6px; }
div, p, form, header, footer, aside, main, section, nav, article, fieldset, legend, h1, h2, h3, h4, h5, h6, ul, ol, li, dl, dt, dd, pre, blockquote, hr, tab, tabs { display: block; }
p { margin: 0 0 var(--ux-gap) 0; }
h1, h2, h3, h4, h5, h6 { margin: 6px 0 4px 0; color: var(--ux-accent); }
b, strong { font-weight: bold; } i, em { font-style: italic; }
pre { white-space: pre; }
hr { height: 1px; background-color: var(--ux-border); margin: 4px 0; }
input, select, button, textarea { display: inline-block; }
input.text, input.password, textarea { background-color: var(--ux-field); border: 1px var(--ux-border); padding: 1px 3px; height: 18px; min-width: 60px; }
input.checkbox, input.radio { width: 14px; height: 14px; border: 1px var(--ux-border); background-color: var(--ux-field); }
input.checkbox:checked, input.radio:checked { background-color: var(--ux-accent); }
input.range { height: 14px; min-width: 80px; }
input.range slidertrack { background-color: var(--ux-field); border: 1px var(--ux-border); }
input.range sliderbar { width: 8px; background-color: var(--ux-accent); }
input.range sliderarrowdec, input.range sliderarrowinc { width: 0px; height: 0px; }
button { padding: 1px 8px; border: 1px var(--ux-border); background-color: var(--ux-field); text-align: center; }
button:hover { background-color: var(--ux-hover); }
button.checked { background-color: var(--ux-accent); color: #000000; }
select { background-color: var(--ux-field); border: 1px var(--ux-border); height: 18px; min-width: 60px; padding: 1px 3px; }
select selectbox { background-color: var(--ux-field); border: 1px var(--ux-border); }
select selectbox option:hover { background-color: var(--ux-hover); }
.ux-tabbar { display: flex; margin-bottom: 4px; }
.ux-tab { padding: 2px 8px; border: 1px var(--ux-border); margin-right: 2px; }
.ux-tab.active { background-color: var(--ux-accent); color: #000000; }
.ux-summary { color: var(--ux-accent); }
.ux-details-body { padding-left: 8px; }
.ux-canvas { display: block; border: 1px var(--ux-border); }
)CSS";
}
} // namespace ux
