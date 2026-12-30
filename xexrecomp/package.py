#!/usr/bin/env python3
"""package.py <winmm.dll> <out folder>

Puts the files for SaintsRow-XEXRecomp together in <out folder>, to copy over the port's own folder: winmm.dll and
mods/SRTweakMenu without the parts made for Saints Reborn only.
"""
import pathlib
import re
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent
LEFT_OUT = {"menu_overlay.dll", "menu_overlay.c", "weapon_switch.dll", "patch.lua"}
SETTINGS = {
    "menu_key": "F9",  # the port has the D-pad on F5 to F8
    "fov_multiplier": "1.0",  # the port's own view until someone asks for a wider one
}


def main():
    dll, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    mod = out / "mods" / "SRTweakMenu"
    files = subprocess.run(["git", "-C", ROOT, "ls-files", "SRTweakMenu"], capture_output=True, text=True, check=True)
    for name in files.stdout.splitlines():
        source = ROOT / name
        if source.name in LEFT_OUT:
            continue
        target = out / "mods" / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
    ini = (mod / "mod.ini").read_bytes()
    for name, value in SETTINGS.items():
        ini, n = re.subn(rb"(?m)^%s = \S+" % name.encode(), f"{name} = {value}".encode(), ini)
        assert n == 1, f"{name} is not in mod.ini once"
    (mod / "mod.ini").write_bytes(ini)
    shutil.copyfile(HERE / "hooks.txt", mod / "hooks.txt")
    # The port reads a mod's "files" folder as game files, or all of the mod if there is none.
    (mod / "files").mkdir(exist_ok=True)
    (mod / "files" / "readme.txt").write_text("Game files this mod replaces go here. There are none.\n")
    shutil.copyfile(HERE / "LICENSES.txt", mod / "LICENSES.txt")
    shutil.copyfile(dll, out / "winmm.dll")


main()
