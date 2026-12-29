# SR Tweak Menu

An in-game cheat menu for Saints Reborn
([Windows](https://github.com/whompay/SaintsReborn) /
[Mac](https://github.com/00xJS/SaintsReborn-Mac)).

## Install

1. Download this repository (**Code > Download ZIP**) and unzip it.
2. Copy the `SRTweakMenu` folder into your mods folder:
   - **Windows:** `dist\mods\` inside your Saints Reborn folder
   - **Mac:** `~/SaintsReborn/dist/mods/`
3. Start Whompay's Mod Loader, tick **SR Tweak Menu** and press **Play**.
   The first time, restart the game once so it loads the menu's player
   animation set (used by Movement styles).
4. In game, open the menu:
   - **Keyboard:** F5
   - **Xbox controller:** hold RB and press D-pad Down
   - **PlayStation controller:** hold R1 and press D-pad Down

Updating: delete the old `SRTweakMenu` folder first, so files from an older
version or another build aren't loaded with the new one. Keep `saved_tweaks.ini`
and your other saved `.txt` files if you want your setup back.

From a clone of this repository, `python -I tools/install_menu.py` does the
update for you (pass `--mods <your mods folder>` if it isn't
`C:/Games/SaintsReborn/dist/mods`). It installs what is committed, keeps your
`mod.ini` values and saved files, and backs up the old copy next to `mods`.

For the 2.6.201 audio filenames and in-game checks, see [Optional local audio](docs/optional-audio-2.6.201.md).

## Controls

| | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Open / close menu | F5 | RB + D-pad Down | R1 + D-pad Down |
| Move | Up / Down | D-pad Up / Down | D-pad Up / Down |
| Change value / browse list | Left / Right | D-pad Left / Right | D-pad Left / Right |
| Select / open a page | Enter | A | Cross |
| Change tab | PgUp / PgDn | LB / RB | L1 / R1 |
| Back a page / close | Backspace | B | Circle |
| Stop a pose or repeating action | Shift + Up | RB + D-pad Up | R1 + D-pad Up |
| Page buttons (Randomize, Show / Hide clothing) | R, C | X, Y | Square, Triangle |

Outside the Customize tab you can still walk, drive and look around with the
menu open. Settings > Hold Back/Select opens the menu adds a third way to open it
(hold Back or Select; a short tap still reaches the game).

## Features

Every row in the menu, tab by tab, in the menu's order. **Bold** names are
pages; every row has a help line in the menu.

### Player
- **Health & damage:** God mode, No ragdoll, Health multiplier, Fall damage,
  No health regen, Heal on D-pad down, Refill health, Kill yourself
- **Movement:** No clip, Infinite sprint, Sprint presets (Multiplayer, Pimp,
  Short), Run boost and Run speed, High jump and High jump boost, Game jump
  height, Soft landing, Quick crouch, Crouch while moving, Swim speed
- **Notoriety:** Never wanted, Saints are enemies, Gang you side with, No
  cops, No gangs, Never busted, Max notoriety, and a level for each of
  Police, Los Carnales, Vice Kings, Westside Rollerz and Saints
- **Bodyguards:** Spawn bodyguard, Character homie group and Spawn character
  homie, Bodyguard squad (4), Dismiss all homies, Homie limit (1 to 10)
- **Unlocks:** all music, all collectibles, all clothing, multiplayer
  clothing, reward clothing; rewards kept in your save (Bulletproof,
  Explosion-proof, Crash-proof, Police forget fast, Gangs forget
  fast)
- **Items:** food (Chicken Bazooms, The Fist, The Twins, Big Swallow) and
  drugs and drink (Spliff, Blunt, Pipe, Bong, 40 oz., Gin N' Juice, Cognac,
  Bubbly), one at a time or Give all
- Money +$50,000, Respect +5,000

### Weapons
- Infinite ammo, No reload, Rapid fire, One-hit kill, Heavy knockback,
  Perfect aim, No melee lock-on, Reload in cars, Multiplayer Pimp Slap
- **Special ammo:** Rocket ammo, Fire ammo, Money gun and its bill, Explosive
  punches and Punch blast size
- **Aiming & switching:** Aim style (the game's own, Precise Aim or Fine Aim);
  **Precise Aim camera** (aim camera, zoom, field of view, height, shoulder,
  reset, save as my camera); Fine Aim zoom and spread; Aim button; Precise
  Aim turning, aim turn speed and stick deadzone; Fine Aim aim turn speed; Weapon switch,
  Weapon switch D-pad, Weapon wheel tap
- **Skins:** a colour for each of 18 weapons, and All back to the original
- Give weapon (any, including the Pimp Slap), **Give weapons** (a page of
  every weapon, or Give all), **Remove weapon** (the ones you carry), Give
  item with How many, Give every weapon, Refill all ammo

### Vehicles
- Vehicle god mode, Repair vehicle
- **Toughness:** Tank mode, Bulletproof glass, Bulletproof tires, No
  explosion fling
- **Handling:** Extra car grip, Nitrous in every vehicle (on from the next
  start), Extra top speed, Bouncy cars and Bounce strength, Less stiff cars
  and Spin damping
- **Look:** **Customize vehicle**, Paint vehicle, Secondary color, Licence
  plate number (Random, Custom or a preset), **Custom plate text** (your own
  plate, up to 7 characters, centred), Licence plate style (Stilwater or Bill
  Ender Autos), Brake lights when stopped
- **Driving camera:** Free camera in cars, Camera resets after (moving and
  stopped), Camera swing-back speed, Camera follows the nose, Free drive-by
  camera, No camera swing getting in, Field of view at top speed
- Spawn vehicle (79, plus 24 blinged), Remove spawned vehicles, Deliver to
  garage, Destroy vehicle

### World
- Weather, Christmas snow (Snowfall, White ground, Muddy tracks,
  Frozen water), Sky, No fog, Time of day, Freeze time, Clear streets, Restore
  streets, Stores open 24/7, Free shopping
- **People:** Spawn person (188), Spawn 10 random people, Spawn a crowd (40),
  Remove spawned people, Everybody... (dance, pose and more), Ragdoll all
  NPCs, Kill everyone, Gangs drive ordinary cars, Gangs and police without
  guns
- **Drops:** Drop cash around me, Money rain (bills a second, bill), Drop
  weapons around me, Cash drop chance
- **Districts:** District, Give it to (a gang, the starting owners or your
  story progress), Hand it over, Reveal the whole map

### Visual
- Hide HUD, Map arrow shows where you face, Letterbox (cutscenes too),
  Filter, Render mode (no sky, no textures, no people, people only, Pitch
  Black), Draw distance, Bloom, Saturation
- **Camera:** Field of view, Over-the-shoulder camera (Shoulder offset,
  Shoulder camera closer), First person and First person field of view,
  Camera turn speed
- **Free camera:** Free camera (fly it, or leave it on a shot and play from
  there, also in cutscenes), Free camera mode, Freeze world
- **UI+ > HUD options:** HUD styles (itsMJQ's reactive HUD), HUD style
  (Default+ or SR '22), a **Default+ HUD** and an **SR '22 HUD** page (HUD
  motion, camera sensitivity, reactive motions and their strength, a
  reaction and intensity for car impacts, high landings, fast vehicle exits,
  knockdowns, each heavy gun, throws and nearby explosions, death fade,
  homie placement and layout, money and homie positions, resets), Low
  health visuals, Low sprint visuals, Low health sound echo

### Teleport
- Cribs, **Saved places** (save this spot, go back, rename, delete),
  **Stores** (clothing, jewelry, hair, surgeons, tattoos, guns, liquor,
  music, mechanics), **Activities** (every activity by gang), **Strongholds**,
  Teleport to waypoint, Auto-teleport to waypoint

### Creator
Needs the SR Creator mod (below). Every row but the first shows once Creator
mode is on.
- Creator mode, Build camera, Grid snap, Piece, Place piece, Snap to last
  piece, Flip piece, Pick up nearest, Undo last piece, Move whole build, Clear
  build, Build slot, Save build, Load build

### Models
- Model group, Player model, Switch to model, Restore Playa model, Reload
  character, Character dialogue, **Voice**
- Stance, Walk, Run, Sprint, Melee & throw run, Combat and Melee combat
  styles for the model you play as
- Animation fallback, Cloth physics

### Customize
- For a model: Race / variation, Head, Hair, Top, Bottom, Shoes,
  Accessories, Body, Colours, Mix variations (experimental), Random look,
  Reset look
- **Face & Body** (as yourself): **Saved presets** (20), **Head** (face
  scaling, brow, nose, mouth, chin and jaw, cheeks, ears), **Eyes**, **Hair**
  (hair, beard, mustache, sideburns, eyebrows), **Body** (muscle, fat, Body
  type), **Skin**. Randomize (X / R) on every page; clothes come off while
  you edit (Show / Hide: Y / C)
- **Style:** **Saved outfits** (20), **Remove clothing**, **Clothes**
  (Randomize: X / R), **Jewelry**, **Tattoos**
- **Voice**, **Facial expressions** (the game's six, 26 imported from Saints
  Row 2, Reactive expressions), **Movement** (stance, walk, run, sprint,
  melee and throw run, combat, melee combat)
- Restore outfit, Customization pose
- **Reactions and physics:** Reactive expressions, Voice reactions, Mouth
  moves when you talk, Breast physics
- **Clothing mods** (from the next start): Playa Choice clothing, Work boots,
  Saints Row 2 hair

### Emotes
- **Poses** and **Actions** by the game's categories (with props), **Voice
  lines**, Stage a scene (dance pairs, strip club, house party), Stop posing,
  Clear scene, Repeat action and Repeat interval, D-pad taunts (left and
  right, up too, or multiplayer style)

### Settings
- All tweaks (the master switch), Menu look (plain text or itsMJQ's game
  look), Hold Back/Select opens the menu (off at start), Menu background
- **Show active tweaks** (every changed setting by where it is, changed
  there or all put back at once), Save tweaks for next time, Forget saved
  tweaks, **Restore menu defaults**, **Restore game defaults**
- **Game & saving:** Skip intro, Load last save and Load last save after,
  Quick save (F12), Pause cutscenes, No tutorial popups

Cheats start off; a few quality-of-life rows start on (crouch while moving, field of view x1.2, the driving camera), as `mod.ini` sets. **Settings > Save tweaks for next time** makes the menu start the way you've set it. Every menu row has a help line. See
`SRTweakMenu/CHANGELOG.md` for what changed.

### itsMJQ's 2.6.201 additions
- **Saints Row: The Inner Circle:** calls, texts, jobs, rescues and talks at the church with Gat, Aisha, Julius, Dex,
  Troy and Lin
- **Saints Row: The Hard Way:** Limited Weapons & Cash Storage, Locked Cars, No Witnesses
- **HUD and map:** more HUD styles, 4K map, GPS route
- **Driving and Bullet Time:** cruise control, a new Bullet Time look and handling
- **Updates:** a What's New page after an update, also under Settings > Updates

Some of them need files that are not in this repository (game sounds, Saints Row 2 styles, HUD pictures, the 4K map). The full list of changes
is in [CHANGELOG-itsMJQ.md](SRTweakMenu/CHANGELOG-itsMJQ.md).

## Settings

Every number is in `SRTweakMenu/mod.ini`, and the add-ons' own settings
(keys, sensitivity, accuracy) are in `SRTweakMenu/addons/<add-on>/settings.ini`.
Restart the game after changing them.

Don't tick the standalone Precise Aim, Fine Aim or Weapon Switch mods as well:
SR Tweak Menu already includes them.

## SR Creator

A second mod in this repository (`SRCreator` folder, test build) for building
stunt parks in the city out of 26 kinds of piece: ramps, kickers, curves, a
half pipe, platforms, bridges, blocks, towers, walls, a drum and stairs. Pieces
are solid: you can drive and jump them.

- Copy `SRCreator` into your mods folder next to `SRTweakMenu` and tick
  **SR Creator** in the mod loader.
- It needs `sr_alwaysload01.bbchunk_xbox2` in its folder. That file is made
  from your own copy of the game's chunk with `build_chunk.py`, so it is game
  data and isn't in the repository.
- F7 (or LB + Back) turns the creator on; the controls show on screen. The
  Creator tab in the menu does the same with rows.
- F6 (or Back) flies a build camera: WASD / left stick, E Q / RT LT up and
  down, Shift faster. The piece goes where you look.
- Builds clear when the game closes. Save one on the Creator tab (5 slots) to
  keep it, and load it again any time.
- Up to 26 pieces at once for now.

## Works with

- **SaintsReborn Music Player** with its `MP3_Stocks` song copies: the next
  song starts by itself and the music follows the pause menu's volume.
- **HomieHeads**: HUD heads for recruited gang members and characters
  without a head picture.

## Notes

- Private play only: story co-op and private parties, not public matches.
- The repository contains no game files. The release zip carries the converted
  assets itsMJQ's rows load (body type, imported faces, Saints Row 2 hair,
  Playa Choice and the work boots); they stay out of git.

## Credits

- Saints Reborn and its mod loader by Whompay. Saints Row by Volition.
- The quality-of-life rows follow ideas from the Saints Row 2
  [Juiced Patch](https://github.com/kobraworksmodding/Saints-Row-2-Juiced-Patch)
  by Kobraworks Modding (Soaa, Tervel, Clippy95, Scanti and contributors);
  they're written for Saints Row 1 and contain none of its code.
- Several rows follow ideas from Saints Row (2006) mods on
  [saintsrowmods.com](https://www.saintsrowmods.com/forum/forums/saints-row-2006.237/):
  the weapon Color Tints, Hardcore Edition and Stilwater+ (Ricsow), the
  Stamina Mod, Saints of Rage, Gangs drive civilian cars, More Unlockable
  Unlock Rewards, Bouncy Cars (Ricsow), Simply Less Damping (B Dawg), Fully
  explored map + 24/7 Stores (Ricsow), Gangs of Stilwater (Jacob_MP) and
  Tervel's "Enable MP actions in SP" patch. None of their files are used:
  the menu does the same live, on the game's own data.
- **itsMJQ**: the Models and Customize tabs, movement styles, the emotes
  pages, voice lines and voices, character homies, customize vehicle, store
  and activity teleports, unlocks, render modes, the UI+ screen effects, the
  music fixes, the menu's pages and moving with the menu open, the HUD
  styles, body type, imported facial expressions, reactions, districts back
  to your story progress, and the findings behind them (see the changelog).
- Playa Choice by CommyGT and the Timberland boots mod, from
  [saintsrowmods.com](https://www.saintsrowmods.com/forum/forums/saints-row-2006.237/),
  brought in by itsMJQ (clothing only).
- [Precise Aim](https://github.com/Eazeepz/Precise-Aim) and
  [Weapon Switch](https://github.com/Eazeepz/Weapon-Switch) by Eazzy (Eazeepz),
  and [Fine Aim](https://github.com/car123609/SaintsReborn-Fine-Aim-Precision-Gunplay)
  by car123609, included with their permission.
- Weapon Switch uses [MinHook](https://github.com/TsudaKageyu/minhook) by Tsuda
  Kageyu (BSD 2-clause, `SRTweakMenu/addons/weapon_switch/MINHOOK_LICENSE.txt`).

SR Tweak Menu's own code is MIT licensed, see `LICENSE`. The add-ons in
`SRTweakMenu/addons` remain their authors' work.
