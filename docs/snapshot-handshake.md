# SR Tweak Menu ↔ Snapshot handshake

For Ricsow, author of Snapshot. This is a proposal: SR Tweak Menu publishes it
from the next release onwards, and Snapshot does not need to change for both
mods to keep working.

## Why

Snapshot 1.0 hooks the game's Lua do-string (`0x824F1C70`). It recognises
SR Tweak Menu's startup scripts by where they sit (`r1 + 0x5400`) and how they
start (the `_ALERT` definition, `human_set_persona("#PLAYER#"`, the
`shop_set_open_at_night` loop). It holds them back until the world is ready.
Any change to our stack layout or script text silently breaks that.

## What the menu does now

* It holds every game script itself until the world is ready, which means all
  three of these are true: the Lua state at `0x8370F8C4` is not 0, the player
  exists, and the front end is closed. It then runs the held scripts in order.
  When the world goes away (quitting to the main menu, loading a game), it
  holds them again.
* It publishes that state, plus who owns the camera, in a small block of guest
  memory. The block is rewritten when something changes and re-checked every
  game update.

## The block: guest address `0x00F0C000`

| Offset | Size | Meaning |
|---|---|---|
| +0  | u32 | Magic `0x5352544D` (`'SRTM'`). Written last, so the other fields are valid once it is present |
| +4  | u32 | Layout version, currently `1` |
| +8  | u32 | `1` = the menu now runs game scripts right away; `0` = it is holding them until the world is ready |
| +12 | u32 | The game Lua state (`*0x8370F8C4`) that +8 refers to |
| +16 | u32 | Bits: `1` = SR Tweak Menu's own camera (free camera or customise orbit view) has camera mode 5 |

Values are big-endian guest u32, as the game itself stores them (WML `read_u32`).

## What Snapshot could check instead of matching text

```cpp
constexpr uint32_t kTweakBox = 0x00F0C000, kTweakMagic = 0x5352544D;
bool TweakMenuHandshake() {
    return api->read_u32(kTweakBox) == kTweakMagic && api->read_u32(kTweakBox + 4) >= 1;
}
```

* In `GameLuaDoStringHook`: when `TweakMenuHandshake()` is true, pass every
  call straight through. The menu never sends a script before the world is
  ready, so there is nothing to hold back. Keep the current text matching only
  for older menu versions that have no block.
* Optionally, check that `read_u32(kTweakBox + 8) == 1` and that
  `read_u32(kTweakBox + 12) == *0x8370F8C4`, to confirm the menu agrees about
  which Lua state is live.
* Camera: `Begin()` already refuses while the camera is in mode 5. Bit `1` at
  +16 tells you the reason is SR Tweak Menu, if you want to show something like
  "Turn off the menu's free camera first".

## The other direction (optional, not needed today)

The menu detects Snapshot from its folder (`../Snapshot/Snapshot.dll`, and a
`mod.ini` with `name = Snapshot`). It treats camera mode 5 as Snapshot's when
neither the menu nor SR Creator owns it. If Snapshot wrote its own small block,
for example `'SNAP'` magic at a fixed address with an "active" flag, the menu
could read that instead of guessing. It could also be given an "open" request
word that the menu sets, so that a menu row could open Snapshot directly
(today the menu can only name the controls: F9, both sticks, or the pause-menu
tab).

The menu already uses these guest addresses, so please avoid them:
`0x00F00000` (overlay mailbox), `0x00F01000` (First Person),
`0x00F08000` (SR Creator), `0x00F0C000` (this block).
