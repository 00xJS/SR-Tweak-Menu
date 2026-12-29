package.path="SRTweakMenu/?.lua;"..package.path
local Street=require("inner_street")
local Keys=require("inner_keys")
local P=require("inner_progress")
local s=require("inner_circle").new("one","save",{random=function()return .1 end})
s.data.seen.welcome=1
local w={free=true,single=true,replay=false,forced=false,tss01="complete",known={Gat=true,Lin=true},vk04a="unstarted",past={wr09=true},close={Gat=3.65}}
for _,name in ipairs(P.names) do
 local shy,ride={},{}
 for level=1,4 do
  s.level=function()return level end
  for i=1,3 do local a=Street.shy(s,name);assert(a and not shy[a],a);shy[a]=true end
  for i=1,5 do local a=Street.wheels(s,name);assert(a and not ride[a],a);ride[a]=true end
 end
end
s.level=nil
Street.price(s,w);s.data.clock=1799;Street.price(s,w);assert(not s.data.priceNote)
s.data.clock=1800;w.paused=true;Street.price(s,w);assert(not s.data.priceNote)
w.paused=false;Street.price(s,w);Street.price(s,w);assert(#s.data.history==1)
Street.route(s,w,1);assert(s.data.history[1].channel=="in person" and s.data.history[1].read)
w.close.Gat=3.66;assert(not Street.near(w,"Gat"));w.close.Gat=2;w.blockedTalk={Gat=true};assert(not Street.near(w,"Gat"))
local car={name="Gat",handle=55,where="church"}
assert(not Keys.allow(s,car))
s.api.parked=function()return car end
w.guests={Gat=1};s.token="one";s.rider="Gat";assert(Keys.invite(s,w,"Gat") and Keys.allow(s,car))
s.token=nil;s.rider=nil;assert(not Keys.allow(s,car))
s.data.contacts={Gat=75};assert(Keys.allow(s,car))
local mem={[168]=55,[172]=5,[184]=100}
wml={read_u32=function(a)return mem[a] or 0 end}
local x=0
local f={voxel={car=car,object=function()return 100 end},G={P={NOT_DRIVING=4,VEHICLE=8},V={HP=84},vec=function()return x,0,0 end}}
local function step(h)Keys.tick(f,1,s,w,{x,0,0},h)end
step(55);x=20;step(55);x=1;step();assert(car.thanked and not car.borrow)
step(55);mem[168]=56;mem[184]=0;step();assert(not s.data.repairs)
mem[168]=55;step();assert(s.data.repairs.Gat)
local sum=0
local function pay(c)sum=sum+c;return true end
assert(not Keys.settle(s,w,"Gat",100,pay))
assert(Keys.settle(s,w,"Gat",50000,pay));assert(not Keys.settle(s,w,"Gat",50000,pay));assert(sum==22500)
local E=require("inner_errand")
local g={list={}}
local V={get=function(t,id)return t[id]end,depart=function(t,ctx,h,list)h.out={list=list};h.mode="go" end,go=function(t,ctx,h,pt)h.mode="go";h.spot=pt end}
for i,name in ipairs({"Troy","Aisha","Gat","Lin"}) do V[i]={name=name,id=i,o=i,mode="stay",failed=0,spot={x=i,y=0,z=0}};g.list[i]=V[i] end
local l={field={},hall={V=V},names={},random=function()return .1 end,over=function(t)t.on=nil end}
for _,i in ipairs({1,3}) do
 for k=1,4 do V[k].mode="stay" end
 E.start(l,nil,s,g,V[i],{{0,0,0},{4,0,2}},{at={4,0,2}})
 assert(#l.on.trip==3 and (V[2].out~=nil)==(i==3))
 for _,m in ipairs(l.on.trip) do V[m.id].mode="gone" end
 E.tick(l,nil,s,w,1,{free=true});assert(not l.on and not next(l.names))
end
print("Street, 192 responses, Price, keys, returns, repairs and walking groups OK")


local D=require("inner_driveout")
l.G={vec=function()return 0,0,0 end}
l.field.crew={get=function(t,id)return {id=id,phase="placed"} end,object=function(t,id)return id end}
l.hall.take=function(t,id)t.taken=id end
l.field.crew.release=function(t,id)t.released=id end
l.random=function()return 0 end
local d={name="Gat",kind="free",id=3,car=44}
V[1].mode="go";V[2].mode="stay"
D.plan(l,nil,g,d,10,{1,0,0})
assert(#d.friends==1 and d.friends[1].name=="Aisha")
local entered
l.wheel={inside=function()return entered~=nil end,enter=function(t,ctx,o,car,seat)entered=seat;return true end}
V[2].mode="gone";V[3].mode="gone"
assert(not D.ready(l,nil,d,10,.1,V[3]) and entered==1)
assert(D.ready(l,nil,d,10,.1,V[3]))
D.finish(l,nil,d,10)
assert(l.hall.taken==2 and l.field.crew.released==2)
local live=require("inner_live").new({})
live.w=w;live.s=s;live.addressed=#s.data.history
w.blockedTalk=nil;w.close.Gat=2;w.wr06="complete";w.wr07="complete";w.wr08="complete"
table.insert(s.data.history,{who="Gat",text="You made it.",id="test.before",channel="sms"})
live:tick(live.generation,{solo=true,replay=false,free=true,control=true,forced=false},.1)
assert(live.card:now().text=="You made it." and s.data.history[live.addressed].read)
print("Phone pre-tick delivery and group ride OK")
