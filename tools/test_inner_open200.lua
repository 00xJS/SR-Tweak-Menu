-- 2.6.200: the version everywhere, no name given twice, a church without a floor, three of them talking, the weapon in
-- the Bullet Time copies.
package.path="SRTweakMenu/?.lua;"..package.path
local function text(path) local f=assert(io.open(path,"rb"));local t=f:read("a");f:close();return (t:gsub("\r\n","\n")) end
local files=_G.all_files or {}
do
 local v=assert(text("SRTweakMenu/mod.ini"):match("version = (%S+)"))
 assert(text("SRTweakMenu/inner_probe.lua"):match('version="([^"]+)"')==v,"inner_probe.lua has another version than mod.ini: the guard never starts a clean sheet")
 assert(text("SRTweakMenu/CHANGELOG-itsMJQ.md"):find("# "..v,1,true)==1,"the changelog starts with this version")
end
-- A name given twice in one module throws the first one away without a word.
for _,n in ipairs({"task_field","tasks","shore","theft","theft_field","hall","visit","crew","field","job_field","outing_field","wish_field","body","words","leave","handoff","bridge","duo","talks","choice","menu"}) do
 local path="SRTweakMenu/inner_"..n..".lua"
 local f=io.open(path,"rb")
 if f then
  f:close()
  local seen={}
  local t="\n"..text(path)
  for name in t:gmatch("\nfunction ([%w_]+[.:][%w_]+)") do name=name:gsub(":",".");assert(not seen[name],path..": "..name.." twice");seen[name]=true end
  for name in t:gmatch("\n([%u][%w_]*%.[%w_]+)=") do assert(not seen[name],path..": "..name.." twice");seen[name]=true end
 end
end

local mem,fl={},{}
local u8={}
wml={read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v&0xFFFFFFFF end,read_u8=function(a) return u8[a] or 0 end,write_u8=function(a,v) u8[a]=v end,
 read_f32=function(a) return fl[a] or 0 end,write_f32=function(a,v) fl[a]=v end,read_u16=function() return 0 end,write_u16=function() end,log=function() end}

