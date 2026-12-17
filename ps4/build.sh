#!/usr/bin/env bash
# Builds the PS4 package on Ubuntu 24.04. First, once: sudo bash ps4/smw/scripts/install-build-deps.sh
#   ps4/build.sh                      the player alone: no game code in it (shareable). It loads the game's module
#                                     (game/ps4-x64/acnh_game.prx) and files from the game folder: ps4/build-game-prx.sh
#   ps4/build.sh /path/to/acnh/gen    old way: your own game code compiled into the package
# Output: ps4/out/*.pkg. A package with game code in it is for your console only: never share or upload it.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
export PS4_BUILD_ROOT="${PS4_BUILD_ROOT:-$HOME/dodo-ps4}"
export PS4_SYSROOT="$PS4_BUILD_ROOT/sysroot"
mkdir -p "$PS4_BUILD_ROOT"/{build,third_party}

SDK_URL=https://github.com/iHaiDeeZ/SMW/releases/download/sdk-1/SMW-PS4-SDK-1.tar.xz
SDK_SHA256=15e7927cb01fa877c04ef59beca33907cb7fe3d39b035e3e296661c3a0f2e026
if [ ! -d "$PS4_BUILD_ROOT/build/mesa" ]; then
    T="$(mktemp -d)"
    curl -fsSL "$SDK_URL" -o "$T/sdk.tar.xz"
    echo "$SDK_SHA256  $T/sdk.tar.xz" | sha256sum -c -
    tar -C "$T" -xJf "$T/sdk.tar.xz"
    rm -rf "$PS4_SYSROOT"
    mv "$T/smw-ps4-sdk/sysroot" "$PS4_SYSROOT"
    mv "$T/smw-ps4-sdk/build/mesa" "$PS4_BUILD_ROOT/build/mesa"
    rm -rf "$T"
fi
VKH="$PS4_BUILD_ROOT/third_party/Vulkan-Headers"
# v1.4.357, pinned by commit
VKH_COMMIT=e3b1eec08173d6b825cd3ac88c885a63b621504a
if [ ! -d "$VKH" ]; then
    git clone -q --depth 1 --branch v1.4.357 https://github.com/KhronosGroup/Vulkan-Headers "$VKH"
    [ "$(git -C "$VKH" rev-parse HEAD)" = "$VKH_COMMIT" ] || { echo "Vulkan-Headers: not the pinned commit" >&2; rm -rf "$VKH"; exit 1; }
fi

GEN="${1:-}"
if [ -z "$GEN" ]; then
    FROM_FOLDER=ON
    GEN="$PS4_BUILD_ROOT/no-gen"; mkdir -p "$GEN"   # empty: the player alone, as the release jobs build it
else
    FROM_FOLDER=OFF
    echo "NOTE: game code compiled into this package: for your own console only, never share it." >&2
fi

source "$HERE/smw/scripts/ps4-env.sh"
B="$PS4_BUILD_ROOT/build/dodo"
ps4_cmake -S "$ROOT" -B "$B" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$HERE/smw/toolchain/ps4-smw.cmake" \
    -DCMAKE_PROJECT_SwitchGamesRecomp_INCLUDE="$HERE/smw/toolchain/ps4-love-style.cmake" \
    -DPS4_PAID=0x3800000000000035 -DPS4_MESA_BUILD="$PS4_BUILD_ROOT/build/mesa" \
    -DNX_PLATFORM=ps4 -DNX_GAME_FROM_FOLDER=$FROM_FOLDER -DNX_GAME=acnh -DNX_GEN_DIR="$GEN" -DNX_VULKAN_INCLUDE="$VKH/include"
ninja -C "$B" -k 0 -j "${JOBS:-$(nproc)}"

STAGE="$PS4_BUILD_ROOT/stage"
rm -rf "$STAGE" "$HERE/out"
mkdir -p "$STAGE/sce_sys" "$HERE/out"
cp "$B/acnh_eboot/eboot.bin" "$STAGE/"
python3 -I "$HERE/../tools/ps4/make_boot_assets.py" --out "$STAGE/boot"
python3 -I "$HERE/../tools/ps4/make_icon0.py" "$STAGE/sce_sys/icon0.png"
mkdir -p "$STAGE/assets/fonts" && cp "$HERE/../assets/fonts/OFL-Nunito.txt" "$STAGE/assets/fonts/"
echo 00.01 > "$STAGE/version.txt"
SFO_STYLE=plain \
    bash "$HERE/smw/scripts/make-pkg.sh" "$STAGE" DODO00001 "Project Dodo" 00.01 PROJECTDODO "$HERE/out"
