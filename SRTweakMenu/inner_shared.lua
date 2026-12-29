-- Pure offline protocol. No loader callbacks, player files or native operations.
local M={limit=512,tries=6,silence=10,hold=30,ledger=128,kinds={}}
local function copy(t)
 if type(t)~="table" then return t end
 local r={};for k,v in pairs(t) do r[k]=copy(v) end;return r
end
local function int(x,a,b) return math.type(x)=="integer" and x>=a and x<=b end
local function token(x,n) return type(x)=="string" and #x<=n and x:match("^[%w_.%-]+$") end
local function contains(t,x) for i,v in ipairs(t) do if v==x then return i end end end
local worldKeys={save=true,jobs=true,jobDay=true,wr06Seen=true,vk02Seen=true,
 -- 2.6.180: errands that need the host's own city, and what was asked about the host's next mission.
 tagJob=true,tagWalls=true,tagOff=true,tagNext=true,theftJob=true,theftNext=true,brief=true,lead=true}
function M.split(d)
 if type(d)~="table" or d.version~=1 then return end
 local w,p={},{}
 for k,v in pairs(d) do local dst=worldKeys[k] and w or p;dst[k]=copy(v) end
 return w,p
end
function M.unite(w,p)
 if not w or not p or p.version~=1 then return end
 local d=copy(p);for k in pairs(worldKeys) do d[k]=copy(w[k]) end;return d
end
function M.visit(p,w)
 return M.unite({save="coop",jobDay=w.day,wr06Seen=w.seen&1~=0,vk02Seen=w.seen&2~=0},p)
end
local names={Lin=true,Gat=true,Troy=true,Dex=true,Julius=true,Aisha=true}
local function valid(r)
 return names[r.who] and token(r.key,48) and int(r.points,0,20) and int(r.money,0,2000000) and
 (r.key=="dome" and r.who=="Lin" or r.key=="ride."..r.who or r.key:match("^job%."..r.who.."%.[%w_]+$"))
