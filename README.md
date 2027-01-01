# Peanuts Native AppImage (community build)

Unofficial AppImage of [Peanuts Native](https://github.com/igawa6/peanuts-native) for aarch64 Linux handhelds
(SteamOS-like systems on Snapdragon devices). Upstream releases the Android APK only.

**This is a community build, not an official one. Report its problems here, not upstream.**

No game files or keys are here or in the AppImage: a game is prepared on the device from your own dump, with your own
`prod.keys`.

## What is different from upstream

Upstream's release at the commit in [`upstream-commit`](upstream-commit), plus:

| Patch | Why |
|---|---|
| `0001-linux-host-and-appimage` | The Linux host and its AppImage: [pull request 130](https://github.com/igawa6/peanuts-native/pull/130), Banana Native's `linux/` adapted |
| `0002-appimage-carry-the-packer` | Preparing a game needs no network and no installed tool, takes `.nsp`/`.xci` too, runs without a window (`--prepare`) and translates shaders on every core |

A patch that no longer applies stops the build.

## Build

On an x86_64 Linux machine with Docker, git, curl, `bsdtar` and Python 3:

```sh
./build.sh                 # dist/PeanutsNative-<version>-aarch64.AppImage
./build.sh --tools-x64     # only the packer, to prepare games on this computer
```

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
- Not yet: collections (several programs in one title).

## Tested

Preparing only, on a computer. **No game has been started on a device yet.**

| Game | With | Result |
|---|---|---|
| Hades II 1.0 | the arm64 AppImage, under qemu | the same pack as with the x64 tools |
| Metroid Dread 2.1.0 | x64 tools | the same pack as with upstream's .NET and Python path |
| Pokémon: Let's Go, Pikachu! 1.0.2 | x64 tools | 11,160 shaders valid; 52 s in all |

## License

[GPL-3.0](LICENSE), as upstream.
