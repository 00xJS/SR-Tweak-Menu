# UI+ live reactions, 1.9.22

Saints Row '22 HUD: live reactions and UI+ polish

- Installed the accepted heavy-pistol, shotgun, assault-rifle and RPG
  reactions. Grenade/Pipe Bomb throws have their own softer motion;
  actual nearby explosions react according to distance, direction and
  native spatial audio/obstruction, including while unarmed.
- Added individual 0–200% intensity sliders for every impact/weapon/throw/
  explosion reaction. Existing motion switches and saved settings remain.
  Death gets its own toggle: contents disappear, all bars empty/blacken,
  then the HUD fades. Off restores native death drawing.
- Fixed early MP3 redirection so native playlist metadata describes the
  MP3 file, rather than the original WMA path. Added failed-start recovery
  and EOF advancement when playback has stopped; pause/manual mid-song
  stops remain respected.
- Armed standing styles now choose real weapon holds before unarmed
  stances. Reload Character rebuilds movement caches, rebinds the equipped
  weapon and reapplies animation/expression state after rebuilding the body.
- Low-health vignette shares the HUD's native warning beat/tail. Exhaustion
  draws below red, and both draw before HUD elements after native 2D setup.
  Unarmed damage, sprint and attack reveal the HUD with a matching fade-in.
- Cash remains visible with the SR22 HUD even after the native money timer
  expires. Money/homie sliders show temporary previews only while focused.
  Homie layouts: vertical column, horizontal row, or groups of three, with
  bounded sliders and scaled spacing. Twelve preview positions are supplied;
  the existing native follower capacity is unchanged.
- Facial Expressions includes a Juiced compatibility test for the 26 supplied
  SR2 PC face clips. These require format conversion and face-channel
  retargeting for SR1's morph system; unsupported clips are not offered as
  playable expressions or loaded into the game.

Full offline regression/syntax checks pass. Native hook addresses were
checked against the local generated game sources. No game launch, desktop
input or screenshots were used; live audiovisual behavior needs in-game
verification after restarting.

Verified native event sites: successful local fire 82470A50 (shared hook);
projectile release 8241FCB0; common explosion 82138AE8; sound submission
821FE3E8 (shared hook); spatial audio update 820FFD28. Audio handles are
validated by slot and generation; pending cues expire after 350ms. The
pre-mixer gain uses the native +28/+32/+36/+40 product, preserving distance
and occlusion response independently of master volume. Events and offsets
are bounded and cleared on pause, death, player replacement or motion off.
