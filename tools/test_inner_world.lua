package.path="SRTweakMenu/?.lua;"..package.path
local W=require("inner_world")
local mem={}
local api={}
for _,k in ipairs({"read_u8","read_u16","read_u32"}) do api[k]=function(a) return mem[a] or 0 end end
local ids={"tss01","tss01a","tss02","tss03","tss04","tss05","vk01","vk02","vk04a","vk05","vk06a","vk07","lc01","lc02","lc03","lc07",
 "wr01","wr02","wr03","wr04","wr05","wr06","wr07","wr08","wr09","docks_sh_peninsula","saintsrow_stronghold"}
local bits={}
mem[0x82B31084]=#ids
for i,id in ipairs(ids) do
 local r=0x82B313A8+(i-1)*100
 mem[r]=1000+i
 for j=1,#id do mem[r+3+j]=id:byte(j) end
 -- The status list is in another order.
 local st=0x82B31088+(#ids-i)*8
 mem[st]=1000+i
 bits[id]=st+4
end
local function set(id,v) mem[bits[id]]=v end
local w=W.new(api,function(v) return v>0x1000 end)
assert(w:scan() and not w:done("tss01"))
set("tss01",0xC0);set("tss02",0xC0);set("wr01",0x80)
assert(w:done("tss01") and w:open("wr01") and w:reached("wr01") and not w:reached("wr02"))
local f=w:baseline(0x1234,nil)
assert(f.campaign=="00001234" and f.known.Lin and f.known.Gat and not f.known.Aisha and f.missions.wr01=="unstarted")
assert(f.julius and f.arrested==false and f.epilogue==false and f.troy=="early" and f.dexAvailable and f.day==nil)
local s,l=require("inner_baseline").load("t",f)
local P=require("inner_progress")
l.free,l.forced,l.control=true,false,true
local Intro=require("inner_introductions")
assert(not P.allowed(s,l,"Gat"))
for _,n in ipairs({"Julius","Lin","Troy","Dex","Gat"}) do
 for _=1,14 do Intro.tick(s,l,1) end
 assert(P.allowed(s,l,n) and s.data.history[#s.data.history].who==n,n)
end
assert(not P.work(l,"Lin") and P.work(l,"Troy"))
assert(Intro.greet(s,l,"Lin") and not Intro.greet(s,l,"Lin"))
assert(not P.allowed(s,l,"Aisha"))
-- vk02 tried and failed: they have met.
set("vk01",0xC0);w:refresh(s,l,0);for _=1,14 do Intro.tick(s,l,1) end
assert(P.allowed(s,l,"Aisha") and P.present(s,l,"Aisha"))
set("vk02",0xC0);w:refresh(s,l,0);assert(P.allowed(s,l,"Aisha") and l.storyWitness.vk02=="Aisha")
-- Gat is taken, then back.
set("vk04a",0xC0);w:refresh(s,l,0);assert(not P.allowed(s,l,"Gat"))
set("vk05",0xC0);w:refresh(s,l,0);assert(P.allowed(s,l,"Gat"))
-- Lin is gone from the moment wr06 has been seen, also after a reload.
s.data.wr06Seen=true;w:refresh(s,l,0);assert(l.wr06=="failed" and not P.allowed(s,l,"Lin"))
assert(w:baseline(1,s.data).missions.wr06=="failed")
set("wr06",0xC0);set("wr07",0xC0);set("wr08",0xC0);w:refresh(s,l,0)
assert(l.knowsLin.Julius and l.knowsLin.Troy and l.knowsLin.Gat)
set("wr09",0xC0);w:refresh(s,l,0);assert(l.knowsLin.Gat and l.knowsLin.Aisha)
-- Arrest and epilogue.
set("tss03",0x80);w:refresh(s,l,0);assert(not P.allowed(s,l,"Julius") and l.troy==nil)
-- A mission in progress, or a result not yet answered, is not overwritten.
s.phase,s.mission="mission","wr02";l.wr02="active";w:refresh(s,l,0);assert(l.wr02=="active")
s.phase,s.mission="idle",nil;s.result={id="wr02"};l.wr02="failed";set("wr02",0);w:refresh(s,l,0);assert(l.wr02=="failed")
s.result=nil;w:refresh(s,l,0);assert(l.wr02=="unstarted","open again once it is answered")
-- Dates and counters.
assert(w:day()==nil)
mem[0x82B2EF30]=2006;mem[0x82B2EF32]=8;mem[0x82B2EF33]=30;mem[0x82B2EF34]=13;mem[0x82B2EF35]=5
local d=w:day();mem[0x82B2EF33]=1;mem[0x82B2EF32]=9
assert(w:day()>d and w:minute()==w:day()*1440+13*60+5)
mem[0x82B89A80+23*64+52]=0x5000;mem[0x5000]=7
mem[0x9000+21228]=12
local c=w:counts(0x9000);assert(c.tags==7 and c.fraud==nil and c.cds==12)
-- Jobs: on offer, enough respect, one assignment each.
mem[0x9000+3848]=600
local r=0x82B313A8+13*100;mem[r+96]=500
set("lc02",0x80)
local st=0x82B313A8+25*100;set("docks_sh_peninsula",0x80);mem[st+44]=3;mem[st+56]=0x7000;mem[0x7000+80]=700
local facts=w:facts(0x9000)
assert(facts.lc02.actionable and facts.docks_sh_peninsula.actionable==false and not facts.wr03)
set("tss03",0);w:refresh(s,l,0);w:assign(s,l,facts);w:assign(s,l,facts)
assert(s.data.jobs.lc02.owner=="Dex" and s.data.jobs.docks_sh_peninsula.owner=="Julius")
-- An unreadable table says nothing at all.
mem[0x82B31084]=0;w:reset();assert(not w:scan() and not w:baseline(1) and w:flags("tss01")==nil)
do
 local M=require("playa_identity")
 local saves={}
 M.store={put=function(k,v) saves[k]=v;return true end,get=function(k) return saves[k] end}
 local F={body_gender={value=-33,disarm=function() end},voice={want="A"},VOICE_LIST={{"A"},{"B"}}}
 local function event(name,n)
  M.event(name,{value=string.format("%08X",n),crc=n,mp=0,state=0,replay=0});M.update(F)
 end
 event("save",11);event("load",22)
 assert(F.body_gender.value==0 and F.voice.want==nil)
 F.body_gender.value,F.voice.want=25,"B"
 event("save",22);event("load",11)
 assert(F.body_gender.value==-33 and F.voice.want=="A")
 event("load",22);assert(F.body_gender.value==25 and F.voice.want=="B")
 event("reset",0);assert(F.body_gender.value==0 and not F.voice.want)
end
print("story reader passed")
