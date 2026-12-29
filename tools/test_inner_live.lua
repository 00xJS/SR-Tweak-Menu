package.path="SRTweakMenu/?.lua;"..package.path
local L=require("inner_live")
local records={}
local live=L.new({get=function(k) return records[k] end,put=function(k,v) records[k]=v;return true end})
local f={solo=true,replay=false,verified=true,campaign="a",canonized=true,control=true,
 free=true,forced=false,introduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",informed=true}
local gen=assert(live:load(123,f))
live:tick(gen,f,0)
local t=assert(live:start(gen,"wr01"))
live.w.linInformed=true
live.w.day=5;live.s.beforeMission.day=5
live.s.data.trust=40;live.w.day=7
live:event(gen,t,"failed","wr01_truck_destroyed")
live:event(gen,t,"cancelled","wr01_get_home")
live:event(gen,t,"death")
assert(live:event(gen,t,"end",false,{"Lin"}))
assert(live.s.result.result=="failed" and not live:tick(gen,f,.1))
local nextToken=assert(live:event(gen,t,"retry"))
assert(nextToken~=t and live.s.data.trust==0 and live.w.day==5)
assert(not live:event(gen,t,"respawn","death"))
live:event(gen,nextToken,"cancelled","wr01_get_home")
live:event(gen,nextToken,"end",false,{"Lin"})
assert(not live:tick(gen,f,.1) and #live.s.data.history==3)
assert(live:event(gen,nextToken,"decline"))
assert(live:tick(gen,f,.1).who=="Lin" and #live.s.data.history==4)
for _,kind in ipairs({"death","arrest"}) do
 gen=live:load(123,f);live:tick(gen,f,0)
 t=live:start(gen,"wr01")
 live:event(gen,t,kind);live:event(gen,t,kind)
 live:event(gen,t,"end",false,{"Lin"});live:event(gen,t,"decline")
 assert(not live:tick(gen,f,1) and #live.s.data.history==3)
 assert(live:event(gen,t,"respawn",kind))
 assert(live:tick(gen,f,.1) and #live.s.data.history==4)
 assert(not live:event(gen,t,"respawn",kind))
 live:tick(gen,{levelReset=true},0)
 assert(not live.s and not live.card:now())
end
gen=live:load(123,f);live:tick(gen,f,0)
t=live:start(gen,"wr01");live:event(gen,t,"end",true,{"Lin"})
assert(live:tick(gen,f,1) and live.s.data.trust==18)
assert(live:save(gen,456))
assert(live:load(456,f)~=gen and live.s.data.trust==18)
assert(not live:event(gen,t,"decline"))
-- An older save is loaded again: what was heard since stays heard, everything else is as it was in that save.
do
 local d=live.s.data
 assert(d.storySeed,"a seed of its own")
 d.rotations,d.heard,d.clock={["hello.Lin"]=3,gone=2},{["talk.one"]=50},50
 assert(live:save(live.generation,456))
 d.rotations["hello.Lin"],d.rotations.new,d.heard["talk.two"],d.clock,d.trust=9,4,900,900,60
 live:load(456,f);d=live.s.data
 assert(d.rotations["hello.Lin"]==9 and d.rotations.new==4 and d.rotations.gone==2)
 assert(d.heard["talk.one"]==50 and d.heard["talk.two"]==50 and d.trust==18 and d.clock==50)
 -- Another story does not know any of it.
 live:reset();records[789]=nil
 local other={};for k,v in pairs(f) do other[k]=v end;other.campaign,other.seed="b",99
 live:load(789,other)
 assert(live.s.data.storySeed~=d.storySeed and not (live.s.data.rotations or {}).new)
 live:load(456,f)
end
local probe=require("inner_probe")
local hooks,logs={},{}
local api={read_u32=function() return 0 end,read_u8=function() return 0 end,log=function(l) logs[#logs+1]=l end}
local G={hook=function(a,fn) assert(not hooks[a]);hooks[a]=fn;return true end,pointer_ok=function() return false end}
probe.install(G,api);probe.install(G,api)
local calls=0
local ctx={r=function() return 0 end,call_original=function() calls=calls+1 end}
for _,fn in pairs(hooks) do fn(ctx) end
assert(calls==15)
ctx.r=function() error("register unavailable") end
hooks[0x82211FC0](ctx);hooks[0x82211FC0](ctx)
assert(calls==17 and logs[#logs]:find("disabled decision"))
print("WR01 retry, restore, cancellation, recovery, save and probe passed")
