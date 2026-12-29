-- SR Tweak Menu - table part.
--
-- Edits the game's tables inside the player's own packfiles. The same tables
-- live in misc.vpp_xbox2 and misc2.vpp_xbox2, so both are patched.
--
--   vehicles.xtbl          Nitro_Capable (every car can take nitrous; the
--                          menu decides who may use it), and the optional
--                          speed, torque and hitpoint settings
--   weapons.xtbl           NPC_Damage, Trigger_Type (optional settings)
--   spawn_info_ranks.xtbl  enemies' Hit_Points (optional setting)
--   gameplay_constants     Ragdoll_Melee_Impulse_Multiplier (optional)
--   GML_CUST.xtbl          adds the empty SRT_Player animation set the
--                          Movement style menu gives the player
--   unlockables.xtbl       adds the srt_* rewards Settings > Unlocks can
--                          give (free shopping, bulletproof ...); nothing
--                          has them until you pick one
--
-- Every number comes from [settings] in mod.ini; at their defaults only
-- Nitro_Capable changes. Everything else is switched live in the menu.

local PACKS = { "misc.vpp_xbox2", "misc2.vpp_xbox2" }

local S = {
  uniform        = wml.setting("vehicle_uniform", false),
  uniform_speed  = wml.setting("vehicle_uniform_speed", 140),
  torque_per_kg  = wml.setting("vehicle_torque_per_kg", 0.45),
  reference      = wml.setting("vehicle_reference", "car_2dr_exoticsports01"),
  accel_mult     = wml.setting("vehicle_acceleration_multiplier", 1.0),
  nitro_all      = true,
  npc_health     = wml.setting("npc_health_multiplier", 1),
  melee_impulse  = wml.setting("melee_impulse_multiplier", 1),
  speed_mult     = wml.setting("vehicle_speed_multiplier", 1.0),
  speed_min      = wml.setting("vehicle_speed_min", 0),
  speed_max      = wml.setting("vehicle_speed_max", 0),
  torque_mult    = wml.setting("vehicle_torque_multiplier", 1.0),
  scale_steering = wml.setting("vehicle_scale_steering", true),
  full_auto      = wml.setting("full_auto", false),
  damage_mult    = wml.setting("damage_multiplier", 1),
  hitpoints_mult = wml.setting("vehicle_hitpoints_multiplier", 1),
  debug          = wml.setting("debug", false),
  climb_in       = wml.setting("convertible_climb_in", true),
}

local function fmt(x)
  if x == math.floor(x) then return string.format("%d", x) end
  return (string.format("%.3f", x):gsub("0+$", ""):gsub("%.$", ""))
end

local function debug(...) if S.debug then wml.log(...) end end

-- Replaces the number inside every <tag>...</tag> in `xml` with f(value).
-- Returns the new text and how many values changed.
local function map_tag(xml, tag, f)
  local n = 0
  xml = xml:gsub("(<" .. tag .. ">)%s*(%-?[%d%.]+)%s*(</" .. tag .. ">)", function(open, value, close)
    local v = tonumber(value)
    if not v then return nil end
    local new = f(v)
    if new == nil or new == v then return nil end
    n = n + 1
    return open .. fmt(new) .. close
  end)
  return xml, n
end

-- Applies f to each <block>...</block> element in the <Table> section only,
-- leaving the <TableDescription> (which reuses the same tag names) alone.
local function map_blocks(xml, block, f)
  local table_end = xml:find("</Table>", 1, true) or #xml
  local head, tail = xml:sub(1, table_end - 1), xml:sub(table_end)
  head = head:gsub("<" .. block .. ">.-</" .. block .. ">", f)
  return head .. tail
end

-- ---------------------------------------------------------------- vehicles

local function speed(v)
  v = v * S.speed_mult
  if S.speed_min > 0 then v = math.max(v, S.speed_min) end
  if S.speed_max > 0 then v = math.min(v, S.speed_max) end
  return math.floor(v + 0.5)
end

-- The reference car's engine and transmission blocks, copied into every
-- vehicle in uniform mode so they all pull away alike. The top-level
-- <Engine> block is the one that starts with <Torque> or <Nitro_Capable>;
-- the <Engine> inside <Foley> is a sound name and is left alone.
local ENGINE_PATTERN = "<Engine>(%s*<[NT][a-z_A-Z]*>.-)</Engine>"
local function reference_blocks(xml)
  local ref
  for block in xml:gmatch("<Vehicle>.-</Vehicle>") do
    if block:find("<Name>" .. S.reference .. "</Name>", 1, true) then ref = block break end
  end
  if not ref then return nil end
  local engine = ref:match(ENGINE_PATTERN)
  local transmission = ref:match("<Transmission>(.-)</Transmission>")
  local mass = tonumber(ref:match("<Mass>%s*([%d%.]+)%s*</Mass>"))
  local torque = engine and tonumber(engine:match("<Torque>%s*([%d%.]+)%s*</Torque>"))
  if not (engine and transmission and mass and torque) then return nil end
  return { engine = engine, transmission = transmission, mass = mass, torque = torque }
end

