# PS4 port status

The pkg built here is a **bootstrap only**. It installs, checks `/data/ProjectDodo/`, writes `boot.log` and shows a
notification. It does not run the game.

## Data folder
    /data/ProjectDodo/exefs/{main,sdk,subsdk0}
    /data/ProjectDodo/romfs/

Use only files from your own copy. Never commit them or upload them to CI.

## Still to port
1. Graphics: the NVN layer targets Vulkan, which the PS4 lacks. Needs a GNM backend and a shader translator to GCN.
2. Platform layer: memory at fixed addresses, threads, audio, pad (new `platform_ps4.cpp`).
3. Game code: recompiled C++ must be built locally from your own files and linked into the eboot.
4. Dependencies: SDL3, mbedTLS, zstd and video decoding for OpenOrbis.
5. Performance: untested. The PS4 CPU is far slower than the PCs this project was measured on.
