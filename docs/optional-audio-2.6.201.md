# Audio in 2.6.201

This branch includes 90 sound effects from Grand Theft Auto V and Max Payne 3.
The project includes these game cues for noncommercial distribution based on
permission reported by the project maintainer from Rockstar Support. The cues
remain Rockstar's material and are outside this repository's software license.
Do not redistribute the bundled cues for profit.

The seven phone cues are included too:

- `phone_scroll`, `phone_back`, `phone_select` and `phone_send` are Saints Row's
  own menu sounds, reworked by itsMJQ to sound like a 2006 phone speaker.
- `phone_message`, `phone_waiting` and `phone_notice` are cut from "Mobile Phone
  Vibration Sound Effect" by Car Features (youtube.com/watch?v=h3axmXESErA).
  itsMJQ reports it is royalty free. The video page itself states no licence;
  its description offers the sound "for your edit works".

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
