package.path="SRTweakMenu/?.lua;"..package.path
local C,T,D=require("inner_circle"),require("inner_tasks"),require("inner_duo")
local paid=0
local api={random=function() return .1 end,pay=function(v) paid=paid+v end}
local s=C.new(1,1,api)
s.data.seen.welcome=1
s.data.hung={Aisha=9}
local w={free=true,single=true,forced=false,replay=false,tss01="complete",vk04a="unstarted",vk02="complete",known={Gat=true,Aisha=true},aishaPrivate=true,
 close={Aisha=2},guests={Gat=1,Aisha=2},hour=10,tasks={room=2,stores={},turf={}},open={}}
for i=1,5 do w.tasks.stores[i]={at={i,0,0},id="store_"..i,name="store"} end
for i=0,2 do w.tasks.turf[i+1]={owner=i,label="test",nav="test"..i,at={i,0,0}} end
T.step(s,w,1);assert(not s.data.duo)
s.data.hung.Aisha=10
w.tasks.room=1;T.step(s,w,1);assert(not s.data.duo)
w.tasks.room=2;T.step(s,w,1);T.step(s,w,1);assert(#s.data.mail==1)
local function page(n)
 return require("inner_contacts").page(s,w,function() return true end,n,true)
end
local function open(n)
 local p=page(n)
 for _,r in ipairs(p.rows) do if r.label:find("teaching") or r.label:find("three of us") then r.run();return p end end
 error("no pitch")
end
local p=open("Gat")
assert(#p.rows==4 and p.practice.left==15)
local dialog=require("inner_dialog")
dialog.open(p,"Gat");dialog.frame(nil,nil,15)
assert(not dialog.page and not s.task and not p.practice)
local function pitch(a,b,c)
 local p=open("Aisha")
 p.rows[1].run()
 for _,i in ipairs({a,b,c}) do assert(#p.rows==2);p.rows[i].run() end
end
pitch(2,1,2);assert(not s.task)
pitch(1,2,2);assert(s.task.duo=="safe")
w.task={};for i=1,45 do T.step(s,w,1) end
assert(not s.task and not s.data.duo.done.safe)
pitch(1,2,1);w.task={pair=true};w.hour=22;T.step(s,w,1);assert(not s.task)
w.hour=11;pitch(1,2,1)
for i=1,5 do w.task={pair=true,got=s.task.stores[i].id};T.step(s,w,1) end
assert(s.data.duo.done.safe and not s.task and paid>0)
s=C.new(2,1,api,s:snapshot())
p=open("Gat");assert(#p.rows==3);p.rows[1].run()
assert(s.task.duo=="kings")
w.task={pair=true,near=true,left=0};T.step(s,w,1);assert(s.task)
w.task.confirmed=3;T.step(s,w,1);assert(s.data.duo.done.kings)
w.open.downtown_sh_parking={actionable=true}
p=open("Aisha");p.rows[1].run();assert(s.task.kind=="hold")
w.task={pair=true};T.step(s,w,1);assert(s.wantRoute=="downtown_sh_parking")
local hold=s:snapshot()
T.off(s,w,"Aisha")[1][2]();assert(not s.task and not s.data.duo.ready)
w.open={}
p=open("Gat");p.rows[1].run();assert(s.task.sites)
w.paused=true;T.step(s,w,1);assert(s.task.left==900);w.paused=false
for i=1,12 do
 assert(s.task.foe==(i-1)//4)
 w.task={pair=true,near=true,left=0,confirmed=5};T.step(s,w,1)
end
assert(s.data.duo.ready and not s.task)
local h=require("inner_homie")
assert(h.trained(s,"Aisha") and not h.trained(s,"Gat"))
w.guests={};w.actorSlot,w.partySpace,w.modelSlot=true,true,true;w.absent={Aisha=true,Gat=true};h.used(s,"Aisha");assert(s:callable(w,"Aisha"))
w.aishaPrivate=false;assert(not s:callable(w,"Aisha"));w.aishaPrivate=true
s=C.new(3,1,api,hold)
w.open.downtown_sh_parking={actionable=true}
p=open("Aisha");p.rows[1].run()
w.task={pair=true};T.step(s,w,1)
w.finished={downtown_sh_parking=true};T.step(s,w,1)
assert(s.data.duo.ready)
print("Shared checklist OK")


local social=require("inner_social")
local function dex()
 local row
 social.rows(s,w,"Dex",{},function(q,fn) row=fn end)
 return row
end
w.calendar=400;w.rooms={Dex="planning"};assert(not dex())
w.lc03="complete";assert(type(dex()())=="string");assert(not dex())
w.calendar=402;assert(not dex())
w.calendar=403;w.rooms={};assert(not dex());w.rooms.Dex="planning"
assert(type(dex()())=="string");assert(not dex())
local save=require("inner_save")
local copy=save.unpack(save.pack(s:snapshot()))
assert(copy.duo.ready and copy.duo.done.block and not copy.task)
local ledger=require("inner_ledger")
for _,n in ipairs({"Gat","Aisha"}) do
 local count=0
 for _,m in ipairs(ledger.missions(s,w,n)) do
  if m.id:find("^duo%.") and m.done==1 then count=count+1 end
 end
 assert(count==3)
end
local field=require("inner_task_field")
local t={crew={"Gat","Aisha"},duo="block",round=1,joined=true}
local a,b={name="Gat",id=1,phase="with",handle=11,group=t},{name="Aisha",id=2,phase="with",handle=12,group=t}
local released={}
local crew={list={a,b},object=function(_,id) return 100+id end,release=function(_,id) released[id]=true end}
wml={read_f32=function() return 80 end}
local f=field.new({crew=crew,F={},jobs={left={},squares=function() end}})
f.task=t
local c={}
assert(f:pairTick({},4,t,c,.1,true) and c.pair)
b.group=nil
local gone={}
f:pairTick({},4,t,gone,.1,true);assert(gone.lost)
f:clean({});assert(released[1] and not released[2])
