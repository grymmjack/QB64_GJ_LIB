#!/usr/bin/env bash
# vendor.sh - copy RmlUi (MIT) into native/rmlui at a pinned release.
#
#   native/vendor.sh            # download, verify, replace native/rmlui
#
# The source comes from Rick's fork (github.com/grymmjack/RmlUi), at the tag below,
# checked by sha256. Only what UX builds is kept: the core, the debugger, their headers
# and the licences. Never edit native/rmlui by hand: a change goes in patch.py (run
# after the copy) so a re-vendor keeps it.
set -euo pipefail
REPO=grymmjack/RmlUi
TAG=6.3
SHA256=d977298bb6147610e5984d5db85ddf284020d655a8713913f6982074f1dbdede

here=$(cd "$(dirname "$0")" && pwd)
dst="$here/rmlui"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "vendor.sh: $REPO $TAG"
curl -fsSL -o "$tmp/rmlui.tar.gz" "https://github.com/$REPO/archive/refs/tags/$TAG.tar.gz"
got=$( (sha256sum "$tmp/rmlui.tar.gz" 2>/dev/null || shasum -a 256 "$tmp/rmlui.tar.gz") | awk '{print $1}')
if [[ "$got" != "$SHA256" ]]; then
    echo "vendor.sh: sha256 mismatch: got $got, want $SHA256" >&2; exit 1
fi
tar -xzf "$tmp/rmlui.tar.gz" -C "$tmp"
src="$tmp/RmlUi-$TAG"

rm -rf "$dst"
mkdir -p "$dst/Include/RmlUi" "$dst/Source"
cp -R "$src/Include/RmlUi/Core" "$src/Include/RmlUi/Core.h" \
      "$src/Include/RmlUi/Config" \
      "$src/Include/RmlUi/Debugger" "$src/Include/RmlUi/Debugger.h" "$dst/Include/RmlUi/"
cp -R "$src/Source/Core" "$src/Source/Debugger" "$dst/Source/"
cp "$src/LICENSE.txt" "$dst/LICENSE.txt"
find "$dst" -name CMakeLists.txt -delete
printf '%s %s\n' "$REPO" "$TAG" > "$dst/VERSION"

if [[ -f "$here/patch.py" ]]; then python3 "$here/patch.py" "$dst"; fi
echo "vendor.sh: $(find "$dst" -name '*.cpp' | wc -l | tr -d ' ') .cpp files in native/rmlui"
