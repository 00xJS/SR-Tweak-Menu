-- What the special favors (inner_jobs) need from the city: places to go, who owns them, somebody
-- walking in while the screen is black, Julius' corner, Johnny's fight, the news van behind Aisha.
-- It reads s.job and answers in w.job. Everything made here is made for one favor and goes with it.
-- Every call that has never run in play has its own name in inner_guard. When one is off, the favor
-- does without it: nobody is there, no van follows, the player walks back to the car.
local Crew=require("inner_crew")
local Trip=require("inner_trip")
local Jobs=require("inner_jobs")
local J={}
J.__index=J
local HOOD,CHASE,SEND=0x82120280,0x825A91A0,0x820B04E8
local SEAT,LOOSE,FREE,INSIDE,BOARD=0x8257B2C0,0x82449FE0,0x82449EB8,0x82581DF0,0x820F2420
local CARS,SHOOT=0x82831978,0x8290FB18 -- police cars wanted (-1: the game decides), and whether they shoot from them
local FADE=0x8370D1A4
local ON_SIGHT,PEDS,ENEMIES,STAY=0x10,0x20,0x40,0x40 -- human+3697, and STAY at human+3696
local HEALTH_MAX,HEALTH=1908,1912
J.near,J.corner,J.lostAt=20,40,90
J.sturdy=1.5
J.block={250,900}   -- metres from the church: two or three blocks at least
J.skip=40           -- minutes that pass while they are inside
local S="shops_sr_city_$"
-- nav point, what the panel calls the area, and what it is good for
local spots={
 {S.."down_cloth_out","Downtown","clothes"},{S.."high_cloth_out","the shopping district","clothes"},
 {S.."high_jewel_out","the shopping district","jewelry"},{S.."air_jewel_out","the Airport","jewelry"},
 {S.."china_jewel_out","Chinatown","jewelry"},{S.."burbs_jewel_out","the Suburbs","jewelry"},
 {S.."sr_fb","the Row","food"},{S.."apart_fb","the Apartments","food"},{S.."mus_fb","the Museum","food"},{S.."burbs_fb","the Suburbs","food"},
 {S.."sr_liquor_out","the Row","liquor"},{S.."red_liquor_out","the Red Light district","liquor"},{S.."mus_liquor_out1","the Museum","liquor",true},
 {S.."docks_liq_out","the Docks","liquor",true},{S.."truck_liq_out","the Truck Yard","liquor",true},{S.."proj_liq_out","the Projects","liquor"},
 {S.."apart_liq_out","the Apartments","liquor",true},{S.."condo_liq_out","the condos","liquor"},
 {S.."sr_gun_out","the Row","guns"},{S.."down_gun_out","Downtown","guns"},{S.."docks_gun_out","the Docks","guns"},
 {S.."apart_gun_out","the Apartments","guns"},{S.."burbs_gun_out","the Suburbs","guns"},
 {S.."down_tat_out","Downtown"},{S.."red_tat_out","the Red Light district"},{S.."docks_tat_out","the Docks"},{S.."china_tat_out","Chinatown"},
 {S.."arena_cloth_out","the Arena"},{S.."bario_cloth_out","the Barrio"},{S.."bario_mus_out","the Barrio"},{S.."proj_cloth_out","the Projects"},
 {S.."red_cloth_out","the Red Light district"},{S.."sr_lowcloth_out","the Row"},{S.."train_hair_out","the train yard"},{S.."down_music_out","Downtown"},
 {"escort_sr_city_$n_strip_club001","the Suburbs","club"},{"escort_sr_city_$n_strip_club002","the Airport","club"},
 {"escort_sr_city_$n_strip_club003","the Red Light district","club"}
}
local forgive={"saintsrow_$sr_faf_000",S.."forgive and forget000","apts_$apts_faf_000","docks_$faf_000","museum_$faf_000","wrsuburb_$faf_000"}
-- The gangs by the number their stars are kept under, the last mission of each, and who they send.
J.gangs={[0]={team="Los Carnales",last="lc10",models={"LC_X_M_Thug1-01","LC_X_M_Thug2-01"}},
 [1]={team="Vice Lords",last="vk09",models={"VK_X_M_Thug1-01","VK_X_M_Thug1-02"}},
 [2]={team="Rollerz",last="wr09",models={"WR_X_M_Thug1-01","WR_X_M_Killa2-01"}}}
