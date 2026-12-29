package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local w={single=true,free=true,forced=false,replay=false,tss01="complete",julius=true,known={Julius=true,Lin=true},arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=1,control=true,driver=true,speed=6}
local count=0
local api={reserve=function(id) count=count+1;return id end,release=function() count=count-1 end,valid=function() return true end,random=function() return .1 end,joined=function(id) return w.join==id end,transfer=function() count=count-1 end}
local function make()
 local s=C.new("a","A1",api)
 for i=1,4 do s:sync(w) end
 assert(#s.data.history==2 and s.data.seen.welcome==1)
 return s
end
local function ride(s)
 assert(s:reply(w,"which",s.token))
 assert(s:reply(w,"details",s.token))
 assert(s:reply(w,"accept",s.token))
 if not s.token then return end
 w.seated=s.owned;s:step(w,0,s.token)
 assert(s.phase=="driving")
end
for _,field in ipairs({"seat","actorSlot","modelSlot","unique","path","partySpace"}) do
 local s=make();w[field]=false;ride(s);assert(count==0);w[field]=true
end
for _,event in ipairs({"hospital","arrest","failure","abandoned","retry","abort","cancel"}) do
 for i=1,20 do
  local s=make();ride(s);local t=s.token
  if event=="hospital" or event=="arrest" then s:signal(t,"failure") end
  s:signal(t,event);s:signal(t,event);w.confirmed=true;s:step(w,0,t)
  if event=="hospital" or event=="arrest" then
   assert(s.data.seen["ride.Lin."..event]==1 and not s.data.seen["ride.Lin.failure"])
   assert(s:reply(w,"reassure",s.token))
  end
  s:stop();s:stop();assert(count==0 and s.data.trust==0)
 end
end
for _,fps in ipairs({15,120}) do
 local s=make();s.data.trust=20;ride(s)
 local t=s.token
 w.paused=true;s:step(w,1,t);assert(s.elapsed==0);w.paused=false
 w.speed=6
 for i=1,150*fps do s:step(w,1/fps,t) end
 s.score=100
 w.atDrop=true;w.speed=0;s:step(w,0,t);s:signal(t,"hospital")
 assert(s.data.trust==32 and s:level()==2 and count==0)
 local snapshot=s:snapshot()
 assert(not pcall(C.new,"b","B1",api,snapshot))
 s=C.new("b","A1",api,snapshot);s:sync(w);assert(s.phase=="idle")
 assert(not s:contact(w,true),"nobody comes running yet");s.data.trust=80
 s:contact(w,true);w.join=s.owned;s:step(w,0,s.token)
 assert(s.data.seen.joined==1 and count==0)
end
local s=make();s:reply(w,"wreck",s.token);s:contact(w,false);assert(s.data.seen.callback)
s:reply(w,"ride",s.token);local old=s.token
w.wr06="active";s:sync(w);w.wr06="unstarted";assert(not s:reply(w,"accept",old))
w.wr07="complete";assert(not s:contact(w,false))
w.wr07="unstarted"
local hold=make()
local stale=hold.token
w.wr06="active"
assert(not hold:reply(w,"ride",stale))
w.wr06="unstarted"
assert(not hold:reply(w,"ride",stale))
local recovery=make()
ride(recovery)
recovery:signal(recovery.token,"hospital")
w.recovering=true
for i=1,91 do recovery:step(w,1,recovery.token) end
assert(recovery.phase=="idle" and count==0)
local records={tss01=100,wr01=200,wr06=300}
local mock={MULTIPLAYER=10,playing=function() return true end,player=function() return 1 end,
 cstr=function(_,name) return name end,pointer_ok=function(p) return p>0 end}
function mock.call(_,address,args)
 if address==0x82637C18 then return args[1] end
 assert(address==0x822157C8)
 return records[args[1]] or 0
end
package.loaded.game=mock
local multiplayer=0
wml={read_u8=function(p)
 if p==10 then return multiplayer end
 return p==104 and 0x41 or 1
end}
local reader=require("inner_story")
local flags=reader.read({})
assert(flags.tss01=="complete" and flags.wr01=="incomplete" and flags.wr07=="unknown")
multiplayer=1
assert(reader.read({})==nil)
print("IC offline scenarios passed")
