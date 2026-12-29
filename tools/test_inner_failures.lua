package.path="SRTweakMenu/?.lua;"..package.path
local C,P,R=require("inner_circle"),require("inner_progress"),require("inner_failures")
local w={single=true,free=true,paused=false,replay=false,forced=false,tss01="complete",known={Lin=true,Julius=true},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",linInformed=true}
local s=C.new("test","save",{})
s:sync(w)
local function fail(id,key)
 local t=assert(P.start(s,w,id))
 assert(P.finish(s,w,t,"failed",key,"alive"))
 assert(not P.finish(s,w,t,"failed"))
 w.free=true
 return t
end
local seen,count={},0
for l,x in ipairs({0,30,75,100}) do
 s.data.trust=x
 s.data.finale=l==4
 for id,list in pairs(R.reasons) do
  for _,suffix in ipairs(list) do
   local k=id.."_"..suffix
   for i=1,2 do
    local t=fail(id,k)
    assert(P.decline(s,t) and not P.decline(s,t))
    local a=P.resume(s,w)
    if k=="wr03_lin_died" or k=="wr03_donnie" then assert(not a)
    else
     assert(a and not seen[a],a or k)
     seen[a]=true
     count=count+1
    end
    assert(not P.resume(s,w) and s.data.trust==x and not next(s.data.awards))
   end
  end
 end
end
assert(count==96)
local function truck() return fail("wr01","wr01_truck_destroyed") end
local n=#s.data.history
local old=truck()
local fresh=truck()
assert(not P.decline(s,old) and not P.resume(s,w))
assert(P.decline(s,fail("wr01","unknown")) and not P.resume(s,w))
for _,field in ipairs({"linInformed","wr06","replay"}) do
 local orig=w[field]
 assert(P.decline(s,truck()))
 w[field]="blocked"
 assert(not P.resume(s,w))
 w[field]=orig
end
assert(#s.data.history==n)
for _,v in ipairs({"hospital","arrest"}) do
 local t=truck()
 assert(P.condition(s,t,v) and not P.condition(s,t,v) and P.decline(s,t))
 for _,f in ipairs({"forced","paused","recovering"}) do
  w[f]=true
  assert(not P.resume(s,w))
  w[f]=false
 end
 assert(P.resume(s,w) and not P.resume(s,w))
 n=n+1
 assert(#s.data.history==n and s.data.history[n].id==v and s.data.history[n].attempt==t)
end
P.start(s,w,"wr01")
local page=require("inner_scenarios").page(s,w,function() return true end)
page.rows[4].run()
assert(page.rows[2].label=="Decline retry")
page.rows[2].run()
assert(#s.data.history==n+1)
print("IC 96 distinct failure lines, retry, eligibility, recovery and menu passed")
