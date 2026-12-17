# Project Dodo on PS4 (experimental)

A jailbroken console only. The package holds **no game code**: the game's code is a module you build from your own copy.

1. On your computer, make the game folder with `acnh_prepare --gen-only --keep-gen` (from your own ExeFS/RomFS).
2. `ps4/build.sh`: the player package (shareable; nothing of the game in it). Install it on the console.
3. `ps4/build-game-prx.sh <game folder>`: adds `game/ps4-x64/acnh_game.prx` to the folder.
4. Copy `romfs.pak`, `spirv.pak` and `game/ps4-x64/` to `/data/ProjectDodo/` on the console.

The module and the folder hold the game's code and data: for your own console, never shared or uploaded.
`ps4/build.sh <gen folder>` still builds the old way (game code inside the package): your console only.
