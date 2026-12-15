# UX sample forms

Each is a plain HTML page: open it in a browser (the `BROWSER-KIT` files give the custom
parts their look and behaviour), or load it with `UX_load%`.

| File | Shows |
|------|-------|
| `plasma.html` + `plasma.css` | A code layer's inputs: disclosure, sliders with live output, a dropdown that shows / hides a fieldset, a colour |
| `effect-blur.html` | An effect dialog: a preview canvas beside the controls, OK / CANCEL |
| `settings.html` | Tabs, a switch, number fields, segmented buttons, radio group, details, DEFAULTS / CANCEL / OK |
| `tool-app.html` | A standalone app window: toolbar, scrolling sidebar, work area, status line with `{expr}` |
| `dialog-confirm.html` | A small modal for `UX_run%` |
| `gallery.html` | Every widget once |
| `widgets.html` | The M3 widgets gallery.html leaves out: tooltips, a popup menu (`menu=` / `contextmenu=`, check / radio items, a submenu), LIST (one / several), TREE, sortable / resizable TABLE, CANVAS (a program's picture: `UX_canvas`), BROWSER (`path="."` = the form's folder) |
| `windows.html` | Windows in a form: a floating `<panel>` (drag / size / close / fold), an open modal `<dialog>` (a backdrop; Esc / its buttons close it) and a closed one for `UX_window_open` |
| `scroll-list.html` | A vertical scrolling list and a sideways scroll box |
| `layout-flex.html` | Flex cases (grow, ratios, wrap, centring, space-between, column, min / max) and positioned boxes |
| `layout-text.html` | Inline text: wrapping, alignment, ellipsis, text-transform, sizes, `pre` |

## Programs

| File | What it is |
|------|-----------|
| `DEMO.BAS` | A standalone program whose form (`plasma.html`) drives a live plasma |
| `APP/VIEWER.BAS` + `APP/viewer.html` | A picture viewer app: a file BROWSER, a zoomable / pannable CANVAS, FILE / VIEW popup menus (a check item switches the browser to DETAILS), a floating ADJUST `<panel>` (brightness, contrast, invert, gray - live), a modal ABOUT `<dialog>`, a status line the program sets (`{STATUS}`). Build: `qb64pe -x -o viewer VIEWER.BAS` (after `native/build.sh`); `UX_APP_SHOT=file.png` takes a picture of the window after a second and quits |
