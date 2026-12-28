#!/bin/sh
# Builds winmm.dll, the loader, on Linux or in MSYS2 with mingw-w64:
#
#   sh build.sh <MinHook 1.3.4 folder> <Lua 5.4.7 folder> [build folder]
#
#   git clone -b v1.3.4 --depth 1 https://github.com/TsudaKageyu/minhook
#   git clone -b v5.4.7 --depth 1 https://github.com/lua/lua
set -e
here=$(cd "$(dirname "$0")" && pwd)
minhook=$(cd "$1" && pwd)
lua=$(cd "$2" && pwd)
out=${3:-$here/build}
mkdir -p "$out/minhook/hde"
out=$(cd "$out" && pwd)
cc=${CC:-x86_64-w64-mingw32-gcc-posix}
cxx=${CXX:-x86_64-w64-mingw32-g++-posix}
version=$(sed -n 's/^version *= *//p' "$here/../SRTweakMenu/mod.ini")

# MinHook reads one instruction further than it copies and doesn't know AVX, which often follows a
# short function start in the compiled game code. Once 5 bytes are copied, that look isn't needed.
cp "$minhook"/src/*.c "$minhook"/src/*.h "$out/minhook/"
cp "$minhook"/src/hde/* "$out/minhook/hde/"
sed -i.orig 's|^\( *\)copySize = HDE_DISASM((LPVOID)pOldInst, &hs);|\1memset(\&hs, 0, sizeof(hs));\n\1copySize = oldPos >= sizeof(JMP_REL) ? 0 : HDE_DISASM((LPVOID)pOldInst, \&hs);|' "$out/minhook/trampoline.c"
grep -q 'oldPos >= sizeof(JMP_REL) ? 0' "$out/minhook/trampoline.c"
# What AVX does start a function with (the port compiles for the player's own processor), avx_length.c measures.
sed -i.orig 's/hde64_disasm(code, hs)/avx_disasm(code, hs)/' "$out/minhook/trampoline.c"
grep -q 'avx_disasm(code, hs)' "$out/minhook/trampoline.c"

# Every function of Windows' winmm.dll, passed on.
sh "$here/src/winmm_exports.sh" "$here/src/winmm.txt" "$out"

warn="-Wall -Wextra -Wno-cast-function-type -Wno-unused-parameter"
flags="-O2 -I$minhook/include -I$lua -I$here/src"
objects=
for f in buffer hook trampoline hde/hde64; do
    $cc $flags -include string.h -include "$here/src/avx_length.h" -c "$out/minhook/$f.c" -o "$out/mh_$(basename $f).o" &
    objects="$objects $out/mh_$(basename $f).o"
done
for f in lapi lcode lctype ldebug ldo ldump lfunc lgc llex lmem lobject lopcodes lparser lstate lstring ltable ltm \
         lundump lvm lzio lauxlib lbaselib lcorolib ldblib liolib lmathlib loadlib loslib lstrlib ltablib lutf8lib linit; do
    $cc $flags -include "$here/src/lua_paths.h" -c "$lua/$f.c" -o "$out/$f.o" &
    objects="$objects $out/$f.o"
done
$cc $flags $warn -I"$minhook/src/hde" -c "$here/src/avx_length.c" -o "$out/avx_length.o"
$cc -c "$here/src/safe_memory.S" -o "$out/safe_memory.o"
$cc -c "$out/winmm_exports.S" -o "$out/winmm_exports.o"
$cxx -std=c++20 $warn $flags "-DHOST_VERSION=\"$version\"" -c "$here/src/host.cpp" -o "$out/host.o"
wait
$cxx -shared -static -s -Wl,--no-insert-timestamp -o "$out/winmm.dll" "$out/host.o" "$out/safe_memory.o" "$out/avx_length.o" \
    "$out/winmm_exports.o" $objects "$out/winmm.def" -luser32
ls -l "$out/winmm.dll"
