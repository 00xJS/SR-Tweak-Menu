-- What the play test of 2.6.181 showed (FEEDBACK-181.md). One block for each root cause.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,T,R,Playa=require("inner_circle"),require("inner_progress"),require("inner_trust"),require("inner_rides"),require("inner_playa")
local Facts,L,Routes=require("inner_facts"),require("inner_leads"),require("inner_routes")
local function has(t,x) for _,v in ipairs(t) do if v==x then return true end end end
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,control=true,confirmed=true,travel=true,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",wr01="complete",vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,
  past={tss01=true,tss02=true,vk02=true,wr01=true},hour=14,access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,absent={},routes={},guests={},finished={},open={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 return w
end
local function session(name,points)
 local s=Core.new("t","save",{storySeed=7,random=function() return .5 end,reserve=function() end,release=function() end,pay=function() end,say=function() end})
 s.data.seen.welcome,s.data.seen.invite=1,1;s.data.clock=10000
 if name=="Lin" then s.data.trust=points else s.data.contacts={[name]=points} end
 local w=world();s:sync(w);return s,w
end
-- Nobody writes to somebody they are standing next to. They say it, or it waits until the player is gone.
do
 local s,w=session("Julius",40);local said
 s.api.say=function(n,t) said=n..": "..t end
 R.mail(s,"Julius","brief.x","Go see about the docks.");s.data.clock=s.data.clock+500
 w.close={Julius=3};w.blockedTalk={Julius=true};assert(not R.post(s,w) and not said and #s.data.mail==1,"across the room: it waits")
 s.data.clock=s.data.clock+100;w.blockedTalk=nil;w.close={Julius=3};local n=#s.data.history
 assert(R.post(s,w) and said=="Julius: Go see about the docks." and s.data.history[n+1].channel=="in person" and s.data.history[n+1].read)
 R.mail(s,"Julius","ride.x","Good drive.");s.data.clock=s.data.clock+500;said=nil
 w.close={Julius=3};assert(R.post(s,w) and said=="Julius: Good drive.")
 R.mail(s,"Julius","ride.y","See you.");s.data.clock=s.data.clock+500
 s.data.clock=s.data.clock+100;w.close={Julius=4};assert(R.post(s,w) and s.data.history[#s.data.history].channel==nil)
end
-- The reminder is a text as well.
do
 local M=require("inner_reminders")
 local function late(close)
  local s,w=session("Julius",40);w.close=close
  s.data.jobs={barrio_stronghold={owner="Julius",kind="stronghold",age=6,stage=0}}
  local n=#s.data.history
  M.day(s,w,s.id,3,{barrio_stronghold={open=true,actionable=true}})
  return #s.data.history-n
 end
 assert(late(nil)==1 and late({Julius=20})==1,"he is right there")
end
-- Asking somebody who is mad: other words every time, theirs too.
do
 for _,name in ipairs(P.names) do for level,points in ipairs({5,40,90}) do
  local s,w=session(name,points);T.lose(s,name,"severe",{points=0})
  local mine,theirs,last={},{},nil
  for _=1,6 do
   local row=T.rows(s,w,name)[1];assert(row[1]~=last,"twice: "..row[1]);last=row[1];mine[row[1]]=true;theirs[row[2]()]=true
  end
  local a,b=0,0;for _ in pairs(mine) do a=a+1 end;for _ in pairs(theirs) do b=b+1 end
  assert(a>=5 and b>=5,name.." "..a.." "..b)
 end end
 local all={}
 for _,mine in pairs(T.asks) do for level,list in ipairs(mine) do assert(#list>=6);for _,t in ipairs(list) do local _,c=t:gsub("%S+","");assert(c<=({3,6,14,99})[level] and #t<=70 and not all[t],t);if #t>15 then all[t]=true end end end end
end
-- "What else?" ends. Whoever is asked has had enough, and then it is one or the other.
do
 local old=package.loaded.waypoint;package.loaded.waypoint={routeBusy=function() return false end}
 for _,name in ipairs({"Julius","Lin","Gat","Dex","Troy"}) do
  local s,w=session(name,80);local field={world={spot=function() return {100,1,50} end,stat=function() return 0 end,running=function() end}}
  local lv=s:level(name)
  local function rows() local l={};Routes.rows(field,s,w,name,l);return l end
  local function find(key) for _,r in ipairs(rows()) do if r.choice==key or r[1]==Playa.say(key,lv) then return r end end end
  find("work_ask")[2]()
  local n,text=0,nil
  local seen={}
  while find("work_else") do local label=find("work_else")[1];assert(not seen[label]);seen[label]=true;n=n+1;assert(n<=5,"no end to it");text=find("work_else")[2]() end
  assert(n==4 and has(L.enough[name],text),name.." "..n.." "..tostring(text))
  assert(field.lead and find("work_yes") and find("work_drop"),"the last one still stands")
  find("work_drop")[2]();assert(s.data.history[#s.data.history].id=="lead.wasted");assert(not find("work_ask"),"and not again straight away")
  s.data.clock=s.data.clock+Routes.enough+1;assert(find("work_ask"))
  assert(#L.enough[name]>=6);for _,t in ipairs(L.enough[name]) do assert(#t<=100 and t:find("[%.%?!]$") and not t:find("[^\32-\126]"),t) end
 end
 package.loaded.waypoint=old
end
-- Sharp is alive until "No Time to Mourn" is over. Until then nobody speaks of him as dead.
do
 local w=world();local t="Sharp bought himself a jury before he died. They're at Tidal Spring. Dismiss 'em."
 assert(not Facts.fits(w,"Julius",t));w.wr07="complete";assert(Facts.fits(w,"Julius",t))
 w=world();assert(not Facts.fits(w,"Dex","Price is gone. I thought I'd feel different."));w.wr08="complete";assert(not Facts.fits(w,"Dex","Price is gone."));w.wr09="complete";assert(Facts.fits(w,"Dex","Price is gone. I thought I'd feel different."))
end
-- Lin is not at the mansion a minute after she got out of the player's car, and a second call finds her where the first one did.
do
 local Shift=require("inner_lin_calls")
 local s,w=session("Lin",80);s.api.random=function() return 0 end;w.open={wr05={actionable=true}}
 s.data.linOut=s.data.clock-60;assert(not Shift.answer(s,w));s.data.linOut=s.data.clock-Shift.after-1
 local a,over=Shift.answer(s,w);assert(over and has(Shift.hush.wr05,a))
 s.data.clock=s.data.clock+26;local b,again=Shift.answer(s,w);assert(again and has(Shift.hush.wr05,b) and b~=a,"still up there")
 s.data.clock=s.data.clock+Shift.stays+1;assert(not Shift.answer(s,w),"then she can talk")
end
-- They keep talking on the way home, and the screen shows it.
do
 local s,w=session("Dex",40);s.rider,s.owned,s.phase="Dex","x","dropoff";s.token=1;s.score,s.elapsed,s.wait,s.ending,s.lines=60,150,0,"time",{event={}}
 local n,first=0,nil
 for i=1,600 do
  s.wait=s.wait+.1;s.elapsed=150
  if s.rideLine then s.lineUntil=s.lineUntil-.1;if s.lineUntil<=s.elapsed then s.rideLine=nil end end
  local had=s.rideLine;R.homeward(s,w,.1);if s.rideLine and s.rideLine~=had then n=n+1;first=first or i/10 end
 end
 assert(first and first<=8 and n>=4,"first after "..tostring(first).." s, "..n.." in a minute")
 local f=io.open("SRTweakMenu/inner_field.lua","rb"):read("a");assert(f:find('s.phase=="driving" or s.phase=="dropoff"',1,true))
end
-- Aisha carries no gun and goes for nobody. Out of the car, she and Lin walk like women in town do.
do
 local Crew,B=require("inner_crew"),require("inner_body")
 assert(Crew.calmOnes.Aisha and not Crew.calmOnes.Gat and Crew.women.Lin and Crew.women.Aisha and not Crew.women.Dex)
 local keep,mem,calls=wml,{},{}
 wml={read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v end,read_f32=function() return 0 end,write_f32=function() end,read_u8=function(a) return mem[a] or 0 end,write_u8=function(a,v) mem[a]=v end}
 package.loaded.inner_body=nil;B=require("inner_body")
 local G={P={EQUIPPED=8},ANIM_OWNER=12,OWNER_SET=4,NPC_EQUIP=0x82446280,pointer_ok=function(v) return v and v>=1000 end,call=function(_,a) calls[#calls+1]=a end}
 local b=B.new(G,{style_entry=function(_,n) assert(n=="PFL1");return 7000 end},{step=function() end,run=function(_,_,fn) return fn() end})
 mem[5012]=6000;assert(b:stroll(1,5000) and mem[6004]==7000)
 b:strip(1,5000);assert(#calls==0,"nothing in her hands");mem[5008]=9000;b:strip(1,5000);assert(calls[1]==0x82446280 and calls[2]==0x82445FD8)
 wml=keep;package.loaded.inner_body=nil
end
-- A place to stand without a direction: they keep the one they have.
do
 local B=require("inner_body");local mem={}
 local keep=wml;wml={read_u32=function() return 0 end,write_u32=function() end,read_f32=function(a) return a==1064 and 1 or 0 end,write_f32=function(a,v) assert(v==v);mem[a]=v end,read_u8=function() return 0 end}
 local b=B.new({floats=function() return 0 end,call=function() end,HUMAN_PLACE=1},{},{step=function() end,run=function(_,_,fn) return fn() end})
 assert(b:put(1,1000,1,2,3,nil)==true);wml=keep
end
