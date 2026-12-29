-- Work the six know about (2.6.180): the map only ever leads to a start marker that stands there and is switched on.
package.path="SRTweakMenu/?.lua;"..package.path
local f=assert(io.open("tools/test_inner_rides.lua","rb"))
local text=f:read("a");f:close()
local head=text:sub(1,assert(text:find("-- What they write a little while after",1,true))-1)
local Core,P,Ride,Words,names,session,has=assert(load(head.."\nreturn Core,P,Ride,Words,names,session,has"))()
local L,R,World,Playa=require("inner_leads"),require("inner_routes"),require("inner_world"),require("inner_playa")
-- The marker object in the game's memory.
do
 local mem,fl={},{}
 local api={read_u8=function(a) return mem[a] or 0 end,read_u16=function(a) return mem[a] or 0 end,read_u32=function(a) return mem[a] or 0 end,read_f32=function(a) return fl[a] or 0 end}
 local W=World.new(api,function(v) return v>=0x10000 and v<0xC0000000 end)
 local ids={"tss01","wr08","wr_racing01"};for i=4,20 do ids[i]="m"..i end
 mem[0x82B31084]=#ids
 for i,id in ipairs(ids) do local r=0x82B313A8+(i-1)*100;mem[r]=1000+i;for j=1,#id do mem[r+3+j]=id:byte(j) end;mem[0x82B31088+(i-1)*8]=1000+i end
 local rec,word=0x82B313A8+200,0x82B31088+16
 assert(W:scan() and not W:spot("wr_racing01"),"locked")
 mem[word+4]=0x80;assert(not W:spot("wr_racing01"),"no marker made")
 local h,obj=0x50007,0x4000000
 mem[rec+52]=h;mem[0x830866C8+12+7*16]=obj;mem[obj+68]=h;mem[obj+72]=7;fl[obj+20],fl[obj+24],fl[obj+28]=898.5,-3.5,-602.25
 local p=assert(W:spot("wr_racing01"));assert(p[1]==898.5 and p[2]==-3.5 and p[3]==-602.25)
 mem[obj+284]=0x10;assert(not W:spot("wr_racing01"),"hidden while something is played");mem[obj+284]=0x0F
 mem[word+4]=0xC0;assert(W:spot("wr_racing01"),"finished ones can be played again")
 mem[obj+68]=h+0x10000;assert(not W:spot("wr_racing01"),"another object by now");mem[obj+68]=h
 mem[obj+72]=1;assert(not W:spot("wr_racing01"));mem[obj+72]=7
 fl[obj+20]=0/0;assert(not W:spot("wr_racing01"));fl[obj+20]=898.5
 assert(W:running()==nil);mem[0x82B3106C]=rec;assert(W:running()=="wr_racing01");mem[0x82B3106C]=rec+1;assert(W:running()==nil)
