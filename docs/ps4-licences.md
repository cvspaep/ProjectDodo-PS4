# PS4 files: where they come from and their licences

| Files | Origin | Licence |
|---|---|---|
| `runtime/src/platform_ps4.cpp`, `memguard_ps4.cpp`, `runtime/src/ps4/*` | written for this project, using the platform layers of Resonance, DolphinPS4, M33 and Crema (ShiroKlein) | MIT |
| `ps4/smw/port/mesa/ac_ps4_drm.c` | Mesa's RADV winsys as ported to the PS4 GPU in Crema | MIT |
| `ps4/smw/port/ps4_*.c*`, `ps4_crt1.S` | PS4 runtime (heap, crash and hang logs, thread placement) from Resonance, DolphinPS4, M33 and Crema | MIT |
| `ps4/smw/port/third_party/dlmalloc/malloc.c` | dlmalloc, Doug Lea | CC0 / MIT-style, notice at the top of the file |
| `ps4/smw/port/third_party/turbojpeg/turbojpeg.h` | libjpeg-turbo (header only) | BSD-3-Clause |
| `ps4/smw/toolchain/*`, `libc-overlay/*` | love-ps4 (Mari0) setup, by way of Resonance, DolphinPS4 and Crema; patched OpenOrbis C headers | the origin's terms (the OpenOrbis headers: their own licence) |
| OpenOrbis toolchain, PacBrew packages | downloaded at build time (`ps4/toolchain.lock` pins each file), not in the repository | GPL-3.0 toolchain; libraries under their own terms |
| clang/LLVM, libc++ | downloaded at build time | Apache-2.0 WITH LLVM-exception |
| Vulkan-Headers | downloaded at build time | Apache-2.0 / MIT |
| Fredoka (boot screen, menu) | generated into the package by `tools/ps4/make_boot_assets.py` | SIL OFL 1.1 |

No Sony `.prx`/`.sprx` is in the repository or the package scripts, and no game art or binary asset is committed
(`ps4/make_icon.py` and `tools/ps4/make_boot_assets.py` draw them at build time). Full credits: `ps4/smw/CREDITS.md`.
