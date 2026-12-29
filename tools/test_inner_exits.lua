package.path="SRTweakMenu/?.lua;"..package.path
local C,P,X=require("inner_circle"),require("inner_progress"),require("inner_exits")
local w={single=true,free=true,paused=false,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true}
for _,name in ipairs(P.names) do w.known[name]=true end
local s=C.new("a","b",{})
s:sync(w)
local count=0
for l,x in ipairs({0,30,75,100}) do
 for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do
  for _,row in ipairs(X.options(id)) do
   local who,k,r=row[1],row[2],row[3]
   local f=who:lower().."Informed"
   s.data.contacts={[who]=x}
   s.data.trust=x
   s.data.finale=l==4
   s.data.finales={[who]=l==4}
   local function run(key)
    local t=assert(P.start(s,w,id))
    assert(P.finish(s,w,t,r,key,"alive",who))
    assert(not P.finish(s,w,t,r,key,"alive",who))
    w.free=true
    return t
   end
   f=who:lower().."Informed"
   w[f]=true
   local function resolve(key)
    local t=run(key)
    assert(P.decline(s,t))
    return t
   end
   resolve("unknown")
   assert(not P.resume(s,w))
   if r=="failed" then run(k) assert(not P.resume(s,w)) end
   resolve(k)
   w[f]=false
   assert(not P.resume(s,w))
   w[f]=true
   resolve(k)
   w.known[who]=false
   assert(not P.resume(s,w))
   w.known[who]=true
   local t=resolve(k)
   w.paused=true
   assert(not P.resume(s,w))
   w.paused=false
   assert(P.resume(s,w)==row[4][l])
   local h=s.data.history[#s.data.history]
   assert(h.who==who and h.attempt==t and P.pointsFor(s,who)==x)
   resolve(k)
   assert(not P.resume(s,w))
   count=count+1
  end
 end
end
assert(count==68 and #s.data.history==69 and #X.options("stronghold")==0)
print("IC 68 trust-specific exits passed")
