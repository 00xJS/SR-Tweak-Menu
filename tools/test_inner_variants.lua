package.path="SRTweakMenu/?.lua;"..package.path
local C,P,T=require("inner_circle"),require("inner_progress"),require("inner_tips")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted"}
for _,n in ipairs(P.names) do w.known[n]=true end
local count=0
for level,x in ipairs({0,30,75,100}) do
 local function fresh(seed)
  local s=C.new("x","save",{dialogueSeed=seed})
  s.data.contacts={}
  s.data.finales={}
  for _,n in ipairs(P.names) do s.data.contacts[n]=x;s.data.finales[n]=level==4 end
  s.data.trust=x
  s.data.finale=level==4
  s:sync(w)
  return s
 end
 local function compare(fn)
  local a,b=fn(fresh(0)),fn(fresh(1))
  assert(a and b and a~=b and #a<=110 and #b<=110,tostring(a))
  count=count+1
 end
 for _,n in ipairs(P.names) do
 end
 for i,r in ipairs(T.routes) do
  compare(function(s) return T.tip(s,w,"x",i,{available=true,scene=r[2],finished=false,pastTutorial=true}) end)
 end
 for _,n in ipairs({0,1,10,20,30,40,50,60}) do
  compare(function(s) return T.music(s,w,"x",{count=n,confirmed=true,informed=true}) end)
 end
 for _,r in ipairs(T.tracks) do
  for i=0,3 do
   compare(function(s)
    local q=T.music(s,w,"x",{file=r[1],source=r[2],owned=true,informed=true,confirmed=true})
    if i==0 then return q end
    return T.reply(s,w,"x",r[1],i)
   end)
  end
 end
end
print("IC "..count.." paired dialogue checks passed")
