#!/bin/sh
# Everything Prepare needs, as one folder that runs from a read-only AppImage: nothing is downloaded, built or installed on the device.
#   linux/peanuts/pack-tools.sh [arm64|x64]     → linux/build/pack-tools/<cpu>/ (x64: to prepare, and to test this folder, on a computer)
# What is in it:
#   prepare.sh    the program (linux/peanuts/prepare.sh), with Banana Native's pack_run.py and pack_swap.py (linux/appimage at 18b5f7c9)
#   src/          the packer's source at HEAD, with the programs it would build for itself in src/.build (the Oodle worker, _nxaes, _nxyaz0)
#   python/       python-build-standalone with the packages of linux/tools/pack-requirements.txt
#   bin/          nximport_cli (.nsp .xci .nsz .xcz → .nup)
#   lib/          the shader translator as a library (NativeAOT, no .NET at run time) and SPIRV-Tools': with both, vk_android_build.py translates on
#                 every core (DMSH_VK_PROCS); the native passes of the packer's two hot loops (spvn, rwspin)
#   tables/       every game's large shader tables (scripts/tables.py), else a game's would be fetched with git
# Needs Docker, curl, bsdtar (the RPM) and git. The pins: a mismatch stops the build
set -e
PY_VERSION=3.14.11; PY_BUILD=20261215
SDK_VERSION=10.0.404
SPIRV_RPM=spirv-tools-libs-2025.1-1.fc41   # (Fedora's: Debian and Ubuntu package no shared library. Needs glibc 2.38)
SDK_SHA512=577d0eb17fec33d029104c5c63a1ab0accc3e28776274abef2218dbac5af18d2109b5406d26b31d76f5c245215e3ba0926a94c20246c672c41847c9e1eb1dc50   # linux-x64
PY_SHA256_X64=af8720bd1e0d71d84f3da6cbf0d8ac93fc1bc381e868f173c880a3f134bd0b19
CPU=${1:-arm64}
case $CPU in
  arm64) M=aarch64; PY_SHA256=0d5e1d3b73331d78d11d2d8653f20fb6efb1ac2fac62845cd7fdd87dc2da2758
         SPIRV_SHA256=24825db10b8b6cf00d2bb539375f974ce561950c72977b5e27a5aca0462a06a6 ;;
  x64) M=x86_64; PY_SHA256=$PY_SHA256_X64
       SPIRV_SHA256=781d39d82d3cb1e6332a2779b0c5031bf9ec4dd5c1bfec8d0d4eeb004cdbb7a5 ;;
  *) echo "usage: pack-tools.sh [arm64|x64]"; exit 1 ;;
esac
ROOT=$(cd "$(dirname "$0")/../.." && pwd); . "$ROOT/linux/common.sh"
B=linux/build/pack-tools; D="$ROOT/$B/dl"; O="$ROOT/$B/$CPU"; mkdir -p "$D"

fetch() {   # <url> <file> <256|512> <digest>
  [ -f "$2" ] || { curl -fsSL --retry 3 -o "$2.part" "$1"; mv "$2.part" "$2"; }
  echo "$4  $2" | "sha$3sum" -c - >/dev/null || { echo "[RED] $2: not the pinned sha$3"; exit 1; }
}
fetch "https://github.com/astral-sh/python-build-standalone/releases/download/$PY_BUILD/cpython-$PY_VERSION%2B$PY_BUILD-$M-unknown-linux-gnu-install_only_stripped.tar.gz" \
  "$D/python-$PY_VERSION-$PY_BUILD-$CPU.tar.gz" 256 $PY_SHA256
