-- Three of them out together, in the pretend city of test_inner_field.lua: its setup is taken from there, its own
-- scenes are left out, and this one is played instead.
local h=assert(io.open("tools/test_inner_field.lua","rb"));local src=h:read("a"):gsub("\r","");h:close()
local function cut(from,to)
 local a=assert(src:find(from,1,true),from);local b=assert(src:find(to,a,true),to)
 return src:sub(a,b-1)
end
local city=cut("math.randomseed","\nrun(3)\nassert(field.domeAt")
 ..cut("\nlocal car,ch=put(","\nrun(1)\nassert(s:contact(w,false)")
 ..cut("\n-- The special favors in the city","\n -- A fresh session on level three")
 ..cut("\n -- Work for the crew (inner_tasks.lua), out in the city.","\n  start();run2(20)\n")
local scene=[==[

  -- Three of them out together (inner_outing.lua), with the same city around them.
  do
   local O=require("inner_outing")
   local floor0,hit0
   local function joined() for i=#F.guards_joining,1,-1 do join() end end
   local function drive(x,z)
    move(P0,x,0,z);move(car,x,0,z)
    for h in pairs(F.our) do local o=alive(h) and r(G.OBJECTS+12+(h&0xFFFF)*16);if o and r(o+G.P.VEHICLE)==ch then move(o,x,0,z) end end
   end
   -- People get out when they are told to, and in when they belong to the player and the player sits in the car.
   local out={}
   local function people()
    joined()
    for h in pairs(F.our) do
     local o=alive(h) and r(G.OBJECTS+12+(h&0xFFFF)*16)
     if o then
      if s.task and s.task.stage=="spot" and r(P0+G.P.VEHICLE)==0 then
       assert(r(o+4128)==r(P0+68),"still a homie at the park")
       mem[o+G.P.VEHICLE]=0
       local x,y,z=G.vec(P0+20)
       if math.abs(x-2000)<15 then move(o,x,y,z>2004 and z+3 or z-7) end
      elseif r(o+4128)==r(P0+68) and r(P0+G.P.VEHICLE)==ch then mem[o+G.P.VEHICLE]=ch elseif r(o+4128)==0 and r(o+G.P.VEHICLE)==ch and s.task and (s.task.stage=="visit" or s.task.stage=="spot") and field.tasks.outing.now.scene and not field.tasks.outing.now.scene.cut and not field.screen.on then mem[o+G.P.VEHICLE]=0 end
     end
    end
   end
   local function go3(kind,name,change)
    start();mem[P0+G.P.VEHICLE]=ch;drive(0,-3000);run2(12)
    w.known.Aisha,w.aishaPrivate,w.vk02=true,true,"complete"
    w.known.Gat,w.known.Lin=true,true
    local c=O.kinds[kind]
    local t={outing=true,name=name,kind=kind,crew=c,stage="gather",time=0,team=0,n=1,stops={{at={2000,0,2000},what="the first house",key="house",minutes={8,20}},{at={2300,0,2000},what="the next house",key="house",minutes={8,20}}}}
    if change then change(t) end
    local drove=dark;s.task=t
    run2(14,people)
    assert(t.stage=="drive",t.stage.." all="..tostring(w.task and w.task.all).." crew="..#field.crew.list)
    return t
   end
   local function seat(name) for _,v in ipairs(field.crew.list) do if v.name==name then return field.crew:object(v.id) end end end
   -- Both come in one dark moment, sit in the car, and the map leads to the first house.
   local t=go3("houses","Gat")
   assert(#field.crew.list==2 and field.marked and field.marked:sub(1,1)=="@" and field.bare[1]==2000)
   -- There: they get out, walk to a wall, it goes black, and all three stand behind the car.
   walls={{1990,2015,2010,2015}}
   drive(2000,2000);run2(6,people);assert(t.stage=="visit",t.stage)
   local seated=#seats
   mem[P0+G.P.VEHICLE]=0
   local walked
   run2(12,function() people();for o,to in pairs(walkers) do if math.abs(to[3]-2013.4)<1.5 then walked=true end end end)
   assert(walked,"up to the house");assert(#seats==seated and r(P0+G.P.VEHICLE)==0,"on foot after the visit")
   local function behind(o)
    local x,y,z=G.vec(o+20)
    local d=math.sqrt((x-2000)^2+(z-2000)^2)
    assert(d>3.9 and d<4.7,"behind the car: "..d)
   end
   behind(P0);behind(seat("Gat"));behind(seat("Aisha"))
   mem[P0+G.P.VEHICLE]=ch
   run2(3,people);assert(t.stage=="drive" and t.n==2 and field.bare[1]==2300,t.stage)
   -- The second one is a trap: they stand around the car when it is light again.
   t.twist,t.foe="ambush",1
   walls={};drive(2300,2000);run2(6,people);mem[P0+G.P.VEHICLE]=0;run2(14,people)
   assert(t.stage=="ambush",t.stage)
   local crowd=field.tasks.crowd;assert(#crowd>=6,"a good amount: "..#crowd)
   assert(r(P0+G.P.NOTORIETY+24)==2,"two of their stars");mem[P0+G.P.NOTORIETY+24]=5;run2(.3,people);assert(r(P0+G.P.NOTORIETY+24)==3,"never more than three")
   run2(3,people);for _,h in ipairs(crowd) do fl[field.jobs:object(h)+1912]=0 end;run2(2,people)
   assert(t.stage=="home",t.stage)
   mem[P0+G.P.NOTORIETY+24]=0
   drive(-712.58,84.96);run2(40,people);assert(not s.task,"home: "..t.stage)
   run2(1);for _,v in ipairs(field.crew.list) do if v.name=="Gat" or v.name=="Aisha" then assert(v.phase=="leaving",v.name.." "..v.phase) end end
   -- Johnny takes the wheel for the last one.
   t=go3("houses","Aisha",function(v) v.twist,v.foe,v.johnny="ambush",1,true end)
   drive(2000,2000);run2(6,people);mem[P0+G.P.VEHICLE]=0;local before=#routesDriven;seated=#seats
   run2(14,people);assert(seats[seated+1].o==seat("Gat") and seats[seated+1].n==0 and seats[seated+2].o==P0,"he sits in front")
   assert(t.stage=="drive" and #routesDriven>before and routesDriven[#routesDriven].to[1]==2300 and field:status(s).goal=="Ride with Gat")
   drive(2300,2000);run2(6,people);assert(t.stage=="visit",t.stage)
   -- Called off in the middle of it: nobody is left behind as ours.
   s.task=nil;run2(2,people);for _,v in ipairs(field.crew.list) do assert(v.phase=="leaving",v.phase) end
   assert(not field.outingLeft and field.tasks.outing.now==nil)
   -- A spot to stand at, and nothing goes black.
   t=go3("last","Lin",function(v) v.stops={{at={2000,0,2000},what="the water by the Ultor Dome",key="water",walk=true,kind="park",stand={2003,0,2009},look={2003,0,2030}}} end)
   drive(2000,2000);run2(6,people);assert(t.stage=="spot",t.stage);mem[P0+G.P.VEHICLE]=0
   local poses,blacks=#held,field.screen.n
   run2(3,people);assert(not w.task.here,"the player goes along");move(P0,2003,0,2006);run2(20,people);assert(w.task.here,"all three stand there");for _,n in ipairs({"Lin","Gat"}) do local x,_,z=G.vec(seat(n)+20);assert(math.abs(x-2003)<1.7 and math.abs(z-2009)<1.4,n.." at the hole in the wall: "..x.." "..z) end;local a,b;for i=poses+1,#held do a=a or held[i]=="forty drinking";b=b or held[i]=="blunt smoking" end;assert(a and b,"a bottle and a smoke")
   t.stage,t.time="rise",0;move(P0,2000,0,2000);mem[P0+G.P.VEHICLE]=ch;run2(14,people);assert(t.stage=="home" or t.stage=="call",t.stage)
   -- She gets out where they are, and the two others drive on.
   t.called,t.leave,t.q,t.lines,t.after,t.hold=true,true,nil,nil,nil,0;t.stage,t.time="drop",0;run2(4,people)
   assert(t.gone and t.gone.Lin and t.stage=="home" and s.data.linLast);for _,v in ipairs(field.crew.list) do assert(v.name=="Gat" or v.phase=="leaving") end
   run2(4,people);assert(s.task==t and w.task.all,"Gat still sits there")
   s.task=nil;run2(1);mem[P0+G.P.VEHICLE]=0
   -- The player is somewhere else all of a sudden, in the middle of it: over, and one text, not one more from each of them.
   t=go3("last","Lin",function(v) v.stops={{at={2000,0,2000},what="the water by the Ultor Dome",key="water",walk=true,kind="park"}} end)
   drive(2000,2000);run2(6,people);assert(t.stage=="spot",t.stage);mem[P0+G.P.VEHICLE]=0;run2(3,people)
   local mails=#(s.data.mail or {});move(P0,-1500,0,900);run2(1,people);assert(w.task.gap and w.task.gap>900,"how far they are apart: "..tostring(w.task.gap));run2(8,people)
   assert(not s.task,"left behind: "..t.stage);assert(#(s.data.mail or {})==mails+1,"one text: "..#(s.data.mail or {})-mails)
   field:stop();walls={}
  end
  -- Lin's stone behind the church (inner_late.lua): the box, what is said, and what the body does.
  do
   local L=require("inner_late")
   start()
   for k,v in pairs({wr05="complete",wr06="complete",wr07="complete",wr08="complete"}) do w[k]=v end
   w.known.Lin,w.known.Gat=true,true
   w.past=w.past or {};w.past.wr08=true
   s.data.late={first=1,last=1,text=true,done={["grave.Gat"]=true}}
   assert(L.mourning(s,w))
   local poses,stopped={},0
   F.emote=function(_,p,kind,name,shown) assert(p==P0);poses[#poses+1]=name;if name=="react pour out" then return "not loaded" end;F.posing={};return shown end
   F.stop_pose=function(_,p) assert(p==P0);stopped=stopped+1;F.posing=nil end
   move(P0,L.stone[1]+30,L.stone[2],L.stone[3]);run2(2);assert(not L.window(s))
   move(P0,L.stone[1]+.5,L.stone[2],L.stone[3]);run2(2)
   local q,rows=L.window(s);assert(q and #rows==4,"at the stone")
   rows[3].run();run2(.3);assert(poses[1]=="react pour out" and poses[2]=="forty drinking" and #poses==2,"the next best one: "..table.concat(poses,","))
   assert(not L.window(s) and stopped==0);run2(9);assert(stopped==1)
   run2(3);q,rows=L.window(s);assert(q);rows[4].run();assert(field.word and field.word.who=="Playa" and #field.word.text>10);run2(.3);assert(poses[3]=="mourn")
   -- In a car there is no kneeling.
   run2(20);mem[P0+G.P.VEHICLE]=ch;run2(1);assert(not L.window(s));mem[P0+G.P.VEHICLE]=0
   F.emote,F.stop_pose,F.posing=nil,nil,nil
  end
 end
 G.script=oldScript
end
]==]
assert(load(city..scene,"=city"))()
print("ok  three in a car, out in the city")
