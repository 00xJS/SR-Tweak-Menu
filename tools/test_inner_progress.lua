package.path="SRTweakMenu/?.lua;"..package.path
local Core=require("inner_circle")
local P=require("inner_progress")
local w={single=true,free=true,replay=false,forced=false,tss01="complete",julius=true,
 linIntroduced=true,wr06="unstarted",wr07="unstarted",known={Julius=true},arrested=false,epilogue=false,
 dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",linInformed=true}
local s=Core.new("first","save1",{})
s:sync(w)
local function valid(text)
 assert(type(text)=="string" and #text>0 and #text<=100 and not text:find("[^ -~]"),text)
end
local talk={Julius="talk.orders",Lin="talk.busy",Gat="talk.good",Dex="talk.up",Troy="talk.home",Aisha="talk.song"}
for _,name in ipairs(P.names) do
 w.known[name]=true
 local token,text=P.open(s,w,name,talk[name])
 valid(text)
 local answer=P.reply(s,w,token,1)
 valid(answer)
 assert(not P.reply(s,w,token,1) and P.pointsFor(s,name)>0)
end
local function blocked(name,key,value)
 local prev=w[key]
 s.data.talked=nil
 local t=P.open(s,w,name,talk[name])
 assert(t)
 w[key]=value
 assert(not P.reply(s,w,t,1) and s.phase=="idle")
 assert(not P.open(s,w,name,talk[name]))
 w[key]=prev
end
blocked("Julius","arrested",true)
blocked("Julius","epilogue",true)
blocked("Gat","vk04a","active")
blocked("Aisha","aishaPrivate",false)
blocked("Troy","troy","gone")
blocked("Dex","dexAvailable",nil)
blocked("Lin","wr07","complete")
blocked("Lin","replay",true)
s.data.talked=nil
local old=P.open(s,w,"Lin","talk.busy")
local start=s.data.trust
local attempt=P.start(s,w,"wr01")
assert(P.finish(s,w,attempt,"failed"))
local retry=P.start(s,w,"wr01")
assert(not P.finish(s,w,attempt,"complete"))
assert(P.finish(s,w,retry,"complete"))
w.free=true;w.forced=true
assert(not P.resume(s,w))
w.forced=false
assert(P.resume(s,w) and not P.resume(s,w))
assert(not s.data.seen["wr01.failed"] and s.data.trust==start+18)
local token,line=P.open(s,w,"Lin","talk.wheels")
assert(token and line==require("inner_talks").rows.Lin.text[2][3][1])
local prior=s:snapshot()
local liberation=P.start(s,w,"wr06")
assert(not P.reply(s,w,token,1))
assert(P.finish(s,w,liberation,"failed"))
w.free=true
assert(not P.open(s,w,"Lin","talk.race"))
w.wr06="unstarted"
local earlier=Core.new("rollback","save1",{},prior)
assert(P.open(earlier,w,"Lin","talk.race"))
assert(not P.reply(earlier,w,old,2))
assert(not P.open(s,w,"Lin","talk.race"),"an unread mission result blocks small talk")
P.resume(s,w)
local menu=require("inner_contacts").page(s,w,function() return true end)
assert(#menu.rows==6)
menu.rows[1].run()
local stale=menu.rows[1]
stale.run()
assert(stale.run()=="Expired choice")
menu.rows[2].run()
assert(menu.rows[#menu.rows].label=="Back to Contacts" and #menu.rows>=2 and #menu.rows<=5,#menu.rows)
print("IC six contacts, timeline and menu OK")

w.wr01="unstarted"
local demo=Core.new("demo","other",{})
demo:sync(w)
local events=require("inner_scenarios").page(demo,w,function() return true end)
events.rows[1].run()
assert(demo.phase=="mission")
events.rows[2].run()
events.rows[1].run()
assert(demo.phase=="mission")
events.rows[1].run()
events.rows[1].run()
assert(w.free and demo.data.trust==18 and #demo.data.history==2)