fetch "https://kojipkgs.fedoraproject.org/packages/spirv-tools/2025.1/1.fc41/$M/$SPIRV_RPM.$M.rpm" "$D/$SPIRV_RPM-$CPU.rpm" 256 $SPIRV_SHA256
if [ ! -x "$D/sdk-$SDK_VERSION/dotnet" ]; then
  fetch "https://builds.dotnet.microsoft.com/dotnet/Sdk/$SDK_VERSION/dotnet-sdk-$SDK_VERSION-linux-x64.tar.gz" "$D/sdk-$SDK_VERSION.tar.gz" 512 $SDK_SHA512
  rm -rf "$D/sdk.part"; mkdir "$D/sdk.part"; tar -xzf "$D/sdk-$SDK_VERSION.tar.gz" -C "$D/sdk.part"; mv "$D/sdk.part" "$D/sdk-$SDK_VERSION"
fi

[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=no)" ] || { echo "[RED] uncommitted changes: the packer carries the sources at HEAD"; exit 1; }
rm -rf "$O"; mkdir -p "$O/src" "$O/bin" "$O/lib" "$O/tables"
git -C "$ROOT" archive HEAD engine packer games third_party kits scripts LICENSE | tar -xf - -C "$O/src"
cp "$ROOT/linux/peanuts/prepare.sh" "$ROOT/linux/peanuts/pack_run.py" "$ROOT/linux/peanuts/pack_swap.py" "$O/"; chmod +x "$O/prepare.sh"
git -C "$ROOT" describe --tags --match 'v[0-9]*' --always | sed 's/^v//' > "$O/version"
tar -xzf "$D/python-$PY_VERSION-$PY_BUILD-$CPU.tar.gz" -C "$O"   # (its top folder is python/)
bsdtar -xOf "$D/$SPIRV_RPM-$CPU.rpm" ./usr/lib64/libSPIRV-Tools-shared.so > "$O/lib/libSPIRV-Tools-shared.so"
# the wheels of that CPU and Python, put in place by pip on this machine (they are only unpacked)
python3 -m venv "$D/venv"
"$D/venv/bin/python" -m pip -q install --disable-pip-version-check --require-hashes --only-binary :all: --python-version 3.14 --implementation cp \
  --abi cp314 --abi abi3 --abi none --platform manylinux_2_28_$M --platform manylinux_2_17_$M --platform manylinux2014_$M \
  --no-compile --target "$O/python/lib/python3.14/site-packages" -r "$ROOT/linux/tools/pack-requirements.txt"
# (zbic, GPL-2.0, is for the user to install, as app/NOTICE.md says: libzbicdec, below, takes its place. pip has nothing to install)
rm -rf "$O"/python/lib/python3.14/site-packages/zbic* "$O"/python/lib/python3.14/site-packages/pip*
DM_TABLES_STORE="$ROOT/$B/tables" python3 -B "$ROOT/scripts/tables.py" get
cp -r "$ROOT/$B/tables/." "$O/tables/"

