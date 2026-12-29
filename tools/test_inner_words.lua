-- What the six say at the church, their questions, and talking to nobody or to each other.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P=require("inner_circle"),require("inner_progress")
local Words,Contacts,Save=require("inner_words"),require("inner_contacts"),require("inner_save")
local names=P.names
local function world(past)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past=past or {tss01=true,tss02=true,vk02=true}}
 for _,n in ipairs(names) do w.known[n]=true end
 return w
end
local function session(seed,past)
 local s=Core.new("t","save",{storySeed=seed or 77,release=function() end})
 s.data.seen.welcome=1
 return s,world(past)
end
local function trust(s,name,n) if name=="Lin" then s.data.trust=n else s.data.contacts=s.data.contacts or {};s.data.contacts[name]=n end end
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
local env={hour=14}

-- Everybody has a hello, a second hello, a goodbye and a mutter at every level.
for _,name in ipairs(names) do
 local row=require("inner_words_"..name:lower())
 for level,points in ipairs({0,30,75}) do
  local s,w=session(level*31);trust(s,name,points)
  local W=Words.new();W:now(s,w)
  assert(W:level(name)==level,name)
  local seen,n={},0
  for i=1,3 do local t=W:greet(name,env);assert(has(row.hi[level],t),name.." "..tostring(t));if not seen[t] then n=n+1;seen[t]=true end end
  assert(n==3,"three hellos before one comes back: "..name)
  local tier=level>2 and 2 or 1
  assert(has(row.again[level],W:again(name,env)));assert(has(row.bye[level],W:bye(name)))
  assert(has(row.cutin[tier],(W:cutin(name,env))))
  local muttered={}
  for i=1,6 do local t=W:alone(name);assert(t==nil or has(row.alone,t));if t then assert(not muttered[t]);muttered[t]=true end end
  assert(next(muttered),name.." mutters")
  -- What they notice.
  local hurt,plain=W:greet(name,{hour=14,hurt=true});assert(has(row.notice.hurt[tier],hurt) and plain,name)
  local heard={}
  for i=1,6 do heard[W:greet(name,{hour=14,armed=true})]=true end
  local a,b=false,false
  for t in pairs(heard) do if has(row.notice.armed,t) then a=true elseif has(row.hi,t) then b=true end end
  assert(a and b,"a gun is noticed sometimes, not every time: "..name)
  local late=false
  for i=1,4 do late=late or has(row.notice.late,W:greet(name,{hour=2})) end
  assert(late,name)
 end
end

