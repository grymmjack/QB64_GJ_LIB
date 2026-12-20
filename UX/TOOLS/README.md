# UX tools

Two command line programs. Build them after [the native library](../README.md#setting-it-up):

```bash
cd QB64_GJ_LIB/UX/TOOLS
qb64pe -x -o "$PWD/ux-check" UX-CHECK.BAS
qb64pe -x -o "$PWD/ux-gen" UX-GEN.BAS
```

## `ux-check`: will this page work?

Names everything in a form that UX would ignore or drop, line by line, with what to use instead.
Linked style sheets are checked too.

```text
$ ux-check form.html
form.html: line 5: display: grid is not supported: use flex rows (--fix: display: flex + flex-wrap: wrap)
form.html: line 9: box-shadow is not drawn: a border, or a second box behind it
form.html: line 13: onclick= does not run - use on-click= (BASIC statements), action= or show-if=
```

| Run | Does |
|---|---|
| `ux-check FORM.html` | The report. Exit code 0: nothing to say, 1: something, 2: an error. |
| `ux-check --fix FORM.html` | Also writes `FORM.ux.html` with the safe rewrites, each marked by a comment. So far that is `display: grid` to flex rows. The original is never changed. |

From a program: `UX_check$(file$)` and `UX_check_fix$(html$)`.

## `ux-gen`: code and pages from a form

A name mistyped in `UX_num#("SPED")` reads as 0. `ux-gen` writes a form's names as `CONST`s and its
values as a `TYPE`, so the compiler finds the mistake:

```bash
ux-gen --bi settings.html > SETTINGS.BI
ux-gen --bm settings.html > SETTINGS.BM
```

```basic
'$INCLUDE:'SETTINGS.BI'                 ' after UX.BI
DIM v AS SETTINGS_VALUES
f = UX_load%("settings.html")
SETTINGS_get v                          ' the form's values into v
PRINT v.SPEED, v.TINT
v.SPEED = 50
SETTINGS_put v                          ' and back
'$INCLUDE:'SETTINGS.BM'                 ' after UX.BM
```

| Run | Writes |
|---|---|
| `ux-gen --bi FORM [--prefix P]` | `P_FORM_ID`, a `CONST P_NAME` per value, and `TYPE P_VALUES`: `DOUBLE` for a slider, number or checkbox, `STRING` for the rest. |
| `ux-gen --bm FORM [--prefix P]` | `P_get v` and `P_put v`. |
| `ux-gen --html SOURCE.bas [--kit DIR]` | [A form declared in a source](../docs/SOURCE-FORMS.md) as an HTML page with the browser kit linked. Restyle it and keep it beside the source as `SOURCE.html`. |

`FORM` is an `.html` file or a `.bas` that declares a form. `P` is the form's id unless you say
otherwise. A name that is a QB64 word gets `_V`: `COLOR` becomes `COLOR_V`. Run it again when the
form changes.

(c) 2026 grymmjack — MIT License
