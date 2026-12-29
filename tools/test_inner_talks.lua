-- What there is to talk about: every line, what trust does to it, and how it is dealt out.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,T,F=require("inner_circle"),require("inner_progress"),require("inner_talks"),require("inner_facts")
local Contacts=require("inner_contacts")
local function world()
 local w={single=true,free=true,control=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk02="unstarted",vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true}}
 for _,n in ipairs(P.names) do w.known[n]=true end
 return w
end
local function fresh(points,seed)
 local s=Core.new("t","save",{storySeed=seed or 31,random=function() return .4 end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.trust,s.data.contacts,s.data.finales=points or 0,{},{}
 for _,n in ipairs(P.names) do s.data.contacts[n]=points or 0;s.data.finales[n]=points==100 end
 s.data.finale=points==100
 return s
end
local yes=function() return true end
-- ---------------------------------------------------------------- lines
local count,theirs,mine=0,{},{}
local household={"laundry","breakfast","light bill","sandwich","bowling","groceries","dishes","playlist","mission","level","quest"}
local now={"right now","get over here","come over","come by","on your way","be here in","hurry over"}
local function line(text,who,list)
 assert(type(text)=="string" and #text>0 and #text<=100 and not text:find("[^ -~]"),who..": "..tostring(text))
 assert(text:find("[%.%?!'\"]$"),who.." ends like a sentence: "..text)
 local low=text:lower()
 for _,x in ipairs(household) do assert(not low:find("%f[%a]"..x.."%f[%A]"),who..": "..text) end
 for _,x in ipairs(now) do assert(not low:find(x,1,true),"nobody is asked to come now: "..text) end
 -- A single word may come from two people, but not twice from the same one.
 if list then local k=#text<=12 and who..text or text;assert(not list[k],"twice: "..who..": "..text);list[k]=true end
 count=count+1
end
for _,name in ipairs(P.names) do
 for place,least in pairs({here=4,text=4}) do
  local rows=T.rows[name][place]
  assert(#rows>=least,name)
  for _,r in ipairs(rows) do
   assert(#r[2]==4 and #r[3]==4 and (r.best==1 or r.best==2),r[1])
   local asks={}
   for l=1,4 do line(r[2][l],name,asks);line(r[3][l],name,theirs) end
   for c=4,5 do
    assert(#r[c][1]==4 and #r[c]==3,name.." "..r[1])
    for l=1,4 do line(r[c][1][l],name) end
    line(r[c][2],name,theirs);line(r[c][3],name,theirs)
   end
   for l=1,4 do assert(r[4][1][l]~=r[5][1][l],"two different answers: "..r[4][1][l]) end
  end
 end
 for l=1,4 do assert(#T.busy[name][l]==2);for _,t in ipairs(T.busy[name][l]) do line(t,name,theirs) end end
 for h=1,2 do assert(#T.just[name][h]==2);for _,t in ipairs(T.just[name][h]) do line(t,name,theirs) end end
end
-- A text can come at any hour, and it says nothing that the player can see is not so.
for _,name in ipairs(P.names) do for _,r in ipairs(T.rows[name].text) do
 local all={}
 for l=1,4 do all[#all+1]=r[2][l];all[#all+1]=r[3][l];all[#all+1]=r[4][1][l];all[#all+1]=r[5][1][l] end
 for c=4,5 do all[#all+1]=r[c][2];all[#all+1]=r[c][3] end
 for _,t in ipairs(all) do for _,x in ipairs({"tonight","quiet night","my night","you up%?","still up","it's late","night,","night%.$","wait up","got hit","making a noise"}) do
  assert(not t:lower():find(x),name.." "..r[1]..": "..t)
 end end
end end
do
 local function all(done,guests)
  local w=world();w.guests=guests
  for _,id in ipairs(done or {}) do w.past[id]=true;w[id]="complete" end
  return function(name,key,visit) return P.open(fresh(30),w,name,"talk."..key,visit and yes or nil)~=nil end
 end
 local far,near=all(),all(nil,{Troy=1,Aisha=1,Gat=1,Dex=1})
 for _,v in ipairs({{"Troy","where"},{"Troy","home"},{"Aisha","studio"}}) do assert(far(v[1],v[2]) and not near(v[1],v[2]),"they are right here: "..v[2]) end
 assert(all({"vk02"})("Aisha","late") and not all({"vk02"},{Gat=1})("Aisha","late"),"Johnny is right here")
 assert(near("Dex","phones") and near("Troy","mood"))
 assert(far("Dex","map",true) and far("Dex","job") and not all({"lc10"})("Dex","map",true) and not all({"lc10"})("Dex","job"),"the Carnales are gone")
 assert(not far("Gat","knee") and all({"vk05"})("Gat","knee"),"his knee, once it was shot")
 local s,w=fresh(75),world();w.past.lc10=true;w.lc10="complete"
 assert(T.rows.Julius.here[1][3][3]:find("three crews")==nil,"how many are left changes")
end
-- Words about the night wait for the night, and no list is left empty by day.
do
 local w=world()
 for _,t in ipairs({"Not tonight, man. I'm beat.","I like it this late. Nobody wants anything.","That's all. Good night."}) do
  w.hour=13;assert(not F.fits(w,"Troy",t),"one in the afternoon: "..t)
  w.hour=22;assert(F.fits(w,"Troy",t),t)
  w.hour=nil;assert(F.fits(w,"Troy",t),"no clock, no rule")
 end
 w.hour=13;assert(F.fits(w,"Troy","I was up all night with that."))
 w.vk02,w.vk05,w.vk07="complete","complete","complete"
 local function look(path,t)
  if type(t)~="table" then return end
  local texts,left={},0
  for _,x in ipairs(t) do if type(x)=="string" then texts[#texts+1]=x;if not F.night(x) then left=left+1 end end end
  assert(#texts==0 or left>0 or path:find("late"),path..": nothing left by day: "..tostring(texts[1]))
  for k,x in pairs(t) do look(path.."."..tostring(k),x) end
 end
 for _,f in ipairs({"job_words","failures","recovery","moments","ride_words","ride_more","radio_words","wish_words","call_words",
  "words_julius","words_lin","words_gat","words_dex","words_troy","words_aisha","road_julius","road_lin","road_gat","road_dex","road_troy","road_aisha"}) do
  look(f,require("inner_"..f))
 end
end
-- ----------------------------------------------------- one talk, both ways
local paths=0
for _,name in ipairs(P.names) do
 for place,rows in pairs(T.rows[name]) do
  local visit=place=="here" and yes or nil
  for _,r in ipairs(rows) do
   local w=world()
   for _,id in ipairs(r.after or {}) do w.past[id]=true;w[id]="complete" end
   for _,id in ipairs(r.before or {}) do w.past[id]=nil;w[id]="unstarted" end
   if name=="Lin" then w.wr02=w.past.wr02 and "complete" or "unstarted" end
   for l,x in ipairs({0,30,75,100}) do
    for c=1,2 do
     local s=fresh(x)
     local i="talk."..r[1]
     assert(s:level(name)==l)
     assert(not P.open(s,w,name,i,not visit and yes or nil),"church and phone never share a talk: "..i)
     local token,text=P.open(s,w,name,i,visit)
     assert(token and text==r[3][l],name.." "..i)
     local h=s.data.history
     assert(h[#h].channel==(visit and "in person" or "sms") and h[#h].read and h[#h-1].text==r[2][l])
     local said=assert(P.reply(s,w,token,c))
     assert(said==r[3+c][l<3 and 2 or 3] and h[#h-1].text==r[3+c][1][l] and h[#h].read)
     assert(P.pointsFor(s,name)==x+require("inner_trust").gain(name,x,r.best==c and 3 or 1),"what it is worth")
     assert(s.phase=="idle" and not P.open(s,w,name,i,visit),"said once")
     s.data.clock=(s.data.clock or 0)+T.again
     assert(P.open(s,w,name,i,visit) and P.reply(s,w,s.token,c),"again after hours")
     assert(P.pointsFor(s,name)==(function() local g=require("inner_trust").gain;local a=x+g(name,x,r.best==c and 3 or 1);return a+g(name,a,1) end)(),"but it pays next to nothing")
     assert(T.recent(s,name)==(visit~=nil))
     paths=paths+1
    end
   end
   -- More trust, another talk.
   local s=fresh(29)
   assert(P.reply(s,w,P.open(s,w,name,"talk."..r[1],visit),r.best))
   assert(not P.open(s,w,name,"talk."..r[1],visit),"no instant repeat after promotion")
   s.data.clock=(s.data.clock or 0)+600
   assert(s:level(name)==2 and P.open(s,w,name,"talk."..r[1],visit),"new at the next level")
  end
 end
end
-- ------------------------------------------------------------- the deal
local alike,hands=0,{}
for seed=1,60 do
 for _,name in ipairs(P.names) do
  local w=world()
  local s=fresh(0,seed*7919)
  local a=P.hand(s,w,name,yes)
  assert(#a>=3 and #a<=6,"three to six: "..#a)
  assert(table.concat(P.hand(s,w,name,yes),",")==table.concat(a,","),"stays the same while you talk")
  local b=P.hand(s,w,name)
  assert(#b>=2 and #b<=3,"a couple of options by phone: "..#b)
  for _,i in ipairs(b) do for _,j in ipairs(a) do assert(i~=j) end end
  hands[name]=hands[name] or {};hands[name][table.concat(b,",")]=true
  -- One by one they go, and nothing takes their place.
  for n=#a,1,-1 do
   assert(P.reply(s,w,P.open(s,w,name,a[1],yes),1))
   a=P.hand(s,w,name,yes);assert(#a==n-1,n)
  end
  s.data.clock=(s.data.clock or 0)+T.rest-1
  assert(#P.hand(s,w,name,yes)==0)
  -- Later: what was not said yet, and nothing that was.
  s.data.clock=s.data.clock+2
  for _,i in ipairs(P.hand(s,w,name,yes)) do assert(not (s.data.talked or {})[name.."."..i:sub(6)],i) end
 end
end
for name,list in pairs(hands) do local n=0;for _ in pairs(list) do n=n+1 end;assert(n>=4,name.." always the same by phone: "..n) end
-- A deal survives saving and loading.
do
 local w,s=world(),fresh(0)
 local a=P.hand(s,w,"Gat",yes)
 assert(P.reply(s,w,P.open(s,w,"Gat",a[1],yes),1))
 local r=Core.new("again","save",{storySeed=31},s:snapshot())
 local b=P.hand(r,w,"Gat",yes)
 assert(#b==#a-1 and not P.open(r,w,"Gat",a[1],yes))
end
-- ------------------------------------------------------------ the pages
local field={words=nil,choices=function() end,extras=function() return {} end,rides=function() return {} end}
local function labels(page) local l={};for _,r in ipairs(page.rows) do l[#l+1]=r.label end;return table.concat(l," | ") end
for _,name in ipairs(P.names) do for l,x in ipairs({0,30,75,100}) do
 local w,s=world(),fresh(x)
 local page=Contacts.page(s,w,yes,name,true,field)
 local n=0
 while page.rows[1].label~=T.ask.more[s:level(name)] do
  n=n+1;assert(n<30,labels(page))
  page.rows[1].run()
 end
 -- Talk and the last step can earn a level on the way.
 l=s:level(name)
 assert(#page.rows==1,labels(page))
 local text=page.rows[1].run()
 local known;for _,t in ipairs(T.busy[name][l]) do known=known or t==text end
 assert(known and page.close_after==1,"they send the player off: "..tostring(text))
 -- By phone right after: told once that they just talked, then nothing.
 local phone=Contacts.page(s,w,yes,nil,true,field)
 for _,r in ipairs(phone.rows) do if r.label==name then r.run();break end end
 assert(phone.rows[1].label==T.ask.minute[l],labels(phone))
 text=phone.rows[1].run();known=nil
 for _,t in ipairs(T.just[name][l>2 and 2 or 1]) do known=known or t==text end
 assert(known,text)
 assert(phone.rows[1].label==T.nothing and not phone.rows[1].run,labels(phone))
 for _,r in ipairs(phone.rows) do assert(r.label~="Something Else") end
 -- With a favor to give, nobody says they have nothing.
 local jobs=setmetatable({rides=function() return {{"Need anything?",function() end,does="favor"}} end},{__index=field})
 page=Contacts.page(s,w,yes,name,true,jobs)
 assert(#page.rows==1 and page.rows[1].label=="Need anything?",labels(page))
end end
-- Work is a page of its own (2.6.181): one row leads there, and what somebody offers is answered before anything else.
do
 local w,s=world(),fresh(30)
 local said={}
 local lead=false
 local f=setmetatable({extras=function() return lead and {{"I'll go check it out.",function() lead=false;return "Go." end,work=true,only=true},{"I'll pass on that one.",function() lead=false end,work=true,only=true}}
  or {{"What are we doing next?",function() said[#said+1]="next";return "This." end,work=true},{"Anybody paying out there?",function() lead=true;return "That." end,work=true},{"Call Dex",function() end}} end},{__index=field})
 local page=Contacts.page(s,w,yes,nil,true,f)
 for _,r in ipairs(page.rows) do if r.label=="Dex" then r.run();break end end
 local function has(l) for _,r in ipairs(page.rows) do if r.label==l then return r end end end
 local talk=require("inner_playa").say("work_talk",2)
 assert(has(talk) and has("Call Dex") and not has("What are we doing next?"),labels(page))
 has(talk).run();assert(has("What are we doing next?") and has("Anybody paying out there?") and not has("Call Dex") and #page.rows==3 and page.rows[3].nav,labels(page))
 has("Anybody paying out there?").run();assert(#page.rows==2,labels(page))
 has("I'll go check it out.").run();assert(has("What are we doing next?"))
 assert(page.up);page.up();assert(has(talk) and not page.up)
end
-- What somebody asks for is a yes, a no, or a question about it.
do
 local w,s=world(),fresh(30);w.counts={hijacking=0}
 local page=Contacts.page(s,w,yes,nil,true,field)
 for _,r in ipairs(page.rows) do if r.label=="Dex" then r.run();break end end
 local open;for _,r in ipairs(page.rows) do if r.label==P.topic(s,"Dex","favor")[2] then open=r end end
 assert(open,labels(page));open.run();assert(s.phase=="conversation" and s.thread.index=="favor")
 assert(#page.rows==3 and page.rows[2].label==require("inner_playa").say("job_more",2,page.name or "Dex"),labels(page))
 assert(page.rows[2].run()==require("inner_favors").jobs.Dex.more and s.phase=="conversation" and #page.rows==2,labels(page))
end
-- ------------------------------------------------------------ the story
for _,name in ipairs(P.names) do
 for _,vk02 in ipairs({"unstarted","complete"}) do for _,vk04a in ipairs({"unstarted","complete"}) do for _,wr in ipairs({"unstarted","complete"}) do
  local w=world();w.vk02,w.vk04a,w.wr08=vk02,vk04a,wr
  for _,id in ipairs({"vk02","wr02","lc05","vk09","wr09"}) do w.past[id]=vk02=="complete" or nil end
  for _,x in ipairs({0,30,75,100}) do
   local s=fresh(x)
   if P.allowed(s,w,name) then
    for _,visit in ipairs({yes,false}) do
     for _,i in ipairs(P.hand(s,w,name,visit or nil)) do
      local way=assert(P.ways(s,w,name,i,visit or nil))
      for _,t in ipairs(way.open) do assert(F.fits(w,name,t),t) end
      for c=1,2 do for _,t in ipairs(way.reply[c]) do assert(F.fits(w,name,t),t) end end
     end
    end
   end
  end
 end end end
end
-- Before the city buries Aisha nobody says she is dead, whichever file it comes from.
do
 local w=world()
 assert(not F.fits(w,"Aisha","Get the door. I'm supposed to be dead.") and not F.fits(w,"Aisha","We're not late for anything. I'm dead. Slow down."))
 assert(F.fits(w,"Gat","If I'm late, I'm dead.") and F.fits(w,"Aisha","I'm in the booth, baby. Give me one more take."))
 w.vk02="complete"
 assert(F.fits(w,"Aisha","Get the door. I'm supposed to be dead.") and not F.fits(w,"Aisha","I'm in the booth, baby. Give me one more take."))
end
-- ------------------------------------------------- unread, once for old saves
do
 local H=require("inner_history")
 local d={history={}}
 for i=1,20 do d.history[#d.history+1]={who="Playa",text="a"..i,channel="sms"};d.history[#d.history+1]={who="Lin",text="b"..i,channel="sms"} end
 for i=1,5 do d.history[#d.history+1]={who="Gat",text="c"..i} end
 H.tidy(d)
 local n=0;for _,m in ipairs(d.history) do if m.who~="Playa" and not m.read then n=n+1;assert(m.who=="Gat") end end
 assert(n==H.fresh,n)
 d.history[#d.history+1]={who="Dex",text="new"};H.tidy(d);assert(not d.history[#d.history].read,"only once")
end
print("IC talks "..count.." lines, "..paths.." talks both ways, deals, pages and story windows passed")