end
function M.apply(d,r)
 if not token(r.id,48) or not valid(r) then return end
 local log=d.coopPaid or {}
 if contains(log,r.id) then return nil,"paid" end
 log[#log+1]=r.id;if #log>M.ledger then table.remove(log,1) end;d.coopPaid=log
 local first=not d.awards[r.key]
 local pts=first and r.points or 0
 d.awards[r.key]=true
 if r.who=="Lin" then d.trust=d.trust+pts else
  d.contacts=d.contacts or {};d.contacts[r.who]=(d.contacts[r.who] or 0)+pts
 end
 local job=r.key:match("^job%.(.+)")
 if job then d.jobDone=d.jobDone or {};d.jobDone[job]=(d.jobDone[job] or 0)+1 end
 return {kind="reward",money=first and r.money or r.money*3//5,points=pts,who=r.who,id=r.id}
end
function M.merge(a,b,base)
 local d=copy(a)
 local function gain(x,y,z)
  if not z or not y or not x or x==y or x==z or y==z then return math.max(x or 0,y or 0) end
  return x+math.max(0,y-z)
 end
 local Save=require("inner_save")
 local id
 if base then
  id=Save.pack({trust=b.trust,contacts=b.contacts,clock=b.clock,awards=b.awards,linDebt=b.linDebt,seen=b.seen})
  if Save.pack(a)==Save.pack(b) or a.coopMerge==id then return d end
 end
 d.trust=gain(a.trust,b.trust,base and base.trust)
 d.clock=math.max(a.clock,b.clock)
 for _,k in ipairs({"contacts","seen","awards","jobDone"}) do
  for name,v in pairs(b[k] or {}) do
   d[k]=d[k] or {}
   if k=="contacts" then d[k][name]=gain(d[k][name],v,base and base.contacts and base.contacts[name])
   elseif type(v)=="number" then d[k][name]=math.max(d[k][name] or 0,v)
   else d[k][name]=d[k][name] or v end
  end
 end
 if b.clock>a.clock then d.linDebt=b.linDebt end
 local ids={}
 for _,v in ipairs(d.history) do ids[v.id]=true end
 for _,v in ipairs(b.history) do if not ids[v.id] then d.history[#d.history+1]=copy(v) end end
 if id and Save.pack(d)~=Save.pack(a) then d.coopMerge=id end
 return d
end
function M.marks(ids,read)
 local t=copy(ids);table.sort(t)
 local sum,out=0,{}
 for i,k in ipairs(t) do
  for c in (k.."|"):gmatch(".") do sum=(sum*33+c:byte())&0xffffffff end
  local a,b=read(k);out[i]=(a and 1 or 0)+(b and 2 or 0)
 end
 return table.concat(out),sum
end
function M.flags(ids,w)
 local _,sum=M.marks(ids,function() end)
 if sum~=w.sum or #ids~=#w.marks then return end
 local t=copy(ids);table.sort(t)
 return function(k) local i=contains(t,k);if i then local v=tonumber(w.marks:sub(i,i));return v&1~=0,v&2~=0 end end
end
function M.cap(kind,seats,count)
 if kind=="cruise" then return math.min(3,math.max(1,(seats or 2)-1)) end
 if kind=="event" then return math.min(12,count or 4) end
 if kind=="favor" or kind=="fight" then return 4 end
end
local schema={
 hello="pid heard",offer="what who title cap count open back",join="pid",leave="",bye="why",ack="of",
 state="term rev stage score timer objective cap members",line="n who key",bonus="n key points",
 choice="op n mode options value left key",result="outcome",reward="who key points money",world="rev day seen sum marks"}
local bounds={epoch=0xffffffff,seq=0xffffffff,heard=1,cap=12,count=12,open=1,back=1,of=0xffffffff,term=9999,
 rev=0xffffffff,score=100,timer=5999,n=99999,points=100,options=4,value=4,left=600,money=2000000,day=999999,seen=3,sum=0xffffffff}
for k,v in pairs(schema) do
 M.kinds[#M.kinds+1]=k
 local keys={}
 for name in ("epoch seq mid "..v):gmatch("%w+") do keys[#keys+1]=name end
 schema[k]=keys
end
function M.encode(m)
 if type(m)~="table" or not schema[m.kind] then return end
 local t={"IC",1,m.kind}
 for _,k in ipairs(schema[m.kind]) do
  local v=m[k]
  if v==nil and (k=="mid" or k=="score" or k=="timer" or k=="objective") then v="-"
  elseif bounds[k] then
   if not int(v,k=="points" and -100 or 0,bounds[k]) then return end
  elseif not token(v,k=="marks" and 100 or k=="pid" and 24 or 48) then return
  elseif k=="marks" and v:find("[^0-3]") then return
  elseif k=="members" and (v:find("[^%d.]") or v:find("%.%.") or v:find("^%.") or v:find("%.$")) then return end
  if k=="members" then
   local seen={}
   for id in v:gmatch("%d+") do
    local j=tonumber(id)
    if not int(j,0,11) or seen[j] or tostring(j)~=id then return end
    seen[j]=true
   end
  end
  t[#t+1]=v
 end
 return table.concat(t,"|")
end
function M.decode(text)
 if type(text)~="string" or #text>M.limit then return end
 local t={}
 for v in text:gmatch("[^|]+") do t[#t+1]=v end
 local keys=schema[t[3]]
 if not keys or #t~=#keys+3 then return end
 local m={kind=t[3]}
 for i,k in ipairs(keys) do
  local v=t[i+3]
  if bounds[k] then v=tonumber(v) end
  m[k]=v
 end
 if M.encode(m)==text then return m end
end
local S={}
S.__index=S
function M.new(o)
 return setmetatable({peer=o.peer,pid=o.pid,epoch=o.epoch,record=o.record,now=o.now,host=o.host,peers={},seq=0,
  pending={},wire={},log={},closed={},serial=0,beat=0,remote={},away={}},S)
end
function S:out() local t=self.wire;self.wire={};return t end
function S:events() local t=self.log;self.log={};return t end
function S:event(kind,why) self.log[#self.log+1]={kind=kind,why=why};return self.log[#self.log] end
function S:peerJoined(i)
 self.peers[i]={tries=0,seen={},last=self.now,next=0}
end
function S:send(i,data,reliable)
 self.seq=self.seq+1
 local m=copy(data)
 m.seq,m.epoch,m.mid=self.seq,self.epoch,m.mid or (self.v and self.v.mid)
 local text=M.encode(m)
 if not text then return end
 local wire={to=i,text=text}
 self.wire[#self.wire+1]=wire
 if reliable then self.pending[#self.pending+1]={wire=wire,seq=m.seq,next=self.now+.3,untilAt=self.now+6} end
 return true
end
function S:each(m)
 for _,i in ipairs(self.v.members) do if i~=self.peer then self:send(i,m,true) end end
end
function S:owner() return self.v and self.v.owner==self.peer end
function S:view(i)
 if i and i~=self.peer then return copy(self.remote[i]) end
 local v=copy(self.v)
 if v and v.deadline then v.timer=math.max(0,math.ceil(v.deadline-self.now));v.clock=string.format("%d:%02d",v.timer//60,v.timer%60) end
 return v
end
function S:offered() return self.v and self.v.role=="offer" and {self:view()} or {} end
function S:offer(o)
 if self.v and (self.v.role~="offer" or self.v.who==o.who) then return nil,"busy" end
 for _,v in pairs(self.remote) do if v.who==o.who then return nil,"busy" end end
 local cap=M.cap(o.kind,o.seats,o.count)
 if not cap or cap<2 then return nil,"no room" end
 self.serial=self.serial+1
 self.v={mid=self.pid.."."..self.epoch.."."..self.serial,owner=self.peer,role="owner",cap=cap,what=o.kind,
  who=o.who,title=o.title,members={self.peer},stage="offered",term=1,rev=0}
 self.away={};self.beat=0;return true
end
function S:join(mid)
 local v=self.v
 if not v or v.mid~=mid or v.role~="offer" then return end
 v.joining=true
 return self:send(v.owner,{kind="join",pid=self.pid},true)
end
function S:leave()
 if not self.v or self:owner() then return end
 self:send(self.v.owner,{kind="leave"},true);self.v=nil;return true
end
function S:drop(i,why)
 local v=self.v
 local k=contains(v.members,i)
 if not k then return end
 table.remove(v.members,k)
 if why=="dropped" then self.away[self.peers[i].pid]=self.now+M.hold end
 self:event(why)
end
function S:lost()
 local v=self.v
 if v.role=="member" then self:event("end","owner lost");self.resume=v.mid end
 self.v=nil
end
function S:peerLeft(i)
 self.remote[i]=nil
 if self:owner() then self:drop(i,"dropped") elseif self.v and self.v.owner==i then self:lost() end
 self.remote[i],self.peers[i]=nil,nil
 for k=#self.pending,1,-1 do if self.pending[k].wire.to==i then table.remove(self.pending,k) end end
end
function S:hostMoved(old,new)
 self.host=new;self.world=nil
 local v=self.v
 if v and v.owner==old and contains(v.members,new) then
  v.owner,v.term,v.rev=new,v.term+1,0
  for _,j in ipairs(v.members) do if self.peers[j] then self.peers[j].last=self.now end end
  if new==self.peer then v.role="owner";self:event("adopt") end
 end
end
function S:update(o)
 if not self:owner() then return end
 local v=self.v
 v.stage=o.stage or v.stage;v.objective=o.objective or v.objective;v.score=o.score or v.score
 if o.timer then v.deadline=self.now+o.timer end
 self.beat=0;return true
end
function S:line(who,key)
 if not self:owner() then return end
 self:each{kind="line",n=self.seq+1,who=who,key=key};return true
end
function S:bonus(key,points)
 if not self:owner() then return end
 self:each{kind="bonus",n=self.seq+1,key=key,points=points};return true
end
function S:ask(o)
 if not self:owner() or self.v.choice then return end
 local q={kind="choice",op="ask",n=self.seq+1,mode=o.mode,options=o.options,value=0,left=o.seconds,key=o.key}
 self:each(q);q.mine=true;self.v.choice=q;self.v.timeout=self.now+o.seconds;self.v.votes={}
 return true
end
function S:answer(q)
 local e=self:event("choice");e.key,e.value=q.key,q.value
 self.v.choice=nil;self.v.answered=q.n
end
function S:pick(n)
 local q=self.v and self.v.choice
 if not q or not int(n,1,q.options) then return end
 if self:owner() then self.v.votes[self.peer]=n
 elseif q.mode=="owner" then return nil,"owner decides"
 else local m=copy(q);m.op,m.value="pick",n;self:send(self.v.owner,m,true) end
 return true
end
function S:resolve()
 local v=self.v
 local q=v.choice
 local tally,total={},0
 for _,i in ipairs(v.members) do
  local n=v.votes[i]
  if n then tally[n]=(tally[n] or 0)+1;total=total+1 end
 end
 if self.now<v.timeout and total<(q.mode=="owner" and 1 or #v.members) then return end
 q.value=v.votes[self.peer] or 0
 for i=1,q.options do if (tally[i] or 0)>(tally[q.value] or 0) then q.value=i end end
 q.op="done";self:each(q);self:answer(q)
end
function S:pay(mid,r)
 r.id=mid
 local e=M.apply(self.record,r)
 if e then self.log[#self.log+1]=e end
end
function S:finish(why,prize)
 if not self:owner() then return end
 local v=self.v
 if why=="complete" and not prize then return end
 if prize and why=="complete" then
  if not valid(prize) or prize.who~=v.who or prize.key~=v.title then return end
  local m=copy(prize);m.kind="reward";self:each(m);self:pay(v.mid,m)
 end
 self:each{kind="result",outcome=why}
 self:event("end",why);self.v=nil;return true
end
function S:setWorld(w)
 if self.host~=self.peer then return end
 local rev=self.world and self.world.rev or 0
 self.world=copy(w);self.world.kind="world";self.world.rev=rev+1
 return true
end
function S:tick(now)
 local dt=now-self.now;self.now=now
 for j=#self.pending,1,-1 do
  local a=self.pending[j]
  if now>a.untilAt then table.remove(self.pending,j)
  elseif now>=a.next then self.wire[#self.wire+1]=a.wire;a.next=now+.35 end
 end
 local v=self.v
 if v then
  for _,key in ipairs({"line","bonus"}) do if v[key] and v[key].expires<now then v[key]=nil end end
  if self:owner() and v.choice then self:resolve() end
 end
 local pulse=now>=self.beat
 if pulse then self.beat=now+.45 end
 for i,p in pairs(self.peers) do
  if dt>3 then p.last=now end
  if not p.pid then
   if p.tries<M.tries and now>=p.next then
    p.tries=p.tries+1;p.next=now+.5;self:send(i,{kind="hello",pid=self.pid,heard=0})
   end
  elseif pulse then
   if self.host==self.peer and self.world then self:send(i,self.world) end
   if self:owner() then
    if now-p.last>M.silence then self:drop(i,"dropped") end
    if contains(v.members,i) then
     v.rev=v.rev+1
     self:send(i,{kind="state",term=v.term,rev=v.rev,stage=v.stage,score=v.score and math.floor(v.score),
      timer=self:view().timer,objective=v.objective,cap=v.cap,members=table.concat(v.members,".")})
    else
     local back=(self.away[p.pid] or 0)>now
     self:send(i,{kind="offer",what=v.what,who=v.who,title=v.title,cap=v.cap,count=#v.members,
      open=(v.stage=="offered" or back) and 1 or 0,back=back and 1 or 0})
    end
   elseif self.v and self.v.owner==i and now-p.last>M.silence then self:lost() end
  end
 end
end
function S:receive(i,text)
 if not int(i,0,11) or i==self.peer then return end
 local p=self.peers[i]
 if type(text)=="string" and text:match("^IC|%d+|hello|") and not text:match("^IC|1|") then
  if p and not p.version then p.version=true;self:event("version") end
  return nil,"version"
 end
 local m=M.decode(text)
 if not m then return end
 local k=m.kind
 if k=="hello" then
  for j,a in pairs(self.peers) do if j~=i and a.pid==m.pid then return nil,"name taken" end end
  if not p or m.pid==self.pid or p.pid and (p.pid~=m.pid or p.epoch~=m.epoch) then return end
  p.pid,p.epoch,p.last=m.pid,m.epoch,self.now
  if m.heard==0 then self:send(i,{kind="hello",pid=self.pid,heard=1}) end
  return true
 end
 if not p or not p.pid or p.epoch~=m.epoch then return nil,"no hello" end
 if k=="ack" then
  for j,a in ipairs(self.pending) do if a.seq==m.of and a.wire.to==i then table.remove(self.pending,j);break end end
  p.last=self.now;return true
 end
 self:send(i,{kind="ack",of=m.seq,mid=m.mid})
 local idx=m.seq%128
 if (p.seen[idx] or -1)>=m.seq then return end
 p.seen[idx]=m.seq
 p.last=self.now
 if k=="world" then
  if i~=self.host or self.world and self.world.rev>=m.rev then return end
  self.world=m;return true
 end
 local v=self.v
 if k=="offer" then
  if self.closed[m.mid] or m.seq<=(p.offer or 0) or not names[m.who] then return end
  p.offer=m.seq
  if v and v.mid==m.mid and (v.role=="member" or v.joining) then return end
  self.remote[i]=m
  if self:owner() and v.who==m.who and i<self.peer then self:event("end","taken");self.v=nil;v=nil end
  if v and v.role~="offer" then return end
  if m.open==0 then if v and v.mid==m.mid then self.v=nil end;return end
  m.owner,m.role,m.members,m.back,m.rev,m.term=i,"offer",{i},m.back==1,0,1
  self.v=copy(m)
  if self.resume==m.mid and m.back then self:join(m.mid) end
  return true
 end
 if not v or v.mid~=m.mid then return end
 if self:owner() then
  local pos=contains(v.members,i)
  if k=="choice" and pos and v.choice and m.op=="pick" and v.choice.mode=="vote" and m.n==v.choice.n
   and int(m.value,1,v.choice.options) then v.votes[i]=m.value;return true end
  if m.seq<=(p.action or 0) then return end
  if k=="leave" then p.action=m.seq;self:drop(i,"left");return true end
  if k~="join" or m.pid~=p.pid or pos then return end
  p.action=m.seq
  if v.stage~="offered" and (self.away[p.pid] or 0)<=self.now then return end
  if #v.members>=v.cap then self:send(i,{kind="bye",why="full"},true);return end
  self.away[p.pid]=nil;v.members[#v.members+1]=i;return true
 end
 if v.owner~=i then return end
 if k=="bye" and v.joining then v.joining=nil;self:event("refused",m.why);return true end
 if k=="state" then
  if m.term~=v.term or m.rev<=v.rev or m.cap~=v.cap or v.role~="member" and not v.joining then return end
  local members={}
  for n in m.members:gmatch("%d+") do
   local j=tonumber(n)
   if not int(j,0,11) or contains(members,j) then return end
   members[#members+1]=j
  end
  if #members>v.cap or not contains(members,i) or not contains(members,self.peer) then return end
  if self.resume==v.mid then self:event("back");self.resume=nil end
  v.role,v.joining,v.members,v.rev="member",nil,members,m.rev
  v.stage,v.score,v.objective,v.deadline=m.stage,m.score,m.objective,m.timer and self.now+m.timer
  return true
 end
 if v.role~="member" then return end
 if k=="choice" then
  if m.n<=(v.answered or 0) or v.choice and m.n<v.choice.n then return end
  if m.op=="done" then self:answer(m)
  elseif m.op=="ask" then m.mine=m.mode=="vote";v.choice=m else return end
 elseif k=="line" or k=="bonus" then
  if v[k] and v[k].n>=m.n then return end
  m.expires=self.now+3;v[k]=m
 elseif k=="reward" then
  if not valid(m) or m.who~=v.who or m.key~=v.title then return end
  v.prize=m
 elseif k=="result" then v.final=m.outcome
 else return end
 if v.final and (v.final~="complete" or v.prize) then
  if v.final=="complete" then self:pay(v.mid,v.prize) end
  self:event("end",v.final);self.closed[v.mid]=true;self.v=nil;self.remote[i]=nil
 end
 return true
end
return M
