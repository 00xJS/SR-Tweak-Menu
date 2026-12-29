# Current status: native SR1 facial retarget (1.9.29)

- Rebuilds all 26 imported faces for SR1's native facial shapes instead of
  copying a rough SR2 joint deformation directly onto nearby SR1 vertices.
- Corrects the jaw rotation convention so open-mouth source keys lower the jaw.
- Uses SR1's authored eyelid, speech and expression deformation on the body
  and each matching facial-hair mesh. Left and right controls preserve the
  source asymmetry. Normal data is kept at the native length.
- Keeps every expression entry, duplicate numbering, saved choice and setting.
  The working startup patch and separate loading path remain unchanged.

These are SR1 retargets of the source expressions, fitted to SR1's facial
shapes; they are not direct playback of SR2's facial bones. All 26 remain
numerically distinct. Blank is neutral and the torso remains fixed.

Offline checks on all 42 keys and 34 banks pass. On the reference SR1 face,
the previous assets reversed up to 49 triangles outside the eyelids; the new
assets reverse none there. Remaining eyelid reversals belong to the native
blink region. A serialized-asset regression checks 1,360 face triangles,
normal lengths and distinct poses. Full Lua/runtime and startup checks pass.

The offline mesh preview was inspected. The agent did not launch the game;
appearance on the user's customized face still needs an in-game check.

## Previous implementation (shape transfer superseded above)

# Current status: rendered-mesh correction (1.9.28)

- Corrects the rendered-mesh lookup that prevented the imported expressions
  from being applied in 1.9.27. The body render object comes from the model
  resource at +88. Worn facial meshes come from customization component +8,
  with their name at component +0. The opaque render object has no name at +4.
- Removes the source prefix from expression names. Duplicate names are numbered
  in menu order, including the original: Angry 1 / Angry 2 and Sad 1 / Sad 2.
  Unique labels stay unchanged. Saved expression IDs remain compatible.
- Keeps the separate expression banks and the working startup patch. No facial
  packfile replacement or loading-time allocation is added. Saved imported
  choices still wait for an in-game selection before loading their data.
- Logs the first submitted expression draw for each facial mesh, so a loaded
  library can be distinguished from commands reaching a draw packet.

The updated regression uses the native model/component layout and opaque render
objects. It fails with the old resolver and passes with the correction. Full
runtime regression, Lua syntax and existing startup safety checks pass. In-game
appearance still needs user verification; the agent did not launch the game.

## Previous 1.9.27 implementation (render lookup superseded above)

# Current status: private runtime libraries (1.9.27)

- Adds 26 individual Juiced rows directly to Customize > Facial Expressions,
  alongside None and the six native expressions. Each row previews and saves
  its own imported expression.
- Uses private, separately allocated facial libraries after an in-game choice.
  No facial packfile replacements, native mesh bindings or streaming-pool changes.
  The working 1.9.26 startup patch is unchanged.
- Saved imported choices remain marked SAVED until you highlight or select the
  row after loading. They do not read expression assets or allocate libraries
  during save loading. Native saved expressions keep their existing behavior.
- Imports matching geometry for the body, eyebrows, beard, moustache and
  sideburns. Worn facial pieces are queued by rendering and loaded by the main
  update, without file I/O or allocation inside the render hook.
- Checks file sizes, checksums, headers, target count and native slot headroom
  before registering data. Missing or rejected data keeps the native drawing path.
- Preserves settings, the resident facial-hair library fix, and existing features.

Offline runtime tests pass, including saved imported selections during loading,
all 26 rows, pose interpolation, facial-piece routing, bounded render commands,
descriptor restoration, missing/corrupt data and session/registry reset handling.
All 34 banks pass the original game's format-2 parser instruction check and
retain their source pose values. These are offline checks; the installed build
still needs the user's live save-load and appearance check.

## Historical conversion notes from 1.9.25



# Juiced facial conversion - 1.9.25

Juiced expressions and facial-hair deformation

- Added all 26 Juiced facial expressions under Customize > Facial Expressions >
  Juiced expressions. Hover previews them; Accept saves the choice, and None
  clears it. Existing native expressions remain available.
- Converted the supplied clips' actual ten-joint facial deformation into 42
  source key poses for SR1's face, brows, mustaches, beards and sideburns.
  These are geometric transfers of the source data, rather than aliases for
  the six native expressions. The mesh topology and original morphs are kept.
- Fixed the facial-hair routing error in 1.9.24: component +48 points at the
  temporary customization library, which is released after mesh construction.
  Rendering now resolves each face command through the component's persistent
  facial library at +44. It retains the face's timing and per-component target.
- Worn pieces receive the same live face commands, including the new poses.
  None, previews, cutscenes, death and character replacement have cleanup guards.
- New data loads through checked virtual pack overrides; original game packs
  on disk are untouched. Saved choices and settings are preserved.

Restart the game to load the new morph data. Check both a native expression
(Surprise or Joy) and Juiced expressions while wearing facial hair.

Offline regression, syntax, asset references, numeric source deformation,
legacy-target preservation and real Lua pack override checks pass. The face
and 33 worn facial-piece libraries were generated and checked. The screenshots
confirm the previous native face expressions; the new appearance and hair
attachment correction still need the user's in-game visual check.

## Conversion details

The source assets are the 26 gml1_face_*.anim_pc files supplied with Juiced.
Their decoded facial channels are Blink, Cheeks, Eyebrow-L/R, Jaw,
MouthLower-L/R, MouthUpper-L/R and Nose. Their original source hashes and
key times are recorded in the build manifest. The source has 41 explicit
key instants; a neutral key at frame 0 is supplied for the keyless Blank clip,
for 42 baked poses in total.

The converter evaluates the source bind hierarchy, local quaternion rotations,
translations and mesh skin weights. A spatial transfer, aligned using the two
bind heads and their crown heights, moves the SR1 vertices. Position deltas are
quantized to SR1's signed 16-bit sparse morph format. Normal changes are computed
from the moved native triangle strips; the native topology is retained.

34 libraries contain the new targets: pc_facial, 12 beards, seven brows,
seven mustaches and seven sideburns. Each existing render/shadow target's header
and delta payload is preserved byte for byte, with relocated pointers. Both
reference tables are bounded and validated. Custom keys use their own checksums.
The runtime uses at most two custom commands and retains existing native ones,
within the engine's 20-command limit. Geometric transfer across different meshes
can require visual adjustment on particular customized faces.

The source and converted expression IDs are distinct from the native six
emotion IDs. No SR2 whole-body clip is played on the SR1 rig. Existing combat,
weapon-wheel, locomotion, HUD and controller code is retained.