-- The floor of the church comes late: he is held for as long as it takes, and stands there afterwards.
do
 local Hall=require("inner_hall")
 local O=9000
 local y=-2.05
 local there=false
 local puts,logs=0,{}
 local G={P={NOTORIETY=100,HEALTH=1,HEALTH_MAX=2},vec=function() return -756.88,y,94.43 end}
 local crew={list={{id="a",name="Gat",phase="placed",kind="guest"}},known=true}
 function crew:get(id) for _,a in ipairs(self.list) do if a.id==id then return a end end end
 function crew:object() return O end
 function crew:remove(_,id,why) table.remove(self.list,1);logs[#logs+1]=why end
 function crew:release() end
 local body={floor=function() return there and -2.05 or nil end,hit=function() end,yaw=function() return 0 end,armed=function() return false end,put=function(_,_,_,_,to) puts=puts+1;y=to;return true end}
 local hall=Hall.new({G=G,crew=crew,log=function(t) logs[#logs+1]=t end,guard={allowed=function() return true end,tally=function() return "" end},body=body,world={minute=function() return 600 end}})
 hall.V.tick=function() end;hall.leave.tick=function() end;hall.saints=function() return {} end;hall.wait=1e9
 local row={name="Gat",id="a",at0={x=-756.88,y=-2.05,z=94.43,station="gunrug"},trusted=true}
 hall.group={slot=1,list={row}}
 local s={phase="idle",data={},task=nil}
 local w={known={Gat=true},single=true,free=true,replay=false,tss01="complete",vk02="complete",vk04a="unstarted",forced=false,past={},finished={},guests={}}
 local belongs=require("inner_progress").belongs;require("inner_progress").belongs=function() return true end
 local v=0
 local function run(seconds) for _=1,seconds*30 do
  if there and y<=-2.05 then y,v=-2.05,0 else v=v+9.8/30;y=y-v/30 end
  local was=puts;hall:tick("ctx",1000,s,w,{-718,-3.9,85},1/30,{free=true,idle=true});if puts>was then v=0 end
 end end
 run(120);assert(row.id=="a" and puts>100 and row.solid==false,"two minutes without a floor")
 there=true;run(3);assert(row.id=="a" and row.solid==true and math.abs(y+2.05)<.2,"and then he stands on it")
 local n=puts;run(60);assert(puts-n<3 and row.id=="a")
 -- Really through the floor later on: that still ends.
 there=false;row.solid,row.born,row.held=true,0,nil;run(40);assert(not row.id and logs[#logs]=="fell")
 require("inner_progress").belongs=belongs
end

-- Three of them.
do
 local Rows=require("inner_trio")
 local Words=require("inner_words")
 local P=require("inner_progress")
 local C=require("inner_circle")
 local first={}
 for _,r in ipairs(Rows) do
  local who={};for i=1,3 do assert(not who[r[i]]);who[r[i]]=true end
  local used={}
  assert(({warm=1,joke=1,friction=1,business=1})[r.mood])
  for j=4,#r do
   used[r[j][1]]=true
   local t=r[j][2]
   assert(#t<=90 and not t:find("Boss") and not t:find("%-%-") and not (r[r[j][1]]=="Gat" and t:find("Aisha")),t)
  end
  assert(used[1] and used[2] and used[3],"all three say something: "..r[4][2])
  local k=r[4][2]:sub(1,24);assert(not first[k],k);first[k]=true
 end
 for _,b in ipairs(require("inner_banter")) do assert(not first[b[3][2]:sub(1,24)],"the same first words as a talk for two: "..b[3][2]) end
 local s=C.new(1,1,{random=function() return .1 end})
 local w={known={},past={},finished={},absent={},vk02="complete",vk04a="unstarted",vk07="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",hour=14,tss01="complete",single=true,replay=false,free=true}
 for _,n in ipairs(P.names) do w.known[n]=true end
 for _,id in ipairs({"vk02","wr01"}) do w.past[id]=true end
 local W=Words.new();W:now(s,w)
 local got=assert(W:trio("Troy","Gat","Dex"))
 local names={"Troy","Gat","Dex"}
 local row;for _,r in ipairs(Rows) do if r[4][2]==got.lines[1][2] then row=r end end
 for j,l in ipairs(got.lines) do assert(names[l[1]]==row[row[j+3][1]],"the right one says it") end
 w.atStone={Gat=true};assert(not W:trio("Troy","Gat","Dex"),"not at the grave");w.atStone=nil
 W:said(got);local other=assert(W:trio("Dex","Troy","Gat"));assert(other.lines[1][2]~=got.lines[1][2])
 W:said(other);assert(not W:trio("Dex","Troy","Gat"),"not twice")
 assert(W:trio("Lin","Gat","Troy"));w.wr06="complete";assert(not W:trio("Lin","Gat","Troy"),"she is gone")
 -- And how it goes: a pair talks, the third one walks over, all three talk, and everybody goes back.
 local Rooms,V=require("inner_rooms"),require("inner_visit")
 local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
 local function scene(options)
  local E={}
  function E:pos(o) return o.x,o.y,o.z end
  function E:yaw(o) return o.yaw end
  function E:onFoot() return true end
  function E:down(o) return o.down==true end
  function E:walking(o) return o.goal~=nil end
  function E:angle(o,x,z) return wrap(math.atan(x-o.x,z-o.z)-o.yaw) end
  function E:turn(_,o,x,z,dt) local a=self:angle(o,x,z);o.yaw=o.yaw+math.max(-3*dt,math.min(3*dt,a));return math.abs(a)<=3*dt+.01 end
  function E:face(c,o,yaw,dt) return self:turn(c,o,o.x+4*math.sin(yaw),o.z+4*math.cos(yaw),dt) end
  function E:free(_,o) o.state=nil end
  function E:hold(_,o,st) o.state=st;return 1 end
  function E:keep() return false end
  function E:walk(_,o,x,y,z) if options.stuck and o.third then return false end;o.goal={x,y,z};return true end
  function E:halt(_,o) o.goal=nil end
  function E:act(_,o) o.left=2;return 1 end
  function E:acting(_,o) return (o.left or 0)>0 end
  function E:arm(_,o) o.gun=true;return true end
  function E:disarm(_,o) o.gun=nil end
  function E:armed(o) return o.gun end
  function E:put(_,o,x,y,z) return false end
  function E:floor(_,x,y) return y end
  function E:hit() end
  local seed=5
  local v=V.new(E,function() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end)
  V.joins=2
  local people={}
  local function join(name,x,z) local o={x=x,y=0,z=z,yaw=0};people[name]=o;return v:add(name,name,{x=x,y=0,z=z,yaw=0}),o end
  local a,b,c=join("Dex",0,0),join("Troy",1.2,0),join("Gat",6,4)
  people.Gat.third=true
  local used={}
  local words={level=function() return 3 end,greet=function() return "hi" end,again=function() return "hi" end,walkin=function() return "cut" end,alone=function() end,bye=function() end,
   banter=function(_,x,y) return {mood="warm",lines={{1,x},{2,y}}} end,said=function(_,r) used[#used+1]=r end,trio=function(_,x,y,z) return {mood="joke",three=true,lines={{1,"1"},{3,"3"},{2,"2"}}} end}
  local env={at={-4,0,-3},foot=true,open=false,words=words,unseen=function() return false end}
  local said={}
  local function run(t,each) for _=1,t*30 do
   for _,o in pairs(people) do
    if o.left then o.left=o.left-1/30 end
    if o.goal then local dx,dz=o.goal[1]-o.x,o.goal[3]-o.z;local d=math.sqrt(dx*dx+dz*dz);if d<.05 then o.goal=nil else o.x,o.z,o.yaw=o.x+dx/d*.05,o.z+dz/d*.05,math.atan(dx,dz) end end
   end
   v:tick("ctx",people,1/30,env)
   local q=v.saying;if q and q.kind=="banter" and said[#said]~=q.who..q.text then said[#said+1]=q.who..q.text end
   if each and each() then return end
  end end
  run(4)
  v:pair(a,b,Rooms.scene("Dex","Troy"))
  return v,a,b,c,people,run,said,used,env
 end
 local v,a,b,c,people,run,said,used=scene({})
 run(60,function() return not v.scene end)
 assert(table.concat(said,","):find("Dex1,Gat3,Troy2",1,true),table.concat(said,","))
 assert(#used==2 and used[2].three and not a.partner and not b.partner and not c.partner)
 run(40);assert(math.abs(people.Gat.x-6)<1 and math.abs(people.Gat.z-4)<1,"and Gat goes back to his place")
 -- He cannot get there: the two of them are not kept.
 v,a,b,c,people,run,said=scene({stuck=true})
 run(80,function() return not v.scene end);assert(not v.scene and not c.partner and not table.concat(said,","):find("Gat"))
 -- The third one falls, leaves or is spoken to, at any time: no error, nobody stays tied to anybody.
 for _,when in ipairs({1,3,8,12,14}) do for how=1,3 do
  local env;v,a,b,c,people,run,said,used,env=scene({})
  run(when)
  if how==1 then people.Gat.down=true elseif how==2 then v:remove("Gat");people.Gat=nil else env.at={people.Gat.x+1,0,people.Gat.z} end
  run(60,function() return not v.scene end)
  assert(not v.scene and not a.partner and not b.partner and not c.partner,when.." "..how)
  if how==3 then env.at={-30,0,-30} end
  run(60);assert(v:get("Dex").mode~="scene" or v.scene)
 end end
end

-- What you hold, in the copies: the same mesh, moved along with its copy, and left out once it is put away.
do
 local AI=require("afterimage")
 wml.setting=function(_,d) return d end
 wml.mod_folder=nil
 local calls={}
 local person,owner,bones,record,mesh=0x100000,0x200000,0x210000,0x220000,0x230000
 local item,kind,model,gun=0x300000,0x310000,0x320000,0x330000
 mem[person+568],mem[owner+3592],mem[owner+3616],mem[person+4484]=owner,0x1234,bones,record
 mem[person+3548],mem[item+8],mem[kind],mem[kind+16],mem[model+72]=item,kind,42,model,gun
 local fail
 local G={SCRATCH=0x6000}
 function G.call(_,fn,a,f)
  if fn==AI.ADDR.alloc then return 0x5D000000 end
  if fn==AI.ADDR.bones then return 4 end
  if fn==AI.ADDR.copy then for i=0,a[3]-4,4 do mem[a[1]+i],fl[a[1]+i]=mem[a[2]+i],fl[a[2]+i] end return 0 end
  if fn==AI.ADDR.fresh then mem[a[1]],mem[a[1]+48]=0,0;fl[a[1]+4]=1;return a[1] end
  if fn==AI.ADDR.hand then fl[a[2]],fl[a[2]+4],fl[a[2]+8]=fl[person+20]+.4,1.2,fl[person+28];return 0 end
  if fn==AI.ADDR.item then if fail then error("no") end;calls[#calls+1]={mesh=a[1],x=fl[a[2]],z=fl[a[2]+8],desc=a[4],f=f,alpha=fl[a[4]+4],id=mem[a[4]+228],flags=mem[a[4]]};return 0 end
  return 0
 end
 assert(AI.prepare({},G))
 local desc=0x400000;fl[desc+4]=1;for c=0,2 do fl[desc+16+c*4]=.5 end
 local function draw() AI.hook({r=function(_,i) return ({[3]=mesh,[4]=person,[5]=desc})[i] end,call_original=function() end},G) end
 local behind={0,1.5,-5,0,0,1,0}
 fl[person+20],fl[person+24]=0,0
 local function go(from) for i=0,5 do fl[person+28]=from+i*.6;AI.update(.08,1,5,person,behind);draw() end end
 go(0)
 assert(#calls>0 and #AI.list>1)
 for _,c in ipairs(calls) do assert(c.mesh==gun and c.f==-1 and c.id==42 and c.flags==0x80001 and c.alpha>0 and c.alpha<=AI.CAP and math.abs(c.x-.4)<1e-6,"drawn the way the game does it") end
 assert(calls[#calls].desc+256<=AI.mem+AI.BYTES,"inside its own memory")
 for _,e in ipairs(AI.list) do assert(e.gun.at+52<=calls[#calls].desc and e.gun.at>=AI.mem+AI.GUNS) end
 local n=#calls;mem[person+3548]=0;AI.update(0,1,0,person,behind);draw();assert(#calls==n,"put away")
 mem[person+3548]=item;u8[person+3594]=0x20;AI.clear();go(10);assert(#calls==n,"a spray can is something else");u8[person+3594]=0
 -- Only the weapon goes when its call fails.
 fail=true;AI.clear();go(20);assert(not AI.off and #AI.list>1 and #calls==n);assert(G.SCRATCH==0x6000)
 fail=false;go(30);assert(#calls==n,"and it stays off")
end

-- One of the rescued goes down: the list of them is empty for a moment, and the panel is still asked for.
do
 local Shore=require("inner_shore")
 local t={kind="rescue",stage="find",job={high=false}}
 local v=Shore.status(t,{health={}});assert(v.goal and not v.part and not v.health)
 v=Shore.status(t,{health={{name="Dex",part=.5}}});assert(v.part==.5 and v.label=="Dex" and #v.health==1)
end
-- The canal: he loses the player for a moment, and only then for good.
do
 local W=require("inner_task_field")
 local G={P={VEHICLE=3000,NOT_DRIVING=3004},vec=function(a) return fl[a] or 0,fl[a+4] or 0,fl[a+8] or 0 end}
 local P0,O=0x500000,0x510000
 local LEADER
 for l in io.lines("SRTweakMenu/inner_task_field.lua") do LEADER=LEADER or l:match("LEADER=(%w+)") or l:match("LEADER[%w_,]*=(%w+)") end
 local a={id="g",phase="with"}
 local w=setmetatable({G=G,F={},field={body={onFoot=function() return true end}}},{__index=W})
 function w:person() return a,O end
 local living=false
 mem[P0+68]=77
 for off=0,0x2000,4 do if off~=68 then mem[O+off]=77;fl[O+off]=100 end end
 local t={kind="canal",guest="g",stage="go",place={at={0,0,0}}}
 local function look(dt) local c={};w:special("ctx",P0,{phase="idle"},{},t,c,{0,0,0},dt,true);return c end
 local c=look(.1)
 if not c.lost then
  assert(c.joined,"with the player")
  a.phase="joining";assert(look(1).joined and look(3).joined,"a moment is nothing")
  assert(not look(3).joined,"now he is gone");a.phase="with";assert(look(.1).joined)
 else living=true end
 assert(not living,"the stand-in for him has to be alive")
end
-- Refused while they are in the middle of something: they get there once it is over. Both weapon calls have a name.
do
 local g=text("SRTweakMenu/afterimage.lua");assert(g:find('guarded("gunspot"',1,true) and g:find('guarded("gunecho"',1,true))
 local G=require("inner_guard");assert(G.tell("gunspot"):find("weapon") and G.tell("gunecho"):find("weapon"))
 assert(require("inner_visit").refusals*1.5>10.6,"longer than the longest move")
end
print("2.6.200 passed")