local function patch_vehicles(xml)
  local changed = 0
  local ref = S.uniform and reference_blocks(xml) or nil
  if S.uniform and not ref then wml.log("vehicle_reference '" .. S.reference .. "' not found; using torque per kg instead") end
  xml = map_blocks(xml, "Vehicle", function(block)
    local n
    if S.uniform then
      -- Every vehicle gets the same top speed, and the reference car's
      -- engine and gearbox, with torque scaled by mass so a heavy car pulls
      -- away like the light one.
      local target = S.uniform_speed
      block, n = map_tag(block, "Maximum_Speed", function() return target end); changed = changed + n
      block, n = map_tag(block, "Maximum_Speed_With_Nitrous", function() return math.floor(target * 1.15 + 0.5) end); changed = changed + n
      local mass = tonumber(block:match("<Mass>%s*([%d%.]+)%s*</Mass>"))
      local special = block:match("<Special_Vehicle_Type>%s*(%a+)%s*</Special_Vehicle_Type>")
      local ordinary = (special == nil or special == "None") and not block:find("<Name>sp_eltrain", 1, true)
      if ref and mass and ordinary and block:find(ENGINE_PATTERN) and block:find("<Transmission>", 1, true) then
        local torque = math.floor(ref.torque * (mass / ref.mass) * S.accel_mult + 0.5)
        local engine = ref.engine:gsub("<Torque>%s*[%d%.]+%s*</Torque>", "<Torque>" .. torque .. "</Torque>")
        if S.nitro_all then engine = engine:gsub("<Nitro_Capable>%s*%a+%s*</Nitro_Capable>", "<Nitro_Capable>true</Nitro_Capable>") end
        block = block:gsub(ENGINE_PATTERN, function() return "<Engine>" .. engine .. "</Engine>" end, 1)
        block = block:gsub("<Transmission>.-</Transmission>", function() return "<Transmission>" .. ref.transmission .. "</Transmission>" end, 1)
        changed = changed + 2
      elseif mass and S.torque_per_kg > 0 then
        block, n = map_tag(block, "Torque", function() return math.floor(mass * S.torque_per_kg * S.accel_mult + 0.5) end); changed = changed + n
      end
      if S.scale_steering then
        block, n = map_tag(block, "Max_Speed_Steering", function() return math.floor(target * 0.5 + 0.5) end); changed = changed + n
      end
    else
      block, n = map_tag(block, "Maximum_Speed", speed); changed = changed + n
      block, n = map_tag(block, "Maximum_Speed_With_Nitrous", speed); changed = changed + n
      if S.torque_mult ~= 1 then
        block, n = map_tag(block, "Torque", function(v) return v * S.torque_mult end); changed = changed + n
      end
      if S.scale_steering and S.speed_mult ~= 1 then
        block, n = map_tag(block, "Max_Speed_Steering", function(v) return v * S.speed_mult end); changed = changed + n
      end
      if S.nitro_all and not block:find("<Name>sp_eltrain", 1, true) then
        -- Nitrous (Shift) in every car, so a random car off the street has it too.
        local c
        block, c = block:gsub("<Nitro_Capable>%s*false%s*</Nitro_Capable>", "<Nitro_Capable>true</Nitro_Capable>")
        changed = changed + c
      end
    end
    if S.climb_in then
      -- Open tops (2.6.129): eleven models (Shogun, Nelson, Venom, Eiswolf ...) are marked to skip the
      -- game's own convertible get-in and get-out ("we will not play the convertable enter/exit anims for
      -- the convertable variations of this vehicle"), so with the top down you still went in by the door.
      -- Locked Cars' "Climb In" means over the side: the game's gml1_dr_getin_conv (a foot 0.8 m up).
      local c
      block, c = block:gsub("<Ignore_Convertible_Enter_Exit>%s*Yes%s*</Ignore_Convertible_Enter_Exit>",
        "<Ignore_Convertible_Enter_Exit>No</Ignore_Convertible_Enter_Exit>")
      changed = changed + c
    end
    if S.hitpoints_mult ~= 1 then
      if not block:find("<Max_Hitpoints>", 1, true) then
        block = block:gsub("(<Name>[^<]*</Name>)", "%1\n\t\t<Max_Hitpoints>5000</Max_Hitpoints>", 1)
      end
      block, n = map_tag(block, "Max_Hitpoints", function(v) return v * S.hitpoints_mult end); changed = changed + n
    end
    return block
  end)
  return xml, changed
end

-- ----------------------------------------------------------------- weapons

local function patch_weapons(xml)
  local changed = 0
  xml = map_blocks(xml, "Weapon", function(block)
    local n
    if S.damage_mult ~= 1 then
      -- Damage the player's weapons do to others (guns and melee alike).
      -- <Player_Damage> is what the same weapon does to the player; untouched.
      block, n = map_tag(block, "NPC_Damage", function(v) return v * S.damage_mult end); changed = changed + n
    end
    if S.full_auto then
      local c
      block, c = block:gsub("<Trigger_Type>single</Trigger_Type>", "<Trigger_Type>burst</Trigger_Type>")
      changed = changed + c
    end
    return block
  end)
  return xml, changed
end

-- -------------------------------------------------------------- NPC health

-- spawn_info_ranks.xtbl: hit points per rank. The Player is a rank here
-- too (1000 hit points), and so are the homies; only enemies and civilians
-- get the NPC multiplier, the player gets their own.
local function patch_ranks(xml)
  local changed = 0
  xml = map_blocks(xml, "Rank", function(block)
    local name = block:match("<Name>%s*([^<]-)%s*</Name>") or ""
    local n
    if name == "Player" then
      if S.damage_mult == 1 then return block end
      -- The player's own melee strength.
      block, n = map_tag(block, "Melee_Damage_Modifier", function(v) return v * S.damage_mult end); changed = changed + n
      return block
    end
    if name:find("^Homie") or S.npc_health == 1 then return block end
    block, n = map_tag(block, "Hit_Points", function(v) return math.max(1, math.floor(v * S.npc_health + 0.5)) end); changed = changed + n
    return block
  end)
  return xml, changed
end

-- gameplay_constants.xtbl: how hard melee hits fling people.
local function patch_constants(xml)
  local changed, n = 0
  if S.melee_impulse ~= 1 then
    -- Global: applies to hits on the player as well, so keep it at 1 unless asked.
    xml, n = map_tag(xml, "Ragdoll_Melee_Impulse_Multiplier", function(v) return v * S.melee_impulse end); changed = changed + n
  end
  return xml, changed
end

