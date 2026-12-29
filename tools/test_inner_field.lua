-- Inner Circle against a pretend city: real game.lua addresses, fake memory, fake engine calls.
-- One fixed seed, so that a failure can be repeated: SRSEED=7 tries another one.
math.randomseed(tonumber(os.getenv("SRSEED") or 1))
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
local function r(a) return mem[a] or 0 end
wml=setmetatable({read_u8=r,read_u16=r,read_u32=r,write_u8=function(a,v) mem[a]=v end,write_u16=function(a,v) mem[a]=v end,
 write_u32=function(a,v) mem[a]=v end,read_f32=function(a) return fl[a] or 0 end,write_f32=function(a,v) fl[a]=v end,
 hook=function() return true end,setting=function(_,v) return v end,log=function() end},{__index=function() return function() end end})
local G=require("game")
package.loaded.loadout={car_name=function() return "car sports" end}
local strings,calls,objects={}, {},{}
G.cstr=function(_,s) strings[#strings+1]=s;return 0x2000000+#strings end
G.floats=function(_,v) return v end
local scripts={}
-- A thread asked for from this state closed the game on 2026-12-23: the new thread lands on the stack of
-- whoever asks, where the game then looks for the arguments.
G.script=function(_,s) assert(not s:find("thread_new"),"no threads from here");scripts[#scripts+1]=s end
local nextIndex=10
local defs,defNames,nav={},{},{}
local function put(x,y,z,def,kind)
 nextIndex=nextIndex+1
 local obj,handle=0x4000000+nextIndex*0x10000,0x10000+nextIndex
 mem[G.OBJECTS+12+nextIndex*16]=obj
 mem[obj+68],mem[obj+72],mem[obj+G.HUMAN_DEF]=handle,kind or 1,def or 0
 fl[obj+20],fl[obj+24],fl[obj+28],fl[obj+1912]=x,y,z,100
 fl[obj+56],fl[obj+64]=0,1
 -- Nobody carries them: the game writes all ones there, not zero.
 mem[obj+2996]=0xFFFFFFFF
 mem[obj+952],mem[obj+568],mem[obj+0x8000+3592]=0xFFFFFFFF,obj+0x8000,obj+1
 return obj,handle
end
local function kill(handle)
 local i=handle&0xFFFF
 mem[mem[G.OBJECTS+12+i*16]+68]=0;mem[G.OBJECTS+12+i*16]=0
end
-- Ground, walls and bodies that do as they are told, for the church.
G.buffer=function(_,slot) return 0x2F00000+slot*0x400 end
local walls,walkers,playing,clockNow={},{},{},0
local broken={}
local voxels={}
local hoods,orders,seats,chases={},{},{},{}
local routesDriven,boarded={},{}
local shopDoors,alarms={},0
local marks={world={},radar={},pins={}}
local alive
mem[0x8370D664]=20
local function floorAt(x,z)
 if x<-779 or x>-715 or z<60 or z>110 then return 0 end
 return x<-738 and z<104 and not (x>-741 and z>94) and -2.05 or -3.86
end
local function ray(q,out)
 local ax,ay,az,bx,by,bz=fl[q],fl[q+4],fl[q+8],fl[q+12],fl[q+16],fl[q+20]
 local best
 if ax==bx and az==bz then
  local y=floorAt(ax,az)
  if ay>=y and y>=by then best=(ay-y)/(ay-by) end
 else
  for _,v in ipairs(walls) do
   local dx,dz,ex,ez=bx-ax,bz-az,v[3]-v[1],v[4]-v[2]
   local det=dx*ez-dz*ex
   if math.abs(det)>1e-9 then
    local t,u=((v[1]-ax)*ez-(v[2]-az)*ex)/det,((v[1]-ax)*dz-(v[2]-az)*dx)/det
    if t>=0 and t<=1 and u>=0 and u<=1 and (not best or t<best) then best=t end
   end
  end
 end
 if not best then return 0 end
 local record=0x2E00000
 mem[out]=record;mem[record+48],mem[record+52]=1,0xFFFFFFFF
 fl[record],fl[record+4],fl[record+8],fl[record+36]=ax+(bx-ax)*best,ay+(by-ay)*best,az+(bz-az)*best,best
 return 1
end
local function bodies(dt)
 clockNow=clockNow+dt
 for o,to in pairs(walkers) do
  assert(r(o+952)==0xFFFFFFFF,"walks with a pose on")
  local dx,dz=to[1]-fl[o+20],to[3]-fl[o+28]
  local d=math.sqrt(dx*dx+dz*dz)
  if d<=1.5*dt then fl[o+20],fl[o+24],fl[o+28]=to[1],to[2],to[3];walkers[o]=nil;mem[o+516]=0
  else
   fl[o+20],fl[o+28]=fl[o+20]+dx/d*1.5*dt,fl[o+28]+dz/d*1.5*dt
   fl[o+56],fl[o+64]=dx/d,dz/d
  end
 end
end
local store,created=0,{}
local function text(v) return type(v)=="number" and strings[v-0x2000000] end
local P0
G.call=function(_,fn,args)
 calls[fn]=(calls[fn] or 0)+1
 if fn==G.MODEL_LOOKUP then
  local n=text(args[1])
  if not defs[n] then local d=0x3000000+#defNames*0x1000;defNames[#defNames+1]=n;defs[n]=d end
  return defs[n]
 elseif fn==0x82637B58 then return args[1],0.375
 elseif fn==0x824C12D0 then assert(#args==1,'hash leaked f1 into NAV');return nav[text(args[1])] or 0
 elseif fn==0x824836E8 then return 3
 elseif fn==0x82494208 then return store
 elseif fn==G.TEAM_LOOKUP then return ({Playas=1,Police=2,Civilian=7,["Los Carnales"]=3,["Vice Lords"]=4,Rollerz=5})[text(args[1])]
 elseif fn==0x82120280 then
  hoods[0]=(hoods[0] or 0)+1
  local at=0x6200000
  mem[at+72],mem[at+84]=hoods.owner and hoods.owner(args[1][1],args[1][3]) or 7,0
  return at
 elseif fn==0x8217ABE8 then return text(args[1])=="icon_red" and 5 or 6
 elseif fn==0x822EE9D0 then return text(args[1])=="map_act_kill" and 9 or 0xFFFFFFFF
 elseif fn==0x82403C38 and args[4]==5 then
  assert(alive(args[2]) and args[1]==1 and args[3]==4 and not marks.world[args[2]],"once each");marks.world[args[2]]=true
 elseif fn==0x82403F58 then marks.world[args[1]]=nil
 elseif fn==0x822EC550 then
  if args[1]==10 then assert(alive(args[2]) and not marks.pins[args[2]],"a car once");marks.pins[args[2]]=args[3];return end
  assert(args[1]==1 and args[3]==9 and args[4]==0xFFFFFFFF and args[6]==0 and not marks.radar[args[2]]);marks.radar[args[2]]=true
 elseif fn==0x822EC5D8 then assert(args[1]==1 or args[1]==10);return args[2]
 elseif fn==0x822EC350 then assert(args[2]==4);marks.radar[args[1]]=nil;marks.pins[args[1]]=nil
 elseif fn==0x820B04E8 then
  assert(args[1]==62 and args[2]==args[3] and args[5]==0xFFFFFFFF and mem[args[7]]==0x80)
  orders[#orders+1]={who=args[2],target=mem[args[7]+4]}
 elseif fn==0x8257B2C0 then
  local q=args[1]
  local o,c=mem[q],mem[q+4]
  assert(mem[q+8]==3 and mem[q+16]==1 and mem[q+17]==0 and mem[q+22]==1)
  mem[o+G.P.VEHICLE]=mem[c+68];seats[#seats+1]={o=o,c=c,n=mem[q+12]}
 elseif fn==0x820F2420 and args[4]==0 then
  assert(alive(args[2]) and args[3]==1 and args[5]==1);boarded[#boarded+1]=args[1]
  mem[args[1]+G.P.VEHICLE]=args[2];return 1
 elseif fn==0x824470D0 then assert(alive(mem[args[1]+68]));fl[args[1]+1912]=0
 elseif fn==0x823F5E38 then return args[1]
 elseif fn==0x823F57E0 then assert(args[2]==0 and args[3]==1);shopDoors[args[1]]=true;mem[args[1]+4]=4
 elseif fn==0x824947E8 then assert(args[2]==P0 and args[3]==0,"the alarm, and nobody blames the player");alarms=alarms+1
 elseif fn==0x82448010 then return r(args[1]+G.P.VEHICLE)~=0 and 1 or 0
 elseif fn==0x8257B8E0 then mem[r(args[1])+G.P.VEHICLE]=0
 elseif fn==0x82591A10 then
  local q=args[2]
  assert(args[3]>=2 and #q==args[3]*3 and math.abs(q[1]-fl[args[1]+20])<.1,"from where the car is")
  routesDriven[#routesDriven+1]={car=args[1],to={q[#q-2],q[#q-1],q[#q]},stop=args[4]};return 1
 elseif fn==0x825A91A0 then
  assert(mem[args[2]]==mem[P0+68] and mem[args[2]+4]==0 and mem[args[2]+8]==1 and mem[args[2]+12]==0x74000000)
  chases[#chases+1]=args[1]-65536+15160
 elseif fn==G.HUMAN_PLACE then
  local o,pos=args[1],args[2]
  assert(r(o+G.P.VEHICLE)==0 and args[4]==0xFFFFFFFF)
  walkers[o]=nil
  fl[o+20],fl[o+24],fl[o+28]=pos[1],pos[2],pos[3]
  return 1
 elseif fn==G.HUMAN_CREATE then
  local obj=put(args[4][1],args[4][2],args[4][3],args[3])
  fl[obj+56],fl[obj+64]=args[5][7],args[5][9]
  created[#created+1]=obj
  return obj
 elseif fn==G.VEHICLE_INDEX then return ({car_4dr_sports01=12,van_4dr_news01=13,car_2dr_sports03=14,car_2dr_sports04=15,car_4dr_luxury01=16,
  car_2dr_exoticsports03=17,car_4dr_std01=18,car_2dr_compact01=19,truck_2dr_mover01=21,car_4dr_lowrider01=22,truck_2dr_mail01=23,car_2dr_exoticsports02=20})[text(args[1])] or error("no such car "..text(args[1]))
 elseif fn==G.VEHICLE_CREATE then
  local look=({[12]="Lin",[14]="Dex",[15]="JGat",[16]="Aisha",[17]="Little"})[args[3]]
  assert(args[1]==7 and (look==nil and args[8]==0 or text(args[8])==look),"the look that belongs to the car")
  local o,h=put(args[4][1],args[4][2],args[4][3],0,5)
  mem[o+50300],mem[o+244],mem[o+0x2000+88]=1,o+0x2000,o+0x3000
  mem[o+G.V.HP],mem[o+G.V.HP_MAX]=1000,1000
  voxels[#voxels+1]={o=o,h=h,kind=args[3]};return h
 elseif fn==G.VEHICLE_FROM_HANDLE then return mem[G.OBJECTS+12+(args[1]&0xFFFF)*16]
 elseif fn==0x82251878 then
  if broken.probe then error("probe") end
  return ray(args[1],args[2])
 elseif fn==0x824C5D10 then return 1
 elseif fn==0x82441670 then
  assert(mem[args[6]]&192==192,"the order carries the stock flags")
  if broken.walk then return 0 end
  walkers[args[1]]={args[2][1],args[2][2],args[2][3]};mem[args[1]+516]=4
  return 1
 elseif fn==0x82441308 then walkers[args[1]]=nil;mem[args[1]+516]=0
 elseif fn==0x82461378 then
  local o,to=args[1],args[2]
  local a=(math.atan(to[1]-fl[o+20],to[3]-fl[o+28])-math.atan(fl[o+56],fl[o+64])+math.pi)%(2*math.pi)-math.pi
  local yaw=math.atan(fl[o+56],fl[o+64])+math.max(-.3,math.min(.3,a))
  fl[o+56],fl[o+64]=math.sin(yaw),math.cos(yaw)
  return math.abs(a)<=.3 and 1 or 0
 elseif fn==G.ACTION_PLAY then playing[args[1]]=clockNow+4;mem[args[1]+760]=77;return 1
 elseif fn==G.ANIM_TRACK_DONE then return playing[args[1]-1] and playing[args[1]-1]>clockNow and 0 or 1
 elseif fn==G.WEAPON_ITEM then return 0x6000000
 elseif fn==G.INV_ADD then return 0x6100000
 elseif fn==G.NPC_EQUIP then mem[args[1]+3548]=args[2]
 elseif fn==0x82449030 then mem[args[2]+4128]=0;mem[P0+G.PARTY_COUNT]=r(P0+G.PARTY_COUNT)-1 end
 return 0
end
local held={}
local F={guards_joining={},model={},our={},
 -- States and actions are two lists in the game, and so here: neither answers for the other.
 action_number=function(_,name) return require("inner_rooms").acts[name] and 42 or nil end,
 can_act=function(_,_,name) return require("inner_rooms").acts[name]==true end,
 start_anim=function(_,o,name)
  assert(require("inner_rooms").states[name],name.." is not a state")
  if broken.pose then return nil,"no" end
  held[#held+1]=name;mem[o+952]=1000+#held;return {number=1000+#held}
 end,
 emote_candidates=function() return {} end,style_entry=function() return 0 end}
alive=function(h) local o=r(G.OBJECTS+12+(h&0xFFFF)*16);return o~=0 and r(o+68)==h end
F.people={alive=alive,most=8,models=function() local n=0;for _ in pairs(F.our) do n=n+1 end;return n end,
 keep=function(_,o) F.our[r(o+68)]=true;return r(o+68) end,release=function(_,h) F.our[h]=nil end,
 destroy=function(_,h) if alive(h) then kill(h) end;F.our[h]=nil end}
F.spawn_guard=function(ctx,p,g,at)
 if at then
  local o=put(at[1],at[2],at[3],G.call(ctx,G.MODEL_LOOKUP,{G.cstr(ctx,g[1])}))
  return F.people.keep(ctx,o)
 end
 local obj=put(fl[p+20]+2,0,fl[p+28],G.call(ctx,G.MODEL_LOOKUP,{G.cstr(ctx,g[1])}))
 F.guards_joining[#F.guards_joining+1]={handle=F.people.keep(ctx,obj),name=g[2]}
end
F.inner_worn=function() end
local function join()
 for i=#F.guards_joining,1,-1 do
  local j=table.remove(F.guards_joining,i)
  mem[mem[G.OBJECTS+12+(j.handle&0xFFFF)*16]+4128]=r(P0+68)
  mem[P0+G.PARTY_COUNT]=r(P0+G.PARTY_COUNT)+1
 end
end
local function spot(name,x,y,z)
 local at=0x5000000+#name*0x1000+x*8//1
 nav[name]=at;fl[at+4],fl[at+8],fl[at+12]=x,y,z
end
local M=require("inner_field")
-- Nobody asks for anything on the way until the test about that.
local wishFirst=require("inner_wish").first
require("inner_wish").first={1e9,1e9}
-- Only Lin comes by car, until the test further down that is about the others.
require("inner_voxel").often=0
require("inner_voxel").pick=function() return 1 end
F.our_people=F.our
F.set_notoriety=function(_,p,g,n) mem[p+G.P.NOTORIETY+g*24]=n end
spot(M.dome,1000,0,1000);spot("saintsrow_church_gps",-712.58,-4,84.96);spot(M.shops[6],500,0,500)
spot("shops_sr_city_$arena_mech_fol2",511,0,500)
spot("garage_sr_city_arena_mech_inside",512,0,500)
P0=put(0,0,0);mem[P0+232]=1
mem[G.PLAYER]=P0
local world={minuteValue=0,minute=function(self) return self.minuteValue end,open=function() return false end}
local function session(over)
 local missions={tss01="complete",tss02="complete",wr01="complete",vk02="unstarted"}
 for _,id in ipairs({"vk04a","vk05","vk01","vk07","lc02","lc03","lc07","wr02","wr03","wr04","wr05","wr06","wr07","wr08"}) do missions[id]="unstarted" end
 local s,w=require("inner_baseline").load("t",{solo=true,replay=false,verified=true,campaign="00000001",missions=missions,
  known={Julius=true,Gat=true,Dex=true,Troy=true,Lin=true},julius=true,introduced=true,dexAvailable=true,troy="early",arrested=false,epilogue=false,gatHeld=false,day=100})
 s.data.seen.invite=1;s.data.trust=over or 40
 s.data.contacts={Gat=80,Dex=10}
 w.free,w.forced,w.control,w.paused=true,false,true,false
 return s,w
end
local P=require("inner_progress")
local field=M.new(G,F,world,function() end)
local s,w=session()
field:link(s)
local ctx={}
local open,free,idle=false,true,true
local function run(seconds,each)
 for _=1,math.ceil(seconds*10) do
  if each then each() end
  bodies(.1)
  field:sense(ctx,P0,s,w,.1,free,open,idle)
  w.free,w.forced,w.paused,w.control=free,not free,not free,free
  P.tick(s,w,nil,nil,.1)
  field:after(s,w,.1,false)
 end
end
local function last() return s.data.history[#s.data.history] end
local function move(o,x,y,z) fl[o+20],fl[o+24],fl[o+28]=x,y,z end
run(3)
assert(field.domeAt[1]==1000 and w.access and w.shopOpen and field.crew:absent("Gat"))
-- What somebody gives the player: it is there once the player is free, and only once.
do
 local filled,given=0,{}
 F.refill_all=function(p) assert(p==P0);filled=filled+1;return 1 end
 F.give_drug=function(_,e) given[#given+1]=e[1] end
 mem[P0+G.P.RESPECT_BAR],mem[P0+G.P.RESPECT]=2000,5000
 free=false;s.api.gift("respect");s.api.gift("ammo");s.api.gift("40oz");run(1)
 assert(filled==0 and #given==0 and mem[P0+G.P.RESPECT]==5000,"not in the middle of something")
 free=true;run(1);assert(filled==1 and given[1]=="40oz" and #given==1 and mem[P0+G.P.RESPECT]==5400,mem[P0+G.P.RESPECT])
 mem[P0+G.P.RESPECT]=99*2000-100;s.api.gift("respect");run(1);assert(mem[P0+G.P.RESPECT]==99*2000,"no more than the game allows")
 F.refill_all,F.give_drug=nil,nil;mem[P0+G.P.RESPECT_BAR],mem[P0+G.P.RESPECT]=nil,nil
end
-- A tip is news out of nowhere. Not right behind somebody who just got out of the car, and not into a talk
-- that is going on next to the player.
do
 local T,World=require("inner_tips"),field.world
 local realTip,realOpen,realSaying=T.tip,rawget(World,"open"),rawget(field.hall,"saying")
 local came
 T.tip=function() came=s.data.clock;return "x" end
 World.open=function() return true end
 local phase=s.phase
 assert(phase=="idle")
 s.data.nextTip=s.data.clock
 s.phase="ride_offer";field:after(s,w,.1,false);s.phase=phase
 local out=s.data.clock
 run(20);assert(not came,"right behind the ride")
 run(100);assert(came and came-out>=60,"later it comes: "..tostring(came and came-out))
 came,s.data.nextTip=nil,s.data.clock
 field.hall.saying=function() return "Dex","So I told him." end
 run(5);assert(not came,"into a talk")
 field.hall.saying=realSaying;run(5);assert(came)
 T.tip,World.open=realTip,realOpen;s.data.nextTip=nil
end
-- A call: they are made at the player's side, join, and become an ordinary companion.
s.api.random=function() return 0 end
s.data.storySeed=nil

assert(s:callable(w,"Gat") and not s:callable(w,"Dex"),"only somebody who trusts the player")
s:contact(w,true,"Gat")
assert(s.phase=="dialing" and last().id=="call.Gat.coming" and #F.guards_joining==0)
run(8);assert(#F.guards_joining==0,"not out of thin air")
run(16);assert(#F.guards_joining==1)
join();run(.3)
assert(s.phase=="idle" and last().id=="call.Gat.coming" and not field.word,"they are there: nothing pops up about it")
assert(not s:callable(w,"Gat") and s:called("Gat"),"no second Gat")
s.data.callNext=nil
-- Dismissed by the player: walks off, then goes.
local gat=field.crew.list[1]
local gobj=field.crew:object(gat.id)
mem[gobj+4128]=0;run(1);assert(gat.phase=="leaving" and alive(gat.handle))
-- The button that sends the party home also takes a Saint along who stands close. Not one who was just sent home.
mem[gobj+4128]=mem[P0+68];mem[P0+G.PARTY_COUNT]=r(P0+G.PARTY_COUNT)+1;run(1);assert(mem[gobj+4128]==0 and gat.phase=="leaving","let go again")
move(P0,300,0,0);run(1);assert(#field.crew.list==0 and not alive(gat.handle) and next(F.our)==nil)
run(3);assert(s:callable(w,"Gat"))
-- The game already has a Gat somewhere: no copy.
local other,oh=put(900,0,900,defs["TS_A_M_JohnnyGat"]);run(4)
assert(not s:callable(w,"Gat"));kill(oh);run(4);assert(s:callable(w,"Gat"))
-- The join never happens.
s:contact(w,true,"Gat");run(32)
assert(s.phase=="idle" and last().id~="x");move(P0,0,0,0);run(1)
F.guards_joining={};run(50);assert(#field.crew.list==0,"nobody left behind")
field.screen.on=nil
-- The same with the picture going black: nobody is made before it is black, or after it is back.
do
 local oldScript,oldSpawn=G.script,F.spawn_guard
 local out,back,made
 G.script=function(_,code)
  if code:find("fade_out_do",1,true) then assert(not out);out=true end
  if code:find("fade_in",1,true) then assert(out and not back);back=true end
  return true
 end
 F.spawn_guard=function(...) assert(out and not back and fl[0x8370D1A4]>=1,"made in the light");made=(made or 0)+1;return oldSpawn(...) end
 s.data.callNext=nil;s:contact(w,true,"Gat");assert(s.phase=="dialing")
 run(24,function()
  fl[0x8370D1A4]=back and 0 or out and math.min(1,(fl[0x8370D1A4] or 0)+.2) or 0
  field.screen:tick(ctx,.1)
 end)
 assert(made==1 and back and not field.screen.on,"arrives in the dark, once")
 F.spawn_guard,G.script=oldSpawn,oldScript
 fl[0x8370D1A4]=0
 F.guards_joining={};s:stop("x");run(1);move(P0,300,0,0);run(1);assert(#field.crew.list==0);move(P0,0,0,0);run(3)
 s.data.callNext=nil
end
-- Along because he was called: tougher, steady aim, and he says something in a fight.
do
 local Homie=require("inner_homie")
 local function has(list,x) for _,v in ipairs(list) do if v==x then return true end end end
 local HP,MAX=G.P.HEALTH,G.P.HEALTH_MAX
 local function come()
  s.data.callNext,s.data.doctor,s.data.anger,s.data.mail,field.word=nil,nil,nil,nil,nil
  F.guards_joining={};fl[0x8370D1A4],mem[P0+G.PARTY_COUNT]=0,0
  run(3);s:contact(w,true,"Gat");assert(s.phase=="dialing",s.phase)
  local quiet;run(30,function() local j=F.guards_joining[1];if j and field.crew.list[1].phase=="joining" then quiet=j.quiet;join() end end)
  assert(quiet,"no notice about it");run(.3)
  local a=field.crew.list[1];assert(a.free and a.phase=="with");field.word,field.screen.on=nil,nil
  return a,field.crew:object(a.id)
 end
 local function stars(n) mem[P0+G.P.NOTORIETY+4*24]=n end
 local oldPut=mem[P0+MAX]
 mem[P0+MAX],fl[P0+HP]=100,100
 local a,o=come();assert(r(o+217)&0x20~=0,"steady aim")
 local said
 local function hear(seconds) said=nil;run(seconds,function() said=said or field.word and field.word.text end);return said end
 assert(not hear(8),"nothing going on")
 stars(2);assert(has(Homie.words.Gat.fight,hear(9)))
 field.word=nil;fl[P0+HP]=20;assert(has(Homie.words.Gat.low,hear(9)));fl[P0+HP]=100
 field.word=nil;run(1);mem[P0+780]=1;assert(has(Homie.words.Gat.down,hear(9)));mem[P0+780]=0
 field.word=nil;move(o,40,0,0);assert(has(Homie.words.Gat.far,hear(12)))
 -- Lost him in the middle of it: he writes, and he is mad.
 move(o,60,0,0);mem[o+4128]=0;run(.3)
 assert(s.data.mail and has(Homie.words.Gat.dropped,s.data.mail[1].text) and require("inner_trust").mad(s,"Gat"))
 stars(0);move(P0,400,0,0);run(1);assert(#field.crew.list==0);move(P0,0,0,0)
 -- Sent home, standing next to him: that is no reason to write.
 a,o=come();mem[o+4128]=0;run(1);assert(not s.data.mail);move(P0,400,0,0);run(1);move(P0,0,0,0)
 -- Shot down far off: he is gone, and at the doctor's.
 a,o=come();local h=a.handle;move(o,50,0,0);fl[o+HP]=0;run(6)
 assert(not alive(h) and #field.crew.list==0 and s.data.mail and require("inner_hospital").away(s,"Gat") and not s:callable(w,"Gat"))
 -- Shot down next to the player: gone in the dark.
 a,o=come();h=a.handle;fl[o+HP]=0;run(1);assert(alive(h) and not field.screen.on,"a moment first")
 local oldScript,out,back,goneAt=G.script,nil,nil,nil
 G.script=function(_,code) if code:find("fade_out_do",1,true) then out=true end;if code:find("fade_in",1,true) then back=true end;return true end
 run(8,function()
  fl[0x8370D1A4]=back and 0 or out and math.min(1,(fl[0x8370D1A4] or 0)+.2) or 0
  field.screen:tick(ctx,.1)
  if not alive(h) and not goneAt then goneAt=fl[0x8370D1A4] end
 end)
 assert(out and back and goneAt==1 and not alive(h),"in the dark: "..tostring(goneAt))
 G.script=oldScript;fl[0x8370D1A4]=0
 s.data.callNext,s.data.doctor,s.data.anger,s.data.mail,field.word=nil,nil,nil,nil,nil;P.set(s,"Gat",80)
 mem[P0+MAX],fl[P0+HP]=oldPut,oldPut and fl[P0+HP] or nil
 F.guards_joining={};mem[P0+G.PARTY_COUNT]=0;run(3)
end
-- Party full.
mem[P0+G.PARTY_COUNT]=3;run(.2);assert(not s:callable(w,"Gat"));mem[P0+G.PARTY_COUNT]=0
do
 local D=require("inner_drive")
 local slide={}
 assert(D.tick(slide,{control=true,slide=true},.6,"Gat",function() return .5 end,14)==3)
 assert(D.tick(slide,{control=true,slide=true},.6,"Gat",function() return .5 end,14)==0)
 for _,fps in ipairs({10,30,60,120}) do
  local r,total={},0
  for i=1,5*fps do total=total+D.tick(r,{control=true},1/fps,"Lin",function() return .5 end,20) end
  assert(total==2 and r.flash>0)
  r.streak=4.99;assert(D.tick(r,{control=true,bump=true},.1,"Gat",math.random,20)==0 and r.streak==0)
 end
end
do
 local D=require("inner_deal")
 local d={}
 assert(D.advance(d,120000)==0 and D.advance(d,150000)==0)
 assert(D.advance(d,35525)==84475 and D.advance(d,0)==0)
 assert(D.pay(d,1000)==1000 and D.pay(d,100000)==83475 and d.linDebt==0)
 assert(D.advance(d,0)==0 and D.pay(d,5000)==0)
end
do
 local R=require("inner_repayment")
 local C=require("inner_crib")
 local t,v=session()
 local f=M.new(G,F,world,function() end)
 f:link(t);f.payReady=true
 local o=put(0,0,0)
 move(o,fl[P0+20]+1,fl[P0+24],fl[P0+28])
 local a={id="test",phase="placed",name="Lin",kind="guest",handle=r(o+68)}
 f.crew.list={a};f.talkTo=a.id
 t.data.linDebt=10000;mem[P0+G.P.CASH]=3000;mem[P0+G.P.RESPECT_BAR]=1000
 local function offer()
  local page=require("inner_contacts").page(t,v,function() return true end,"Lin",true,f)
  for _,row in ipairs(page.rows) do if row.label:find("Hand Lin") then row.run();return end end
  error("missing handoff")
 end
 offer();R.step(f,t,v);assert(t.data.linDebt==7000 and mem[P0+G.P.CASH]==0 and t.data.trust==40)
 mem[P0+G.P.CASH]=8500;offer();move(o,1000,0,900);R.step(f,t,v);assert(mem[P0+G.P.CASH]==8500)
 move(o,fl[P0+20]+1,fl[P0+24],fl[P0+28]);offer();R.step(f,t,v)
 assert(t.data.trust==43 and mem[P0+G.P.CASH]==1500 and t.data.linDebt==0)
 v.known.Aisha=true;v.aishaPrivate=true
 for _,who in ipairs({"Gat","Julius","Dex","Troy","Lin","Aisha"}) do
  for _,item in ipairs({"gun","melee","cash"}) do
   local e={session=t.id,who=who,home="loft",item=item,direction="drop"}
   assert(not C.comment(t,v,e,{loft=true,price=false,king=false,lopez=false},math.random))
   e.confirmed=true
   assert(C.comment(t,v,e,{loft=true,price=false,king=false,lopez=false},math.random),who)
   assert(not C.comment(t,v,e,{loft=false},math.random))
  end
 end
 local e={session=t.id,who="Lin",home="loft",direction="pickup",item="cash",confirmed=true}
 assert(not C.comment(t,v,e,{loft=true,king=true,price=false,lopez=false},math.random))
 e.home="king";assert(C.comment(t,v,e,{king=true},math.random))
 e.home="lopez";assert(C.comment(t,v,e,{lopez=true},math.random))
 v.wr06="active";assert(not C.comment(t,v,e,{lopez=true},math.random))
 kill(a.handle);mem[P0+G.P.CASH]=0
end
-- A ride with Lin.
local car,ch=put(0,0,0,0,5)
mem[car+50300]=1;mem[car+244]=car+0x2000;mem[car+0x2000+88]=car+0x3000
mem[car+G.V.HP],mem[car+G.V.HP_MAX]=1000,1000
local function speed(v) fl[car+0x3000+208]=v end
local function sit() mem[P0+G.P.VEHICLE]=ch end
run(1)
assert(s:contact(w,false) and s.phase=="opening")
local list=field:choices(s,w);assert(#list==4);list[1][2]();assert(s.phase=="offer")
field:choices(s,w)[1][2]();assert(s.phase=="pickup")
run(2);assert(not field.crew.list[1].handle,"not placed while the Dome is far away")
do
 local env=setmetatable({},{__index=_G})
 env._UGGlobals=env
 env.waypoint_add=function(n) assert(n==M.dome);return 42 end
 local icons={}
 env.minimap_icon_add_navpoint=function(n,id,_,glow)
  assert(n==M.dome and id=="map_act_location" and (not glow or glow==id.."_glow"))
  icons[#icons+1]=glow or "plain"
 end
 env.minimap_icon_remove_navpoint=function(n) assert(n==M.dome);icons[#icons]=nil end
 env.waypoint_remove=function() end
 local marked
 env.ingame_effect_add_navpoint=function(n,icon) assert(n==M.dome and icon=="mission_complete");marked=n end
 assert(load(scripts[#scripts-1],"destination","t",env))()
 assert(marked==M.dome)
 assert(load(scripts[#scripts],"marker","t",env))()
 assert(env.SRT_IC_radar.route==42)
 assert(#icons==2 and icons[1]=="plain" and icons[2]=="map_act_location_glow","solid blue on top of the glow")
 assert(load(scripts[#scripts],"again","t",env))();assert(#icons==2,"nothing is left behind")
end
assert(scripts[#scripts]:find("map_act_location") and scripts[#scripts]:find("waypoint_add") and scripts[#scripts]:find("demo_derby"))
sit();speed(20);move(P0,1000,0,950);run(1)
local lin=field.crew.list[1];assert(lin.phase=="placed")
move(P0,995,0,1000);run(1);assert(lin.phase=="placed","still moving fast")
speed(0);run(.3);assert(lin.phase=="joining");join();run(.3);assert(lin.phase=="with")
local lobj=field.crew:object(lin.id)
mem[lobj+G.P.VEHICLE]=ch;run(.2);assert(s.phase=="driving",s.phase)
do
 local t=field:status(s);assert(t.goal=="Keep Lin entertained" and t.key=="Lin" and t.once==nil and t.slot and t.timer:find("^%d:%d%d$"),t.timer)
 assert(field:outing(s) and not field:outing({phase="idle"}))
end
speed(15);move(P0,2000,0,0);run(60)
local before=s.score
mem[car+G.V.HP]=900;run(.2);assert(s.score<before and s.hits==1,"the first crash costs something, too: "..before.." "..s.score.." "..tostring(s.hits).." "..tostring(s.rideLine))
-- A short stop on foot keeps the ride, a long one ends it.
mem[P0+G.P.NOT_DRIVING]=1;run(4);assert(s.phase=="driving");mem[P0+G.P.NOT_DRIVING]=0
run(90);assert(s.phase=="dropoff",s.phase)
s.drop=nil -- this time she wants back to the Dome
move(P0,1010,0,1000);run(.5);assert(s.phase=="dropoff");speed(0);run(.3)
assert(s.phase=="idle" and s.data.awards.dome and lin.phase=="leaving")
assert(scripts[#scripts]:find("remove"))
assert(field.follow and F.innerDots[lin.handle])
do
 local oldScript=G.script
 local out,back
 G.script=function(_,code)
  assert(not code:find("thread_new"),"no threads from here")
  if code=="fade_out_do(0.5, 0, 0, 0)" then assert(not out);out=field.clock0 end
  if code=="fade_in(0.45)" then assert(out and not back);back=true end
  return true
 end
 mem[lobj+G.P.VEHICLE]=0;run(.2)
 assert(lin.start and calls[0x82441670])
 move(lobj,fl[P0+20]+2,0,fl[P0+28]);field.clock0=true
 local gone
 for _=1,30 do
  run(.1)
  fl[0x8370D1A4]=back and 0 or out and math.min(1,(fl[0x8370D1A4] or 0)+.2) or 0
  field.screen:tick(ctx,.1)
  if not gone and not field.crew:get(lin.id) then gone=true;assert(out and not back and fl[0x8370D1A4]>=1,"gone while it is black") end
 end
 assert(out and back and gone and not field.screen.on,"departure")
 fl[0x8370D1A4]=0
 G.script=oldScript
end
run(8);assert(s.phase=="rim_find" and s.rim.chain and s.rim.expected==ch,s.phase)
assert(mem[P0+G.P.CASH]==120000 and s.data.linDebt==120000 and last().id=="lin.loan")
s:stop("test cancel")
do
 local R=require("inner_repayment")
 local level=s.data.trust
 world.flags=function(_,id) return id=="tss01" end
 mem[P0+G.P.RESPECT_BAR]=1000;mem[P0+G.P.RESPECT]=15
 fl[R.stash]=150.25
 local function choose() assert(field:extras(s,w,"Lin")[1][2]()) end
 choose();run(.2);assert(fl[R.stash]==150.25 and s.data.linDebt==120000)
 choose();fl[R.stash]=200;run(.2);assert(fl[R.stash]==200 and not field.cut)
 choose();fl[R.stash]=275.25;run(.2)
 assert(s.data.linDebt==112475 and fl[R.stash]==200 and not field.cut)
 assert(last().id=="lin.crib" and last().text~="")
 fl[R.stash]=300;run(.1);assert(s.data.linDebt==112475 and s.data.trust==level)
 choose();fl[R.stash]=1600;run(.2)
 assert(s.data.linDebt==0 and fl[R.stash]==475.25 and mem[P0+G.P.CASH]==120000)
 assert(s.data.trust==level+3 and mem[P0+G.P.RESPECT]==115)
 run(.3);assert(s.data.trust==level+3 and not field.cut)
 world.flags=nil
end
run(32);assert(not s.data.mail)
while last().id~="ride.Lin.success" do assert(#s.data.history>1,"she wrote about the ride");table.remove(s.data.history) end
run(25);assert(s.data.parting and s.data.parting.Lin,"a parting line, once, after a while")
move(P0,0,0,0);run(3);assert(#field.crew.list==0)
-- Rim Jobs.
local state,cust,slots,types=car+0x4000,car+0x6000,car+0x7000,0x7000000
mem[car+G.CUST_STATE],mem[state],mem[state+8]=state,car+0x5000,cust
mem[cust],mem[cust+4],mem[G.SLOT_TYPES]=4,slots,types
local function part(i,v)
 local node,slot=car+0x5000+i*16,slots+i*16
 local base=car+0x8000+i*256
 mem[slot],mem[slot+8],mem[slot+12]=types+({46,1,9,3})[i+1]*16,2,base
 mem[node],mem[node+8]=base+52*v,car+0x5000+((i+1)%4)*16
 mem[mem[node]+44]=i
end
local function paint(v)
 mem[car+0x5004]=car+0x5500
 mem[car+0x5504],mem[car+0x5508]=v,car+0x5500
end
part(0,0);part(1,0);part(2,1);part(3,0);paint(100)
run(2);local L=require("inner_lin")
-- Exercise the standalone favor as it runs before the first Dome outing.
s.data.awards.dome=nil
assert(L.available(s,w));L.offer(s,w);assert(s.phase=="rim_offer")
field:choices(s,w)[2][2]();assert(s.phase=="rim_find")
mem[P0+G.P.CASH]=500000
move(P0,505,0,500);run(.5);assert(s.phase=="rim_shop",s.phase)
assert(field.mechanic and not F.innerDots)
-- He holds a bottle (a state) and drinks from it now and then (an action).
calls[G.ACTION_PLAY]=nil
run(8);assert(s.phase=="rim_shop" and calls[G.ACTION_PLAY] and held[#held]=="forty drinking",s.phase)
local cash=P0+G.P.CASH
local function visit(fn)
 free=false;store=1;run(.2);fn();run(.2);store=0;free=true;run(.4)
end
do
 local old,oldw=s,w
 for n=0,4 do
  s,w=session();field:link(s);s.data.seen.invite=1
  mem[cash]=500000;paint(100);part(1,0);part(2,1);part(3,0)
  s:begin("rim_find");s.rim={chain=true,wait=0,time=0,expected=ch}
  run(.5);assert(s.phase=="rim_shop")
  visit(function()
   for j=1,n do
    if j==1 then paint(200) elseif j==2 then part(1,1) elseif j==3 then part(3,1) else part(2,0) end
    mem[cash]=mem[cash]-1000;run(.2)
   end
  end)
  assert(s.phase=="idle" and s.data.awards.rim and last().id=="lin.receipt",s.phase..tostring(s.last)..tostring(last() and last().id))
  assert(mem[cash]==500000-n*1000+math.min(n,3)*300,"coverage "..n.." "..mem[cash])
 end
 s,w=old,oldw;field:link(s)
 paint(100);part(1,0);part(2,1);part(3,0);mem[cash]=500000
 s.phase="rim_find";run(.5)
end
-- Paint, rims, the bottle and a spoiler in one visit: the spoiler does not hide the other three.
do
 local old,oldw=s,w
 s,w=session();field:link(s);mem[cash]=500000
 s:begin("rim_find");s.rim={wait=0,time=0,expected=ch}
 run(.5);assert(s.phase=="rim_shop")
 visit(function()
  for _,buy in ipairs({function() paint(200) end,function() part(1,1) end,function() part(3,1) end,function() part(2,0) end}) do
   buy();mem[cash]=mem[cash]-1000;run(.2)
  end
 end)
 assert(s.phase=="rim_pickup" and s.data.rimPaid,s.phase)
 assert(mem[cash]==496900,"the spoiler is the player's own: "..mem[cash])
 s:stop("x");s,w=old,oldw;field:link(s)
 paint(100);part(1,0);part(2,1);part(3,0);mem[cash]=500000
 s.phase="rim_find";run(.5)
end
visit(function() mem[cash]=476000 end)
assert(s.phase=="rim_shop" and mem[cash]==476000 and not s.data.rimPaid,"repair alone")
visit(function() part(3,1);mem[cash]=466000 end)
assert(s.phase=="rim_shop" and mem[cash]==466000,"spoiler alone")
visit(function() paint(200);mem[cash]=446000 end)
assert(s.phase=="rim_shop" and not s.data.rimPaid,"paint alone")
visit(function() part(1,1);mem[cash]=431000 end)
assert(s.phase=="rim_shop","still needs nitrous")
visit(function() paint(100) end)
assert(not s.rim.paintDone and field:status(s).goal:find("paint"))
visit(function() part(2,0);mem[cash]=426000 end)
assert(s.phase=="rim_shop" and not s.data.rimPaid,"reverted paint")
visit(function() paint(200);mem[cash]=406000 end)
assert(mem[cash]==418000,"only observed upgrades covered: "..mem[cash])
assert(s.phase=="rim_pickup",s.phase)
move(P0,1000,0,990);run(1);lin=field.crew.list[1];run(.5);join();run(.2)
mem[field.crew:object(lin.id)+G.P.VEHICLE]=ch;run(.2);assert(s.phase=="rim_drive",s.phase)
speed(20);run(181);assert(s.phase=="rim_drop",s.phase);speed(0);run(.3)
assert(s.phase=="idle" and s.data.awards.rim and mem[P0+G.P.CASH]==418000)
move(P0,0,0,0);run(4);assert(#field.crew.list==0)
-- Her offer again after a call off: the second bill is the player's.
s.data.awards.rim=nil;assert(s.data.rimPaid)
L.offer(s,w);field:choices(s,w)[2][2]();move(P0,505,0,500);run(.5);assert(s.phase=="rim_shop")
free=false;store=1;run(1);mem[P0+G.P.CASH]=400000;paint(300);part(1,0);run(1);store=0;free=true;run(1)
assert(mem[P0+G.P.CASH]==400000 and s.phase=="rim_pickup")
-- A mission may own the route. Ours goes afterwards, once.
assert(field.marked);s:stop("x");n0=#scripts
field:sense(ctx,P0,s,w,.1,false,false,false,true);assert(#scripts==n0 and field.marked)
field:sense(ctx,P0,s,w,.1,true,false,true,false);assert(#scripts==n0+2 and scripts[#scripts-1]:find("ingame_effect_remove_navpoint") and scripts[#scripts]:find("remove") and not field.marked)
move(P0,0,0,0);run(4)
-- Money spent while no favor is on is never given back.
store=1;mem[P0+G.P.CASH]=100;run(.5);store=0;run(.5);assert(mem[P0+G.P.CASH]==100)
-- A ride is dropped when a story mission takes over.
assert(s:contact(w,false));field:choices(s,w)[1][2]();field:choices(s,w)[1][2]()
move(P0,1000,0,950);run(1);assert(field.crew.list[1].handle)
s:stop("new mission");field:clear(ctx,P0);assert(#field.crew.list==0 and next(F.our)==nil)
-- A second vehicle of the same model must never inherit an open receipt.
do
 local fake={phase="rim_shop",rim={car=ch},stop=function(a,b) a.reason=b end}
 local dummy={G=G,name="car sports",cash=1234,bill={},look0={}}
 M.shop(dummy,ctx,P0,fake,{atShop=true},car,ch+1,0)
 assert(fake.reason=="vehicle changed" and mem[cash]==100)
 local garage=require("inner_garage")
 local prev=mem[car+0x5000]
 mem[car+0x5000]=1
 assert(not garage.read(G,r,car))
 mem[car+0x5000]=prev
end
-- The church.
mem[P0+G.P.NOT_DRIVING]=1
local C=require("inner_church")
local Rooms=require("inner_rooms")
local real=C.roster
local hall=field.hall
local function guests()
 local list={}
 for _,row in ipairs(hall.group and hall.group.list or {}) do if row.id then list[#list+1]=row end end
 return list
end
local function person(name) for _,row in ipairs(guests()) do if row.name==name then return hall.V:named(name),field.crew:object(row.id),row end end end
C.roster=function() return {{name="Julius",at="doorway",place="candle room"},{name="Lin",at="tree",place="behind the church"},{name="Dex",at="dexdesk",place="planning room"}} end
-- The side of a doorway on Julius's right, and the tree.
do
 local d,t=Rooms.stations.doorway,Rooms.stations.tree
 local rx,rz=math.cos(2.045),-math.sin(2.045)
 local x,z=d.lean[1][1]+rx*.9,d.lean[1][2]+rz*.9
 walls[#walls+1]={x-rz*.4,z+rx*.4,x+rz*.4,z-rx*.4}
 for i=0,7 do
  local a,b=i*math.pi/4,(i+1)*math.pi/4
  walls[#walls+1]={t.trunk[1]+.3*math.cos(a),t.trunk[2]+.3*math.sin(a),t.trunk[1]+.3*math.cos(b),t.trunk[2]+.3*math.sin(b)}
 end
end
s,w=session();field:link(s)
s.data.history={}
move(P0,-752,-2.1,-120);run(4);assert(#guests()==0,"nobody is made while the player is far away")
move(P0,-732,-2.1,20);run(8)
assert(#guests()==3,#guests())
assert(F.innerDots and next(F.innerDots))
do
 local h,o,row=person("Julius")
 local spot=hall.places.doorway
 assert(spot and spot.lean and h.mode=="stay" and h.lookKey=="lean" and r(o+952)~=0xFFFFFFFF,"Julius leans in the doorway")
 -- His right shoulder is on the wood.
 local yaw=math.atan(fl[o+56],fl[o+64])
 assert(math.abs(yaw-spot.yaw)<.1)
 local d=Rooms.stations.doorway
 local rx,rz=math.cos(2.045),-math.sin(2.045)
 local off=(d.lean[1][1]+rx*.9-fl[o+20])*rx+(d.lean[1][2]+rz*.9-fl[o+28])*rz
 assert(math.abs(off-.36)<.05,off)
 local l=person("Lin")
 assert(hall.places.tree and l.lookKey=="lean","Lin leans on the tree")
end
-- The hour changes while the player is here: the same people.
local first=person("Dex").id
world.minuteValue=91;run(5)
assert(person("Dex").id==first,"roster switched while nearby")
-- Up to Dex: he turns, says hello, and the prompt shows.
assert(not field.talk)
do
 local h,o=person("Dex")
 move(P0,Rooms.stations.dexdesk.visitor[1],-2.04,Rooms.stations.dexdesk.visitor[3]);run(3)
 local a=math.atan(fl[P0+20]-fl[o+20],fl[P0+28]-fl[o+28])-math.atan(fl[o+56],fl[o+64])
 assert(math.abs((a+math.pi)%(2*math.pi)-math.pi)<.45,"faces the player")
 assert(h.mode=="listen" and field.talk and field.talk.name=="Dex")
end
do
 local measure=require("inner_widths")
 local function has(list,text) for _,op in ipairs(list or {}) do if op.text==text then return true end end end
 local function says(list,who,text) return has(list,who..": ") and has(list,text) end
 local function asks(list,name) return has(list,name) and has(list,"Talk") and has(list,"G") end
 local panel,low=field:hud(s,measure,"G")
 assert(panel==nil and asks(low,"DEX"))
 -- What he says out loud shows under it.
 hall.V.saying={who="Dex",text="Shut the door.",left=2,id=person("Dex").id}
 panel,low=field:hud(s,measure,"G")
 assert(asks(low,"DEX") and says(low,"Dex","Shut the door."))
 -- An outing that is on stays on the screen while somebody else stands close.
 panel,low=field:hud({phase="pickup"},measure,"G")
 assert(has(panel,"CRUISIN' (LIN)") and asks(low,"DEX") and says(low,"Dex","Shut the door."))
 -- Nobody to talk to: only the line.
 local talk=field.talk
 field.talk=nil
 panel,low=field:hud(s,measure)
 assert(panel==nil and #low==4 and says(low,"Dex","Shut the door."))
 hall.V.saying=nil
 panel,low=field:hud(s,measure)
 assert(panel==nil and low==nil,"nothing to say, nothing drawn")
 field.talk=talk
end
local page=require("inner_contacts").page(s,w,function() return true end,"Dex",true,field)
assert(#page.rows>0 and page.rows[1].run())
s:stop("x")
-- A text from Lin that waits for an answer does not silence the room.
s:begin("opening");run(.2);assert(field.talk and field.talk.name=="Dex");s:stop("x")
-- One star is not worth leaving for. Two are, and they do not come straight back.
mem[P0+G.P.NOTORIETY+4*24]=1;run(1);assert(#guests()==3 and not w.churchSafe)
mem[P0+G.P.NOTORIETY+4*24]=2;run(.3);assert(#guests()==0 and field.crew.list[1].phase=="leaving")
mem[P0+G.P.NOTORIETY+4*24]=0
move(P0,-732,-2.1,20);run(60);assert(#field.crew.list==0 and #guests()==0)
-- Away and back later: other people, and only then.
move(P0,-752,-2.1,-120);run(3)
C.roster=function(_,_,_,recent) assert(recent.Dex and recent.Lin);return {{name="Gat",scene=1,side=1,with="Aisha",spot=Rooms.scenes[1].first[1],place="armory"},
 {name="Aisha",scene=1,side=2,with="Gat",spot=Rooms.scenes[1].first[2],place="armory"}} end
world.minuteValue=200
w.known.Aisha,w.aishaPrivate,w.vk02=true,true,"complete"
move(P0,-732,-2.1,20);run(6)
assert(#guests()==2 and hall.V.scene and hall.V.scene.c==Rooms.scenes[1],"Gat and Aisha are talking when you come in")
do
 local _,a=person("Gat");local _,b=person("Aisha")
 run(6)
 local turn=math.atan(fl[b+20]-fl[a+20],fl[b+28]-fl[a+28])-math.atan(fl[a+56],fl[a+64])
 assert(math.abs((turn+math.pi)%(2*math.pi)-math.pi)<.45,"face to face")
 -- Aisha goes about in her disguise after the funeral.
 assert(defNames[(r(b+G.HUMAN_DEF)-0x3000000)//0x1000+1]=="VK_B_F_Aisha-Disguise")
 -- In a while Gat is at his guns, with one in his hands.
 local armed
 run(200,function() local h=person("Gat");if h.gun and r(a+3548)~=0 then armed=true end end)
 assert(armed,"Gat handles a gun")
end
-- Lin at the back of the church: her car stands there too, and goes when she does.
do
 local function parked() local n=0;for _,v in ipairs(voxels) do if alive(v.h) then n=n+1 end end return n end
 local function visit(list) move(P0,-752,-2.1,-400);run(20);C.roster=function() return list end;world.minuteValue=world.minuteValue+100;move(P0,-752,-2.1,10);run(10) end
 local n=#voxels
 visit({{name="Troy",at="pulpit",place="main hall"}});assert(#voxels==n,"no Lin, no car")
 visit({{name="Lin",at="graves",place="behind the church"}})
 assert(#voxels==n+1 and parked()==1 and hall.V.car,"her car is there")
 local v=voxels[#voxels]
 assert(math.abs(fl[v.o+20]+720.07)<.1 and math.abs(fl[v.o+28]-88.78)<.1)
 assert(hall.V:open("car"),"she can lean on it")
 -- The player takes it. She has nothing to stand by, and it is not pulled from under them.
 mem[P0+G.P.VEHICLE]=v.h;move(v.o,-700,-3.8,70);run(1);assert(not hall.V.car)
 visit({});move(P0,-752,-2.1,-500);move(v.o,-752,-2.1,-500);run(5);assert(alive(v.h),"never while they drive it")
 field:clear(ctx,P0);assert(alive(v.h))
 mem[P0+G.P.VEHICLE]=0;move(P0,-752,-2.1,-300);run(1);assert(not alive(v.h),"left behind, it goes")
 -- Something is in the way: no car rather than one inside a wall.
 walls[#walls+1]={-722,88.78,-718,88.78}
 visit({{name="Lin",at="graves",place="behind the church"}});assert(#voxels==n+1,"blocked")
 table.remove(walls)
 -- A mission takes over: it goes with her.
 visit({{name="Lin",at="graves",place="behind the church"}});assert(parked()==1)
 field:clear(ctx,P0);assert(parked()==0)
 -- The call that parks it closed the game once: she comes without it.
 field.guard.off.car="closed the game"
 visit({{name="Lin",at="graves",place="behind the church"}});assert(parked()==0 and person("Lin"));field.guard.off.car=nil
 -- At the Dome, on a ride.
 visit({});run(30);s:stop("x");s.data.rideNext=nil
 local dice=s.api.random;s.api.random=function() return .99 end -- the Dome, not one of her other places
 field:rides(s,w,"Lin")[1][2]();assert(not s.spot);field:choices(s,w)[1][2]();s.api.random=dice
 move(P0,1000,0,930);run(3);assert(parked()==1 and s.phase=="pickup")
 s:stop("x");move(P0,-752,-2.1,-400);run(60);assert(parked()==0)
 C.roster=function() return {{name="Gat",at="guncase",place="armory"}} end;world.minuteValue=world.minuteValue+100
 move(P0,-732,-2.1,20);run(8)
end
-- Somebody goes home while the player is around: on foot, out to the street, or by car. They can be stopped for a word, and
-- what comes of it is up to whether they have to be somewhere.
do
 local Leave=require("inner_leave")
 local leave=hall.leave
 local dice=leave.random
 local function visit(list) s:stop("x");s.data.rideNext=nil;move(P0,-752,-2.1,-400);run(70);C.roster=function() return list end;world.minuteValue=world.minuteValue+100;move(P0,-732,-2.1,20);run(12) end
 local function two() return {{name="Troy",at="pulpit",place="main hall"},{name="Dex",at="dexdesk",place="planning room"}} end
 visit(two());assert(#guests()==2)
 run(30);assert(not leave.on,"not right after the player comes in")
 leave.random=function() return 0 end;leave.wait=0;run(4)
 local on=assert(leave.on,"one of them goes");assert(on.kind=="work" and w.leaving[on.name]=="work" and not on.car)
 local h,o=person(on.name)
 assert(h.out and h.mode=="go")
 -- Stopped for a word: no time for a ride.
 move(P0,fl[o+20]+1,fl[o+24],fl[o+28]+1);run(2)
 assert(h.mode=="listen" and hall:saying()==on.name)
 local page=require("inner_contacts").page(s,w,function() return true end,on.name,true,field)
 local ask=require("inner_rides").ask(s,on.name)
 for _,r in ipairs(page.rows) do if r.label==ask then local said=r.run();assert(s.phase=="idle" and #said>5 and not s.guest,"has to go") end end
 s:stop("x")
 -- Let go, he walks on, out to the street, and nobody puts him back.
 move(P0,-762,-2.1,97);run(150)
 assert(not person(on.name) and not leave.on and #guests()==1,"gone")
 move(P0,-752,-2.1,215);run(3)
 for _,a in ipairs(field.crew.list) do assert(a.name~=on.name,"really gone") end
 -- The last one stays: an empty church helps nobody.
 leave.wait=0;run(4);assert(not leave.on)
 -- Caught at the right time.
 visit(two());leave.random=function() return .9 end;leave.wait=0;run(4)
 on=assert(leave.on);assert(on.kind=="free")
 local _,b=person(on.name);move(P0,fl[b+20]+1,fl[b+24],fl[b+28]+1);run(2)
 local said
 for _,r in ipairs(require("inner_contacts").page(s,w,function() return true end,on.name,true,field).rows) do if r.label==require("inner_rides").ask(s,on.name) then said=r.run() end end
 assert(said and s.phase=="ride_offer",s.phase)
 s:stop("x")
 -- By car.
 local Voxel=require("inner_voxel")
 Voxel.often=1
 visit({{name="Lin",at="side",place="main hall"},{name="Troy",at="pulpit",place="main hall"}})
 local v=voxels[#voxels];assert(alive(v.h) and field.voxel.car and field.voxel.car.name=="Lin")
 leave.random=function() return 0 end;leave.wait=0;leave.next="Lin";run(4)
 on=assert(leave.on);assert(on.name=="Lin" and on.car==v.h)
 local id=on.id;local before=#routesDriven
 move(P0,-752,-2.1,60);run(120)
 assert(#boarded>0 and #routesDriven==before+1 and routesDriven[#routesDriven].car==v.o,"she drives")
 assert(r(v.o+50376+85)&16~=0 and fl[v.o+50376+144]>5 and fl[v.o+50376+144]<20,"at a sane speed")
 assert(math.abs(routesDriven[#routesDriven].to[1]+752)>60 or math.abs(routesDriven[#routesDriven].to[3]-83)>100,"far off")
 move(v.o,-752,-3,-300);local lin=field.crew:object(id);if lin then move(lin,-752,-3,-300) end;run(5)
 assert(not field.crew:get(id) and not alive(v.h),"both are gone")
 -- The player took the car: then she walks.
 visit({{name="Lin",at="side",place="main hall"},{name="Troy",at="pulpit",place="main hall"}})
 v=voxels[#voxels];leave.wait=0;leave.next="Lin";run(4);assert(leave.on.car==v.h)
 mem[P0+G.P.VEHICLE]=v.h;move(v.o,-700,-3.8,40);run(2);assert(leave.on and not leave.on.car,"on foot then")
 mem[P0+G.P.VEHICLE]=0
 -- A mission starts: over.
 field:clear(ctx,P0);assert(not leave.on)
 Voxel.often=0;leave.random=dice;visit({{name="Gat",at="guncase",place="armory"}});leave.wait=1e9
 -- The floor at the gun case did not carry him right after the building had loaded (2026-12-25): he is put on the rug and walks over.
 local g=person("Gat");local case,rug=Rooms.stations.guncase,Rooms.stations.gunrug
 local _,_,row=person("Gat")
 assert(row.at0.x==rug.x and row.at0.z==rug.z);run(30);assert(g.spot.station=="guncase" and g.mode~="settle")
end
-- A ride with somebody who is standing here: he walks out with the player, and nobody is made twice.
do
 local h,o,row=person("Gat")
 local id,n=row.id,calls[G.HUMAN_CREATE]
 s:stop("x");s.data.rideNext=nil
 move(P0,fl[o+20]+1.5,fl[o+24],fl[o+28]);run(2)
 local page=require("inner_contacts").page(s,w,function() return true end,"Gat",true,field)
 local ask=require("inner_rides").ask(s,"Gat")
 local found
 for _,r in ipairs(page.rows) do if r.label==ask then found=r end end
 assert(found,"a row for the ride");found.run()
 assert(s.phase=="ride_offer" and s.rider=="Gat")
 page.rows[1].run();assert(s.phase=="pickup" and s.guest==id)
 local measure=require("inner_widths")
 run(.3);assert(s.owned==id and not s.guest and field.crew:get(id).phase=="joining" and not hall.V:get(id))
 assert(r(o+952)==0xFFFFFFFF and r(o+3548)==0,"nothing held, nothing posed")
 join();run(.3);assert(field.crew:get(id).phase=="with" and calls[G.HUMAN_CREATE]==n)
 assert(field:status(s).goal:find("Get in a car with Gat") and field:goal(s)==nil)
 -- In the car, a stretch of road, a line on the screen, and stars that Gat enjoys.
 mem[P0+G.P.NOT_DRIVING]=0;mem[P0+G.P.VEHICLE]=ch;mem[o+G.P.VEHICLE]=ch;speed(25)
 move(P0,0,0,0);move(o,0,0,0);move(car,0,0,0);run(.5)
 assert(s.phase=="driving" and s.rideLine)
 local panel,low=field:hud(s,measure)
 local seen;for _,op in ipairs(panel) do if op.text=="CRUISIN' (GAT)" then seen=true end end;assert(seen)
 seen=nil;for _,op in ipairs(low) do if op.text and op.text:find("^Gat: ") then seen=true end end;assert(seen,"he is heard")
 mem[P0+G.P.NOTORIETY+4*24]=2;run(.2);assert(w.cops and not w.gang);mem[P0+G.P.NOTORIETY+4*24]=0
 -- The player gets out: he stays where he is and waits a good while. With shooting going on he comes along.
 run(.2);assert(mem[o+3696]&0x40~=0,"sits tight")
 mem[P0+G.P.VEHICLE]=0;mem[P0+G.P.NOT_DRIVING]=1;speed(0)
 run(12);assert(s.phase=="driving" and w.apart and mem[o+3696]&0x40~=0,"still in the car")
 mem[P0+G.P.NOTORIETY+4*24]=2;run(.2);assert(mem[o+3696]&0x40==0,"not without him")
 mem[P0+G.P.NOTORIETY+4*24]=0;run(.2);assert(mem[o+3696]&0x40~=0)
 mem[P0+G.P.VEHICLE]=ch;mem[P0+G.P.NOT_DRIVING]=0;speed(25);run(.5);assert(s.phase=="driving" and not w.apart)
 -- Out of the car and gone for good: that is leaving him.
 mem[P0+G.P.VEHICLE]=0;mem[o+G.P.VEHICLE]=0;mem[P0+G.P.NOT_DRIVING]=1;speed(0)
 run(2);assert(s.phase=="driving" and w.apart);run(9)
 assert(s.phase=="idle" and s.data.mail[1].id=="ride.Gat.abandoned" and last().id~="ride.Gat.abandoned","not the same second")
 assert(mem[o+3696]&0x40==0,"free to go")
 mem[o+4128]=0;run(60)
end
-- Each of the six at the church: a hello out loud, a question with four ways to answer it, a goodbye.
-- And two of them talking to each other while the player stands off.
do
 local Rooms=require("inner_rooms")
 local homes={Julius="candles",Gat="gunrug",Dex="dexdesk",Troy="pulpit",Aisha="window",Lin="graves"}
 local function bring(list)
  move(P0,-752,-2.1,-400);run(20);s.data.askNext=nil
  C.roster=function() return list end;world.minuteValue=world.minuteValue+100
  move(P0,-732,-2.1,20);run(8)
 end
 for name,at in pairs(homes) do
  s:stop("x")
  bring({{name=name,at=at,place="x"}})
  local words=require("inner_words_"..name:lower())
  local h,o=person(name);assert(h,name.." came")
  -- One of the player's own crew, so no homie takes them for an enemy.
  assert(r(o+232)==1,name.." is no Saint: "..r(o+232))
  local heard={}
  local function listen() local who,t=hall:saying();if t then assert(who==name);heard[t]=true end end
  local f=.9
  move(P0,fl[o+20]+f,fl[o+24],fl[o+28]+f);run(3,listen)
  assert(field.talk and field.talk.name==name,name.." can be talked to")
  assert(next(heard),name.." says something first")
  local page=require("inner_contacts").page(s,w,function() return true end,name,true,field)
  local ask;for _,r in ipairs(page.rows) do if r.label=="[Let "..name.." talk]" then ask=r end end
  assert(ask,name.." has a question");ask.run()
  assert(#page.rows==4 and page.rows[4].label=="Stay Quiet")
  field.talkTo=h.id;run(1)
  page.rows[2].run();assert(s.phase=="idle" and last().who==name)
  field.talkTo=nil;hall.V.saying=nil;heard={}
  local x,z=fl[o+20],fl[o+28]
  move(P0,x+5,fl[o+24],z+5);run(4,listen)
  local bye;for t in pairs(heard) do for _,l in ipairs(words.bye[s:level(name)]) do if l==t then bye=true end end end
  assert(bye,name.." says goodbye")
 end
 local first=Rooms.scenes[1]
 -- inner_world reads this from the mission table.
 w.past={tss01=true,tss02=true,vk02=true}
 bring({{name="Gat",scene=1,side=1,with="Aisha",spot=first.first[1],place="armory"},{name="Aisha",scene=1,side=2,with="Gat",spot=first.first[2],place="armory"}})
 local _,g=person("Gat");local talked={}
 move(P0,fl[g+20]+5,fl[g+24],fl[g+28]);
 -- The first talk may be nearly over by now, with one of them already silent. Then there is the next.
 for _=1,8 do
  run(45,function() local who,t=hall:saying();if t then talked[who]=true end end)
  if talked.Gat and talked.Aisha then break end
 end
 local l={};for _,h in ipairs(hall.V.people) do l[#l+1]=h.name..":"..tostring(h.mode).." d="..tostring(h.d) end
 assert(talked.Gat and talked.Aisha,"overheard, both of them: "..table.concat(l,", ").." scene="..tostring(hall.V.scene))
 s:stop("x")
end
-- By phone, from across town: Troy waits in front of the church, Aisha at the side.
do
 move(P0,-752,-2.1,-400);C.roster=function() return {} end;run(8)
 for _,v in ipairs({{"Troy","the church"},{"Aisha","the side of the church"},{"Lin","the Ultor Dome"}}) do
  s:stop("x");s.data.rideNext=nil;run(30)
  assert(field.crew:absent(v[1]),v[1])
  local rows=field:extras(s,w,v[1])
  local ask,row=require("inner_rides").ask(s,v[1]),nil
  for _,r in ipairs(rows) do if r[1]==ask then row=r end end
  local dice=s.api.random;s.api.random=function() return .99 end -- where they usually wait, not one of their other places
  assert(row,v[1]);row[2]();s.api.random=dice
  field:choices(s,w)[1][2]();run(.3)
  assert(s.phase=="pickup" and s.rider==v[1])
  assert(field:status(s).goal=="Pick up "..v[1].." at "..v[2],field:status(s).goal)
  assert(field:goal(s)==(v[1]=="Lin" and M.dome or "saintsrow_church_gps"))
  local at=field.crew:get(s.owned).at
  local g=v[1]=="Lin" and {1000,0,1000} or {-712.58,-4,84.96}
  assert(math.sqrt((at[1]-g[1])^2+(at[3]-g[3])^2)<16)
 end
 s:stop("x");run(3)
end
move(P0,-732,-2.1,20)
-- In front of the player's eyes nobody appears: somebody in plain view waits.
move(P0,-752,-2.1,-120);run(3);assert(#field.crew.list==0)
C.roster=function() return {{name="Troy",at="pulpit",place="main hall"}} end
world.minuteValue=300
fl[G.CAMERA+44],fl[G.CAMERA+48],fl[G.CAMERA+52]=-738,-.4,73
fl[G.CAMERA+104],fl[G.CAMERA+112]=-.889,.457
move(P0,-740,-2.05,74)
do
 local pulpit=Rooms.stations.pulpit
 local o=0
 run(5);assert(#guests()==0,"Troy does not appear in the middle of the hall")
 fl[G.CAMERA+104],fl[G.CAMERA+112]=.889,-.457
 run(3);assert(#guests()==1,"he does once the player looks away")
 -- Dex asked the player to come. The others are in already, and he comes in as well (2.6.183).
 local open,finished,asked=w.open,w.finished,s.data.summon
 w.open,w.finished={lc01={open=true,actionable=true}},{}
 s.data.summon={name="Dex",id="lc01",at=s.data.clock or 0}
 run(4);assert(person("Dex") and person("Troy"),"whoever sends for the player is there")
 -- Everything is in plain view: the screen goes dark for a moment, once.
 s.data.summon=nil;move(P0,-752,-2.1,-120);run(3);assert(#field.crew.list==0)
 s.data.summon={name="Dex",id="lc01",at=s.data.clock or 0}
 local see,start,dark=hall.unseen,field.screen.start,0
 hall.unseen=function(self) local d=self.field.screen.on;return d~=nil and d.black==true end
 move(P0,-740,-2.05,74)
 field.screen.start=function(self,c,o) dark=dark+1;self.on={black=true};fl[0x8370D1A4]=1;return true end
 run(14);assert(dark==1 and person("Dex"),"dark "..dark)
 field.screen.on,field.screen.start,hall.unseen=nil,start,see;fl[0x8370D1A4]=0
 -- Behind the wheel nothing goes dark. And who has their answer is not waited for.
 assert(require("inner_host").of(s,w)=="Dex");require("inner_host").answered(s,"lc01");assert(not require("inner_host").of(s,w))
 w.open,w.finished,s.data.summon=open,finished,asked
 move(P0,-752,-2.1,-120);run(3);move(P0,-740,-2.05,74);run(3)
 fl[G.CAMERA+44],fl[G.CAMERA+48],fl[G.CAMERA+52],fl[G.CAMERA+104],fl[G.CAMERA+112]=0,0,0,0,0
end
-- Nothing unproven works: nobody leans, walks or turns by the game's hand, and they still talk.
move(P0,-752,-2.1,-120);run(3)
C.roster=function() return {{name="Julius",at="doorway",place="candle room"}} end
world.minuteValue=400
broken.probe,broken.walk,broken.pose=true,true,true
field.guard.off,field.guard.used={},{}
for k in pairs(hall.checked) do hall.checked[k]=nil end
for k in pairs(hall.places) do hall.places[k]=nil end
move(P0,-732,-2.1,20);run(8)
do
 local h,o=person("Julius")
 assert(h and h.spot.station=="candles","no wall to feel for: he stands by the candles")
 assert(not field.guard:allowed("probe") and field.guard:allowed("turn"))
 move(P0,fl[o+20]+1.2,-2.03,fl[o+28]);run(2)
 assert(field.talk and field.talk.name=="Julius")
end
broken={}
field.guard.off={}
C.roster=real
-- The world unloads: nothing is called on it, and nothing is remembered.
local n=calls[G.HUMAN_CREATE];field:drop();assert(#field.crew.list==0 and calls[G.HUMAN_CREATE]==n and not field.crew:absent("Gat"))
-- The special favors in the city: every kind from the question to the ride home.
do
 local Jobs,Voxel=require("inner_jobs"),require("inner_voxel")
 local Where=require("inner_job_field")
 local FADE=0x8370D1A4
 local oldScript,dark=G.script,0
 local skipped
 G.script=function(c,code)
  if code:find("fade_out_do",1,true) then dark=2.4 end
  if code:find("set_time_of_day",1,true) then assert(fl[FADE]>=1,"only in the dark");skipped=code:match("set_time_of_day%((%d+,%d+)%)") end
  return oldScript(c,code)
 end
 -- Doors on open ground, far from each other and from the church.
 local S="shops_sr_city_$"
 for i,n in ipairs({"down_cloth_out","high_jewel_out","sr_fb","sr_liquor_out","docks_liq_out","sr_gun_out"}) do spot(S..n,-300+i*300,0,1500) end
 for i=1,3 do spot("escort_sr_city_$n_strip_club00"..i,-300+i*300,0,2000) end
 for i,n in ipairs({"down_tat_out","docks_tat_out","china_tat_out","proj_cloth_out"}) do spot(S..n,-1000-i*60,0,-200*i) end
 spot(S.."sr_lowcloth_out",-500,0,-100)
 spot("saintsrow_$sr_faf_000",-600,0,300);spot("docks_$faf_000",900,0,900)
 hoods.owner=function(x,z) return x>-900 and z<1000 and 1 or x<-900 and 4 or 7 end
 local field,s,w
 local Wish=require("inner_wish")
 local first=wishFirst
 local function run2(seconds,each)
  for _=1,math.ceil(seconds*10) do
   if each then each() end
   bodies(.1)
   dark=math.max(0,dark-.1);fl[FADE]=dark>.4 and dark<1.9 and 1 or dark>0 and .5 or 0
   field:sense(ctx,P0,s,w,.1,true,false,true)
   w.free,w.forced,w.paused,w.control=true,false,false,true
   P.tick(s,w,nil,nil,.1)
   field:after(s,w,.1,false)
   field.screen:tick(ctx,.1)
  end
 end
 local function here(o) return fl[o+20],fl[o+24],fl[o+28] end
 local function go(x,y,z) move(P0,x,y,z);move(car,x,y,z);local o=s.owned and field.crew:object(s.owned);if o and r(o+G.P.VEHICLE)==ch then move(o,x,y,z) end end
 -- A fresh session on level three with everybody, and the one favor that is asked for.
 local function ask(name,kind,rolls)
  for h in pairs(F.our) do F.people.destroy(ctx,h) end
  F.guards_joining={}
  mem[P0+G.P.VEHICLE],mem[P0+G.PARTY_COUNT]=ch,0;mem[P0+G.P.NOT_DRIVING]=0
  for g=0,4 do mem[P0+G.P.NOTORIETY+g*24]=0 end
  mem[car+G.V.HP]=1000
  s,w=session(80)
  field=M.new(G,F,world,function() end)
  field:link(s)
  s.data.contacts={Gat=80,Dex=80,Troy=80,Julius=80,Aisha=80}
  w.known.Aisha,w.aishaPrivate,w.vk02=true,true,"complete"
  field.api.random=function() return rolls and rolls or .99 end
  speed(0);go(-752,-2.1,-100);run2(8)
  assert(field.jobs.list,"the city was looked over")
  for k,row in pairs(Jobs.kinds) do if row.name==name and k~=kind then field.jobs.list[k]=nil end end
  assert(field.jobs.list[kind],"no place for "..kind)
  local survey=field.jobs.survey;field.jobs.survey=function() end
  run2(.1)
  local rows=field:rides(s,w,name);assert(#rows==2 and rows[2][1]==Jobs.ask(s,name),name)
  assert(rows[2][2]());assert(s.phase=="ride_offer" and s.job.kind==kind)
  field:choices(s,w)[1][2]();assert(s.phase=="pickup",s.phase)
  local at=field.routes[name].pickup
  go(at[1]+4,at[2],at[3]);run2(2);join();run2(.3)
  mem[field.crew:object(s.owned)+G.P.VEHICLE]=ch;run2(.2)
  do local a=field.crew:get(s.owned);assert(s.phase=="driving" and s.job.stage=="go",name.." "..s.phase.." "..tostring(a and a.phase).." "..r(field.crew:object(s.owned)+4128).." "..tostring(w.seated).." "..#F.guards_joining) end
  local _,_=here(P0)
  assert(field.marked==s.job.place.nav,"the route leads there")
  local panel=field:hud(s,function() return 10 end)
  local title;for _,op in ipairs(panel) do title=title or op.text and op.text:find("FAVOR") end
  assert(title,"it is called a favor")
  return field.crew:object(s.owned)
 end
 local function there(d) local p=s.job.place.at;speed(0);go(p[1]+(d or 12),p[2],p[3]);run2(.3) end
 local function home(o)
  if r(o+G.P.VEHICLE)~=ch then if #F.guards_joining>0 then join() end;mem[o+G.P.VEHICLE]=ch end
  mem[P0+G.P.VEHICLE]=ch
  run2(1);assert(s.phase=="dropoff",s.phase.." "..tostring(s.job and s.job.stage))
  assert(field.marked==field.routes[s.rider].name)
  local cash=r(P0+G.P.CASH)
  local at=field.routes[s.rider].at
  go(at[1]+2,at[2],at[3]);run2(.5)
  assert(s.phase=="idle" and s.job==nil,s.phase)
  return r(P0+G.P.CASH)-cash
 end
 -- Dex goes in alone, and comes back later in the day.
 world.minuteValue=600
 local o=ask("Dex","club")
 local vehicle=calls[0x8257B8E0] or 0
 there();assert(s.job.stage=="inside" and (calls[0x8257B8E0] or 0)>=vehicle)
 calls[0x82448010]=nil
 local a=field.crew:get(s.owned)
 run2(.5);assert(a.phase=="away" and r(o+4128)==0,"out of the party for a moment")
 mem[o+G.P.VEHICLE]=0;run2(1);assert(walkers[o] or field.jobs.scene.step~="leave","he walks to the door")
 run2(20);assert(skipped=="10,40","forty minutes later: "..tostring(skipped))
 assert(a.phase=="joining" and #F.guards_joining==1 and field:status(s).goal:find("Get back in"))
 assert(home(o)==Jobs.kinds.club.pay)
 -- Aisha's food: both go in, both are in the car again, and it did some good.
 o=ask("Aisha","food")
 there();assert(s.job.stage=="inside" and field:status(s).goal:find("Walk in"))
 fl[P0+1912],mem[P0+1908]=20,100;mem[o+1908]=100
 mem[P0+G.P.VEHICLE],mem[o+G.P.VEHICLE]=0,0
 local p=s.job.place.at;move(P0,p[1]+2,p[2],p[3]);move(o,p[1]+4,p[2],p[3])
 local n=#seats
 run2(5);assert(#seats==n+2 and seats[n+1].o==P0 and seats[n+1].n==0 and seats[n+2].o==o and seats[n+2].n==1)
 assert(fl[P0+1912]==100,"a meal");assert(home(o)==Jobs.kinds.food.pay)
 -- Without that call they walk back to the car themselves.
 o=ask("Gat","burger");field.guard.off.seat="closed the game"
 there();mem[P0+G.P.VEHICLE],mem[o+G.P.VEHICLE]=0,0
 p=s.job.place.at;move(P0,p[1]+2,p[2],p[3]);move(o,p[1]+4,p[2],p[3])
 n=#seats;run2(6);assert(#seats==n and s.job.stage=="inside" and field:status(s).goal:find("Get back in"))
 home(o)
 -- Johnny against the police and whoever owns the block.
 o=ask("Gat","carnage")
 mem[0x82831978],mem[0x8290FB18]=0xFFFFFFFF,0
 there();assert(s.job.stage=="fight")
 local x,y,z=here(o)
 local cop,coph=put(x+15,0,z,0);mem[cop+232],mem[cop+216],mem[cop+1908]=2,0x4000,100
 mem[o+216]=0x4000
 mem[o+G.P.VEHICLE]=0
 run2(12)
 assert(#orders>0 and orders[#orders].who==r(o+68) and orders[#orders].target==coph,"he goes for the cop")
 assert(fl[cop+1912]>115 and fl[cop+1912]<125,"harder to put down, once: "..fl[cop+1912])
 assert(r(P0+G.P.NOTORIETY+96)==2 and r(0x82831978)==4 and r(0x8290FB18)==1 and r(o+3697)&0x60==0x60)
 run2(65);assert(r(P0+G.P.NOTORIETY+96)==3 and s.job.stage=="lose",s.job.stage)
 assert(field.marked=="saintsrow_$sr_faf_000" or field.marked=="docks_$faf_000","the way to a Forgive and Forget")
 mem[P0+G.P.NOTORIETY+96]=0;for g=0,2 do mem[P0+G.P.NOTORIETY+g*24]=0 end
 run2(4);assert(s.phase=="dropoff" and r(0x82831978)==0xFFFFFFFF and r(0x8290FB18)==0 and r(o+3697)&0x60==0,"everything as it was "..s.phase..tostring(s.job and s.job.stage).." "..tostring(s.last).." "..r(0x82831978).." "..r(0x8290FB18).." "..r(o+3697).." "..tostring(w.cops)..tostring(w.gang))
 kill(coph);home(o)
 -- Julius' corner, his three ways.
 for roll,style in pairs({[0]="foot",[.5]="his",[.99]="yours"}) do
  o=ask("Julius","sweep",roll);mem[o+216]=0x4000
  assert(s.job.style==style and s.job.place.owner=="ours")
  there(80);local crowd=field.jobs.crowd
  assert(crowd and #crowd>=3 and #crowd<=5 and not F.innerFoes,"they are on the corner already")
  for _,h in ipairs(crowd) do assert(marks.world[h] and marks.radar[h],"the red square of the missions") end
  for _,h in ipairs(crowd) do assert(r(field.jobs:object(h)+232)==7) end
  there(20);assert(s.job.stage=="clear");n=#orders;run2(4)
  assert(field:status(s).count==#crowd.." left" and r(o+3696)&0x40~=0)
  assert(r(field.jobs:object(crowd[1])+3697)&0x10~=0,"they do not wait to be shot")
  assert((#orders>n)==(style=="his"),style)
  for i,h in ipairs(crowd) do fl[field.jobs:object(h)+1912]=0;run2(.2);assert(not marks.world[h] and not marks.radar[h],"off with the dead") end
  assert(s.phase=="dropoff" and not F.innerFoes and r(o+3696)&0x40==0)
  assert(home(o)==Jobs.kinds.sweep.pay)
  run2(1);for _,h in ipairs(crowd) do assert(not alive(h),"nobody is left lying about") end
 end
 -- Called off, switched off, or a story mission: no square stays on anybody.
 for _,how in ipairs({"called off","off","mission"}) do
  o=ask("Julius","sweep");there(80);assert(next(marks.world) and next(marks.radar))
  s:stop(how)
  if how=="called off" then run2(.2) elseif how=="off" then field:stop();field.jobs:leave(ctx,P0) else field:clear(ctx,P0) end
  assert(not next(marks.world) and not next(marks.radar),how)
 end
 -- The call closed the game once: plain red dots instead.
 o=ask("Julius","sweep");field.guard.off.target="closed the game";there(80)
 assert(field.jobs.crowd and not next(marks.world) and next(F.innerFoes));s:stop("x");run2(.2)
 -- A model that cannot be made: an empty corner, and that is all right.
 o=ask("Julius","sweep");field.guard.off.stranger="error";there(80);there(20);run2(27);assert(home(o)==Jobs.kinds.sweep.pay//2)
 -- Troy: room for his call, or none.
 for _,crowd in ipairs({false,true}) do
  o=ask("Troy","call");there();run2(.3);mem[o+G.P.VEHICLE]=0
  run2(9);assert(field.jobs.scene.step=="talk",field.jobs.scene.step)
  if crowd then x,y,z=here(o);mem[P0+G.P.VEHICLE]=0;move(P0,x+1,y,z) end
  run2(35,function() if #F.guards_joining>0 then join() end end);assert((s.job.failed==true)==crowd)
  if crowd then move(P0,here(car)) end
  local got=home(o);assert(crowd and got<Jobs.kinds.call.pay or got==Jobs.kinds.call.pay)
 end
 -- The news behind Aisha: on the road the player drove, filming, and shaken off.
 o=ask("Aisha","clothes",0);assert(s.job.press)
 speed(20)
 x,y,z=here(P0);n=#chases;local v=#voxels
 local function drive(seconds,step,follow)
  run2(seconds,function()
   x=x+step;go(x,y,z)
   local van=field.jobs.news and field.jobs:object(field.jobs.news.car)
   if van and follow then move(van,x-follow,y,z) end
  end)
 end
 drive(20,1.5,100)
 local vans=0;for i=v+1,#voxels do if voxels[i].kind==13 then vans=vans+1 end end
 assert(vans==1 and voxels[#voxels].kind==13 and #chases>n and chases[#chases]==voxels[#voxels].o)
 assert(seats[#seats].c==voxels[#voxels].o and seats[#seats].n==0,"somebody drives it")
 drive(10,1.5,15);local t=field:status(s);assert(t.label=="Footage" and t.part>.2,t.label)
 local van=field.jobs.news.car
 drive(3,1.5,200);assert(s.job.press=="lost" and not s.job.failed)
 drive(30,1.5);assert(not alive(van),"it is gone once nobody sees it")
 -- She goes missing in a story mission: nothing stays.
 field.jobs.news=nil
 s:stop("new mission");field:clear(ctx,P0);assert(next(F.our)==nil and not field.jobs.job)
 -- Their cars. Lin's is always there, the others' about half the time, and the look is their own.
 Voxel.often=1
 for name,kind in pairs({Dex=14,Gat=15,Julius=17,Troy=18}) do
  v=#voxels
  s,w=session(80);field=M.new(G,F,world,function() end);field:link(s);s.data.contacts={[name]=80}
  mem[P0+G.P.VEHICLE]=0;field.api.random=function() return .5 end
  go(-752,-2.1,-100);run2(6)
  assert(Ride==nil);field:rides(s,w,name)[1][2]();field:choices(s,w)[1][2]()
  local at=field.routes[name].pickup
  move(P0,at[1]+2,at[2],at[3]-25);run2(4)
  assert(#voxels==v+1 and voxels[#voxels].kind==kind,name.."'s car")
  field:clear(ctx,P0);s:stop("x")
 end
 world.done=function(_,id) return id=="vk09" end
 assert(not field.voxel:drives({name="Gat"}) and field.voxel:drives({name="Dex"}),"the Venom is the player's by then")
 world.done=nil
 Voxel.often=0
 -- What they feel like on the way: a real place, in and out through the black, or trouble on somebody's corner.
 do
  local Ride=require("inner_rides")
  Wish.first=first
  local kills={[10]=5,[11]=6,[12]=7,[14]=8}
  world.stat=function(_,id) return kills[id] end
  local function out(name,kind)
   for h in pairs(F.our) do F.people.destroy(ctx,h) end
   F.guards_joining={};dark=0;skipped=nil
   mem[P0+G.P.VEHICLE],mem[P0+G.PARTY_COUNT]=ch,0;mem[P0+G.P.NOT_DRIVING]=0
   for g=0,4 do mem[P0+G.P.NOTORIETY+g*24]=0 end
   mem[car+G.V.HP]=1000
   s,w=session(80);field=M.new(G,F,world,function() end);field:link(s)
   s.data.contacts={Gat=80,Dex=80,Troy=80,Julius=80,Aisha=80}
   field.api.random=function() return .99 end
   speed(0);go(-752,-2.1,-100);run2(8)
   field:rides(s,w,name)[1][2]();field:choices(s,w)[1][2]();assert(s.phase=="pickup",s.phase)
   local at=field.routes[name].pickup
   go(at[1]+4,at[2],at[3]);run2(2);join();run2(.3)
   local o=field.crew:object(s.owned)
   mem[o+G.P.VEHICLE]=ch;run2(.2);assert(s.phase=="driving" and not s.job,s.phase)
  -- What the car's radio plays reaches the ride.
  do
   local keep={}
   local function put(at,v) keep[#keep+1]={at,mem[at]};mem[at]=v end
   put(0x832898C0,0x9A000000);put(0x83710224,2);put(0x83710208,0);put(car+53836,1);put(0x9A000000+60,0x9A001000)
   for i,c in ipairs({("K12 FM 97.6"):byte(1,-1)}) do put(0x9A001000+i*2-1,c) end
   run2(1);assert(w.radio and w.radio.station=="k12" and s.lines.radio.on=="k12","the ride hears the radio")
   for i=#keep,1,-1 do mem[keep[i][1]]=keep[i][2] end
   run2(1);assert(not w.radio)
  end
   field.api.random=function() return 0 end;Wish.force=kind
   speed(15)
   for _=1,1300 do if s.wish then break end;if s.rideQ then s.rideQ.done=true end;s.score=50;run2(.1) end
   Wish.force=nil;field.api.random=function() return .99 end
   return o
  end
  Ride.patience=1000
  spot("escort_sr_city_$n_strip_club001",0,0,700)
  world.minuteValue=3*1440+23*60+30
  local me=out("Dex","strip")
  assert(s.wish and s.wish.stage=="ask" and w.hour==23,tostring(s.wish and s.wish.stage))
  assert(field.marked==nil,"no route for a question")
  field:choices(s,w)[1][2]();run2(.2)
  assert(s.wish.stage=="go" and field.marked==s.wish.place.nav and s.wish.place.at[3]==700,"to the curb the game itself has there")
  assert(field:status(s).goal=="Take Dex to the strip club")
  -- With the police behind them they do not stop for a drink.
  local at=s.wish.place.at
  mem[P0+G.P.NOTORIETY+4*24]=2;speed(0);go(at[1]+8,at[2],at[3]);run2(1)
  assert(s.wish.stage=="go" and field:status(s).goal=="Lose the cops first" and field:status(s).key=="cops")
  mem[P0+G.P.NOTORIETY+4*24]=0;run2(.3);assert(s.wish.stage=="inside")
  -- He may get out now, and both of them on the curb is what the black waits for.
  assert(r(me+3696)&0x40==0,"nothing holds him in his seat")
  local n=#seats
  mem[P0+G.P.VEHICLE],mem[me+G.P.VEHICLE]=0,0;move(P0,at[1]+2,at[2],at[3]);move(me,at[1]+4,at[2],at[3])
  run2(1);assert(#seats==n and s.phase=="driving")
  run2(3.5);assert(#seats==n+2 and seats[n+1].o==P0 and seats[n+1].n==0 and seats[n+2].o==me and seats[n+2].n==1,"back in the car")
  local h,m=skipped:match("(%d+),(%d+)");local later=(h*60+m-(23*60+30))%1440
  assert(later>=Wish.kinds.strip.minutes[1] and later<=Wish.kinds.strip.minutes[2],skipped)
  run2(3);assert(not s.wish and s.phase=="driving" and s.data.went.Dex.strip==1 and field.marked==nil,"and on with the ride")
  -- Whoever stays in the car gets there, too. Food does some good.
  me=out("Gat","food");field:choices(s,w)[1][2]();run2(.2)
  assert(s.wish.stage=="go");at=s.wish.place.at
  assert(field.marked==s.wish.place.nav and field.marked:sub(1,1)=="@","a point the game does not know by name: the route alone")
  fl[P0+1912],mem[P0+1908]=20,100;mem[me+1908]=100
  speed(0);go(at[1]+5,at[2],at[3]);run2(20)
  assert(not s.wish and fl[P0+1912]==100 and s.data.went.Gat.food==1)
  -- Neither the black nor the seats can be used: they walk in and out, and it still counts.
  me=out("Gat","food");field.guard.off.fade="closed the game";field:choices(s,w)[1][2]();run2(.2)
  at=s.wish.place.at;speed(0);go(at[1]+5,at[2],at[3]);run2(.3)
  mem[P0+G.P.VEHICLE],mem[me+G.P.VEHICLE]=0,0;move(P0,at[1]+2,at[2],at[3]);move(me,at[1]+4,at[2],at[3])
  n=#seats;run2(12);assert(#seats==n and field:status(s).goal=="Get back in the car with Gat",field:status(s).goal)
  mem[P0+G.P.VEHICLE],mem[me+G.P.VEHICLE]=ch,ch;run2(.5);assert(not s.wish and s.phase=="driving")
  -- Driving off without him.
  me=out("Gat","food");field:choices(s,w)[1][2]();run2(.2)
  at=s.wish.place.at;speed(0);go(at[1]+5,at[2],at[3]);run2(.3)
  mem[me+G.P.VEHICLE]=0;move(me,at[1]+4,at[2],at[3]);speed(20);go(at[1]+200,at[2],at[3])
  run2(12);assert(s.phase~="driving",s.phase)
  -- Somebody's corner: the route, a gun in his hand, and the game's own count.
  field=nil
  me=out("Gat","gang")
  assert(s.wish and s.wish.foe==1,"the block belongs to the Vice Kings");field:choices(s,w)[1][2]();run2(.5)
  assert(s.wish.stage=="act" and field.marked==s.wish.place.nav and field:status(s).goal=="Take out Vice Kings with Gat")
  assert(r(me+3697)&0x40~=0 and r(me+3548)~=0,"he does not just watch")
  mem[P0+G.P.VEHICLE],mem[me+G.P.VEHICLE]=0,0;speed(0);move(P0,-1000,0,-200);move(me,-998,0,-200)
  run2(20);assert(s.phase=="driving" and s.wish,"on foot as long as it takes")
  kills[12]=kills[12]+s.wish.need;run2(.5);assert(field:status(s).goal=="Get back in the car with Gat")
  mem[P0+G.P.VEHICLE],mem[me+G.P.VEHICLE]=ch,ch;run2(.5)
  assert(not s.wish and s.phase=="driving" and s.data.went.Gat.gang==1 and r(me+3697)&0x40==0,"over, and calm again")
  s:stop("x");field:clear(ctx,P0);world.stat=nil;world.minuteValue=600
 end
 -- Lin's car: parked and locked where she said, brought to Rim Jobs, gone in the dark.
 do
  local T=require("inner_theft")
  local locked={}
  package.loaded.car_theft={lock=function(o) locked[#locked+1]=o end}
  spot("shops_sr_city_$arena_mech_out",3000,0,-3000)
  local old=T.kinds.pick
  T.kinds.pick={pay=old.pay,cars={{"car_2dr_compact01","Jackrabbit"}},places={
   {name="in the Barrio",at={2000,0,2000,0},more={{2010,0,2000,0}}},{name="in the Red Light",at={-2000,0,-2000,0},more={}}}}
  local function fresh(lock)
   for h in pairs(F.our) do F.people.destroy(ctx,h) end
   mem[P0+G.P.VEHICLE],mem[P0+G.PARTY_COUNT]=ch,0;mem[P0+G.P.NOT_DRIVING]=0
   for g=0,4 do mem[P0+G.P.NOTORIETY+g*24]=0 end
   s,w=session(80);field=M.new(G,F,world,function() end);field:link(s)
   field.api.random=function() return 0 end
   s.data.theftJob={kind="pick",stage="go",model="car_2dr_compact01",car="Jackrabbit",place=1,locked=lock}
   speed(0);go(0,0,1500);walls={};locked={};dark=0
   run2(1)
  end
  fresh(true)
  local n=#voxels
  assert(field.marked and field.marked:sub(1,1)=="@" and field.bare[1]==2000,"the route leads to it")
  assert(field:status(s).goal=="Steal the Jackrabbit" and not field:outing(s),"an objective, no panel")
  local panel,_,goal=field:hud(s,function() return 10 end,"G",.1);assert(not panel and goal)
  go(1950,0,2060);run2(3)
  assert(#voxels==n+1 and voxels[n+1].kind==19 and locked[1]==voxels[n+1].o,"parked and locked")
  local v=voxels[n+1]
  run2(5);assert(#voxels==n+1,"one of it")
  mem[P0+G.P.VEHICLE]=0;move(P0,2002,0,2000);run2(.3);assert(s.data.theftJob.stage=="go")
  mem[P0+G.P.VEHICLE]=v.h;run2(.3)
  assert(s.data.theftJob.stage=="bring" and field.marked=="shops_sr_city_$arena_mech_out",tostring(field.marked))
  -- Out of it for a moment: back to the car. And nobody takes a stolen car in with the police behind it.
  mem[P0+G.P.VEHICLE]=0;run2(.3);assert(field:status(s).goal=="Get back in the Jackrabbit" and field.marked:sub(1,1)=="@")
  mem[P0+G.P.VEHICLE]=v.h;mem[P0+G.P.NOTORIETY+4*24]=2;move(P0,3001,0,-3000);move(v.o,3001,0,-3000);run2(.3)
  assert(field:status(s).goal=="Lose the cops first" and field:status(s).key=="cops")
  mem[P0+G.P.VEHICLE]=0;run2(.3);assert(s.data.theftJob,"not like this")
  mem[P0+G.P.NOTORIETY+4*24]=0;mem[P0+G.P.VEHICLE]=v.h;run2(.3);assert(field:status(s).goal=="Leave the car at Rim Jobs")
  local cash=r(P0+G.P.CASH)
  mem[P0+G.P.VEHICLE]=0;move(P0,3003,0,-3000);run2(4)
  assert(not s.data.theftJob and r(P0+G.P.CASH)-cash==old.pay and not alive(v.h),"gone, and paid")
  assert(field.marked==nil and s.data.jobDone["Lin.pick"]==1)
  -- Something stands on the first spot: the one beside it.
  fresh();n=#voxels;walls={{1997,2000,2003,2000}}
  go(1950,0,2060);run2(3);assert(#voxels==n+1 and fl[voxels[n+1].o+20]==2010 and #locked==0,"open when Locked Cars is off")
  -- Blown up.
  mem[P0+G.P.VEHICLE]=voxels[n+1].h;run2(.3);assert(s.data.theftJob.stage=="bring")
  mem[P0+G.P.VEHICLE]=0;mem[voxels[n+1].o+G.V.HP]=0;run2(.3);assert(not s.data.theftJob and #s.data.mail==1)
  -- Everything there is taken: it moved.
  fresh();n=#voxels;walls={{1990,2000,2020,2000}}
  go(1960,0,2035);run2(12);assert(#voxels==n and s.data.theftJob.place==2 and field.bare[1]==-2000,"somewhere else")
  assert(s.data.history[#s.data.history].text:find("Red Light"),s.data.history[#s.data.history].text)
  -- A mission takes the car away, not the job. Called off: the car goes once nobody looks.
  fresh();n=#voxels;go(1950,0,2060);run2(3);assert(#voxels==n+1)
  field:clear(ctx,P0);assert(not alive(voxels[n+1].h) and s.data.theftJob)
  run2(4);assert(#voxels==n+2,"there again afterwards")
  T.rows(s,w)[1][2]();go(1500,0,1500);run2(2);assert(not alive(voxels[n+2].h) and field.marked==nil)
  -- She waits at the church, also when the player was there a minute ago and met others.
  walls={}
  local function names() local o={};for _,q in ipairs(field.hall.group and field.hall.group.list or {}) do o[q.name]=true end;return o end
  do
   fresh();s.data.theftJob=nil
   local oldFloor,oldSeen=field.body.floor,field.hall.unseen
   field.body.floor=function(_,_,_,y) return y end
   field.hall.unseen=function() return true end
   mem[P0+G.P.VEHICLE]=0;go(-632,-3.6,-156);run2(8)
   assert(field.hall.group and field.hall.group.crib and (names().Gat or names().Lin))
   assert(#field.hall.V.people==1 and field.hall.V.people[1].rooted)
   go(-500,-3.6,-156);run2(3);assert(not field.hall.group)
   field.body.floor,field.hall.unseen=oldFloor,oldSeen
  end
  for seed=1,60 do
   fresh();s.data.theftJob=nil;s.data.storySeed=seed
   mem[P0+G.P.VEHICLE]=0;run2(5);go(-752,-2.1,-10);run2(6)
   if next(names()) and not names().Lin then break end
  end
  assert(next(names()) and not names().Lin,tostring(next(names())))
  s.data.awards["dome.half"],s.data.theftNext=true,0
  run2(2);assert(not s.data.theftJob,"not while the player stands there")
  go(-752,-2.1,-600);run2(2);assert(s.data.theftJob and s.data.theftJob.stage=="meet")
  go(-752,-2.1,-10);run2(6);assert(names().Lin,"she is there")
  T.kinds.pick=old;package.loaded.car_theft=nil;walls={}
  s:stop("x");field:clear(ctx,P0)
 end
 -- Work for the crew (inner_tasks.lua), out in the city.
 do
  local T=require("inner_tasks")
  local Words=require("inner_task_words")
  -- Seven of the game's shops: a name, doors, a clerk, a safe.
  local BASE=0x7000000
  mem[0x82832BE8],mem[0x82832BF0]=BASE,7
  local names={"Projects Liquor","Docks Liquor","Apartments Liquor","Red Light Liquor","Museum Liquor","Saint's Row Liquor","Truckyard Liquor"}
  local navs={"proj_liq_out","docks_liq_out","apart_liq_out","red_liquor_out","mus_liquor_out1","sr_liquor_out","truck_liq_out"}
  local inside={"proj_liq","docks_liq","apart_liq","red_liq","museum_liq","sr_liq","truck_liq"}
  local clerks={}
  for i,n in ipairs(names) do
   local rec,x,z=BASE+(i-1)*204,-4000+i*400,3000
   local text=0x7100000+i*64
   for k=1,#n do mem[text+k-1]=n:byte(k) end
   mem[rec+4],mem[rec+68]=text,1
   mem[rec+8],mem[rec+12]=0x7200000+i*64,2
   for k=0,1 do local m=0x7300000+i*1024+k*256;mem[0x7200000+i*64+k*4]=m;mem[m+156]=0x7400000+i*64+k*16 end
   local o=put(x,0,z+9);clerks[i]=o
   mem[rec+24]=0x7500000+i*256;mem[0x7500000+i*256+84]=o
   mem[rec+201]=0x10
   spot(S..navs[i],x,0,z)
   local q=0x7600000+i*0x1000
   for k,p in ipairs({{x+3,z+6},{x-3,z+7},{x,z+8}}) do local at=q+k*64;nav["theft_sr_city_$"..inside[i].."_npc00"..(k-1)]=at;fl[at+4],fl[at+8],fl[at+12]=p[1],0,p[2] end
  end
  spot("saintsrow_church_gps",-712.58,-4,84.96);spot(S.."proj_cloth_out",5000,0,-5000);spot(S.."arena_mech_out",3000,0,-3000)
  local owner=hoods.owner
  hoods.owner=function(x) return x==-3600 and 3 or x==-3200 and 5 or 1 end
  local function start(task)
   for h in pairs(F.our) do F.people.destroy(ctx,h) end
   F.guards_joining={};mem[P0+G.P.VEHICLE],mem[P0+G.PARTY_COUNT]=0,0;mem[P0+G.P.NOT_DRIVING]=0
   for g=0,4 do mem[P0+G.P.NOTORIETY+g*24]=0 end
   s,w=session(80);s.data.contacts={Gat=80,Dex=80,Troy=80,Julius=80,Aisha=80}
   field=M.new(G,F,world,function() end);field:link(s)
   field.api.random=function() return .4 end
   speed(0);move(P0,0,0,-3000);walls={};dark=0
   run2(.5)
   if task then task.stage=task.stage or "go";task.time,task.team=0,task.team or 0;s.task=task end
  end
  start();run2(20)
  local c=assert(w.tasks,"what there is");assert(#c.stores==7 and c.room==3 and #c.rivals==3 and #c.check==7)
  local own={};for _,v in ipairs(c.stores) do own[v.owner]=(own[v.owner] or 0)+1;assert(v.name:find("^the liquor store")) end
  assert(own.ours==5 and own[0]==1 and own[2]==1)
  assert(#c.turf>0 and c.turf[1].owner~="ours")
  local police;for _,v in ipairs(c.stash) do police=police or v.police end;assert(police,"the ones by the station")
  -- Robbed already today: not asked for.
  mem[BASE+201]=0x14;run2(12);for _,v in ipairs(w.tasks.stores) do assert(v.id~="proj_liq_out") end;mem[BASE+201]=0x10
  -- Off a corner: they stand there, marked, and it is over when they are down.
  start({name="Dex",kind="turf",foe=0,where="in the Barrio",place={at={6000,0,6000},label="the Barrio"}})
  run2(1);assert(field.marked and field.marked:sub(1,1)=="@" and field.bare[1]==6000)
  move(P0,6070,0,6000);run2(2)
  local crowd=assert(field.tasks.crowd);assert(#crowd>=3 and #crowd<=5)
  for _,h in ipairs(crowd) do assert(marks.world[h] and r(field.jobs:object(h)+3548)~=0,"marked, armed") end
  local n=#orders;mem[P0+G.P.NOTORIETY]=0
  local function ready() for _,h in ipairs(crowd) do mem[field.jobs:object(h)+216]=0x4000 end end
  ready();move(P0,6020,0,6000);run2(1);assert(s.task.stage=="fight" and field:status(s).count==#crowd.." left" and not field:status(s).bare)
  assert(#orders>n,"they shoot first");local heat=r(P0+G.P.NOTORIETY);assert(heat==2 or heat==3,"and their gang is after the player: "..heat)
  ;assert(field:hud(s,function() return 10 end),"a panel with how many are left")
  local cash=r(P0+G.P.CASH)
  for _,h in ipairs(crowd) do fl[field.jobs:object(h)+1912]=0 end;run2(.5)
  assert(not s.task and r(P0+G.P.CASH)>cash and not next(marks.world))
  -- Nobody appears out of thin air: they are made where the player does not look, wait there, and join when the player
  -- comes to them.
  do
   local lit=field
   start({name="Julius",kind="turf",foe=0,team=2,where="in the Barrio",place={at={6000,0,6000},label="the Barrio"}})
   move(P0,-740,-2.05,86)
   local seen=0
   field.hall.unseen=function(_,_,_,x) if x>-725 then seen=seen+1;return false end;return true end
   local flat0=field.body.floor;field.body.floor=function(_,_,_,y) return y end
   run2(6)
   assert(#field.tasks.team==2,"two of them "..#field.tasks.team)
   for i,m in ipairs(field.tasks.team) do
    local o=field.jobs:object(m.h);local x,z=fl[o+20],fl[o+28]
    assert(x<=-725 and math.sqrt((x+740)^2+(z-86)^2)>8,"away from the player, where nobody looks: "..x.." "..z)
    assert(r(o+4128)==0 and m.wait,"they wait")
   end
   assert(#F.guards_joining==0 and seen>0,"nobody has joined yet")
   assert(w.task.waiting==2 and field:status(s).goal=="Meet the crew outside" and field.bare,"the player is told where")
   run2(20);assert(#field.tasks.team==2 and s.task,"however long it takes")
   local o=field.jobs:object(field.tasks.team[1].h)
   move(P0,fl[o+20]+3,fl[o+24],fl[o+28]);run2(1)
   assert(#F.guards_joining==2,"now they come along");join();run2(.5)
   assert(w.task.team==2 and w.task.alive==2 and not w.task.waiting and field:status(s).goal~="Meet the crew outside")
   s.task=nil;run2(.3);field.hall.unseen=nil
   -- Everybody can see every place: they are not made at all, and the job goes on without them.
   start({name="Julius",kind="turf",foe=0,team=2,where="in the Barrio",place={at={6000,0,6000},label="the Barrio"}})
   field.hall.unseen=function() return false end
   run2(16);assert(#field.tasks.team==0 and s.task and field:status(s).goal~="Meet the crew outside")
   s.task=nil;run2(.3);field.hall.unseen=nil
  end
  -- Three Saints along. Whoever goes down stays down.
  local quick=require("inner_task_field").meet;require("inner_task_field").meet=1e9
  start({name="Julius",kind="hold",id="barrio_stronghold",foe=0,team=3})
  run2(4,function() if #F.guards_joining>0 then join() end end)
  assert(w.task.team==3 and w.task.alive==3,tostring(w.task.team))
  local one=field.jobs:object(field.tasks.team[1].h)
  mem[one+2996]=1;run2(.3);assert(fl[one+1912]==0 and w.task.alive==2 and w.task.team==3)
  fl[field.jobs:object(field.tasks.team[2].h)+1912]=0;kill(field.tasks.team[2].h);run2(.3);assert(w.task.alive==1,"also when the game took the body away")
  -- Sent home by the player: they are nobody's loss.
  local three=field.tasks.team[3];mem[field.jobs:object(three.h)+4128]=0;run2(.3);kill(three.h);run2(.3)
  assert(w.task.team==2 and w.task.alive==0)
  -- On the way into the stronghold the church empties. That does not call it off, switching the mod off does.
  field:clear(ctx,P0);assert(s.task)
  field:stop();assert(not s.task);run2(.3)
  -- Already without health when they go down, as the game does it: still nobody to help up.
  start({name="Julius",kind="hold",id="barrio_stronghold",foe=0,team=1})
  run2(2,function() if #F.guards_joining>0 then join() end end)
  one=field.jobs:object(field.tasks.team[1].h);fl[one+1912]=0;mem[one+2996]=1;local ended=calls[0x824470D0];run2(.5)
  assert(calls[0x824470D0]==ended+1,"once");field:stop();run2(.3);require("inner_task_field").meet=quick
  -- Asked in person at the church, and the talk is over once the answer is yes.
  start();run2(20);move(P0,-740,-2.05,86)
  do
   local o,h=put(-740,-2.05,85,defs["TS_B_M_Dex-01"] or 0)
   field.crew.list={{id="crewD",name="Dex",kind="guest",phase="placed",handle=h,time=0,look=1}};F.our[h]=true
   local page=require("inner_contacts").page(s,w,function() return true end,"Dex",true,field)
   local ask=require("inner_playa").say("task_ask",s:level("Dex"))
   local function press(label) for _,row in ipairs(page.rows) do if row.label==label then row.run();return true end end end
   if not press(ask) then assert(press(require("inner_playa").say("work_talk",s:level("Dex"))));assert(press(ask),"among the work") end
   assert(#page.rows==3 and s.taskAsk,"yes, what, no, and nothing else")
   assert(page.rows[1].label==require("inner_playa").say("work_yes",s:level("Dex")));page.rows[1].run()
   assert(s.task and page.close_after)
   field.crew.list={};kill(h);F.our[h]=nil;field:stop();run2(.3)
  end
  -- A robbery counts when the money from the safe is picked up, in the right store.
  local rec=BASE+204
  local function store(i) return {id=navs[i],name="the liquor store by the Docks",at={-4000+i*400,0,3000}} end
  start({name="Gat",kind="rob",stores={store(2),store(3),store(1)},next=1,dark=0,left=600})
  local priorRandom,priorAlarm=field.api.random,alarms
  field.api.random=function()return 0 end
  run2(1);assert(field.bare[1]==-3200)
  mem[P0+20984]=rec;run2(.5);mem[P0+G.P.CASH]=r(P0+G.P.CASH)+50;run2(.3);assert(s.task.next==1,"money alone is nothing")
  mem[rec+201]=0x14;run2(1);assert(s.task.next==1,"open, but it lies on the floor")
  mem[P0+G.P.CASH]=r(P0+G.P.CASH)+150;run2(.3);assert(s.task.next==2 and field:status(s).count:find("1/3"))
  assert(alarms==priorAlarm+1);field.api.random=priorRandom
  -- The register of another store counts for nothing, however late.
  move(P0,-3200,0,3000);mem[P0+20984]=rec;run2(.3)
  mem[P0+20984]=0;move(P0,-3200,0,2000);mem[P0+G.P.CASH]=r(P0+G.P.CASH)+500;run2(1);assert(s.task.next==2,"somewhere else")
  -- In any order.
  local third=BASE;mem[P0+20984]=third;run2(.3);mem[third+201]=0x14;run2(.3);mem[P0+20984]=0;mem[P0+G.P.CASH]=r(P0+G.P.CASH)+99;run2(.3)
  assert(s.task.next==3 and s.task.stores[3].id==navs[3])
  -- At night there are goods in it and no money: open is robbed, and the money is ours to pay.
  local last=BASE+2*204;local minute=field.world.minute;field.world.minute=function() return 60 end
  move(P0,-2800,0,3000);mem[P0+20984]=last;run2(.5);local had=r(P0+G.P.CASH);mem[last+201]=0x14;run2(.5)
  assert(not s.task and r(P0+G.P.CASH)>had,"three of three");field.world.minute=minute;mem[last+201]=0x10;mem[P0+20984]=0
  mem[rec+201],mem[third+201]=0x10,0x10
  s.task=nil
  -- Trouble in a store: outside with the door open, inside with the alarm, and one where it is too late.
  local function check(scene,i)
   shopDoors,alarms={},0
   start({name="Julius",kind="check",foe=1,scene=scene,where="by the Docks",place={id=navs[i],name="the liquor store by the Docks",at={-4000+i*400,0,3000}}})
   move(P0,-4000+i*400,0,2930);run2(2)
   local d=0;for _ in pairs(shopDoors) do d=d+1 end;assert(d==2,"the doors stand open")
   crowd=assert(field.tasks.crowd);assert(#crowd>=3)
   local ins=0;for _,h in ipairs(crowd) do if fl[field.jobs:object(h)+28]>=3005 then ins=ins+1 end end
   return ins
  end
  local ins=check("outside",2);assert(ins<#crowd and alarms==0)
  ins=check("inside",3);assert(ins==#crowd)
  ready();n=#orders;move(P0,-2800,0,2975);run2(1);assert(alarms==1 and #orders>n,"somebody in there is being hit");run2(3);assert(alarms==1)
  ins=check("dead",4);assert(ins==#crowd and fl[clerks[4]+1912]==0 and fl[clerks[3]+1912]>0,"the clerk was dead before")
  walkers={};move(P0,-2400,0,2980);run2(1);assert(next(walkers),"on their way out")
  for _,h in ipairs(crowd) do fl[field.jobs:object(h)+1912]=0 end;run2(.5);assert(not s.task)
  -- A truck full of something.
  start({name="Dex",kind="stash",foe=0,car="truck",model="truck_2dr_mover01",to=T.to.Dex,where="in the Barrio",place={at={7000,0,7000,0},where="in the Barrio",foe=0}})
  n=#voxels;move(P0,6940,0,7000);run2(3);assert(#voxels==n+1 and voxels[n+1].kind==21);local v=voxels[n+1]
  assert(field.tasks.crowd and #field.tasks.crowd>=1,"somebody watches it")
  assert(marks.pins[field.tasks.car.handle]==66,"the car is on the map")
  mem[P0+G.P.VEHICLE]=v.h;run2(.3);assert(s.task.stage=="bring" and field.bare[1]==5000 and not next(marks.pins),"no pin on the car the player sits in")
  move(P0,5001,0,-5000);move(v.o,5001,0,-5000);run2(.3);assert(field:status(s).goal=="Get out of the truck")
  mem[P0+G.P.VEHICLE]=0;move(P0,5004,0,-5000);run2(4);assert(not s.task and not alive(v.h),"taken in, in the dark")
  -- Troy drives, says it, lets the player out and is gone.
  start({name="Troy",kind="stash",police=true,ride=true,leaves=true,stage="car",car="car",model="car_4dr_luxury01",to=T.to.Troy,where="in the Barrio",place={at={7000,0,7000,0},where="in the Barrio",police=true}})
  local o,h=put(-740,-2.05,85,defs["TS_W_M_Troy-01"] or 0)
  field.crew.list={{id="crewT",name="Troy",kind="guest",phase="placed",handle=h,time=0,look=1}};F.our[h]=true
  move(P0,-738,-2.05,85);local seatsBefore,routes=#seats,#routesDriven
  run2(1);assert(#seats==seatsBefore,"what was said is heard first");run2(6);assert(#seats==seatsBefore+2 and seats[#seats-1].n==0 and seats[#seats-1].o==o and seats[#seats].n==1 and seats[#seats].o==P0,"he drives")
  local ride=seats[#seats].c
  assert(s.task.stage=="riding" and #routesDriven>routes and routesDriven[#routesDriven].car==ride and routesDriven[#routesDriven].to[1]==7000)
  move(ride,6990,0,7000);move(P0,6990,0,7000);move(o,6990,0,7000);run2(.5)
  assert(s.task.stage=="out" and field.word.who=="Troy");routes=#routesDriven
  mem[P0+G.P.VEHICLE]=0;run2(1);assert(s.task.stage=="go" and #routesDriven==routes+1 and field.crew:get("crewT").phase=="leaving","he drives off and is let go")
  -- The police want it back.
  field.tasks:leave();s.task=nil;field:clear(ctx,P0)
  assert(not field.tasks.crowd and #field.tasks.team==0)
  hoods.owner=owner;mem[0x82832BF0]=0;mem[P0+20984]=0
 end
 G.script=oldScript
 mem[P0+G.P.VEHICLE]=0
end
print("calls, ride, Rim Jobs, church, cleanup passed")
do
 local function measure(_,v) return #v*9 end
 for _,score in ipairs({0,50,100,130}) do
  local h=field:hud({phase="driving",score=score,elapsed=30},measure,"G")
  local at={};for _,o in ipairs(h) do at[o.text or o.image]=o end
  assert(at["CRUISIN' (LIN)"].font=="giant" and at["2:00"] and at.act_ico_saints)
  assert(at.hud_act_bar_bg.w==150)
  if score==0 then assert(not at.hud_act_bar_fill) else
   assert(math.abs(at.hud_act_bar_fill.w-math.min(150,score*1.5))<=1 and math.abs(at.hud_act_bar_fill.part[3]/205-at.hud_act_bar_fill.w/150)<.001)
  end
 end
 local seen;for _,o in ipairs(field:hud({phase="rim_find"},measure,"G")) do seen=seen or o.text=="FAVOR (LIN)" end;assert(seen)
end
-- The whole thing from the menu's update: link, mission events for others than Lin, a visit.
local ids={"tss01","tss02","tss03","tss04","tss05","vk01","vk02","vk04a","vk05","vk07","lc01","lc02","lc03","lc07","wr01","wr02","wr03","wr04","wr05","wr06","wr07","wr08","wr09"}
mem[0x82B31084]=#ids
local bit,rec={},{}
for i,id in ipairs(ids) do
 local a=0x82B313A8+(i-1)*100;rec[id]=a
 mem[a]=0x9000+i;for j=1,#id do mem[a+3+j]=id:byte(j) end
 mem[0x82B31088+(i-1)*8]=0x9000+i;bit[id]=0x82B31088+(i-1)*8+4
end
for _,id in ipairs({"tss01","tss02","lc01","wr01"}) do mem[bit[id]]=0xC0 end
mem[bit.lc02]=0x80
local hooks={}
G.hook=function(a,f) hooks[a]=f;return true end
wml.setting=function(k,v) if k=="inner_solo_pilot" then return true end;return v end
local logs={}
wml.log=function(t) logs[#logs+1]=t end
wml.mod_folder=os.getenv("TEMP");os.remove(wml.mod_folder.."/inner_circle.txt")
-- The session before this one ended inside a call.
do local f=assert(io.open(wml.mod_folder.."/inner_guard.txt","wb"));f:write("build "..require("inner_probe").version.."\ntrying car\n");f:close() end
local pages={}
package.loaded.menu={parse_combo=function() return 0x200,4 end,show_page=function(_,tab,make) pages[#pages+1]=make();return true end}
package.loaded.loadout.button_text=function() return "G" end
local quiet
local ui={hush=function(m) quiet=m end,sound=function() end,width=function(_,_,t) return #t*9 end,bounds=function() return {340,560,940,640} end};package.loaded.gameui=ui
F.enabled,F.items,F.categories,F.on=true,{},{},function() return false end
for h in pairs(F.our) do if alive(h) then kill(h) end;F.our[h]=nil end
mem[0x8309ABEC]=P0;mem[0x8309AC54]=P0
mem[0x827E6980]=0xFFFFFFFF
mem[0x82B2FD94]=0xA00000;mem[0xA00000]=0
mem[G.MULTIPLAYER]=0
local menu=require("inner_menu");menu.install(F);menu.phoneOption.v=false
F.items.inner_enabled.v=true
local clock=1000
local menuOpen=false
local function tick(seconds) for _=1,math.ceil(seconds*10) do clock=clock+100;mem[0x827AA6E0]=clock;menu.tick(menuOpen,ctx) end end
local function hook(a,regs,after) hooks[a]({r=function(_,n) return regs and regs[n] or 0 end,call_original=function() if after then after() end end}) end
move(P0,0,0,0);mem[P0+G.P.NOT_DRIVING]=1
tick(3)
local function has(t) for _,l in ipairs(logs) do if l:find(t,1,true) then return true end end end
-- A save is loaded: the session links by itself once the game is free.
mem[0xA00000]=0x111;hook(0x82208C48);tick(4)
assert(has("[IC] linked 00000111"),table.concat(logs,"\n"))
-- The player hears about it once, and nobody else's message is lost over it.
do
 local cards,up={},nil
 for _=1,600 do
  tick(.1)
  local text
  if ui.message then text="";for _,op in ipairs(ui.message) do if op.text then text=text.." "..op.text end end end
  if text and text~=up then cards[#cards+1]=text end
  up=text
 end
 local told=0
 for _,c in ipairs(cards) do if c:find("The game closed while",1,true) then told=told+1;assert(c:find("INNER CIRCLE",1,true),c) end end
 assert(told==1 and #cards>=1,told.." of "..#cards)
end
os.remove(wml.mod_folder.."/inner_guard.txt")
local function record() mem[0x82B2FC28]=0xB00000;hook(0x82207428) end
local function rows() local out={} for _,r in ipairs(F.items.inner_circle.open().rows) do out[r.label]=r end return out end
-- Lin's first invitation is waiting for an answer.
do
 local page=rows()["The Crew"].open();assert(page.title=="The Crew" and #page.rows>=1 and page.rows[1].open().rows[1].label:find("^Trust: Level"))
end
menu.phoneOption.v=false
local contacts=rows()["Contacts"].open()
assert(contacts.title=="Lin" and contacts.rows[4].label=="Leave It There" and contacts.rows[4].run())
contacts=rows()["Contacts"].open()
local names={} for _,r in ipairs(contacts.rows) do names[r.label]=r end
assert(names.Lin and names.Gat and names.Dex and names.Troy and names.Julius and not names.Aisha)
-- The phone through the menu's own update: out, crowded frames, keys, put away, a mission.
do
 assert(menu.phoneOption.v==false and menu.phonePad(0x20,false)==0,"nothing without the phone")
 local crowded,down=false,nil
 local taken={}
 ui.ready=function() return true end
 local heard={}
 ui.sound=function(_,n) heard[#heard+1]=n end
 ui.bitmap=function() return 1 end
 ui.bitmap_ready=function() return true end
 ui.room=function() return not crowded end
 local oldKey,oldTake=wml.key_pressed,wml.take_key
 wml.key_pressed=function(k) return k==down end
 wml.take_key=function(k,on) taken[k]=on or nil end
 local function press(k) down=k;tick(.1);down=nil end
 local function shell() return ui.message and ui.message[1].image=="phone_base" and ui.message end
 local function says(t) for _,op in ipairs(shell() or {}) do if op.text==t then return true end end return false end
 menu.phoneOption.v=true
 for _=1,300 do tick(.1);if not ui.message then break end end
 tick(.1);assert(not ui.message)
 -- A text that comes in rings, once. (No DLL here, so it is the game's own sound.)
 -- The module keeps its bridge to itself, so it is looked up from the function that uses it.
 local live
 for i=1,60 do
  local n,v=debug.getupvalue(menu.tick,i)
  if n=="bridge" then live=v.live end
 end
 assert(live and live.s,"a session to text")
 heard={};local h=live.s.data.history
 h[#h+1]={who="Lin",text="You around?",id="ring"};live.card:push("Lin","You around?")
 for _=1,5 do tick(.1) end
 assert(#heard==1 and heard[1]=="popup" and not ui.message,"a text rings, and is not written on the screen")
 local function notes(t) for _,op in ipairs(ui.alert or {}) do if op.text==t then return true end end return false end
 assert(notes("NEW MESSAGE") and not notes("Lin"),"and the notification comes in with it")
 menuOpen=true;tick(.2);assert(not ui.alert);menuOpen=false;tick(.2);assert(notes("NEW MESSAGE"),"it waits behind the menu")
 for _=1,300 do tick(.1);if not ui.message and not ui.alert then break end end
 assert(#heard==1 and not ui.alert,"it goes by itself")
 h[#h+1]={who="Gat",text="Yo.",id="ring2"};live.card:push("Gat","Yo.");tick(1)
 assert(notes("2 UNREAD MESSAGES") and not notes("Gat and Lin"))
 h[#h].read=true;h[#h-1].read=true;tick(1);assert(not ui.alert,"read: nothing to tell")
 for _=1,300 do tick(.1);if not ui.message then break end end
 -- What is said to your face has no phone in it: words under the picture, no ring. The old box is only for the mod itself.
 h[#h+1]={who="Lin",text="Nice jacket.",id="said",channel="in person"};live.card:push("Lin","Nice jacket.");heard={};tick(1)
 local function under(t) for _,op in ipairs(ui.talk or {}) do if op.text and op.text:find(t,1,true) then return true end end return false end
 assert(not ui.message and under("Nice jacket.") and not ui.alert and #heard==0,"said, not texted")
 -- Somebody is on the way, and somebody else writes: still a text (clip 4 of 2026-12-25).
 for _=1,100 do tick(.1) end
 local was=live.s.phase;live.s.phase="dialing"
 h[#h+1]={who="Dex",text="Go race.",id="ring4"};live.card:push("Dex","Go race.");tick(.1)
 assert(not ui.message and not under("Go race."),"no box for a text");live.s.phase=was;h[#h].read=true;tick(.1)
 for _=1,300 do tick(.1);if not ui.message then break end end
 h[#h+1]={who="Dex",text="Call me.",id="ring3"};live.card:push("Dex","Call me.");tick(1);assert(notes("NEW MESSAGE"))
 press("F7");tick(1);assert(shell() and not ui.alert,"the phone takes its place");press("F7");tick(1)
 h[#h].read=true;tick(.1);for _=1,300 do if not ui.message then break end tick(.1) end
 press("F7");assert(shell() and taken.ENTER,"the phone comes out and has the keys")
 -- A call on foot keeps the map. In a car, or without a call, everything stays.
 do
  local phone
  for i=1,99 do local n,v=debug.getupvalue(menu.phonePad,i);if n=="handset" then phone=v end end
  assert(phone and quiet==nil)
  local G=require("game")
  local view,object=phone.view,G.vehicle_object
  M_call={left="",right="",rows={}};for k,v in pairs(view) do M_call[k]=v end;M_call.call={left=9};phone.view=M_call
  local frame=phone.frame;phone.frame=function(...) return {{text="call"}} end
  tick(.1);assert(quiet=="map",tostring(quiet))
  G.vehicle_object=function() return 1 end;tick(.1);assert(quiet==nil,"driving")
  G.vehicle_object=object;tick(.1);assert(quiet=="map")
  phone.frame,phone.view,M_call=frame,view,nil;tick(.1);assert(quiet==nil)
 end
 tick(.5);assert(says("HOME") and says("Contacts"))
 crowded=true;tick(.3);assert(not ui.message and taken.ENTER)
 crowded=false;tick(.1);assert(says("HOME"),"a crowded moment does not put it away")
 press("ENTER");assert(says("CONTACTS"));press("ENTER");press("BACKSPACE");assert(says("CONTACTS"))
 press("BACKSPACE");assert(says("HOME"))
 press("F7");assert(shell() and not taken.ENTER and menu.phonePad(1,false)==0,"it slides out, the keys are free")
 menu.phonePad(0,false)
 tick(1);assert(not ui.message)
 assert(menu.phonePad(0x20,false)==0x20);tick(.1);menu.phonePad(0,false);assert(shell(),"and with the controller")
 crowded=true;tick(3.2);crowded=false;tick(.1);assert(not shell() and not taken.ENTER,"a crowded second does")
 -- It asks for the room it needs, not for six times as much: with the car at speed the game's own HUD is full.
 do
  local asked
  ui.room=function(n) asked=n;return n<=60 end
  press("F7");tick(1);assert(shell() and says("HOME") and asked<=60,tostring(asked));press("F7");tick(1)
  ui.room=function() return not crowded end
 end
 -- Behind the wheel, with somebody in the car, and while somebody is on the way.
 do
  local s=live.s
  local step=s.step;s.step=function() end
  for _,phase in ipairs({"driving","dropoff","dialing","pickup"}) do
   s:begin(phase);s.rider=phase~="dialing" and "Gat" or nil;s.rideQ={text="?",say={"a","b","c"},at=0,key="x",level=1,best=1};s.elapsed,s.score=1,50
   press("F7")
   for _,l in ipairs(logs) do assert(not l:find("live disabled",1,true),l) end
   assert(shell(),phase);tick(1);assert(says("HOME"),phase);press("F7");tick(1);assert(not shell())
  end
  s.step=step;s.rideQ=nil;s:stop("x")
 end
 -- In a mission it is there to read what came in. Nobody is called from there, and a scene puts it away.
 do
  h[#h+1]={who="Dex",text="Read this one.",id="late"}
  mem[0x82B3106C]=0xE00000;mem[0xE00000+44]=1;tick(.5)
  press("F7");tick(1);assert(shell() and says("HOME"),"in a mission")
  press("ENTER");tick(.2);assert(says("CONTACTS") and not says("Gat"));press("BACKSPACE");tick(.2)
  press("DOWN");press("ENTER");tick(.2);press("ENTER");tick(.3)
  local seen for _,op in ipairs(shell() or {}) do seen=seen or op.text and op.text:find("Read this",1,true) end
  assert(seen and h[#h].read,"the text can be read")
  local G=require("game");local scene=G.in_cutscene;G.in_cutscene=function() return true end;tick(.3);assert(not shell(),"not in a scene");G.in_cutscene=scene
  mem[0x82B3106C]=0;tick(.5)
 end
 -- Who came along stays when a stronghold is over, and goes when a mission is (2.6.183).
 do
  local field,bridge
  for i=1,99 do local n,v=debug.getupvalue(menu.tick,i);if n=="bridge" then bridge=v elseif n=="field" then field=v end end
  local left=0
  local clear,list=field.clear,field.crew.list
  field.clear=function() left=left+1 end
  field.crew.list={{id=999,name="Gat",kind="call",phase="with"}}
  local step=field.crew.tick;field.crew.tick=function() end
  local function over(kind,state)
   left=0
   mem[0x82B3106C]=0xE00000;mem[0xE00000+44]=kind;mem[0x82B31080]=0;tick(.3)
   local before=left
   mem[0x82B3106C]=0;mem[0x82B31080]=state;tick(.4);mem[0x82B31080]=0;tick(.3)
   return before,left
  end
  local a,b=over(1,2);assert(a==0 and b==0,"a stronghold: "..a.." "..b)
  a,b=over(0,2);assert(a>0,"a mission")
  field.clear,field.crew.list,field.crew.tick=clear,list,step
  -- Called for help in the middle of one: he is made behind the player, without a black screen, and stays afterwards.
  local Backup=require("inner_backup")
  local s,w=bridge.live.s,bridge.live.w
  local running,level,on,at="projects_police",s.level,field.world.running,{G.vec(P0+20)}
  field.world.running=function() return running end
  s.level=function(_,n) return n=="Gat" and 4 or 2 end
  w.known.Gat,w.vk04a=true,"unstarted"
  assert(#field.crew.list==0 and not Backup.can(field,s,w,"Gat",nil))
  mem[0x82B3106C]=0xE00000;mem[0xE00000+44]=1;tick(1)
  local id=Backup.on(field.world);assert(id=="projects_police")
  local pg=Backup.page(field,s,w,id)
  assert(#pg.rows==1 and pg.rows[1].call=="Gat",tostring(pg.rows[1].label))
  local dark=0;local start=field.screen.start;field.screen.start=function(...) dark=dark+1;return start(...) end
  local c=assert(Backup.start(field,s,w,"Gat",id));assert(not c.over and #c:rows()==2)
  fl[G.CAMERA+104],fl[G.CAMERA+112]=0,1
  c:rows()[1].run();assert(c.over and #field.crew.list==1 and not Backup.can(field,s,w,"Gat",id))
  local a=field.crew.list[1]
  local disabled=field.guard.off.car
  field.guard.off.car="disabled"
  for _=1,150 do tick(.1) end
  assert(a.phase=="wanted" and not a.handle and not a.transport)
  field.guard.off.car=nil
  for _=1,300 do
   if #F.guards_joining>0 then join() end
   if a.phase=="with" then break end
   tick(.1)
   if a.phase=="enroute" and a.nextRoute and a.transport then
    local car=field.voxel:object(a.transport)
    local dest=routesDriven[#routesDriven].to
    move(car,table.unpack(dest));move(field.crew:object(a.id),table.unpack(dest))
   end
  end

  assert(a.phase=="with" and a.backup==id and dark==0 and a.exitAt and not a.transport,a.phase)
  local o=field.crew:object(a.id)
  assert(fl[o+28]<fl[P0+28]-2,"behind the camera")
  tick(2);assert(field.crew.list[1]==a,"nothing sends him home in the middle of it")
  running=nil;mem[0x82B3106C]=0;mem[0x82B31080]=2;tick(3);assert(field.crew.list[1]==a,"nor at the end")
  mem[0x82B31080]=0;tick(1);assert(field.crew.list[1]==a and not a.backup,"from here on like anybody who came along")
  -- A story mission of its own sends him home. One that he was called during does not, until the next follows at once.
  running="lc03";mem[0x82B3106C]=0xE00000;mem[0xE00000+44]=0;tick(1);assert(#field.crew.list==0,"a new mission")
  s.data.owed={Dex=true};assert(not Backup.can(field,s,w,"Julius","lc03") and Backup.can(field,s,w,"Dex","lc03") and not Backup.can(field,s,w,"Dex","lc06"))
  local was=field.crew.seen;field.crew.seen={Dex=true};assert(not Backup.can(field,s,w,"Dex","lc03"),"he is out there already");field.crew.seen={}
  c=Backup.start(field,s,w,"Dex","lc03");c:rows()[1].run();a=field.crew.list[1]
  for _=1,300 do
   if #F.guards_joining>0 then join() end
   if a.phase=="with" then break end
   tick(.1)
   if a.phase=="enroute" and a.nextRoute and a.transport then
    local car=field.voxel:object(a.transport)
    local dest=routesDriven[#routesDriven].to
    move(car,table.unpack(dest));move(field.crew:object(a.id),table.unpack(dest))
   end
  end
  tick(.2);assert(a.phase=="with" and not s.data.owed.Dex,"what was owed is spent when he is there")
  running=nil;mem[0x82B3106C]=0;mem[0x82B31080]=10;tick(.5);assert(#field.crew.list==0,"the next mission has its own people")
  mem[0x82B31080]=0;tick(.5)
  -- The mission brings in its own one: ours makes room.
  running="lc03";mem[0x82B3106C]=0xE00000;s.data.owed={Dex=true};field.crew.seen={}
  tick(1);c=Backup.start(field,s,w,"Dex","lc03");c:rows()[1].run();a=field.crew.list[1]
  for _=1,300 do
   if #F.guards_joining>0 then join() end
   if a.phase=="with" then break end
   tick(.1)
   if a.phase=="enroute" and a.nextRoute and a.transport then
    local car=field.voxel:object(a.transport)
    local dest=routesDriven[#routesDriven].to
    move(car,table.unpack(dest));move(field.crew:object(a.id),table.unpack(dest))
   end
  end
  a.double=true;tick(.2);assert(#field.crew.list==0,"one of him is enough")
  field.guard.off.car=disabled
  field.screen.start,field.world.running,s.level,s.data.owed=start,on,level,nil
  running=nil;mem[0x82B3106C]=0;mem[P0+G.PARTY_COUNT]=0;tick(1)
  field.crew.seen=was
  move(P0,at[1],at[2],at[3])
 end
 -- No punching while somebody is talked to, and the hands are free again afterwards.
 do
  local D=require("inner_dialog")
  local was=D.page
  D.page={rows={}};assert(menu.pad(0)&0x30000==0x30000,"the triggers are held back")
  D.page=was;if not was then assert(menu.pad(0)&0x30000==0) end
 end
 press("F7");assert(shell())
 menuOpen=true;tick(.1);assert(not shell());menuOpen=false;tick(.2);assert(not shell(),"the menu puts it away")
 menu.phoneOption.v=false
 wml.key_pressed,wml.take_key=oldKey,oldTake
 assert(not has("[IC phone] unavailable") and not has("notification off"))
end
-- LC02 is quit at the garage. Dex or Troy says so, and only one of them.
local function script(address,args)
 local L,base=0xC00000,0xC10000
 mem[L+12],mem[L+8]=base,base+#args*8
 for i,v in ipairs(args) do
  local at=base+(i-1)*8
  if type(v)=="string" then
   mem[at],mem[at+4]=4,0xC20000+i*0x100
   for j=1,#v+1 do mem[0xC20000+i*0x100+15+j]=v:byte(j) or 0 end
  else mem[at],mem[at+4]=3,string.unpack(">I4",string.pack(">f",v)) end
 end
 return {[3]=L}
end
local function begin(id) hook(0x82212728,nil,function() mem[0x82B3106C]=rec[id];mem[0x82B31080]=0 end);tick(1) end
local function finish(won) hook(0x82212BB0,{[4]=won and 1 or 0},function() mem[0x82B3106C]=0 end) end
begin("lc02")
hook(0x824D2E88,script(nil,{"lc02_goto_garage",1}))
hook(0x822101D8,{[3]=1});mem[0x82B30F3A]=1;finish(false)
tick(2);assert(not ui.message,"the retry screen has not been answered")
hook(0x82211FC0,{[3]=0});mem[0x82B30F3A]=0
local card
for _=1,200 do tick(.1);card=card or ui.message end
if not card then for _,l in ipairs(logs) do io.write(l,"\n") end end
assert(card,"a card is shown")
local who=card[4].text
print("lc02 quit card: "..tostring(who))
tick(20)
-- LC02 won: finished in the table, and Dex speaks once.
begin("lc02");finish(true);mem[bit.lc02]=0xC0;tick(6)
local h=rows()["Message Log"].open();assert(h)
record()
-- A mission takes over while a guest or companion is out: nobody of ours stays.
move(P0,-732,-2.1,20);tick(1)
C.roster=function() return {{name="Julius",at="pulpit",place="main hall"}} end
world=nil
mem[0x82B2EF30]=2006;mem[0x82B2EF32]=5;mem[0x82B2EF33]=9;mem[0x82B2EF34]=12
tick(12)
local out=0;for _ in pairs(F.our) do out=out+1 end;assert(out==1,"one guest at the church: "..out)
local gh=next(F.our);local go=mem[G.OBJECTS+12+(gh&0xFFFF)*16]
move(P0,fl[go+20]+1,-2.1,fl[go+28]);tick(.3)
do local ok;for _,op in ipairs(ui.talk or {}) do ok=ok or op.text=="JULIUS" end;assert(ok and not ui.task,"the prompt shows") end
-- Behind the menu there is no prompt, and it comes back.
menuOpen=true;tick(.2);assert(not ui.talk);menuOpen=false;tick(.3);assert(ui.talk)
assert(menu.pad(0x204)==4 and menu.pad(0x204)==4 and menu.pad(0)==0)
tick(.1)
do
 -- The talk is a box in the game, not the mod's menu. The D-pad moves, A answers, B leaves.
 local D=require("inner_dialog")
 local function shows(t) for _,op in ipairs(ui.talk or {}) do if op.text and op.text:find(t,1,true) then return true end end end
 assert(#pages==0 and D.page and shows("JULIUS") and shows("Leave"),"the visit opened")
 -- Face to face the talk has the screen to itself.
 assert(quiet=="all" and not ui.task and not ui.goal)
 assert(menu.answerPad(0)==0x300F,"these buttons are ours while it is up")
 local was=D.box.cursor
 menu.answerPad(2);tick(.1);assert(D.box.cursor==was+1);menu.answerPad(0)
 menu.answerPad(1);tick(.1);assert(D.box.cursor==was);menu.answerPad(0)
 local before=D.page.rows
 menu.answerPad(0x1000);tick(.1);assert(D.page and D.page.rows~=before and shows("Julius: "),"an answer under the box")
 menu.answerPad(0)
 menu.answerPad(0x2000);tick(.1);assert(not D.page,"B leaves")
 assert(menu.answerPad(0x2000)==0x2000 and menu.answerPad(0)==0,"the game never sees the press that left")
 tick(.3);assert(shows("JULIUS") and not shows("Leave") and quiet==nil,"and the prompt and the HUD are back")
 -- Behind the mod's menu the talk is over.
 menu.pad(0x200);menu.pad(0x204);menu.pad(0);tick(.1);assert(D.page)
 menuOpen=true;tick(.2);assert(not D.page and not ui.talk);menuOpen=false;tick(.3)
 menu.pad(0x200);menu.pad(0x204);menu.pad(0);tick(.1);assert(D.page)
 -- The box goes out, it is not cut off, and it never lies under the prompt that comes back.
 tick(.3);menu.answerPad(0);menu.answerPad(0x2000)
 local seen,back=0
 for _=1,40 do
  clock=clock+16;mem[0x827AA6E0]=clock;menu.tick(menuOpen,ctx)
  assert(not D.page)
  if shows("Leave") then seen=seen+1;assert(not shows("Talk") and not ui.goal) end
  back=back or shows("Talk")
 end
 assert(seen>=3 and seen<=7 and back and not shows("Leave"),"the box goes out: "..seen)
 closing=seen
 menu.answerPad(0);menu.pad(0x200);menu.pad(0x204);menu.pad(0);tick(.1);assert(D.page)
end
-- The pause menu closes nothing: not the talk, not the phone, and nobody at the church is let go (2.6.180).
do
 local D=require("inner_dialog")
 local PAUSE=0x839E0DF8
 local bridge,field,phone
 for i=1,99 do local n,v=debug.getupvalue(menu.tick,i);if n=="bridge" then bridge=v elseif n=="field" then field=v elseif n=="handset" then phone=v end end
 local function shows(t) for _,op in ipairs(ui.talk or {}) do if op.text and op.text:find(t,1,true) then return true end end end
 local keys={}
 local oldTake,oldKey=wml.take_key,wml.key_pressed
 wml.take_key=function(k,on) keys[k]=on or nil end
 local function pause(seconds) mem[PAUSE]=1;tick(seconds) end
 local function resume(seconds) mem[PAUSE]=0;tick(seconds or .5) end
 local s=bridge.live.s
 if not D.page then menu.pad(0x200);menu.pad(0x204);menu.pad(0);tick(.3) end
 for _=1,6 do if s.phase~="conversation" then menu.answerPad(0x1000);tick(.2);menu.answerPad(0);tick(.4) end end
 assert(D.page and s.phase=="conversation","a talk is on")
 local page,rows,token=D.page,D.page.rows,s.token
 local id=field.hall.V.people[1].id
 for _,seconds in ipairs({.1,3,40}) do
  pause(seconds)
  assert(not ui.talk and not ui.task and not ui.message and not keys.ENTER,"the pause menu has the screen and the keys")
  assert(menu.answerPad(0x1000)==0 and menu.answerPad(0)==0,"and the buttons")
  resume()
  assert(D.page==page and D.page.rows==rows and s.phase=="conversation" and s.token==token,"the talk goes on after "..seconds.." s: "..tostring(D.page).." "..s.phase)
  assert(shows("JULIUS") and keys.ENTER,"its box is back")
  assert(field.crew:get(id).phase=="placed" and field.hall.V:get(id) and field.hall.V:get(id).mode=="listen","and he is still there for the player")
 end
 -- The button that closed the pause menu does not answer.
 pause(1);menu.answerPad(0x1000);mem[PAUSE]=0;menu.answerPad(0x1000);tick(.1);menu.answerPad(0x1000);tick(.3);menu.answerPad(0)
 assert(D.page and D.page.rows==rows and s.token==token,"not an answer")
 menu.answerPad(0x2000);tick(.1);menu.answerPad(0);tick(.5)
 assert(not D.page and shows("JULIUS"),"left, and the prompt is there")
 -- Nobody is talked to: the prompt comes back by itself.
 pause(5);assert(not ui.talk);resume();assert(shows("JULIUS") and field.crew:get(id).phase=="placed","the prompt after a pause")
 -- The phone stays out, on the page it was on.
 menu.phoneOption.v=true
 local down
 wml.key_pressed=function(k) return k==down end
 local function press(k) down=k;tick(.1);down=nil end
 move(P0,fl[P0+20]+12,-2.1,fl[P0+28]);tick(1)
 press("F7");tick(.5);press("ENTER");tick(.2)
 local view=phone.view;assert(phone.open and view and view.title=="Contacts",view and view.title)
 pause(4);assert(phone.open and not ui.message and not keys.ENTER and menu.phonePad(0x1000,false)==0,"put aside for the pause menu")
 menu.phonePad(0,false);resume()
 assert(phone.open and phone.view==view and ui.message and keys.ENTER,"the phone is where it was")
 press("F7");tick(1);menu.phoneOption.v=false
 -- Whoever was let go and still stands there is somebody to talk to again.
 local o=field.crew:object(id);move(P0,fl[o+20]+1,-2.1,fl[o+28]);tick(1);assert(shows("JULIUS"))
 F.items.inner_enabled.v=false;tick(1);assert(not ui.talk);F.items.inner_enabled.v=true
 field.hall.used={[bridge.live.s.data.storySeed or bridge.live.s.id]=true}
 tick(4)
 local again;for _,h in ipairs(field.hall.V.people) do again=again or h.name=="Julius" and h.o end
 assert(again and shows("JULIUS"),"switched off and on: he is back, not just standing there")
 -- Anything that takes him out of the group by mistake is put right.
 field.hall.V:clear();tick(3);assert(shows("JULIUS"),"put right by itself")
 wml.take_key,wml.key_pressed=oldTake,oldKey
end
begin("lc03");assert(next(F.our)==nil,"a mission clears our people")
assert(not ui.talk and not ui.task and not require("inner_dialog").page,"and nothing of ours stays on the screen")
finish(true);tick(3)
assert(not has("live disabled"),table.concat(logs,"\n"))
-- Nobody else's words under the box of somebody who is talked to, and none on the name of a car just got into.
do
 local Field=require("inner_field")
 local people={a={name="Troy"}}
 local f=setmetatable({talkTo="a",visitPage={},carFor=9,hall={V={get=function(_,id) return people[id] end},saying=function() return "Lin","I was being nice!" end},status=function() end},{__index=Field})
 local function width(_,t) return #t*9 end
 local function under(talk) local _,low=f:hud({},width,nil,1,nil,nil,talk);local t="";for _,o in ipairs(low or {}) do t=t..(o.text or "") end return t,low end
 assert(not under():find("nice"));assert(under({"Troy","So what."}):find("So what."))
 f.talkTo,f.visitPage=nil,nil;f.subtitle=nil
 local text,low=under();assert(text:find("nice"));-- (the game writes the name of a car at 560 to 615)
 assert(low.said[1]>=616 and low.said[2]<=690)
end
print("frames the box takes to close: "..closing)
print("auto link, all contacts, cancel by objective, visit, mission takeover passed")
