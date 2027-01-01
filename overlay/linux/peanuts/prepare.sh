#!/bin/sh
# Prepares a game with what the AppImage carries (linux/peanuts/pack-tools.sh): no window, no download, nothing installed.
#   prepare.sh <game file> [update or DLC file ...]
# The game file: a .nup, or the .nsp .xci .nsz .xcz of a game (with its updates and add-ons), of which the .nup is made first, with your own prod.keys
# (NX_KEYS, default ~/.switch/prod.keys), in PN_NUP_DIR (default ~/Games/PeanutsNative).
# The pack goes to PN_PACKS/<title ID> (default ~/Games/PeanutsNative/packs), in the place of an older one only when it is complete (pack_swap.py).
# Standard output: "progress <n> <of>" (shaders) and "stage: <step>" lines, and "done: <pack folder>"; messages go to standard error.
# PN_WINDOW=1: a zenity progress window instead of the lines
# Exit status: 0 with the pack in place, 1 on a failure, 75 when a signal stopped it, which ends all it had started (pack_run.py)
# A signal to this shell alone is passed on to pack_run.py, which ends all it started; one that comes before is a note that it is not to be started
stop=; pr=; trap 'stop=1; [ -z "$pr" ] || kill -TERM "$pr" 2>/dev/null' TERM INT HUP
stopped() { echo "Preparing stopped. The game keeps its current pack." >&2; exit 75; }
T=$(cd "$(dirname "$0")" && pwd); S="$T/src"; PY="$T/python/bin/python3"
die() { echo "$*" >&2; exit 1; }
full() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s\n' "$PWD/$1" ;; esac; }
[ $# -gt 0 ] || { sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
for f in "$@"; do [ -f "$f" ] || die "Game file not found: $f"; done
if pgrep -f "[u]sr/bin/nxhost_" >/dev/null; then die "A game is running. Close it first: preparing needs the memory."; fi
export PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1; unset PYTHONPATH PYTHONHOME
L="${XDG_DATA_HOME:-$HOME/.local/share}/peanutsnative/packer"; mkdir -p "$L" || exit 1
exec 8>"$L/lock"   # (one Prepare at a time; the packer inherits it, so it holds for as long as anything of it runs)
"$PY" -c 'import fcntl; fcntl.flock(8, fcntl.LOCK_EX | fcntl.LOCK_NB)' 2>/dev/null || { [ -z "$stop" ] || stopped; die "A game is already being prepared."; }
n=$#; while [ $n -gt 0 ]; do f=$(full "$1"); shift; set -- "$@" "$f"; n=$((n - 1)); done

# The title ID: of a .nup the one in its name, else the base game's as the importer reads it
NUPS="${PN_NUP_DIR:-$HOME/Games/PeanutsNative}"; KEYS="${NX_KEYS:-$HOME/.switch/prod.keys}"
case "$1" in
  *.[nN][uU][pP]) ID=$(basename "$1" | sed -n 's/.*\[\([0-9A-Fa-f]\{16\}\)\].*/\1/p' | tr a-f A-F)
    [ -n "$ID" ] || die "$(basename "$1"): its name has no [title ID] (16 hexadecimal digits in square brackets)." ;;
  *) [ -f "$KEYS" ] || die "No prod.keys at $KEYS: a .nsp or .xci needs the keys of your own console (NX_KEYS names another file)."
    echo "stage: reading the game file"
    ID=$("$T/bin/nximport_cli" --keys "$KEYS" probe "$@" | sed -n 's/^ *title [0-9A-Fa-f]* *app \([0-9A-Fa-f]\{16\}\) *kind base .*/\1/p' | sort -u | tr a-f A-F)
    [ -z "$stop" ] || stopped
    case "$ID" in "") die "No base game in $(basename "$1")." ;; *[!0-9A-F]*) die "Several games in these files: prepare one at a time." ;; esac ;;
esac
# (a collection, whose program 0 has no profile, is packed as several packs: not done here yet)
[ -f "$S/games/$ID/game.tsv" ] || die "Peanuts Native $(cat "$T/version" 2>/dev/null) has no profile for $ID."

OUT="${PN_PACKS:-$HOME/Games/PeanutsNative/packs}/$ID"; W="$OUT-work/android-shaders"
LOG="$L/prepare-$ID.log"; mkdir -p "$NUPS" "$(dirname "$OUT")" || exit 1
ST=$("$PY" "$T/pack_swap.py" make "$OUT" 2>&1) && [ -d "$ST" ] || { [ -z "$stop" ] || stopped; die "The new pack cannot be made: $ST"; }
exec 9<"$ST/lock"; "$PY" "$T/pack_swap.py" lock 9
inh=; for w in "kde-inhibit --power --screenSaver" "systemd-inhibit --what=idle:sleep --why=PeanutsNative --no-ask-password"; do
  if command -v "${w%% *}" >/dev/null && [ "$($w echo ok </dev/null 2>/dev/null)" = ok ]; then inh=$w; break; fi
