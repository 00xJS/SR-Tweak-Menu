-- Calling somebody is a talk of its own (2.6.180): they pick up, say things nobody says by text or in person, come along
-- when they are asked, and hang up.
package.path="SRTweakMenu/?.lua;"..package.path
local Call,Words,Core,P,Facts=require("inner_call"),require("inner_call_words"),require("inner_circle"),require("inner_progress"),require("inner_facts")
local names=P.names
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
local function each(t,fn) if type(t)=="table" then for k,v in pairs(t) do each(v,fn) end elseif type(t)=="string" then fn(t) end end
local function read(f) local h=io.open("SRTweakMenu/"..f,"rb");local t=h:read("a");h:close();return t end
-- The words: nobody says them anywhere else, and the player keeps to a friend's length.
local others=read("inner_talks.lua")..read("inner_words_julius.lua")..read("inner_words_gat.lua")..read("inner_words_dex.lua")..read("inner_words_troy.lua")..read("inner_words_lin.lua")..read("inner_words_aisha.lua")..read("inner_calls.lua")
local seen={}
for _,n in ipairs(names) do
 local f=Words[n]
 assert(#f.beside>=3 and #f.talk>=4 and #f.up[1]>=3 and #f.up[2]>=3 and #f.just>=2 and #f.bye[1]>=3 and #f.bye[2]>=3,n)
 local keys={}
 for _,r in ipairs(f.talk) do
  assert(not keys[r[1]] and (r.best==1 or r.best==2),n);keys[r[1]]=true
  for level=1,2 do for _,text in ipairs({r[2][level],r[4][1][level],r[5][1][level]}) do
   local words=select(2,text:gsub("%S+",""))
   assert(#text<=70 and words<=(level==1 and 14 or 99),n..": "..text)
  end end
 end
 each(f,function(text)
  if keys[text] or text:find("^%l%l%d%d$") then return end
  -- A word or two may come up again somewhere.
  assert(#text<16 or not seen[text] and not others:find('"'..text..'"',1,true),"said elsewhere: "..text);seen[text]=true
  assert(#text<=100 and text:find("[%.%?!]$") and not text:find("[^\32-\126]") and not text:find("Boss"),text)
  if n=="Gat" then assert(not text:find("Aisha") and not text:find("Eesh"),text) end
 end)
end
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,control=true,confirmed=true,travel=true,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",wr01="complete",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true,wr01=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,absent={},routes={},guests={},open={},finished={}}
 for _,n in ipairs(names) do w.known[n]=true;w.absent[n]=true end
 return w
end
local function session(name,points)
 local reserved
 local s=Core.new("t","save",{storySeed=7,alwaysAnswers=true,random=function() return .5 end,reserve=function(_,kind,who) reserved={kind,who};return "id" end,release=function() end,joined=function() return false end,transfer=function() end,say=function() end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.clock=10000
 if name=="Lin" then s.data.trust=points;s.data.finale=points>=100 else s.data.contacts={[name]=points};s.data.finales={[name]=points>=100} end
 local w=world();s:sync(w)
 s.words=require("inner_words").new();s.words:now(s,w)
 return s,w,function() return reserved end
end
local function label(c,text) for _,r in ipairs(c:rows()) do if r.label==text then return r end end end
for _,n in ipairs(names) do
 for level,points in pairs({[3]=80,[4]=100}) do
  local s,w,got=session(n,points)
  assert(s:level(n)==level,n.." "..s:level(n))
  assert(Call.can(s,w,n),n)
  local c=Call.start(s,w,n)
  assert(c and has(Words[n].up[level-2],c.text),n.." picks up")
  -- The first thing on the list is a talk, the last two are coming along and hanging up.
  local rows=c:rows()
  assert(#rows>=4 and #rows<=5 and rows[#rows].label=="Hang Up" and rows[#rows-1].come,n.." "..#rows)
  local function find(text) for _,r in ipairs(Words[n].talk) do if r[2][level-2]==text then return r end end end
  local r=assert(find(rows[1].label),rows[1].label)
  local before=P.pointsFor(s,n)
  local said=rows[1].run();assert(said==r[3][level-2] and c.text==said,n)
  local pair=c:rows();assert(#pair==2 and pair[1].label==r[4][1][level-2] and pair[2].label==r[5][1][level-2],n)
  said=pair[r.best].run();assert(said==r[3+r.best][2][level-2],n)
  if points<100 then assert(P.pointsFor(s,n)>before,n.." liked that") end
  -- Said is said: the same talk does not come up again on this call or the next.
  assert(not label(c,rows[1].label))
  -- None of it waits as an unread text, and none of it is a text.
  for _,h in ipairs(s.data.history) do if h.channel~="call" then error(n.." "..tostring(h.id).." "..h.text) end end
  -- Everything there is to say, then only coming along and hanging up.
  for _=1,6 do local l=c:rows();if l[1].talk then l[1].run();c:rows()[1].run() end end
  local l=c:rows();assert(#l>=2 and not l[1].talk,n)
  said=l[#l].run();assert(has(Words[n].bye[level-2],said) and c.over,n.." hangs up")
  assert(s.phase=="idle" and not got())
  -- Hours later there is something to talk about again.
  s.data.clock=s.data.clock+Call.again+1
  assert(Call.start(s,w,n):rows()[1].talk,n)
  -- Come along.
  c=Call.start(s,w,n);l=c:rows();said=l[#l-1].run()
  assert(s.phase=="dialing" and got()[1]=="call" and got()[2]==n and c.over,n.." comes along")
  assert(has(require("inner_calls")[n].coming,said),tostring(said))
 end
 -- Straight after a talk in person.
 local s,w=session(n,80)
 require("inner_talks").met(s,n)
 assert(has(Words[n].just,Call.start(s,w,n).text),n.." was just there")
 assert(not has(Words[n].just,Call.start(s,w,n).text),"once")
 -- Somebody who stands next to the player does not need the phone. Mad or not, they say so.
 s,w=session(n,80);assert(has(Words[n].beside,Call.beside(s,w,n)))
 require("inner_trust").lose(s,n,"bad");assert(has(require("inner_trust").words[n].still,Call.beside(s,w,n)))
 -- Not a friend: the number does not work. One call owed: they come, but it is no chat.
 s,w=session(n,40);assert(not Call.can(s,w,n))
 s.data.owed={[n]=true};assert(Call.can(s,w,n))
 local c=Call.start(s,w,n);local l=c:rows();assert(#l==2 and l[1].come and l[2].label=="Hang Up",n.." "..#l)
 l[1].run();assert(s.phase=="dialing",n)
 -- Somebody who is not talking to the player says so and hangs up.
 s,w=session(n,80)
 local Trust=require("inner_trust");for _=1,6 do Trust.lose(s,n,"severe") end
 if s:level(n)<3 then if n=="Lin" then s.data.trust=80 else s.data.contacts[n]=80 end end
 assert(Trust.mad(s,n),n);c=Call.start(s,w,n)
 assert(c.over and has(Trust.words[n].still,c.text) and #c:rows()==0,n)
 -- They were just along: they pick up and talk, but they do not come out again.
 s,w=session(n,80);s.data.callNext={[n]=s.data.clock+500}
 c=Call.start(s,w,n);l=c:rows();local text=l[#l-1].run()
 assert(s.phase=="idle" and has(require("inner_status").lines[n],text),tostring(text))
end
-- Before the bomb, nobody talks to Aisha as if she were dead.
do local s,w=session("Aisha",80);w.vk02,w.past.vk02="unstarted",nil
 for _,r in ipairs(Call.start(s,w,"Aisha"):rows()) do assert(not r.talk,r.label) end
end
-- A mission starts in the middle of it.
do local s,w=session("Dex",80);local c=Call.start(s,w,"Dex");local r=c:rows()[1];s:begin("mission");r.run();assert(c.over) end
-- Late in the story every talk still has its answers.
do local w=world();w.gatHeld=true;w.vk04a="complete";w.wr06="complete";w.wr08="complete"
 for _,n in ipairs({"Julius","Dex","Troy","Aisha"}) do for _,r in ipairs(Words[n].talk) do each({r[2],r[3],r[4],r[5]},function(t) assert(Facts.fits(w,n,t),n..": "..t) end) end end
end
-- Lin works for the Rollerz (2.6.181). What she says when the phone rings depends on how far that has come.
do
 local Shift=require("inner_lin_calls")
 local dice
 local function call(set)
  local s,w=session("Lin",80)
  s.api.random=function() return dice end
  for k,v in pairs(set or {}) do w[k]=v end
  return Call.start(s,w,"Lin"),s,w
 end
 local mansion={past={tss01=true,tss02=true,wr01=true,wr02=true,wr03=true},wr04="unstarted",hour=14,open={wr04={actionable=true}}}
 -- Sharp and Price are at the mansion: knock it off, and she hangs up.
 dice=0
 local c,s,w=call(mansion);assert(c.over and has(Shift.hush.wr04,c.text),c.text)
 -- A little later she can talk.
 s.data.clock=(s.data.clock or 0)+Shift.stays+1
 c=Call.start(s,w,"Lin");assert(not c.over)
 -- Or: come over and listen. Yes, what is it, no.
 dice=Shift.odds.hush+.01
 c,s=call(mansion);assert(not c.over and has(Shift.drop.wr04,c.text),c.text)
 local rows=c:rows();assert(#rows>=2 and rows[1].work and s.briefAsk and s.briefAsk.id=="wr04")
 dice=.99;c=call(mansion);assert(not c.over and has(Words.Lin.up[1],c.text))
 -- The next one has its own words.
 dice=0;c=call({past={wr01=true,wr02=true,wr03=true,wr04=true},hour=14,open={wr05={actionable=true}}});assert(has(Shift.hush.wr05,c.text))
 -- Nothing going on up there: she is at work now and then, by day and not at night.
 local plain={past={wr01=true,wr02=true},hour=14}
 dice=0;c=call(plain);assert(c.over and has(Shift.work.new,c.text),c.text)
 c=call({past={wr01=true,wr02=true,wr03=true},hour=14});assert(has(Shift.work.trusted,c.text))
 c=call({past={wr01=true,wr02=true},hour=4});assert(not c.over,"asleep or awake, not at work")
 -- Before she is with them there is no such thing.
 c=call({past={tss01=true},wr01="unstarted",hour=14});assert(not c.over)
 -- She is at the church, or somebody else is called: the usual.
 c=call({past={wr01=true,wr02=true},hour=14,guests={Lin="x"}});assert(not c.over)
 for _,list in ipairs({Shift.hush.wr04,Shift.hush.wr05,Shift.drop.wr04,Shift.drop.wr05,Shift.work.new,Shift.work.trusted}) do
  assert(#list>=4)
  for _,text in ipairs(list) do assert(#text<=100 and text:find("[%.%?!]$") and not text:find("[^\32-\126]") and not seen[text] and not others:find('"'..text..'"',1,true),text);seen[text]=true end
 end
end
print("ok")
