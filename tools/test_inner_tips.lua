package.path="SRTweakMenu/?.lua;"..package.path
local C,P,T=require("inner_circle"),require("inner_progress"),require("inner_tips")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true}
for _,n in ipairs(P.names) do w.known[n]=true end
local function start()
 local s=C.new("x","save",{})
 s:sync(w)
 return s
end
for l,v in ipairs({0,30,75,100}) do
 local s=start()
 s.data.contacts={}
 s.data.finales={}
 s.data.trust=v
 s.data.finale=l==4
 assert(not T.tip(s,w,"x",2,{scene=T.routes[2][2],available=true,finished=false}))
 for i,r in ipairs(T.routes) do
  s.data.contacts[r[1]]=v
  s.data.finales[r[1]]=l==4
  local f={scene=r[2],available=true,finished=false,met=r[4],informed=l==4}
  assert(not T.tip(s,w,"old",i,f))
  local a=assert(T.tip(s,w,"x",i,f))
  assert(a:find(r[4+l],1,true) and #a<=110 and not T.tip(s,w,"x",i,f))
 end
 for _,n in ipairs({0,1,10,20,30,40,50,60}) do
  local f={confirmed=true,informed=true,count=n}
  assert(T.music(s,w,"x",f) and not s.data.askTrack and not T.music(s,w,"x",f))
 end
 for _,r in ipairs(T.tracks) do
  local f={confirmed=true,informed=true,file=r[1],source="unknown",owned=true}
  assert(not T.music(s,w,"x",f))
  f.source=r[2]
  assert(T.music(s,w,"x",f))
  assert(T.reply(s,w,"x",r[1],3))
  w.aishaPrivate=false
  assert(not T.reply(s,w,"x",r[1],1))
  w.aishaPrivate=true
  local j=l%2+1
  assert(T.reply(s,w,"x",r[1],j)==r[4+j] and not T.music(s,w,"x",f))
  assert(s.data.reviews[r[1]]==j)
 end
end
local s=start()
local page=T.page(s,w,function() return true end)
local stale=page.rows[1]
assert(stale.run():find("Row") and stale.run()=="Expired choice")
assert(page.rows[17].run())
assert(page.rows[1].run())
assert(not T.music(s,w,"x",{confirmed=true,informed=true,count=50,baseline=true}))
print("IC 32 activity tips, eight CD steps, three song threads and developer page passed")
