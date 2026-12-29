package.path="SRTweakMenu/?.lua;"..package.path
local AI=require("afterimage")
assert(AI.MAX==5 and AI.CAP==.30)
assert(AI.alpha({age=0,rank=0},nil,nil,2)==.3)
local last={age=AI.EVERY/2,at={0,0,0}}
assert(AI.progress(last,{.4,0,0})==.5 and AI.progress(last,{20,0,0})==0)
local W=require("inner_task_field")
local count=0
for _,v in ipairs(W.lots) do
 if v.police then
  local q=W.approach(v.at)
  local d=math.sqrt((q[1]-v.at[1])^2+(q[3]-v.at[3])^2)
  assert(d>=60.96 and d<=91.44)
  count=count+1
 end
end
assert(count==3 and not W.approach({0,0,0}))
local lines={}
for _,v in ipairs(require("inner_task_words").Troy.leave) do assert(not lines[v]);lines[v]=true end
assert(#require("inner_task_words").Troy.leave==20)
local s={data={history={}},level=function() return 4 end}
wml={}
local R=require("inner_ringer").new()
local w={close={Aisha=3.6}}
R:tick(s,nil,true,0,nil,nil,w)
local h=s.data.history
h[1]={who="Aisha",channel="sms",text="Hey."}
assert(not R:tick(s,nil,true,0,nil,nil,w) and h[1].channel=="in person" and h[1].read)
w.blockedTalk={Aisha=true}
h[2]={who="Aisha",channel="sms",text="Hey."}
assert(R:tick(s,nil,true,0,nil,nil,w)=="message" and not h[2].read)
local T=require("inner_talks")
assert(not T.ready(s,{past={}},"Aisha","talk.airplay",true))
assert(T.ready(s,{past={vk02=true,vk01=true}},"Aisha","talk.airplay",true))
local L=require("inner_late")
for i=1,6 do
 local msg=L.line(s,{wr08="complete",wr07="complete"},"Gat","up")
 assert(msg and not msg:find("look like hell"))
end
print("192 OK")


