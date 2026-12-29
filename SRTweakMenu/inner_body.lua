-- One person's body in the running game: where they stand, which way they face, what they hold,
-- how they walk. Every engine call goes through inner_guard under its own name.
-- Read from the game's code: [human+952] replaces the animation of every movement state while it
-- is set, walking included, so it is cleared before anybody is sent anywhere. 0x82461378 is the
-- game's own turn on the spot, called each update until it answers 1.
local B={}
B.__index=B
local READY,HOW,ORDER,GOAL,TURN=0x824C5D10,0x824A36F0,0x82441670,0x82441308,0x82461378
local RAY,RAY_FREE,RAY_FILTER=0x82251878,0x820C7850,0x828279D0
local FRAME,PACE,GOING,FALLEN=0x827AA61C,552,516,780
local NONE=0xFFFFFFFF
local r32,w32,rf,wf=function(a) return wml.read_u32(a) end,function(a,v) wml.write_u32(a,v) end,
 function(a) return wml.read_f32(a) end,function(a,v) wml.write_f32(a,v) end
function B.new(G,F,guard) return setmetatable({G=G,F=F,guard=guard},B) end
-- Written down before the calls that are rare: who is about to do what.
function B:step(text) self.guard:step((self.who or "somebody").." "..text) end
function B:pos(o) return self.G.vec(o+20) end
function B:yaw(o) return math.atan(rf(o+56),rf(o+64)) end
function B:onFoot(o)
 local h=r32(o+self.G.P.VEHICLE)
 return h==0 or h==NONE or wml.read_u8(o+self.G.P.VEHICLE_BYTE)&16~=0
end
function B:down(o) return r32(o+FALLEN)~=0 or rf(o+self.G.P.HEALTH)<=0 end
function B:walking(o) local g=r32(o+GOING);return g>=2 and g<64 end
local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
-- How far they would have to turn to look at x, z. Positive is to one side, negative the other.
function B:angle(o,x,z)
 local u,_,v=self:pos(o)
 return wrap(math.atan(x-u,z-v)-self:yaw(o))
end
local function rows(o,yaw)
 local c,s=math.cos(yaw),math.sin(yaw)
 for i,v in ipairs({c,0,-s,0,1,0,s,0,c}) do wf(o+28+i*4,v) end
end
-- Turn towards x, z. True once they face it.
function B:turn(ctx,o,x,z,dt)
 local G=self.G
 local a=self:angle(o,x,z)
 if math.abs(a)<.06 then return true end
 if dt<=0 then return false end
 -- Right behind them there is no shorter way round, and the game picked another side every update: they shook on the spot
 -- and never got there (log of 2026-12-28: "facing 168 degrees off"). Always the same way round, a quarter at a time.
 local behind=math.abs(a)>2.4
 if behind then
  local u,_,v=self:pos(o)
  local yaw=self:yaw(o)+1.9
  x,z,a=u+4*math.sin(yaw),v+4*math.cos(yaw),1.9
 end
 if self.guard:allowed("turn") then
  local done=self.guard:run("turn",function()
   local _,y=self:pos(o)
   local was=rf(o+PACE)
   wf(o+PACE,rf(FRAME))
   local r=G.call(ctx,TURN,{o,G.floats(ctx,{x,y,z,0},0),0})
   wf(o+PACE,was)
   return r&255==1
  end)
  if done~=nil then return done and not behind end
 end
 local step=math.max(-3*dt,math.min(3*dt,a))
 rows(o,self:yaw(o)+step)
 return not behind and math.abs(a)<=3*dt
end
function B:face(ctx,o,yaw,dt)
 local x,_,z=self:pos(o)
 return self:turn(ctx,o,x+4*math.sin(yaw),z+4*math.cos(yaw),dt)
end
-- Back to standing, walking and so on as the game sees fit.
function B:free(ctx,o)
 local G=self.G
 if r32(o+G.ANIM_STATE)==NONE then self:own(o);return end
 self.guard:run("pose",function()
  w32(o+G.ANIM_STATE,NONE)
  G.call(ctx,G.ANIM_APPLY,{o,NONE,NONE,0})
 end)
 self:own(o)
end
-- Their own set of moves again, after a pose out of somebody else's.
function B:own(o)
 local b=self.lent and self.lent[o]
 if not b then return end
 self.lent[o]=nil
 if r32(o+68)==b.handle and r32(o+self.G.ANIM_OWNER)==b.owner and r32(b.owner+self.G.OWNER_SET)==b.set then w32(b.owner+self.G.OWNER_SET,b.was) end
