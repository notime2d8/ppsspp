#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Cross-build PPSSPP (native Win32 frontend, PPSSPPWindows) for Windows ARM64 on the RG Vita Pro
# (ARMv8.0, Cortex-A72/A53) and stage a portable folder in build-vita/out/PPSSPP-arm64.
#   ./build.sh                    configure + build + stage + ARMv8.0 scan
#   ./build.sh --no-lto           the same without ThinLTO (as release r12 was built)
#   ./build.sh -- <ninja args>    pass extra args to ninja
# ThinLTO (Release flags; CMake's compiler check cannot read LTO objects) since December 20, 2026.
# Compiler flags live in clang-cl, link tweaks in lld-link.
# Inputs: this source tree (submodules are fetched if missing) and the clang-cl/MSVC 14.44/SDK
# 10.0.26100 toolchain in $VITA_WIN_TOOLCHAIN (see README.md). Everything is built in
# $VITA_BUILD_DIR, default ../build-vita.
set -euo pipefail
: "${VITA_WIN_TOOLCHAIN:?set it to the folder with the clang-cl wrapper, MSVC 14.44 and SDK 10.0.26100, see vita/README.md}"
here="$(cd "$(dirname "$0")" && pwd)"
src="$(cd "$here/.." && pwd)"
top="${VITA_BUILD_DIR:-$src/build-vita}"; mkdir -p "$top"; top="$(cd "$top" && pwd)"
export VITA_WIN_TOOLCHAIN VITA_BUILD_DIR="$top"
b="$top/build"; tc="$here"
lto=" -flto=thin"
while [ $# -gt 0 ]; do case "$1" in --no-lto) lto=; shift;; --) shift; break;; *) break;; esac; done

[ -f "$src/ext/glslang/CMakeLists.txt" ] || git -C "$src" submodule update --init --recursive --depth 1 --jobs 8
# clang-cl fixes for submodules (idempotent): patches/<name>.patch applies in the
# submodule listed here.
for p in miniupnpc:ext/miniupnp; do
  f="$tc/patches/${p%%:*}-clang-cl.patch"; m="$src/${p#*:}"
  git -C "$m" apply --check "$f" 2>/dev/null && git -C "$m" apply "$f"
  git -C "$m" apply --check -R "$f" 2>/dev/null || { echo "patch $f does not apply"; exit 1; }
done

cmake -S "$src" -B "$b" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_TOOLCHAIN_FILE="$tc/arm64-windows.cmake" \
  -DHEADLESS=OFF -DUNITTEST=OFF -DATLAS_TOOL=OFF -DUSE_CCACHE=OFF \
  -DCMAKE_C_FLAGS_RELEASE="/O2 /Ob2 /DNDEBUG$lto" -DCMAKE_CXX_FLAGS_RELEASE="/O2 /Ob2 /DNDEBUG$lto"
ninja -C "$b" PPSSPPWindows "$@"

# Stage like the official PPSSPPWindowsARM64 zip: the exe and assets/ side by side. No
# installed.txt (portable: memstick in the folder). Unlike the
# official exe (static CRT) this one uses the VC++ ARM64 runtime DLLs, which the Vita image
# installs; it is not shipped here.
o="$top/out/PPSSPP-arm64"
rm -rf "$o"; mkdir -p "$o"
cp "$b/PPSSPPWindows.exe" "$o/PPSSPPWindowsARM64.exe"
# The whole assets folder, as the official zip has it (CMake installs fewer: no cheats.json,
# redump.csv, knownfuncs.ini, compatvr.ini, mime/).
cp -r "$src/assets" "$o/assets"
find "$o/assets" -name .git -delete
cp "$src/LICENSE.TXT" "$o/"
# The linker map (local symbols too, for profiling) stays out of the deployed folder.
sy="$top/out/PPSSPP-arm64-symbols"
rm -rf "$sy"; mkdir -p "$sy"
cp "$b/PPSSPPWindows.map" "$sy/"
echo "staged $o ($(du -sh "$o" | cut -f1)), symbols in $sy"
"$tc/scan-v8.sh" "$o/PPSSPPWindowsARM64.exe"
