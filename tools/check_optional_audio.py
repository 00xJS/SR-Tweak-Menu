"""Check an installed SR Tweak Menu folder for optional local audio cues."""

import argparse
from pathlib import Path


def numbered(prefix, count):
    return {f"{prefix}_{i}.wav" for i in range(1, count + 1)}


CAR_CLASSES = ("luxury", "muscle", "small", "sports", "suv", "truck", "van")
TRUNK_CLASSES = ("muscle", "small", "sports", "truck", "van")
CUES = {
    "Phone": {f"phone_{cue}.wav" for cue in (
        "back", "message", "notice", "scroll", "select", "send", "waiting"
    )},
    "Bullet Time": {
        "srt_bt_in.wav", "srt_bullet_time.wav", "srt_bt_low.wav", "srt_bt_out.wav"
    },
    "Slim Jim": numbered("jim", 8) | {"jim_catch.wav", "jim_open.wav"},
    "Locked Cars": (
        numbered("alarm", 6) | numbered("glass", 6) | numbered("sputter", 5)
        | {f"start_{kind}.wav" for kind in CAR_CLASSES}
        | set().union(*(numbered(f"wire_{kind}", 6) for kind in CAR_CLASSES))
        | {f"trunk_{action}_{kind}.wav"
           for action in ("open", "close") for kind in TRUNK_CLASSES}
    ),
}


def is_wave(path):
    try:
        with path.open("rb") as stream:
            header = stream.read(12)
        return len(header) == 12 and header[:4] == b"RIFF" and header[8:] == b"WAVE" and path.stat().st_size > 44
    except OSError:
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mod_folder", type=Path, help="The installed SRTweakMenu folder")
    args = parser.parse_args()
    if not (args.mod_folder / "mod.ini").is_file():
        parser.error("mod_folder must point to a SRTweakMenu folder containing mod.ini")
    directory = args.mod_folder / "gta_sfx"
    unavailable = 0
    for group, files in CUES.items():
        missing = sorted(name for name in files if not is_wave(directory / name))
        print(f"{group}: {len(files) - len(missing)}/{len(files)} WAV headers found")
        for name in missing:
            print(f"  {name}")
        unavailable += len(missing)
    return int(unavailable > 0)


if __name__ == "__main__":
    raise SystemExit(main())