end
-- Holds a state by name: Lean, forty drinking and so on. Its number, or nil when they cannot.
-- Not in their own set: the one the Poses menu knows for it (emotes.lua) is lent to them until they let go.
function B:hold(ctx,o,state)
 self:own(o)
 local tok=self.guard:run("pose",function() return self.F.start_anim(ctx,o,state) end)
 return tok and tok.number or self:lend(ctx,o,state)
end
local sets
function B:lend(ctx,o,state)
 local G,F=self.G,self.F
 if not sets then
  sets={}
  for _,g in ipairs(require("emotes").poses) do for _,e in ipairs(g[2]) do sets[e[1]:lower()]=sets[e[1]:lower()] or e[3] end end
 end
 local owner=r32(o+G.ANIM_OWNER)
 if not sets[state:lower()] or not G.pointer_ok(owner) then return end
 self:step(state.." from another set")
 return self.guard:run("borrow",function()
  local was=r32(owner+G.OWNER_SET)
  for _,c in ipairs(F.emote_candidates(ctx,o,state,sets[state:lower()])) do
   local set=F.style_entry(ctx,c[1])
   if G.pointer_ok(set) then
    w32(owner+G.OWNER_SET,set)
    local ok,tok=pcall(F.start_anim,ctx,o,state)
    if ok and tok and tok.number then
     self.lent=self.lent or {}
     self.lent[o]={handle=r32(o+68),owner=owner,was=was,set=set}
     return tok.number
    end
    w32(owner+G.OWNER_SET,was)
    if not ok then error(tok,0) end
   end
  end
 end)
end
-- The game may move them on. True when it had, and the pose was put back.
function B:keep(ctx,o,number)
 local G=self.G
 if r32(o+G.ANIM_STATE)==number then return false end
 self.guard:run("pose",function()
  w32(o+G.ANIM_STATE,number)
  G.call(ctx,G.ANIM_APPLY,{o,NONE,NONE,0})
 end)
 return true
end
-- Walk (1), jog (2) or run (3) to a point, by the game's own path finder. True when it took the order.
function B:walk(ctx,o,x,y,z,pace)
 local G=self.G
 self:free(ctx,o)
 self:step(string.format("walks to %.1f, %.1f",x,z))
 return self.guard:run("walk",function()
  if G.call(ctx,READY,{o,0})&255==0 then return false end
  local pos=G.floats(ctx,{x,y,z,0},0)
  local how=G.floats(ctx,{0,0,0,0,0,0,0,0},32)
  G.call(ctx,HOW,{how,0})
  wml.write_u8(how,wml.read_u8(how)|192)
  return G.call(ctx,ORDER,{o,pos,r32(o+G.P.STATE),pace or 1,NONE,how,0,0})&255==1
 end)==true
end
function B:halt(ctx,o)
 local G=self.G
 if not self:walking(o) then return end
 self:free(ctx,o)
 self.guard:run("halt",function()
  G.call(ctx,G.ANIM_APPLY,{o,0,0,0})
  G.call(ctx,GOAL,{o,0,0})
 end)
end
-- One move, blended over what they are doing. set: borrow this animation set for the start of it,
-- for moves their own set does not have; file is the clip that has to be loaded for it.
function B:act(ctx,o,name,set,file)
 local G,F=self.G,self.F
 local owner=r32(o+G.ANIM_OWNER)
 if not G.pointer_ok(owner) then return end
 if set then self:step(name.." from "..set) end
 return self.guard:run(set and "borrow" or "action",function()
  local was
  if set then
   local list=F.emote_candidates(ctx,o,name,set.."="..file)
   local entry=list[1] and F.style_entry(ctx,set) or 0
   if not G.pointer_ok(entry) then return nil end
   was=r32(owner+G.OWNER_SET)
   w32(owner+G.OWNER_SET,entry)
  end
  local track
  local ok,why=pcall(function()
   if not F.can_act(ctx,o,name) then return end
   local n=F.action_number(ctx,name)
   if n and G.call(ctx,G.ACTION_PLAY,{o,n,0,1,0,0,0,NONE},{0,1,-1})&255~=0 then track=r32(o+760) end
  end)
  if was then w32(owner+G.OWNER_SET,was) end
  if not ok then error(why,0) end
  return track
 end)