# The translator library, as packer/dmsh_xlate_android/build.sh makes the phone's, for this CPU. Its NuGet packages are restored into an empty folder first,
# which runs none of them, and checked against linux/tools/xlate-nuget.sha512 before anything is built from them
TREE=$(cd "$ROOT/packer" && python3 -B xlate_tree.py); SHA=$(cd "$ROOT/packer" && python3 -B -c 'import dmsh_chain; print(dmsh_chain.xlate_source_sha())')
X="$B/xlate-$CPU-$TREE-$SDK_VERSION"
if [ ! -f "$ROOT/$X/libdmsh_xlate.so" ]; then
  P=packer/dmsh_xlate_android; N=$B/nuget-$CPU; rm -rf "$ROOT/$N" "$ROOT/$X.part"
  mkdir -p "$ROOT/$P/obj"; echo "$TREE" > "$ROOT/$P/obj/tree.sha"
  dn() {
    nx_run "HOME=/tmp DOTNET_CLI_HOME=/tmp DOTNET_ROOT=/src/$B/dl/sdk-$SDK_VERSION NUGET_PACKAGES=/src/$N DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 \
      $B/dl/sdk-$SDK_VERSION/dotnet $1 $P/dmsh_xlate_android.csproj -nologo -v quiet -r linux-$CPU -p:RuntimeIdentifier=linux-$CPU -p:PublishAotUsingRuntimePack=false \
      -p:DisableUnsupportedError=false -p:NativeLib=Shared -p:OutputType=Library -p:XlateSourceSha=$SHA $2"; }
  dn restore
  find "$ROOT/$N" -name '*.nupkg.sha512' | while read -r f; do
    r=${f#"$ROOT/$N"/}; id=${r%%/*}; v=${r#*/}; v=${v%%/*}
    grep -qxF "$(printf '%s\t%s\t%s' "$id" "$v" "$(cat "$f")")" "$ROOT/linux/tools/xlate-nuget.sha512" || echo "$id $v $(cat "$f")"
  done > "$ROOT/$N.bad"
  [ ! -s "$ROOT/$N.bad" ] || { echo "[RED] NuGet packages not in linux/tools/xlate-nuget.sha512, or with another sha512:"; cat "$ROOT/$N.bad"; exit 1; }
  dn publish "--no-restore -c Release -o /src/$X.part"
  mkdir -p "$ROOT/$X"; mv "$ROOT/$X.part/dmsh_xlate.so" "$ROOT/$X/libdmsh_xlate.so"
fi
cp "$ROOT/$X/libdmsh_xlate.so" "$O/lib/"

# What the packer would build with the device's compiler, and the importer. libstdc++ linked in: the device's may be another
R="/src/$B/$CPU"; T=$M-linux-gnu; CC="clang --target=$T -fuse-ld=lld"
[ $CPU = x64 ] && TC= || TC=-DCMAKE_TOOLCHAIN_FILE=/src/linux/host/aarch64-clang.cmake
nx_run "set -e
  sh packer/vk_android_spv_native/build.sh $R/lib/libdmsh_spvn.so $CC
  sh packer/rwspin_native/build.sh $R/lib/libdmsh_rwspin.so $CC
  sh third_party/zstd-zbic/build.sh $R/lib/libzbicdec.so $CC
  command -v patch >/dev/null || { echo '[RED] the image has no patch'; exit 1; }
  sh third_party/ooz/build.sh $R/src/.build/ooz/unoodle clang++ --target=$T -fuse-ld=lld -static-libstdc++ -static-libgcc
  mkdir -p $R/src/.build/pymod
  for m in nxaes nxyaz0; do
    $CC -O2 -Wall -fPIC -shared -I $R/python/include/python3.14 -o $R/src/.build/pymod/_\$m.cpython-314-$M-linux-gnu.so engine/peanuts/pack_worker/\$m.c
  done
  cmake -S engine/peanuts/import -B $B/nximport-$CPU -G Ninja -DCMAKE_BUILD_TYPE=Release $TC >/dev/null
  ninja -C $B/nximport-$CPU nximport_cli >/dev/null
  cp $B/nximport-$CPU/nximport_cli $R/bin/"
# Bytecode made here (the same on every CPU): the AppImage is read-only, so each worker interpreter would compile the packer again
X64="$D/python-$PY_VERSION-$PY_BUILD"; [ -x "$X64/python/bin/python3" ] || {
  fetch "https://github.com/astral-sh/python-build-standalone/releases/download/$PY_BUILD/cpython-$PY_VERSION%2B$PY_BUILD-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz" \
    "$D/python-$PY_VERSION-$PY_BUILD-x64.tar.gz" 256 $PY_SHA256_X64; mkdir -p "$X64"; tar -xzf "$D/python-$PY_VERSION-$PY_BUILD-x64.tar.gz" -C "$X64"; }
rm -rf "$O"/python/lib/python3.14/test "$O"/python/lib/python3.14/idlelib "$O"/python/lib/python3.14/ensurepip
"$X64/python/bin/python3" -m compileall -q -j 0 --invalidation-mode unchecked-hash -s "$O" "$O/python/lib/python3.14" "$O/src/packer" "$O/src/scripts" "$O/src/games/game.py" ||
  { echo "[RED] the packer's Python did not compile"; exit 1; }
find "$O/src/.build" -type f -exec touch {} +   # (newer than the sources: the packer builds again what is not)
git -C "$ROOT" rev-parse HEAD > "$O/commit"
du -sh "$O"
