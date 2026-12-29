-- Whose offer it is and how it was made (2.6.180): nobody answers for somebody else, what was asked on the phone is
-- answered on the phone, and no menu talks where a person should.
package.path="SRTweakMenu/?.lua;"..package.path
local f=assert(io.open("tools/test_inner_rides.lua","rb"))
local text=f:read("a");f:close()
local head=text:sub(1,assert(text:find("-- What they write a little while after",1,true))-1)
local Core,P,Ride,Words,names,session,has=assert(load(head.."\nreturn Core,P,Ride,Words,names,session,has"))()
local Contacts,Status,Playa=require("inner_contacts"),require("inner_status"),require("inner_playa")
local Field=require("inner_field")
local function field(s)
 local F={words=s.words,choices=Field.choices,rides=Field.rides,extras=Field.extras,tags={icons={}},w=nil}
 return F
end
local function labels(page) local t={} for _,r in ipairs(page.rows) do t[#t+1]=r.label end return table.concat(t," | ") end
local function row(page,label) for _,r in ipairs(page.rows) do if r.label==label then return r end end error("no row "..label.." in "..labels(page)) end
local function yes() return true end
local gamey={"party","usual place","at the church right now","Expired","Busy Right Now","Give it a while$","can't come right now","Call It Off","Called off","No room"}
local function clean(t) for _,g in ipairs(gamey) do assert(not tostring(t):find(g),tostring(t)) end end

-- Julius wrote, and Lin stands in front of the player. (Clip 2: "On my way", and Julius came.)
do
 local s,w=session("Lin",40);s.data.contacts={Julius=40}
 for _,n in ipairs({"Lin","Julius"}) do w.guests[n]="g"..n end;w.guests.Julius=nil
 s:contact(w,false,"Julius");assert(s.phase=="ride_offer" and s.rider=="Julius" and not s.face)
 local f=field(s)
 local page=Contacts.page(s,w,yes,"Lin",true,f)
 assert(not labels(page):find("On my way",1,true) and not labels(page):find("Don't leave without",1,true),labels(page))
 assert(s.phase=="idle" and labels(page):find(Ride.ask(s,"Lin"),1,true),"her own page: "..labels(page))
 -- Asked her along and she said yes: "Come on", not "On my way".
 row(page,Ride.ask(s,"Lin")).run()
 assert(s.phase=="ride_offer" and s.rider=="Lin" and s.face)
 assert(labels(page):find(Playa.say("accept_here",s:level("Lin")),1,true) and not labels(page):find("On my way",1,true),labels(page))
 -- Left without an answer: nothing of it is left on the phone, and Julius' message can still be answered.
 page.back()
 assert(s.phase=="ride_offer" and s.rider=="Julius" and not s.face,"his offer is back: "..s.phase)
 local phone=Contacts.page(s,w,yes,nil,true,f)
 assert(labels(phone):find(Playa.say("accept",s:level("Julius")),1,true),labels(phone))
 -- Then it is him who stands there: face to face it starts anew.
 w.guests.Julius="gJulius"
 page=Contacts.page(s,w,yes,"Julius",true,f)
 assert(s.phase=="idle" and not labels(page):find("On my way",1,true),labels(page))
 page.back();assert(s.phase=="idle" and not s.shelf,"and that is that")
end
-- Off with her while his message waits: his is let go, not answered.
do
 local s,w=session("Lin",40);s.data.contacts={Julius=40};w.guests.Lin="gLin"
 s:contact(w,false,"Julius")
 local f=field(s);local page=Contacts.page(s,w,yes,"Lin",true,f)
 row(page,Ride.ask(s,"Lin")).run();row(page,Playa.say("accept_here",s:level("Lin"))).run()
 assert(s.phase=="pickup" and s.rider=="Lin");page.back();assert(s.phase=="pickup" and s.rider=="Lin" and not s.shelf)
 -- Now somebody else at the church has no say in it.
 w.guests.Gat="gGat"
 local gat=Contacts.page(s,w,yes,"Gat",true,f)
 assert(#gat.rows==1,labels(gat));clean(gat.rows[1].label)
 local said=gat.rows[1].run();clean(said);assert(has(Status.lines.Gat.busy,said),tostring(said));assert(s.phase=="pickup" and gat.close_after)
end
-- Lin's own first text and somebody asking how it went wait the same way.
do
 local s,w=session("Lin",0);s.data.contacts={Dex=40};w.guests.Gat="gGat"
 s:begin("opening");s:record("invite");local token=s.token
 local f=field(s);local page=Contacts.page(s,w,yes,"Gat",true,f)
 assert(s.phase=="idle" and #page.rows>0);page.back();assert(s.phase=="opening")
 s:stop("x");s:begin("checkin","a1");s.checkin="Dex"
 page=Contacts.page(s,w,yes,"Gat",true,f);assert(s.phase=="idle");page.back();assert(s.phase=="checkin" and s.checkin=="Dex" and s.attempt=="a1")
 -- A game that moves on in between lets go of it.
 page=Contacts.page(s,w,yes,"Gat",true,f);s:stop("world unavailable");s.shelf=nil;page.back();assert(s.phase=="idle")
end

-- Why not: said by them, in their words, and it depends on what is left to do.
do
 local function call(s,w,name) for _,c in ipairs(Field.extras({routes=nil,rides=Field.rides},s,w,name)) do if c[1]=="Call "..name then return c[2]() end end end
 for _,name in ipairs(names) do
  for _,points in ipairs({0,80}) do
   local t=points>0 and 2 or 1
   local function asks(set,kind,job)
    local s,w=session(name,points);set(s,w)
    local n=#s.data.history
    local text=job and require("inner_jobs").offer(s,w,name) or Ride.offer(s,w,name)
    clean(text);assert(has(Status.lines[name][kind][t],text) or kind~="full" and kind~="away" and #text>5,name.." "..kind.." "..tostring(text))
    assert(s.phase=="idle" and #s.data.history==n+2 and s.data.history[n+1].who=="Playa" and s.data.history[n+2].text==text,"asked and answered")
    return text
   end
   asks(function(_,w) w.absent[name]=false end,"away")
   asks(function(_,w) w.partySpace=false end,"full")
   local got={}
   for i,left in ipairs({{missions=3,hoods=4},{missions=0,hoods=4},{missions=0,hoods=0}}) do
    local kind=({"work","hoods","rest"})[i]
    local s,w=session(name,points);w.left=left;assert(Status.left(w)==kind)
    local seen,n=false,0
    s.api.random=function() n=n+1;return n%3==0 and .9 or .1 end
    for _=1,8 do
     s.data.rideNext={[name]=(s.data.clock or 0)+500}
     local text=Ride.offer(s,w,name);clean(text);assert(s.phase=="idle")
     for k in pairs({work=1,hoods=1,rest=1}) do if has(Status.lines[name][k][t],text) then assert(k==kind or k=="rest",k.." for "..kind);seen=seen or k==kind end end
    end
    assert(seen,name.." "..kind)
   end
  end
  -- On the phone: they are at the church, just back, or have no seat.
  local s,w=session(name,80);w.guests[name]="g";w.absent[name]=false
  local r=call(s,w,name);clean(r or "");assert(s:level(name)<3 or has(Status.lines[name].here[2],s.data.history[#s.data.history].text),name.." "..tostring(r).." "..s.phase.." "..tostring(s:level(name)).." "..tostring(s.data.history[#s.data.history].text))
  s,w=session(name,80);s.data.callNext={[name]=99999};clean(call(s,w,name) or "")
  s,w=session(name,80);w.partySpace=false;clean(call(s,w,name) or "")
 end
end
-- Calling it off is something the player says, and they answer.
do
 for _,name in ipairs(names) do
  local s,w=session(name,40);Ride.offer(s,w,name)
  local list=Ride.choices(s,w);for _,c in ipairs(list) do if c[1]==Playa.say("accept",s:level(name)) then c[2]() end end
  assert(s.phase=="pickup")
  local rows=Field.choices({w=w},s,w);assert(#rows==1);clean(rows[1][1])
  local n=#s.data.history;clean(rows[1][2]());assert(s.phase=="idle")
  assert(#s.data.history==n+2 and s.data.history[n+1].text==rows[1][1] and s.data.history[n+2].who==name,"said and answered")
 end
end
-- The words themselves.
do
 local seen={}
 for _,name in ipairs(names) do
  for _,kind in ipairs({"here","away","full","work","hoods","rest","letout","scrap","busy"}) do
   for t=1,2 do
    local l=Status.lines[name][kind][t];assert(#l>=3,name.." "..kind)
    for _,x in ipairs(l) do assert(#x<=100 and not x:find("[\128-\255]") and not seen[x],x);seen[x]=true end
   end
  end
 end
end
-- What is left to do comes from the game's own list of jobs.
do
 local World=require("inner_world")
 local done={tss02=true,vk01=true}
 local W=setmetatable({index={}},{__index=World})
 for id in pairs(World.jobs) do W.index[id]=1 end;for _,id in ipairs(World.strongholds) do W.index[id]=1 end
 W.done=function(_,id) return done[id]==true end
 local l=W:left();local n=0;for _ in pairs(World.jobs) do n=n+1 end
 assert(l.missions==n-2 and l.hoods==#World.strongholds)
 for id in pairs(World.jobs) do done[id]=true end;for _,id in ipairs(World.strongholds) do done[id]=true end
 l=W:left();assert(l.missions==0 and l.hoods==0)
end
print("ok  offers: the right person, the right way to answer, and nobody sounds like a menu")
