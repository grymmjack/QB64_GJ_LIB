# QB64_GJ_LIB
## GRYMMJACK'S QB64 LIBRARY

# REQUIRES QB64-PE V4+

### WHAT IS THIS?
> This is a library of QB64 code which I've created to fill in some "holes" that I
feel QB64 has by default. Some of these "holes" stem from my laziness and growing complacency toward other languages that I've used including: PHP, Python, etc.

The code in this repo will evolve and grow over time. However, I feel that the
library and approach, while not complete to my full vision, is at least usable
in it's current state.

| LIBRARY | PURPOSE | NOTES |
|---------|---------|------|
| [ANSI](ANSI/README.md) | ANSI text mode | Full ANSI.SYS support plus 256 and RGB color modes as well as a QB64 native ansi emulation mode. |
| [ASEPRITE](ASEPRITE/README.md) | [ASEPRITE](https://www.aseprite.org/) Image Format support | Natively use `.aseprite` files in QB64! |
| [ARR](ARR/README.md) | ARRay Library | A high level library for working with arrays of all types in QB64 |
| [BBX](BBX/README.md) | Bounding BoX Library | Reusable bounding box with position, resize, keyboard and mouse control | 
| [ADV_COLOR_PICKER](ADV_COLOR_PICKER/README.md) | Advanced Color Selector | Krita-style hue **ring** + saturation/value **triangle**, a configurable **shade selector** (delta/shift line-sets, presets, per-row labels, linear/exponential curve), **draggable hue-neighbor** range markers, **quantize-to-steps**, custom background, and a **color-history** strip |
| [COLOR](COLOR/README.md) | Color spaces + 3D picker | **OKLab / OKLCh**, CIELAB, XYZ conversions, gamut mapping, perceptual blending and OKLCh ramps; plus a **rotatable 3D color-space picker** (solid or point cloud, lightness slice) |
| [COLOR_PICKER](COLOR_PICKER/README.md) | Color Picker Dialog | Photoshop/Krita-style HSV/RGB/HSL color picker with hex input and posterize mode |
| [CONSOLE](CONSOLE/README.md) | CONSOLE object with debugging. |
| [DICT](DICT/README.md) | Dictionary object (sorta) | Custom type and support for arrays using `.key` and `.val` |
| [DUMP](DUMP/README.md) | Debugging library | Like PHPs `print_r` (kind of) |
| [FILE_DIALOG](FILE_DIALOG/README.md) | File Dialog | Full-featured Open/Save/Folder dialog with list, details, and thumbnail views |
| [GLSL](GLSL/README.md) | GLSL shaders | Vertex + fragment shaders, uniforms, attributes and texture units from `SUB _GL` - plus a Shadertoy-style runner for your own `.frag` files |
| [INPUT](INPUT/README.md) | Input library | For lightbar menus, text boxes, etc. |
| [IMGADJ](IMGADJ/README.md) | Image Adjustment library | Image operations and stuff found in GIMP, Photoshop, etc. |
| [LAYOUT](LAYOUT/README.md) | Layout solver | **Flexbox-style** rows / columns: min / preferred / max sizes, grow / shrink with min-max freezing, overflow drop order, shared frame rows; plus `LAY_place` for floating windows among obstacles. Pure integer math, headless unit test |
| [MISC](MISC/README.md) | Miscellaneous helpful functions and subs that don't fit anywhere else :) |
| [MOUSE_PRESSURE](MOUSE_PRESSURE/README.md) | Mouse expression | **A made-up pen pressure for a mouse**: FIXED, SPEED (slow = heavy, fast = light) or WHEEL (scroll while drawing), plus taper in / out, so drawing programs give mouse users thick-and-thin and tapered strokes. Pure math, example, headless unit test |
| [MSG_BOX](MSG_BOX/README.md) | Message Box Dialog | Modal message boxes with OK/Cancel/Yes/No buttons, icons, and input mode |
| [PIPEPRINT](PIPEPRINT/README.md) | ANSI string DSL| Pipe (\|) Print emulates Mystic BBS pipe parsing |
| [PRESSURE_DEVICE](PRESSURE_DEVICE/README.md) | Pen pressure | **Pen / tablet pressure**, tilt and eraser for QB64-PE on Windows (Windows Ink), macOS (tablet events + Force Touch trackpad) and Linux (XInput2, X11 and Wayland) by hooking the native window; a mouse reads as full pressure. Test program, example, unit test; confirmed on all three OSes with a HUION Inspiroy 2 M |
| [PSD](PSD/README.md) | Adds PSD Photoshop file support to QB64 | 8-bit Only |
| [STEAM](STEAM/README.md) | Steam achievements + stats | **Steamworks achievements and stats** for QB64-PE on Windows, macOS and Linux: loads Valve's `steam_api` at runtime (no SDK or build flags), with a **mock backend** (in-memory / save file) when Steam isn't available. Includes a **Steam Direct shipping guide**, a guided **end-to-end check** against the real Steam client (`STEAM-TEST --e2e`) and a **SteamPipe upload kit**; test program, example, native unit test |
| [STRINGS](STRINGS/README.md) | Strings library for lazy programmers | Includes a lot of batteries and helpers for arrays, finding, parsing, etc. |
| [SWATCH](SWATCH/README.md) | Swatch sets | Load / save **Photoshop .aco** (RGB/HSB/CMYK/Lab/gray), **.gpl** (with columns, gaps, locks, groups), .act, .pal, .hex, .txt; edit with **locks** (delete / move / sort / dedupe the selection), guess a layout's columns |
| [SYS](SYS/README.md) | System stuff | Contains misc. helpful utils/tools |
| [TEXT_INPUT](TEXT_INPUT/README.md) | Text Input Widget | Reusable text input with undo/redo, clipboard, selection, and multiline support |
| [UX](UX/README.md) | Forms and windows in HTML + CSS | **Dialogs, tool panels and whole windows written as web pages**: buttons, sliders, lists, trees, tables, tabs, menus, pickers, a file browser, floating panels and a canvas for your own drawing, with BASIC expressions in the markup. Nine themes (light, QB64-PE's IDE, C64 ...) and a UI scale (1, 1.5, 2 ...). One load call, values by name, nothing to ship. **A sandbox with every control**, an example program per control, a browser kit, checker and code generator. Has a C++ part to build once, so it is not in the unified include |
| [VECT2D](VECT2D/README.md) | 2D Vector support | Thanks to William Barnes and Evan Shortiss |



### ORGANIZATION / GUIDELINES (may change)
- Unified include for the lazy to use _everything_
    - e.g. `'$INCLUDE:'QB64_GJ_LIB/_GJ_LIB.[BI|BM]'` ...
- Directory scaffolding that makes sense. 
    - Each library in its own directory.
    - Tests and examples included for each library in same dir using `.BAS` extension to complement `.BI|BM`
        - Tests can be tested in unified mode or in isolated mode by setting  
        `$LET GJ_LIB_UNIFIED_TESTING = 1` within [_GJ_LIB.BI](_GJ_LIB.BI)
- Use of individual parts should work OK without including `_GJ_LIB.[BI|BM]`
    - Each library should be as atomic as possible.
    - Where needed, `$IF` pre-compiler guards should provide safe isolation as well as unified inclusion.
- Coding conventions
    - UPPERCASE KEYWORDS and CONST
    - Comments like [PHPDoc](https://www.phpdoc.org/) (it's working OK)
        - File comment blocks
        - SUB / FUNCTION comment blocks
    - Whitespace
        - 3 new lines after file comment blocks and global code except for metacommands
        - 2 new lines between each SUB or FUNCTION
        - 1 blank line at the end of every file
    - `words_and_underscores` for library subs and functions
    - Use symbols (!#$%&) only when required and prefer over `AS type`
- Not guaranteed to be compatible with QB1.1 / QuickBasic 4.x / PDS / etc.
- Be compassionate
    - Best effort to not clobber anything
        - Use `GJ_LIB_*` names for things, where it makes sense.




## INSTALLATION
Just clone the repo and refer to where you cloned it in the `path_to_GJ_LIB` stuff below.



## USAGE

### FULL GJ_LIB LIBRARY
Because I'm lazy you can use all the libs by just including them like so:

```basic
'At the top of your code:
'$INCLUDE:'path_to_GJ_LIB/_GJ_LIB.BI'

'...your code here...

' At the bottom of your code:
'$INCLUDE:'path_to_GJ_LIB/_GJ_LIB.BM'
```

### PARTIAL USAGE
If you want to, you can include individual parts and not use the whole lib, in
that case you'd include whatever you want like for example ANSI and DUMP:
```basic
'At the top:
'$INCLUDE:'path_to_GJ_LIB/ANSI/ANSI.BI'
'$INCLUDE:'path_to_GJ_LIB/DUMP/DUMP.BI'

'...your code here...

'At the bottom:
'$INCLUDE:'path_to_GJ_LIB/ANSI/ANSI.BM'
'$INCLUDE:'path_to_GJ_LIB/DUMP/DUMP.BM'
```



## PLEASE NOTE
_While I have been cautious and compassionate not to include things or name things that will clobber existing things, I'm only one nerd and so if you run into any collisions or errors in your use of the library, please feel free to report them as issues in the issue tracker._



## CONTRIBUTING
I work well with others. Feel free to participate in the usual GitHub ways.



## NO WARRANTY
I made this for myself, but if you want to use it just know that I may change 
things. I'll try to keep backwards compatibility though.



## WHAT IS NEXT? (no promises or deadlines!)
- TEXT_GUI library (menus (lightbar/mouse), dialogs?, forms?) - for graphics screens there is [UX](UX/README.md)
- More STRINGS stuff (sorting, reversing, TitleCase, printf, pipeprint, etc.)
- More ANSI stuff (file loading / displaying / ANSI music?)
- Color stuff (palette cycling / `dump_rgb`)
- PETSCII library

