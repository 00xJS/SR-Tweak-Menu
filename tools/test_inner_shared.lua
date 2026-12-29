package.path="SRTweakMenu/?.lua;"..package.path
local M=require("inner_shared")
local Save=require("inner_save")
local Core=require("inner_circle")

local seed=7
local function rnd(n) seed=(seed*1103515245+12345)%2147483648;return (seed//65536)%n+1 end
local function same(a,b,why) assert(Save.pack(a)==Save.pack(b),why or "records differ") end
local function player(points)
 return {version=1,history={},seen={welcome=1},awards={},trust=points or 0,contacts={Gat=points or 0},clock=10}
end

-- ------------------------------------------------------------ a pretend lobby
-- bad: lose 30%, double 20%, delay by up to five steps so later ones overtake.
local Net={}
Net.__index=Net
local function lobby(n,o)
 o=o or {}
 local net=setmetatable({now=100,s={},wire={},events={},sent={},step=0,bad=o.bad,cut={}},Net)
 for i=0,n-1 do
  net.s[i]=M.new{peer=i,pid="p"..i,epoch=1000+i,record=o.records and o.records[i] or player(),now=100,host=0}
  net.events[i]={}
 end
 for i=0,n-1 do for j=0,n-1 do if i~=j then net.s[i]:peerJoined(j) end end end
 return net
end
function Net:drain(i)
 for _,m in ipairs(self.s[i]:out()) do
  assert(#m.text<=M.limit and math.type(m.to)=="integer" and m.to~=i)
  self.sent[i]=self.sent[i] or {}
  self.sent[i][m.to]=(self.sent[i][m.to] or 0)+1
  local copies=1
  if self.bad then copies=rnd(10)<=3 and 0 or rnd(10)<=2 and 2 or 1 end
  for _=1,copies do
   self.wire[#self.wire+1]={at=self.step+(self.bad and rnd(6)-1 or 0),from=i,to=m.to,text=m.text}
  end
 end
 for _,e in ipairs(self.s[i]:events()) do local l=self.events[i];l[#l+1]=e end
end
function Net:run(seconds,each)
 for _=1,math.floor(seconds/.1+.5) do
  self.step,self.now=self.step+1,self.now+.1
  for i,s in pairs(self.s) do s:tick(self.now);self:drain(i) end
  local later,due={},{}
  for _,m in ipairs(self.wire) do local l=m.at<=self.step and due or later;l[#l+1]=m end
  self.wire=later
  if self.bad then for i=#due,2,-1 do local j=rnd(i);due[i],due[j]=due[j],due[i] end end
  for _,m in ipairs(due) do
   if self.s[m.to] and not self.cut[m.from] and not self.cut[m.to] then self.s[m.to]:receive(m.from,m.text) end
  end
  if each then each() end
 end
end
function Net:count(i,kind,why)
 local n=0
 for _,e in ipairs(self.events[i]) do if e.kind==kind and (not why or e.why==why) then n=n+1 end end
 return n
end
function Net:gone(i) self.s[i]=nil;for _,s in pairs(self.s) do s:peerLeft(i) end end
local function offered(net,i) return net.s[i]:offered()[1] end
local favor={kind="favor",who="Gat",title="job.Gat.burger"}
local prize={who="Gat",key="job.Gat.burger",points=10,money=20000}

-- ------------------------------------------------------------ capacity
assert(M.cap("cruise",4)==3 and M.cap("cruise",2)==1 and M.cap("cruise",9)==3 and M.cap("cruise")==1)
assert(M.cap("favor")==4 and M.cap("fight",2)==4)
assert(M.cap("event",nil,12)==12 and M.cap("event",nil,30)==12 and M.cap("event",nil,6)==6)
assert(M.cap("nonsense")==nil)

-- ------------------------------------------------------------ happy path, good and bad channel
for _,bad in ipairs({false,true}) do for n=2,4 do for try=1,bad and 12 or 1 do
 seed=n*100+try
 local records={}
 for i=0,n-1 do records[i]=player(i*10) end
 local net=lobby(n,{bad=bad,records=records})
 net:run(15)
 assert(net.s[0]:offer(favor))
 assert(not net.s[0]:offer(favor),"one mission at a time")
 net:run(8)
 for i=1,n-1 do
  local o=assert(offered(net,i),"offer not seen")
  assert(o.who=="Gat" and o.cap==4 and o.title=="job.Gat.burger")
  assert(net.s[i]:view().role=="offer")
  assert(net.s[i]:join(o.mid))
 end
 net:run(9)
 for i=0,n-1 do
  local v=net.s[i]:view()
  assert(v and #v.members==n and v.role==(i==0 and "owner" or "member"),"member missing")
 end
 assert(net.s[0]:update{stage="run",score=40,timer=125,objective="job.Gat.go"})
 net:run(3)
 for i=0,n-1 do
  local v=net.s[i]:view()
  assert(v.stage=="run" and v.score==40 and v.objective=="job.Gat.go")
  assert(v.clock:match("^%d+:%d%d$") and v.timer<=125 and v.timer>=119,v.clock)
 end
 assert(net.s[0]:line("Gat","job.Gat.burger.go1") and net.s[0]:bonus("powerslide",3))
 net:run(1.5)
 if not bad then
  local v=net.s[1]:view()
  assert(v.line.who=="Gat" and v.line.key=="job.Gat.burger.go1" and v.bonus.key=="powerslide" and v.bonus.points==3)
 end
 net:run(5)
 assert(not net.s[1]:view().bonus and not net.s[1]:view().line)
 -- everybody votes
 assert(net.s[0]:ask{key="q.food",options=3,mode="vote",seconds=20})
 net:run(5)
 for i=0,n-1 do assert(net.s[i]:view().choice,"no question");assert(net.s[i]:pick(2)) end
 net:run(5)
 for i=0,n-1 do
  assert(net:count(i,"choice")==1 and not net.s[i]:view().choice)
  for _,e in ipairs(net.events[i]) do if e.kind=="choice" then assert(e.value==2 and e.key=="q.food") end end
 end
 -- each gets their own, once
 assert(net.s[0]:finish("complete",prize))
 assert(not net.s[0]:finish("complete",prize))
 net:run(14)
 for i=0,n-1 do
  assert(net:count(i,"reward")==1,"reward "..net:count(i,"reward"))
  assert(net:count(i,"end","complete")==1 and not net.s[i]:view())
  assert(records[i].contacts.Gat==i*10+10 and records[i].trust==i*10)
  assert(records[i].awards["job.Gat.burger"]==true and records[i].jobDone["Gat.burger"]==1)
  for _,e in ipairs(net.events[i]) do if e.kind=="reward" then assert(e.money==20000 and e.points==10) end end
 end
 -- nothing left ticking over
 local quiet=0
 for i=0,n-1 do quiet=quiet+#net.s[i].pending end
 assert(quiet==0,"still resending")
end end end

-- Who has done it before gets the smaller money and no second trust. The other gets both.
do
 local a,b=player(0),player(50)
 b.awards["job.Gat.burger"]=true;b.jobDone={["Gat.burger"]=2}
 local net=lobby(2,{records={[0]=a,[1]=b}})
 net:run(1);net.s[0]:offer(favor);net:run(4)
 net.s[1]:join(offered(net,1).mid);net:run(1)
 net.s[0]:finish("complete",prize);net:run(3)
 assert(a.contacts.Gat==10 and b.contacts.Gat==50 and b.jobDone["Gat.burger"]==3)
 for _,e in ipairs(net.events[1]) do if e.kind=="reward" then assert(e.money==12000 and e.points==0) end end
end

-- ------------------------------------------------------------ full, late, leaving
do
 local net=lobby(6)
 net:run(1);assert(net.s[0]:offer(favor));net:run(4)
 for i=1,5 do net.s[i]:join(offered(net,i).mid) end
 net:run(3)
 assert(#net.s[0]:view().members==4)
 local refused=0
 for i=1,5 do refused=refused+net:count(i,"refused","full") end
 assert(refused==2)
 local inside,out
 for i=1,5 do
  local v=net.s[i]:view()
  if v and v.role=="member" then inside=inside or i else out=out or i end
 end
 assert(net.s[inside]:leave());net:run(2)
 assert(#net.s[0]:view().members==3 and net:count(0,"left")==1 and (net.s[inside]:view() or {}).role~="member")
 net:run(4)
 assert(net.s[out]:join(offered(net,out).mid));net:run(2)
 assert(#net.s[0]:view().members==4)
 -- once it has started the door is shut, also for whoever left
 net.s[0]:update{stage="run"};net:run(5)
 assert(#net.s[inside]:offered()==0)
 assert(not net.s[inside]:join(net.s[0]:view().mid))
 net.s[0]:receive(inside,M.encode{kind="join",epoch=1000+inside,seq=900,mid=net.s[0]:view().mid,pid="p"..inside})
 assert(#net.s[0]:view().members==4)
 -- a player who left gets no reward
 net.s[0]:finish("complete",prize);net:run(4)
 assert(net:count(inside,"reward")==0 and net:count(out,"reward")==1)
end
-- An old copy of a join never brings back somebody who left.
do
 local net=lobby(2)
 net:run(1);net.s[0]:offer(favor);net:run(4)
 local mid=offered(net,1).mid
 net.s[1]:join(mid)
 local old
 for _,m in ipairs(net.s[1]:out()) do if M.decode(m.text).kind=="join" then old=m.text end end
 net.s[1]:leave()
 net:run(1)
 net.s[0]:receive(1,old)
 assert(#net.s[0]:view().members==1)
end
-- Cruising: the contact takes a seat, and a two-seater has no room for company.
do
 local net=lobby(5)
 net:run(1)
 local ok,why=net.s[0]:offer{kind="cruise",who="Lin",title="ride.Lin",seats=2}
 assert(not ok and why=="no room")
 assert(net.s[0]:offer{kind="cruise",who="Lin",title="ride.Lin",seats=4});net:run(4)
 for i=1,4 do net.s[i]:join(offered(net,i).mid) end
 net:run(3)
 assert(#net.s[0]:view().members==3)
end
-- One contact is with one mission.
do
 local net=lobby(3)
 net:run(1);net.s[0]:offer(favor);net:run(4)
 local ok,why=net.s[1]:offer(favor)
 assert(not ok and why=="busy")
 net.s[0]:update{stage="run"};net:run(4)
 assert(not net.s[1]:offer(favor))
 assert(net.s[1]:offer{kind="cruise",who="Lin",title="ride.Lin",seats=4})
 -- both asked at the same moment: the lower slot keeps the contact
 local two=lobby(2);two:run(1)
 two.s[0]:offer(favor);two.s[1]:offer(favor);two:run(4)
 assert(two.s[0]:view().role=="owner" and two:count(1,"end","taken")==1)
end

-- ------------------------------------------------------------ no hello, other version
do
 local net=lobby(3)
 net.s[2]=nil
 net:run(60)
 local before=net.sent[0][2]
 assert(before==M.tries,"only a few hellos")
 net.s[0]:offer(favor);net:run(20)
 assert(net.sent[0][2]==before and net.s[0]:view(2)==nil)
 assert(net.s[0]:join("p0.1.1")==nil)
 -- a member that never said hello cannot join
 local ok,why=net.s[0]:receive(2,M.encode{kind="join",epoch=5,seq=1,mid=net.s[0]:view().mid,pid="p2"})
 assert(not ok and why=="no hello" and #net.s[0]:view().members==1)
 ok,why=net.s[0]:receive(2,"IC|2|hello|5|1|-|p2|0")
 assert(not ok and why=="version");net:run(.1)
 assert(net:count(0,"version")==1)
 net:run(20)
 assert(net.sent[0][2]==before)
end

-- ------------------------------------------------------------ owner lost, migration, rejoining
local function going(n,o)
 local net=lobby(n,o)
 net:run(2);net.s[0]:offer(favor);net:run(4)
 for i=1,n-1 do net.s[i]:join(offered(net,i).mid) end
 net:run(3);net.s[0]:update{stage="run",score=50,timer=300,objective="job.Gat.go"};net:run(2)
 return net
end
do
 local net=going(3)
 net:gone(0);net:run(1)
 for i=1,2 do assert(net:count(i,"end","owner lost")==1 and not net.s[i]:view() and net:count(i,"reward")==0) end
 -- said nothing for a long time, with no word from the co-op side
 net=going(3);net.cut[0]=true;net:run(M.silence+2)
 assert(net:count(1,"end","owner lost")==1 and net:count(2,"end","owner lost")==1)
 assert(net:count(0,"dropped")==2 and #net.s[0]:view().members==1)
 -- and back again: everybody is where they were
 net.cut[0]=nil;net:run(12)
 assert(#net.s[0]:view().members==3 and net.s[1]:view().role=="member" and net:count(1,"back")==1)
 net.s[0]:finish("complete",prize);net:run(4)
 for i=0,2 do assert(net:count(i,"reward")==1) end
end
do -- host migration names a member
 local net=going(4)
 local mid=net.s[1]:view().mid
 for i=1,3 do net.s[i]:hostMoved(0,2) end
 net:gone(0);net:run(3)
 assert(net.s[2]:view().role=="owner" and net:count(2,"adopt")==1)
 for _,i in ipairs({1,3}) do
  local v=net.s[i]:view()
  assert(v.role=="member" and v.owner==2 and v.mid==mid and #v.members==3 and v.score==50)
  assert(net:count(i,"end")==0)
 end
 -- a late word from the old owner changes nothing
 local ok=net.s[1]:receive(0,M.encode{kind="state",epoch=1000,seq=5000,mid=mid,term=1,rev=9999,stage="home",cap=4,members="0.1"})
 assert(not ok and net.s[1]:view().stage=="run")
 net.s[2]:update{score=70};net:run(2)
 assert(net.s[3]:view().score==70)
 net.s[2]:finish("complete",prize);net:run(4)
 for i=1,3 do assert(net:count(i,"reward")==1) end
 -- the new host is not in the mission: it ends quietly
 net=lobby(4);net:run(1);net.s[0]:offer(favor);net:run(4);net.s[1]:join(offered(net,1).mid);net:run(2)
 for i=1,3 do net.s[i]:hostMoved(0,3) end
 net:gone(0);net:run(2)
 assert(net:count(1,"end","owner lost")==1 and not net.s[1]:view())
 -- the session host leaves, the mission is somebody else's: nothing happens to it
 net=lobby(3);net:run(1);net.s[1]:offer(favor);net:run(4);net.s[2]:join(offered(net,2).mid);net:run(2)
 for i=1,2 do net.s[i]:hostMoved(0,1) end
 net:gone(0);net:run(2)
 assert(net.s[1]:view().role=="owner" and net.s[2]:view().role=="member")
end
do -- a member drops out and comes back to the same game, in another slot
 local net=going(3)
 local mate=net.s[2]
 net:gone(2);net:run(2)
 assert(#net.s[0]:view().members==2 and net:count(0,"dropped")==1)
 net.s[4]=M.new{peer=4,pid="p2",epoch=2000,record=mate.record,now=net.now,host=0};net.events[4]={}
 for i=0,1 do net.s[i]:peerJoined(4);net.s[4]:peerJoined(i) end
 net:run(5)
 local o=assert(offered(net,4));assert(o.back)
 net.s[4]:join(o.mid);net:run(2)
 assert(#net.s[0]:view().members==3 and net.s[4]:view().stage=="run")
 net.s[0]:finish("complete",prize);net:run(3)
 assert(net:count(4,"reward")==1)
 -- too late
 net=going(3);net:gone(2);net:run(M.hold+2)
 net.s[4]=M.new{peer=4,pid="p2",epoch=2000,now=net.now};net.events[4]={}
 for i=0,1 do net.s[i]:peerJoined(4);net.s[4]:peerJoined(i) end
 net:run(5);assert(not offered(net,4))
end
do -- one game stands still for a while (loading): it does not throw everybody out
 local net=going(3)
 net.s[0]:tick(net.now+45);net.now=net.now+45;net:run(2)
 assert(#net.s[0]:view().members==3)
end

-- ------------------------------------------------------------ choices
do
 local net=going(3)
 assert(net.s[0]:ask{key="q.plan",options=2,mode="owner",seconds=10});net:run(1)
 local v=net.s[1]:view().choice
 assert(v.mode=="owner" and v.mine==false)
 local ok,why=net.s[1]:pick(1)
 assert(not ok and why=="owner decides")
 net.s[0]:receive(1,M.encode{kind="choice",epoch=1001,seq=800,mid=net.s[0]:view().mid,op="pick",n=1,mode="owner",options=2,value=1,left=0,key="q.plan"})
 net:run(1);assert(net:count(0,"choice")==0)
 net.s[0]:pick(2);net:run(1)
 for i=0,2 do assert(net:count(i,"choice")==1) end
 -- a tie goes to the owner's answer
 net.s[0]:ask{key="q.b",options=3,mode="vote",seconds=5};net:run(1)
 net.s[0]:pick(3);net.s[1]:pick(1);net:run(6)
 local last=net.events[2][#net.events[2]];assert(last.kind=="choice" and last.value==3)
 -- nobody says a word: silence is an answer
 net.s[0]:ask{key="q.c",options=3,mode="vote",seconds=5};net:run(7)
 last=net.events[1][#net.events[1]];assert(last.kind=="choice" and last.value==0)
end

-- ------------------------------------------------------------ who may say what
do
 local net=going(3)
 local mid=net.s[0]:view().mid
 local function from(i,m) m.epoch,m.seq,m.mid=1000+i,(m.seq or 700+rnd(99)),m.mid or mid;return assert(M.encode(m)) end
 local function no(to,i,m) local ok,why=net.s[to]:receive(i,from(i,m));assert(not ok,"accepted "..m.kind);return why end
 no(1,2,{kind="state",term=9,rev=99999,stage="home",cap=4,members="0.1.2"})
 no(0,1,{kind="state",term=9,rev=99999,stage="home",cap=4,members="0.1.2"})
 no(1,2,{kind="line",n=50,who="Gat",key="x"})
 no(1,2,{kind="bonus",n=50,key="x",points=50})
 no(1,2,{kind="result",outcome="complete"})
 no(1,2,{kind="reward",who="Gat",key="job.Gat.guns",points=10,money=5})
 no(0,1,{kind="join",pid="p2"})
 no(1,0,{kind="reward",mid="other.1.1",who="Gat",key="job.Gat.guns",points=10,money=5})
 no(1,0,{kind="reward",who="Gat",key="wr01",points=10,money=5})
 no(1,0,{kind="reward",who="Gat",key="job.Lin.guns",points=10,money=5})
 assert(#net.s[0]:view().members==3 and net.s[1]:view().stage=="run")
 assert(net.s[1].record.contacts.Gat==0)
 -- nobody can take another player's name while they are here
 local ok,why=net.s[0]:receive(5,M.encode{kind="hello",epoch=1,seq=1,pid="p1",heard=0})
 assert(not ok and why=="name taken")
 -- a member's own calls that belong to the owner
 assert(not net.s[1]:update{stage="home"} and not net.s[1]:finish("complete",prize) and not net.s[1]:line("Gat","x"))
 assert(not net.s[1]:ask{key="q",options=2,mode="vote",seconds=5})
 -- an older state after a newer one, and the same one twice
 local a=from(0,{kind="state",seq=9000,term=1,rev=90001,stage="home",cap=4,members="0.1.2"})
 local b=from(0,{kind="state",seq=8999,term=1,rev=90000,stage="run",cap=4,members="0.1.2"})
 assert(net.s[1]:receive(0,a) and not net.s[1]:receive(0,a) and not net.s[1]:receive(0,b))
 assert(net.s[1]:view().stage=="home")
end

-- ------------------------------------------------------------ the format
do
 local all={
  {kind="hello",pid=("x"):rep(24),heard=1},
  {kind="offer",what="event",who="Julius",title=("k"):rep(48),cap=12,count=12,open=1,back=1},
  {kind="join",pid="a"},{kind="leave"},{kind="bye",why="full"},{kind="ack",of=4294967295},
  {kind="state",term=9999,rev=4294967295,stage="offered",score=100,timer=5999,objective=("k"):rep(48),cap=12,members="0.1.2.3.4.5.6.7.8.9.10.11"},
  {kind="line",n=99999,who="Julius",key=("k"):rep(48)},{kind="bonus",n=99999,key=("k"):rep(48),points=-100},
  {kind="choice",op="ask",n=99999,mode="owner",options=4,value=4,left=600,key=("k"):rep(48)},
  {kind="result",outcome="complete"},{kind="reward",who="Julius",key=("k"):rep(48),points=20,money=2000000},
  {kind="world",rev=4294967295,day=999999,seen=3,sum=4294967295,marks=("3"):rep(100)}}
 local most,texts=0,{}
 for _,m in ipairs(all) do
  m.epoch,m.seq,m.mid=4294967295,4294967295,("m"):rep(48)
  local text=assert(M.encode(m),m.kind)
  assert(#text<=M.limit);most=math.max(most,#text)
  local back=assert(M.decode(text))
  for k,v in pairs(m) do assert(back[k]==v,k) end
  texts[#texts+1]=text
 end
 assert(#all==#M.kinds,"a kind without a check")
 assert(M.limit<=1138,"must fit SrModSend and coopnet")
 for _,t in ipairs({"","IC","IC|1","IC|1|hello","IC|9|hello|1|1|-|p|0","XX|1|hello|1|1|-|p|0","IC|1|os.exit|1|1|-","IC|1|hello|1|1|-|p q|0",
  "IC|1|hello|1|1|-|p|0|","IC|1|hello|1|1|-|p|2","IC|1|hello|1e3|1|-|p|0","IC|1|hello|0x10|1|-|p|0","IC|1|hello|99999999999999999999|1|-|p|0",
  "IC|1|state|1|1|m|1|1|run|nan|-|-|4|0","IC|1|state|1|1|m|1|1|run|-|-|-|4|0.0","IC|1|state|1|1|m|1|1|run|-|-|-|4|0..1",
  ("x"):rep(M.limit+1),("|"):rep(400),"IC|1|hello|1|1|-|p\0|0"}) do
  assert(not M.decode(t),t)
 end
 for _,v in ipairs({false,12,{},print}) do assert(not M.decode(v) and not M.encode(v)) end
 assert(not M.encode{kind="line",epoch=1,seq=1,mid="m",n=1,who="Gat",key="a|b"})
 assert(not M.encode{kind="line",epoch=1,seq=1,mid="m",n=1.5,who="Gat",key="a"})
 -- noise and broken real messages, into every role: no error, nobody in, nothing paid
 local net=going(3)
 local mid=net.s[0]:view().mid
 for i=1,40000 do
  local t
  if i%2==0 then
   local out={}
   for j=1,rnd(60) do out[j]=string.char(rnd(256)-1) end
   t=table.concat(out)
  else
   t=texts[rnd(#texts)]:gsub(("m"):rep(48),mid,1):gsub("4294967295","100"..rnd(3)-1,1)
   for _=1,rnd(3) do local at=rnd(#t);t=t:sub(1,at-1)..string.char(rnd(256)-1)..t:sub(at+rnd(2)) end
  end
  net.s[rnd(3)-1]:receive(rnd(14)-2,t)
 end
 for _,p in ipairs({-1,1.5,"1",99}) do assert(not net.s[0]:receive(p,"IC|1|hello|1|1|-|p|0")) end
 net:run(5)
 for i=0,2 do assert(net:count(i,"reward")<=1 and #net.s[i]:view().members<=4) end
 assert(#M.new{peer=0,pid="a",epoch=1}:out()==0)
end

-- ------------------------------------------------------------ records
local function full()
 local s=Core.new("one","0000ABCD",{storySeed=77})
 local d=s.data
 d.trust=45;d.contacts={Gat=30,Dex=5};d.awards={["Lin.garage"]=true,["job.Gat.burger"]=true}
 d.seen={welcome=1,invite=2};d.jobs={wr02={owner="Lin",kind="mission",age=3,stage=1}};d.jobDay=700000
 d.wr06Seen=true;d.vk02Seen=true;d.lost={Lin=5};d.clock=1234.5;d.linDebt=5000;d.memory={["Gat.food"]=5}
 d.history[1]={who="Lin",id="invite",text="hi"};d.somethingNew={a={b=1.0}}
 return s:snapshot()
end
do
 local before=full()
 local text=Save.pack(before)
 local world,own=M.split(before)
 assert(Save.pack(before)==text,"split changed its input")
 assert(world.save=="0000ABCD" and world.jobs and world.jobDay and world.wr06Seen and world.vk02Seen and not world.trust)
 assert(own.trust==45 and own.somethingNew and not own.jobs and not own.save and not own.jobDay)
 local back=M.unite(world,own)
 assert(Save.pack(back)==text,"round trip")
 same(Core.new("two","0000ABCD",{},back):snapshot(),before)
 own.contacts.Gat=99;assert(before.contacts.Gat==30 and back.contacts.Gat==30)
 assert(not M.split(nil) and not M.split{version=2} and not M.unite(world,nil))
 -- a visit: their city, my people. Then home again.
 local there=M.visit(own,{day=5,seen=1})
 assert(there.save=="coop" and there.trust==45 and there.jobDay==5 and there.wr06Seen and not there.vk02Seen and not there.jobs)
 assert(M.apply(there,{id="p0.1.1",who="Dex",key="job.Dex.club",points=10,money=50000}))
 local _,mine=M.split(there)
 local home=M.unite(world,mine)
 assert(home.contacts.Dex==15 and home.jobDay==700000 and home.jobs.wr02.age==3 and home.save=="0000ABCD")
 assert(Save.unpack(Save.pack(home)))
end
do -- the ledger
 local d=player(5)
 local r={id="p0.1.1",who="Lin",key="dome",points=10,money=0}
 assert(M.apply(d,r) and d.trust==15)
 local ok,why=M.apply(d,r);assert(not ok and why=="paid" and d.trust==15)
 r.id="p0.1.2";local got=M.apply(d,r);assert(got.points==0 and d.trust==15)
 for i=1,300 do M.apply(d,{id="p0.2."..i,who="Gat",key="job.Gat.guns",points=10,money=5}) end
 assert(#d.coopPaid==M.ledger and d.contacts.Gat==15)
 for _,bad in ipairs({{},{id="x"},{id="x",who="Tanya",key="dome",points=1,money=0},{id="x",who="Lin",key="dome",points=1e9,money=0},
  {id="x",who="Lin",key="dome",points=1,money=-5},{id="x",who="Gat",key="dome",points=1,money=0},{id="x",who="Lin",key="wr01",points=1,money=0}}) do
  assert(not M.apply(d,bad))
 end
end
do -- two copies of one record that went different ways
 local base=player(20);base.awards.a=true
 local home,away=player(20),player(20)
 home.awards={a=true,b=true};home.trust=25;home.clock=50;home.seen.x=2
 away.awards={a=true,c=true};away.contacts.Gat=30;away.trust=20;away.clock=90;away.linDebt=100;away.seen.x=1
 away.history={{who="Gat",id="z",text="yo"}}
 local once=M.merge(home,away,base)
 assert(once.trust==25 and once.contacts.Gat==30 and once.awards.a and once.awards.b and once.awards.c)
 assert(once.seen.x==2 and once.clock==90 and once.linDebt==100 and #once.history==1)
 same(M.merge(once,away,base),once,"merged twice");same(M.merge(once,home,base),once)
 -- both earned with the same person: both count, and still only once
 away.trust=30;once=M.merge(home,away,base);assert(once.trust==35)
 same(M.merge(once,away,base),once)
 -- without the common start nothing is added up, and nothing goes down
 assert(M.merge(home,away).trust==30 and M.merge(away,home).trust==30)
 -- a paid debt stays paid when the newer copy says so
 home.linDebt=500;away.linDebt=nil;assert(M.merge(home,away,base).linDebt==nil)
 same(M.merge(home,home,home),home)
end

-- ------------------------------------------------------------ the host's world
do
 local ids={"wr01","tss01","vk02"}
 local state={wr01={false,true},tss01={true,true},vk02={false,false}}
 local net=lobby(3)
 local marks,sum=M.marks(ids,function(id) return table.unpack(state[id]) end)
 assert(marks=="203" or #marks==3)
 assert(net.s[0]:setWorld{day=9,seen=2,sum=sum,marks=marks} and not net.s[1]:setWorld{day=9,seen=0,sum=sum,marks=marks})
 net:run(4)
 for i=1,2 do
  local w=net.s[i].world
  assert(w and w.day==9 and w.seen==2)
  local flags=M.flags({"vk02","wr01","tss01"},w)
  assert(flags("tss01")==true and select(2,flags("wr01"))==true and flags("wr01")==false and flags("vk02")==false and flags("none")==nil)
  assert(not M.flags({"tss01"},w),"another mission table")
 end
 local ok=net.s[2]:receive(1,M.encode{kind="world",epoch=1001,seq=600,mid="-",rev=99,day=1,seen=0,sum=1,marks="0"})
 assert(not ok and net.s[2].world.day==9)
end
-- Errands that need the host's city (walls, a parked car, the next mission) stay with the host's world. What a person
-- was told, given or answered goes with the player.
do
 local S=require("inner_shared")
 local d={version=1,save="x",trust=5,history={},awards={},tagJob={n=2},tagWalls={["a"]=1},tagOff={["b"]=1},tagNext=5,theftJob={kind="pick"},theftNext=9,brief={["vk03"]=1},
  lead={who="Dex"},gifts={{who="Lin"}},yarns={["Dex.chess"]=1},town={["Lin.docks"]={n=1,at=2}},contacts={Dex=4}}
 local w,p=S.split(d)
 for _,k in ipairs({"tagJob","tagWalls","tagOff","tagNext","theftJob","theftNext","brief","lead"}) do assert(w[k]~=nil and p[k]==nil,k.." belongs to the host's world") end
 for _,k in ipairs({"trust","gifts","yarns","town","contacts"}) do assert(p[k]~=nil and w[k]==nil,k.." goes with the player") end
 local back=S.unite(w,p)
 for k in pairs(d) do assert(back[k]~=nil,k.." got lost") end
 local visit=S.visit(p,{day=1,seen=0});assert(visit.tagJob==nil and visit.gifts[1].who=="Lin")
end
print("IC shared: missions, lossy channel, migration, records and fuzz OK")
do
 local T=require("inner_team")
 local count=0
 for name,events in pairs(require("inner_team_words")) do
  local net=lobby(3);net:run(4)
  local a,b,c=net.s[0],net.s[1],net.s[2]
  assert(a:offer{kind="favor",who=name,title="job."..name..".test"})
  net:run(3)
  assert(b:join(a.v.mid));net:run(3)
  a:update{stage="active"};net:run(1)
  local e={peer=1,id=1,confirmed=true,eligible=true,mid=a.v.mid,term=a.v.term,event="crew"}
  assert(not T.react(b,e))
  assert(T.react(a,e));net:run(.5)
  assert(T.read(a,1,true)==T.read(b,1,true) and T.read(a,1,true))
  assert(not T.read(c,1,true) and not T.read(b,1,false))
  for event,row in pairs(events) do
   if event~="repair" then
    local last
    for i=1,2 do
     net:run(26);assert(not T.read(b,3,true))
     e.event,e.id=event,e.id+1
     assert(T.react(a,e));net:run(.5)
     local low,high=T.read(b,1,true),T.read(b,4,true)
     assert(low and high and low~=high and high~=last and low==T.read(a,1,true))
     last=high
     assert(not T.react(a,e))
    end
    count=count+#row
   end
  end
  net:run(26);e.id=e.id+1
  net:gone(1);assert(not T.react(a,e))
  a:finish("failed");assert(not T.read(a,2,true))
 end
 assert(count==64,count)
end
