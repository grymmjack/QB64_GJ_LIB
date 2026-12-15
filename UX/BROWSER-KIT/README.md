# UX browser kit

Design a UX form in any browser, then load the same file from QB64-PE.

```html
<link rel="stylesheet" href="ux.css">
<script src="ux.js" defer></script>
```

UX skips both tags when it loads the form, so nothing changes between the browser and the program.

- **`ux.css`** - UX's default look as real CSS, with the same `--ux-*` variables (override
  them in your own sheet or in a host theme file), plus the custom parts: `<tabs>` / `<tab>`,
  `<input type="checkbox" switch>`, `role="segmented"`, `<input type="key">`, popup `<menu id>`,
  `<tree>` / `<node>`, `<panel>` / `<dialog>` windows, and a stand-in box for `<browser>` (UX lists
  the folder; a browser page cannot).
- **`ux.js`** - the value store (`name=`), `show-if`, `enable-if`, `{expr}` in text and
  attributes, `on-click` / `on-change` statements, actions (`submit`, `cancel`, `reset`,
  `close`, anything else for the host), tabs, segmented and toggle buttons, key fields,
  `menu=` / `contextmenu=` popup menus (check / radio items), TREE nodes, sortable tables,
  windows (a title bar to drag - a double-click folds -, x, the edges size a resizable one,
  a modal backdrop, Esc, a dialog's submit / cancel / close buttons closing it),
  and a **VALUES** panel: what the program would read (`UX_values$`), expression errors,
  and the event log. A stand-in host answers names the form does not define:
  `window.UX_HOST = { vars: { W: 320, H: 200 } }` (set it before `ux.js` to change them).

Expressions are BASIC-flavoured (`docs/SUPPORT.md` section 6): `MODE = 'WAVE' AND NOT WRAP`,
`{SPEED MOD 10}`, `{UCASE$(NAME$)}`; truth is -1 / 0. `node ../TEST/expr-test.js` tests the engine.
