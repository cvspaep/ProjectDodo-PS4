#!/bin/sh
# Needs OO_PS4_TOOLCHAIN, clang and ld.lld. Output: ps4/out/*.pkg
set -eu
T=$OO_PS4_TOOLCHAIN
B=$T/bin/linux
cd "$(dirname "$0")"
CID=IV0000-DODO00001_00-PROJECTDODO00000
rm -rf out && mkdir -p out/sce_sys/about out/sce_module
cp "$T"/samples/hello_world/sce_sys/about/right.sprx out/sce_sys/about/
cp "$T"/samples/hello_world/sce_sys/icon0.png out/sce_sys/
cp "$T"/samples/hello_world/sce_module/*.prx out/sce_module/
clang --target=x86_64-pc-freebsd12-elf -fPIC -funwind-tables -O2 -Wall -isysroot "$T" -isystem "$T/include" -c main.c -o out/main.o
ld.lld -m elf_x86_64 -pie --script "$T/link.x" --eh-frame-hdr -L"$T/lib" -lc -lkernel -lSceSystemService "$T/lib/crt1.o" out/main.o -o out/dodo.elf
cd out
"$B/create-fself" -in=dodo.elf -out=dodo.oelf --eboot eboot.bin --paid 0x3800000000000011
P="$B/PkgTool.Core"
S=sce_sys/param.sfo
$P sfo_new $S
set_i() { $P sfo_setentry $S $1 --type Integer --maxsize 4 --value $2; }
set_s() { $P sfo_setentry $S $1 --type Utf8 --maxsize $2 --value "$3"; }
set_i APP_TYPE 1; set_i ATTRIBUTE 0; set_i DOWNLOAD_DATA_SIZE 0; set_i SYSTEM_VER 0
set_s APP_VER 8 01.00; set_s VERSION 8 01.00; set_s CATEGORY 4 gd
set_s CONTENT_ID 48 $CID; set_s TITLE 128 "Project Dodo (bootstrap)"; set_s TITLE_ID 12 DODO00001
"$B/create-gp4" -out pkg.gp4 --content-id=$CID --files "eboot.bin sce_sys/about/right.sprx sce_sys/param.sfo sce_sys/icon0.png $(echo sce_module/*.prx)"
$P pkg_build pkg.gp4 .
