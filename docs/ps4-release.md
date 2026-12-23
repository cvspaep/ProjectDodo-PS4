# PS4: releases

## No public `.pkg`

The PS4 package holds the game's recompiled code (`gen/`, built into `eboot.bin`) and is made from the player's own copy of
the game, so it is never published: **public releases carry no PS4 `.pkg`.** The player makes theirs on their own computer with
the translator they already use:

```
acnh_prepare --exefs <ExeFS> --romfs <RomFS> [--dlc <aoc>] --out <folder> --ps4
```

`--ps4` prepares the data folder as usual, keeps the recompiled C++ (`gen/`), builds no library for the computer, and then builds
the PS4 package with `ps4/package.sh` (found next to the program, or in `NX_PS4_DIR`). `--no-pkg` stops after the data folder.
The package step needs Ubuntu 24.04 or WSL 2 on Windows (`wsl` is called for it); the first run installs the build tools (sudo)
and downloads the toolchain, which takes a while. The result is `ps4/out/*.pkg`; install it, and copy `analysis/`, `spirv.pak`
(or `spirv/`), `romfs.pak` (or `romfs/`) and `aoc/` from the output folder to `/data/ProjectDodo/` on the console.

What a release archive needs for this: the `ps4/` folder next to `acnh_prepare` (scripts, toolchain files, the PS4 platform
sources it compiles). It holds no game, no Sony file and no binary asset (`docs/ps4-licences.md`).

## Beta, unstable

The first PS4 support is labelled **BETA, UNSTABLE** wherever it shows: the release notes' first line, the GitHub pre-release
tick, the startup menu's notice, the version `0.1.0-beta.1`. The notes must say: needs a jailbroken console; about 20-30 fps; it
freezes now and then (mostly on loading screens); logs to attach: `/data/ProjectDodo/nx.log`, `heartbeat.log`, `hang.log`.

## Startup menu

When the app opens (before the game loads), as in the PC version's launcher:

- **Start game**
- **Settings**: render resolution, upscaling (FSR 1), shadow resolution, texture quality, merge draw calls, frame counter, CPU cores,
  controls. Saved to `/data/ProjectDodo/config.txt` and applied at once; a change of the CPU core layout starts the app again once.
- **Exit**

`NX_PS4_STARTUP_MENU=0` in `config.txt` skips it. Without a controller the game starts after 20 s. Code: `runtime/src/ps4/ps4_menu.cpp`
(`startup_menu`), drawn on the boot screen's buffers (`ps4_boot_screen.cpp` pauses meanwhile).

## Branches

Work goes to **`next`** by pull request (small ones: toolchain, platform files with CMake, graphics driver, packaging, CI).
The maintainer merges `next` into `main`, and releases come from `main`. Do not push to `main`; do not touch `build.yml` or
`discord-guard.yml` (the PS4's CI is `.github/workflows/experimental.yml`, read-only, `continue-on-error`). The release
archives are made by the maintainer's packaging (`build.yml`): the `ps4/` folder has to be added there.

## Logo

`assets/logo-v2/`: `mark.svg` (the square mark), `logo.svg` and `logo-dark.svg` (mark and wordmark, drawn from shapes and the
Nunito Bold outlines, SIL OFL). A dodo of our own; no Animal Crossing motif.

## Quality options (`/data/ProjectDodo/config.txt`, or the startup menu's Settings)

`NAME=value`; scales are rounded to steps of 0.25.

| Option | Values | Effect |
|---|---|---|
| `NX_RENDER_SCALE` | 0.25 .. 2 | the render size as a fraction of 1920x1080 (`NX_RENDER_RES=WxH` wins when set) |
| `NX_SHADOW_SCALE` | 0.25 .. 1 | the shadow maps at that fraction of the game's size (`NX_SHADOWS=off` still skips them) |
| `NX_TEXTURE_SCALE` | 0.25 .. 1 | the world's textures read from a smaller mip level (0.5: second level, 0.25: third) |
| `NX_DRAW_MERGE` | 1 | runs of similar draws become one instanced draw: fewer commands for the replay thread (experimental on the PS4) |
| `NX_PS4_STARTUP_MENU` | 0 | skip the startup menu |

Render distance and polygon count have no setting: the game decides them in its own code.
