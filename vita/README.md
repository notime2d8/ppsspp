# PPSSPP for the RG Vita Pro

This is a modified version of [PPSSPP](https://github.com/hrydgard/ppsspp),
changed by Notime2d8 in December 2026. It is not an official PPSSPP build and
the PPSSPP project does not support it: report problems here, not there.
Licence: as PPSSPP (GPL-2.0-or-later, see `LICENSE.TXT`).

Base: v2.0.2, plus one later upstream fix (cherry-picked, marked in its message). Changes:

- builds with clang-cl on Linux, for ARMv8.0 (Cortex-A72/A53);
- depth rasterizing stays on the emulator thread on big.LITTLE CPUs;
- the workarounds for ARM's own Mali driver are skipped on Mesa's PanVK.

## Build

On Linux:

```sh
VITA_WIN_TOOLCHAIN=/path/to/toolchain vita/build.sh
```

It fetches the submodules, applies `vita/patches/` to them, builds in
`build-vita/` (or `$VITA_BUILD_DIR`), stages `build-vita/out/PPSSPP-arm64` and
scans the result for instructions newer than ARMv8.0. The program needs
Microsoft's Visual C++ ARM64 runtime.

## Toolchain

LLVM 22 in `/usr/lib/llvm-22` (Ubuntu's packages), CMake, Ninja, Python 3 with
`aqtinstall` (Qt), and a folder, named by `VITA_WIN_TOOLCHAIN`, with Microsoft's
C++ runtime and Windows SDK. They are Microsoft's, are not in this repository
and come from Microsoft under its own licence terms:

| Path in `$VITA_WIN_TOOLCHAIN` | Contents |
| --- | --- |
| `crt/Contents/VC/Tools/MSVC/14.44.35207/` | MSVC 14.44 `include/` and `lib/arm64/` |
| `sdkinc/10.0.26100.0/` | Windows SDK headers: `ucrt`, `um`, `shared`, `winrt`, `cppwinrt` |
| `sdklib/c/um/arm64/`, `sdklib/c/ucrt/arm64/` | Windows SDK libraries |
| `sdk-overlay.yaml` | case-insensitive header names, see below |
| `arm64/clang-cl` | the wrapper below, executable |

```sh
#!/bin/sh
T=/path/to/this/folder
exec /usr/lib/llvm-22/bin/clang-cl --target=aarch64-pc-windows-msvc -fuse-ld=lld \
  -Xclang -ivfsoverlay -Xclang $T/sdk-overlay.yaml \
  /imsvc $T/crt/Contents/VC/Tools/MSVC/14.44.35207/include \
  /imsvc $T/sdkinc/10.0.26100.0/ucrt /imsvc $T/sdkinc/10.0.26100.0/um \
  /imsvc $T/sdkinc/10.0.26100.0/shared /imsvc $T/sdkinc/10.0.26100.0/winrt \
  -Wno-unused-command-line-argument "$@"
```

`python3 vita/mkoverlay.py $T/sdk-overlay.yaml <the five /imsvc folders>` writes the overlay.
