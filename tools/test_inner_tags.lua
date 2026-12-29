-- Tagging for somebody: the walls the game knows, the squares on the map, the errand from ask to thanks.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
wml={write_u32=function(a,v) mem[a]=v end,read_u8=function(a) return (mem[a] or 0)&255 end,read_u32=function(a) return mem[a] or 0 end,read_f32=function(a) return fl[a] or 0 end}
local T=require("inner_tags")
local Core,P=require("inner_circle"),require("inner_progress")
local hashes,strings,icons,added,removed={},{},{},0,0
local function hash(n) for h,v in pairs(hashes) do if v==n then return h end end;local h=0x9000+#strings+1;strings[#strings+1]=n;hashes[h]=n;return h end
local G={pointer_ok=function(a) return a>65535 end,cstr=function(_,t) return t end}
function G.call(_,fn,a,f)
 if fn==0x82637B58 then assert(a[2]==0);return hash(a[1]) end
 -- What the game gives back is a small number, not an address.
 if fn==0x822EC5D8 then assert(a[1]==3);return icons[a[2]] and a[2]-0x9000 or 0 end
 if fn==0x822EC550 then assert(a[1]==3 and a[3]==52 and a[4]==0xFFFFFFFF and f==0.0 and hashes[a[2]]);assert(not icons[a[2]],"twice");icons[a[2]]=true;added=added+1;return 0 end
 if fn==0x822EC350 then assert(a[2]==4);assert(icons[a[1]+0x9000]);icons[a[1]+0x9000]=nil;removed=removed+1;return 0 end
 error(string.format("%X",fn))
end
local on=true
local guard={allowed=function(_,k) assert(k=="walls");return on end,run=function(_,k,f) assert(k=="walls");if on then return f() end end}
-- 75 walls in a ring: lc west, vk in the middle, wr east.
local function ring(open)
 local n=0
 for g,p in ipairs({"lc","vk","wr"}) do for i=0,24 do
  local at,data=0x100000+n*64,0x200000+n*64
  mem[at]=open(p,i) and 0 or 0x40
  mem[at+4],mem[data]=data,hash(string.format("%s_tagging_spot%02d",p,i))
  fl[data+4],fl[data+12]=(g-2)*1000+i*10,0
  mem[at+20]=n==74 and 0x100000 or 0x100000+(n+1)*64
  n=n+1
 end end
 mem[0x827E2644]=0x100000
end
local function wall(name) for n=0,74 do if hashes[mem[0x200000+n*64]]==name then return 0x100000+n*64 end end end
local function shown() local l={};for h in pairs(icons) do l[#l+1]=hashes[h] end;table.sort(l);return table.concat(l," ") end
local function world(tags)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",vk07="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true},counts={tags=tags}}
 for _,n in ipairs(P.names) do w.known[n]=true end
 return w
