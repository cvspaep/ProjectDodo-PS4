# PS4 port status

Last updated: 2026-12-16. Branch: `ps4-wip`.

## Where it stands
The port **runs on a console** (jailbroken PS4). The real package builds, the game shows graphics, and it holds a
stable 30 fps up to the airport with no graphical glitches seen. It is **not playable through** yet: it freezes during
the opening (see Current problems).

Platform layer and Vulkan driver (Mesa RADV on GNM) come from https://github.com/iHaiDeeZ/SMW (see `ps4/smw`).
The renderer is ProjectDodo's own.

## Progress
| Date (2026) | Milestone |
|---|---|
| Dec 10 | Bootstrap pkg, then the runtime ported using SMW's platform layer and RADV driver |
| Dec 11 | Renderer restored, platform layer build errors fixed, `subsdk0` and i18n linked, folder check at startup, `make-pkg.sh` |
| Dec 12 | `NX_PREPARE_GEN_ONLY` (translate only, no zig); `make-pkg.sh` builds the shader tool (.NET 10) |
| Dec 13 | First real `.pkg` built (on Google Colab). Fixes: `ZSTD_NO_TRACE`, `nx.log` moved next to the data, BOM in `config.txt` |
| Dec 14 | **First graphics on the console** |
| Dec 15 | Stable 30 fps to the airport, no glitches; loading freezes found |
| Dec 16 | Hang diagnostics added (`heartbeat.log`, `hang.log`); CI build of `292f3bd` passes |

What was needed to get graphics:
- The data had an extra nested `romfs` folder under `/data/ProjectDodo/extract/romfs/`. The game files must sit
  directly in that folder.
- A shared font must be present: `/data/ProjectDodo/fonts/shared.ttf`.

## Current problems

### 1. Freezes during loading and dialogue (main blocker)
The app stops responding and has to be closed. Seen at:
- the loading screen just before the Timmy and Tommy airport scene (most frequent);
- the Timmy and Tommy dialogue;
- the plane loading screen before the island (twice).

The cause is **unknown**. In a freeze, neither `nx.log` nor the runtime's own watchdog logged anything.
Commit `83b86a0` (build fix in `292f3bd`) adds a watcher thread that uses raw system calls only, to get evidence.
No results from it are recorded yet: it needs a package rebuilt from the current branch.

To collect them:
1. Rebuild and install the package, then play until it freezes.
2. Leave it frozen for at least 2 minutes (stacks are dumped after 5, 15, 45 and 120 s without a new frame), then close it.
3. Copy `heartbeat.log` and `hang.log` from `/data/ProjectDodo/`. The next launch renames them to `*.prev.log`, and the
   one after that overwrites those, so copy them before launching twice.

How to read them:
- `heartbeat.log` stops: the whole process stopped.
- `late=` grows: the whole process is stalling.
- `prevwrite=` grows: the disk is stuck.
- A thread listed in `hang.log` as not answering is stuck in the kernel.

Creating a file named `dump_threads` in `/data/ProjectDodo/` dumps all stacks on demand.

### 2. Startup is unreliable
As of Dec 15 the game opened only after being restarted twice. Cause not investigated.

### 3. Boot screen and quick menu assets are not packaged
Found by reading the code, not checked on the console. The boot screen and the L3 + R3 quick menu load
`/app0/boot/font.bin`, `menu_font.bin` and other assets, but `ps4/build.sh` copies only `eboot.bin`, `icon0.png` and
`version.txt` into the package, and the font files are not in the repo. Expected result: the system splash stays during
boot, and the quick menu and frame counter do not appear. Settings still work through `config.txt`.

### 4. Other known gaps
- No rumble and no file pickers; surround sound is downmixed to stereo.
- SMW's PS4 renderer tweaks (NaN handling, memory residency, speed) are not ported.
- Performance is only tested up to the airport. Tuning has not been done beyond the defaults below.
- The CI package uses stand-in game code: a green build does not show that the game runs.

## Building

### CI (`.github/workflows/ps4.yml`)
Runs on pushes to `main` and `ps4-wip`. It builds with **stand-in game code**, so that package cannot play. On failure
on `ps4-wip`, the error log is pushed to the `ci-log` branch.

