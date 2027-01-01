#!/bin/sh
# Checks a built AppImage on an arm64 Linux machine, with no game and no screen: what it carries loads and runs there.
#   ./check.sh [folder of build.sh's output]     default: dist
set -e
cd "${1:-dist}"; sha256sum -c ./*.sha256
set -- "$PWD"/PeanutsNative-*-aarch64.AppImage; [ $# = 1 ] || { echo "[RED] not one AppImage here"; exit 1; }
list=$PWD/games.tsv; app=$1; chmod +x "$app"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cd "$T"
"$app" --appimage-extract >/dev/null; R=$T/squashfs-root; P=$R/usr/share/peanutsnative/packer
cmp "$list" "$R/usr/share/peanutsnative/games.tsv"
"$R/AppRun" --list | sort > hosts; grep -v '^#' "$list" | cut -f1 | sort > games
[ "$(wc -l < games)" -gt 200 ] && [ -z "$(comm -13 hosts games)" ] || { echo "[RED] games.tsv lists games --list does not"; exit 1; }
echo "games: $(wc -l < games)"
"$P/python/bin/python3" -B - "$P" <<'PY'
import ctypes, glob, importlib.util, sys
p = sys.argv[1]
import capstone, lz4.frame
for f in sorted(glob.glob(p + '/lib/*.so')): ctypes.CDLL(f); print('loads:', f[len(p) + 1:])
for f in sorted(glob.glob(p + '/src/.build/pymod/*.so')):
    s = importlib.util.spec_from_file_location(f.rsplit('/', 1)[1].split('.')[0], f); s.loader.exec_module(importlib.util.module_from_spec(s)); print('imports:', s.name)
PY
# the programs: every library they need is found
for b in "$P/bin/nximport_cli" "$P/src/.build/ooz/unoodle" "$R/usr/bin/nxhost_generic"; do
  LD_LIBRARY_PATH=$R/usr/lib/sdl3 ldd "$b" > ldd.out; ! grep 'not found' ldd.out || { echo "[RED] $b"; exit 1; }
done
# and they start: with nothing to do they end by themselves with an error of their own, not a signal or a failed start (126 and up)
for b in "$P/bin/nximport_cli" "$R/usr/bin/nxhost_generic"; do
  rc=0; HOME=$T LD_LIBRARY_PATH=$R/usr/lib/sdl3 timeout 20 "$b" > start.out 2>&1 || rc=$?
  [ $rc -lt 124 ] || { echo "[RED] $b: status $rc"; tail -5 start.out; exit 1; }; echo "starts: ${b##*/} (status $rc)"
done
# Prepare runs as far as it can without a game: to the missing keys
: > game.nsp; out=$(HOME=$T NX_KEYS=$T/none "$R/AppRun" --prepare game.nsp 2>&1) && { echo "[RED] Prepare took an empty file"; exit 1; }
case "$out" in *"No prod.keys"*) echo "prepare: starts" ;; *) echo "[RED] Prepare: $out"; exit 1 ;; esac
