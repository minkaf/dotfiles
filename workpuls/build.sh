#!/usr/bin/env bash
# Build "Workpuls (Wayland)" from a stock Workpuls AppImage.
#
# Usage: ./build.sh [path/to/Workpuls.AppImage] [output.AppImage]
#   defaults: ~/.local/bin/Workpuls.AppImage  ->  ./Workpuls-Wayland.AppImage
#
# Needs: npx (Node), gcc, wayland-scanner, wayland-protocols, patch,
#        appimagetool (set APPIMAGETOOL=... if it isn't on PATH or in ~/.local/bin).
# The input AppImage is only read, never modified. Everything runs offline:
# no network namespace is required, but nothing here downloads anything except
# the @electron/asar npm package on first use.
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IN="$(readlink -f "${1:-$HOME/.local/bin/Workpuls.AppImage}")"
OUT="$(readlink -f "${2:-$PWD/Workpuls-Wayland.AppImage}")"
ASAR="npx --yes @electron/asar@4.3.4"

find_appimagetool() {
    if [[ -n "${APPIMAGETOOL:-}" ]]; then echo "$APPIMAGETOOL"; return; fi
    for c in appimagetool appimagetool-x86_64.AppImage; do
        command -v "$c" >/dev/null 2>&1 && { command -v "$c"; return; }
    done
    for c in "$HOME/.local/bin/appimagetool-x86_64.AppImage" "$HOME/Downloads/appimagetool-x86_64.AppImage"; do
        [[ -x "$c" ]] && { echo "$c"; return; }
    done
    echo "appimagetool not found; set APPIMAGETOOL=/path/to/appimagetool" >&2; exit 1
}
TOOL="$(find_appimagetool)"
for dep in npx gcc wayland-scanner patch; do
    command -v "$dep" >/dev/null || { echo "missing dependency: $dep" >&2; exit 1; }
done
XML=/usr/share/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml
[[ -f "$XML" ]] || { echo "missing $XML (install wayland-protocols)" >&2; exit 1; }
[[ -f "$IN" ]] || { echo "input AppImage not found: $IN" >&2; exit 1; }

WORK="$(mktemp -d -t workpuls-wayland.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT
echo ">> work dir: $WORK"

echo ">> extracting $IN (from a copy)"
cp "$IN" "$WORK/in.AppImage"
chmod u+x "$WORK/in.AppImage"
(cd "$WORK" && ./in.AppImage --appimage-extract >/dev/null)
APPDIR="$WORK/squashfs-root"
RES="$APPDIR/resources"

echo ">> unpacking app.asar"
(cd "$WORK" && $ASAR extract "$RES/app.asar" "$WORK/asar")

echo ">> applying workpuls-wayland.patch"
if ! patch -p1 -d "$WORK/asar" --dry-run --forward < "$KIT/workpuls-wayland.patch" >/dev/null; then
    echo "!! patch does not apply to this Workpuls version; the tracker code changed." >&2
    echo "!! Re-run the dry run to see the rejects: patch -p1 -d <asar> --dry-run < workpuls-wayland.patch" >&2
    exit 1
fi
patch -p1 -d "$WORK/asar" --forward < "$KIT/workpuls-wayland.patch"

echo ">> building wl-idle-watch"
mkdir -p "$WORK/idle" "$RES/bin"
wayland-scanner client-header "$XML" "$WORK/idle/ext-idle-notify-v1.h"
wayland-scanner private-code "$XML" "$WORK/idle/ext-idle-notify-v1.c"
gcc -O2 -Wall -I"$WORK/idle" -o "$RES/bin/wl-idle-watch" \
    "$KIT/wl-idle-watch.c" "$WORK/idle/ext-idle-notify-v1.c" -lwayland-client
cp "$KIT/wl-idle-watch.c" "$RES/bin/"

echo ">> repacking app.asar (keeping the same files unpacked as upstream)"
# asar matches --unpack-dir against full paths, so anchor each dir with **/
mapfile -t UNPACKED_DIRS < <(cd "$RES/app.asar.unpacked" && find . -type f -printf '%h\n' | sed 's#^\./#**/#' | sort -u)
if (( ${#UNPACKED_DIRS[@]} == 1 )); then GLOB="${UNPACKED_DIRS[0]}"
else GLOB="{$(IFS=,; echo "${UNPACKED_DIRS[*]}")}"; fi
(cd "$WORK" && $ASAR pack "$WORK/asar" "$RES/app.asar.new" --unpack-dir "$GLOB")
diff <(cd "$RES/app.asar.unpacked" && find . -type f | sort) \
     <(cd "$RES/app.asar.new.unpacked" && find . -type f | sort) >/dev/null \
    || { echo "!! unpacked file set differs from upstream; aborting" >&2; exit 1; }
rm -rf "$RES/app.asar" "$RES/app.asar.unpacked"
mv "$RES/app.asar.new" "$RES/app.asar"
mv "$RES/app.asar.new.unpacked" "$RES/app.asar.unpacked"

echo ">> renaming menu entry to 'Workpuls (Wayland)'"
DESK="$(find "$APPDIR" -maxdepth 1 -name '*.desktop' | head -1)"
sed -i 's/^Name=.*/Name=Workpuls (Wayland)/; s/^Comment=.*/Comment=Insightful agent (patched for Hyprland\/Wayland tracking)./' "$DESK"
mv "$DESK" "$APPDIR/Workpuls-Wayland.desktop"

chmod -R a+rX "$APPDIR"

echo ">> packing AppImage with appimagetool's own (zstd-capable) runtime"
OFF="$("$TOOL" --appimage-offset)"
head -c "$OFF" "$TOOL" > "$WORK/runtime"
(cd "$WORK" && ARCH=x86_64 "$TOOL" --appimage-extract-and-run --runtime-file "$WORK/runtime" --no-appstream "$APPDIR" "$OUT" >/dev/null)

echo ">> done: $OUT"
echo "   install with: shelly install appimage \"$OUT\""