### Real package, from your own copy
On Ubuntu 24.04 (about 40 GB free, 16 GB RAM):

    sudo bash ps4/smw/scripts/install-build-deps.sh
    ps4/make-pkg.sh --exefs DIR --romfs DIR [--dlc DIR[:index]]

`DODO_STAGE=prepare` stops after translating the code. With `gen/` already made, skip straight to:

    ps4/build.sh /path/to/gen

### Real package on Google Colab (what is used now)
Kaggle was tried first, but its notebooks stayed queued. The Colab notebook `dodo_ps4_rebuild.ipynb` (not in this repo):
- clones `ps4-wip` using the Colab secret `GH_TOKEN`;
- takes `gen.tgz` (the translated `main`, `sdk` and `subsdk0`, saved from an earlier build) from Drive `MyDrive` or an upload;
- runs `ps4/build.sh` on it and puts the `.pkg` and `acnh.oelf.xz` in `dodo-out`.

Reusing `gen.tgz` skips the slow translation step.

Never upload game files, generated code or the resulting package to this repo or to CI.

## Data folder on the console
    /data/ProjectDodo/analysis/          main.bin, sdk.bin
    /data/ProjectDodo/extract/romfs/     (or romfs/, or romfs.pak)
    /data/ProjectDodo/spirv/             (or spirv.pak)
    /data/ProjectDodo/aoc/               add-on content (optional)
    /data/ProjectDodo/fonts/shared.ttf
    /data/ProjectDodo/config.txt         (optional)

`nx.log` shows at startup whether romfs, spirv, analysis and aoc were found. It does not check the font.

## Settings (`config.txt`)
One `NX_<KEY>=<value>` per line, `#` starts a comment. The runtime's `NX_*` switches work here.

| Key | Default | Notes |
|---|---|---|
| `NX_RENDER_RES` | `1280x720` | Upscaled to 1080p |
| `NX_FSR` | `1` | FidelityFX Super Resolution 1 |
| `NX_PIPELINED` | `1` | CPU does not wait for the GPU at frame end |
| `NX_DYNAMIC_UBO` | `1` | Reuses descriptor sets |
| `NX_PS4_CORES` | `balanced` | Also `pinned`, `spread` |
| `NX_PS4_GPU_FLUSH` | off | Diagnostic for cache coherency problems; slow |
| `NX_MEM_LOW_MB` | `96` | Threshold for the low memory warning |
| `NX_BUTTONS` | Cross confirms | `nintendo` maps by position (Circle = A) |

## Logs (all in `/data/ProjectDodo/`)
| File | Content |
|---|---|
| `nx.log` | Runtime log, including memory use every 30 s |
| `boot-trace.log` | Startup milestones |
| `crash.log` | Host stacks and guest registers after a crash |
| `heartbeat.log` | One line per second: frame count and stall timing |
| `hang.log` | Thread stacks when frames stop |
| `samples.log` | CPU samples, only if `profile.txt` exists |

## Quality options (config.txt)

All are read from `/data/ProjectDodo/config.txt` as `NAME=value`. Scales are rounded to steps of 0.25.

| Option | Values | Effect |
|---|---|---|
| `NX_RENDER_SCALE` | 0.25 .. 2 | the game's render size, as a fraction of 1920x1080 (`NX_RENDER_RES=WxH` wins when set) |
| `NX_SHADOW_SCALE` | 0.25 .. 1 | the shadow maps at that fraction of the game's size (`NX_SHADOWS=off` still skips them) |
| `NX_TEXTURE_SCALE` | 0.25 .. 1 | the world's textures read from a smaller mip level (0.5: second level, 0.25: third) |
| `NX_ANISOTROPY` | 2, 4, 8, 16 | anisotropic filtering (off by default) |
| `NX_DRAW_MERGE` | 1 | runs of similar draws become one instanced draw: fewer commands for the replay thread (experimental on the PS4) |

Render distance and polygon count have no setting: the game decides them in its own code, and the runtime has no hook there yet.
