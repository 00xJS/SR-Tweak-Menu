-- Somebody called for help in the middle of a story mission or a stronghold (2.6.183). Whoever would come along in free
-- roam (level 4, or they owe the player one) comes here too, unless the mission has them in it already. They are made
-- out of sight and drive up, nothing goes dark in the middle of a fight, and they stay when it is over.
-- busy: who the mission puts into the world itself, or keeps away (party_add and the casts in the game's own scripts).
local P=require("inner_progress")
local B={away={8,14},patience=240,behind=34}
B.busy={tss02={"Julius","Troy"},lc02={"Dex","Troy"},lc06={"Dex"},lc07={"Julius","Dex"},lc09={"Dex"},lc10={"Dex"},
 vk01={"Gat","Aisha"},vk02={"Aisha","Gat"},vk04a={"Gat"},vk06a={"Gat"},vk06b={"Gat"},vk07={"Julius","Gat"},vk08={"Gat"},vk09={"Gat"},
 wr01={"Lin"},wr02={"Lin","Troy"},wr03={"Lin"},wr04={"Lin"},wr05={"Lin"},wr06={"Lin"},wr07={"Lin","Julius"},wr08={"Lin","Julius","Troy"}}
B.words={
 Julius={up={"Talk quick. What's goin' on?","You in the middle of it? What you need?"}},
 Gat={up={"You started without me?","Tell me somebody needs shooting."}},
 Dex={up={"Aren't you busy right now? What's wrong?","Go ahead. What do you need?"}},
 Troy={up={"You okay? What's going on?","Please tell me you're not calling from the floor."}},
 Lin={up={"You're calling me now? What did you do?","This better be an emergency."}},
 Aisha={up={"Honey, aren't you busy?","You pick the strangest times to call me."}}}
-- What is being played, when it is a story mission or a stronghold. story: which of the two.
function B.on(world)
 local id=world and world.running and world:running()
 if not id then return end
 for _,v in ipairs(require("inner_world").strongholds) do if v==id then return id,false end end
 if world.api.read_u32(world.api.read_u32(0x82B3106C)+44)==0 then return id,true end
end
local function liberation(s,name,id)
 return id=="wr06" and name=="Gat" and s.data.linLast~=nil
end
function B.can(field,s,w,name,id)
 local Homie=require("inner_homie")
 if require("inner_shore").block(s,w,name) or not id or not P.belongs(s,w,name) or s:level(name)<4 and not liberation(s,name,id) and not Homie.owed(s,name) then return false end
 for _,n in ipairs(B.busy[id] or {}) do if n==name then return false end end
 if require("inner_trust").mad(s,name) or require("inner_hospital").away(s,name) or require("inner_late").off(s,name) then return false end
 return #field.crew.list<4 and field.crew:absent(name)
end
-- The phone's list of people, in the shape of the page it shows in free roam.
function B.page(field,s,w,id)
 local rows={}
 for _,name in ipairs(P.names) do
  if B.can(field,s,w,name,id) then rows[#rows+1]={label=name,call=name} end
 end
 if #rows==0 then rows[1]={kind="header",label="Nobody can come out here right now."} end
 return {title="Contacts",rows=rows}
end
-- The call, in the shape of inner_call.lua: they pick up, the player asks, they say they are coming.
function B.start(field,s,w,name,id)
 if not B.can(field,s,w,name,id) then return end
 local Ride=require("inner_rides")
 local c={s=s,w=w,name=name,over=false}
 local h=s.data.history
 local function write(who,key,text)
  h[#h+1]={who=who,id="call."..key,text=text,channel="call",read=true,contact=who=="Playa" and name or nil}
  return text
 end
 local special=liberation(s,name,id)
 local level=s:level(name)
 c.text=write(name,"backup.up",special and ({"Yeah?","What's up?","You hear from Lin?","Hey. You get ahold of her?"})[level] or Ride.line(s,w,name,"backup.up",B.words[name].up))
 function c:rows()
  if self.over then return {} end
  local owed=s:level(name)<4 and not liberation(s,name,id) and not require("inner_homie").trained(s,name)
  local ask=require("inner_playa").say(owed and "call_owed" or "call_backup",s:level(name),name)
  if special then ask=({"Lin changed locations.","Lin wants a different meet.","Lin changed the meeting place. Something feels wrong.","Lin wants me somewhere else. Didn't sound like her. Come with me."})[level] end
  return {{label=ask,come=true,run=function()
   if self.over then return self.text end
   self.over=true
   if not B.can(field,s,w,name,id) then self.text="The line went dead.";return self.text end
   write("Playa","backup.ask",ask)
   local crew=field.crew
   local a=crew:get(crew:want(name,"call",nil,field:look(name)))
   if not a then self.text="I can't get there right now.";return self.text end
   a.backup,a.free,a.owed,a.drives=id,true,owed or nil,false
   a.due=B.away[1]+(B.away[2]-B.away[1])*math.random()
   if special then
    self.text=write(name,"backup.coming",({"She don't change a meet for nothing. Wait for me.","New spot? Shit. Don't go in there alone. I'm coming.","I don't like that either. Get me an address. I'll meet you outside.","She always calls me if the plan changes. She didn't. I'm on my way."})[level])
    return self.text
   end
   local G=field.crew.G
   local p=G and G.player and G.player()
   if p and p~=0 and G.vec then
    local x,_,z=G.vec(p+20)
    if x and (x+752)^2+(z-83)^2<150^2 then
     local v=field.hall and field.hall.V
     local h=v and v:named(name)
     self.text=write(name,"backup.coming",h and h.o and "I'll be right outside in a minute." or "I'm not far. Give me a minute.")
     return self.text
    end
   end
   self.text=write(name,"backup.coming",Ride.line(s,w,name,"backup.coming",require("inner_calls")[name].coming[math.max(3,s:level(name))]))
   return self.text
  end},{label="Hang Up",bye=true,run=function() self.over=true;return self.text end}}
 end
 return c
end
-- Behind the player's back, as far as there is room, on the ground. {x,y,z,yaw}, or nil when no safe point was found.
function B.spot(ctx,G,body,p)
 local x,y,z=G.vec(p+20)
 local fx,fz=wml.read_f32(G.CAMERA+104),wml.read_f32(G.CAMERA+112)
 local n=math.sqrt(fx*fx+fz*fz)
 if n<.01 or not body then return end
 fx,fz=fx/n,fz/n
 local d=B.behind
 local hx,_,hz=body:hit(ctx,x,y+1,z,x-fx*d,y+1,z-fz*d)
 if hx then d=math.sqrt((hx-x)^2+(hz-z)^2)-1 end
 if d<23 then return end
 local u,v=x-fx*d,z-fz*d
 local _,ground=body:hit(ctx,u,y+1,v,u,y-1.5,v)
 if not ground then return end
 return {u,ground,v,math.atan(fx,fz)}
end
-- Only IC cars created for this call. Use the existing seat, path and exit adapters.
function B.dispatch(crew,ctx,p,a,place)
 local f=crew.field
 if a.backup~=crew.running or not f or not f.guard:allowed("car") or not f.guard:allowed("drive") or not f.guard:allowed("seat") then return false end
 local spot=B.spot(ctx,crew.G,crew.body,p)
 if not spot then return false end
 local y=f.voxel:clear(ctx,table.unpack(spot))
 if not y then return false end
 local model=require("inner_voxel").cars[a.name]
 local handle=f.voxel:make(ctx,model[1],model[2],spot,y)
 if not handle then return false end
 local c={handle=handle,where="backup",drives=true,id=a.id,name=a.name}
 a.transport=c
 local car=f.voxel:object(c)
 if not car or wml.read_u32(car+72)~=5 then return false end
 a.at={spot[1]+2*math.cos(spot[4]),y,spot[3]-2*math.sin(spot[4]),spot[4]}
 a.handle=place(crew,ctx,p,a)
 local o=a.handle and crew:object(a.id)
 if not o or not f.jobs:seat(ctx,o,car,0) then return false end
 a.phase,a.time="enroute",0
 return true
end
function B.release(crew,a)
 if not a.transport then return end
 table.insert(crew.field.voxel.left,a.transport)
 a.transport=nil
end
function B.drive(crew,ctx,p,a,o)
 local f,G=crew.field,crew.G
 local car=f.voxel:object(a.transport)
 if not car or a.time>55 or not crew.fight or a.backup~=crew.running then return false end
 local health=wml.read_u32(car+G.V.HP)
 if health==0 or health>=0x80000000 then return false end
 local seat=wml.read_u32(o+G.P.VEHICLE)
 if a.exitAt and seat==0 then
  if crew.distance(G,p,o)>24 or wml.read_u32(p+G.PARTY_COUNT)>=math.min(10,crew.limit and crew.limit(p) or 10) then return false end
  B.release(crew,a)
  a.phase,a.time="joining",0
  return true
 end
 if seat~=a.transport.handle then return seat==0 and a.time<2 end
 if a.exitAt then return a.time-a.exitAt<6 end
 f.backupWheel=f.backupWheel or require("inner_wheel").new(G,f.guard)
 local x,y,z=G.vec(car+20)
 local u,v,w=G.vec(p+20)
 local d=math.sqrt((x-u)^2+(z-w)^2)
 if d<14 and math.abs(y-v)<4 then
  if not a.stopped then
   a.stopped=true
   f.backupWheel:idle(ctx,car)
  end
  if crew.speed and crew.speed(car)>2 then return true end
  require("inner_trip").exit(crew,ctx,o)
  a.exitAt=a.time
  return true
 end
 if not a.nextRoute or a.time>=a.nextRoute then
  if d<1 or d>170 then return false end
  local dest={u+8*(x-u)/d,v,w+8*(z-w)/d}
  if not f.backupWheel:go(ctx,car,{dest},true) then return false end
  a.nextRoute,a.stopped=a.time+5,nil
 end
 return true
end
-- Once a frame. They have joined: a call that was owed is spent. The mission is over: they are a companion like any other.
function B.tick(field,s)
 local id=B.on(field.world)
 field.crew.running=id
 for _,a in ipairs(field.crew.list) do
  if a.backup and a.phase=="with" then
   if id==a.backup and not a.witness and field.w and field.w.replay==false and field.w.single and field.w.finished and not field.w.finished[id] then
    a.witness=true
    if liberation(s,a.name,id) then s.data.linLast.gat=true end
    if not s.backupWitness or s.backupWitness.id~=id then s.backupWitness={id=id,names={}} end
    s.backupWitness.names[a.name]=true
   end
   if a.owed then a.owed=nil;require("inner_homie").used(s,a.name) end
   if not id and wml.read_u32(0x82B31080)==0 then a.backup=nil end
  end
 end
end
return B
