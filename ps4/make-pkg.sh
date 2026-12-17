#!/usr/bin/env bash
# One command, on a PC with Ubuntu 24.04 (WSL works): your extracted game -> a PS4 package with the game's code in it.
#   ps4/make-pkg.sh --exefs DIR --romfs DIR [--dlc DIR[:index]] [--work DIR]
# 1. acnh_prepare recompiles exefs to C++ (gen/), converts the shaders, prepares the data folder (work/game/)
#    (no library for the PC: NX_PREPARE_GEN_ONLY, so no zig needed)
# 2. ps4/build.sh compiles that C++ into the PS4 app and packages it (ps4/out/*.pkg)
# Then: install the pkg on the PS4 and copy work/game/{analysis,spirv*,romfs*,aoc} to /data/ProjectDodo/.
# Needs about 40 GB free and 16 GB RAM. Both outputs hold the game: keep them to yourself.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/.."
WORK="$HOME/dodo-work"; ARGS=()
while [ $# -gt 0 ]; do case "$1" in --work) WORK="$2"; shift 2;; *) ARGS+=("$1"); shift;; esac; done
[ ${#ARGS[@]} -gt 0 ] || { sed -n 2,8p "$0"; exit 64; }
sudo apt-get install -y cmake ninja-build clang lld python3 libsdl3-dev libvulkan-dev 2>/dev/null || true
mkdir -p "$WORK/host"
cmake -S "$ROOT" -B "$WORK/host" -G Ninja -DNX_GAME=acnh -DCMAKE_BUILD_TYPE=Release
ninja -C "$WORK/host" acnh_prepare
# the shader converter (.NET 10, built to one native program: tools/build_shader_tool.py)
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
if ! command -v dotnet >/dev/null || ! dotnet --list-sdks | grep -q '^10\.'; then
  curl -sSfL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
  bash /tmp/dotnet-install.sh --channel 10.0 --install-dir "$HOME/.dotnet"
  export DOTNET_ROOT="$HOME/.dotnet" PATH="$HOME/.dotnet:$PATH"
fi
sudo apt-get install -y zlib1g-dev 2>/dev/null || true
python3 "$ROOT/tools/build_shader_tool.py" linux-x64 "$WORK/shader-tool"
NX_PREPARE_GEN_ONLY=1 NX_PREPARE_KEEP_GEN=1 "$(find "$WORK/host" -name acnh_prepare -type f | head -1)" "${ARGS[@]}" --out "$WORK/game" --platforms linux-x64 --shader-tool "$WORK/shader-tool/spirv_harness"
if [ "${DODO_STAGE:-all}" = prepare ]; then echo "Stage 1 done: gen/ and the data folder are in $WORK/game"; exit 0; fi
bash "$HERE/build.sh" "$WORK/game/gen"
echo "Package: $(ls "$HERE"/out/*.pkg). Data to copy to /data/ProjectDodo/: $WORK/game (without gen/ and game/)"
