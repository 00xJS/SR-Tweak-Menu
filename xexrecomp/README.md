# SR Tweak Menu on SaintsRow-XEXRecomp

[SaintsRow-XEXRecomp](https://github.com/TGP482/SaintsRow-XEXRecomp) is another PC port of Saints Row (2006).
It runs the same disc version as Saints Reborn, so nearly every address the menu uses is the same there. What it
doesn't have is script mods. `winmm.dll`, built from this folder, adds them.

**State: works, and it's new on this port. Not every option has been tried here.** Tell us what works and what
doesn't in the #saints-row channel on the [XEXRecomp Discord](https://discord.gg/f9Y89GWGm), with your version of SaintsRow-XEXRecomp, the
row of the menu, and `mods\wml.log` if you can.

## Install

You need the USA disc's files and no Title Update (the menu switches itself off with one).

1. Close the game and look into its folder, the one with `SaintsRow.exe`. The folder `compiler` has to be there. If it's
   gone, extract the SaintsRow-XEXRecomp download over the game's folder again.
2. Copy `winmm.dll` and `mods` into that folder.
3. Start the game. It prepares the game's code again, once. That takes a few minutes, longer on a slow PC, and uses the
   whole processor. Let it finish.
4. A small window then says "The game is ready". Leave the box "Delete the compiler files" **empty** and press Start.
5. Open the menu with **F9**, or hold RB (R1) and press D-pad Down. (F5 is one of the port's own keys.)

The menu needs the compiler files for the first start and for some updates. The same box is there when
SaintsRow-XEXRecomp itself starts for the first time, so your `compiler` folder may already be gone. The menu says so
when the game starts.

| | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Open or close | F9 | RB + D-pad Down | R1 + D-pad Down |
| Move, change | Arrows | D-pad | D-pad |
| Select | Enter | A | Cross |
| Change tab | Page Up, Page Down | LB, RB | L1, R1 |
| Back | Backspace | B | Circle |

The controller buttons were tested with a simulated controller only, not with a real one yet.

On foot, Shift + Down opens the menu too, because this port turns those keys into RB and D-pad Down. F9 closes it.

`mods\wml.log` says what happened. A line with `OFF:` names the reason if the menu isn't there.

Save tweaks for next time (Settings) keeps switches and numbers. Time of day is a one-time change and isn't kept; Freeze time is.

To update the menu, close the game and copy the new `winmm.dll` and `mods` over the old ones. Your saved tweaks, looks
and places stay. `mod.ini` goes back to its defaults, so keep a copy if you changed something in it.

After an update of SaintsRow-XEXRecomp itself the next start prepares the code again, with the menu's functions. Leave the
box empty there too.

To remove it, delete `winmm.dll` and `mods\SRTweakMenu`. The functions added to
`compiler\config\game.overrides` do no harm; the list from before is next to it as `game.overrides.before-mods`.

## What isn't there

- Whatever changes game files: Movement styles and variants, Nitrous in every vehicle, the rewards kept in your
  save, Clothing mods, the vehicle and damage numbers in `mod.ini`
- Weapon switch (the port has its own number keys) and the plain text look, which are DLLs made for Saints Reborn
- Bloom, and the part of the filters that goes beyond colour
- SR Creator, and the menu's Creator tab
- The menu's First person rows, which switch Saints Reborn's own mod. Newer builds of the port have a first person
  view of their own (B)

## Saves from Saints Reborn

You can copy a Saints Reborn save over. Saints Reborn adds sliders to the character page, so without the menu
such a character has black skin here. The menu puts skin and hair right when the save loads and doesn't touch the
save itself. Body Type and the movement and voice choices of Saints Reborn's own character page aren't there.

Don't save over a Saints Reborn save here with the menu taken out: the wrong skin would then be stored. Keep a
copy of the original save.

## How it works

- Windows loads `winmm.dll` from the game's folder. It passes every call on to Windows' own.
- The port compiles the game's code on the player's PC and takes shortcuts between functions.
  `compiler\config\game.overrides` is its own list of functions that may be replaced and so get none. The loader adds
  the functions named in each mod's `hooks.txt`, and has the port compile again if the list grew.
- Once `SaintsRow.dll` is loaded, it is checked (disc version, no Title Update, tables). On the game's first frame
  each `mods\<mod>\main.lua` with a `mod.ini` starts, with the `wml` functions of Saints Reborn's mod loader that
  the menu uses. `wml.host` is set, so a mod can tell where it is.

If the menu hooks a new function, run `python -I tools/run_lua.py tools/list_hooks.lua SRTweakMenu xexrecomp/hooks.txt`.
A forgotten one is off on the first start; the loader notes it in `mods\wml_hooks.txt` and the next start has it.

## Build and test

`build.sh` builds the loader, `package.py` puts the files to copy together, `test/run.sh` tests both without the game.
Each says at its top what it needs.