end
-- The words: everybody has something for every kind on their streets, and nothing sounds like a menu.
do
 local seen,places={},{}
 for _,r in ipairs(L.list) do assert(#r==3 and L.stat[r[2]],r[1]);places[#places+1]=r[3] end
 for name,all in pairs(L.words) do
  for _,r in ipairs(L.list) do if L.knows(name,r[1]) then
   assert(all[r[2]] and #all[r[2]]>=2,name.." "..r[2])
   local m=assert(L.more[name][r[2]],name.." can say more about "..r[2]);assert(#m<=100 and m:find("[%.%?!]$") and not m:find("[^\32-\126]") and not m:find("Boss"),m)
  end end
  for _,m in pairs(L.more[name]) do assert(not seen[m],m);seen[m]=true end
  local function look(x) assert(not seen[x] and not x:find("[\128-\255]"),x);seen[x]=true
   for _,at in ipairs(places) do local y=x:gsub("%%s",at);assert(#y<=112 and not y:find("%%"),y) end end
  for key,list in pairs(all) do for _,x in ipairs(list) do if type(x)=="table" then for _,y in ipairs(x) do look(y) end else
   look(x);assert((L.stat[key]~=nil)==(x:find("%s",1,true)~=nil),x) end end end
 end
end
local old=package.loaded.waypoint
local busy=false
package.loaded.waypoint={routeBusy=function() return busy end}
for _,name in ipairs({"Julius","Lin","Gat","Dex","Troy"}) do for _,points in ipairs({0,80}) do
 local s,w=session(name,points)
 local spots,stats,running={},{},nil
 for _,r in ipairs(L.list) do spots[r[1]]={100,1,50} end
 local field={world={spot=function(_,id) return spots[id] end,stat=function(_,id) return stats[id] or 0 end,running=function() return running end}}
 local lv=s:level(name)
 local function rows() local l={};R.rows(field,s,w,name,l);return l end
 local function press(key) for _,r in ipairs(rows()) do if r[1]==Playa.say(key,lv,name) then return r[2]() end end error(name.." has no "..key) end
 -- Asked: they name one of theirs that is really there. Never the same one twice in a row.
 assert(#rows()==1);local n=#s.data.history
 local text=press("work_ask");assert(#s.data.history==n+2 and s.data.history[n+1].who=="Playa" and s.data.history[n+2].text==text)
 local was=field.lead.id;assert(L.knows(name,was) and not text:find("%%"))
 -- (they stop after a few, tools/test_inner_feedback181.lua)
 for _=1,25 do field.lead.n=0;press("work_else");assert(field.lead.id~=was and L.knows(name,field.lead.id));was=field.lead.id end
 -- Yes, what is it exactly, something else, no. The question about it only once.
 assert(#rows()==4 and R.pending(field,s,w,name));local m=press("job_more");assert(m:len()>10 and #rows()==3);field.lead.more=nil
 -- The marker went away in the meantime: nobody is sent there.
 spots[was]=nil;assert(rows()[1][1]==Playa.say("work_ask",lv));spots[was]={100,1,50};field.lead=nil
 press("work_ask");local id=field.lead.id
 -- Face to face it is no text.
 do local l={};R.rows(field,s,w,name,l,true);l[2][2]();assert(s.data.history[#s.data.history].channel=="in person" and s.data.history[#s.data.history-1].channel=="in person") end
 local kind;for _,r in ipairs(L.list) do if r[1]==id then kind=r[2] end end
 assert(has(L.words[name].go,press("work_yes")) and field.tipRoute.id==id and #rows()==1)
 local function step(x,y,idle,free) return R.tick(field,s,w,{x,y,50},.1,idle~=false,free~=false) end
 assert(step(0,1)=="@"..id and field.bare[1]==100)
 assert(step(100,15),"on the bridge above it")
 busy=true;assert(step(0,1),"the old one is still there");for _=1,40 do step(0,1) end;assert(not field.tipRoute,"the player's own route wins");busy=false
 press("work_ask");id=field.lead.id;press("work_yes");step(0,1)
 -- The marker is switched off or moves: the route follows it, or ends.
 spots[id]={300,1,50};assert(step(0,1) and field.bare[1]==300);local keep=spots[id];spots[id]=nil;assert(not step(0,1) and not field.tipRoute);spots[id]=keep
 -- Off again.
 press("work_ask");id=field.lead.id;press("work_yes");press("work_drop");assert(not field.tipRoute and not s.data.lead and rows()[1][1]==Playa.say("work_ask",lv))
 -- There, played and won: they hear of it once, and it pays once per place.
 press("work_ask");id=field.lead.id;for _,r in ipairs(L.list) do if r[1]==id then kind=r[2] end end;press("work_yes")
 step(300,1);assert(not field.tipRoute)
 local before=P.pointsFor(s,name)
 stats[L.stat[kind]]=1;step(0,1);assert(s.data.lead,"another one of that kind does not count")
 running=id;step(0,1,false);stats[L.stat[kind]]=3;step(0,1,false);assert(s.data.lead);running=nil;step(0,1)
 assert(not s.data.lead and s.data.acts[name][id]==2 and P.pointsFor(s,name)==before+require("inner_trust").gain(name,before,R.points))
 local mail=s.data.mail;assert(#mail==1 and mail[1].who==name)
 s.data.mail=nil;field.lead={owner=s,name=name,id=id};press("work_yes");running=id;step(0,1,false);stats[L.stat[kind]]=4;running=nil;step(0,1)
 assert(P.pointsFor(s,name)==before+require("inner_trust").gain(name,before,R.points) and s.data.acts[name][id]==3,"paid once")
 -- Nothing there at all: nothing to ask.
 for k in pairs(spots) do spots[k]=nil end;field.lead=nil;assert(#rows()==0)
end end
do local s,w=session("Aisha",80);local l={};R.rows({world={spot=function() return {1,1,1} end}},s,w,"Aisha",l);assert(#l==0,"Aisha stays out of it") end
package.loaded.waypoint=old
print("ok  leads: only to markers that are there, by who knows the streets, and they hear how it went")
