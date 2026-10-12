#!/bin/sh
# Makes the files CMake generates (asset headers, versioninfo.h, patch notes, language packs) for ndk-build.
# Run from Android.mk; files are only rewritten when their contents change, so an unchanged tree does not rebuild.
set -e

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ROMID=ntsc-final
ASSETS="$ROOT/src/assets/$ROMID"
OUT="$ROOT/src/generated/android"
TMP="$ROOT/src/generated/android-tmp"
STAMP="$OUT/.stamp"
HASH="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"

# Nothing to do when no input is newer than the last run and HEAD is the same
if [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$HASH" ] && \
   [ -z "$(find "$ASSETS" "$ROOT/lang" "$ROOT/tools/assetmgr" "$ROOT/tools/langpack" "$ROOT/patchnotes.txt" "$ROOT/port/include" "$0" -newer "$STAMP" -print -quit)" ]; then
    exit 0
fi

rm -rf "$TMP"
mkdir -p "$TMP" "$OUT"

# Asset headers: the tools write to src/generated/<romid>/ under the working directory
export ROMID
mkdir -p "$TMP/work"
cd "$TMP/work"
for f in "$ASSETS"/lang/*.json; do python3 "$ROOT/tools/assetmgr/mklang" "$f" en --headers-only --romid=$ROMID; done
for f in "$ASSETS"/pads/*.json; do python3 "$ROOT/tools/assetmgr/mkpads" "$f" --headers-only --romid=$ROMID; done
for f in "$ASSETS"/tiles/*.json; do python3 "$ROOT/tools/assetmgr/mktiles" "$f" --headers-only --romid=$ROMID; done
python3 "$ROOT/tools/assetmgr/mkanims" "$ASSETS/animations.json" --headers-only --romid=$ROMID
python3 "$ROOT/tools/assetmgr/mksequences" "$ASSETS/sequences.json" --headers-only --romid=$ROMID
python3 "$ROOT/tools/assetmgr/mktextures" "$ASSETS/textures.json" --headers-only --romid=$ROMID
mv "$TMP/work/src/generated/$ROMID" "$TMP/$ROMID"
rm -rf "$TMP/work"

# versioninfo.h
sed -e "s|@VERSION_TARGET@|android|" -e "s|@VERSION_ARCH@|arm|" -e "s|@VERSION_ROMID@|$ROMID|" \
    -e "s|@VERSION_BUILD@|release|" -e "s|@VERSION_HASH@|$HASH|" -e "s|@VERSION_BRANCH@|android|" \
    -e "s|@VERSION_BINNAME@|libpd_dabs.so|" -e "s|@VERSION_CHANNEL@|stable|" \
    "$ROOT/port/include/versioninfo.h.in" > "$TMP/versioninfo.h"

# patchnotesdata.h: newest entry number and the whole file as bytes
NOTES="$ROOT/patchnotes.txt"
NUM="$(grep -E '^notes +[0-9]+' "$NOTES" | sed -E 's/^notes +([0-9]+).*/\1/' | sort -n | tail -1)"
BYTES="$(od -An -v -tx1 "$NOTES" | tr -s ' \n' ' ' | sed -E 's/ ?([0-9a-f]{2})/0x\1,/g')"
sed -e "s|@PATCHNOTES_NUMBER@|${NUM:-0}|" -e "s|@PATCHNOTES_BYTES@|$BYTES|" \
    "$ROOT/port/include/patchnotesdata.h.in" > "$TMP/patchnotesdata.h"

# Language packs embedded in the binary
python3 "$ROOT/tools/langpack/build.py" --src "$ROOT/lang" --embed "$TMP/langpacks.c" --quiet

# Copy into place only what changed
cd "$TMP"
find . -type f | while read -r f; do
    mkdir -p "$OUT/$(dirname "$f")"
    cmp -s "$f" "$OUT/$f" || cp "$f" "$OUT/$f"
done
rm -rf "$TMP"
echo "$HASH" > "$STAMP"
