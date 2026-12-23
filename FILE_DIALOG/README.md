# FILE_DIALOG — Custom File Dialog

![File Dialog Screenshot 1](file-dialog-1.png)
![File Dialog Screenshot 2](file-dialog-2.png)
![File Dialog Screenshot 3](file-dialog-3.png)

> Full-featured cross-platform file dialog for QB64-PE with dark flat theme, thumbnail preview, and places bar.

## Features

- **4 modes**: Open File, Save File, Save As, Choose Folder
- **3 view modes**: List, Details (size/date columns), Thumbnails
- Filter by extension (`*.bmp;*.png;*.jpg;...`)
- Multi-column sort (Name, Size, Date) — click header, Shift+click secondary
- Places bar (Home, Desktop, Documents, Pictures, Recent, Drives)
- Image thumbnail generation and caching
- Inline rename (F2), new folder (Ctrl+N), delete (Delete key)
- Path breadcrumb bar + text input toggle
- File-name text input with auto-complete
- Keyboard: Enter=select, Escape=cancel, Backspace=parent, Tab=cycle focus
- Mouse double-click to open, right-click (reserved), scroll bar, resize
- Platform-native C interop for home dir, drives, file stats, thumbnails

## Dependencies

- **TEXT_INPUT** — Used for filename and path input fields
- **filedialog_platform.h** — C header for OS-level file operations (included)

## Usage

```basic
'$INCLUDE:'path/to/FILE_DIALOG/FILE-DIALOG.BI'

' ... your code ...

' Open a file
DIM result AS STRING
result = FD_open_file$("Open Image", "*.bmp;*.png;*.jpg", "/home/user/Pictures")
IF LEN(result) > 0 THEN
    PRINT "Opened: "; result
END IF

' Save a file
result = FD_save_file$("Save Image", "*.bmp", "/home/user/Pictures", "untitled.bmp")
IF LEN(result) > 0 THEN
    PRINT "Saving to: "; result
END IF

' Choose a folder
result = FD_choose_folder$("Select Folder", "/home/user")
IF LEN(result) > 0 THEN
    PRINT "Folder: "; result
END IF

'$INCLUDE:'path/to/FILE_DIALOG/FILE-DIALOG.BM'
```

## Host hooks

A host program can teach the dialog more than `_LOADIMAGE` reads. Set the `$LET` before the
FILE_DIALOG includes and define the functions:

- `$LET FD_HAS_HOST_LOADER = TRUE`: the host reads more formats for thumbnails and the preview.
  - `FUNCTION FD_HOST_is_image_ext% (ext AS STRING)` returns TRUE for an extension it reads.
    `ext` is lower case, with no dot.
  - `FUNCTION FD_HOST_load_image& (fullPath AS STRING, ext AS STRING, smooth AS INTEGER)` returns
    a 32-bit image, or -1 to fall back to `_LOADIMAGE`. Set `smooth` TRUE for pictures with thin
    lines, such as text art. The dialog then shrinks them by area average
    (`native/box_shrink.h`, `FD_shrink_smooth&`) instead of nearest pixel. TRUE:
    the thumbnail is the picture's top square; 1: the whole picture. `FD_HOST_WANT` is the
    thumbnail's size, or 0 for the preview. A picture that takes long (another program draws it)
    can come later: set `FD_LATER` and return -1, the dialog asks again.
- `$LET FD_HAS_HOST_CACHE = TRUE`: the host keeps finished thumbnails, for example on disk.
  `FUNCTION FD_HOST_thumb_get& (fullPath AS STRING, size AS INTEGER)` returns one or -1, and
  `SUB FD_HOST_thumb_put (fullPath AS STRING, size AS INTEGER, img AS LONG, secs AS DOUBLE)` gets
  each new one with the time it took to make (the image stays the dialog's).
- `$LET FD_HAS_HOST_FRAMES = TRUE`: `SUB FD_HOST_preview_frames (fullPath AS STRING, ext AS STRING)`
  adds the frames of an animated file with `FD_PV_add`, and the preview plays them.

A filter's pattern list holds up to 512 characters (`FD_FILTER_ENTRY.pattern`).

## Files

| File | Purpose |
|------|---------|
| `FILE-DIALOG.BI` | Leader include |
| `FILE-DIALOG.BM` | Leader implementation |
| `FD-TYPES.BI` | Type definitions, mode/view/sort constants |
| `FD-THEME.BI` | Layout and color constants |
| `FD-PLATFORM.BI` | C function declarations (DECLARE LIBRARY) |
| `FD-PLATFORM.BM` | Platform helpers (drives, home dir, file attributes) |
| `FD-FS.BM` | File system navigation, directory listing, extension filter |
| `FD-THUMB.BI` | Thumbnail cache types |
| `FD-THUMB.BM` | Thumbnail generation and cache management |
| `FD-RENDER.BM` | Dialog rendering (list/details/thumbnail views, places, header) |
| `FD-INPUT.BM` | Mouse/keyboard input, navigation, selection, drag |
| `FD-API.BM` | Public API wrappers, init, layout, modal loop |
| `FD-TEST.BAS` | Standalone test program |
| `filedialog_platform.h` | C interop header (stat, readdir, home dir, drives) |

## API

| Function/Sub | Description |
|-------------|-------------|
| `FD_open_file$(title$, filter$, startDir$)` | Open file dialog |
| `FD_save_file$(title$, filter$, startDir$, defaultName$)` | Save file dialog |
| `FD_save_as_file$(title$, filter$, startDir$, defaultName$)` | Save-as dialog |
| `FD_choose_folder$(title$, startDir$)` | Folder chooser dialog |

### View/Sort Configuration

| Sub | Description |
|-----|-------------|
| `FD_set_view_mode(mode%)` | Set view: `FD_VIEW_LIST`, `FD_VIEW_DETAILS`, `FD_VIEW_THUMBNAILS` |
| `FD_set_sort_column(col%)` | Set sort: `FD_SORT_NAME`, `FD_SORT_SIZE`, `FD_SORT_DATE` |

## Platform Notes

The C header `filedialog_platform.h` provides cross-platform access to:
- Home directory detection (Linux: `$HOME`, Windows: `%USERPROFILE%`)
- Drive enumeration (Windows: `GetLogicalDrives`, Linux: `/mnt` + `/media`)
- File metadata (`stat()` for size, modification time)
- Directory reading (`opendir`/`readdir`)
- Thumbnail extraction (stub — extend for OS-specific APIs)

## Author

grymmjack (Rick Christy) — MIT License