-- Seven questions each: three answers or silence, once for trust, and they remember.
for _,name in ipairs(names) do
 local past={}
 for _,id in ipairs(Words.missions) do past[id]=true end
 past.wr06,past.tss03=nil,nil
 local s,w=session(5,past)
 local W=Words.new();W:now(s,w)
 local row=require("inner_words_"..name:lower())
 local got,asked=0,0
 for round=1,12 do
  local ask=W:question(s,w,name,function() return true end)
  if ask then
   asked=asked+1
   local before=P.pointsFor(s,name)
   local token,text=W:open(s,w,name,function() return true end)
   assert(token and has(ask.ask,text) and s.phase=="conversation" and s.thread.ask==ask.key,name)
   local list=W:answers(s,w)
   assert(#list==3 and list[1]~=list[2])
   local pick=round%4+1
   local h=#s.data.history
   local answer=W:reply(s,w,token,pick)
   assert(s.phase=="idle" and answer and s.data.history[#s.data.history].text==answer,name)
   local gain=P.pointsFor(s,name)-before
   if pick==4 then assert(gain==0 and #s.data.history==h+1 and has(row.quiet,answer))
   elseif pick==ask.sore then assert(gain<=0 and require("inner_trust").mad(s,name))
   else assert(gain==require("inner_trust").gain(name,before,pick==ask.best and 4 or 2),name.." "..gain);assert(has(ask.reply[pick],answer));assert(s.data.history[h+1].who=="Playa") end
   assert(not W:reply(s,w,token,1),"one answer")
   assert(not W:question(s,w,name,function() return true end),"not two questions in a row")
  end
  s.data.clock=(s.data.clock or 0)+700
 end
 assert(asked==#row.asks and asked==8,name.." asked "..asked)
 -- The answer comes back days later, once.
 local later=0
 for i=1,12 do
  local t=W:greet(name,env)
  for _,r in ipairs(row.asks) do if has(r.later,t) then later=later+1 end end
 end
 assert(later>=3 and later<=7,name.." remembers "..later)
 local d=assert(Save.unpack(Save.pack(s.data)))
 assert(d.asked and next(d.asked),"kept in the save")
end
-- Gates: a question about a mission waits for it.
do
 local s,w=session(9,{})
 local W=Words.new();W:now(s,w)
 for _,name in ipairs(names) do
  for i=1,12 do
   local r=W:question(s,w,name,function() return true end)
   if r then assert(not r.after,name.." "..r.key);W:reply(s,w,(W:open(s,w,name,function() return true end)),1) end
   s.data.clock=(s.data.clock or 0)+700
  end
 end
 for i=1,20 do assert(not W:banter("Gat","Aisha")) end
end
-- Overheard: new ones first, either way round, never the same twice in a day.
do
 local past={};for _,id in ipairs(Words.missions) do past[id]=true end
 past.wr06,past.tss03=nil,nil
 local s,w=session(3,past)
 local W=Words.new();W:now(s,w)
 local seen,n={},0
 for i=1,20 do
  local row=W:banter(i%2==0 and "Gat" or "Aisha",i%2==0 and "Aisha" or "Gat")
  if row then
   assert(#row.lines>=3 and row.mood and not seen[row.lines[1][2]]);seen[row.lines[1][2]]=true;n=n+1
   assert((row.flip==true)==(i%2~=0),"flip")
   W:said(row)
  end
 end
 assert(n>=5,n)
 s.data.clock=(s.data.clock or 0)+20000
 assert(W:banter("Gat","Aisha"),"after a long while an old one will do")
 for i,a in ipairs(names) do for j=i+1,#names do
  local c=require("inner_rooms").scene(a,names[j])
  if c then assert(W:banter(a,names[j]),a.." and "..names[j].." have something to say") end
 end end
end
-- The page: somebody at the church asks, and there are four ways out. On the phone too.
for _,live in ipairs({false,true}) do
 for _,name in ipairs(names) do
  local s,w=session(12)
  local W=Words.new();W:now(s,w)
  local field={words=W,choices=function() end,extras=function() return {} end}
  local current=function() return true end
  local page=Contacts.page(s,w,current,not live and name or nil,true,field)
  if live then for _,r in ipairs(page.rows) do if r.label==name then r.run();break end end end
  local row
  for _,r in ipairs(page.rows) do if r.label==(live and Words.prompt[s:level(name)] or "[Let "..name.." talk]") then row=r end end
  assert(row,name.." has something to ask"..tostring(live))
  local said=row.run()
  assert(s.phase=="conversation" and has(require("inner_words_"..name:lower()).asks,said),tostring(said))
  assert(#page.rows==4 and page.rows[4].label==(live and "Don't Answer" or "Stay Quiet"),#page.rows)
  local msg=page.rows[1+#name%3].run()
  assert(type(msg)=="string" and s.phase=="idle" and P.pointsFor(s,name)>=2)
 end
end
-- More to talk about face to face than three things.
for _,name in ipairs(names) do
 local s,w=session(4);local W=Words.new();W:now(s,w)
 local topics={}
 local T_again=require("inner_talks").again
 for day=0,6 do
  s.data.clock=day*T_again
  local page=Contacts.page(s,w,function() return true end,name,true,{words=W,choices=function() end,extras=function() return {} end})
  local n=0
  for _,r in ipairs(page.rows) do if not topics[r.label] then topics[r.label]=true end;n=n+1 end
  assert(n<=9,name.." "..n)
 end
 local n=0;for _ in pairs(topics) do n=n+1 end
 assert(n>=5,name.." has "..n.." things to say in person")
end
print("hellos, goodbyes, notices, 42 questions, memories, overheard talk and pages OK")
