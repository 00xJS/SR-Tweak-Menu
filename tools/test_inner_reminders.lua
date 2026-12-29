package.path="SRTweakMenu/?.lua;"..package.path
local C,P,D=require("inner_circle"),require("inner_progress"),require("inner_reminders")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true}
for _,n in ipairs(P.names) do w.known[n]=true end
for _,n in ipairs(P.names) do
 local s=C.new("x","save",{})
 s:sync(w)
 s.data.trust=90
 s.data.contacts={[n]=90}
 local f={open=true,actionable=true,other=n=="Dex" and "Lin" or "Dex",witnessed=true,confirmedComplete=true,juliusKnows=true}
 local facts={a=f,b=f}
 assert(D.assign(s,w,"a",n,"stronghold"))
 assert(D.assign(s,w,"b",n,"stronghold"))
 assert(not D.assign(s,w,"a",n,"mission"))
 local function day(i) return D.day(s,w,s.id,i,facts) end
 w.paused=true
 assert(not day(1))
 w.paused=false
 assert(not day(2))
 assert(day(3):find(f.other) and not day(3))
 f.witnessed=false
 assert(not day(4):find("Heard") and P.pointsFor(s,n)==85)
 s=C.new("new","save",{},s:snapshot())
 assert(not D.day(s,w,"x",5,facts))
 for i=5,7 do assert(not day(i)) end
 assert(day(8) and s.data.history[4].who=="Julius" and P.pointsFor(s,n)==75)
 for i=9,20 do assert(not day(i)) end
 assert(P.pointsFor(s,n)==75)
end
local s=C.new("y","save",{})
s:sync(w)
assert(D.assign(s,w,"wr01","Lin","mission"))
assert(P.finish(s,w,P.start(s,w,"wr01"),"complete"))
assert(s.data.jobs.wr01.closed)
print("IC six contacts, day gates, trust, grouped holds, completion, rollback token passed")
