# Peanuts Native AppImage (community build)

Unofficial AppImage of [Peanuts Native](https://github.com/igawa6/peanuts-native) for aarch64 Linux handhelds
(SteamOS-like systems on Snapdragon devices). Upstream releases the Android APK only.

**This is a community build, not an official one. Report its problems here, not upstream.**

No game files or keys are here or in the AppImage: a game is prepared on the device from your own dump, with your own
`prod.keys`.

## What is different from upstream

Upstream's release at the commit in [`upstream-commit`](upstream-commit), plus:

- [`overlay/`](overlay), the files it does not have, at their place in its tree: the Linux host and its AppImage. They
  started as [pull request 130](https://github.com/igawa6/peanuts-native/pull/130) at the commit in
  [`pr130-commit`](pr130-commit), Banana Native's `linux/` adapted, and are edited here as any other file. The build
  stops when upstream has one of them too.
- [`patches/`](patches), the edits of its own files. One that no longer applies stops the build.

| Ours over the pull request | Why |
|---|---|
| The AppImage carries the packer | Preparing a game needs no network and no installed tool, takes `.nsp`/`.xci` too, runs without a window (`--prepare`) and translates shaders on every core |
| ARMv8.2-A, separate debug information | For Snapdragon 865 and later; `nxhost_generic.debug` ships separately: 15 MB less to download |
| H.264 and AAC movies | FFmpeg's decoders, as in Banana Native: without them Mario Kart 8 Deluxe stops at a menu that waits for a movie |
| DLC in a `.nup` of its own | Found beside the game's `.nup` when it is prepared, and linked when it starts; Banana Native's |
| New shaders are made in the background | The Android app's defaults. With no cache, Mario Kart 8 Deluxe's demo race has 10 long frames instead of 41 |
| The game is suspended while the system sleeps | It saw the whole sleep pass at once on waking, and its own watchdog can end it; Banana Native's |

To take a later state of the pull request: in a clone that has both, `git diff --binary $(cat pr130-commit) <new head> --
linux engine/peanuts/linux`, apply it here with `git apply --3way --directory=overlay`, and update `pr130-commit`.

## Build

On an x86_64 Linux machine with Docker, git, curl, `bsdtar` and Python 3:

```sh
./build.sh                 # the AppImage, games.tsv, debug information and source, in dist/
./build.sh --tools-x64     # only the packer, to prepare games on this computer
```

### Release

CI builds every push and checks the AppImage on an arm64 machine. A tag publishes it as a pre-release:

```sh
git tag -a v0.2.3-1-r1 -m "Peanuts Native v0.2.3-1, build 1"   # <upstream's tag>-r<our build of it>
git push origin v0.2.3-1-r1
```

Once it is tried enough: `gh release edit <tag> --prerelease=false --latest`.

For a new upstream release, put its commit in `upstream-commit`, build, and try a game on a device before tagging.

## Games

`games.tsv`, beside each release and in the AppImage (`usr/share/peanutsnative/`), lists the games it can prepare and the
versions of each: title ID, version numbers, the same as the game shows them, name. A game is listed when upstream has a
profile for it, which does not say how well it plays.

In it, a line that starts with `#` is a comment, version `0` is the game with no update, and `?` a version whose name is
not known. Ignore columns after the fourth.

## Requirements

An ARMv8.2-A CPU (Snapdragon 865 or later), glibc 2.38, libstdc++ of GCC 13, libxcb and a Vulkan driver, such as Turnip.

## Use

```sh
./PeanutsNative.AppImage --prepare "<game>.nsp" ["<update>.nsp" "<dlc>.nsp" ...]   # or its .nup
./PeanutsNative.AppImage ~/Games/PeanutsNative/packs/<title ID>                    # play
```

- Keys: `~/.switch/prod.keys`, or the file `NX_KEYS` names. A `.nup` needs none.
- The game needs a version its profile supports; the error names them.
- From `.nsp`/`.xci`, a `.nup` as large as the game is made in `~/Games/PeanutsNative` (`PN_NUP_DIR`) and played from.
- Output: `progress <n> <of>`, `stage: <step>`, `done: <pack>`; status 0 done, 1 failed, 75 stopped by a signal. A game
  keeps its old pack until the new one is complete.
- A `.nup` is prepared alone: DLC in a file of its own is not taken. From `.nsp`/`.xci`, give the DLC files too.
- Not yet: collections (several programs in one title).

## Tested

| Game | Where | Result |
|---|---|---|
| Metroid Dread 2.1.0 | AYN Odin 3, ArmadaOS (Mesa 26.3.1) | Prepared in 60 s. 60 fps over the first 5 minutes of play; saves, and goes on after a suspend |
| Mario Kart 8 Deluxe 4.0.1 | The same | Prepared from its `.nup` in 143 s. Menus with their movies, 60 fps; no race played yet |
| Metroid Prime Remastered 1.0.0 | The same | Prepared from its `.nsp`. Title and menu movies (1600×900, 3 ms a picture), 60 fps; not played further |
| Hades II 1.0 | arm64 AppImage under qemu, preparing only | The same pack as with the x64 tools |
| Pokémon: Let's Go, Pikachu! 1.0.2 | x64 tools, preparing only | 11,160 shaders valid |

## License

[GPL-3.0](LICENSE), as upstream. What else the AppImage carries: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
