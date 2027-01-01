#!/bin/sh
# Builds the community AppImage: Peanuts Native at the commit pinned in upstream-commit, the patches of patches/ applied, then its AppImage build
# (linux/peanuts/build-appimage.sh: Docker, on an x86_64 Linux machine; curl, git, bsdtar and Python 3 too).
#   ./build.sh [upstream ref]        a branch, tag or full commit hash instead of the pinned one
#   ./build.sh --tools-x64           only the packer, for this computer: build/src/linux/build/pack-tools/x64/prepare.sh
# Output: dist/PeanutsNative-<upstream release>-community.<UTC time>-aarch64.AppImage and its .sha256; the time is that of this repository's commit, or,
# with "-dev" behind it, of the build when there are uncommitted changes or an upstream ref is given
set -e
UPSTREAM=${UPSTREAM:-https://github.com/igawa6/peanuts-native.git}
HERE=$(cd "$(dirname "$0")" && pwd); SRC="$HERE/build/src"; X64=
[ "$1" != --tools-x64 ] || { X64=1; shift; }
REF=${1:-$(cat "$HERE/upstream-commit")}
if [ -z "$1" ] && git -C "$HERE" rev-parse -q --verify HEAD >/dev/null && [ -z "$(git -C "$HERE" status --porcelain)" ]; then
  STAMP=$(TZ=UTC git -C "$HERE" log -1 --format=%cd --date=format-local:%Y%m%d%H%M%S)
else STAMP=$(date -u +%Y%m%d%H%M%S)-dev; fi

[ -d "$SRC/.git" ] || { mkdir -p "$HERE/build"; git init -q "$SRC"; git -C "$SRC" remote add origin "$UPSTREAM"; }
git -C "$SRC" fetch -q --depth 1 origin "$REF"
git -C "$SRC" checkout -q -f --detach FETCH_HEAD
git -C "$SRC" clean -fdq -e linux/build   # (upstream's build cache is kept)
BASE=$(git -C "$SRC" rev-parse HEAD)
for p in "$HERE"/patches/*.patch; do
  echo "== $(basename "$p")"; git -C "$SRC" apply "$p"   # (one that no longer applies stops the build)
done
# The translator library is refused by the packer unless the lock names these sources: better now than on a device
(cd "$SRC/packer" && python3 -B -c '
import dmsh_chain
want = dict(l.rstrip("\n").split("\t", 1) for l in open(dmsh_chain.LOCK) if "\t" in l and not l.startswith("#"))["xlate_source"]
if want != dmsh_chain.xlate_source_sha(): raise SystemExit("[RED] upstream changed the shader translator after its last release: build a release")')
# The built tree as a commit with the version as its tag: upstream's build takes its version from `git describe`
VERSION="$(tr -d ' \n' < "$SRC/VERSION")-$(echo "$BASE" | cut -c1-8)-community.$STAMP"
git -C "$SRC" add -A
git -C "$SRC" -c user.name=build -c user.email=build@localhost commit -q -m "Peanuts Native $VERSION build of $BASE"
git -C "$SRC" tag -f "v$VERSION" >/dev/null
[ -z "$X64" ] || exec "$SRC/linux/peanuts/pack-tools.sh" x64
"$SRC/linux/peanuts/build-appimage.sh"
mkdir -p "$HERE/dist"; out="PeanutsNative-$VERSION-aarch64.AppImage"
cp "$SRC/linux/build/appimage/$out" "$HERE/dist/"
(cd "$HERE/dist" && sha256sum "$out" > "$out.sha256")
echo "built: $HERE/dist/$out"