end
-- Whether the move that started as this track still has time left.
function B:acting(ctx,o,track)
 local G=self.G
 if r32(o+760)~=track or track==NONE then return false end
 local owner=r32(o+G.ANIM_OWNER)
 if not G.pointer_ok(owner) then return false end
 return self.guard:run("track",function()
  return G.call(ctx,G.ANIM_TRACK_DONE,{r32(owner+G.OWNER_ANIM_PLAYER),track})&255==0
 end)==true
end
function B:armed(o) return self.G.pointer_ok(r32(o+self.G.P.EQUIPPED)) end
-- The item is looked up again every time. Nothing of theirs is remembered here.
function B:arm(ctx,o,weapon)
 local G=self.G
 self:step("takes "..weapon)
 return self.guard:run("arm",function()
  local record=G.call(ctx,G.WEAPON_ITEM,{G.cstr(ctx,weapon,2)})
  if not G.pointer_ok(record) then return false end
  local item=G.call(ctx,G.INV_ADD,{o,record,1})
  if not G.pointer_ok(item) then return false end
  G.call(ctx,G.INV_ADD_AMMO,{o,item,30,30})
  G.call(ctx,G.NPC_EQUIP,{o,item})
  return true
 end)==true
end
-- Both of the women have the gang women's set (GFL1), and its walk is a swagger. Going home they walk like everybody
-- else in town. The set stays: whoever gets it is on the way out.
local STRIP=0x82445FD8          -- (human, 0): takes every weapon away, as inv_item_remove_all does
function B:stroll(ctx,o)
 local G=self.G
 local owner=r32(o+G.ANIM_OWNER)
 if not G.pointer_ok(owner) or not self.F.style_entry then return end
 return self.guard:run("stroll",function()
  local set=self.F.style_entry(ctx,"PFL1")
  if not G.pointer_ok(set) then return false end
  w32(owner+G.OWNER_SET,set)
  return true
 end)
end
function B:strip(ctx,o)
 if not self:armed(o) then return end
 self:step("carries no gun")
 self:disarm(ctx,o)
 self.guard:run("strip",function() self.G.call(ctx,STRIP,{o,0}) end)
end
function B:disarm(ctx,o)
 if not self:armed(o) then return end
 self:step("puts the gun away")
 self.guard:run("disarm",function() self.G.call(ctx,self.G.NPC_EQUIP,{o,0}) end)
end
-- The first solid thing between two points: x, y, z and how far along (0 to 1). Nil when it is clear.
function B:hit(ctx,ax,ay,az,bx,by,bz)
 local G=self.G
 return self.guard:run("probe",function()
  local q=G.buffer(ctx,3)+0x100
  local out=q+0x100
  for i=0,92,4 do w32(q+i,0) end
  wf(q,ax);wf(q+4,ay);wf(q+8,az);wf(q+12,bx);wf(q+16,by);wf(q+20,bz)
  wf(q+24,.1);w32(q+76,r32(RAY_FILTER))
  w32(out,0);w32(out+4,0);w32(out+8,0x80000000)
  local x,y,z,k
  if G.call(ctx,RAY,{q,out,1,0})&255==1 then
   local record=r32(out)
   if G.pointer_ok(record) and (r32(record+48)~=NONE or r32(record+52)~=NONE) then
    x,y,z,k=rf(record),rf(record+4),rf(record+8),rf(record+36)
   end
  end
  G.call(ctx,RAY_FREE,{out})
  return x,y,z,k
 end)
end
-- The floor near y under x, z. Nil when there is none: that part of the city is not loaded.
function B:floor(ctx,x,y,z)
 local _,h=self:hit(ctx,x,y+.9,z,x,y-1.4,z)
 return h
end
-- Moves the body in one step. Only for somebody nobody is looking at.
function B:put(ctx,o,x,y,z,yaw)
 local G=self.G
 self:step(string.format("is put at %.1f, %.1f",x,z))
 return self.guard:run("put",function()
  G.call(ctx,G.HUMAN_PLACE,{o,G.floats(ctx,{x,y+.05,z,0},0),0,NONE})
  -- Not every place says which way to look (2.6.181: that switched this off for the whole session).
  rows(o,yaw or self:yaw(o))
  return true
 end)==true
end
return B
