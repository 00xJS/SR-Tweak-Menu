-- What is playing in the car: the six ask for their station, say something about stations and songs they know, take the
-- Audio Player for a mixtape, and Aisha hears herself. Read from the game's own radio tables (inner_radio_field.lua).
package.path="SRTweakMenu/?.lua;"..package.path
local Radio,Words,Songs=require("inner_radio"),require("inner_radio_words"),require("inner_songs")
local Core,P,Ride,W=require("inner_circle"),require("inner_progress"),require("inner_rides"),require("inner_words")
local Facts=require("inner_facts")
local names=P.names
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
-- Every song and station that can come up has words, and every key of the words can come up.
local stations={"sizzurp","kronic","krhyme","rock","krunch","genx","faction","k12","four20","klassic","ezzzy","kboom","police"}
local known={}
for _,k in pairs(Songs.cue) do known[k]=true end
for _,k in pairs(Songs.file) do assert(known[k],k) end
local used={}
for _,n in ipairs(names) do
 local own=Words.own[n]
 for _,st in ipairs(stations) do assert((Words.on[n][st]~=nil)==(st~=own),n.." "..st) end
 for k in pairs(Words.on[n]) do local ok;for _,st in ipairs(stations) do ok=ok or st==k end;assert(ok,n.." "..k) end
 for k in pairs(Words.song[n]) do assert(known[k],"no such song: "..k);used[k]=true end
 for _,k in ipairs({"first","back","again","skip","hiphop","classical","easy","electro","metal","reggae","rock"}) do assert(#Words.tape[n][k]>=2,n.." "..k) end
 for _,k in ipairs({"check","ho","dfm"}) do assert(#Words.song[n][k].before>=2 and #Words.song[n][k].after>=2,n.." "..k) end
 for _,k in ipairs({"ask","done","no","away","off"}) do assert(#Words[k][n]>=2,n.." "..k) end
end
for k in pairs(known) do assert(used[k],"nobody says anything about "..k) end
for _,kind in pairs(Songs.kind) do assert(Words.tape.Julius[kind],kind) end
-- The lines themselves: short, plain, no line twice, and something is left when the story takes a name away.
local seen={}
local late={vk02="complete",vk07="unstarted",wr06="complete",wr07="complete",wr08="complete",past={vk02=true,wr08=true},gatHeld=true,known={}}
local function lists(t,who,out,path)
 if type(t[1])=="string" then out[#out+1]={t,who,path} else for k,v in pairs(t) do if type(v)=="table" then lists(v,who,out,path.."."..k) end end end
 return out
end
for _,n in ipairs(names) do
 for _,part in ipairs({"ask","done","no","away","off","on","tape","song"}) do
  for _,l in ipairs(lists(Words[part][n],n,{},part)) do
   for _,text in ipairs(l[1]) do
    assert(not seen[text],"twice: "..text);seen[text]=true
    assert(#text<=100 and text:find("[%.%?!]$") and not text:find("[^\32-\126]"),n..": "..text)
    assert(not text:find("Boss") and not text:find("Purple"),text)
    if n=="Gat" then assert(not text:find("Aisha") and not text:find("Eesh"),text) end
   end
   assert(l[3]:find("before$") or #Facts.only(late,n,l[1])>=1,n.." has nothing left to say: "..l[3])
  end
 end
end
-- No line of theirs is in another file.
for _,file in ipairs({"inner_ride_words","inner_ride_more","inner_wish_words"}) do
 local f=io.open("SRTweakMenu/"..file..".lua","rb");local t=f:read("a");f:close()
 for text in pairs(seen) do assert(not t:find(text,1,true),file..": "..text) end
end
-- A ride.
local function ride(name,points,roll)
 local s
 local api={storySeed=31,random=function() return roll or .5 end,release=function() end,valid=function() return true end,
  reserve=function() return "id" end,joined=function() return true end,transfer=function() end,farewell=function() end,follow=function() end}
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,
  absent={},routes={},guests={},control=true,confirmed=true,driver=true,speed=0,travel=true}
 for _,n in ipairs(names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 s=Core.new("t","save",api)
 s.words=W.new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 if name=="Lin" then s.data.trust=points or 0 else s.data.contacts={[name]=points or 0} end
 Ride.offer(s,w,name)
 for _,c in ipairs(Ride.choices(s,w)) do if c[1]==require("inner_playa").say("accept",s:level(name)) then c[2]();break end end
 w.seated="id";s:step(w,.1,s.token);assert(s.phase=="driving",name)
 return s,w
end
-- Drives calmly and gives back what was said, in order: {text, time}.
local calm={Lin=16,Gat=20,Julius=14,Dex=14,Troy=12,Aisha=12}
-- Their own questions are answered at once: no to a detour, nothing to the rest.
local function answer(s,w)
 local q=s.rideQ
 if q and q.wish then Ride.choices(s,w)[2][2]() elseif q and not q.done then q.done=true end
end
local function go(s,w,seconds,each)
 local said={}
 for _=1,seconds*10 do
  if s.phase~="driving" then break end
  w.speed=calm[s.rider]
  s.score=50
  answer(s,w)
  if each then each(s.elapsed) end
  local before=s.rideLine
  s:step(w,.1,s.token)
  if s.rideLine and s.rideLine~=before then said[#said+1]={s.rideLine,s.elapsed} end
 end
 return said
end
local function find(said,list) for i,v in ipairs(said) do if has(list,v[1]) then return v,i end end end
for _,n in ipairs(names) do
 -- They ask for their own station once, thank the player when it comes on, and like it a little.
 local s,w=ride(n,0,.1)
 local other=n=="Dex" and "rock" or "kronic"
 w.radio={kind="radio",station=other}
 local said=go(s,w,30)
 local ask=find(said,Words.ask[n]);assert(ask and ask[2]>=10,n.." asks for a station")
 w.radio={kind="radio",station=Words.own[n]}
 local thanks
 local top=50
 for _=1,120 do
  s.score=50;w.speed=calm[n]
  answer(s,w)
  s:step(w,.1,s.token);top=math.max(top,s.score)
  if s.rideLine and has(Words.done[n],s.rideLine) then thanks=true;break end
 end
 assert(thanks,n.." says thanks");assert(top>=52,n.." is glad about it: "..top)
 local rest=go(s,w,60);assert(not find(rest,Words.ask[n]) and not find(rest,Words.done[n]) and not find(rest,Words.no[n]),n)
 -- Later than they waited for it is still good.
 do
  local s,w=ride(n,0,.1);w.radio={kind="radio",station=other};go(s,w,75)
  w.radio={kind="radio",station=Words.own[n]};assert(find(go(s,w,15),Words.done[n]),n.." is glad about it late, too")
 end
 -- Taking it off again gets a word.
 w.radio={kind="radio",station=other}
 assert(find(go(s,w,15),Words.away[n]),n.." wanted to hear that")
 -- Nobody asks for what is on already, and a player who does not care loses nothing.
 s,w=ride(n,0,.1);w.radio={kind="radio",station=Words.own[n]}
 said=go(s,w,140);assert(not find(said,Words.ask[n]) and not find(said,Words.no[n]),n)
 s,w=ride(n,0,.1);w.radio={kind="radio",station=other}
 said=go(s,w,145);local a,b=find(said,Words.ask[n]),find(said,Words.no[n])
 assert(a and b and b[2]-a[2]>=40,n.." lets it go")
 local count=0;for _,v in ipairs(said) do if has(Words.on[n],v[1]) or has(Words.ask[n],v[1]) or has(Words.no[n],v[1]) then count=count+1 end end
 assert(count<=4 and #said-count>=3,n.." talks about other things too: "..count.." of "..#said)
 -- Never one line on top of the other.
 for i=2,#said do assert(said[i][2]-said[i-1][2]>=2.5,said[i-1][1].." / "..said[i][1]) end
 -- Another station gets a word, but each only once in a ride.
 s,w=ride(n,0,.9);w.radio={kind="radio",station=Words.own[n]};go(s,w,20)
 w.radio={kind="radio",station="ezzzy"}
 said=go(s,w,120);local hits=0
 for _,v in ipairs(said) do if has(Words.on[n].ezzzy,v[1]) then hits=hits+1 end end
 assert(hits==1,n.." on Ezzzy: "..hits)
 -- Without knowing what is on (a car the game tells nothing about), nobody says anything about it.
 s,w=ride(n,0,.1);said=go(s,w,140)
 for _,v in ipairs(said) do assert(not seen[v[1]],n.." talks about a radio nobody can see: "..v[1]) end
end
-- A song somebody knows.
do
 local s,w=ride("Gat",0,.1);w.radio={kind="radio",station="krunch"}
 go(s,w,12);w.radio={kind="radio",station="krunch",song="once"}
 local said=go(s,w,60);local v=find(said,Words.song.Gat.once);assert(v,"Gat knows this one")
 local n=0;for _,x in ipairs(said) do if has(Words.song.Gat,x[1]) then n=n+1 end end;assert(n==1)
end
-- Aisha hears herself, always, whether it is the radio or the player's own music, and quickly.
for _,radio in ipairs({{kind="radio",station="krhyme",song="check"},{kind="tape",file="aisha_bouncelikemycheck",song="check",music="hiphop",start=1}}) do
 local s,w=ride("Aisha",0,.99);w.radio={kind="radio",station="krhyme"}
 go(s,w,20);local t=s.elapsed;w.radio=radio
 local v=find(go(s,w,20),Words.song.Aisha.check.after);assert(v and v[2]-t<=12,"Aisha hears her own song")
end
-- The words fit the story: before the bomb and after it.
do
 local s,w=ride("Julius",0,.1);w.vk02,w.past.vk02="unstarted",nil
 w.radio={kind="radio",station="sizzurp",song="check"}
 assert(find(go(s,w,60),Words.song.Julius.check.before))
 s,w=ride("Julius",0,.1);w.radio={kind="radio",station="sizzurp",song="check"}
 assert(find(go(s,w,60),Words.song.Julius.check.after))
end
-- The Audio Player is the player's mixtape.
for _,n in ipairs(names) do
 local s,w=ride(n,0,.1)
 local start=0
 local function play(file) start=start+1;w.radio={kind="tape",file=file,song=Songs.file[file],music=Songs.kind[file],start=start} end
 play("camplo_glow")
 local said=go(s,w,45);assert(find(said,Words.tape[n].first),n.." notices the tape")
 assert(not find(said,Words.ask[n]),"nobody wants the radio over the player's own tape")
 -- Skipped it, and went back.
 play("med_nightlife");go(s,w,6);play("camplo_glow")
 said=go(s,w,14);assert(find(said,Words.tape[n].back),n..": second thoughts")
 -- The same song from the start again.
 go(s,w,20);play("camplo_glow")
 said=go(s,w,14);assert(find(said,Words.tape[n].again),n.." heard that one already")
 -- One after the other, none of them to the end.
 s,w=ride(n,0,.1);play("camplo_glow");go(s,w,40)
 for _,f in ipairs({"med_nightlife","ratt_roundandround","ils_westcoast"}) do play(f);said=go(s,w,4) end
 for _,v in ipairs(go(s,w,14)) do said[#said+1]=v end
 assert(find(said,Words.tape[n].skip),n.." wants to hear one to the end")
end
-- The kind of music on it.
do
 local s,w=ride("Lin",0,.1);local kind,file
 for f,k in pairs(Songs.kind) do if k=="classical" then file=file and file<f and file or f end end
 w.radio={kind="tape",file=file,music="classical",start=1}
 assert(find(go(s,w,100),Words.tape.Lin.classical))
end
-- On the way back they still hear it.
do
 local s,w=ride("Aisha",0,.99);w.radio={kind="radio",station="krhyme"};go(s,w,20)
 Ride.over(s,w);assert(s.phase=="dropoff");w.radio={kind="radio",station="krhyme",song="ho"}
 local heard
 for _=1,400 do s:step(w,.1,s.token);if s.rideLine and has(Words.song.Aisha.ho.after,s.rideLine) then heard=true end end
 assert(heard,"on the way back, too")
end
-- Reading it from the game: the station table (0x832898C0, 60 bytes each), the sound playing now and its name's hash.
do
 local mem={}
 wml={read_u8=function(a) return mem[a] or 0 end,read_u16=function(a) return mem[a] or 0 end,read_u32=function(a) return mem[a] or 0 end}
 -- The game copies the names into 16-bit letters (0x82520D20). Read as 8-bit ones every name was empty (2.6.180).
 local function str(a,t) for i=1,#t do mem[a+i*2-2]=0;mem[a+i*2-1]=t:byte(i) end mem[a+#t*2]=0;mem[a+#t*2+1]=0 end
 local Field=require("inner_radio_field")
 local G={pointer_ok=function(v) return v>=0x82000000 and v<0xC0000000 end}
 local car=0x90000000
 assert(Field.read(G,car)==nil,"no table, no radio")
 mem[0x832898C0]=0x91000000;mem[0x83710224]=16;mem[0x8370CFD8]=50;mem[0x83710208]=0
 local list={"OFF","STILWATER POLICE DISPATCH","89.0 GENERATION X","THE KRONIC 92.2","THE ROCK FM 94.8","95.4 KRHYME FM","K12 FM 97.6","THE FACTION FM 99.8","101.69 SIZZURP FM",
  "102.4 KLASSIC FM","FOUR-20 103.6","105.0 EZZZY FM","THE KRUNCH 106.6","108.0 WMD KBOOM FM","101.69 SIZZURP FM_DEATH","THE KRONIC 92.3_DEATH"}
 local want={"off","police","genx","kronic","rock","krhyme","k12","faction","sizzurp","klassic","four20","ezzzy","krunch","kboom","sizzurp","kronic"}
 for i,t in ipairs(list) do local st=0x91000000+(i-1)*60;mem[st]=0x92000000+i*64;str(mem[st],t);mem[st+16]=0xFFFFFFFF;mem[st+36]=0xFFFFFFFF end
 for i,k in ipairs(want) do
  mem[car+53836]=i-1
  local r=Field.read(G,car);assert(r and (r.kind=="off" and k=="off" or r.kind=="radio" and r.station==k and r.song==nil),list[i])
 end
 mem[car+53836]=99;assert(Field.read(G,car)==nil,"a number that is no station")
 -- The song: either of the two sounds.
 local hash;for h,k in pairs(Songs.cue) do if k=="glow" then hash=h end end
 mem[car+53836]=5;local st=0x91000000+5*60
 mem[0x8291FB78+7*4]=0x93000000;mem[0x93000000]=hash
 mem[st+16]=7;assert(Field.read(G,car).song=="glow")
 mem[st+16],mem[st+36]=0xFFFFFFFF,7;assert(Field.read(G,car).song=="glow")
 mem[st+36]=60;assert(Field.read(G,car).song==nil,"a number past the end of the sounds")
 -- The Audio Player goes first while it plays.
 local r=Field.read(G,car,{state="playing",file="AISHA_DFM.wma",song="x",once=true,start=5})
 assert(r.kind=="tape" and r.song=="dfm" and r.music=="hiphop" and r.start==5)
 assert(Field.read(G,car,{state="paused",file="AISHA_DFM.wma"}).kind=="radio")
 assert(Songs.plain("GAME:\\MP3_Stocks\\ratt_roundandround 1.wma")=="ratt_roundandround" and Songs.kind[Songs.plain("ratt_roundandround 1.wma")]=="metal")
end
do
 local R=require("inner_radio")
 local passenger={lines={},rider="Aisha"}
 R.sense(passenger,{radio={kind="radio",song="dfm"}},1)
 assert(passenger.lines.radio.own)
 R.sense(passenger,{},1)
 R.sense(passenger,{radio={kind="radio",song="other"}},1)
 assert(not passenger.lines.radio.cut)
 for _,name in ipairs({"Aisha","Gat"}) do
  for _,id in ipairs({"check","ho","dfm"}) do
   local s,w=ride(name,85)
   local state,line=R.passenger(nil,s,w,name,1,{kind="tape",song=id},4,true)
   assert(line,name.." "..id)
   if name=="Aisha" then
    state,line=R.passenger(state,s,w,name,1,{kind="tape",song="other"},.5,true)
    assert(line and state.rest==(w.vk02=="complete" and 6 or 25))
   end
  end
 end
end
print("ok")
