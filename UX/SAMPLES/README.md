# UX samples

Every `.html` here is a plain page: open it in a browser, in [`UX-SANDBOX`](../README.md#try-every-control)
(`ux-sandbox SAMPLES/settings.html`), or load it with `UX_load%`. Build
[the native library](../README.md#setting-it-up) before compiling a program.

## One per control

[`CONTROLS/`](CONTROLS) has 33 pages with a program each, `slider.html` + `SLIDER.BAS`. They are short
and meant to be copied from. [docs/CONTROLS.md](../docs/CONTROLS.md) shows them all, with pictures.

`all-controls.html` is all of them in one form. It is written from the others by `TEST/UX-CONTROLS`,
so do not edit it. To add an example, write its two files, name it in `index.txt`, and run that
test with `UX_TEST_UPDATE=1`.

## Programs

| Program | What it is |
|---|---|
| [`../UX-EXAMPLE.BAS`](../UX-EXAMPLE.BAS) | The quick start: a shape on the left, its controls on the right. |
| [`DEMO.BAS`](DEMO.BAS) | A live plasma, driven by `plasma.html`. |
| [`APP/VIEWER.BAS`](APP/VIEWER.BAS) | A whole small program: a picture viewer with a file browser, a canvas to zoom and pan, menus, a floating ADJUST panel, an ABOUT dialog and a status line. |
| [`../UX-SANDBOX.BAS`](../UX-SANDBOX.BAS) | The sandbox is a UX program too: its window is `UX-SANDBOX.html`. |

```bash
cd QB64_GJ_LIB/UX/SAMPLES/APP
qb64pe -x -o "$PWD/viewer" VIEWER.BAS && ./viewer
```

## Forms

| Page | Shows |
|---|---|
| `plasma.html` + `plasma.css` | Tool settings: a folding section, sliders with their values, a dropdown that shows and hides a group, a color. |
| `effect-blur.html` | An effect dialog: a preview canvas beside its controls, OK and CANCEL. |
| `settings.html` | A settings window: tabs, a switch, number boxes, segmented and radio buttons, DEFAULTS / CANCEL / OK. |
| `tool-app.html` | A whole window: toolbar, scrolling sidebar, work area, status line. |
| `dialog-confirm.html` | A small question for `UX_run%`. |
| `windows.html` | Floating panels, a modal dialog, one opened by the program. |
| `gallery.html`, `widgets.html` | Most controls close together, to judge a style sheet by. |
| `scroll-list.html` | A long list, and a box that scrolls sideways. |
| `layout-flex.html` | Flex boxes: growing, ratios, wrapping, centering, columns, limits; positioned boxes. |
| `layout-text.html` | Text: wrapping, alignment, `...`, capitals, sizes, `pre`. |

(c) 2026 grymmjack — MIT License