-- GML_CUST.xtbl (one of the animation set files): one more, empty set,
-- SRT_Player, which only the player is given while a Movement style is
-- chosen. It has no animations of its own, so the menu can tell the
-- player's lookups from everyone else's and answer them from the chosen
-- style (features.lua). Its parent is the player's normal set, GML1, so
-- with the menu off it animates exactly like the game's own player.
local PLAYER_SET = [[
	<Skeleton_Set>
		<Parent_Skeleton>GML1</Parent_Skeleton>
		<Name>SRT_Player</Name>
		<Groups>
			<Group>
				<group>Default</group>
				<States></States>
				<Actions></Actions>
				</Group>
			</Groups>
		<_Editor>
			<Category>Entries</Category>
			</_Editor>
		</Skeleton_Set>
]]
-- Troy's walk at the church (inner_crew.lua, churchStyles): the gang men's set with their "walk variant 6" as its walk.
-- The clip is one GML1 already has in memory, with GML1's own footstep frames, so no file and no preload room is added.
local TROY_SET = [[
	<Skeleton_Set>
		<Parent_Skeleton>GML1</Parent_Skeleton>
		<Name>SRT_Troy</Name>
		<Groups>
			<Group>
				<group>Default</group>
				<States>
					<State>
						<ID>walk</ID>
						<Animation>
							<Filename>gml1_bs_ewalk_a.animx</Filename>
							<Preload>True</Preload>
							</Animation>
						<Triggers>
							<Trigger>
								<Name>left-foot</Name>
								<Frame>1</Frame>
								</Trigger>
							<Trigger>
								<Name>right-foot</Name>
								<Frame>18</Frame>
								</Trigger>
							</Triggers>
						<Reactions></Reactions>
						<IKs></IKs>
						<Props></Props>
						</State>
					</States>
				<Actions></Actions>
				</Group>
			</Groups>
		<_Editor>
			<Category>Entries</Category>
			</_Editor>
		</Skeleton_Set>
]]
-- Locked Cars' Slim Jim: sets of the mod's own that only the player is ever given, and only while
-- working a Slim Jim down a car window (car_theft.lua). Each one's action is the Slim Jim move
-- (assets/slim_jim/export_jim_anim.py) for one body build, in place of an unused PML1 walk/run
-- variant's file (the "... XXX" states in PML1.xtbl: preloaded, never played), with the Slim Jim
-- itself in the right hand. JIM_PROP is the items_3d.xtbl item whose mesh and texture are the
-- Slim Jim's (skeleton_key, unused by the game: build_prop_smesh.py, written below). It rides the
-- R-HandProp bone, which the move puts on the Slim Jim's own frame; it's gone once it's in the
-- back pocket. EndFrame counts the take's frames, 30 a second (half the file's keys: the stock phone answer's
-- prop ends at 28 of 56 keys, the nightstick idle's at 135 of 270, the bong's at 120 of 244), so 172 of 194
-- (slim_jim_timing.json "pocketed"; 2.6.112-2.6.115 had 372, past the end; 2.6.116 202 of 218).
local JIM_PROP, JIM_PROP_END = "skeleton_key", 184
-- 2.6.125: the window smash take (assets/window_smash, window_smash.anim_xbox2) takes the female build's slot and
-- plays as its own set's action, no prop (SRT_Smash; car_theft.lua smash()). Kept out of the packs in 2.6.123/124
-- (copied into low memory and played as a file) its track was gone at once and nothing moved; this is the way the
-- Slim Jim's moves already play in game. Women use the men's takes (stock or Fat). 2.6.133: pml1_bs_walk_e holds the
-- tall cars' take (SRT_SlimJim_Tall, a 1.24 m seal); the four files fit the room of the four clips they replace
-- (preload.vpp must not grow). 2.6.134: one Slim Jim take per window height, each for a middling build: low cars
-- (SRT_SlimJim_Low, 0.74 m, in place of the Fat take), cars (1.00) and tall ones (1.24); the smash file holds its
-- three heights itself (window_smash.lua).
local JIM_TAKES = {
  { "SRT_SlimJim", "pml1_bs_walk_m" }, { "SRT_SlimJim_Low", "pml1_bs_run_e" },
  { "SRT_SlimJim_Tall", "pml1_bs_walk_e" },
  { "SRT_Smash", "pml1_bs_walk_f", src = "window_smash.anim_xbox2", prop = false },
}
local JIM_ONE = [[
	<Skeleton_Set>
		<Parent_Skeleton>GML1</Parent_Skeleton>
		<Name>@SET@</Name>
		<Groups>
			<Group>
				<group>Default</group>
				<States></States>
				<Actions>
					<Action>
						<ID>sit Deal Drugs</ID>
						<Animation>
							<Filename>@FILE@.animx</Filename>
							<Preload>True</Preload>
							</Animation>
						<Triggers></Triggers>
						<Reactions></Reactions>
						<IKs></IKs>
						<Props>@PROPS@</Props>
						</Action>
					</Actions>
				</Group>
			</Groups>
		<_Editor>
			<Category>Entries</Category>
			</_Editor>
		</Skeleton_Set>
]]
local JIM_PROP_ROW = [[

							<Prop>
								<Name>@PROP@</Name>
								<AttachPoint>Right Hand</AttachPoint>
								<StartFrame>0</StartFrame>
								<EndFrame>@END@</EndFrame>
								</Prop>
							]]
local JIM_SET = ""
for _, t in ipairs(JIM_TAKES) do
  local props = t.prop == false and "" or JIM_PROP_ROW:gsub("@PROP@", JIM_PROP):gsub("@END@", tostring(JIM_PROP_END))
  JIM_SET = JIM_SET .. JIM_ONE:gsub("@SET@", t[1]):gsub("@FILE@", t[2]):gsub("@PROPS@", (props:gsub("%%", "%%%%")))
end

