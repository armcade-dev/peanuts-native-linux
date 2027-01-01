# Peanuts Native: sourced by the staged build-appimage.sh (linux/peanuts/build-appimage.sh adds the line) once the hosts are in $APPDIR/usr/bin.
# With the generic host (linux/build.sh generic → nxhost_generic: Peanuts' NX_GENERIC_HOST, no title compiled in) every Switch 1 title of games gets
#   usr/share/peanutsnative/profiles/<ID>.profile.bin and <ID>.seed   (engine/peanuts/profile/gen_runtime_profile.py, as app/build.gradle's nxGenericProfiles)
#   usr/bin/nxhost_<ID>                                               a two-line script: DM_PROFILE_PATH / DM_PROFILE_SEED for that title, then nxhost_generic
# so Banana Native's AppRun and game window, which start usr/bin/nxhost_<ID> for a game, run every title through the one host unchanged.
# PN_TITLES: the title IDs (default: every games/01* profile the generator accepts; Switch 2 titles, 04*, are not this AppImage's).
if [ -x "$APPDIR/usr/bin/nxhost_generic" ]; then
  PRO="$APPDIR/usr/share/peanutsnative/profiles"; mkdir -p "$PRO"
  GEN="$ROOT/engine/peanuts/profile/gen_runtime_profile.py"
  python3 "$GEN" check-all >/dev/null || { echo "[RED] gen_runtime_profile.py check-all failed: a profile key the generic host does not know"; exit 1; }
  n=0; skip=
  for id in ${PN_TITLES:-$(cd "$ROOT/games" && ls -d 01* | grep -E '^[0-9A-F]{16}$')}; do
    if python3 "$GEN" profile "$id" "$PRO/$id.profile.bin" >/dev/null 2>&1 && python3 "$GEN" seed "$id" "$PRO/$id.seed" >/dev/null 2>&1; then
      printf '#!/bin/sh\n# %s through the generic host (linux/peanuts/pn_appdir.sh)\nD=$(dirname "$0"); export DM_PROFILE_PATH="${DM_PROFILE_PATH:-$D/../share/peanutsnative/profiles/%s.profile.bin}" DM_PROFILE_SEED="${DM_PROFILE_SEED-$D/../share/peanutsnative/profiles/%s.seed}"\nexec "$D/nxhost_generic" "$@"\n' "$id" "$id" "$id" > "$APPDIR/usr/bin/nxhost_$id"
      chmod +x "$APPDIR/usr/bin/nxhost_$id"; n=$((n + 1))
    else rm -f "$PRO/$id.profile.bin" "$PRO/$id.seed"; skip="$skip $id"; fi
  done
  echo "generic host: $n titles${skip:+; no profile made for:$skip}"
fi
# The host's debug information, five sixths of it, goes to a file of its own beside the AppDir: gdb and addr2line find it by its name
if [ -x "$APPDIR/usr/bin/nxhost_generic" ]; then
  . "$ROOT/linux/common.sh"
  nx_run "set -e; cd '${APPDIR#"$ROOT"/}/usr/bin'; d=../../../nxhost_generic.debug
    llvm-objcopy --only-keep-debug --compress-debug-sections=zlib nxhost_generic \$d
    llvm-objcopy --strip-debug --add-gnu-debuglink=\$d nxhost_generic" || { echo "[RED] the host's debug information was not split"; exit 1; }
fi
# The packer, whole (linux/peanuts/pack-tools.sh): Prepare downloads and installs nothing. -a: with other file times the packer would
# build its helpers again, which a device cannot
mkdir -p "$APPDIR/usr/share/peanutsnative"
cp -a "$ROOT/linux/build/pack-tools/arm64" "$APPDIR/usr/share/peanutsnative/packer"
python3 -B "$ROOT/linux/peanuts/games_list.py" "$APPDIR" > "$APPDIR/usr/share/peanutsnative/games.tsv" || { echo "[RED] the list of games was not made"; exit 1; }
# Licences, and where the source is (SOURCE and THIRD-PARTY-NOTICES.md: written by the repository that builds this)
DOC="$APPDIR/usr/share/doc/peanutsnative"; mkdir -p "$DOC"
cp "$ROOT/app/NOTICE.md" "$DOC/"; cp "$ROOT/third_party/zerofg/LICENSE" "$DOC/Apache-2.0.txt"; cp "$ROOT/linux/build/sdl3/src/LICENSE.txt" "$DOC/SDL3.txt"
if [ "${NX_NO_FFMPEG:-0}" != 1 ]; then FF=$("$ROOT/linux/build-ffmpeg.sh"); cp "$ROOT/${FF%/out}/src/COPYING.LGPLv2.1" "$DOC/FFmpeg-LGPL-2.1.txt"; fi
for f in SOURCE THIRD-PARTY-NOTICES.md; do [ ! -f "$ROOT/linux/peanuts/$f" ] || cp "$ROOT/linux/peanuts/$f" "$DOC/"; done
