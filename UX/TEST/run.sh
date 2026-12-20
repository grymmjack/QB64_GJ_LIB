#!/usr/bin/env bash
# run.sh [NAME...] - build and run UX's headless tests (default: every TEST/UX-*.BAS).
# Each test is a $CONSOLE:ONLY program run from TEST/ with no display; exit code = failures.
# QB64PE = the qb64pe folder (default ~/git/qb64pe, else qb64pe on PATH). Builds go to
# TEST/build/ (not in git). Exit: the number of tests that failed or did not build.
set -u
here=$(cd "$(dirname "$0")" && pwd)
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) win=1; exe=.exe ;; *) win=0; exe= ;; esac
if [[ -n "${QB64PE:-}" ]]; then qb="$QB64PE/qb64pe$exe"
elif [[ -x "$HOME/git/qb64pe/qb64pe$exe" ]]; then qb="$HOME/git/qb64pe/qb64pe$exe"; export QB64PE="$HOME/git/qb64pe"
else qb=$(command -v qb64pe || true); fi
[[ -n "$qb" && -x "$qb" ]] || { echo "run.sh: no qb64pe (set QB64PE to its folder)"; exit 2; }
build="$here/build"; mkdir -p "$build"
"$here/../native/build.sh" > "$build/native.log" 2>&1 || { echo "run.sh: native/build.sh failed:"; tail -20 "$build/native.log"; exit 2; }
# a time limit: timeout (Linux, Git Bash), else perl's alarm (macOS)
limit() { if command -v timeout >/dev/null; then timeout -k 5 "$@"; else perl -e '$t = shift; alarm $t; exec @ARGV or die' "$@"; fi; }
path() { if [[ $win == 1 ]] && command -v cygpath >/dev/null; then cygpath -m "$1"; else echo "$1"; fi; }

tests=("$@")
if [[ ${#tests[@]} -eq 0 ]]; then for f in "$here"/UX-*.BAS; do tests+=("$(basename "$f" .BAS)"); done; fi
bad=0
for t in "${tests[@]}"; do
    n=$(echo "$t" | tr 'A-Z' 'a-z')
    rm -f "$build/$n$exe"
    (cd "$here" && "$qb" -w -x -m "$t.BAS" -o "$(path "$build/$n$exe")" > "$build/$n.compile.log" 2>&1)
    if [[ ! -f "$build/$n$exe" ]] || grep -q "warning: Unused" "$build/$n.compile.log"; then
        printf '%-12s BUILD FAILED (%s)\n' "$t" "$build/$n.compile.log"; grep -E "warning|error|in line" "$build/$n.compile.log" | head -5
        bad=$((bad + 1)); continue
    fi
    start=$SECONDS
    (cd "$here" && limit 120 env -u DISPLAY -u WAYLAND_DISPLAY -u UX_SCALE -u UX_THEME UX_TEST_UPDATE= "$build/$n$exe" < /dev/null > "$build/$n.out" 2>&1)
    rc=$?
    checks=$(grep -c '^PASS' "$build/$n.out")
    if [[ $rc == 0 ]]; then printf '%-12s ok   %3s checks  %ss\n' "$t" "$checks" $((SECONDS - start))
    else printf '%-12s FAIL (exit %s)\n' "$t" "$rc"; grep -E '^FAIL|^ERROR' "$build/$n.out" | head -10; bad=$((bad + 1)); fi
done
echo "run.sh: ${#tests[@]} tests, $bad failed"
exit $bad
