-- 2.6.183: the ring of a call, the phone at the player's ear, everybody's own voice, a set of moves that is lent,
-- and people who turn away from a wall.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
wml=setmetatable({read_u8=function(a) return mem[a] or 0 end,read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v end,
 write_u8=function(a,v) mem[a]=v end,read_f32=function(a) return fl[a] or 0 end,write_f32=function(a,v) fl[a]=v end,log=function() end},
 {__index=function() return function() end end})
local G=require("game")
local guard=require("inner_guard").new(nil,"t")
local function put(a,s) for i=1,#s do mem[a+i-1]=s:byte(i) end mem[a+#s]=0 end
-- ------------------------------------------------------------ the ring
do
 local Phone=require("inner_phone")
 local s={data={history={}},phase="idle",level=function() return 3 end,unlocked=function() return true end}
 local rings,stopped,left,picked=0,0,0,0
 local api={s=s,w={},time="21:04",width=function(_,v) return #v*11 end,waiting=function() return false end,
  ring={start=function() rings,left=rings+1,5 end,playing=function() return left>0 end,stop=function() stopped,left=stopped+1,0 end},
  calling={can=function() return true end,start=function(n) picked=picked+1
   local c={name=n,text="What.",over=false}
   function c:rows() return {{label="Hang Up",run=function() c.over=true end}} end
   return c end}}
 local phone=Phone.new()
 local function run(t) for _=1,t*10 do left=left-.1;phone:frame(api,.1) end end
 phone.request="toggle";phone:frame(api,.1);assert(phone.open)
 phone:callUp("Lin",function() phone:home() end)
 assert(rings==1 and phone.view.ringing,"it rings, also without the keypad (in a mission)")
 run(3);assert(phone.view.ringing and picked==0 and stopped==0,"the ring is not cut off")
 run(3);assert(picked==1 and stopped==1 and phone.view.line,"then they pick up")
 phone.view.ok();assert(phone.view.line and #phone.view.rows==1,"still on the line")
 phone:home();assert(not phone.view.line)
 -- A ring that never ends is not waited for.
 api.ring.playing=function() return true end
 phone:callUp("Lin",function() end);run(6);assert(picked==1);run(2);assert(picked==2)
 -- Nothing to play: as before.
 api.ring=nil;phone:callUp("Lin",function() end);run(3);assert(picked==3)
end
-- ------------------------------------------------------------ at the ear
do
 local calls=0
 local mobile=require("phone_pose").new({emote=function() error("full body pose") end,answer_handset=function() calls=calls+1;return true end},guard)
 mobile:tick({},1,true,false);assert(calls==0)
 mobile:tick({},1,true,true);mobile:tick({},1,true,true);assert(calls==1)
 mobile:tick({},1,false,true);mobile:tick({},1,true,true);assert(calls==2)
 local n,ended=0,0
 local F={}
 F.emote=function(_,_,kind,name) assert(kind=="pose" and name=="cell stand");n=n+1;F.posing={} end
 F.stop_pose=function() ended=ended+1;F.posing=nil end
 local C=require("phone_pose").new(F,guard)
 C:tick({},1,false,true);assert(n==0)
 C:tick({},1,true,true);C:tick({},1,true,true);assert(n==1,"once a call")
 F.posing=nil;C:tick({},1,true,true);assert(n==1,"walked off: it stays down")
 C:tick({},1,false,true);assert(ended==0)
 C:tick({},1,true,true);C:tick({},1,false,true);assert(n==2 and ended==1)
 C:tick({},1,true,false);assert(n==2,"not in a car");C:tick({},1,false,false)
 local own={};F.posing=own;C:tick({},1,true,true);C:tick({},1,false,true);assert(n==2 and F.posing==own,"what the player picked goes on")
end
-- ------------------------------------------------------------ their own voice
do
 local Voice=require("own_voice")
 local o,def=0x90010000,0x90020000
 put(0x90030000,"SP_GAT");put(0x90030100,"HM_3SS2");put(0x90030200,"SF_3SS1")
 mem[o+G.HUMAN_DEF],mem[def+G.D.PERSONA_COUNT],mem[def+G.D.PERSONAS]=def,1,0x90030000
 mem[o+G.PERSONA_NOW]=0x90030000;assert(not Voice.keep(G,o))
 mem[o+G.PERSONA_NOW]=0x90030100
 local was,who=Voice.keep(G,o);assert(was and who=="SP_GAT" and mem[o+G.PERSONA_NOW]==0x90030000)
 -- A Saint off the street keeps the recruit's voice.
 mem[def+G.D.PERSONA_COUNT],mem[def+G.D.PERSONAS],mem[def+G.D.PERSONAS+4]=2,0x90030200,0x90030100
 assert(not Voice.keep(G,o));mem[o+G.PERSONA_NOW]=0x90030300
 assert(not Voice.keep(G,o) and mem[o+G.PERSONA_NOW]==0x90030300)
 mem[o+G.HUMAN_DEF]=0;assert(not Voice.keep(G,o))
end
-- ------------------------------------------------------------ a set that is lent
do
 local o,owner=0x90110000,0x90120000
 mem[o+68],mem[o+G.ANIM_OWNER],mem[owner+G.OWNER_SET],mem[o+G.ANIM_STATE]=5,owner,0x90130000,0xFFFFFFFF
 G.call=function() return 0 end
 local asked
 local F={emote_candidates=function(_,_,name,sets) asked=sets;return {{"GML1","gml1_bs_cell_sd"}} end,style_entry=function() return 0x90140000 end,
  start_anim=function(_,h,name) if mem[owner+G.OWNER_SET]==0x90140000 then mem[h+G.ANIM_STATE]=9;return {number=9} end return nil,"no" end}
 local B=require("inner_body").new(G,F,guard)
 assert(B:hold({},o,"cell stand")==9 and asked:find("gml1_bs_cell_sd") and mem[owner+G.OWNER_SET]==0x90140000)
 B:free({},o);assert(mem[owner+G.OWNER_SET]==0x90130000,"their own again")
 assert(B:hold({},o,"no such pose")==nil and mem[owner+G.OWNER_SET]==0x90130000)
 B:hold({},o,"cell stand");mem[owner+G.OWNER_SET]=0x90150000;B:free({},o);assert(mem[owner+G.OWNER_SET]==0x90150000,"another set since: left alone")
 mem[owner+G.OWNER_SET]=0x90130000;F.start_anim=function() end;assert(B:hold({},o,"cell stand")==nil and mem[owner+G.OWNER_SET]==0x90130000)
end
-- ------------------------------------------------------------ not at a wall
do
 local Rooms,V=require("inner_rooms"),require("inner_visit")
 for key in pairs(Rooms.idle) do assert(Rooms.stations[key],key) end
 assert(not Rooms.idle.guncase and not Rooms.idle.dexmap and not Rooms.idle.window)
 local s=Rooms.stations.car
 local wall,felt
 local E={pos=function(_,o) return o.x,o.y,o.z end,hit=function(_,_,ax,_,az,bx,_,bz)
  felt=(felt or 0)+1
  local dx,dz=bx-ax,bz-az
  local d=math.sqrt(dx*dx+dz*dz)
  if wall and (dx*math.sin(wall)+dz*math.cos(wall))/d>.95 then return ax+dx/d*4,1,az+dz/d*4 end end}
 local function face() local v=V.new(E,math.random);local h={name="Lin",o={x=s.x,y=s.y,z=s.z},spot=V.place("car")};return v:outlook({},h),v,h end
 assert(face()==s.yaw,"open: as it was")
 wall=s.yaw
 local yaw,v,h=face();assert(math.abs(yaw-s.yaw-math.pi)<.01,"turned around")
 felt=0;assert(v:outlook({},h)==yaw and felt==0,"felt once")
 h.spot=V.place("guncase");assert(v:outlook({},h)==Rooms.stations.guncase.yaw)
end
print("ok  rings, voices, poses and walls")
