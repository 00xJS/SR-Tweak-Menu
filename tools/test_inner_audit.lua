package.path="SRTweakMenu/?.lua;"..package.path
local C,P,H=require("inner_circle"),require("inner_progress"),require("inner_church")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",vk02="unstarted",churchSafe=true,absent={}}
for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
local function fresh()
 local s=C.new("s","save",{storySeed=12345})
 s:sync(w)
 return s
end
local A=require("inner_style")
local count=0
local function level(n,x)
 local s=fresh()
 s.data.trust=x;s.data.contacts={[n]=x}
 s.data.finale=x==100;s.data.finales={[n]=x==100}
 return s
end
local function here() return true end
local s=fresh()
w.witness="Aisha";w.committed=true
for _,state in ipairs({"unknown","active","missing"}) do
 w.vk02="unstarted"
 local t=assert(P.open(s,w,"Aisha","talk.safe",here))
 w.vk02=state
 if state=="missing" then w.vk02=nil end
 assert(not P.reply(s,w,t,1) and s.phase=="idle")
 assert(not P.open(s,w,"Aisha","talk.contract",here) and P.allowed(s,w,"Aisha"))
 A.observe(s,w,"Aisha",{},0)
 assert(not s.observers)
end
-- Officially dead, she hides with the Saints: at the church she can be talked to, but not
-- about going out.
w.vk02="complete"
assert(P.present(s,w,"Aisha") and not P.open(s,w,"Aisha","talk.contract",here))
do local t=assert(P.open(s,w,"Aisha","talk.safe",here));assert(P.reply(s,w,t,1)) end
w.vk02="unstarted"
assert(P.open(s,w,"Troy","talk.joined",here))
w.troy="remote";s:sync(w)
assert(s.phase=="idle" and P.allowed(s,w,"Troy") and not P.present(s,w,"Troy"))
w.gatRecovered=true;w.vk04a="active"
assert(not P.allowed(s,w,"Gat"))
w.vk04a="complete";w.gatHeld=true
assert(not P.allowed(s,w,"Gat"))
w.gatHeld=false;assert(P.allowed(s,w,"Gat"))
w.wr08="complete";assert(not P.allowed(s,w,"Lin"))
w.loading=true
for _,n in ipairs(P.names) do assert(not P.allowed(s,w,n)) end
w.loading=false;w.gatRecovered=false;w.gatHeld=nil
local function check(text,n)
 local function has(word) return text:find("%f[%a]"..word.."%f[%A]") end
 assert(w.vk07=="complete" or not has("Ben"),text)
 assert(n~="Gat" or w.vk02=="complete" or not (has("Aisha") or has("Eesh")),text)
 assert(w.vk04a=="unstarted" or not (has("Johnny") or has("Gat")),text)
 assert(w.wr08=="unstarted" or not has("Lin"),text)
end
local states={"unstarted","complete"}
for _,a in ipairs(states) do for _,b in ipairs(states) do
 for _,c in ipairs(states) do for _,e in ipairs(states) do
  for _,f in ipairs({"early","remote"}) do
   w.vk02,w.vk04a,w.vk07,w.wr08,w.troy=a,b,c,e,f
   for _,n in ipairs(P.names) do
    for _,x in ipairs({0,30,75,100}) do
     local session=level(n,x)
     if P.allowed(session,w,n) then
      local total=0
      for _,p in ipairs({"here","text"}) do for _,row in ipairs(require("inner_talks").rows[n][p]) do
       local way=P.ways(session,w,n,"talk."..row[1],p=="here" and here or nil)
       if way then
        check(way.topic[2],n)
        for _,v in ipairs(way.open) do check(v,n) end
        for j=1,2 do
         check(way.topic[4+j][1],n)
         for _,v in ipairs(way.reply[j]) do check(v,n) end
        end
        count=count+1;total=total+1
       end
      end end
      assert(total>0,n)
     end
    end
   end
  end
 end end
end end
assert(count>1500,count)
print("IC audit",count,"talks that fit in 32 story combinations")

