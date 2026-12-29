# SR Tweak Menu 1.9.30

- Adds Body gender as the third slider in Customize > Body, after Muscle and Fat.
- Slide left from 0 to -50 to blend your original male player into a female body and face. -25 is halfway. Breasts are modeled in the mesh and shrink continuously toward 0. The center restores the original male model; the right half keeps it male.
- Transfers the body shape to stock clothing and accessories, using separate fits for the Muscle and Fat combinations. Keeps the SR1 skeleton, animations, clothing layers and textures.
- Saves the choice separately and includes it in Saved Presets. On a fresh game session, select the slider to resume the saved shape.
- Loads converted data incrementally after an in-game selection. The working startup patch and original streamed game assets are unchanged. Body and clothing wait until all needed data is ready; unsupported custom clothing pauses the transfer.

This is an initial body/face retarget, including fitted breast volume on SR1's mesh. It does not replace the skeleton with SR2 bone indices. Offline mesh comparisons and runtime tests are provided; actual save loading, animation and clothing fit still need an in-game check. The game was not launched by the agent.

The local SR2 body-gender and paired face-gender targets drive the transfer.
Torso landmarks account for the different spine joint heights in SR1 and SR2.
A fitted paired breast volume restores the form on SR1's flatter chest mesh.
The same volume deformation is sampled on body and clothing at four native
Fat/Muscle corners, then blended at runtime. Normals and tangents follow the
deformation Jacobian. Mesh topology, UVs, skin weights and rig indices remain
native. All 596 stock customization mesh names are cataloged.

Private format-2 banks use the original parser and GPU command pipeline.
They are registered from the game update, with at most 32 KiB copied per
update, never from a render hook. Banks are grouped by vertex count and the
body uses its own bank to bound the transient GPU allocation overhead.
No vertex buffers or shared model resources are permanently modified.
Front-end/loading states and unknown clothing fail closed. The player's
stable body remains shaped during cutscenes and death; NPCs remain native.

Offline previews use the native per-material primitive strip boundaries.
The earlier preview incorrectly joined separate strips; it is superseded
by the labeled 12-build comparison and face/breast detail image.

The final offline pass checks 934,872 native triangles across the four
Fat/Muscle corners, with no new normal reversals on the player body.
Coarse garment triangles receive an outward clearance correction where
needed, with a slope-limited transition into neighboring vertices. The
result passes 684 sampled torso-clearance checks without introducing a new
skin/garment intersection in those checks. Rigid medallions retain their
shape and follow the local rotation/translation at their necklace anchor.

A small native nose-wing crease is protected so the female facial shape
stays compatible with imported expressions. All 42 imported keys were
checked at 0, -25 and -50 across skinny, muscular, fat and blended builds:
no additional face normal reversals outside the native eyelid region.
The original startup patch, streaming pools and native save data remain
unchanged. The game was not launched; live appearance, clothing animation
and save loading remain unverified.
