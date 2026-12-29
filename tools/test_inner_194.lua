package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local P=require("inner_progress")
local T=require("inner_tasks")
local M=require("inner_shore")
local R=require("inner_pursuit")
local paid,said=0,{}
local s=C.new(1,1,{random=function() return .1 end,pay=function(v) paid=paid+v end,say=function(n,t) said[#said+1]=t end})
s.data.seen.welcome=1
local w={single=true,replay=false,free=true,forced=false,tss01="complete",known={Gat=true,Aisha=true,Julius=true,Dex=true,Lin=true},
 vk04a="unstarted",vk02="complete",aishaPrivate=true,julius=true,arrested=false,epilogue=false,dexAvailable=true,calendar=1,finished={},tasks={room=2},absent={Dex=true,Aisha=true,Julius=true},guests={Gat=2},wr08="complete"}
M.tick(s,w);assert(not s.data.station)
w.finished.projects_police=true
for i=1,100 do w.calendar=i;M.tick(s,w);if s.data.station then break end end
local j=assert(s.data.station)
assert(not j.start)
s.data.seen["station."..j.key]=1
M.tick(s,w);assert(j.start)
local before=s:snapshot()
local function click(n)
 local action
 M.rows(s,w,n,true,function(q,f) action=f end)
 assert(action);action()
end
click(j.caller);assert(s.task.kind=="rescue")
w.task={enter=true};T.step(s,w,.1);assert(s.task.stage=="find")
w.task={joined=true};T.step(s,w,.1);assert(s.task.stage=="home")
w.task.home=true;T.step(s,w,.1);assert(paid==60000 and not s.task and not s.data.station)
T.step(s,w,.1);assert(paid==60000)
s=C.new(2,1,s.api,before)
w.calendar=j.start+j.days;M.tick(s,w);assert(not s.data.station and s.data.stationQuiet)
assert(not P.allowed(s,w,s.data.stationQuiet.name))
w.calendar=w.calendar+1;assert(P.allowed(s,w,s.data.stationQuiet.name))
w.finished.wr09=true
click("Gat");assert(s.task.kind=="canal")
w.task={joined=true,seated=true,bank=true}
for i=1,80 do T.step(s,w,1) end
assert(s.task.stage=="walk" and not s.data.canalDone)
w.task.shore=true;T.step(s,w,.1);assert(s.data.canalDone and s.task.stage=="choice")
local _,rows=M.window(s)
rows[2].run()
T.step(s,w,.1)
assert(not s.task)
local r=R.begin(s,"ours",1)
assert(r.team==4 and r.delay==12)
assert(not R.update(r,11,250,1))
assert(R.update(r,1,250,1)==3)
assert(R.update(r,.1,91,3)==1)
assert(not R.update(r,.1,91,3))
r=R.begin(s,0,1);assert(R.update(r,31,150,0)==3)
assert(not R.update(r,1,120,4) and not R.update(r,1,30,3))
r=R.begin(s,2,1);assert(not R.update(r,31,150,5))
local screen=require("inner_screen")
local ops=screen.panel({title="Test",part=.5,label="Dex",health={{name="Dex",part=.5},{name="Saint 2",part=.8}}},function(f,t) return #t*8 end)
local red=0
for _,v in ipairs(ops) do if v.image=="hud_act_bar_fill" and v.colour[1]==207 then red=red+1 end end
assert(red==2)
for _,n in ipairs(P.names) do
 P.set(s,n,75);w.snow=true
 for i=1,3 do assert(require("inner_weather").flurry(s,w,n,i));assert(not require("inner_weather").flurry(s,w,n,i)) end
end
print("Rescue, canal, pursuit, snow, HUD passed")
