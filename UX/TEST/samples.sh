#!/usr/bin/env bash
# samples.sh [NAME...] - build every example program (UX-EXAMPLE, UX-SANDBOX, SAMPLES/,
# SAMPLES/CONTROLS/, TOOLS/), and where there is an Xvfb (Linux) start each one on a display
# of its own: it must still be running after two seconds. Builds and their pictures go to
# TEST/build/samples/ (not in git). Exit: the number that failed.
#   JOBS=N     how many to build at once (default 4)
set -u
here=$(cd "$(dirname "$0")" && pwd); ux=$(dirname "$here")
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) exe=.exe ;; *) exe= ;; esac
if [[ -n "${QB64PE:-}" ]]; then qb="$QB64PE/qb64pe$exe"
elif [[ -x "$HOME/git/qb64pe/qb64pe$exe" ]]; then qb="$HOME/git/qb64pe/qb64pe$exe"; export QB64PE="$HOME/git/qb64pe"
else qb=$(command -v qb64pe || true); fi
[[ -n "$qb" && -x "$qb" ]] || { echo "samples.sh: no qb64pe (set QB64PE to its folder)"; exit 2; }
out="$here/build/samples"; mkdir -p "$out"
"$ux/native/build.sh" > "$out/native.log" 2>&1 || { echo "samples.sh: native/build.sh failed"; tail -5 "$out/native.log"; exit 2; }
run=0; if command -v xvfb-run >/dev/null && command -v timeout >/dev/null; then run=1; fi
# (Homebrew's convert cannot read xwd pictures: the system's first)
conv=; for c in /usr/bin/convert convert; do command -v "$c" >/dev/null && { conv=$c; break; }; done
export qb out exe run conv

one() {
    f=$1; n=$(basename "$f" .BAS | tr 'A-Z' 'a-z'); p="$out/$n$exe"
    rm -f "$p" "$out/$n.png"
    o="$p"; if [[ -n "$exe" ]] && command -v cygpath >/dev/null; then o=$(cygpath -m "$p"); fi
    (cd "$(dirname "$f")" && "$qb" -w -x -m "$(basename "$f")" -o "$o") > "$out/$n.log" 2>&1
    if [[ ! -f "$p" ]] || grep -q "warning: Unused" "$out/$n.log"; then
        echo "FAIL $n: build"; grep -E "warning|LINE|rror" "$out/$n.log" | head -3; return 1
    fi
    [[ "$run" == 1 ]] || { echo "ok   $n (built)"; return 0; }
    case "$f" in */TOOLS/*) echo "ok   $n (built)"; return 0 ;; esac # (console programs: UX-CHECK / UX-CODEGEN test them)
    # two seconds on a display of its own; still running = timeout's 124
    xvfb-run -a -s "-screen 0 1400x900x24" env -u WAYLAND_DISPLAY LIBGL_ALWAYS_SOFTWARE=1 P="$p" PNG="$out/$n.png" bash -c '
        "$P" </dev/null >/dev/null 2>&1 & pid=$!
        sleep 2
        kill -0 $pid 2>/dev/null || exit 9
        command -v xwd >/dev/null && [[ -n "$conv" ]] && xwd -root -silent 2>/dev/null | "$conv" xwd:- -trim "$PNG" 2>/dev/null
        kill $pid; exit 0'
    if [[ $? != 0 ]]; then echo "FAIL $n: it ended by itself"; return 1; fi
    echo "ok   $n"
}
export -f one

if [[ $# -gt 0 ]]; then files=(); for a in "$@"; do files+=("$(find "$ux" -name "$a.BAS" -not -path '*/TEST/*' | head -1)"); done
else files=(); while IFS= read -r f; do files+=("$f"); done < <(ls "$ux"/UX-*.BAS "$ux"/SAMPLES/*.BAS "$ux"/SAMPLES/*/*.BAS "$ux"/TOOLS/*.BAS); fi
printf '%s\n' "${files[@]}" | xargs -P "${JOBS:-4}" -I{} bash -c 'one "$1"' _ {} | tee "$out/result.txt"
bad=$(grep -c '^FAIL' "$out/result.txt")
echo "samples.sh: ${#files[@]} programs, $bad failed"
exit "$bad"
