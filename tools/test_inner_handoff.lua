-- Troy's lockup job: a ride even when the lot is taken, a word when there is none, and Troy at the drop-off.
package.path="SRTweakMenu/?.lua;"..package.path
local W=require("inner_task_field")
local T=require("inner_tasks")
local C=require("inner_circle")
local Voxel=require("inner_voxel")
local Words=require("inner_task_words")
local function has(list,text) for _,v in ipairs(list) do if v==text then return true end end return false end
local PLAYER,TROY,CAR=1000,2000,3000
local mem,fl,pos={},{},{}
wml={read_u32=function(a) return mem[a] or 0 end,read_u8=function() return 0 end,write_u8=function() end,write_u32=function(a,v) mem[a]=v end,
 write_f32=function() end,read_f32=function(a) return fl[a] or 100 end}
local P={VEHICLE=1,NOT_DRIVING=2,NOTORIETY=100}
local LOT={166.43,-4,919.64,0}
local logs,said,made,seats,moved,released,removed,gone={},{},{},{},nil,{},{},{}
local callback,taken,occupied,cleared
local people={}
local crew={list=people}
function crew:get(id) for i,a in ipairs(people) do if id and a.id==id then return a,i end end end
function crew:object(id) local a=self:get(id);return a and a.handle and TROY or nil end
function crew:release(id) local a,i=self:get(id);released[#released+1]=a;if a.handle then a.phase="leaving" else table.remove(people,i) end end
function crew:remove(_,id) local a,i=self:get(id);removed[#removed+1]=a;table.remove(people,i) end
function crew:want(name,kind,at)
 if #people>0 then return end
 people[1]={id="crew2",name=name,kind=kind,at=at,phase="wanted",time=0}
 return "crew2"
end
local screen={start=function(self,_,o) if self.on then return false end;self.on=true;callback=o.run;return true end}
local function dark() local f=callback;callback=nil;f({});screen.on=nil end
local guard={run=function(_,_,f) return f() end,allowed=function() return true end}
local field={G={P=P,V={HP=5},vec=function(a) return table.unpack(pos[a-20] or {0,0,0}) end,player=function() return PLAYER end,script=function() return true end},
 F={people={destroy=function(_,h) gone[#gone+1]=h end},teleport_to=function(_,_,x,y,z) moved={x,y,z};pos[PLAYER]=moved;pos[CAR]=moved;pos[TROY]=moved end,set_notoriety=function() end},
 crew=crew,screen=screen,guard=guard,log=function(t) logs[#logs+1]=t end,
 hall={V={get=function() end},take=function() end,unseen=function() return true end},
 body={halt=function() end},beside=function(_,a) return {a[1]+1.5,a[2],a[3]+1.5} end,look=function() return 1 end}
field.voxel={left={},occupied=function() return occupied end,
 clear=function(_,_,x,y,z) return not taken(x,z) and y or nil end,
 make=function(_,_,_,_,spot) made[#made+1]=spot;pos[CAR]={spot[1],spot[2],spot[3]};mem[CAR+5]=500;return 45 end}
field.jobs={left={},object=function(_,h) return h==45 and CAR or nil end,squares=function() end,
 seat=function(_,_,o,car,n) seats[#seats+1]={o,n};mem[o+1]=45;return true end}
local function session()
 for k in pairs(mem) do mem[k]=nil end
 for _,t in ipairs({logs,said,made,seats,released,removed,gone,people,field.voxel.left}) do for i=#t,1,-1 do t[i]=nil end end
 callback,occupied,moved,screen.on=nil,false,nil,nil
 people[1]={id="crew1",handle=72,name="Troy",kind="guest",phase="placed",time=0}
 local paid=0
 local s=C.new(1,1,{random=function() return .1 end,pay=function(v) paid=paid+v end,say=function(n,t) said[#said+1]=t end})
 s.task={name="Troy",kind="stash",police=true,ride=true,leaves=true,team=0,stage="car",time=0,car="car",model="x",where="in the Barrio",place={at=LOT,police=true},to=T.to.Gat}
 local w={free=true,single=true,task={}}
 local W_=W.new(field)
 W_.s,W_.task=s,s.task
 W_.to={[T.to.Gat.nav]={-718.9,-3.99,54.5}}
 W_.wheel={go=function(_,_,car,to) W_.went=to;return true end,limit=function() end,idle=function() end,
  inside=function(_,o) return mem[o+1]==45 end,enter=function(_,_,o,car,n) W_.entering=(W_.entering or 0)+1;return true end}
 return s,w,W_,function() return paid end
end
local function ride(s,w,W_,seconds)
 for _=1,seconds do
  local c={};w.task=c
  W_:ride({},PLAYER,s,c,pos[PLAYER],1,true);W_:part({},PLAYER,s)
  T.step(s,w,1)
 end
end
-- 1. What happened on December 28: Dex's car on the first lot, and none of the other lots is ever free in the game.
taken=function(x,z) for _,v in ipairs(Voxel.lots) do if x==v[1] and z==v[3] then return true end end return false end
pos[PLAYER]={-740,-2,85}
local s,w,W_=session()
ride(s,w,W_,4);assert(callback,"the screen goes dark");dark()
assert(#made==1 and made[1]==W.curb[1],"a car on the street instead")
assert(#seats==2 and seats[1][1]==TROY and seats[1][2]==0 and seats[2][1]==PLAYER and seats[2][2]==1)
assert(moved and math.abs(moved[1]-239.55)<.1,"near the lockup")
ride(s,w,W_,1);assert(s.task.stage=="riding" and has(Words.Troy.drive,said[#said]))
-- 2. Nowhere at all. He says so and goes, and the log says why.
taken=function() return true end
s,w,W_=session();ride(s,w,W_,4);dark();ride(s,w,W_,2)
assert(s.task.stage=="go" and #said==1 and has(Words.Troy.noride_alone,said[1]),"the player is told")
assert(#released==1 and released[1].farewell and people[1].phase=="leaving","nobody is left standing there")
assert(table.concat(logs,"\n"):find("no room for a car on 8 spots",1,true))
-- 3. The same for somebody who was coming along: they come along on foot.
s,w,W_=session();s.task.leaves,s.task.police,s.task.with=nil,nil,true
ride(s,w,W_,4);dark();ride(s,w,W_,2)
assert(has(Words.Troy.noride,said[1]) and people[1].phase=="joining" and #released==0)
-- 4. Out of the car at the lockup: he drives off, and is let go instead of being sent across the city.
taken=function() return false end
s,w,W_=session();ride(s,w,W_,4);dark();ride(s,w,W_,1)
s.task.stage="go";mem[PLAYER+1]=0
W_:part({},PLAYER,s);assert(released[1].out and released[1].drives==45 and W_.went)
-- 5. On the way back he is asked for, once, and only near the end. Not while the first one is still about.
W_.car={handle=45,at={0,0,0}};s.task.stage="bring";mem[PLAYER+1]=45
local function stash() local c={};w.task=c;W_:stash({},PLAYER,s,w,c,pos[PLAYER],1,true);return c end
pos[PLAYER]={-700,-4,100};pos[CAR]=pos[PLAYER];stash();assert(not W_.troy)
people[1]=nil
pos[PLAYER]={-300,-4,100};stash();assert(not W_.troy,"too far off")
pos[PLAYER]={-700,-4,100};pos[CAR]=pos[PLAYER];local c=stash()
local troy=people[1];assert(troy and troy.kind=="ride" and troy.drives==false and not c.met)
stash();assert(#people==1)
troy.handle,troy.phase=73,"placed";pos[TROY]={-717,-4,56}
-- 6. Delivered: he says it to the player's face, walks to the door, drives, and is gone in the dark. Paid once.
pos[CAR]={-715,-4,60};pos[PLAYER]={-713,-4,60};mem[PLAYER+1]=0;mem[TROY+1]=0
c=stash();assert(c.there and c.met and not c.inside);T.step(s,w,1)
assert(s.task.stage=="handoff" and #said==2)
local function hand(dt) c={};w.task=c;W_:handoff({},PLAYER,s,c,dt);return c end
local before=#seats
hand(1);hand(1);assert(W_.entering==1 and #seats==before and not callback,"on his own feet")
mem[TROY+1]=45;hand(1);hand(2.5);assert(callback)
occupied=true;local f=callback;f({});assert(#removed==0 and #gone==0,"never with somebody else in it")
occupied=false;f({});assert(#removed==1 and gone[1]==45 and not W_.car)
screen.on=nil;assert(hand(.1).handoff=="done")
T.step(s,w,.1);assert(not s.task);T.step(s,w,.1)
-- 7. The door is blocked: after a while he is put in the seat. If that does not work either, the job still counts.
local function delivered()
 local s2,w2,x,paid=session();people[1]={id="crew2",handle=73,name="Troy",kind="ride",phase="placed",time=0}
 s2.task.stage,s2.task.time="handoff",0;x.troy="crew2";x.car={handle=45,at={0,0,0}}
 return s2,w2,x,paid
end
local paid;s,w,W_,paid=delivered()
for _=1,11 do hand(1) end
assert(#seats==1 and W_.delivery.off)
s,w,W_,paid=delivered();field.jobs.seat=function() return false end
for _=1,11 do hand(1);if c.handoff then break end end
assert(c.handoff=="unavailable");T.step(s,w,.1);assert(not s.task and paid()>0)
W_:clean({});assert(#released==1 and released[1].farewell and not released[1].out and not W_.troy,"and he leaves")
-- 8. He is not there: no words out of nowhere, the car is simply left.
s,w,W_,paid=session();people[1]=nil;s.task.stage="bring";w.task={there=true}
T.step(s,w,.1);assert(not s.task and paid()>0)
for _,line in ipairs(said) do assert(not line:find("keys",1,true)) end
print("Troy: ride, drop-off, handoff OK")
