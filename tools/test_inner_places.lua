-- Places besides the church: where they are fetched and let out, the nearest hospital, what they say
-- about a ride and after a call, and the church that is filled again once.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
wml=setmetatable({read_u32=function(a) return mem[a] or 0 end,read_f32=function(a) return fl[a] or 0 end,
 log=function() end,hook=function() return true end,setting=function(_,v) return v end},{__index=function() return function() end end})
local P,Facts=require("inner_progress"),require("inner_facts")
-- --------------------------------------------------------------- the lines
local seen,count={},0
local function line(where,t)
 count=count+1
 assert(type(t)=="string" and #t>1 and #t<=100,where.." "..#t..": "..t)
 assert(not t:find("[^\32-\126]") and not t:find("  ") and t:find("[%.%?!]$"),where..": "..t)
 assert(not seen[t:lower()],"twice: "..t);seen[t:lower()]=true
end
local Spots,Calls,Road=require("inner_spots"),require("inner_calls"),require("inner_ride_words")
for _,name in ipairs(P.names) do
 local list=assert(Spots.list[name],name)
 local count={come=0,drop=0}
 for _,v in ipairs(list) do
  assert((v.nav:find("^shops_sr_city_%$") or name=="Lin") and #v.where<=40)
  for _,k in ipairs({"come","drop"}) do if v[k] then
   count[k]=count[k]+1;assert(#v[k]==2);for _,t in ipairs(v[k]) do line(name.." "..k,t) end
   for l=1,4 do assert(Spots.words(v,k,l)[1]==v[k][l<3 and 1 or 2]) end
  end end
 end
 assert(count.come>=2 and count.drop==(name=="Lin" and 3 or 2),name)
 local c=Calls[name]
 -- Nobody comes before level three, so nobody has words for it.
 assert(not c.coming[1] and not c.coming[2])
 for l=3,4 do assert(#c.coming[l]==4);for _,t in ipairs(c.coming[l]) do line(name.." coming",t);assert(not t:lower():find("in the city"),t) end end
 for _,k in ipairs({"joined","missed"}) do
  if name~="Lin" then for l=1,4 do assert(#c[k][l]==4,name..k..l);for _,t in ipairs(c[k][l]) do line(name.." "..k,t) end end end
 end
 for k,n in pairs({ped=3,out=2,inn=2,full=2,home=2,fine=2,meh=2}) do
  for t=1,2 do assert(#Road[name][k][t]==n,name.." "..k);for _,x in ipairs(Road[name][k][t]) do line(name.." "..k,x) end end
 end
end
-- In every state of the story somebody still has something to say about it.
for _,vk02 in ipairs({"unstarted","complete"}) do for _,vk04a in ipairs({"unstarted","complete"}) do
 local w={vk02=vk02,vk04a=vk04a,wr06="unstarted",wr07="unstarted",wr08="unstarted",known={}}
 for name,c in pairs(Calls) do for _,k in ipairs({"coming","joined","missed"}) do for l,pair in pairs(c[k] or {}) do
  if name~="Gat" or P.gatFree(w) then assert(#Facts.only(w,name,pair)>0,name.." "..k.." "..l) end
 end end end
end end
-- -------------------------------------------------------------- which place
do
 local near,far={name="near",at={10,0,0}},{name="far",at={900,0,0}}
 local known={Gat={far,near}}
 local function dice(...) local l,i={...},0;return function() i=i+1;return l[i] end end
 assert(not Spots.pick(known,"Gat",{0,0,0},.45,dice(.45)),"mostly the church")
 assert(not Spots.pick(known,"Dex",{0,0,0},.45,dice(0)) and not Spots.pick(nil,"Gat",{0,0,0},.45,dice(0)))
 assert(Spots.pick(known,"Gat",{0,0,0},.45,dice(0,.1))==near,"the one around the corner")
 assert(Spots.pick(known,"Gat",{0,0,0},.45,dice(0,.9,0))==far and Spots.pick(known,"Gat",{0,0,0},.45,dice(0,.9,.99))==near)
 assert(Spots.pick(known,"Gat",nil,.45,dice(0,.99))==near,"without a position any of them")
 -- Some places are only for being fetched, some only for being let out, and some only while the story allows it.
 near.come,far.drop={"a","b"},{"a","b"}
 for r=0,9 do
  assert(Spots.pick(known,"Gat",{0,0,0},.45,dice(0,.9,r/10),"come")==near)
  assert(Spots.pick(known,"Gat",nil,.45,dice(0,r/10),"drop")==far)
 end
 far.when=function(w) return w.open end
 assert(not Spots.pick(known,"Gat",nil,.45,dice(0,0),"drop",{}) and Spots.pick(known,"Gat",nil,.45,dice(0,0),"drop",{open=true})==far)
end
-- Lin is let out at the Dome or at one of three other places: the church, Rim Jobs by the Dome, and in front of
-- Price's mansion, there only once she goes in and out of it and nobody knows about her.
do
 local where={}
 for _,v in ipairs(Spots.list.Lin) do if v.drop then where[v.where]=v end end
 assert(where["the church"] and where["Rim Jobs by the Ultor Dome"] and where["the entrance to Price's mansion"])
 local gate=where["the entrance to Price's mansion"]
 assert(gate.nav=="wrsuburb_$t_sh_price_start" and not gate.come,"she is never fetched from there")
 assert(not gate.when({past={}}) and not gate.when({}) and gate.when({past={wr03=true}}) and not gate.when({past={wr03=true,wr05=true}}))
 assert(require("inner_screen").keyword(gate.where)=="Price's mansion")
 -- Each of the four about as often.
 local known={Lin={}};for i,v in ipairs(Spots.list.Lin) do known.Lin[i]=v end
 local seen,seed={},7
 local function roll() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end
 for _=1,4000 do local v=Spots.pick(known,"Lin",nil,Spots.dropChance("Lin"),roll,"drop",{past={wr03=true}});local k=v and v.where or "home";seen[k]=(seen[k] or 0)+1 end
 for _,k in ipairs({"home","the church","Rim Jobs by the Ultor Dome","the entrance to Price's mansion"}) do assert(seen[k]>800 and seen[k]<1200,k.." "..tostring(seen[k])) end
 assert(Spots.dropChance("Gat")==Spots.drops)
end
-- ------------------------------------------------------ the nearest hospital
do
 local H=require("inner_hospital")
 local G={pointer_ok=function(p) return p>0x1000 end,vec=function(a) return fl[a] or 0,fl[a+4] or 0,fl[a+8] or 0 end}
 local LIST,COUNT=0x83E36280,0x8370F8E4
 assert(not H.nearest(G,{0,0,0}),"no list, no hospital")
 local function entry(i,flags,x,y,z) local p=0x5000+i*64;mem[LIST+i*40+4]=flags;mem[LIST+i*40+8]=p;fl[p+4],fl[p+8],fl[p+12]=x,y,z end
 entry(0,0x80000000,500,1,0);entry(1,0x40000000,5,1,0);entry(2,0x80000000,60,2,30);entry(3,0x80000000,0,0,0);entry(4,0x80000000,1e9,0,0)
 mem[COUNT]=5
 local at=H.nearest(G,{0,0,0});assert(at[1]==60 and at[2]==2 and at[3]==30,"a police station, an empty and a broken entry do not count")
 assert(H.nearest(G,{490,0,0})[1]==500)
 mem[LIST+2*40+8]=0;assert(H.nearest(G,{0,0,0})[1]==500,"no point, no hospital")
 mem[COUNT]=5000;assert(not H.nearest(G,{0,0,0}),"that is no list")
end
-- ------------------------------------------- after a favor that went wrong
do
 local wake=require("inner_field").wake
 local ME,front=0x910000,{at={1,2,3}}
 local got,started={},0
 local self={failed={left=30,ask=true},routes={Gat=front},G={player=function() return ME end},
  F={set_notoriety_all=function(_,q,n) got.stars={q,n} end,teleport_to=function(_,q,x,y,z) got.at={q,x,y,z} end},
  screen={start=function(_,_,o) started=started+1;got.run=o.run;return true end}}
 wake(self,nil,ME,.1,false);assert(started==0 and self.failed,"not while something else has the player")
 wake(self,nil,ME,.1,true);assert(started==1 and not got.at,"nobody is moved before it is black")
 fl[ME+1912]=0;got.run(nil);assert(not got.at,"a dead player wakes up where the game says")
 fl[ME+1912]=80;got.run(nil);assert(got.at[2]==1 and got.at[4]==3 and got.stars[2]==0,"back at the church and nobody after them")
 wake(self,nil,ME,.1,true);assert(started==1,"once")
 wake(self,nil,ME,40,true);assert(not self.failed)
end
-- --------------------------------------------- the church is filled again once
do
 local Hall,Rooms=require("inner_hall"),require("inner_rooms")
 local OBJECTS,ME=0x100000,0x900000
 local gone={}
 local G={OBJECTS=OBJECTS,P={VEHICLE=2496},pointer_ok=function(p) return p>0 end,player=function() return ME end,
  vec=function(a) return fl[a] or 0,fl[a+4] or 0,fl[a+8] or 0 end}
 local C=Rooms.church
 local n=0
 local function person(at,o)
  o=o or {};n=n+1
  local q=ME+n*0x10000
  mem[OBJECTS+12+n*16]=q;mem[q+68]=n;mem[q+72]=o.kind or 1;mem[q+232]=o.team or 1;mem[q+2496]=o.car or 0xFFFFFFFF;mem[q+4128]=o.leader or 0
  fl[q+20],fl[q+24],fl[q+28]=at[1],at[2],at[3]
  return n
 end
 mem[OBJECTS+12]=ME;mem[ME+68]=77;mem[ME+232]=1
 local a,b=person(C),person({C[1]+3,C[2],C[3]})
 local stays={homie=person(C,{leader=77}),ours=person(C),driver=person(C,{car=5}),king=person(C,{team=4}),thing=person(C,{kind=5}),
  street=person({C[1]+400,C[2],C[3]}),roof=person({C[1],C[2]+40,C[3]})}
 local F={our_people={[stays.ours]=true},people={most=8,models=function() return 0 end,alive=function(h) return not gone[h] end,destroy=function(_,h) gone[h]=true end}}
 local started,logs=0,{}
 local screen={on=nil};function screen:start(_,o) if self.busy then return false end;started=started+1;self.on={};self.o=o;return true end
 local hall=setmetatable({G=G,field={F=F,screen=screen},crew={list={}},log=function(t) logs[#logs+1]=t end},{__index=Hall})
 local invited=0;hall.invite=function(self,_,_,_,_,again) assert(again and not self.group);invited=invited+1;self.group={list={{name="Gat"}}} end
 hall.group={list={{name="Dex"},{name="Troy"}}};hall.wasOff=true
 local s={data={storySeed=5},id="x"}
 screen.busy=true;hall:refresh(nil,ME,s,{},1,2);assert(invited==0 and not hall.used[5] and not hall.wasOff,"no black screen, not used up")
 screen.busy=nil;hall.wasOff=true
 hall:refresh(nil,ME,s,{},1,2)
 assert(started==1 and invited==1 and screen.on.church and hall.recent.Dex and hall.recent.Troy,"others are asked first")
 assert(not gone[a],"nobody vanishes before it is black")
 screen.o.run(nil)
 assert(gone[a] and gone[b]);for k,h in pairs(stays) do assert(not gone[h],k.." stays") end
 assert(logs[#logs]:find("2 Saints sent home"))
 hall:refresh(nil,ME,s,{},1,2);assert(started==1 and invited==1,"once for a save")
 hall:refresh(nil,ME,{data={storySeed=6},id="y"},{},1,2);assert(started==2,"another save has its own")
 mem[ME+232]=0xFFFFFFFF;gone={};assert(hall:clearSaints(nil,ME,C,30)==0,"no team, nobody goes")
end
print("inner places OK: "..count.." lines, meeting places, hospital, church filled again")
