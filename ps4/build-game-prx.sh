#!/usr/bin/env bash
# Builds the game's code as a PS4 module from your own game folder, on your computer (Ubuntu 24.04, as build.sh):
#   ps4/build-game-prx.sh <game folder>
# <game folder> is what acnh_prepare made from your own ExeFS/RomFS with `--gen-only --keep-gen`: it holds gen/, romfs.pak
# and spirv.pak. This adds <game folder>/game/ps4-x64/acnh_game.prx. Copy the folder to the console, to /data/ProjectDodo
# (romfs.pak, spirv.pak, game/ps4-x64/acnh_game.prx), and run the package built by ps4/build.sh. The module holds the
# game's code: it is made for your own console, and never shared or uploaded.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
FOLDER="$(readlink -f "${1:?usage: build-game-prx.sh <game folder>}")"
[ -d "$FOLDER/gen/main" ] || { echo "no $FOLDER/gen/main: run acnh_prepare --gen-only --keep-gen on your game folder" >&2; exit 1; }
export PS4_BUILD_ROOT="${PS4_BUILD_ROOT:-$HOME/dodo-ps4}"
export PS4_SYSROOT="$PS4_BUILD_ROOT/sysroot"
VKH="$PS4_BUILD_ROOT/third_party/Vulkan-Headers"
[ -d "$VKH" ] || { echo "run ps4/build.sh once first (it fetches the pinned SDK and headers)" >&2; exit 1; }
source "$HERE/smw/scripts/ps4-env.sh"
B="$PS4_BUILD_ROOT/build/dodo-prx"
ps4_cmake -S "$ROOT" -B "$B" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$HERE/smw/toolchain/ps4-smw.cmake" \
    -DCMAKE_PROJECT_SwitchGamesRecomp_INCLUDE="$HERE/smw/toolchain/ps4-love-style.cmake" \
    -DPS4_PAID=0x3800000000000035 -DPS4_MESA_BUILD="$PS4_BUILD_ROOT/build/mesa" \
    -DNX_PLATFORM=ps4 -DNX_GAME_FROM_FOLDER=ON -DNX_GAME=acnh -DNX_GEN_DIR="$FOLDER/gen" -DNX_VULKAN_INCLUDE="$VKH/include"
ninja -C "$B" -j "${JOBS:-$(nproc)}" acnh_prx
mkdir -p "$FOLDER/game/ps4-x64"
cp "$B/acnh_prx/acnh_game.prx" "$FOLDER/game/ps4-x64/"
echo "wrote $FOLDER/game/ps4-x64/acnh_game.prx"