-- The Slim Jim's files: the move (one per build) over the unused walk/run variants in preload.vpp_xbox2,
-- and the prop's mesh and texture over skeleton_key's (in preload_lower and smesh, the same files in each).
-- Only written when every one of them is in the mod folder, so the sets above never point at a half-done move.
--
-- preload.vpp_xbox2 is a condensed pack: starting a game unpacks all of it into one heap (0x827DD668), and the
-- size is checked first (0x826502D8, its header +0x164). When it doesn't fit, the game calls XLaunchNewImage
-- (0x82717340, back to the dashboard), which on this PC build never returns: an endless loading screen. 2.6.112's
-- moves were 48 KB bigger than the clips they replaced and did exactly that. So the moves together may never be
-- bigger than the four stock clips (sizes below, 64-byte steps as the pack lays them out); otherwise they aren't
-- written at all and the Slim Jim sets aren't added (the game loads; the Slim Jim plays no move).
local JIM_MOVES = false
local JIM_STOCK_BYTES = { pml1_bs_walk_m = 23472, pml1_bs_run_e = 26228, pml1_bs_walk_f = 7796, pml1_bs_walk_e = 6456 }
-- The prop goes in preload_lower, which is also loaded at every game start: 2.6.112's mesh (381 KB) and texture
-- (299 KB) there, 10 and 3 times the skeleton key's, were the other half of the endless loading screen (the moves
-- alone, cut to size in 2.6.114, still hung). A bigger .peg in a preloaded pack is the known cause on
-- saintsrowmods. So the prop's files may never be bigger than the stock pair they replace, read from the pack itself.
-- mod.ini slim_jim_files = false writes none of the Slim Jim's files (no move, no prop: the 2.6.111 game).
do
 if not wml.setting("slim_jim_files", true) then
  wml.log("Slim Jim: files off in mod.ini (slim_jim_files = false): no move, no prop")
 else
  local function read(name)
    local f = io.open(wml.mod_folder .. "/" .. name, "rb")
    if not f then return nil end
    local data = f:read("*a"); f:close()
    return data
  end
  local files, missing = {}, {}
  local function step(n) return (n + 63) // 64 * 64 end
  local moves, new_bytes, stock_bytes = {}, 0, 0
  for _, t in ipairs(JIM_TAKES) do
    local src = t.src or ("slim_jim_" .. t[2] .. ".anim_xbox2")
    local d = read(src)
    if d and d:sub(1, 4) == "MINA" and JIM_STOCK_BYTES[t[2]] then
      moves[#moves + 1] = { "preload.vpp_xbox2", t[2] .. ".anim_xbox2", d }
      new_bytes, stock_bytes = new_bytes + step(#d), stock_bytes + step(JIM_STOCK_BYTES[t[2]])
    else missing[#missing + 1] = src end
  end
  if #missing == 0 and new_bytes > stock_bytes then
    wml.log(string.format("Slim Jim: moves NOT written: %d bytes, the clips they'd replace are %d (preload.vpp must not grow: the game would never finish loading)", new_bytes, stock_bytes))
    moves = {}
  end
  for _, f in ipairs(moves) do files[#files + 1] = f end
  local mesh, tex = read("slim_jim_prop.smesh_xbox2"), read("slim_jim_prop.peg_xbox2")
  local function stock_size(name)
    local ok, d = pcall(wml.packfile_read, "preload_lower.vpp_xbox2", name)
    return ok and d and #d or nil
  end
  local mesh_room, tex_room = stock_size("skeletonkey.smesh_xbox2"), stock_size("skeletonkey.peg_xbox2")
  if mesh and tex and not (mesh_room and tex_room and #mesh <= mesh_room and #tex <= tex_room) then
    wml.log(string.format("Slim Jim: prop NOT written: mesh %d bytes (room %s), texture %d (room %s); preloaded files must not grow",
      #mesh, tostring(mesh_room), #tex, tostring(tex_room)))
    mesh, tex = nil, nil
    missing[#missing + 1] = "a prop no bigger than the skeleton key's"
  end
  if not (mesh and tex) then
  elseif mesh:sub(1, 4) == "BK\208\13" and tex:sub(1, 4) == "VKEG" then
    for _, pack in ipairs({ "preload_lower.vpp_xbox2", "smesh.vpp_xbox2" }) do
      files[#files + 1] = { pack, "skeletonkey.smesh_xbox2", mesh }
      files[#files + 1] = { pack, "skeletonkey.peg_xbox2", tex }
    end
  else missing[#missing + 1] = "slim_jim_prop.smesh_xbox2 / .peg_xbox2" end
  if not (mesh and tex) and #missing == 0 then missing[#missing + 1] = "slim_jim_prop.smesh_xbox2 / .peg_xbox2" end
  if #missing > 0 then
    wml.log("Slim Jim: not written, missing " .. table.concat(missing, ", "))
  else
    local done, moved = 0, 0
    for _, f in ipairs(files) do
      local ok, err = pcall(wml.packfile_write, f[1], f[2], f[3])
      if ok then
        done = done + 1
        if f[1] == "preload.vpp_xbox2" then moved = moved + 1 end
      else wml.log("Slim Jim: " .. f[1] .. " " .. f[2] .. ": " .. tostring(err)) end
    end
    JIM_MOVES = moved == #JIM_TAKES
    wml.log(string.format("Slim Jim: %d of %d files written (%d moves, %d of %d bytes of preload room; the prop's mesh and texture)",
      done, #files, moved, new_bytes, stock_bytes))
  end
 end
end

local function patch_anim_sets(xml)
  local has_jim = not JIM_MOVES or xml:find("<Name>SRT_SlimJim</Name>", 1, true)   -- no moves written: no Slim Jim sets
  local has_troy = xml:find("<Name>SRT_Troy</Name>", 1, true)
  if xml:find("<Name>SRT_Player</Name>", 1, true) and has_jim and has_troy then return xml, 0 end
  local add = (xml:find("<Name>SRT_Player</Name>", 1, true) and "" or PLAYER_SET) .. (has_troy and "" or TROY_SET) .. (has_jim and "" or JIM_SET)
  local at = xml:find("</Table>", 1, true)
  if not at then return xml, 0 end
  -- Back to the start of the line holding </Table>.
  local line = at
  while line > 1 and xml:sub(line - 1, line - 1) ~= "\n" do line = line - 1 end
  return xml:sub(1, line - 1) .. add .. xml:sub(line), 1
end

-- ---------------------------------------------------------- HUD images
--
-- New pictures in cells of the HUD sheets the game leaves empty, so every
-- existing picture keeps its place. hud_sheet_11 (the homie heads): No
-- Render heads (her / him) for homies without a head picture and a white
-- minimap dot (features.lua tints it: Vice Kings on your side yellow, Locked
-- Cars witnesses white). hud_sheet_10: heads for gang
-- members you recruit (Vice Kings, Los Carnales, Rollerz; his and hers) and
-- the co-op player's logo. hud_images.bin holds the compressed 4x4 blocks
-- (built by build_heads_patch.py from the sheets themselves).
local HUD_IMAGES = {
  { "hud_sheet_fades", "recruit_story_lin", 96, 40, 64, 64 },   -- lin_head.bin (tools/build_lin_head.py)
  { "hud_sheet_11", "recruit_norender_f", 128, 448, 64, 64 },
  { "hud_sheet_11", "recruit_norender_m", 192, 448, 64, 64 },
  { "hud_sheet_11", "map_other_blip_white", 192, 0, 48, 48 },
  { "hud_sheet_10", "recruit_vicekingz_m", 256, 320, 64, 64 },
  { "hud_sheet_10", "recruit_vicekingz_f", 320, 320, 64, 64 },
  { "hud_sheet_10", "recruit_carnales_m", 384, 320, 64, 64 },
  { "hud_sheet_10", "recruit_carnales_f", 448, 320, 64, 64 },
  { "hud_sheet_10", "recruit_wrollerz_m", 256, 384, 64, 64 },
  { "hud_sheet_10", "recruit_wrollerz_f", 320, 384, 64, 64 },
  { "hud_sheet_10", "recruit_coop_player", 384, 384, 64, 64 },
  { "hud_sheet_10", "srt_slate_digits", 384, 448, 128, 64 },
  { "hud_sheet_10", "srt_ammo_0", 192, 224, 24, 32 },
  { "hud_sheet_10", "srt_ammo_1", 192, 256, 24, 32 },
  { "hud_sheet_10", "srt_ammo_2", 132, 360, 24, 32 },
  { "hud_sheet_10", "srt_ammo_3", 156, 360, 24, 32 },
  { "hud_sheet_10", "srt_ammo_4", 180, 360, 24, 32 },
  { "hud_sheet_10", "srt_ammo_5", 204, 360, 24, 32 },
  { "hud_sheet_10", "srt_ammo_6", 228, 360, 24, 32 },
  { "hud_sheet_10", "srt_ammo_7", 96, 364, 24, 32 },
  { "hud_sheet_10", "srt_ammo_8", 224, 392, 24, 32 },
  { "hud_sheet_10", "srt_ammo_9", 224, 424, 24, 32 },
  { "hud_sheet_08", "srt_reserve_0", 452, 0, 24, 32 },
  { "hud_sheet_08", "srt_reserve_1", 452, 32, 24, 32 },
  { "hud_sheet_08", "srt_reserve_2", 452, 64, 24, 32 },
  { "hud_sheet_08", "srt_reserve_3", 476, 84, 24, 32 },
  { "hud_sheet_08", "srt_reserve_4", 452, 96, 24, 32 },
  { "hud_sheet_08", "srt_reserve_5", 476, 116, 24, 32 },
  { "hud_sheet_08", "srt_reserve_6", 452, 128, 24, 32 },
  { "hud_sheet_08", "srt_reserve_7", 476, 148, 24, 32 },
  { "hud_sheet_08", "srt_reserve_8", 452, 160, 24, 32 },
  { "hud_sheet_08", "srt_reserve_9", 476, 180, 24, 32 },
  { "hud_sheet_08", "srt_brush_left", 320, 384, 64, 64 },
  { "hud_sheet_08", "srt_respect_0", 456, 216, 32, 32 },
  { "hud_sheet_08", "srt_respect_1", 456, 256, 32, 32 },
  { "hud_sheet_08", "srt_respect_2", 456, 296, 32, 32 },
  { "hud_sheet_08", "srt_respect_3", 456, 336, 32, 32 },
  { "hud_sheet_10", "srt_brush_right", 448, 384, 64, 64 },
}
for _,im in ipairs(require("map_assets")) do HUD_IMAGES[#HUD_IMAGES+1]=im end
for _,im in ipairs(require("e3_assets")) do HUD_IMAGES[#HUD_IMAGES+1]=im end
local function patch_hud_sheets(peg, filename)
  local file = io.open(wml.mod_folder .. "/" .. filename, "rb")
  if not file then return peg, 0 end
  local bin = file:read("*a"); file:close()
  if bin:sub(1, 4) ~= "SRT2" then return peg, 0 end
  -- Where each sheet's data starts in the peg, and its size and format.
  local sheets = {}
  local n = string.unpack(">I2", peg, 0x10 + 1)
  for j = 0, n - 1 do
    local e = 0x18 + j * 0x48
    local off, w, h, fmt = string.unpack(">I4I2I2I2", peg, e + 1)
    local name = peg:sub(e + 0x16 + 1, e + 0x46):match("^[\1-\31]*([^%z]*)")
    if name then sheets[name:lower():gsub("%.tga$", "")] = { off, w, h, fmt } end
  end
  local recs, total = {}, 0
  local at = 9
  for _ = 1, string.unpack(">I4", bin, 5) do
    local sheet = bin:sub(at, at + 15):match("^[^%z]*")
    local w, h, count = string.unpack(">I2I2I4", bin, at + 16)
    at = at + 24
    local s = sheets[sheet]
    if s and s[2] == w and s[3] == h and (s[4] == 0x191 or s[4] == 0x192) then
      for i = 0, count - 1 do
        local base = at + i * 20
        recs[#recs + 1] = { s[1] + string.unpack(">I4", bin, base), bin:sub(base + 4, base + 19) }
      end
      total = total + count
    else
      wml.log("HUD images: " .. sheet .. " isn't the expected " .. w .. "x" .. h .. " DXT3/DXT5; left alone")
    end
    at = at + count * 20
  end
  if total == 0 then return peg, 0 end
  table.sort(recs, function(a, b) return a[1] < b[1] end)
  local parts, from = {}, 1
  for _, r in ipairs(recs) do
    parts[#parts + 1] = peg:sub(from, r[1])
    parts[#parts + 1] = r[2]
    from = r[1] + 17
  end
  parts[#parts + 1] = peg:sub(from)
  return table.concat(parts), total
end

local function patch_bitmap_sheets(xml)
  local added = 0
  for _, im in ipairs(HUD_IMAGES) do
    local s = xml:find("<Name>" .. im[1] .. "</Name>", 1, true)
    local e = s and xml:find("</Images>", s, true)
    if e and not xml:sub(s, e):find("<Name>" .. im[2] .. "</Name>", 1, true) then
      local add = string.format("\t\t\t<Properties>32<Name>%s</Name>\n\t\t\t\t<StartX>%d</StartX>\n\t\t\t\t<StartY>%d</StartY>\n" ..
        "\t\t\t\t<ImageWidth>%d</ImageWidth>\n\t\t\t\t<ImageHeight>%d</ImageHeight>\n\t\t\t\t</Properties>\n", im[2], im[3], im[4], im[5], im[6])
      local line = e
      while line > 1 and xml:sub(line - 1, line - 1) ~= "\n" do line = line - 1 end
      xml = xml:sub(1, line - 1) .. add .. xml:sub(line)
      added = added + 1
    end
  end
  return xml, added
end
do
  local peg = wml.packfile_read("pegfiles.vpp_xbox2", "interface-backend.peg_xbox2")
  if peg then
    local new, n = patch_hud_sheets(peg, "hud_images.bin")
    local polished, more = patch_hud_sheets(new, "hud_polish.bin")
    new, n = polished, n + more
    local hybrid, count = patch_hud_sheets(new, "map_hud.bin")
    new, n = hybrid, n + count
    local e3, extra = patch_hud_sheets(new, "e3_hud.bin")
    new, n = e3, n + extra
    local lin, head = patch_hud_sheets(new, "lin_head.bin")
    new, n = lin, n + head
    if n > 0 then
      wml.packfile_write("pegfiles.vpp_xbox2", "interface-backend.peg_xbox2", new)
      wml.log("pegfiles.vpp_xbox2: interface-backend.peg_xbox2 - " .. n .. " blocks of new HUD pictures")
    end
  end
end

-- ------------------------------------------------------------- Compacta
--
-- Compacta Bold and Light and the money icons (tools/build_compacta_font.py) go
-- in place of px_thinvar, a font in the pack that the game never loads: only the
-- Limited Weapons & Cash Storage switch ever loads it.
do
  local function read(name)
    local f = io.open(wml.mod_folder .. "/" .. name, "rb")
    if not f then return nil end
    local data = f:read("*a"); f:close()
    return data
  end
  local vf3, peg = read("compacta.vf3_xbox2"), read("compacta.peg_xbox2")
  if vf3 and peg then
    local ok, err = pcall(function()
      wml.packfile_write("misc.vpp_xbox2", "px_thinvar.vf3_xbox2", vf3)
      wml.packfile_write("misc.vpp_xbox2", "px_thinvar.peg_xbox2", peg)
    end)
    wml.log(ok and "misc.vpp_xbox2: px_thinvar is the baked Compacta" or ("Compacta: " .. tostring(err)))
  end
  -- The Locked Cars pictures (tools/build_carfx_font.py), the same way, as another font nothing loads.
  local fx_vf3, fx_peg = read("carfx.vf3_xbox2"), read("carfx.peg_xbox2")
  if fx_vf3 and fx_peg then
    local ok, err = pcall(function()
      wml.packfile_write("misc.vpp_xbox2", "ige_small.vf3_xbox2", fx_vf3)
      wml.packfile_write("misc.vpp_xbox2", "ige_small.peg_xbox2", fx_peg)
    end)
    wml.log(ok and "misc.vpp_xbox2: ige_small is the Locked Cars pictures" or ("Locked Cars pictures: " .. tostring(err)))
  end
end

-- ------------------------------------------------------------- rewards
--
-- New rewards for Settings > Unlocks (extras.lua), each a copy of one of
-- the game's own rows of the same kind with its name and amount changed:
-- { new name, row copied, amount, store for a discount }. A discount of 1
-- is everything free; a damage reward of 100 is all of that damage gone;
-- a notoriety reward is how much faster it fades (the game's own give 5).
local REWARDS = {
  { "srt_free_impressions", "all_hitman1", "1.0", "Impressions" },
  { "srt_free_foreign_power", "all_hitman1", "1.0", "Foreign Power" },
  { "srt_free_friendly_fire", "all_hitman1", "1.0", "Friendly Fire" },
  { "srt_free_on_thin_ice", "all_hitman1", "1.0", "On Thin Ice" },
  { "srt_free_on_the_rag", "all_hitman1", "1.0", "On the Rag" },
  { "srt_free_rim_jobs", "all_hitman1", "1.0", "Rim Jobs" },
  { "srt_free_sloppy_seconds", "all_hitman1", "1.0", "Sloppy Seconds" },
  { "srt_free_branded", "all_hitman1", "1.0", "Branded" },
  { "srt_bulletproof", "vk_fraud", "100" },
  { "srt_blastproof", "wr_fraud", "100" },
  { "srt_crashproof", "lc_fraud", "100" },
  { "srt_police_forget", "all_drug", "100" },
  { "srt_carnales_forget", "lc_drug", "100" },
  { "srt_vice_kings_forget", "vk_drug", "100" },
  { "srt_rollerz_forget", "wr_drug1", "100" },
}
local function plain(s) return (s:gsub("[%%%(%)%.%+%-%*%?%[%]%^%$]", "%%%0")) end
local function patch_unlockables(xml)
  if xml:find("<Name>srt_", 1, true) then return xml, 0 end
  local nl = xml:find("\r\n", 1, true) and "\r\n" or "\n"
  local rows = {}
  for _, r in ipairs(REWARDS) do
    local at = xml:find("<Name>" .. r[2] .. "</Name>", 1, true)
    local first, last = nil, nil
    if at then
      local s = 1
      while true do
        local f = xml:find("<Unlockable>", s, true)
        if not f or f > at then break end
        first, s = f, f + 1
      end
      local _, e = xml:find("</Unlockable>", at, true)
      last = e
    end
    if first and last then
      local row = xml:sub(first, last)
      row = row:gsub("<Name>" .. plain(r[2]) .. "</Name>", "<Name>" .. r[1] .. "</Name>", 1)
      row = row:gsub("<Amount>[^<]*</Amount>", "<Amount>" .. r[3] .. "</Amount>", 1)
      if r[4] then row = row:gsub("(<Discount>%s*<Name>)[^<]*(</Name>)", "%1" .. r[4]:gsub("%%", "%%%%") .. "%2", 1) end
      rows[#rows + 1] = "\t" .. row .. nl
    else
      wml.log("unlockables.xtbl: no row " .. r[2] .. " to copy for " .. r[1])
    end
  end
  local close = xml:find("\t</Table>", 1, true)
  if not close or #rows == 0 then return xml, 0 end
  return xml:sub(1, close - 1) .. table.concat(rows) .. xml:sub(close), #rows
end

-- -------------------------------------------------------------------- main

local FILES = {
  { "vehicles.xtbl",       patch_vehicles },
  { "weapons.xtbl",        patch_weapons },
  { "spawn_info_ranks.xtbl", patch_ranks },
  { "gameplay_constants.xtbl", patch_constants },
  { "unlockables.xtbl",    patch_unlockables },
  { "GML_CUST.xtbl",       patch_anim_sets },
  { "bitmap_sheets.xtbl",  patch_bitmap_sheets },
}

for _, pack in ipairs(PACKS) do
  for _, entry in ipairs(FILES) do
    local name, patch = entry[1], entry[2]
    local xml = wml.packfile_read(pack, name)
    if xml then
      local new, changed = patch(xml)
      if changed > 0 then
        wml.packfile_write(pack, name, new)
        wml.log(pack .. ": " .. name .. " - " .. changed .. " values changed")
      else
        debug(pack .. ": " .. name .. " - nothing to change")
      end
    else
      debug(pack .. ": " .. name .. " not found")
    end
  end
end

-- Juiced bank startup replacement withdrawn in 1.9.26: save-load recovery.

-- Names shown in the game (US_Strings.txt: UTF-16, KEY=Text per line, then
-- the number of entries). Only existing keys get new text, so the count
-- stays right - a line added after it broke every string in the game.
do
  local names={}
  if wml.setting("playa_choice",true) then names.CUST_ITEM_SHIRT_AZZURE="Cropped Football Jersey" end
  local function utf16(s) return (s:gsub(".","%0\0")) end
  for _,pack in ipairs({"misc.vpp_xbox2","misc2.vpp_xbox2"}) do
    local text=wml.packfile_read(pack,"US_Strings.txt")
    if text then
      local changed=0
      for key,value in pairs(names) do
        local s=text:find(utf16("\r\n"..key.."="),1,true)
        local e=s and text:find(utf16("\r\n"),s+4,true)
        if e then text=text:sub(1,s-1)..utf16("\r\n"..key.."="..value)..text:sub(e);changed=changed+1 end
      end
      if changed>0 then wml.packfile_write(pack,"US_Strings.txt",text);wml.log(pack..": "..changed.." names changed") end
    end
  end
end

-- Playa Choice by CommyGT (saintsrowmods.com, "SR1 - Playa Choice"), its
-- clothing only: the necklace fixes (Sleeveless Henley, Hensley, Roundneck
-- Pullover), cropping and untucked undershirts, the Parted Afro at Do It Up,
-- the Light Silver Braided Belt, the Cross Pendant and MP chains, and every
-- unlockable in the stores. Prices and respect stay the game's own (its
-- respect and economy changes are left out). playa_choice in mod.ini.
do
  local folder=wml.mod_folder.."/playa_choice/"
  local function file(name)
    local f=io.open(folder..name,"rb");local d=f and f:read("a");if f then f:close() end;return d
  end

  local items,stores=file("items.xml"),file("customization_stores.xtbl")
  if wml.setting("playa_choice",true) and items and stores then
    for _,name in ipairs({"misc.vpp_xbox2","misc2.vpp_xbox2"}) do
      local xml=wml.packfile_read(name,"customization_items.xtbl")
      if xml and not xml:find("<!-- playa choice -->",1,true) then
        local n=0
        for block in items:gmatch("<Customization_Item>.-</Customization_Item>") do
          local item=block:match("<Name>([^<]*)</Name>")
          local s=xml:find("<Customization_Item>%s*<Name>"..item:gsub("%p","%%%0").."</Name>")
          local e=s and xml:find("</Customization_Item>",s,true)
          if e then xml=xml:sub(1,s-1)..block..xml:sub(e+#"</Customization_Item>");n=n+1 end
        end
        -- The Parted Afro (cut, never sold) takes Frohawk, Striped's place: its
        -- meshes and name on that item. The pair the game wears by must be one
        -- player_cust.xtbl lists - (variant 36, mesh 119) for the afro and
        -- (36, 132) for its hat version - and the Frohawk's variant is 36.
        local fs=xml:find("<Customization_Item>%s*<Name>curley mohawk, striped sides</Name>")
        local fe=fs and xml:find("</Customization_Item>",fs,true)
        if fe then
          local row=xml:sub(fs,fe-1)
          row=row:gsub("CUST_ITEM_CURLY_MOHAWK_STRIPED_SIDES","CUST_ITEM_PARTED_AFRO",1)
          row=row:gsub("hTop_fuzzyMowhawkC%.cmeshx","htop_partedafro.cmeshx",1):gsub("<MeshID>123</MeshID>","<MeshID>119</MeshID>",1)
          row=row:gsub("hTop_flatmoC%.cmeshx","hTop_flatAfro.cmeshx",1):gsub("<MeshID>142</MeshID>","<MeshID>132</MeshID>",1)
          xml=xml:sub(1,fs-1)..row..xml:sub(fe)
          n=n+1
        end
        wml.packfile_write(name,"customization_items.xtbl",(xml:gsub("</Table>","<!-- playa choice -->\n</Table>",1)))
        wml.packfile_write(name,"customization_stores.xtbl",stores)
        wml.log(name..": Playa Choice clothing - "..n.." items updated (Frohawk, Striped is the Parted Afro), stores")
      end
    end
  end
end

-- Ultor Unlimited Work Boots: the Timberland boots (saintsrowmods.com,
-- "Timberland Boots" for Saints Row 1) as a shoe of their own beside the
-- Hiking Boots. work_boots in mod.ini:
--   duplicate  a new item, Ultor Unlimited Work Boots. WML only replaces
--              files a pack already has, so the boots go into the game's
--              own unused Timberland boots (cshoe_timberland, which no item
--              wears), plus a store entry and its name
--   replace    the Hiking Boots look like them (the stock files replaced)
--   off        nothing
do
  local mode=tostring(wml.setting("work_boots","replace")):lower()
  local folder=wml.mod_folder.."/work_boots/"
  local STREAM="cmesh_stream.vpp_xbox2"
  local function read(name)
    local f=io.open(folder.."cshoe_timberland"..name,"rb")
    local d=f and f:read("a");if f then f:close() end
    return d
  end
  local parts={{".cmesh_xbox2"},{".peg_xbox2"},{"_pc.morph_xbox2"}}
  for _,p in ipairs(parts) do p[2]=read(p[1]) end
  local ready=parts[1][2] and parts[2][2] and parts[3][2]
  if mode=="off" or not ready then
    if not ready and mode~="off" then wml.log("Work boots: files missing in work_boots/") end
  elseif mode=="replace" then
    for _,p in ipairs(parts) do wml.packfile_write(STREAM,"cshoe_hikingboots"..p[1],p[2]) end
    wml.log("Work boots: Hiking Boots replaced by the Timberland boots")
  else
    local ok,err=pcall(function()
      for _,p in ipairs(parts) do wml.packfile_write(STREAM,"cshoe_timberland"..p[1],p[2]) end
    end)
    if not ok then
      wml.log("Work boots: the Timberland slot couldn't be written ("..tostring(err).."); set work_boots = replace")
    else
      local function utf16(s) return (s:gsub(".","%0\0")) end
      for _,name in ipairs({"misc.vpp_xbox2","misc2.vpp_xbox2"}) do
        local xml=wml.packfile_read(name,"customization_items.xtbl")
        if xml and not xml:find("<Name>ultor work boots</Name>",1,true) then
          local s=xml:find("<Customization_Item>%s*<Name>hiking boots</Name>")
          local e=s and xml:find("</Customization_Item>",s,true)
          local ending=xml:find("</Table>",1,true)
          if e and ending then
            -- (ids the game's items leave unused, inside their range)
            local function free(tag)
              local used,top={},0
              for v in xml:gmatch("<"..tag..">%s*(%d+)%s*</"..tag..">") do local n=tonumber(v);used[n]=true;top=math.max(top,n) end
              for v=top-1,1,-1 do if not used[v] then return tostring(v) end end
            end
            local item,mesh,variant=free("ID"),free("MeshID"),free("VariantID")
            if item and mesh and variant then
              local row=xml:sub(s,e+#"</Customization_Item>"-1)
              row=row:gsub("<Name>hiking boots</Name>","<Name>ultor work boots</Name>",1)
                :gsub("CUST_ITEM_HIKING_BOOTS","CUST_ITEM_ULTOR_WORK_BOOTS",1)
                :gsub("cShoe_hikingBoots%.cmeshx","cShoe_timberland.cmeshx")
                :gsub("<MeshID>%d+</MeshID>","<MeshID>"..mesh.."</MeshID>",1)
                :gsub("<ID>%d+</ID>","<ID>"..item.."</ID>")
              -- one variant: the boots' own texture
              local vs,ve=row:find("<Variants>.-</Variants>")
              row=row:sub(1,vs-1).."<Variants>\n\t\t\t<Variant>\n\t\t\t\t<Name>CUST_VARIANT_DEFAULT</Name>\n\t\t\t\t<Variant_Name>default</Variant_Name>\n\t\t\t\t<VariantID>"..variant.."</VariantID>\n\t\t\t\t<Price>250</Price>\n\t\t\t\t<Respect_Bonus>30</Respect_Bonus>\n\t\t\t\t<MPPrice>0</MPPrice>\n\t\t\t\t</Variant>\n\t\t\t</Variants>"..row:sub(ve+1)
              wml.packfile_write(name,"customization_items.xtbl",xml:sub(1,ending-1).."\t"..row.."\n"..xml:sub(ending))
              wml.log(name..": Ultor Unlimited Work Boots added (item "..item..", mesh "..mesh..", variant "..variant..")")
            end
          end
        end
      end
    end
  end
end

-- Always-on map textures with native read-only diagnostics.
require("map_4k_patch").apply()

-- ------------------------------------------------- police on the streets
-- The game has an ambient police group, "Default Group - Police" (officers on foot and patrol
-- cars), that no area lists: police only came when you were wanted. Every area lists it now, at
-- police_on_the_streets (its day chance; nights a quarter more; 0 leaves the game's own) and no
-- more than police_on_the_streets_cap of them at once.
do
  local chance = tonumber(wml.setting("police_on_the_streets", 0.3)) or 0
  local cap = math.floor(tonumber(wml.setting("police_on_the_streets_cap", 2)) or 2)
  if chance > 0 and cap > 0 then
    for _, pack in ipairs({ "misc.vpp_xbox2", "misc2.vpp_xbox2" }) do
      local xml = wml.packfile_read(pack, "spawn_info_categories.xtbl")
      if xml then
        local nl = xml:find("\r\n", 1, true) and "\r\n" or "\n"
        local entry = "\t<Group>" .. nl .. "\t\t\t\t<Name>Default Group - Police</Name>" .. nl
          .. "\t\t\t\t<DayChance>" .. fmt(chance) .. "</DayChance>" .. nl
          .. "\t\t\t\t<NightChance>" .. fmt(math.min(1, chance * 1.25)) .. "</NightChance>" .. nl
          .. "\t\t\t\t<DayCap>" .. cap .. "</DayCap>" .. nl .. "\t\t\t\t<NightCap>" .. cap .. "</NightCap>" .. nl
          .. "\t\t\t\t</Group>" .. nl .. "\t\t\t"
        local added = 0
        xml = xml:gsub("(<Groups>)(.-)(</Groups>)", function(open, body, close)
          if body:find("Group - Police", 1, true) then return nil end
          added = added + 1
          return open .. body .. entry .. close
        end)
        if added > 0 then
          wml.packfile_write(pack, "spawn_info_categories.xtbl", xml)
          wml.log(pack .. ": police on the streets in " .. added .. " areas (chance " .. fmt(chance) .. ", up to " .. cap .. ")")
        end
      end
    end
  end
end

require("sr2_style_patch").apply()
require("phone_font").apply()
do
 local ok,why=pcall(function() require("lin_preview")() end)
 if not ok then wml.log("Lin (Saints) preview unavailable: "..tostring(why)) end
end