end
ring(function() return true end)
local t=T.new({G=G,guard=guard})
local s=Core.new("t","save",{storySeed=5})
s.data.trust=60;s.data.contacts={Julius=60,Gat=60,Dex=60,Troy=60,Aisha=60};s.data.clock=0
local w=world(10)
local at={0,0,0}
t:tick({},s,w,at,1,true)
assert(w.walls.all==75 and w.walls.lc==25 and w.walls.vk==25 and w.walls.wr==25 and next(icons)==nil,"known, nothing shown")
-- Julius asks as his favor first; his walls are the closest ones, whoever they belong to.
local F=require("inner_favors")
assert(not T.available(s,w,"Julius"),"his own favor goes first")
s.data.favors={Julius={base=10}}
t:tick({},s,w,at,1,true);assert(shown()=="vk_tagging_spot00 vk_tagging_spot01 vk_tagging_spot02",shown())
t:tick({},s,w,{500,0,0},1,true);assert(added==3 and removed==0,"they stay where they were put")
-- One is done: its square goes. Another wall counts too.
mem[wall("vk_tagging_spot01")]=0x40;w.counts.tags=11;t:tick({},s,w,at,1,true)
assert(shown()=="vk_tagging_spot00 vk_tagging_spot02" and removed==1,shown())
mem[wall("wr_tagging_spot09")]=0x40;w.counts.tags=12;t:tick({},s,w,at,1,true);assert(shown()=="vk_tagging_spot00",shown())
-- A job starts: nothing of ours on the map. Back afterwards.
t:tick({},s,w,at,1,false);assert(next(icons)==nil);t:tick({},s,w,at,1,true);assert(shown()=="vk_tagging_spot00")
w.counts.tags=13;t:tick({},s,w,at,1,true);assert(next(icons)==nil,"three are up")
s.data.favors.Julius.done=true
-- Now and then somebody asks again: Julius more often than the rest, and nobody all the time.
local function rate(name) local n=0;for i=0,399 do s.data.clock=i*1800;if T.available(s,w,name) then n=n+1 end end;return n/400 end
local j=rate("Julius");assert(j>.2 and j<.4,j)
s.data.favors.Gat,s.data.favors.Dex,s.data.favors.Troy,s.data.favors.Aisha={done=true},{done=true},{done=true},{done=true}
for _,n in ipairs({"Gat","Dex","Troy","Aisha","Lin"}) do local r=rate(n);assert(r>.03 and r<.2,n.." "..r) end
-- From the ask to the thank-you, for all six, through the contact's own page.
for _,name in ipairs(P.names) do
 for lvl,points in pairs({[2]=Core.threshold[1],[3]=Core.threshold[2],[4]=100}) do
  ring(function() return true end)
  t:drop();icons={}
  s=Core.new("t","save",{storySeed=5});s.data.trust=points;s.data.contacts={};for _,n in ipairs(P.names) do s.data.contacts[n]=points end
  if lvl==4 then s.data.finale=true;s.data.finales={};for _,n in ipairs(P.names) do s.data.finales[n]=true end end
  assert(s:level(name)==lvl)
  s.data.seen.welcome,s.data.seen.invite=1,1
  s.data.favors={};for n in pairs(F.jobs) do s.data.favors[n]={done=true} end
  w=world(20);w.walls={all=75,lc=25,vk=25,wr=25}
  for i=0,400 do s.data.clock=i*1800;if T.available(s,w,name) then break end end
  local token,ask=P.open(s,w,name,"favor");assert(token and ask,name)
  -- A new half hour does not cut the talk off.
  s.data.clock=s.data.clock+1800
  local yes=P.reply(s,w,s.token,1);assert(yes and s.data.tagJob and s.data.tagJob.who==name,name)
  assert(not T.available(s,w,"Dex") and not T.available(s,w,name),"one at a time")
  at={0,0,0};t:tick({},s,w,at,1,true)
  local gang=T.gang[name];local n=0
  for h in pairs(icons) do n=n+1;assert(not gang or hashes[h]:sub(1,2)==gang,name) end;assert(n==3)
  assert(select(3,T.progress(s,w))=="Tag the marked walls  0/3")
  w.counts.tags=22;assert(not F.check(s,w,P.award))
  s.phase="idle";w.counts.tags=23;local before=P.pointsFor(s,name)
  assert(not F.check(s,w,P.award),"the player may say it first");s.data.clock=s.data.clock+F.tell
  local who,id,text=F.check(s,w,P.award);assert(who==name and id=="tags."..name..".done" and #text>0)
  assert(P.pointsFor(s,name)==math.min(100,before+5) or P.pointsFor(s,name)>before or lvl==4,name)
  assert(not s.data.tagJob and not T.available(s,w,name),"not again right away")
  t:tick({},s,w,at,1,true);assert(next(icons)==nil)
 end
end
-- Painting for them does not raise anybody's notoriety, and only there: the game's own rate comes back.
do
 local RATE=0x82B2D590
 local function rates() local l={};for i=0,5 do l[#l+1]=mem[RATE+i*12+8] end;return table.concat(l," ") end
 mem[0x82B2D58C]=6;for i=0,5 do mem[RATE+i*12],mem[RATE+i*12+4],mem[RATE+i*12+8]=3+i,3,8 end
 ring(function() return true end);t:drop();icons={}
 s=Core.new("t","save",{storySeed=5});s.data.contacts={Julius=60};s.data.trust=60;s.data.clock=0;w=world(10)
 t:tick({},s,w,{0,0,0},1,true);assert(rates()=="8 8 8 8 8 8")
 s.data.favors={Julius={base=10}}
 t:tick({},s,w,{0,0,300},1,true);assert(rates()=="8 8 8 8 8 8","far from any of the walls")
 t:tick({},s,w,{0,0,3},1,true);assert(rates()=="0 0 0 0 0 0",rates())
 t:tick({},s,w,{0,0,300},1,true);assert(rates()=="8 8 8 8 8 8")
 t:tick({},s,w,{0,0,3},1,true);t:clear({});assert(rates()=="8 8 8 8 8 8","switched off")
 t:tick({},s,w,{0,0,3},1,true);t:drop();assert(rates()=="8 8 8 8 8 8","another world")
end
-- Called off on the phone, taken up again, or done without anybody asking; and the player can say it is done.
local function rows(name) local out={};for _,r in ipairs(F.rows(s,w,name,P.award)) do out[#out+1]=r end;return out end
local function start(own)
 ring(function() return true end);t:drop();icons={}
 s=Core.new("t","save",{storySeed=5});s.data.contacts={Julius=60,Gat=60,Dex=60,Troy=60,Aisha=60};s.data.trust=60;s.data.clock=0
 s.data.seen.welcome,s.data.seen.invite=1,1
 w=world(10)
 if own then s.data.favors={Julius={base=10}} else s.data.favors={Julius={done=true}};s.data.tagJob={who="Julius",base=10} end
 t:tick({},s,w,{0,0,0},1,true);assert(shown()=="vk_tagging_spot00 vk_tagging_spot01 vk_tagging_spot02")
end
for _,own in ipairs({true,false}) do
 start(own)
 assert(#rows("Gat")==0 and #rows("Julius")==1,"only whoever asked")
 local n=#s.data.history
 rows("Julius")[1][2]()
 local h=s.data.history
 assert(#h==n+2 and h[n+1].who=="Playa" and h[n+2].who=="Julius" and #h[n+2].text>0,"called off, and he has something to say")
 t:tick({},s,w,{0,0,0},1,true);assert(next(icons)==nil and #rows("Julius")==0 and not T.open(s,w))
 -- He takes it up again right away, with the same walls.
 s.data.tagOff=s.data.tagOff;w.walls={all=75,lc=25,vk=25,wr=25}
 local token,ask=P.open(s,w,"Julius","favor");assert(token and ask,"nothing to come back to")
 assert(P.reply(s,w,s.token,1) and T.open(s,w)=="Julius")
 t:tick({},s,w,{900,0,0},1,true);assert(shown()=="vk_tagging_spot00 vk_tagging_spot01 vk_tagging_spot02",shown())
 -- Called off again, and then they are done anyway: those three, nobody else's.
 rows("Julius")[1][2]();t:tick({},s,w,{0,0,0},1,true)
 mem[wall("lc_tagging_spot00")]=0x40;mem[wall("lc_tagging_spot01")]=0x40;mem[wall("lc_tagging_spot02")]=0x40;w.counts.tags=13
 t:tick({},s,w,{0,0,0},1,true);s.data.clock=s.data.clock+F.tell;assert(not F.check(s,w,P.award),"other walls")
 for i=0,2 do mem[wall("vk_tagging_spot0"..i)]=0x40 end;w.counts.tags=16
 t:tick({},s,w,{0,0,0},1,true);local before=P.pointsFor(s,"Julius")
 F.check(s,w,P.award);s.data.clock=s.data.clock+F.tell
 local who,id,text=F.check(s,w,P.award)
 assert(who=="Julius" and #text>0 and P.pointsFor(s,"Julius")>before and not s.data.tagOff,"he noticed")
 s.data.clock=s.data.clock+F.tell;assert(not F.check(s,w,P.award),"once")
 assert(not T.available(s,w,"Julius"),"no three more in the same breath")
 -- The player says it first.
 start(own);w.counts.tags=13;assert(not F.check(s,w,P.award))
 local l=rows("Julius");assert(#l==1 and #l[1][1]>0);n,before=#s.data.history,P.pointsFor(s,"Julius")
 l[1][2]();h=s.data.history
 assert(#h==n+2 and h[n+1].who=="Playa" and h[n+1].text==l[1][1] and h[n+2].who=="Julius")
 assert(P.pointsFor(s,"Julius")>before and #rows("Julius")==0)
 s.data.clock=s.data.clock+F.tell*2;assert(not F.check(s,w,P.award),"told already")
 for i=0,40 do s.data.clock=s.data.clock+60;assert(not T.available(s,w,"Julius"),"not right after") end
end
-- The other favors can be called off as well.
for name,job in pairs(F.jobs) do if name~="Julius" then
 start(false);s.data.tagJob=nil;w.counts[job.stat]=4;s.data.favors[name]={base=4}
 rows(name)[1][2]();assert(not F.state(s,name))
 local token,ask=P.open(s,w,name,"favor");assert(token and ask==job.again,name..": "..tostring(ask))
end end
-- Too few bare walls left: nobody asks. The game does not answer: no walls, no errand, no error.
w.walls={all=2,lc=1,vk=1,wr=0};s.data.tagNext=nil;for _,n in ipairs(P.names) do assert(rate(n)==0) end
on=false;t.wait=0;t:tick({},s,w,at,1,true);assert(w.walls==nil and rate("Gat")==0);on=true
-- The words: short, plain, never twice.
local used={}
for name,v in pairs(T.words) do
 local l={v.yes,v.no,v.done[1],v.done[2]};for _,o in ipairs(v.offer) do assert(#o==2);l[#l+1]=o[1];l[#l+1]=o[2] end
 assert(#v.offer==3)
 for _,x in ipairs(l) do
  assert(#x<=100 and not x:find("[^ -~]") and not used[x],name..": "..x);used[x]=true
  assert(not x:lower():find("tag spot") and not x:lower():find("level") and not x:lower():find("mission"),"sounds like a menu: "..x)
 end
end
for name in pairs(T.words) do
 for _,l in ipairs({F.words[name].off,F.words[name].alone,T.words[name].back}) do
  assert(#l==2,name);for _,x in ipairs(l) do assert(#x<=100 and not x:find("[^ -~]") and not used[x],name..": "..x);used[x]=true end
 end
end
for _,l in ipairs(T.say) do for _,x in ipairs(l) do assert(#x<=70) end end
print("tagging OK")
