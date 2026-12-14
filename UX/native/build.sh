#!/usr/bin/env bash
# build.sh - build the UX native library (RmlUi + the UX wrapper) for this OS.
#
#   native/build.sh              # incremental: only changed sources recompile
#   native/build.sh clean        # remove the objects and the library
#   CXX=... native/build.sh      # another compiler (default: c++ / g++; on Windows QB64-PE's own
#                                # MinGW g++ when QB64PE=<its folder> is set)
#
# The archive is libux_link.a (ux_link.a on Windows, where QB64-PE adds no "lib").
# QB64-PE finds a DECLARE LIBRARY header beside the file that includes it, but looks
# for the archive relative to its own folder only, so this script also writes
# ux_link.bi: a DECLARE LIBRARY naming the archive by its absolute path, which UX.BI
# includes. Neither is kept in git: a program (or its Makefile) runs this once per
# checkout and OS. Nothing outside the C++ standard library is linked: fonts come
# from the QB64-PE program (glyph atlases), so there is no FreeType here.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
os=$(uname -s)
case "$os" in MINGW*|MSYS*|CYGWIN*) os=Windows ;; esac
obj="$here/build/$os"
if [[ "$os" == Windows ]]; then lib="$here/ux_link.a"; else lib="$here/libux_link.a"; fi
linkbi="$here/ux_link.bi"

if [[ "${1:-}" == clean ]]; then rm -rf "$here/build" "$lib" "$linkbi"; echo "build.sh: clean"; exit 0; fi

if [[ -z "${CXX:-}" ]]; then
    if [[ "$os" == Windows && -n "${QB64PE:-}" ]]; then CXX="$QB64PE/internal/c/c_compiler/bin/g++.exe"
    elif command -v g++ >/dev/null; then CXX=g++
    else CXX=c++; fi
fi
AR=${AR:-ar}
if [[ "$os" == Windows && -n "${QB64PE:-}" ]]; then AR="$QB64PE/internal/c/c_compiler/bin/ar.exe"; fi
jobs=$( (nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4) | tr -d ' ')

FLAGS=(-std=gnu++20 -O2 -fno-strict-aliasing -w -DRMLUI_STATIC_LIB '-DRMLUI_VERSION="6.3"'
       -I"$here/rmlui/Include" -I"$here/rmlui/Source")
if [[ "$os" != Windows ]]; then FLAGS+=(-fPIC); fi

# RmlUi core (minus its FreeType font engine) + the debugger + the UX wrapper
srcs=()   # (no mapfile: macOS has bash 3.2)
while IFS= read -r s; do srcs+=("$s"); done < <(cd "$here" && {
    find rmlui/Source/Core -name '*.cpp' -not -path '*/FontEngineDefault/*'
    find rmlui/Source/Debugger -name '*.cpp'
    find . -maxdepth 1 -name '*.cpp' | sed 's#^\./##'; } | sort)
mkdir -p "$obj"
todo=()
for s in "${srcs[@]}"; do
    o="$obj/$(echo "$s" | tr '/' '_' | sed 's/\.cpp$/.o/')"
    if [[ ! -f "$o" || "$here/$s" -nt "$o" ]]; then todo+=("$s"); fi
done
# a changed wrapper header recompiles the wrapper
for h in "$here"/*.h; do
    [[ -f "$h" ]] || continue
    for s in "${srcs[@]}"; do
        [[ "$s" == rmlui/* ]] && continue
        o="$obj/$(echo "$s" | tr '/' '_' | sed 's/\.cpp$/.o/')"
        if [[ -f "$o" && "$h" -nt "$o" ]]; then todo+=("$s"); fi
    done
done
t0=$(date +%s)
if ((${#todo[@]})); then
    echo "build.sh: compiling ${#todo[@]} of ${#srcs[@]} sources with $CXX (-j$jobs)"
    printf '%s\n' "${todo[@]}" | sort -u | xargs -P "$jobs" -I{} sh -c '
        s="$1"; shift; o="'"$obj"'/$(echo "$s" | tr "/" "_" | sed "s/\.cpp\$/.o/")"
        "$@" -c "'"$here"'/$s" -o "$o" || { echo "build.sh: FAILED $s" >&2; exit 255; }' _ {} "$CXX" "${FLAGS[@]}"
fi
objs=()
for s in "${srcs[@]}"; do objs+=("$obj/$(echo "$s" | tr '/' '_' | sed 's/\.cpp$/.o/')"); done
if ((${#todo[@]})) || [[ ! -f "$lib" ]]; then
    rm -f "$lib"; "$AR" rcs "$lib" "${objs[@]}"
fi
echo "build.sh: $lib ($(du -k "$lib" | cut -f1) KB, $(( $(date +%s) - t0 )) s)"
# ux_link.bi: the archive by absolute path (QB64-PE wants C:/... on Windows)
absdir="$here"
if [[ "$os" == Windows ]] && command -v cygpath >/dev/null; then absdir=$(cygpath -m "$here"); fi
cat > "$linkbi.tmp" <<EOF
' Written by native/build.sh - do not edit, not in git. Links the UX native library.
DECLARE LIBRARY "$absdir/ux_link"
    FUNCTION uxr_link_anchor& ()
END DECLARE
CONST UX_HOME = "${absdir%/native}" ' the UX folder (tools find BROWSER-KIT/ from it)
EOF
if ! cmp -s "$linkbi.tmp" "$linkbi" 2>/dev/null; then mv "$linkbi.tmp" "$linkbi"; else rm -f "$linkbi.tmp"; fi
