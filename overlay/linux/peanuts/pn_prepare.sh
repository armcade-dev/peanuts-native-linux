# Peanuts Native: sourced by the staged AppRun just before it reads its arguments (linux/peanuts/build-appimage.sh adds the line). Its Prepare is the carried
# packer's (linux/peanuts/prepare.sh): nothing is downloaded, and .nsp .xci .nsz .xcz are taken too. This replaces Banana Native's, which downloads its tools
PNP="$APPDIR/usr/share/peanutsnative/packer/prepare.sh"
[ ! -f "$CONF/keys.path" ] || [ -n "$NX_KEYS" ] || export NX_KEYS="$(cat "$CONF/keys.path")"   # (the file chosen in the window, pn_launcher.py)
prepare() {   # the zenity picker's
  Z() { zenity --title="Prepare a game" --width=520 "$@" 2>/dev/null; }
  sel=$(zenity --file-selection --multiple --separator="$(printf '\n_')" --title="The game file to prepare (with its updates and DLC, if any)" --filename="$HOME/Games/" \
    --file-filter="Game files | *.nup *.nsp *.xci *.nsz *.xcz *.NUP *.NSP *.XCI *.NSZ *.XCZ" 2>/dev/null) || return
  [ -n "$sel" ] || return
  # (one file a line; a name cannot hold a line break here)
  set --; while IFS= read -r l; do set -- "$@" "${l#_}"; done <<EOF
$sel
EOF
  msg=$(PN_WINDOW=1 sh "$PNP" "$@" 2>&1); rc=$?
  case $rc in
    0) install_entries >/dev/null 2>&1; Z --info --text="$(awk -F'\t' '$1=="name"{print $2}' "$(printf '%s\n' "$msg" | sed -n 's/^done: //p')/pack.tsv") is ready." ;;
    75) Z --info --text="Preparing stopped. The game keeps its current pack." ;;
    *) Z --error --no-markup --text="$(printf '%s\n' "$msg" | grep -v '^stage: ')" ;;
  esac; }
if [ "$1" = --prepare ]; then
  # (not in the foreground: a signal to this shell alone, a frontend's, would end it and leave the packer running)
  shift; stop=; pr=; trap 'stop=1; [ -z "$pr" ] || kill -TERM "$pr" 2>/dev/null' TERM INT HUP
  sh "$PNP" "$@" & pr=$!; [ -z "$stop" ] || kill -TERM "$pr" 2>/dev/null
  while :; do wait $pr; rc=$?; kill -0 $pr 2>/dev/null || break; done; trap - TERM INT HUP
  [ $rc != 0 ] || install_entries >/dev/null 2>&1
  exit $rc
fi
