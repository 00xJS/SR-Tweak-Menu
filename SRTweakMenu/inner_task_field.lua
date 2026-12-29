-- What crew work (inner_tasks.lua) needs from the city: which streets, stores and parking spots there are and whose they
-- are, the rivals who stand there, the Saints who come along, the game's own stores with their doors, clerks, alarms and
-- safes, the truck or car to steal, and somebody of ours at the wheel. It reads s.task and answers in w.tasks and w.task.
-- Every call that has never run in play has its own name in inner_guard. When one is off, the job does without it.
local T=require("inner_tasks")
local Jobs=require("inner_job_field")
local W={meet=9,near=40,inside=34,sight=45,far=150,lost=120,made=95,least=30,join=12,brought=16,mph=45,slip=6}
W.__index=W
-- The game's own table of stores, 204 bytes each: name +4, doors +8 and +12, the clerk's place +24 (its +84 is whoever stands
-- there), safe +68. Bits at +201: 4 the safe was opened (forgotten when day and night change), 16 the inside is loaded.
local SHOPS,COUNT,SIZE,INSIDE=0x82832BE8,0x82832BF0,204,20984
local DOOR,OPEN,ALARM,KILL,HARM=0x823F5E38,0x823F57E0,0x824947E8,0x824470D0,0x827AC214
local DOWN,HEALTH,LEADER,NOBODY=2996,1912,4128,0xFFFFFFFF -- DOWN: the handle they are down under; all ones for everybody on their feet
local S="shops_sr_city_$"
-- id: the nav point outside, without what they all begin with. check: the three spots inside where the game's own
-- robberies put people, and what the street is called.
W.stores={
 ["Airport Jewelry"]={"air_jewel_out","the jewelry store by the Airport"},["Projects Liquor"]={"proj_liq_out","the liquor store in the Projects",check="proj_liq",where="in the Projects"},
 ["Suburbs Gun"]={"burbs_gun_out","the gun store in the Suburbs"},["Barrio Music"]={"bario_mus_out","the music store in the Barrio"},
 ["Docks Gun"]={"docks_gun_out","the gun store by the Docks"},["Docks Liquor"]={"docks_liq_out","the liquor store by the Docks",check="docks_liq",where="by the Docks"},
 ["Apartments Liquor"]={"apart_liq_out","the liquor store by the Apartments",check="apart_liq",where="by the Apartments"},
 ["High End Retail Clothing"]={"high_cloth_out","the clothing store in the shopping district"},["Red Light Low Clothing"]={"red_cloth_out","the clothing store in the Red Light"},
 ["Red Light Liquor"]={"red_liquor_out","the liquor store in the Red Light",check="red_liq",where="in the Red Light"},
 ["Museum Liquor"]={"mus_liquor_out1","the liquor store by the Museum",check="museum_liq",where="by the Museum"},
 ["Saint's Row Liquor"]={"sr_liquor_out","the liquor store on the Row",check="sr_liq",where="on the Row"},
 ["Saint's Row Low Clothing"]={"sr_lowcloth_out","the clothing store on the Row"},["Saint's Row Gun"]={"sr_gun_out","the gun store on the Row"},
 ["Downtown Tattoo"]={"down_tat_out","the tattoo parlor Downtown"},["Downtown Clothing"]={"down_cloth_out","the clothing store Downtown"},
 ["Downtown Music"]={"down_music_out","the music store Downtown"},["Downtown Gun"]={"down_gun_out","the gun store Downtown"},
 ["Arena Clothing"]={"arena_cloth_out","the clothing store by the Arena"},["Apartments Gun"]={"apart_gun_out","the gun store by the Apartments"},
 ["Barrio Clothing"]={"bario_cloth_out","the clothing store in the Barrio"},["High End Retail Jewelry"]={"high_jewel_out","the jewelry store in the shopping district"},
 ["Suburbs Clothing"]={"burbs_cloth_out","the clothing store in the Suburbs"},["Chinatown Jewelry"]={"china_jewel_out","the jewelry store in Chinatown"},
 ["Projects Clothing"]={"proj_cloth_out","the clothing store in the Projects"},["Apartments Music"]={"apart_mus_out","the music store by the Apartments"},
 ["Suburbs Jewelry"]={"burbs_jewel_out","the jewelry store in the Suburbs"},["Truckyard Clothing"]={"truck_cloth_out","the clothing store in the Truck Yard"},
 ["Truckyard Liquor"]={"truck_liq_out","the liquor store in the Truck Yard",check="truck_liq",where="in the Truck Yard"},["Suburbs Music"]={"burbs_mus_out","the music store in the Suburbs"}
}
-- The game's own parking spots. police: around the two police stations.
W.lots={
 {where="in the Barrio",at={239.55,-4,950.12,-1.576}},{where="in the Barrio",at={68.14,-4,1040.82,-1.628}},
 {where="by the factories",at={-1017.73,.83,850.23,-1.113}},{where="by the factories",at={-988.84,.97,849.04,2.146}},
 {where="in the Red Light",at={-66.76,-4,-204.12,-2.255}},{where="in the Red Light",at={-73.48,-4,-194.41,-2.221}},
 {where="in the High End",at={-419.82,32.47,-1687.96,1.572}},{where="in the suburbs",at={490.8,17.83,-1617.66,1.653}},
 {where="Downtown",at={-994.76,15.14,-995.85,1.398}},
 {where="in the Barrio",police=true,at={111.31,-4,976.33,-1.561}},{where="in the Barrio",police=true,at={166.43,-4,919.64,-1.629}},
 {where="in the Projects",police=true,at={228.34,-4,133.67,-1.619}}
}
W.saints={{"TS_X_M_Thug1-01","A Saint","mac10"},{"TS_X_M_Thug2-01","A Saint","pump_action_shotgun"},{"TS_X_F_Thug-01","A Saint","tec9"}}
-- Where they wait for the player: out front, along the street, and behind the church.
W.front={{-718.9,-3.99,54.5},{-715.4,-4,84.8},{-721,-3.8,106},{-729.9,-4,52.3},{-753,-4,37.7}}
W.home={-752,-2.05,83,70}
-- The street in front of the church, for a second car: one of theirs often stands on the only lot that is ever free.
W.curb={{-719.9,-3.95,74.6,0},{-712.5,-3.95,85.3,0},{-718.9,-3.99,54.5,0},{-721,-3.8,106,0}}
W.guns={"glock","glock","tec9","mac10"}
-- Who else turns up at a rescue. (Everybody who is made here is on the civilians' team and goes for whoever they are told to.)
W.strangers={police={models={"LW_X_M_Officer_01","LW_X_M_Officer_01b"},guns={"glock","glock","pump_action_shotgun"}},
 saints={models={"TS_X_M_Thug1-01","TS_X_M_Thug2-01"},guns={"mac10","tec9","glock"}}}
W.doorstep={256,-3.9,127.8}
-- Measured in the city's own ground: the pavement in front, the lot to the west. Behind z=130 is the building.
W.pavement={{252,-3.85,126.5},{257,-3.6,122.5},{248,-3.85,124},{253,-3.6,119.5},{260,-3.5,119}}
W.early={{245,-3.85,119},{247,-3.85,115},{250,-3.85,113}}
local r8,r32=function(a) return wml.read_u8(a) end,function(a) return wml.read_u32(a) end
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
-- Stock world_viewer/city/places.json parking172, parking163, vk04a_escape_car.
-- Match by the destination, including an offer built before the update.
function W.approach(at)
 if not at then return end
 for _,pair in ipairs({
  {{111.31,-4,976.33},{68.14,-4,1040.82}},
  {{166.43,-4,919.64},{239.55,-4,950.12}},
  {{228.34,-4,133.67},{301.7,-4,136.3}}
 }) do
  if flat(at,pair[1])<1 then return pair[2] end
 end
end
local function living(o) return o~=nil and wml.read_f32(o+HEALTH)>0 end
function W.new(field) return setmetatable({field=field,G=field.G,F=field.F,log=field.log,team={},cursor=0,wait=0},W) end
function W:object(h) return self.field.jobs:object(h) end

-- ------------------------------------------------------------ whose streets
-- nav(field,ctx,name): where one of the game's points is, or nil (inner_field).
function W:find(ctx,nav)
 self.list={}
 for name,v in pairs(W.stores) do
  local at=nav(self.field,ctx,S..v[1])
  if at then
   local row={id=v[1],shop=name,name=v[2],key=v[2]:match("the (%a+ %a+)"),at=at}
   if v.check then
    row.where,row.inside=v.where,{}
    for i=0,2 do row.inside[#row.inside+1]=nav(self.field,ctx,"theft_sr_city_$"..v.check.."_npc00"..i) end
   end
   self.list[#self.list+1]=row
  end
 end
 table.sort(self.list,function(a,b) return a.id<b.id end)
 self.to={}
 for who,v in pairs(T.to) do self.to[who]=nav(self.field,ctx,v.nav) end
 for _,id in ipairs({T.to.Gat.nav,S.."sr_mech_out",S.."sr_fb"}) do self.to[id]=nav(self.field,ctx,id) end
 self.log("[IC] stores with a safe: "..#self.list)
end
-- The game's record of a store.
function W:record(name)
 local base,n=r32(SHOPS),r32(COUNT)
 if not self.G.pointer_ok(base) or n<1 or n>200 then return end
 self.at=self.at or {}
 if not self.at[name] then
  for i=0,n-1 do
   local text=r32(base+i*SIZE+4)
   if self.G.pointer_ok(text) then
    local same=true
    for k=1,#name+1 do if r8(text+k-1)~=(name:byte(k) or 0) then same=false;break end end
    if same then self.at[name]=i;break end
   end
  end
 end
 return self.at[name] and base+self.at[name]*SIZE
end
-- One street every quarter of a second. What there is stays until the round is done.
function W:survey(ctx,p,at,dt)
 if not self.list or #self.list==0 then return end
 self.wait=self.wait-dt
 if self.wait<=0 then
  self.wait=.25
  self.cursor=self.cursor+1
  local v=self.list[self.cursor] or W.lots[self.cursor-#self.list]
  if v then (self.owners or self:fresh())[self.cursor]=self.field.jobs:owner(ctx,v.at) or false
  else self.cursor,self.known=0,true end
 end
 if not self.known then return end
 self.age=(self.age or 0)-dt
 if self.age>0 and self.offer then return end
 self.age=1
 local world=self.field.world
 local o={turf={},stores={},check={},stash={},rivals={},off=not self.field.guard:allowed("stranger") or nil}
 for i=0,2 do if not (world.done and world:done(Jobs.gangs[i].last)) then o.rivals[#o.rivals+1]=i end end
 for i,v in ipairs(self.list) do
  local owner=self.owners[i]
  local rec=self:record(v.shop)
  local row={id=v.id,name=v.name,key=v.key,where=v.where,at=v.at,owner=owner,d=flat(at,v.at)}
  if owner and rec and r32(rec+68)~=0 and r8(rec+201)&4==0 then o.stores[#o.stores+1]=row end
  if v.where and rec and #v.inside>0 and row.d>120 then o.check[#o.check+1]=row end
 end
 for i,v in ipairs(W.lots) do
  local owner=self.owners[#self.list+i]
  if v.police or type(owner)=="number" then o.stash[#o.stash+1]={where=v.where,at=v.at,police=v.police,foe=not v.police and owner or nil} end
 end
 for _,v in ipairs(self.field.jobs.places or {}) do
  if v.owner=="ours" and flat(at,v.at)>150 then
   local former=({["the Barrio"]=0,["the Docks"]=0,Downtown=1,["the Red Light district"]=1,["the Truck Yard"]=2,["the Suburbs"]=2})[v.label]
   if former and v.kind~="club" then
    o.former=o.former or {}
    o.former[#o.former+1]={nav=v.nav,at=v.at,label=v.label,owner="ours",former=former}
   end
  end
  if type(v.owner)=="number" and v.kind~="club" and flat(at,v.at)>150 then o.turf[#o.turf+1]={nav=v.nav,at=v.at,label=v.label,owner=v.owner} end
 end
 self.offer=o
end
function W:fresh() self.owners={};return self.owners end

-- ------------------------------------------------------------ people
-- The game's own way to end somebody (npc_kill). Nobody is blamed for it.
function W:kill(ctx,o)
 return self.field.guard:run("kill",function()
  self.G.call(ctx,KILL,{o,0,0,0,0,0,0,0},wml.read_f32(HARM),{{87,1,0},{95,1,0}})
  return true
 end)==true
end
-- A place for the next one that nobody is looking at: next to the others, else out front, else some way around the player.
function W:corner(ctx,p,at)
 local E,hall,spots=self.field.body,self.field.hall,{}
 local first
 for _,m in ipairs(self.team) do if m.at then first=m.at;break end end
 if first then for i=0,5 do spots[#spots+1]={first[1]+math.sin(i*math.pi/3)*1.5,first[2],first[3]+math.cos(i*math.pi/3)*1.5} end
 elseif flat(at,W.home)<W.home[4] then for _,v in ipairs(W.front) do spots[#spots+1]=v end
 else
  for i=0,11 do
   local far=22+(i%3)*7
   spots[#spots+1]={at[1]+math.sin(i*math.pi/6)*far,at[2],at[3]+math.cos(i*math.pi/6)*far}
  end
 end
 for _,v in ipairs(spots) do
  local taken
  for _,m in ipairs(self.team) do if m.at and flat(m.at,v)<1 then taken=true end end
  if not taken and flat(at,v)>8 and hall:unseen(ctx,p,v[1],v[2],v[3]) then
   local y=E:floor(ctx,v[1],v[2],v[3])
   if y and math.abs(y-v[2])<2 then return {v[1],y,v[3],math.atan(at[1]-v[1],at[3]-v[3])} end
  end
 end
end
-- Saints for the job: the ones who were just getting orders, others who hang around, then new ones. The new ones are never
-- made where the player could see it. They wait where they are until the player comes by.
function W:gather(ctx,p,at,want,dt)
 self.calling=(self.calling or 0)-dt
 self.gathered=(self.gathered or 0)+dt
 if #self.team>=want or self.gathered>(#self.team==0 and W.join*2 or W.join) or self.calling>0 or (self.sentFor or 0)>want then return end
 self.calling=.4
 local F=self.F
 local function has(h) for _,m in ipairs(self.team) do if m.h==h then return true end end end
 local best,d
 for _,v in ipairs(self.field.hall.street or {}) do
  if v.x and F.people.alive(v.id) and living(v.o) and r32(v.o+LEADER)~=r32(p+68) and not has(v.id) then
   local e=flat(at,{v.x,v.y,v.z})-(v.id==self.told and 50 or 0)
   if e<30 and (not d or e<d) then best,d=v.id,e end
  end
 end
 if best then
  F.guards_joining[#F.guards_joining+1]={handle=best,tries=0,name="A Saint",quiet=true}
  self.team[#self.team+1]={h=best,time=0}
  return
 end
 local spot=self:corner(ctx,p,at)
 local h=spot and F.spawn_guard(ctx,p,W.saints[1+#self.team%#W.saints],spot)
 if h then self.sentFor=(self.sentFor or 0)+1;self.team[#self.team+1]={h=h,time=0,at=spot,wait=true} end
end
-- The player has come to them: the whole group comes along.
function W:greet(at,c)
 local come
 for _,m in ipairs(self.team) do
  local o=m.wait and self:object(m.h)
  if living(o) and flat(at,{self.G.vec(o+20)})<W.meet then come=true end
 end
 local n=0
 self.meeting=nil
 for i=#self.team,1,-1 do
  local m=self.team[i]
  if m.wait then
   local o=self:object(m.h)
   if come and living(o) then
    m.wait,m.time=nil,0
    local q=self.F.guards_joining
    q[#q+1]={handle=m.h,tries=0,name="A Saint",quiet=true}
   elseif not living(o) or flat(at,m.at)>W.far then
    -- The player went without them.
    local J=self.field.jobs
    J.left[#J.left+1]=m.h
    table.remove(self.team,i)
   else m.time,n,self.meeting=0,n+1,m.at end
  end
 end
 c.waiting=n>0 and n or nil
end
function W:count(ctx,p,c,dt)
 local n,alive=0,0
 for i=#self.team,1,-1 do
  local m=self.team[i]
  m.time=m.time+dt
  local o=self:object(m.h)
  if o and not m.joined then m.joined=r32(o+LEADER)==r32(p+68) and r32(p+68)~=0 end
  -- Down is down: nobody helps them up.
  local down=o and r32(o+DOWN) or 0
  if down~=0 and down~=NOBODY and not m.ended then
   m.ended=true
   if m.joined and self.task and self.task.kind=="hold" then
    require("inner_crew").part(self.field.crew,ctx,p,o)
    m.dead=true
   end
   self:kill(ctx,o)
  end
  -- Sent home by the player, and gone since: nobody's loss.
  local home=not o and m.joined and not m.dead and not m.with
  if not living(o) then m.dead=true else m.with=r32(o+LEADER)==r32(p+68) end
  if home or not m.joined and (m.dead or m.time>W.join) then table.remove(self.team,i)
  elseif m.joined then n=n+1;if not m.dead then alive=alive+1 end end
 end
 c.team,c.alive=n,alive
end
-- Rivals on these spots, as many as asked for.
-- foe: a gang's number, "police" or "saints". into: the list they go on, the rivals by default.
function W:post(ctx,p,foe,spots,want,clear,into)
 local J,E=self.field.jobs,self.field.body
 local side=W.strangers[foe]
 local models,guns=(side or Jobs.gangs[foe]).models,side and side.guns or W.guns
 into=into or self.crowd
 local model=models[math.random(#models)]
 local n=0
 for _,v in ipairs(spots) do
  if n>=want then break end
  local y=E:floor(ctx,v[1],v[2],v[3])
  if y and math.abs(y-v[2])<1.2 and not (clear and E:hit(ctx,clear[1],y+1,clear[3],v[1],y+1,v[3])) then
   local h,o=J:person(ctx,p,model,{v[1],y,v[3]})
   if not h then break end
   E.who="a rival"
   E:arm(ctx,o,guns[math.random(#guns)])
   into[#into+1]=h
   self.sides=self.sides or {}
   self.sides[h]=foe
   n=n+1
  end
 end
 return n
end
local ring
function W.around(...) return ring(...) end
function ring(at,first,step)
 local out={}
 for i=0,11 do
  local t=i*math.pi/6
  local d=first+(i%3)*step
  out[#out+1]={at[1]+math.sin(t)*d,at[2],at[3]+math.cos(t)*d}
 end
 return out
end
-- They stand there from the first look. near: the distances they are made at.
function W:stand(ctx,p,at,to,dt,fn)
 local d=flat(at,to)
 self.pause=(self.pause or 0)-dt
 if self.crowd or d>W.made or self.pause>0 then return end
 self.pause=1
 self.crowd={}
 local n=fn()
 -- The street out there may not be loaded yet: again a little nearer.
 if n==0 then self.crowd=nil;self.empty=(self.empty or 0)+(d<W.least and 1 or 0) end
 self.log("[IC] crew work: "..n.." rivals")
end
-- The nearest one of another side who is still up.
function W:opposite(o,h)
 local best,d
 local x,_,z=self.G.vec(o+20)
 for _,list in ipairs({self.crowd or {},self.allies or {}}) do
  for _,k in ipairs(list) do
   if self.sides[k]~=self.sides[h] then
    local q=self:object(k)
    if living(q) then
     local u,_,v=self.G.vec(q+20)
     local e=(u-x)^2+(v-z)^2
     if not d or e<d then best,d=q,e end
    end
   end
  end
 end
 return best
end
-- Marked, counted, and once the fight is on they shoot. first: whom they are busy with until then.
function W:fight(ctx,p,s,c,at,dt,on,first)
 if not self.crowd then return end
 local J,left,dots=self.field.jobs,0,{}
 self.order=(self.order or 0)-dt
 for i,h in ipairs(self.crowd) do
  local o=self:object(h)
  if living(o) then
   left=left+1
   dots[h]=o
   if on then
    wml.write_u8(o+3697,r8(o+3697)|0x10)
    if self.order<=0 then
     local who=first and living(first) and i==1 and first or p
     local m=not first and i%2==0 and self.team[1+i//2]
     m=m and not m.dead and self:object(m.h)
     -- Two sides who hate each other: until the player is close they only have eyes for each other, then every other one.
     local other=self.mixed and not (self.engaged and i%2==1) and self:opposite(o,h)
     J:attack(ctx,o,other or m or who)
    end
   end
  end
 end
 if on and self.order<=0 then
  for _,h in ipairs(self.allies or {}) do
   local o=self:object(h)
   local other=living(o) and self:opposite(o,h)
   if other then J:attack(ctx,o,other) end
  end
 end
 if self.order<=0 and on then self.order=4 end
 -- Whose corner it is hears about it: two or three of their stars, and never fewer than there were.
 local foe=self.guardOwner or s.task and s.task.foe
 if on and left>0 and foe and not self.hot then
  self.hot=true
  local now=r32(p+self.G.P.NOTORIETY+foe*24)
  local n=(self.field.api and self.field.api.random or math.random)()<.6 and 2 or 3
  if now>5 or now<n then self.F.set_notoriety(ctx,p,foe,n) end
 end
 local squares=J:squares(ctx,dots)
 self.F.innerFoes=not squares and next(dots) and dots or nil
 c.left=left
end

-- ------------------------------------------------------------ stores
function W:doors(ctx,rec,visit)
 local owner=visit or self
 if owner.opened or not self.G.pointer_ok(r32(rec+8)) then return end
 owner.opened=true
 self.field.guard:run("door",function()
  for i=0,math.min(6,r32(rec+12))-1 do
   local mover=r32(r32(rec+8)+i*4)
   local door=self.G.pointer_ok(mover) and self.G.call(ctx,DOOR,{r32(mover+156)}) or 0
   if self.G.pointer_ok(door) and r8(door+4)&4==0 then self.G.call(ctx,OPEN,{door,0,1}) end
  end
  return true
 end)
end
function W:clerk(rec)
 local ref=rec and r32(rec+24) or 0
 local o=self.G.pointer_ok(ref) and r32(ref+84) or 0
 return self.G.pointer_ok(o) and r32(o+72)==1 and o or nil
end
-- The safe is open and somebody took the money: that is a robbery. Only in that store: what a register somewhere else has in it
-- is nobody's business. At night the game keeps goods in the safe and no money, so there an open safe is enough.
-- Only the current loaded store can own an encounter. Retire our actors through
-- the ordinary cleanup queue, never touch the clerk or ambient customers.
function W:security(ctx,p,s,c,at,dt)
 local t=s.task
 local here=r32(p+INSIDE)
 local row,rec
 for _,v in ipairs(self.list or {}) do
  if here~=0 and t.stage~="switch" and t.stage~="return" and flat(at,v.at)<W.near and self:record(v.shop)==here then
   for i=t.next,#t.stores do if t.stores[i].id==v.id then row,rec=v,here;break end end
  end
  if row then break end
 end
 if self.guardShop and (not row or row.id~=self.guardShop) then
  for _,h in ipairs(self.crowd or {}) do table.insert(self.field.jobs.left,h) end
  self.guardShop,self.crowd,self.order,self.hot,self.guardOwner=nil,nil,nil,nil,nil
  self.field.jobs:squares(ctx,{})
  self.F.innerFoes=nil
 end
 if not row or not row.inside or #row.inside==0 or r8(rec+201)&16==0 then return end
 self.patrolled=self.patrolled or {}
 if not self.patrolled[row.id] then
  self.patrolled[row.id]=true
  local gang=self.field.jobs:owner(ctx,row.at)
  if type(gang)=="number" and Jobs.gangs[gang] and self.field.guard:allowed("stranger") then
   self.crowd={}
   self.guardShop,self.guardOwner=row.id,gang
   local spots={}
   for _,point in ipairs(row.inside) do if flat(at,point)>2 then spots[#spots+1]=point end end
   self:post(ctx,p,gang,spots,1)
  end
 end
 if self.guardShop then self:fight(ctx,p,s,c,at,dt,true) end
end
function W:robbed(p,t,c,night,ctx)
 local cash=r32(p+self.G.P.CASH)
 local here=r32(p+INSIDE)
 for i=t.next,#t.stores do
  local v=t.stores[i]
  local rec
  for name,row in pairs(W.stores) do if row[1]==v.id then rec=self:record(name) end end
  if rec then
   self.safes=self.safes or {}
   local open=r8(rec+201)&4~=0
   local close=here==rec or flat({self.G.vec(p+20)},v.at)<W.near
   if self.safes[v.id]==false and open and close then
    self.alarmed=self.alarmed or {}
    if not self.alarmed[v.id] then
     self.alarmed[v.id]=true
     local chance=t.high and math.min(.95,.6+.07*(t.next-1)) or t.foe and .65 or .35
     if (self.field.api.random or math.random)()<chance then
      self.field.guard:run("alarm",function()
       self.G.call(ctx,ALARM,{rec,p,0})
       local stars=r32(p+self.G.P.NOTORIETY+4*24)
       local level=t.high and math.min(3,1+(t.next-1)//2) or 1
       if stars<level then self.F.set_notoriety(ctx,p,4,level) end
       return true
      end)
     end
    end
    if night then c.got,c.goods=v.id,true else self.take=v.id;self.cash=cash end
   -- Gone without picking it up. The store has been robbed all the same.
   elseif self.take==v.id and not close then c.got,self.take=v.id,nil end
   if self.safes[v.id]==nil or not open or self.take==v.id then self.safes[v.id]=open end
  end
 end
 if self.take then
  if cash>self.cash then c.got,self.take=self.take,nil else self.cash=cash end
 end
end
function W:trouble(ctx,p,s,c,at,dt)
 local t=s.task
 local v
 for _,row in ipairs(self.list or {}) do if row.id==t.place.id then v=row end end
 if not v then return end
 local rec=self:record(v.shop)
 self:stand(ctx,p,at,v.at,dt,function()
  local E=self.field.body
  -- Inside only once the inside is there.
  local loaded=rec and r8(rec+201)&16~=0 and v.inside[1] and E:floor(ctx,v.inside[1][1],v.inside[1][2],v.inside[1][3])
  if not loaded then
   if flat(at,v.at)>55 then return 0 end
   return self:post(ctx,p,t.foe,ring(v.at,2,1.3),4,v.at)
  end
  self:doors(ctx,rec)
  local n=0
  if t.scene=="outside" then n=self:post(ctx,p,t.foe,ring(v.at,2,1.2),2,v.at)+self:post(ctx,p,t.foe,v.inside,2)
  else n=self:post(ctx,p,t.foe,v.inside,3) end
  if t.scene=="dead" then local o=self:clerk(rec);if living(o) then self:kill(ctx,o) end end
  return n
 end)
 local d=flat(at,v.at)
 c.near=self.crowd~=nil and d<W.inside
 if not c.near then self:fight(ctx,p,s,c,at,dt,false);return end
 local clerk=rec and self:clerk(rec)
 if t.scene=="inside" and rec and not self.rang then
  self.rang=true
  self.field.guard:run("alarm",function() self.G.call(ctx,ALARM,{rec,p,0}) return true end)
 end
 if t.scene=="dead" and not self.walked then
  -- They were on their way out.
  self.walked=true
  for _,h in ipairs(self.crowd) do
   local o=self:object(h)
   if living(o) then self.field.body.who="a rival";self.field.body:walk(ctx,o,v.at[1],v.at[2],v.at[3],1) end
  end
  self.order=3
 end
 self:fight(ctx,p,s,c,at,dt,true,t.scene=="inside" and living(clerk) and clerk or nil)
end

-- ------------------------------------------------------------ the truck or the car
function W:leaveCar()
 if self.car then table.insert(self.field.voxel.left,{handle=self.car.handle,where="task",name="task",id=0}) end
 self.car=nil
end
-- Troy waits where the police's car goes. He drove off after the drop, so he is asked for again once the player is on the
-- way back. crew:want says no until the first one of him is gone.
W.expect,W.reach,W.board=150,30,9
function W:await(s,at)
 local t,field=s.task,self.field
 local to=self.to and t.to and self.to[t.to.nav]
 if not to or field.crew:get(self.troy) or flat(at,to)>W.expect then return end
 self.troy=field.crew:want(t.name,"ride",field:beside(to),field:look(t.name))
 local a=self.troy and field.crew:get(self.troy)
 if a then a.drives=false end
end
-- Him and his body, while he stands there or sits in the car.
function W:waiting()
 local a=self.troy and self.field.crew:get(self.troy)
 local o=a and a.phase=="placed" and self.field.crew:object(a.id)
 if o and living(o) then return a,o end
end
-- He walks up to the delivered car, gets in and drives off. The car and he go in the dark.
function W:handoff(ctx,p,s,c,dt)
 local t,field=s.task,self.field
 local d=self.delivery
 if d and d.finished then
  if not field.screen.on then c.handoff="done" end
  return
 end
 local car=self.car and self:object(self.car.handle)
 local a,driver=self:waiting()
 if not car or not a then c.handoff="unavailable";return end
 local handle=self.car.handle
 if not d then
  if r32(p+self.G.P.VEHICLE)==handle then return end
  if flat({self.G.vec(car+20)},{self.G.vec(driver+20)})>W.reach or field.voxel:occupied(handle,driver) then c.handoff="unavailable";return end
  self.wheel=self.wheel or require("inner_wheel").new(self.G,field.guard)
  require("inner_trip").clear(field.crew,ctx,a)
  a.kind="call"
  d={actor=a.id,actorHandle=a.handle,handle=handle,time=0,walk=0}
  self.delivery=d
  if not self.wheel:enter(ctx,driver,car,0) then d.walk=W.board end
  return
 end
 if not d.off then
  if not self.wheel:inside(driver,car) then
   d.walk=d.walk+dt
   -- Something is in the way of the door.
   if d.walk>=W.board and (d.put or field.voxel:occupied(handle,driver) or not field.jobs:seat(ctx,driver,car,0)) then c.handoff="unavailable" end
   d.put=d.walk>=W.board or nil
   return
  end
  local far=require("inner_leave").far
  if not self.wheel:go(ctx,car,{far[math.random(#far)]},false) then c.handoff="unavailable";return end
  self.wheel:limit(car,W.mph)
  d.off=true
 end
 d.time=d.time+dt
 if not d.fade and d.time>=3 then
  if field.screen.on then return end
  d.fade=field.screen:start(ctx,{out=.5,hold=.5,back=.6,run=function(dark)
   local player=self.G.player()
   local current=field.crew:get(d.actor)
   local companion=field.crew:object(d.actor)
   local vehicle=self:object(d.handle)
   if self.delivery~=d or s.task~=t or not player or player==0 or not vehicle or not living(companion)
    or not current or current.handle~=d.actorHandle
    or r32(companion+self.G.P.VEHICLE)~=d.handle
    or r32(player+self.G.P.VEHICLE)==d.handle
    or field.voxel:occupied(d.handle,companion) then return end
   field.crew:remove(dark,d.actor,"drove off after the delivery")
   self.F.people.destroy(dark,d.handle)
   self.car=nil
   d.finished=true
  end})
  if not d.fade then c.handoff="unavailable" end
 elseif d.fade and not field.screen.on then
  c.handoff=d.finished and "done" or "unavailable"
 end
end
function W:stash(ctx,p,s,w,c,at,dt,free)
 local t,G,voxel=s.task,self.G,self.field.voxel
 local v=self.car
 local o=v and self:object(v.handle)
 if v and not o then
  if t.stage=="bring" then c.wrecked=true else self.car=nil end
  return
 end
 if o then
  local pos={G.vec(o+20)}
  v.at=pos
  local hp=r32(o+G.V.HP)
  c.inside=r32(p+G.P.VEHICLE)==v.handle and r32(p+G.P.NOT_DRIVING)==0
  c.wrecked=hp==0 or hp>=0x80000000 or nil
  c.far=not c.inside and flat(at,pos)>W.lost or nil
  local to=self.to and (t.to and self.to[t.to.nav] or self.to[t.name])
  c.there=to and flat(pos,to)<W.brought and math.abs(pos[2]-to[2])<6 or nil
  local stars=r32(p+G.P.NOTORIETY+4*24)
  c.hot=stars>0 and stars<=5 or nil
  if t.police and t.stage=="bring" then
   if free then self:await(s,at) end
   c.met=self:waiting()~=nil or nil
  end
  -- The police miss it at once.
  if c.inside and t.police and not self.hunted then self.hunted=true;self.F.set_notoriety(ctx,p,4,math.max(2,stars<=5 and stars or 0)) end
  if c.wrecked and t.stage=="go" then self:leaveCar() end
  return
 end
 self.lot=(self.lot or 0)-dt
 local a=t.place.at
 local d=flat(at,a)
 if t.stage~="go" and t.stage~="riding" or not free or self.lot>0 or d>W.made or d<8 then return end
 self.lot=1
 if not self.field.guard:allowed("car") or not self.field.guard:allowed("probe") then return end
 for _,q in ipairs({{0,0},{6,0},{-6,0},{0,6},{0,-6}}) do
  local spot={a[1]+q[1],a[2],a[3]+q[2],a[4] or 0}
  local floor=(d>W.sight or self.field.hall:unseen(ctx,p,spot[1],spot[2],spot[3])) and voxel:clear(ctx,spot[1],spot[2],spot[3],spot[4])
  if floor then
   local h=voxel:make(ctx,t.model,nil,spot,floor)
   if h then
    self.car={handle=h,at={spot[1],floor,spot[3]}}
    -- Somebody keeps an eye on it. The police need nobody for that.
    if not t.police and t.foe then self.crowd={};if self:post(ctx,p,t.foe,ring({spot[1],floor,spot[3]},4,1),2)==0 then self.crowd=nil end end
   else c.wrecked=true end
   return
  end
 end
end

-- ------------------------------------------------------------ somebody of ours at the wheel
-- Whoever asked, out of the church and with us. nil when they are not there.
function W:person(ctx,s,name)
 local field=self.field
 name=name or s.task.name
 for _,a in ipairs(field.crew.list) do
  if a.name==name and a.handle then
   local o=field.crew:object(a.id)
   if o then return a,o end
  end
 end
end
function W:along(ctx,p,s,name)
 local field=self.field
 local a,o=self:person(ctx,s,name)
 if not a or a.phase~="placed" then return end
 field.body.who=a.name
 field.body:halt(ctx,o)
 local h=field.hall.V:get(a.id)
 if h then h.o=o;field.hall.V:ready(ctx,h) end
 field.hall:take(a.id)
 a.kind,a.free="call",true
 a.phase,a.time,a.sent,a.hold="joining",0,nil,W.join
 return true
end
function W:ride(ctx,p,s,c,at,dt,free)
 local t,field,G=s.task,self.field,self.G
 local J,Voxel=field.jobs,require("inner_voxel")
 local a,o=self:person(ctx,s)
 local r=self.trip
 if t.stage=="car" then
  if not a then c.noCar="gone";return end
  if self.failed then c.noCar=true;return end
  if r then
   if r.shifted and field.screen.on then return end
   c.seated=r.done and r32(p+G.P.VEHICLE)==r.handle or nil
   if r.done and not c.seated then c.noCar="out" end
   return
  end
  -- What was just said is heard first.
  self.said=(self.said or 0)+dt
  if not free or self.said<2.5 or field.talkTo and self.said<8 then return end
  r={time=0}
  self.trip=r
  local V=field.hall.V:get(a.id)
  if V then V.o=o;field.hall.V:ready(ctx,V) end
  field.hall:take(a.id)
  -- Ours, and in nobody's party: a follower does not drive.
  a.kind,a.phase,a.time="call","away",0
  local started=field.screen:start(ctx,{out=.5,hold=1.4,back=.6,run=function(k)
   local q=G.player()
   if q==0 or s.task~=t or self.trip~=r or t.stage~="car" then self.failed=true;return end
   local own=field.voxel.car
   local handle=own and own.id==a.id and own.where=="church" and field.voxel:object(own) and own.handle
   if not handle then
    local m=Voxel.cars[t.name]
    local tried=0
    for _,list in ipairs({Voxel.lots,W.curb}) do
     for _,spot in ipairs(list) do
      tried=tried+1
      local floor=not handle and field.voxel:clear(k,spot[1],spot[2],spot[3],spot[4])
      handle=handle or floor and field.voxel:make(k,m[1],m[2],spot,floor) or nil
      if handle then r.made=handle;break end
     end
     if handle then break end
    end
    if not handle then self.log("[IC] "..t.name.."'s ride: no room for a car on "..tried.." spots") end
   end
   local car=handle and self:object(handle)
   local live,driver=self:person(k,s)
   if car and live==a and driver and J:seat(k,driver,car,0) and J:seat(k,q,car,1) then
    r.handle,r.done=handle,true
    local spot=t.police and W.approach(t.place.at)
    if spot and r32(q+G.P.VEHICLE)==handle and r32(driver+G.P.VEHICLE)==handle and self:object(handle)==car then
     self.F.teleport_to(k,q,spot[1],spot[2],spot[3])
     r.shifted=true
    end
   else
    self.log(string.format("[IC] %s's ride failed: car %s, driver %s, player in it %s",t.name,tostring(car~=nil),tostring(driver~=nil),tostring(car~=nil and r32(q+G.P.VEHICLE)==handle)))
    self.failed=true
   end
  end})
  if not started then self.log("[IC] "..t.name.."'s ride: the screen did not go dark");self.failed=true end
  return
 end
 if not r or not r.handle then return end
 local car=self:object(r.handle)
 c.seated=car~=nil and r32(p+G.P.VEHICLE)==r.handle
 if t.stage=="riding" and car then
  self.wheel=self.wheel or require("inner_wheel").new(G,field.guard)
  local pos={G.vec(car+20)}
  local to=t.place and t.place.at or t.stores and t.stores[t.next].at
  r.time=r.time+dt
  if not c.seated then return end
  if t.police and to and flat(pos,to)<=91.44 and math.abs(pos[2]-to[2])<6 then
   if r.time>=3 then c.arrived=true;self.wheel:idle(ctx,car) end
   return
  end
  -- Under way, and again when they got stuck.
  if not r.still or flat(pos,r.still)>4 then r.still,r.stuck=pos,0 else r.stuck=r.stuck+dt end
  if to and (not r.tries or r.stuck>12) then
   r.tries=(r.tries or 0)+1
   r.stuck,r.go=0,self.wheel:go(ctx,car,{to},true)
   if r.go then self.wheel:limit(car,W.mph) end
   if r.tries>3 and not r.go then c.driveFailed=true end
  end
  if to and not t.police and flat(pos,to)<22 then c.arrived=true end
  if c.arrived or c.driveFailed or t.time+dt>T.limit.ride then self.wheel:idle(ctx,car) end
 end
end
-- The player is out: they drive off, or get out, too.
function W:part(ctx,p,s)
 local r,t,field=self.trip,s.task,self.field
 if not r or r.over or t.stage=="car" or t.stage=="riding" or t.stage=="out" then return end
 local a=self:person(ctx,s)
 if not r.handle then
  -- No ride after all. Nobody is left standing there waiting for one.
  r.over=true
  if not a or a.phase~="away" then return end
  if t.leaves then a.farewell=true;field.crew:release(a.id)
  else a.free=true;a.phase,a.time,a.sent,a.hold="joining",0,nil,W.join end
  return
 end
 r.over=true
 local car=self:object(r.handle)
 if r.made or t.leaves then table.insert(field.voxel.left,{handle=r.handle,where="task",name=t.name,id=0,drives=true}) end
 if not a then return end
 if t.leaves then
  if car and self.wheel then
   local far=require("inner_leave").far
   if self.wheel:go(ctx,car,{far[1+math.floor(math.random()*#far*.9999)]},false) then self.wheel:limit(car,W.mph) end
   if field.voxel.car and field.voxel.car.handle==r.handle then field.voxel.car=nil end
  end
  a.out,a.drives=true,r.handle
  field.crew:release(a.id)
 else
  a.free=true
  a.phase,a.time,a.sent,a.hold="joining",0,nil,W.join
 end
end

-- Use the same checked parking lots, ownership and cleanup as stash vehicles.
function W:getaway(ctx,p,t,c,at,dt)
 local V=self.field.voxel
 if not self.field.guard:allowed("car") or not self.field.guard:allowed("probe") then c.unavailable=true;return end
 if t.stage~="switch" then
  local best=850
  for _,lot in ipairs(W.lots) do
   local offset=math.abs(flat(at,lot.at)-1609)
   if not lot.police and offset<best then c.getaway,best=lot.at,offset end
  end
  c.passengers=r32(p+self.G.PARTY_COUNT)
  return
 end
 if self.car then
  local o=self:object(self.car.handle)
  if not o then c.unavailable=true;return end
  local hp=r32(o+self.G.V.HP)
  c.unavailable=hp==0 or hp>=0x80000000
  self.car.at={self.G.vec(o+20)}
  c.switched=not c.unavailable and r32(p+self.G.P.VEHICLE)==self.car.handle and r32(p+self.G.P.NOT_DRIVING)==0
  return
 end
 local spot=t.getaway
 local d=flat(at,spot)
 if d>W.made then return end
 self.lot=(self.lot or 0)-dt
 if self.lot>0 then return end
 self.lot=1
 self.tries=(self.tries or 0)+1
 if self.tries>12 then c.unavailable=true;return end
 if d<8 or d<W.sight and not self.field.hall:unseen(ctx,p,spot[1],spot[2],spot[3]) then return end
 local y=V:clear(ctx,spot[1],spot[2],spot[3],spot[4])
 if not y then return end
 local h=V:make(ctx,t.model,nil,spot,y)
 if h then self.car={handle=h,at=spot} else c.unavailable=true end
end
-- ------------------------------------------------------------ every update
local function releasePair(self)
 local u=self.pair
 self.pair=nil
 if not u then return end
 local crew=self.field.crew
 for _,name in ipairs(u.now.t.crew) do
  local a=u:one(name)
  if a and a.group==u.now.t then
   a.group=nil
   if a.handle then a.farewell=true end
   crew:release(a.id)
  end
 end
end
function W:pairTick(ctx,p,t,c,dt,free)
 if not self.pair then
  self.pair=require("inner_outing_field").new(self)
  self.pair.now={t=t}
 end
 local u=self.pair
 if not t.joined then u:gather(ctx,p,t,c,dt,free) end
 for _,name in ipairs(t.crew) do
  local a,o=u:one(name)
  if not a or a.group~=t or a.phase~="with" or not living(o) then
   if t.joined then c.lost=true end
   return
  end
 end
 c.pair=true
 if self.wave~=t.round then
  for _,h in ipairs(self.crowd or {}) do self.field.jobs.left[#self.field.jobs.left+1]=h end
  self.defeated=nil;self.crowd,self.pause,self.empty,self.order,self.hot,self.wave=nil,nil,nil,nil,nil,t.round
 end
 return true
end
function W:special(ctx,p,s,w,t,c,at,dt,free)
 if not free or s.phase~="idle" then return end
 local G,F=self.G,self.F
 if t.kind=="canal" then
  local a,o=self:person(ctx,s)
  if not a or a.id~=t.guest or not living(o) then c.lost=true;return end
  -- The game lets go of him for a moment now and then. That is not him leaving.
  local with=a.phase=="with" and r32(o+LEADER)==r32(p+68)
  if with then t.apart=0 elseif t.apart then t.apart=t.apart+dt end
  c.joined=with or t.apart~=nil and t.apart<W.slip
  local car=r32(p+G.P.VEHICLE)
  c.seated=c.joined and car~=0 and car~=NOBODY and car==r32(o+G.P.VEHICLE) and r32(p+G.P.NOT_DRIVING)==0
  c.bank=flat(at,t.place.at)<22 and math.abs(at[2]-t.place.at[2])<5
  if t.stage=="crew" then
   if not c.joined then c.crewGone=true;return end
   local to=t.place.at
   self:stand(ctx,p,at,to,dt,function()
    return self:post(ctx,p,2,ring(to,5,2),3,to)
   end)
   if (self.empty or 0)>=6 then c.crewGone="empty";return end
   if self.crowd then
    t.fighting=t.fighting or flat(at,to)<W.near
    if t.fighting and flat(at,to)>W.far then c.crewGone=true;return end
    self:fight(ctx,p,s,c,at,dt,t.fighting)
    c.crewLive=true
    local allDown=true
    for _,h in ipairs(self.crowd) do
     local target=self:object(h)
     self.defeated=self.defeated or {}
     if living(target) then allDown=false
     elseif target then self.defeated[h]=true
     -- (the game clears bodies away; only one who was never seen to fall is missing)
     elseif not self.defeated[h] then c.crewGone=true;return end
    end
    c.crewDone=t.fighting and #self.crowd>0 and allDown
   end
   return
  end
  c.shore=c.joined and self.field.body:onFoot(p) and flat(at,t.place.at)<10 and math.abs(at[2]-t.place.at[2])<3 and flat(at,{G.vec(o+20)})<14
  return
 end
 local j=t.job
 if t.stage=="go" then c.enter=flat(at,t.place.at)<34;return end
 local to=t.place.at
 local range=flat(at,to)
 if not t.made and range<38 then
  t.try=(t.try or 0)-dt
  if t.try>0 then return end
  t.try=.5
  local spots={to,j.high and {290.1,3.9,150.4} or {258.3,-6.4,142.7}}
  for i=1,j.count do
   local a=spots[i]
   local y=self.field.body:floor(ctx,a[1],a[2],a[3])
   if not y or math.abs(y-a[2])>1 then
    t.attempts=(t.attempts or 0)+1
    if t.attempts>=24 then c.lost=true end
    return
   end
  end
  if r32(p+G.PARTY_COUNT)+j.count>math.min(10,self.field.cap or 0) or F.people.models()+j.count>F.people.most then c.lost=true;return end
  for i=1,j.count do
   local n=i==1 and j.person
   if n and not self.field.crew:absent(n) then c.lost=true;return end
   local m=n and require("inner_crew").models[n]
   local spec=m and {m[1][self.field:look(n)],n,m[2]} or W.saints[i]
   local h=F.spawn_guard(ctx,p,spec,spots[i])
   if not h then c.lost=true;return end
   self.team[i]={h=h,at=spots[i],wait=true,time=0,label=n or "Saint "..i,rescue=true}
  end
  t.made=true
  self.crowd,self.allies,self.mixed,self.engaged={},{},j.side=="clash" or j.side=="war",nil
  local inside=j.high and ring(to,4,1.5) or {{257.8,-6.4,140.4},{257.6,-6.4,143}}
  local outside=W.pavement
  self:post(ctx,p,t.foe or "police",inside,2)
  if j.side=="police" then self:post(ctx,p,"police",outside,2,W.doorstep)
  elseif self.mixed then
   self:post(ctx,p,"police",outside,2,W.doorstep)
   if j.side=="war" then self:post(ctx,p,"saints",W.early,2,W.doorstep,self.allies) end
  else self:post(ctx,p,t.foe,outside,2,W.doorstep) end
  self.log(string.format("[IC] rescue (%s): %d against, %d for",j.side or "gang",#self.crowd,#self.allies))
  if r32(p+G.P.NOTORIETY+96)<2 then F.set_notoriety(ctx,p,4,2) end
 end
 if not t.made then return end
 c.far=t.stage=="find" and range>W.far
 c.health={}
 local nearest
 local all=true
 for _,m in ipairs(self.team) do
  local o=self:object(m.h)
  if not living(o) then c.lost=true;c.dead=o~=nil or nil;return end
  local pos={G.vec(o+20)}
  local d=flat(at,pos)
  nearest=math.min(nearest or d,d)
  local vertical=math.abs(at[2]-pos[2])
  if t.stage=="find" and m.wait and d<7 and vertical<2.5 then
   m.wait=nil
   table.insert(F.guards_joining,{handle=m.h,tries=0,name=m.label,quiet=true})
  end
  local follows=r32(o+LEADER)==r32(p+68)
  if follows then m.time=0 end -- (one long wait counts, not every short one of the whole way added up)
  if not m.wait and not follows then
   m.time=m.time+dt
   if m.time>W.join then c.lost=true;return end
  end
  if not follows or m.wait or t.stage=="home" and (d>24 or vertical>6) then all=false end
  table.insert(c.health,{name=m.label,part=math.min(1,wml.read_f32(o+HEALTH)/math.max(1,r32(o+G.P.HEALTH_MAX)))})
 end
 if t.stage=="home" then c.far=nearest~=nil and nearest>W.lost end
 if self.crowd and t.stage=="find" then
  -- Nobody shoots before the player is there (they had until then: at the ones in the cells).
  if not self.engaged then
   for _,h in ipairs(self.crowd) do
    local o=self:object(h)
    if o then
     local pos={G.vec(o+20)}
     if not living(o) or flat(at,pos)<14 and math.abs(at[2]-pos[2])<3.5 then self.engaged=true;break end
    end
   end
  end
  self:fight(ctx,p,s,c,at,dt,self.engaged or self.mixed,p)
 end
 c.joined=all
 c.home=t.stage=="home" and range<16 and math.abs(at[2]-to[2])<6
end
function W:tick(ctx,p,s,w,at,dt,free)
 self.s=s
 if self.task and self.task~=s.task then self:over(ctx,p,s) end
 if not s.task then
  if free and s.phase=="idle" then self:survey(ctx,p,at,dt) end
  if self.offer then self.offer.actorRoom=4-#self.field.crew.list;self.offer.room=math.max(0,math.min(3,(self.field.cap or 10)-r32(p+self.G.PARTY_COUNT),10-r32(p+self.G.PARTY_COUNT))) end
  w.tasks,w.task=self.offer,nil
  return
 end
 local t=s.task
 local c={}
 w.task=c
 if t.outing then
  self.task=t
  self.outing=self.outing or require("inner_outing_field").new(self)
  if s.phase=="idle" then self.outing:tick(ctx,p,s,w,c,at,dt,free) end
  return
 end
 if self.task~=t then self.task=t;if t.with and not t.ride then self:along(ctx,p,s) end end
 if t.special then return self:special(ctx,p,s,w,t,c,at,dt,free) end
 if t.duo and (s.phase~="idle" or not self:pairTick(ctx,p,t,c,dt,free)) then return end
 if free and (t.team or 0)>0 then self:gather(ctx,p,at,t.team,dt) end
 self:greet(at,c)
 self:count(ctx,p,c,dt)
 local a,o=self:person(ctx,s)
 c.beside=o~=nil and living(o) and a.phase=="with" and flat(at,{self.G.vec(o+20)})<15 or nil
 c.down=w.down or nil
 if s.phase~="idle" then return end
 if t.ride then self:ride(ctx,p,s,c,at,dt,free);self:part(ctx,p,s) end
 if t.stage=="car" then return end
 if t.kind=="rob" then
  if free then
   self:security(ctx,p,s,c,at,dt)
   local church=self.to and self.to.Gat
   c.churchAvailable=church~=nil
   c.atChurch=church and flat(at,church)<W.brought and math.abs(at[2]-church[2])<6
   if t.stage=="switch" then self:getaway(ctx,p,t,c,at,dt)
   elseif t.stage~="return" then
    self:robbed(p,t,c,w.hour and (w.hour>=22 or w.hour<6),ctx)
    if t.high and t.next==#t.stores and c.got and w.cops then self:getaway(ctx,p,t,c,at,dt) end
   end
  end
 elseif t.kind=="stash" then
  if t.stage=="handoff" then
   if free then self:handoff(ctx,p,s,c,dt) end
   return
  end
  self:stash(ctx,p,s,w,c,at,dt,free)
  if self.crowd then
   self:fight(ctx,p,s,c,at,dt,t.stage=="go" and self.car~=nil and flat(at,self.car.at)<W.near or t.stage=="bring" and flat(at,self.car and self.car.at or at)<W.near)
   c.left=nil
  end
 elseif free and t.kind=="check" then self:trouble(ctx,p,s,c,at,dt);c.far=flat(at,t.place.at)>W.far
 elseif free and t.kind=="turf" then
  local to=t.place.at
  self:stand(ctx,p,at,to,dt,function() return self:post(ctx,p,t.foe,ring(to,2.5,1.6),t.sites and math.min(5,20-t.count) or t.want or math.random(3,5),to) end)
  c.near=self.crowd~=nil and flat(at,to)<W.near
  c.far=flat(at,to)>W.far
  self:fight(ctx,p,s,c,at,dt,c.near or t.stage=="fight")
  if t.duo and self.crowd then
   c.confirmed=0
   for _,h in ipairs(self.crowd) do
    local o=self:object(h)
    self.defeated=self.defeated or {}
    if o and wml.read_f32(o+HEALTH)<=0 then self.defeated[h]=true end
    if self.defeated[h] then c.confirmed=c.confirmed+1 end
   end
   if c.left==0 and c.confirmed==0 then c.lost=true end
  end
 end
 -- Nobody could be put there, however near the player came.
 if t.duo and (self.empty or 0)>=6 then c.lost=true;return end
 if (self.empty or 0)>=6 then c.near,c.left=true,t.stage=="fight" and 0 or 1 end
end
-- What was made for the job goes once the player is some way off. The Saints who came along stay with the player.
function W:clean(ctx)
 if ctx then releasePair(self) end
 if self.delivery and self.car then
  local crew=self.field.crew
  local actor=crew:get(self.delivery.actor)
  if actor and self.delivery.off then
   actor.out,actor.drives=true,self.delivery.handle
   crew:release(actor.id)
  end
 end
 -- He was waiting for a car that is not coming, or could not take it.
 local late=self.troy and self.field.crew:get(self.troy)
 if late and late.phase~="leaving" then
  if not late.out then late.farewell=true end
  self.field.crew:release(late.id)
 end
 self.troy=nil
 self.pair,self.wave,self.defeated=nil,nil,nil
 local J=self.field.jobs
 for _,h in ipairs(self.crowd or {}) do J.left[#J.left+1]=h end
 for _,h in ipairs(self.allies or {}) do J.left[#J.left+1]=h end
 self.allies,self.sides,self.mixed,self.engaged=nil,nil,nil,nil
 for _,m in ipairs(self.team) do
  if m.rescue then
   local q=self.F.guards_joining or {}
   for i=#q,1,-1 do if q[i].handle==m.h then table.remove(q,i) end end
  end
  if m.rescue and ctx or not m.rescue and m.wait then J.left[#J.left+1]=m.h end
 end
 self.meeting=nil
 if ctx then J:squares(ctx,{}) end
 self.F.innerFoes=nil
 self:leaveCar()
 local r=self.trip
 if r and not r.over and r.made then table.insert(self.field.voxel.left,{handle=r.made,where="task",name="task",id=0}) end
 self.crowd,self.pause,self.empty,self.order,self.opened,self.rang,self.walked=nil,nil,nil,nil,nil,nil,nil
 self.safes,self.take,self.cash,self.hunted,self.trip,self.failed,self.lot=nil,nil,nil,nil,nil,nil,nil
 self.patrolled,self.guardShop,self.alarmed,self.guardOwner,self.tries=nil,nil,nil,nil,nil
 self.sentFor,self.hot=nil,nil
 self.delivery=nil
 self.team,self.calling,self.gathered,self.told,self.task,self.said={},nil,nil,nil,nil,nil
end
function W:over(ctx,p,s)
 local t,v=self.task,self.car
 if ctx and p and p~=0 then
  for _,m in ipairs(self.team) do
   local o=self:object(m.h)
   local q=self.F.guards_joining or {}
   for i=#q,1,-1 do if q[i].handle==m.h then table.remove(q,i) end end
   if living(o) and not m.wait then require("inner_crew").part(self.field.crew,ctx,p,o) end
  end
 end
 if t.kind=="canal" then
  local a=self.field.crew:get(t.guest)
  if a and a.name=="Gat" and a.kind=="call" then a.farewell=true;self.field.crew:release(t.guest) end
 end
 if t.special or t.duo then self:clean(ctx);return end
 if t.outing then self.outing:over(ctx,t);self:clean(ctx);return end
 -- Delivered: gone in the dark.
 local deliver=self.to and (t.to and self.to[t.to.nav] or self.to[t.name])
 if v and t.stage=="bring" and deliver and flat(v.at,deliver)<W.brought then
  local handle=v.handle
  self:leaveCar()
  self.field.screen:start(ctx,{out=.5,hold=1,back=.7,run=function(c)
   local q=self.G.player()
   if self.F.people.alive(handle) and (q==0 or r32(q+self.G.P.VEHICLE)~=handle) then self.F.people.destroy(c,handle) end
  end})
 end
 -- Whoever was still on the way with the player goes their own way.
 local a
 for _,x in ipairs(self.field.crew.list) do if x.name==t.name and (x.phase=="away" or t.cancelled and x.kind=="call" and t.with and not x.backup) then a=x end end
 if a then if t.cancelled then a.rimFade,a.farewell=true,true end;a.phase,a.time="placed",0;self.field.crew:release(a.id) end
 self:clean(ctx)
end
-- A story mission or a scene is starting: the job is off.
function W:leave(ctx)
 -- (a stronghold is what they were sent to: that goes on)
 local t=self.s and self.s.task
 if ctx and t and t.kind=="hold" and not t.duo then return end
 if t and t.kind=="rescue" then
  self.s.data.station=nil
  if ctx and self.task==t then self:over(ctx,self.G.player(),self.s) end
 end
 if t and t.outing and self.outing then self.outing:over(ctx,t) end
 if self.s then self.s.task,self.s.taskAsk=nil,nil end
 self:clean(ctx)
end
function W:drop()
 if self.s then self.s.task,self.s.taskAsk=nil,nil end
 self.outing=nil
 self.crowd,self.car,self.trip=nil,nil,nil
 self:clean()
 self.list,self.owners,self.known,self.offer,self.at,self.to,self.s=nil,nil,nil,nil,nil,nil,nil
 self.cursor,self.wait=0,0
end
-- Where the map leads.
function W:goal(s)
 local t=s.task
 if not t or s.phase~="idle" or t.stage=="car" then return end
 if t.kind=="canal" and t.stage=="choice" then return end
 if t.special then self.field.bare=t.place.at;return "@task."..t.kind.."."..t.stage end
 if t.duo and not t.joined then return end
 if t.outing then return self.outing and self.outing:goal(t) end
 if self.meeting and s==self.s then
  self.field.bare={self.meeting[1],self.meeting[2],self.meeting[3]}
  return "@task."..t.kind..".meet"
 end
 if t.kind=="hold" or t.stage=="handoff" then return end
 local to,name,nav
 if t.kind=="rob" and t.stage=="switch" then to,name=self.car and self.car.at or t.getaway,"getaway"
 elseif t.kind=="rob" and t.stage=="return" then to,name,nav=self.to and self.to.Gat,"church",T.to.Gat.nav
 elseif t.kind=="rob" then to,name=t.stores[t.next].at,t.stores[t.next].id;nav=S..name
 elseif t.kind=="stash" and t.stage=="bring" then
  if s==self.s and self.car and r32(self.G.player()+self.G.P.VEHICLE)~=self.car.handle then to,name=self.car.at,"back"
  else to,name,nav=self.to and (t.to and self.to[t.to.nav] or self.to[t.name]),"to",t.to and t.to.nav or T.to[t.name] and T.to[t.name].nav end
 elseif t.kind=="stash" and self.car then to,name=self.car.at,"car"
 else to,name,nav=t.place.at,t.duo and "place"..t.foe or "place",t.kind=="check" and S..t.place.id or t.place.nav end
 if not to then return end
 self.field.bare={to[1],to[2],to[3]}
 -- A place the game knows by name gets its square on the map and the light on the ground as well.
 return nav or "@task."..t.kind.."."..name
end
return W
