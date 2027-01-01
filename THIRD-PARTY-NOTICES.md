# Third-party notices

No third-party code is in this repository, except numbers taken from the header below, and two typefaces.

Before copying any, add its name, source address, exact version and full licence text here. Code under GPL or AGPL, and code
without a licence, may not be copied or opened: see "Source rules" in the design, section 4.

The compiler (Blood, MIT) builds its own standard library and runtime into our programs. A release must carry the
`LICENSE`, `THIRD-PARTY-NOTICES.md` and `UNICODE-LICENSE.txt` that come with Blood 0.0.30.

`scripts/build-app.sh` and `scripts/release.sh` put them in. The Windows programs also contain Microsoft's C runtime (`libvcruntime`, from
the Visual C++ Build Tools), which its licence allows in programs built with them.

## Typefaces

Open Mono and Anton, both under the SIL Open Font License 1.1. The files and the full licences are in `website/site/files/fonts`
(`OpenMono-OFL.txt`, `anton-OFL.txt`). `scripts/build-app.sh` puts the licences and the notices of Blood into the Mac's app, and
`scripts/build-setup.cmd` puts them into this file as Windows gets it. Open Mono's fonts are in both apps, on Windows unpacked from
WOFF2 and otherwise unchanged. The name's letters are drawn after Anton.

## NVIDIA Video Codec SDK header, `nvEncodeAPI.h`

`win/encode/numbers.blood` holds sizes, offsets and constants that `docs/design-time/win_numbers.c` reads from this header. The
header itself is not in this repository. Version 13.0.19.0, from FFmpeg's `nv-codec-headers`:
<https://github.com/FFmpeg/nv-codec-headers>. Its licence:

    Copyright (c) 2010-2024 NVIDIA Corporation

    Permission is hereby granted, free of charge, to any person
    obtaining a copy of this software and associated documentation
    files (the "Software"), to deal in the Software without
    restriction, including without limitation the rights to use,
    copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the software, and to permit persons to whom the
    software is furnished to do so, subject to the following
    conditions:

    The above copyright notice and this permission notice shall be
    included in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
    EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
    OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
    NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
    HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
    WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
    FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
    OTHER DEALINGS IN THE SOFTWARE.