J.driver="PD_X_M_MiddleAge-02"
local r8,w8,r32,w32=function(a) return wml.read_u8(a) end,function(a,v) wml.write_u8(a,v) end,
 function(a) return wml.read_u32(a) end,function(a,v) wml.write_u32(a,v) end
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
function J.new(field)
 return setmetatable({field=field,G=field.G,F=field.F,log=field.log,due=0,cursor=0,slot=0,left={},marks={}},J)
end
function J:object(handle)
 if handle and self.F.people.alive(handle) then return r32(self.G.OBJECTS+12+(handle&0xFFFF)*16) end
end
local function living(o) return o and wml.read_f32(o+HEALTH)>0 end

-- ------------------------------------------------------------ where
function J:find(ctx,nav,from)
 self.places,self.safe,self.from={},{},from
 for _,v in ipairs(spots) do
  local at=nav(self.field,ctx,v[1])
  if at then self.places[#self.places+1]={nav=v[1],label=v[2],kind=v[3],quiet=v[4],at=at,d=flat(at,from)} end
 end
 for _,n in ipairs(forgive) do local at=nav(self.field,ctx,n);if at then self.safe[#self.safe+1]={nav=n,at=at} end end
 self.log("[IC] favor places: "..#self.places.." of "..#spots..", Forgive and Forget: "..#self.safe)
end
function J:teams(ctx)
 if self.team then return self.team end
 local G,t=self.G,{}
 for _,n in ipairs({"Playas","Police","Civilian"}) do t[n]=G.call(ctx,G.TEAM_LOOKUP,{G.cstr(ctx,n,1)}) end
 for i=0,2 do t[i]=G.call(ctx,G.TEAM_LOOKUP,{G.cstr(ctx,J.gangs[i].team,1)}) end
 self.team=t
 return t
end
-- Whose street it is now: "ours", a gang's number, or nil when nobody's or when it cannot be read.
function J:owner(ctx,at)
 return self.field.guard:run("hood",function()
  local rec=self.G.call(ctx,HOOD,{self.G.floats(ctx,{at[1],at[2],at[3],0},0),0})
  if not self.G.pointer_ok(rec) or r8(rec+84)&0x80~=0 then return end
  local id,t=r32(rec+72),self:teams(ctx)
  if id==t.Playas then return "ours" end
  for i=0,2 do if id==t[i] then return i end end
 end)
end
-- One place every fifth of a second is looked at again, so the list follows the war at next to no cost.
function J:survey(ctx,dt)
 local n=#self.places
 self.pause=(self.pause or 0)-dt
 if n==0 or self.pause>0 then return end
 self.pause=.2
 self.cursor=self.cursor%n+1
 local v=self.places[self.cursor]
 v.owner=self:owner(ctx,v.at)
 if self.cursor<n and self.list then return end
 local list={}
 local function add(kind,v) list[kind]=list[kind] or {};table.insert(list[kind],v) end
 for _,v in ipairs(self.places) do
  local row=v.label=="the Row"
  if v.d>150 then
   if v.kind then add(v.kind,v) end
   if v.nav==S.."bario_mus_out" or v.nav==S.."down_music_out" then add("records",v) end
   if v.kind=="food" then add("burger",v) end
   if v.quiet then add("call",v) end
   if not v.kind and v.owner~="ours" then add("scout",v) end
  end
  if v.d>=J.block[1] and v.d<=J.block[2] and v.owner~="ours" and not row then add("carnage",v) end
  -- Ours: known to be, or the Row itself when that cannot be read.
  if v.kind~="club" and v.d>60 and (v.owner=="ours" or row and not self.field.guard:allowed("hood")) then add("sweep",v) end
 end
 self.list=list
end
-- Which of the three still has people to send.
function J:rivals()
 local out={}
 local world=self.field.world
 for i=0,2 do if not (world.done and world:done(J.gangs[i].last)) then out[#out+1]=i end end
 return #out>0 and out[math.random(#out)] or 2
end

-- ------------------------------------------------------------ calls into the game
-- The mission script's attack order, for somebody who has no script name.
function J:attack(ctx,o,target)
 local G=self.G
 return self.field.guard:run("attack",function()
  if o==target or r32(o+120)&0x08000000~=0 or r32(o+216)&0x4000==0 then return end
  w8(o+3695,r8(o+3695)|8)
  local q=G.buffer(ctx,1)
  for i=0,24,4 do w32(q+i,0) end
  w8(q,0x80);w32(q+4,r32(target+68))
  G.call(ctx,SEND,{62,r32(o+68),r32(o+68),0,0xFFFFFFFF,0,q})
 end)
end
-- character_add_vehicle: straight into a seat, 0 is the driver's.
function J:seat(ctx,o,car,n)
 local G=self.G
 return self.field.guard:run("seat",function()
  if r32(o+780)~=0 then G.call(ctx,LOOSE,{o,0});G.call(ctx,FREE,{o,0}) end
  if o~=G.player() then G.call(ctx,BOARD,{o,r32(car+68),1,0xFFFFFFFF,1}) end
  local q=G.buffer(ctx,1)
  w32(q,o);w32(q+4,car);w32(q+8,3);w32(q+12,n)
  for i,v in ipairs({1,0,0,1,0,0,1,1,1,0,0,0}) do w8(q+15+i,v) end
  G.call(ctx,SEAT,{q})
  if o==G.player() then G.call(ctx,INSIDE,{o,car,0}) end
  return true
 end)==true
end
-- vehicle_chase without ramming: after the player, no sirens.
function J:chase(ctx,car,p)
 local G=self.G
 return self.field.guard:run("chase",function()
  local q=G.buffer(ctx,1)
  w32(q,r32(p+68));w32(q+4,0);w32(q+8,1);w32(q+12,0x74000000);w32(q+16,0)
  G.call(ctx,CHASE,{car+65536-15160,q})
  return true
 end)==true
end
-- Black, a little later in the day, and back.
function J:black(ctx,skip)
 local m=skip and self.field.world.minute and self.field.world:minute()
 local clock
 if m then
  m=m%1440+J.skip
  -- The date is the game's own business: nothing is skipped across midnight.
  if m<1440 then clock=string.format("set_time_of_day(%d,%d)",m//60,m%60) end
 end
 return self.field.screen:start(ctx,{out=.5,hold=1.3,back=.6,code=clock})
end
-- More cars, and they shoot from them. Both are what the stock missions ask for. What was there
-- before goes back when the fight is over. n=nil: over.
function J:police(n)
 if n then
  self.cops=self.cops or {r32(CARS),r8(SHOOT)}
  w32(CARS,n);w8(SHOOT,1)
 elseif self.cops then
  w32(CARS,self.cops[1]);w8(SHOOT,self.cops[2])
  self.cops=nil
 end
end
-- A flag on somebody, and what it was before.
function J:flag(o,at,bits)
 local h=r32(o+68)
 self.flags=self.flags or {}
 local key=h..":"..at
 if not self.flags[key] then self.flags[key]={h=h,at=at,bits=bits&~r8(o+at)} end
 w8(o+at,r8(o+at)|bits)
end
function J:unflag()
 for _,f in pairs(self.flags or {}) do
  local o=self:object(f.h)
  if o then w8(o+f.at,r8(o+f.at)&~f.bits) end
 end
 self.flags=nil
end
function J:person(ctx,p,model,at)
 local G,F=self.G,self.F
 if F.people.models()>=F.people.most then return end
 return self.field.guard:run("stranger",function()
  local def=G.call(ctx,G.MODEL_LOOKUP,{G.cstr(ctx,model,0),0})
  if not G.pointer_ok(def) then return end
  local px,_,pz=G.vec(p+20)
  local yaw=math.atan(px-at[1],pz-at[3])
  local s,c=math.sin(yaw),math.cos(yaw)
  local pos,rows=G.floats(ctx,{at[1],at[2]+.1,at[3],0},0),G.floats(ctx,{c,0,-s,0,1,0,s,0,c},16)
  local o=G.call(ctx,G.HUMAN_CREATE,{0,2,def,pos,rows,255,0,0},nil,{{84,4,0},{94,2,8},{103,1,0}})
  if not G.pointer_ok(o) or o==p or not F.people.alive(r32(o+68)) then return end
  -- On a gang's own team the game clears them away within seconds.
  w32(o+232,self:teams(ctx).Civilian)
  return F.people.keep(ctx,o),o
 end)
end

-- ------------------------------------------------------------ somebody goes in
function J:inside(ctx,p,s,w,c,o,a,at,dt)
 local field,body=self.field,self.field.body
 local row,job=Jobs.kinds[s.job.kind],s.job
 local v=self.scene
 if not v then v={step=row.visit=="both" and "together" or "out",time=0};self.scene=v end
 v.time=v.time+dt
 body.who=s.rider
 local ox,oy,oz=self.G.vec(o+20)
 local me={ox,oy,oz}
 local door=job.place.at
 local function to(step) v.step,v.time=step,0 end
 local function again() a.phase,a.time,a.sent,a.hold="joining",0,nil,25;to("back") end
 local function dark()
  v.faded=self:black(ctx,true)
  to("dark")
 end
 if v.step=="out" then
  a.phase,a.time="away",0
  Crew.part(field.crew,ctx,p,o)
  Trip.exit(field.crew,ctx,o)
  to("leave")
 elseif v.step=="leave" then
  if body:onFoot(o) and v.time>.6 then
   if row.visit=="call" then
    local d=flat(at,me)
    local dx,dz=1,0
    if d>.3 then dx,dz=(ox-at[1])/d,(oz-at[3])/d end
    v.at={ox+8*dx,oy,oz+8*dz}
   else
    v.at=door
    local tasks=field.tasks
    for _,shop in ipairs(tasks and tasks.list or {}) do
     if job.place.nav=="shops_sr_city_$"..shop.id and flat(me,door)<35 then
      local rec=tasks:record(shop.shop)
      if rec and r8(rec+201)&16~=0 then tasks:doors(ctx,rec,v) end
      break
     end
    end
   end
   body:walk(ctx,o,v.at[1],v.at[2],v.at[3],1)
   to("walk")
  elseif v.time>5 then again() end
 elseif v.step=="walk" then
  if flat(me,v.at)<2 or v.time>(row.visit=="call" and 7 or 11) then
   if row.visit=="call" then body:halt(ctx,o);to("talk") else dark() end
  end
 elseif v.step=="talk" then
  local d=flat(at,me)
  c.crowd=d>35 or d<4.5
  if job.failed or v.time>28 then again() end
 elseif v.step=="together" then
  if r32(p+self.G.P.VEHICLE)==0 and flat(at,door)<8 and body:onFoot(o) and flat(at,me)<16 then dark() end
 elseif v.step=="dark" then
  if v.faded and not v.cut and wml.read_f32(FADE)>=1 then
   v.cut=true
   if row.heal then
    for _,q in ipairs({p,o}) do wml.write_f32(q+HEALTH,math.max(wml.read_f32(q+HEALTH),r32(q+HEALTH_MAX))) end
   end
   if row.visit=="both" then
    local car=self:object(field.with)
    if car and flat({self.G.vec(car+20)},at)<60 and self:seat(ctx,p,car,0) then self:seat(ctx,o,car,1) end
   elseif not body:put(ctx,o,door[1],door[2],door[3],math.atan(at[1]-door[1],at[3]-door[3])) then body:halt(ctx,o) end
  end
  if v.time>(v.faded and 2.6 or 6) then if row.visit=="both" then to("back") else again() end end
 elseif v.step=="back" then
  c.back=true
  if w.driver and w.seated==s.owned and not w.apart then c.returned=true;self.scene=nil end
 end
end

-- ------------------------------------------------------------ Johnny's fight, Julius' corner
-- Everybody worth shooting at within reach. A few hundred of the game's people at a time.
function J:look(ctx,p,s,o,tough)
 local G,t=self.G,self:teams(ctx)
 local foe=s.job.foe and t[s.job.foe]
 local x,_,z=G.vec(o+20)
 for _=1,384 do
  local q=r32(G.OBJECTS+12+self.slot*16)
  if q~=0 and q~=p and q~=o and G.pointer_ok(q) and r32(q+72)==1 and living(q) then
   local h,team=r32(q+68),r32(q+232)
   local cop=team==t.Police
   if (cop or foe and team==foe or team==t.Civilian) and self.F.our_people[h]==nil and r32(q+4128)==0 then
    local u,_,v=G.vec(q+20)
    local d=math.sqrt((x-u)^2+(z-v)^2)
    if cop and d<120 and not self.tough[h] then
     -- Harder to put down with every star.
     self.tough[h]=true
     w32(q+HEALTH_MAX,math.floor(r32(q+HEALTH_MAX)*tough))
     wml.write_f32(q+HEALTH,wml.read_f32(q+HEALTH)*tough)
    end
    -- Somebody shooting back comes before somebody walking a dog.
    local score=d+(team==t.Civilian and 60 or 0)
    if d<45 and (not self.pass or score<self.pass.score) then self.pass={h=h,score=score} end
   end
  end
  self.slot=self.slot+1
  if self.slot>=4096 then self.slot=0;self.target,self.pass=self.pass and self.pass.h,nil end
 end
end
-- A favor with shooting in it is no fun with somebody who drops in ten seconds: half as much health
-- again, and the steady aim the missions give their own people (set_perfect_aim).
function J:stand(o)
 local h=r32(o+68)
 if self.stood==h then return end
 self.stood=h
 local most=r32(o+HEALTH_MAX)
 if most>0 and most<100000 then
  w32(o+HEALTH_MAX,math.floor(most*J.sturdy))
  wml.write_f32(o+HEALTH,wml.read_f32(o+HEALTH)*J.sturdy)
 end
 self:flag(o,217,0x20)
end
function J:armed(ctx,o,name)
 self:stand(o)
 if self.gun then return end
 self.gun=true
 if not self.field.body:armed(o) then self.field.body:arm(ctx,o,Crew.models[name][2]) end
end
function J:fight(ctx,p,s,c,o,dt)
 local job,F=s.job,self.F
 if job.stage=="fight" then
  if job.foe==nil then job.foe=type(job.place.owner)=="number" and math.random()<.65 and job.place.owner or false end
  self:armed(ctx,o,"Gat")
  self:flag(o,3697,PEDS|ENEMIES)
  self:police(job.peak+1)
  self.beat=(self.beat or 0)-dt
  if self.beat<=0 then
   self.beat=2
   local want=math.min(job.peak,1+job.time//7)
   if c.stars<want then F.set_notoriety(ctx,p,4,want) end
   if job.foe and r32(p+self.G.P.NOTORIETY+job.foe*24)<math.min(3,want) then F.set_notoriety(ctx,p,job.foe,math.min(3,want)) end
  end
 end
 self:look(ctx,p,s,o,({1.2,1.4,1.65})[job.peak-2])
 self:sic(ctx,o,self.target,dt)
end
function J:sic(ctx,o,target,dt)
 self.order=(self.order or 0)-dt
 local q=self.order<=0 and self:object(target)
 if living(q) then self.order=2.5;self:attack(ctx,o,q) end
end
function J:thugs(ctx,p,s,w,at,dt)
 local job=s.job
 local door=job.place.at
 local d=flat(at,door)
 if self.crowd or d>95 or d<30 then return end
 self.again=(self.again or 0)-dt
 if self.again>0 then return end
 self.again=1
 self.crowd={}
 job.rival=self:rivals()
 local models,n=J.gangs[job.rival].models,0
 local model=models[math.random(#models)]
 local want=2+math.min(3,math.random(1,2)+(s:level("Julius")>=3 and 1 or 0))
 for i=0,11 do
  local t=i*math.pi/6
  local dist=2.5+(i%3)*1.6
  local x,z=door[1]+math.sin(t)*dist,door[3]+math.cos(t)*dist
  local E=self.field.body
  local y=E:floor(ctx,x,door[2],z)
  if y and math.abs(y-door[2])<1 and not E:hit(ctx,door[1],y+1,door[3],x,y+1,z) then
   local h,o=self:person(ctx,p,model,{x,y,z})
   if not h then break end
   E.who="a rival"
   E:arm(ctx,o,"glock")
   self.crowd[#self.crowd+1]=h
   n=n+1
   if n>=want then break end
  end
 end
 -- The street out there may not be loaded yet: again a little nearer.
 if n==0 then self.crowd=nil;if d>40 then return end;self.crowd=false end
 self.log("[IC] Julius' corner: "..n.." of "..J.gangs[job.rival].team)
end
-- Marks exactly these, and nobody else any more. False when the marker cannot be used.
function J:squares(ctx,wanted)
 for h in pairs(self.marks) do
  if not wanted[h] then self.marks[h]=nil;Trip.untarget(self.field,ctx,h) end
 end
 local ok=true
 for h in pairs(wanted) do
  if not self.marks[h] then
   if not self.noMarker and self.field.guard:allowed("target") and self.field.guard:allowed("untarget") and Trip.target(self.field,ctx,h) then self.marks[h]=true
   else ok,self.noMarker=false,true end
  end
 end
 return ok
end
function J:sweep(ctx,p,s,w,c,o,at,dt)
 local job=s.job
 if job.stage=="go" and self.crowd==nil then self:thugs(ctx,p,s,w,at,dt) end
 if not self.crowd then return end
 local left,dots,close,best=0,{},nil,nil
 for _,h in ipairs(self.crowd) do
  local q=self:object(h)
  if living(q) then
   left=left+1
   dots[h]=q
   local d=flat(at,{self.G.vec(q+20)})
   if not best or d<best then close,best=h,d end
   if job.stage=="clear" and (job.time>2 or d<12) then self:flag(q,3697,ON_SIGHT) end
  end
 end
 -- The red square of the missions on every one of them. Plain red dots if that is not to be had.
 local squares=self:squares(ctx,dots)
 self.F.innerFoes=not squares and next(dots) and dots or nil
 if job.stage~="clear" then return end
 c.left=left
 -- Their corner, and their whole gang hears about it.
 if left>0 and not self.hot then
  self.hot=true
  local now=r32(p+self.G.P.NOTORIETY+job.rival*24)
  local n=math.random()<.6 and 2 or 3
  if now>5 or now<n then self.F.set_notoriety(ctx,p,job.rival,n) end
 end
 if job.style=="his" then
  self:armed(ctx,o,"Julius")
  self:sic(ctx,o,close,dt)
 end
 -- He watches from his seat, or shoots from it. He does not follow anybody out.
 self:flag(o,3696,STAY)
end

-- ------------------------------------------------------------ the news van
function J:van(ctx,p,s,c,at,dt,handle)
 local job,guard=s.job,self.field.guard
 local trail=self.trail or {}
 self.trail=trail
 -- Where the player has driven is road, and behind them.
 if handle and (#trail==0 or flat(at,trail[#trail])>8) then
  trail[#trail+1]=at
  if #trail>14 then table.remove(trail,1) end
 end
 if job.kind=="records" and job.stage=="home" and job.press then
  local route=self.field:route(s)
  if route and route.at and flat(at,route.at)<=91.44 then
   c.safeDistance=true
   if self.news then self:retireVan(ctx,p) end
   return
  end
 end
 if job.press~="on" then
  if job.press==nil and self.news then self:retireVan(ctx,p) end
  return
 end
 local v=self.news
 if not v then
  if not guard:allowed("van") or not guard:allowed("seat") or not guard:allowed("chase") or not guard:allowed("stranger") then c.noPress=true;return end
  local a,b=trail[1],trail[2]
  if #trail<10 or flat(at,a)<55 then return end
  v={time=0,again=0}
  self.news=v
  local G,F=self.G,self.F
  local yaw=math.atan(b[1]-a[1],b[3]-a[3])
  v.car=guard:run("van",function()
   local index=G.call(ctx,G.VEHICLE_INDEX,{G.cstr(ctx,"van_4dr_news01",0)})
   if index==0xFFFFFFFF then return end
   local sn,cs=math.sin(yaw),math.cos(yaw)
   local pos,rows=G.floats(ctx,{a[1],a[2]+.8,a[3],0},0),G.floats(ctx,{cs,0,-sn,0,1,0,sn,0,cs},16)
   local h=G.call(ctx,G.VEHICLE_CREATE,{7,2,index,pos,rows,0,0,0},0.0,{{84,4,0},{95,1,0},{100,4,0}})
   if h==0 then return end
   local car=G.call(ctx,G.VEHICLE_FROM_HANDLE,{h})
   if not G.pointer_ok(car) then return end
   G.call(ctx,G.VEHICLE_MODEL_REF,{car,5})
   G.call(ctx,G.VEHICLE_PLACE,{car,pos,rows,0})
   return h
  end)
  local car=self:object(v.car)
  local h,o
  if car then h,o=self:person(ctx,p,J.driver,{a[1],a[2]+1,a[3]}) end
  v.man=h
  if not (o and self:seat(ctx,o,car,0) and self:chase(ctx,car,p)) then v.dead=true;self.log("[IC] no news van this time") end
 end
 if v.over then c.vanGone=true;return end
 if v.dead then c.noPress=true;return end
 v.time,v.again=v.time+dt,v.again+dt
 local car,man=self:object(v.car),self:object(v.man)
 local d=car and flat(at,{self.G.vec(car+20)})
 if not living(man) or not car or (r32(car+self.G.V.HP)-1)&0xFFFFFFFF>=0x7fffffff or d>170 then
  self:scrap()
  self.news={over=true}
  c.vanGone=true
  return
 end
 c.van=d
 if v.again>10 then v.again=0;self:chase(ctx,car,p) end
end

-- ------------------------------------------------------------ every update
function J:tick(ctx,p,s,w,at,dt,free,handle)
 w.jobs,w.job=self.list,{}
 if self.due>0 then
  local cash=r32(p+self.G.P.CASH)
  if cash+self.due<=0x7fffffff then w32(p+self.G.P.CASH,cash+self.due) end
  self.due=0
 end
 self:tidy(ctx,p,at)
 local job=s.job
 if self.job~=job then self:clean();self:squares(ctx,{});self.job=job end
 if not job then
  if free and s.phase=="idle" and self.places then self:survey(ctx,dt) end
  return
 end
 if s.phase=="ride_offer" or s.phase=="pickup" or s.phase=="preparing" then return end
 if not free then w.job=self.last or {};return end
 local c=w.job
 self.last=c
 self.tough=self.tough or {}
 local row=Jobs.kinds[job.kind]
 local a=s.owned and self.field.crew:get(s.owned)
 local o=a and self.field.crew:object(s.owned)
 c.stars=r32(p+self.G.P.NOTORIETY+4*24)
 if c.stars>5 then c.stars=0 end
 local d=flat(at,job.place.at)
 c.near=d<(row.sweep and J.corner or J.near) and math.abs(at[2]-job.place.at[2])<10
 if row.scout then
  local tasks=self.field.tasks
  if tasks and (job.stage=="look" or job.stage=="bonus") and d<40 and w.hour and w.hour>=7 and w.hour<21 then
   for _,shop in ipairs(tasks.list or {}) do
    if job.place.nav=="shops_sr_city_$"..shop.id then
     local rec=tasks:record(shop.shop)
     if rec and r8(rec+201)&16~=0 then
      local open=r8(rec+201)&4~=0
      c.safe=not open
      if job.stage=="bonus" then
       if d<12 then tasks:doors(ctx,rec,job) end
       c.opened=open and r32(p+20984)==rec
      end
     end
     break
    end
   end
  end
  c.tooClose=d<10
  c.near=d>=10 and d<=35 and math.abs(at[2]-job.place.at[2])<10
 end
 if not o then return end
 c.far=flat(at,{self.G.vec(o+20)})>J.lostAt
 c.hurt=wml.read_f32(o+HEALTH)<.35*math.max(1,r32(o+HEALTH_MAX))
 if job.stage=="inside" then self:inside(ctx,p,s,w,c,o,a,at,dt)
 elseif job.stage=="fight" or job.stage=="lose" then self:fight(ctx,p,s,c,o,dt)
 elseif row.sweep then self:sweep(ctx,p,s,w,c,o,at,dt) end
 if job.stage=="home" and self.flags then self:unflag();self:police() end
 if job.name=="Aisha" then self:van(ctx,p,s,c,at,dt,handle) end
end
function J:goal(s,at)
 local job=s.job
 local st=job.stage
 if st=="lose" then
  -- Picked once, so that the route does not jump about on the way.
  if not self.haven then
   local d
   for _,v in ipairs(self.safe or {}) do local e=at and flat(at,v.at) or 0;if not d or e<d then self.haven,d=v.nav,e end end
  end
  return self.haven
 end
 if st=="go" or st=="look" or st=="bonus" or st=="clear" or st=="inside" and Jobs.kinds[job.kind].visit=="both" then return job.place.nav end
end
-- The van and whoever drives it are nobody's business any more.
function J:retireVan(ctx,p)
 local v=self.news
 if v and v.car and v.man and r32(p+self.G.P.VEHICLE)~=v.car then
  local car,man=self:object(v.car),self:object(v.man)
  if car and living(man) and r32(man+self.G.P.VEHICLE)==v.car then require("inner_wheel").new(self.G,self.field.guard):idle(ctx,car) end
 end
 self:scrap()
end
function J:scrap()
 for _,k in ipairs({"man","car"}) do
  if self.news and self.news[k] then self.left[#self.left+1]=self.news[k] end
 end
 self.news=nil
end
-- The favor is over, one way or another.
function J:clean()
 self:unflag()
 self:police()
 for _,h in ipairs(self.crowd or {}) do self.left[#self.left+1]=h end
 self:scrap()
 self.F.innerFoes=nil
 self.stood=nil
 self.crowd,self.news,self.scene,self.trail,self.gun,self.tough,self.last=nil,nil,nil,nil,nil,nil,nil
 self.target,self.pass,self.beat,self.order,self.haven,self.again,self.hot=nil,nil,nil,nil,nil,nil,nil
end
-- What is left over goes once the player is some way off. now: at once.
function J:tidy(ctx,p,at,now)
 for i=#self.left,1,-1 do
  local h=self.left[i]
  local o=self:object(h)
  if not o then self.F.people.release(ctx,h);table.remove(self.left,i)
  elseif r32(p+self.G.P.VEHICLE)~=h and (now or flat(at,{self.G.vec(o+20)})>75) then
   self.F.people.destroy(ctx,h)
   table.remove(self.left,i)
  end
 end
end
-- A story mission or a scene is starting: nothing of ours stays behind in it.
function J:leave(ctx,p)
 self:clean()
 self.job=nil
 if ctx then self:squares(ctx,{}) end
 if ctx and p and p~=0 then self:tidy(ctx,p,{self.G.vec(p+20)},true) end
end
-- The world is gone, and everybody in it.
function J:drop()
 self.flags,self.crowd,self.news=nil,nil,nil
 self:clean()
 self.marks={}
 self.left,self.job,self.places,self.safe,self.list,self.team,self.due={},nil,nil,nil,nil,nil,0
 self.cursor,self.slot=0,0
end
return J
