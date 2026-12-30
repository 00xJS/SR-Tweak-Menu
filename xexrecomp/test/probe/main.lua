-- Checks the loader's own functions; run.sh looks for "probe: ... ok" in wml.log.
local n = 0
local function check(name, good) wml.log("probe: " .. name .. (good and " ok" or " FAILED")) end

check("settings", wml.setting("number", 1) == 12.5 and wml.setting("yes", false) == true and wml.setting("text", "") == "some words"
  and wml.setting("missing", 7) == 7)
wml.write_u32(0x00F0F000, 0x3F800000)
check("memory", wml.read_f32(0x00F0F000) == 1.0 and wml.read_u16(0x00F0F000) == 0x3F80 and wml.read_u8(0x00F0F001) == 0x80)
wml.write_u16(0x00F0F000, 0x1234); wml.write_u8(0x00F0F002, 0xFF)
check("memory, small writes", wml.read_u32(0x00F0F000) == 0x1234FF00)
wml.write_u32(0x10, 5)
check("memory the game doesn't have", wml.read_u32(0x10) == 0 and wml.read_f32(0x20000000) == 0)

-- two hooks on one function: the newest runs first, each reaches the one before it, the last the game's
local side = 0x82406D48
wml.hook(side, function(ctx) ctx:call_original(); ctx:set_r(3, ctx:r(3) + 7) end)
wml.hook(side, function(ctx)
  n = n + 1
  local kept = ctx:lr()
  ctx:call_original()
  ctx:set_r(3, ctx:r(3) + 1000)
end)
-- one whose first instruction MinHook alone can't move
wml.hook(0x82475548, function(ctx) ctx:call_original(); ctx:set_f(1, ctx:f(1) * 2) end)
-- a hook inside a hook's game call, in a Lua coroutine, while the other thread runs its own
local inner = 0
wml.hook(0x8240B228, function(ctx) inner = inner + 1; ctx:call_original() end)
local old, frames = nil, 0
wml.hook(0x82209E30, function(ctx)
  ctx:call_original()
  frames = frames + 1
  if frames > 100 then return end
  local before = ctx:r(3)
  local co = coroutine.wrap(function() for _ = 1, 20 do ctx:call(0x8240B228); coroutine.yield() end end)
  for _ = 1, 20 do co() end
  ctx:set_r(3, before)
  if frames == 1 then old = ctx end
  if frames == 2 then check("a context after its hook is refused", not pcall(old.r, old, 3)) end
  if frames == 3 then
    local ok, why = pcall(ctx.call, ctx, 0x82000004)
    check("a call to no function is refused", not ok and tostring(why):find("82000004") ~= nil)
    check("the stack pointer", ctx:r(1) == 0x70100000)
  end
  if frames == 4 then
    ctx:call(0x82475548)
    check("a hook on a function that starts with AVX", ctx:f(1) == 0.5)
    ctx:set_r(3, before)
  end
  if frames == 90 then check("hooks in hooks and threads", inner == 90 * 20 and n > 100) end
  if frames == 95 then error("an error on purpose") end
end)
-- a function hooks.txt doesn't name: refused on the first start, then the loader has seen to it
local seen = io.open(wml.mod_folder .. "/../wml_hooks.txt")
if seen then seen:close() end
check("a function the game isn't built for", pcall(wml.hook, 0x82408190, function() end) == (seen ~= nil))
wml.on_frame(function() if frames == 145 then wml.mouse_look() end
  if frames == 148 then local x, y = wml.mouse_look(); check("right stick", x > 0.01 and y == 0) end end)
local f = assert(io.open(wml.mod_folder .. "/written.txt", "w")); f:write("x"); f:close()
f = io.open(wml.mod_folder .. "/written.txt")
check("files", f ~= nil and f:close() and os.remove(wml.mod_folder .. "/written.txt"))
