#!/bin/sh
# Builds the community AppImage: Peanuts Native at the commit pinned in upstream-commit, with the files of overlay/ and the edits of patches/, then its AppImage build
# (linux/peanuts/build-appimage.sh: Docker, on an x86_64 Linux machine; curl, git, bsdtar and Python 3 too).
#   ./build.sh [upstream ref]        a branch, tag or full commit hash instead of the pinned one
#   ./build.sh --tools-x64           only the packer, for this computer: build/src/linux/build/pack-tools/x64/prepare.sh
# Output in dist/: PeanutsNative-<version>-aarch64.AppImage, its .sha256, games.tsv, the games it runs and their versions (linux/peanuts/games_list.py),
# nxhost_generic.debug, the debug information of its host, and the source it was built from. What an earlier build left there goes.
# The version is this commit's release tag (v0.2.3-1-r1: upstream's v0.2.3-1, our first build of it). Without one it is <upstream release>-<its commit>-community.<UTC
# time of this commit>; with changes not committed, or an upstream ref given, the time is the build's, with "-dev" behind it
set -e
UPSTREAM=${UPSTREAM:-https://github.com/igawa6/peanuts-native.git}; REPO=https://github.com/armcade-dev/peanuts-native-linux
HERE=$(cd "$(dirname "$0")" && pwd); SRC="$HERE/build/src"; X64=
[ "$1" != --tools-x64 ] || { X64=1; shift; }
REF=${1:-$(cat "$HERE/upstream-commit")}
TAG=
if [ -z "$1" ] && git -C "$HERE" rev-parse -q --verify HEAD >/dev/null && [ -z "$(git -C "$HERE" status --porcelain)" ]; then
  TAG=$(git -C "$HERE" describe --exact-match --tags --match 'v[0-9]*-r[0-9]*' 2>/dev/null || true)
  STAMP=$(TZ=UTC git -C "$HERE" log -1 --format=%cd --date=format-local:%Y%m%d%H%M%S)
else STAMP=$(date -u +%Y%m%d%H%M%S)-dev; fi

[ -d "$SRC/.git" ] || { mkdir -p "$HERE/build"; git init -q "$SRC"; git -C "$SRC" remote add origin "$UPSTREAM"; }
git -C "$SRC" fetch -q --depth 1 origin "$REF"
git -C "$SRC" checkout -q -f --detach FETCH_HEAD
git -C "$SRC" clean -fdq -e linux/build   # (upstream's build cache is kept)
BASE=$(git -C "$SRC" rev-parse HEAD)
# Files of ours that upstream has now too (its own linux/, once pull request 130 is in): to be compared and dropped here, not copied over upstream's
OURS=$(cd "$HERE/overlay" && find . -type f -o -type l); for f in $OURS; do
  [ ! -e "$SRC/$f" ] || { echo "[RED] upstream has overlay/${f#./} too"; exit 1; }
done
cp -a "$HERE/overlay/." "$SRC/"
for p in "$HERE"/patches/*.patch; do
  echo "== $(basename "$p")"; git -C "$SRC" apply "$p"   # (one that no longer applies stops the build)
done
# The translator library is refused by the packer unless the lock names these sources: better now than on a device
(cd "$SRC/packer" && python3 -B -c '
import dmsh_chain
want = dict(l.rstrip("\n").split("\t", 1) for l in open(dmsh_chain.LOCK) if "\t" in l and not l.startswith("#"))["xlate_source"]
if want != dmsh_chain.xlate_source_sha(): raise SystemExit("[RED] upstream changed the shader translator after its last release: build a release")')
# The built tree as a commit with the version as its tag: upstream's build takes its version from `git describe`
RELEASE=$(tr -d ' \n' < "$SRC/VERSION"); VERSION="$RELEASE-$(echo "$BASE" | cut -c1-8)-community.$STAMP"
if [ -n "$TAG" ]; then
  VERSION=${TAG#v}; U=refs/tags/${TAG%-r*}
  [ "$(git ls-remote "$UPSTREAM" "$U" "$U^{}" | tail -1 | cut -f1)" = "$BASE" ] || { echo "[RED] $TAG: upstream's ${TAG%-r*} is not the commit in upstream-commit"; exit 1; }
fi
# For the AppImage's usr/share/doc (pn_appdir.sh)
cp "$HERE/THIRD-PARTY-NOTICES.md" "$SRC/linux/peanuts/"
printf 'Peanuts Native %s, an unofficial build. Its source: %s\nat commit %s, applied to %s\nat commit %s. Releases carry the whole as PeanutsNative-<version>-source.tar.xz.\n' \
  "$VERSION" "$REPO" "$(git -C "$HERE" rev-parse HEAD)" "${UPSTREAM%.git}" "$BASE" > "$SRC/linux/peanuts/SOURCE"
git -C "$SRC" add -A
git -C "$SRC" -c user.name=build -c user.email=build@localhost commit -q -m "Peanuts Native $VERSION build of $BASE"
git -C "$SRC" tag -f "v$VERSION" >/dev/null
[ -z "$X64" ] || exec "$SRC/linux/peanuts/pack-tools.sh" x64
# (upstream's script goes on after a host that did not compile: not with the one of the last build)
rm -f "$SRC/linux/build/generic/nxhost_generic" "$HERE"/dist/PeanutsNative-* "$HERE"/dist/ffmpeg-*
"$SRC/linux/peanuts/build-appimage.sh"
mkdir -p "$HERE/dist"; out="PeanutsNative-$VERSION-aarch64.AppImage"
cp "$SRC/linux/build/appimage/$out" "$SRC/linux/build/appimage/AppDir/usr/share/peanutsnative/games.tsv" \
  "$SRC/linux/build/appimage/nxhost_generic.debug" "$SRC"/linux/build/ffmpeg/ffmpeg-*.tar.xz "$HERE/dist/"   # (FFmpeg's source: the host links it)
git -C "$SRC" archive --prefix="PeanutsNative-$VERSION/" HEAD | xz -T0 -6 > "$HERE/dist/PeanutsNative-$VERSION-source.tar.xz"
(cd "$HERE/dist" && sha256sum "$out" > "$out.sha256")
echo "built: $HERE/dist/$out"
