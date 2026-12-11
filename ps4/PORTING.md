# PS4 port status (work in progress, not yet run on a console)

Platform layer and Vulkan driver (Mesa RADV on GNM) come from https://github.com/iHaiDeeZ/SMW (see ps4/smw).
The renderer itself is ProjectDodo's own, unchanged.

## Building
The workflow builds with **stand-in game code**: it only proves the runtime builds, that package cannot play.
For a playable package, build on your own Ubuntu 24.04 with code recompiled from your own copy:

    sudo bash ps4/smw/scripts/install-build-deps.sh
    ps4/build.sh /path/to/private/acnh/gen

Never upload your game files, generated code or the resulting package.

## Data folder on the console
Copy the data folder your PC setup prepared into `/data/ProjectDodo/`:

    /data/ProjectDodo/analysis/
    /data/ProjectDodo/extract/romfs/   (or romfs/)
    /data/ProjectDodo/spirv/

Logs: `nx.log`, `boot-trace.log`, `crash.log` in the same folder.

## Known gaps
- No rumble, no file pickers, surround sound is downmixed to stereo.
- SMW's PS4 renderer tweaks (NaN handling, memory residency, speed) are not ported.
- Performance is untested.
