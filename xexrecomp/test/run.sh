#!/bin/sh
# Tests the loader and the menu together without the game, under Wine:
#
#   sh run.sh <winmm.dll> <xbox360xex-recomp folder> <work folder>
#
# Needs mingw-w64, clang, lld, Wine and Xvfb. The first start must have the "game code" compiled again and the second
# one not, and the menu must open and draw with the controller and with F9.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$(dirname "$here")")
dll=$(realpath "$1"); sdk=$(realpath "$2"); mkdir -p "$3"; work=$(realpath "$3")
game=$work/game
rm -rf "$game"; mkdir -p "$game/compiler/config" "$game/compiler/include" "$game/mods"
cp -r "$sdk/runtime/cpu" "$game/compiler/include/cpu"
python3 -I "$root/xexrecomp/package.py" "$dll" "$game"
cp -r "$here/probe" "$game/mods/Próbe"   # a name that isn't plain ASCII
for kind in before after; do
    python3 -I "$here/make_code.py" "$root/xexrecomp/hooks.txt" "$root/SRTweakMenu" $kind "$work/$kind.cpp"
    # the port's own compiler and linker options (runtime/app/game_code.cpp), for any x86-64 with AVX2
    clang -target x86_64-pc-windows-msvc -fms-compatibility-version=19.40 -std=c++20 -O2 -march=x86-64-v3 \
        -ffp-contract=off -fno-math-errno -mno-stack-arg-probe -fno-strict-aliasing -DNDEBUG -DPPC_GAME_CODE \
        -nostdinc -nostdinc++ -w -I"$sdk/runtime" -I"$sdk/runtime/cpu/freestanding" -c "$work/$kind.cpp" -o "$work/$kind.obj" 
    lld-link /dll /noentry /nodefaultlib /machine:x64 /opt:noicf /def:"$work/$kind.def" /out:"$work/$kind.dll" "$work/$kind.obj"
done
cp "$work/before.dll" "$game/SaintsRow.dll"; cp "$work/after.dll" "$game/compiler/after.dll"
cp "$work/game.stubs" "$game/compiler/config/"
printf '82209E30\n' > "$game/compiler/config/game.overrides"
: > "$game/compiler/clang.exe"
echo current > "$game/SaintsRow_built.txt"
x86_64-w64-mingw32-g++-posix -std=c++20 -O2 -static -o "$game/SaintsRow.exe" "$here/fake_game.cpp" -lwinmm -luser32
# (a clean environment: Wine 9 doesn't survive some variables)
wine() {
    env -i HOME="$HOME" PATH="$PATH" WINEDEBUG=-all WINEPREFIX="$work/wine" WINEDLLOVERRIDES="winmm=n,b;mscoree,mshtml=" \
        timeout 100 xvfb-run -a /usr/lib/wine/wine64 "$@"
}
[ -d "$work/wine/drive_c" ] || wine wineboot -i > /dev/null 2>&1
cd "$game"
failed=0
expect() {   # <file> <text> <0: must not be there, 1: must be there>
    n=0; grep -qF -- "$2" "$1" && n=1
    [ "$n" = "$3" ] || { echo "FAILED: '$2' in $1 (wanted: $3)"; failed=1; }
}
# Start 0: the player had the port delete its compiler folder before the menu came. A message says what to do, the game
# runs without the menu.
echo "======== start 0, no compiler folder"
mv compiler ../compiler
wine SaintsRow.exe > "$work/out0.txt" 2>&1 || echo "exit code $?"
cp mods/wml.log "$work/log0.txt"
mv ../compiler compiler
expect "$work/out0.txt" "folder is missing" 1
expect "$work/out0.txt" "END" 1
expect "$work/out0.txt" "F9 CLOSE" 0
expect "$work/out0.txt" "compiling the game code again" 0
expect "$work/log0.txt" "OFF: the compiler folder is missing" 1
# Start 1 finds a game code without the hooks, and the probe asks for one hook its list doesn't have, so start 2
# has it compiled once more; start 3 has nothing left to do.
for start in 1 2 3; do
    echo "======== start $start"
    wine SaintsRow.exe > "$work/out$start.txt" 2>&1 || echo "exit code $?"
    out=$work/out$start.txt log=$work/log$start.txt
    cp mods/wml.log "$log"
    if [ -n "$SHOW" ]; then cat "$out"; echo "-------- wml.log"; cat "$log"; fi
    expect "$out" "compiling the game code again" $((start < 3))
    for text in "END" "God mode, ragdoll" "No Clip" "Infinite ammo" "F9 CLOSE" "the game sees it as not held"; do
        expect "$out" "$text" 1
    done
    for text in "Weapon switch" "Nitrous in"; do expect "$out" "$text" 0; done
    expect "$out" "side thread got" 0
    # RB held, then D-pad Down
    for text in "195: the menu is open" "225: the menu is closed" "295: the menu is open" "365: the menu is closed"; do
        expect "$out" "frame $text" 1
    done
    expect "$log" "(MH_OK)" 1
    expect "$log" "couldn't hook" 0
    expect "$log" "could not hook" 0
    expect "$log" "FAILED" 0
    expect "$log" "an error on purpose" 1
    [ "$(grep -c "Lua error" "$log")" = 1 ] || { echo "FAILED: Lua errors"; failed=1; }
    [ "$(grep -c "probe: .* ok" "$log")" = 12 ] || { echo "FAILED: probe checks"; grep "probe:" "$log"; failed=1; }
    grep "on average\|another thread\|functions hooked" "$out" "$log" | sed 's/^[^:]*://'
done
# Start 4: deleted after the menu has worked. It goes on working and nothing is said.
echo "======== start 4, compiler folder deleted later"
mv compiler ../compiler
wine SaintsRow.exe > "$work/out4.txt" 2>&1 || echo "exit code $?"
cp mods/wml.log "$work/log4.txt"
mv ../compiler compiler
expect "$work/out4.txt" "message:" 0
expect "$work/out4.txt" "F9 CLOSE" 1
expect "$work/log4.txt" "using the game code built before" 1
expect "$work/log4.txt" "(MH_OK)" 1
[ $failed = 0 ] && echo "ALL OK" || exit 1
