package.path="SRTweakMenu/?.lua;"..package.path
local C,P,R=require("inner_circle"),require("inner_progress"),require("inner_replay")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted"}
for _,n in ipairs(P.names) do w.known[n]=true end
local function fresh(seed)
 local s=C.new("s","save",{storySeed=seed})
 s:sync(w)
 return s
end
for _,n in ipairs(P.names) do
 w.vk07="complete";w.vk02=n=="Gat" and "complete" or nil
 local seen={}
 for l,v in ipairs({0,30,75,100}) do
  for seed=1,50 do
   local s=fresh(seed*7919)
   s.data.contacts={[n]=v}
   s.data.trust=v
   s.data.finales={[n]=l==4}
   s.data.finale=l==4
   assert(not R.close(s,w,"stale",n,true))
   w.replay=true
   assert(not R.close(s,w,"s",n,true))
   w.replay=false
   local text=assert(R.close(s,w,"s",n,true))
   assert(s.data.parting[n].level==l and not R.close(s,w,"s",n,true))
   seen[text]=true
  end
 end
 local count=0
 for _ in pairs(seen) do count=count+1 end
 assert(count==8,n.." closings "..count)
end
-- The dice are fair for every name, however alike the keys are.
for _,n in ipairs(P.names) do
 local low=0
 for seed=1,2000 do if R.roll({data={storySeed=seed*7919}},"tags."..n)<10 then low=low+1 end end
 assert(low>140 and low<260,n.." "..low)
end
print("IC fair dice and 48 closings passed")
