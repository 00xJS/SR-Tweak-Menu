-- Cruise control, after Saints Row 2.
--
-- There: "While driving, pressing LB enables Cruise Control. Cruise Control locks your speed in
-- place, allowing you to perform drive-bys with greater ease. To turn off Cruise Control, press LB."
-- The keyboard default is C (Saints Row 2's own key table, action 27). Both also look sideways in
-- this game, so a tap is cruise control and holding the button still looks: the first moment of a
-- press is kept from the game.
--
-- 0x82587108(engine, f1) is the player's gas (0..1) and brake / reverse (below 0), every update.
-- With cruise control on and no gas from the player, f1 is what keeps the speed.
local G=require("game")
local u8,u16,u32,f32=wml.read_u8,wml.read_u16,wml.read_u32,wml.read_f32
local C={active=false,speed=0,key="C",tap=.22,least=3,touch=.15,rest=1.5}
local LB,RB,HANDBRAKE=0x0100,0x0200,40
local held,now={},nil

-- The car the player drives, or nothing.
local function car()
 local p=G.player()
 if p==0 or u32(p+G.P.VEHICLE)==0 or u32(p+G.P.NOT_DRIVING)~=0 then return nil end
 return G.vehicle_object(p)
end
-- Speed along the nose: below 0 when it rolls back.
function C.forward(v)
 local body=u32(v+244)
 if not G.pointer_ok(body) then return 0 end
 local m=u32(body+88)
 if not G.pointer_ok(m) then return 0 end
 return f32(m+208)*f32(v+56)+f32(m+212)*f32(v+60)+f32(m+216)*f32(v+64)
end
function C.stop() C.active=false;if C.auto and C.auto.cruising then C.auto=nil end end
function C.toggle(v)
 if C.active then C.stop() return end
 local speed=C.forward(v)
 if speed<C.least then return end
 C.active,C.speed,C.fresh=true,speed,true
end
-- One button: true while its press is young enough to be a tap (kept from the game).
local function press(name,down,at)
 local h=held[name]
 if down then
  if not h then held[name]=at return true end
  return at-h<C.tap
 end
 held[name]=nil
 return false,h and at-h<C.tap
end
-- The pad as the game reads it (the keyboard comes through it too).
function C.pad(state,on,quiet)
 C.handbrake=u8(state+6)>=HANDBRAKE      -- (inner_field.lua: what makes a slide a powerslide)
 local v=on and not quiet and car()
 if not v then held={};if not on or not car() then C.stop() end return end
 local buttons,at=u16(state+4),now()
 local z,x,c=wml.key_down("Z"),wml.key_down("X"),wml.key_down(C.key)
 local out=buttons
 local young,tapped=press("pad",buttons&LB~=0 and not z and not x,at)
 if young then out=out&~LB end
 local young2,tapped2=press("key",c and not x,at)
 if young2 then out=out&~RB end
 if tapped or tapped2 then C.toggle(v) end
 if u8(state+6)>=HANDBRAKE then C.stop() end
 if out~=buttons then wml.write_u16(state+4,out&0xFFFF) end
end
-- The gas that brings a car from the speed it has to the one it should have. Below 0 is the brake, and reverse for a car
-- that stands, so it lets go in time.
function C.keep(speed,want)
 if want<.6 then return speed>.6 and -1 or 0 end
 local gas=.3+(want-speed)*.35
 if gas<0 and gas>-.4 then return 0 end
 return math.max(-1,math.min(1,gas))
end
-- C.auto {engine, steer, limit, speed}: the car keeps to its road for a while (inner_pilot.lua). 0x825872E0(engine, f1) is the
-- player's steering. Whoever touches the wheel has it, and keeps it for a moment after.
function C.turn(engine,given)
 local a=C.auto
 if not a or a.engine~=engine or not a.steer or C.clock and a.at and C.clock()-a.at>.5 then return given end
 if math.abs(given)>C.touch then C.hands=C.rest return given end
 if (C.hands or 0)>0 then return given end
 return a.steer
end
-- The gas the engine gets.
function C.gas(engine,given)
 local a=C.auto
 if a and a.engine==engine and not (C.clock and a.at and C.clock()-a.at>.5) then
  if given<-.05 then C.hands=C.rest;if a.cruising then C.stop() end;return given end
  if given>.05 or (C.hands or 0)>0 then
   if given>.05 and a.cruising then local v=car();if v then C.speed=math.max(C.speed,C.forward(v)) end end
   return given
  end
  local v=car()
  return v and C.keep(C.forward(v),math.min(a.limit,a.speed)) or given
 end
 if not C.active then return given end
 local v=car()
 if not v or G.engine_object(v)~=engine then return given end
 local speed=C.forward(v)
 -- The brake ends it, and so does being stopped by something.
 if given<-.05 or speed<C.speed*.35 then C.stop() return given end
 -- More gas goes faster, and that speed is the one kept afterwards.
 if given>.05 then C.speed=math.max(C.speed,speed);return given end
 return math.max(0,math.min(1,.3+(C.speed-speed)*.35))
end
function C.setup(o)
 now=o.now;C.clock=o.now;C.key=o.key~="" and o.key or C.key
 o.hook(0x82587108,"cruise control",function(ctx)
  if C.active and o.on() or C.auto then
   local engine,given=ctx:r(3)&0xFFFFFFFF,ctx:f(1)
   local gas=C.gas(engine,given)
   if gas~=given then ctx:set_f(1,gas) end
  end
  ctx:call_original()
 end)
 o.hook(0x825872E0,"the car keeps to its road",function(ctx)
  if C.mine and ctx:r(3)&0xFFFFFFFF==C.mine then
   local given=ctx:f(1)
   C.steer=given
   local turn=C.turn(C.mine,given)
   if turn~=given then ctx:set_f(1,turn) end
  end
  ctx:call_original()
 end)
 o.pad(function(state) C.pad(state,o.on(),o.quiet()) end)
end
-- Saints Row 2 says it once and lets it fade.
function C.after()
 if C.fresh then C.fresh=nil;G.hud("Cruise Control Active") end
end
return C
