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

## Layout

| Path | Contents |
|------|----------|
| `UX.BI` / `UX.BM` | The QB64 API (`UX_`) |
| `UX-HOST-DEFAULT.BM` | Host functions for a standalone program |
| `native/` | The C++ side: `vendor.sh` (RmlUi at a pinned release), `build.sh` (the archive `libux_link.a` + `ux_link.bi`, which names it by absolute path - run it once per checkout), the wrapper `ux_rml.*` |
| `docs/SUPPORT.md` | What HTML / CSS is supported, converted, drawn by UX or not supported |
| `SAMPLES/` | Sample forms (each opens in a browser) |
| `BROWSER-KIT/` | `ux.css` + `ux.js` for designing forms in a browser |
| `TEST/` | Headless tests |

## Licences

UX: MIT, like the rest of QB64_GJ_LIB. RmlUi 6.3: MIT (`native/rmlui/LICENSE.txt`; its debugger and
containers carry their own MIT notices beside them). RmlUi is vendored from
[grymmjack/RmlUi](https://github.com/grymmjack/RmlUi) by `native/vendor.sh` (pinned tag + sha256).
The font engine's licence is listed here once it is chosen.
