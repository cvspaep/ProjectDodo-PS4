#!/usr/bin/env bash
# Builds the PS4 package on Ubuntu 24.04. First, once: sudo bash ps4/smw/scripts/install-build-deps.sh
#   ps4/build.sh                      stand-in game code (checks that the runtime builds; the pkg cannot play)
#   ps4/build.sh /path/to/acnh/gen    code recompiled from your own copy
# Output: ps4/out/*.pkg. A package built from real game code is for your console only: never share or upload it.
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
[ -d "$VKH" ] || git clone -q --depth 1 --branch v1.4.357 https://github.com/KhronosGroup/Vulkan-Headers "$VKH"

GEN="${1:-}"
if [ -z "$GEN" ]; then
    python3 "$ROOT/tools/make_fake_gen.py" "$PS4_BUILD_ROOT/stand-in" 4
    GEN="$PS4_BUILD_ROOT/stand-in/gen"
fi

source "$HERE/smw/scripts/ps4-env.sh"
B="$PS4_BUILD_ROOT/build/dodo"
ps4_cmake -S "$ROOT" -B "$B" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$HERE/smw/toolchain/ps4-smw.cmake" \
    -DCMAKE_PROJECT_SwitchGamesRecomp_INCLUDE="$HERE/smw/toolchain/ps4-love-style.cmake" \
    -DPS4_PAID=0x3800000000000035 -DPS4_MESA_BUILD="$PS4_BUILD_ROOT/build/mesa" \
    -DNX_PS4=ON -DNX_GAME=acnh -DNX_GEN_DIR="$GEN" -DNX_VULKAN_INCLUDE="$VKH/include"
ninja -C "$B" -k 0 -j "${JOBS:-$(nproc)}"

STAGE="$PS4_BUILD_ROOT/stage"
rm -rf "$STAGE" "$HERE/out"
mkdir -p "$STAGE/sce_sys" "$HERE/out"
cp "$B/acnh_eboot/eboot.bin" "$STAGE/"
cp "$HERE/sce_sys/icon0.png" "$STAGE/sce_sys/"
# the boot screen and quick menu pictures (tools/ps4/make_boot_assets.py of the original project): -> /app0/boot
[ -z "${DODO_BOOT_DIR:-}" ] || { mkdir -p "$STAGE/boot" && cp "$DODO_BOOT_DIR"/*.rgba "$DODO_BOOT_DIR"/*.bin "$STAGE/boot/"; }
echo 00.01 > "$STAGE/version.txt"
SFO_STYLE=plain NO_RIGHT_SPRX=1 DOLPHIN_PS4_MODULES_DIR=/nonexistent \
    bash "$HERE/smw/scripts/make-pkg.sh" "$STAGE" DODO00001 "Project Dodo" 00.01 PROJECTDODO "$HERE/out"
