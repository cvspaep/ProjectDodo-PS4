#!/usr/bin/env bash
# Package a staged app directory into a PS4 fake-PKG.
#
#   make-pkg.sh <stage-dir> <TITLE_ID> <title> <version XX.YY> <content-label> <out-dir>
#
# <stage-dir> must contain eboot.bin and sce_sys/icon0.png (made by tools/make_emblem.py, never committed); anything else in it
# (assets, ...) is packaged as-is.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OPENORBIS="${OPENORBIS:-/opt/pacbrew/ps4/openorbis}"

STAGE="$(readlink -f "$1")"; TITLE_ID="$2"; TITLE="$3"; VERSION="$4"; LABEL="$5"; OUT="$(readlink -f "$6")"
TOOLS="$OPENORBIS/bin/linux"
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1

[[ "$TITLE_ID" =~ ^[A-Z]{4}[0-9]{5}$ ]] || { echo "TITLE_ID must look like ABCD12345" >&2; exit 1; }
[[ "$VERSION" =~ ^[0-9]{2}\.[0-9]{2}$ ]] || { echo "version must look like 01.00" >&2; exit 1; }
[ -f "$STAGE/eboot.bin" ] || { echo "missing $STAGE/eboot.bin" >&2; exit 1; }
[ -f "$STAGE/sce_sys/icon0.png" ] || { echo "missing $STAGE/sce_sys/icon0.png" >&2; exit 1; }

# No Sony .prx or .sprx goes into the package (docs/ps4-merge-checklist.md): it links only to what the console provides.
[ -z "$(find "$STAGE" -iname '*.prx' -o -iname '*.sprx')" ] || { echo "make-pkg: the stage holds a Sony module (.prx/.sprx); not packaged" >&2; exit 1; }

LABEL="$(printf '%s' "$LABEL" | tr '[:lower:]' '[:upper:]' | tr -cd 'A-Z0-9')"
LABEL="$(printf '%-16s' "${LABEL:0:16}" | tr ' ' '0')"
CONTENT_ID="IV0000-${TITLE_ID}_00-${LABEL}"

SFO="$STAGE/sce_sys/param.sfo"
rm -f "$SFO"
"$TOOLS/PkgTool.Core" sfo_new "$SFO"
set_entry() { "$TOOLS/PkgTool.Core" sfo_setentry "$SFO" "$1" --type "$2" --maxsize "$3" --value "$4" >/dev/null; }
if [ "${SFO_STYLE:-retroarch}" = retroarch ]; then
    # RetroArch for PS4's launch parameters: with the OpenOrbis sample values
    # the shell's Piglet never returns an EGL display (verified by love-ps4).
    set_entry APP_TYPE Integer 4 0
    set_entry ATTRIBUTE Integer 4 0x20814016
    set_entry ATTRIBUTE2 Integer 4 0x6
    set_entry CATEGORY Utf8 4 gde
    set_entry FORMAT Utf8 4 obs
    set_entry SYSTEM_VER Integer 4 0x3fc
else
    # Plain OpenOrbis/PSChrome values (known to launch with the default PAID).
    set_entry APP_TYPE Integer 4 1
    # 0x2: system dialogs (the keyboard) confirm with Cross. Without it they follow the
    # console's region default, which is Circle on some consoles (as Crema and DolphinPS4 Lab)
    set_entry ATTRIBUTE Integer 4 0x2
    set_entry CATEGORY Utf8 4 gd
    set_entry SYSTEM_VER Integer 4 0
fi
set_entry APP_VER Utf8 8 "$VERSION"
set_entry CONTENT_ID Utf8 48 "$CONTENT_ID"
set_entry DOWNLOAD_DATA_SIZE Integer 4 0
set_entry TITLE Utf8 128 "$TITLE"
set_entry TITLE_ID Utf8 12 "$TITLE_ID"
set_entry VERSION Utf8 8 "$VERSION"

rm -f "$STAGE/pkg.gp4"
( cd "$STAGE" && "$TOOLS/create-gp4" -out pkg.gp4 --content-id="$CONTENT_ID" --path . ) >/dev/null
python3 "$(dirname "$0")/gp4-fix-dirs.py" "$STAGE/pkg.gp4" >&2  # folders create-gp4 drops (same name twice)
mkdir -p "$OUT"
# pkg_build: LibOrbisPkg's own build with more room for the PlayGo chunk hashes when there is one (the toolchain's
# stops at "Playgo Chunk hash file was not allocated enough space" past a few GB; scripts/build-pkgtool.sh).
FIXED="${PS4_BUILD_ROOT:-$HOME/smw-build}/tools/pkgtool-fixed/PkgTool.Core"
DOTNET="${PS4_BUILD_ROOT:-$HOME/smw-build}/src/wonder/private/third_party/dotnet"
if [ -x "$FIXED" ] && [ -x "$DOTNET/dotnet" ]; then
    ( cd "$STAGE" && DOTNET_ROOT="$DOTNET" DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 "$FIXED" pkg_build pkg.gp4 "$OUT" ) >/dev/null
else
    ( cd "$STAGE" && "$TOOLS/PkgTool.Core" pkg_build pkg.gp4 "$OUT" ) >/dev/null
fi
rm -f "$STAGE/pkg.gp4"
echo "$OUT/$CONTENT_ID.pkg"
