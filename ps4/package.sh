#!/usr/bin/env bash
# Builds the PS4 package from the translator's output: package.sh <out>/gen  (acnh_prepare --ps4 runs it).
# Ubuntu 24.04 or WSL 2; the first run installs the build tools (sudo) and downloads the toolchain.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
GEN="${1:?usage: package.sh <gen folder>}"
[ -d "$GEN" ] || { echo "package.sh: $GEN is not a folder" >&2; exit 2; }
if ! command -v create-fself >/dev/null 2>&1 && [ ! -x "${PS4_BUILD_ROOT:-$HOME/dodo-ps4}/toolchain/bin/create-fself" ]; then
    bash "$HERE/smw/scripts/install-build-deps.sh"
fi
bash "$HERE/build.sh" "$GEN"
echo "PS4 package: $(ls "$HERE"/out/*.pkg)"
echo "Copy analysis/, spirv.pak (or spirv/), romfs.pak (or romfs/) and aoc/ from the folder above gen/ to /data/ProjectDodo/ on the console."