done
# (the unfinished .nup of a Prepare that was stopped or killed: none runs now)
part() { rm -f "$NUPS"/*"[$ID]"*.nup.tmp "$NUPS"/*"[$ID]"*.png.tmp; }; part
n=$(nproc 2>/dev/null || echo 4); [ "$n" -gt 12 ] && n=12   # (measured up to 12)
# The .nup is made again when it was not made from these very files: the importer's own rule, their times, misses a DLC or update older than the .nup
REC="$L/$ID.inputs"; now=; force=
case "$1" in *.[nN][uU][pP]) ;; *) echo "stage: importing the game file"
  now=$(stat -c '%n %s %Y' "$@" | sort); [ "$now" = "$(cat "$REC" 2>/dev/null)" ] || { force=--force-nup; rm -f "$REC"; } ;; esac
TEXT=-; [ -z "$PN_WINDOW" ] || TEXT="Preparing $(basename "$1")..."
export PN_WORK_DIR="$OUT-work" DM_SPLIT_DIRECT="${DM_SPLIT_DIRECT:-1}" DMSH_VK_ZSTD_LEVEL="${DMSH_VK_ZSTD_LEVEL:-6}" DMSH_VK_PROCS="${DMSH_VK_PROCS:-$n}" DMSH_VK_XLATE_J="${DMSH_VK_XLATE_J:-$n}" \
  XLATE="$T/lib/libdmsh_xlate.so" SPIRV_VAL="$T/lib/libSPIRV-Tools-shared.so" DMSH_VK_SPVN="$T/lib/libdmsh_spvn.so" DM_REWRITE_NATIVE="$T/lib/libdmsh_rwspin.so" DM_ZBIC_LIB="$T/lib/libzbicdec.so" \
  DM_TABLES_STORE="$T/tables" DM_PACKER_COMMIT="$(cut -c1-12 "$T/commit")"
# shellcheck disable=SC2086  # $inh is a command and its options, $force one or none
[ -z "$stop" ] || { "$PY" "$T/pack_swap.py" drop "$ST"; stopped; }
"$PY" "$T/pack_run.py" "$LOG" "$TEXT" $inh "$PY" "$S/scripts/peanuts_build.py" "$@" --importer "$T/bin/nximport_cli" --keys "$KEYS" --nup "$NUPS" $force -- \
  -j 4 -J "$n" --made-by "AppImage $(cat "$T/version" 2>/dev/null)" --out "$ST/pack" --shader-cache "$W/lib" --shader-pkg "$W/pkg" --shader-python "$PY" &
pr=$!; [ -z "$stop" ] || kill -TERM $pr 2>/dev/null
while :; do wait $pr; rc=$?; kill -0 $pr 2>/dev/null || break; done; trap '' TERM INT HUP   # (from here it ends by itself in a moment)
[ $rc -le 128 ] || [ -z "$stop" ] || rc=75   # (pack_run.py ended before it could catch the signal: it had started nothing)
part
got=; [ ! -f "$ST/pack/pack.tsv" ] || got=$(awk -F'\t' '$1=="title_id"{print toupper($2); exit}' "$ST/pack/pack.tsv")
if [ $rc = 0 ] && [ "$got" = "$ID" ] && "$PY" "$T/pack_swap.py" swap "$OUT" "$ST" 2>>"$LOG"; then ok=1; else ok=; fi
"$PY" "$T/pack_swap.py" drop "$ST"; exec 9<&-
[ $rc != 0 ] || [ -z "$now" ] || printf '%s\n' "$now" > "$REC"
[ $rc != 75 ] || stopped
[ -z "$got" ] || [ "$got" = "$ID" ] || die "$(basename "$1") is not the game its name says: its title ID is $got, not $ID. Nothing was changed."
[ -n "$ok" ] || { echo "Preparing failed. The last lines of its log ($LOG):" >&2; grep -v '^progress' "$LOG" | tail -6 >&2; exit 1; }
# Where the .nup is, as AppRun remembers the one chosen in its dialog: started from Steam it has only the pack, and nobody to ask
case "$1" in *.[nN][uU][pP]) NUP=$1 ;; *) NUP="$NUPS/$(sed -n 's/^romfs\t\(.*\.nup\):.*/\1/p' "$OUT/pack.tsv" | head -1)" ;; esac
C="${XDG_CONFIG_HOME:-$HOME/.config}/peanutsnative"
[ ! -f "$NUP" ] || { mkdir -p "$C" && printf '%s\n' "$NUP" > "$C/$ID.nup"; } || echo "The place of the game file was not saved in $C." >&2
echo "done: $OUT"
