-- Written by assets/window_smash/export_smash_anim.py: the window smash take (window_smash.anim_xbox2).
-- Frames are the take's, 30 a second; the door face is door_ahead_m in front of where it starts,
-- and its body faces facing_deg to the right of straight at the door. segments: where each part of the
-- take sits in the file ({ sill or false, first take frame, last take frame, first file frame }).
return {
  frames = 221,
  fps = 30,
  hit = 136,
  look = 62,
  step_in = 100,
  reach = 178,
  unlock = 182,
  bytes = 33288,
  file_frames = 399,
  door_ahead_m = 0.372,
  facing_deg = 4.5,
  segments = {
    { 1.00, 0, 210, 0 },
    { 0.75, 126, 210, 211 },
    { 1.25, 126, 210, 296 },
    { false, 203, 220, 381 },
  },
}
