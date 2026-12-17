#!/usr/bin/env bash
# PacBrew's OpenOrbis toolchain packages (every ps4-openorbis-* package of its pacman repository: clang 12, ld.lld,
# create-fself, create-gp4, PkgTool, the OpenOrbis headers and libc), unpacked into <root>/opt/pacbrew without pacman.
# Pinned: every package must be listed in pacbrew.lock (file name + SHA-256, committed next to this script's
# toolchain files) and match it. The repository's own database is never trusted for a checksum.
#   fetch-pacbrew.sh [root, default /]            install the pinned packages (needs write access to <root>/opt)
#   fetch-pacbrew.sh --write-lock                 a maintainer's step: write pacbrew.lock from the repository's
#                                                 current database; review the diff before committing it
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LOCK="$HERE/../toolchain/pacbrew.lock"
REPO="${PACBREW_REPO:-https://pacman.mydedibox.fr/pacbrew/packages}"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
field() { awk -v k="%$2%" '$0 == k { getline; print; exit }' "$1/desc"; }

if [ "${1:-}" = "--write-lock" ]; then
    curl -fsSL "$REPO/pacbrew.db" -o "$T/pacbrew.db"
    mkdir -p "$T/db" && tar -xf "$T/pacbrew.db" -C "$T/db"
    : > "$LOCK"
    for d in "$T"/db/ps4-openorbis-*/; do
        f="$(field "$d" FILENAME)"
        curl -fsSL "$REPO/$f" -o "$T/$f"
        echo "$(sha256sum "$T/$f" | cut -d' ' -f1)  $f" >> "$LOCK"   # hashed from the file itself
        rm -f "$T/$f"
    done
    echo "wrote $LOCK ($(wc -l < "$LOCK") packages)"
    exit 0
fi

ROOT="${1:-/}"
[ -s "$LOCK" ] || { echo "pacbrew: $LOCK is missing; a maintainer creates it with: $0 --write-lock" >&2; exit 1; }
while read -r sum f; do
    echo "pacbrew: $f"
    curl -fsSL "$REPO/$f" -o "$T/$f"
    echo "$sum  $T/$f" | sha256sum -c --quiet - || { echo "pacbrew: $f does not match pacbrew.lock" >&2; exit 1; }
    tar -xf "$T/$f" -C "$ROOT" --exclude=.PKGINFO --exclude=.MTREE --exclude=.BUILDINFO --exclude=.INSTALL
    rm -f "$T/$f"
done < "$LOCK"
