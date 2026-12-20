"""Install SR Tweak Menu from this repo into a Saints Reborn mods folder.

    python -I tools/install_menu.py [--mods C:/Games/SaintsReborn/dist/mods] [--ref HEAD] [--no-backup]

Copies every file git tracks under SRTweakMenu/ (as committed at --ref, so
work in progress never ships by accident) over the installed copy, and:

- keeps the player's own values in mod.ini: the repo's mod.ini (new keys,
  comments, version) is written with every key the installed one already set
  carried over, except `version`;
- never touches what the menu writes for the player (saved_tweaks.ini, *.txt
  state files, add-on presets, saved builds): they aren't tracked, so they
  stay as they are;
- backs up the installed copy first to <dist>/SRTweakMenu-backup-<version>-<time>,
  next to `mods`, not inside it (a folder inside `mods` shows up in the mod
  loader as a second SR Tweak Menu).

Close the game first: a running game keeps the old Lua loaded.
"""
import argparse
import datetime
import os
import re
import shutil
import subprocess
import sys

KEY = re.compile(r"(\s*)([A-Za-z0-9_]+)(\s*=\s*)(.*?)(\s*)$")


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, check=True).stdout


def ini_values(path):
    values = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf-8", errors="replace"):
            if line.lstrip().startswith(";"):
                continue
            m = KEY.match(line)
            if m:
                values[m.group(2)] = m.group(4)
    return values


def merge_ini(repo_text, mine):
    out = []
    for line in repo_text.splitlines(True):
        m = KEY.match(line)
        if m and not line.lstrip().startswith(";") and m.group(2) in mine and m.group(2) != "version":
            end = "\r\n" if line.endswith("\r\n") else "\n" if line.endswith("\n") else ""
            line = m.group(1) + m.group(2) + m.group(3) + mine[m.group(2)] + end
        out.append(line)
    return "".join(out)


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser()
    ap.add_argument("--mods", default="C:/Games/SaintsReborn/dist/mods")
    ap.add_argument("--ref", default="HEAD")
    ap.add_argument("--no-backup", action="store_true")
    a = ap.parse_args()

    dst = os.path.join(a.mods, "SRTweakMenu")
    if subprocess.run(["tasklist", "/FI", "IMAGENAME eq saintsrow.exe"], capture_output=True, text=True).stdout.count("saintsrow.exe") and os.name == "nt":
        print("note: a saintsrow.exe is running; the new files take effect on its next start")

    if os.path.isdir(dst) and not a.no_backup:
        old = ini_values(os.path.join(dst, "mod.ini")).get("version", "old")
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        backup = os.path.join(os.path.dirname(os.path.abspath(a.mods)), f"SRTweakMenu-backup-{old}-{stamp}")
        shutil.copytree(dst, backup)
        print("backup:", backup)

    mine = ini_values(os.path.join(dst, "mod.ini"))
    files = [f for f in git(here, "ls-tree", "-r", "--name-only", a.ref, "SRTweakMenu").decode().splitlines() if f]
    for f in files:
        rel = f[len("SRTweakMenu/"):]
        data = git(here, "show", f"{a.ref}:{f}")
        if rel == "mod.ini":
            data = merge_ini(data.decode("utf-8"), mine).encode("utf-8")
        out = os.path.join(dst, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        with open(out, "wb") as fh:
            fh.write(data)
    print(f"installed {len(files)} files, version {ini_values(os.path.join(dst, 'mod.ini')).get('version')}")


if __name__ == "__main__":
    sys.exit(main())
