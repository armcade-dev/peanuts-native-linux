# Third-party notices

The AppImage is Peanuts Native at the commit in `upstream-commit`, with the files of `overlay/`, the edits of
`patches/` and `build.sh` of this repository, under the GPL-3.0. Upstream's own notices are in the AppImage as `NOTICE.md`; they are written for its Android app, and
where the two differ this file counts.

Carried besides upstream's source:

| Component | Source | License |
|---|---|---|
| CPython 3.14 | [python-build-standalone](https://github.com/astral-sh/python-build-standalone) | PSF-2.0 and those of its libraries |
| Capstone, python-lz4 | PyPI wheels | BSD-3-Clause |
| SPIRV-Tools (`libSPIRV-Tools-shared.so`) | Fedora 41's package, unmodified | Apache-2.0 |
| .NET 10 runtime, compiled into `libdmsh_xlate.so` | [dotnet/runtime](https://github.com/dotnet/runtime) | MIT, © .NET Foundation and Contributors |
| SDL 3 (`libSDL3.so.0`) | [libsdl-org/SDL](https://github.com/libsdl-org/SDL), unmodified | zlib |
| FFmpeg 8.1.4 (`libavcodec`, its H.264 and AAC decoders only), linked into the host | [ffmpeg.org](https://ffmpeg.org), unmodified; built by `linux/build-ffmpeg.sh`, its source beside each release | LGPL-2.1-or-later |
| Noto Sans | In upstream's source | OFL-1.1 |
| AppImage runtime | [AppImage/type2-runtime](https://github.com/AppImage/type2-runtime) | MIT |

Versions are in `linux/peanuts/pack-tools.sh` and `linux/build-sdl3.sh` of the source. The license texts are in the
AppImage: `usr/share/doc/peanutsnative`, `usr/share/peanutsnative/fonts`, and, in `usr/share/peanutsnative/packer`, beside
each Python package, in `python/lib/python3.14/LICENSE.txt` and in `src/third_party`.

## MIT License (.NET runtime)

Copyright (c) .NET Foundation and Contributors. All rights reserved.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
