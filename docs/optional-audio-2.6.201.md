# Optional local audio in 2.6.201

The phone, Bullet Time, Slim Jim and vehicle sound code is part of the mod.
The WAV files from other games and sound packs are separate from this repository.
If your installation already has a local `gta_sfx` folder, back it up before
replacing the mod. Restore it beside `SRTweakMenu/mod.ini` after updating.

Use the checker from a repository checkout to see which files your installation has:

```text
python tools/check_optional_audio.py "path/to/SRTweakMenu"
```

The report groups all 97 filenames by feature and checks their WAV headers.
It exits with status 1 if any cues are missing or have an invalid header. This
check does not play sounds or verify the game mixer. Use locally available
files you are authorized to use.

## In-game checks

- Open the phone, scroll, select an entry, send a message and listen for the
  incoming alert. Close the phone and check that its sound does not loop.
- Start and stop Bullet Time, drain it to the warning threshold, and listen
  for the transition cues. Check that world audio slows during Bullet Time
  and returns to normal afterward. World audio pitch is a separate runtime
  setting from the local WAV files.
- Test Slim Jim, window smashing, ignition and the trunk on several vehicle
  types. Then run without the optional folder to check the fallback behavior.
- Start the game twice with the same version. The compact What's New prompt
  should appear only on the first boot. It remains available under Settings >
  Updates.
