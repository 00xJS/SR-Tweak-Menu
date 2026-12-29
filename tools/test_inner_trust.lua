package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local P=require("inner_progress")
local L=require("inner_lin")
local w={single=true,free=true,replay=false,forced=false,tss01="unstarted",julius=true,
 linIntroduced=true,wr06="unstarted",wr07="unstarted",known={},arrested=false,epilogue=false,
 dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",linInformed=true}
for _,name in ipairs(P.names) do w.known[name]=true end
local s=C.new("session","save",{})
s:sync(w)
assert(not s:unlocked() and not P.start(s,w,"wr01"))
for _,name in ipairs(P.names) do for _,r in ipairs(require("inner_talks").rows[name].text) do assert(not P.open(s,w,name,"talk."..r[1])) end end
local menu=require("inner_scenarios").page(s,w,function() return true end)
assert(menu.rows[1].label=="Start tss01")
menu.rows[1].run()
menu.rows[2].run()
menu.rows[1].run()
menu.rows[1].run()
w.forced=true
menu.rows[1].run()
assert(not s:unlocked())
w.forced=false
P.resume(s,w)
assert(s:unlocked() and #s.data.history==1 and s.data.history[1].who=="Julius")
local restored=C.new("again","save",{},s:snapshot())
restored:sync(w)
assert(#restored.data.history==1)
for _,field in ipairs({"paused","replay","arrested","epilogue","forced"}) do
 local fresh=C.new("test","existing",{})
 w[field]=true;fresh:sync(w);assert(not fresh:unlocked())
 w[field]=false;fresh:sync(w);fresh:sync(w);assert(#fresh.data.history==1)
end
print("IC welcome and unlocking passed")
