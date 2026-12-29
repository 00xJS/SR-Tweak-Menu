package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local S=require("inner_shore")
local world={single=true,replay=false,free=true,tss01="complete",known={Gat=true},wr08="complete",vk04a="unstarted",
 tasks={room=2},task={joined=true,shore=true}}
local function session(after)
 local s=C.new(2,1,{random=function() return .1 end})
 s.data.seen.welcome=1
 s.task={name="Gat",kind="canal",special=true,after=after,stage="walk",time=10}
 S.step(s,world,s.task,1)
 assert(s.data.canalDone and s.data.awards.canal)
 return s
end
for _,after in ipairs({false,true}) do
 local s=session(after)
 local q,rows=S.window(s)
 assert(q and rows and q.who=="Gat")
 assert((q.text:find("still has boys",1,true)~=nil)==not after)
 local score=require("inner_progress").pointsFor(s,"Gat")
 rows[1].run()
 rows[2].run()
 S.step(s,world,s.task,1)
 assert(s.task.stage=="crew" and not S.window(s))
 world.task.crewDone=true
 S.step(s,world,s.task,1)
 world.task.crewDone=nil
 assert(not s.task and require("inner_progress").pointsFor(s,"Gat")==score)
 rows[1].run()
 assert(not s.task)
end
local s=session(true)
local _,rows=S.window(s)
rows[2].run()
S.step(s,world,s.task,1)
assert(not s.task and s.data.canalDone)
s=session(true)
S.step(s,world,s.task,26)
assert(not s.task and s.data.canalDone)
s=session(true)
_,rows=S.window(s)
rows[1].run()
S.step(s,world,s.task,1)
world.task.crewGone=true
S.step(s,world,s.task,1)
assert(not s.task and s.data.canalDone)
print("Canal choices, one-time reward, timeout and interruption OK")
