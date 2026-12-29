-- Mission outcomes, the retry decision and recovery talks for all six contacts.
-- Every case states the exact number of new messages, who spoke, which attempt
-- they mean, and that failing or cancelling never moves trust.
package.path="SRTweakMenu/?.lua;"..package.path
local C,P,X=require("inner_circle"),require("inner_progress"),require("inner_exits")
local V=require("inner_variants")
local failed,checks={},0
local function check(name,fn)
 checks=checks+1
 local ok,err=pcall(fn)
 if not ok then failed[#failed+1]=name;print("FAIL "..name..": "..tostring(err)) end
end
local function world()
 local w={single=true,free=true,paused=false,replay=false,forced=false,tss01="complete",control=true,
  julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",vk02="unstarted",
  vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,known={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w[n:lower().."Informed"]=true end
 return w
end
local made=0
local function fresh(w,level)
 made=made+1
 local s=C.new("run"..made,"save",{storySeed=7})
 s:sync(w)
 local x=({0,30,75,100})[level or 1]
 s.data.trust,s.data.finale=x,level==4
 s.data.contacts,s.data.finales={},{}
 for _,n in ipairs(P.names) do s.data.contacts[n]=x;s.data.finales[n]=level==4 end
 return s
end
-- One mission per contact: a failure they may comment on, and one they finish.
local mission={
 Julius={"tss02","tss02_abandon_julius","tss02"},Lin={"wr01","wr01_truck_destroyed","wr04"},
 Gat={"vk01","vk01_fail_too_close","vk01"},Dex={"lc02","lc02_fail_truck","lc02"},
 Troy={"lc02","lc02_abandon","wr02"},Aisha={"vk02","vk02_fail_car_destroyed","vk02"}}
-- Watches one session. new() returns the messages added since the last look.
local function watch(s,name)
 local n,trust=#s.data.history,P.pointsFor(s,name)
 return function(count,attempt,why)
  local got=#s.data.history-n
  assert(got==count,(why or "").." expected "..count.." new, got "..got)
  for i=n+1,#s.data.history do
   local h=s.data.history[i]
   assert(h.who==name or h.who=="Playa",(why or "").." wrong speaker "..h.who)
   assert(h.attempt==attempt,(why or "").." wrong attempt "..tostring(h.attempt).." for "..h.id)
  end
  n=#s.data.history
  assert(P.pointsFor(s,name)==trust,(why or "").." trust moved")
 end
end
local function idle(s)
 assert(s.phase=="idle" and not s.result and not s.token and not s.checkin and not s.attempt,"left something behind: "..s.phase)
end
local function fail(s,w,name,condition)
 local t=assert(P.start(s,w,mission[name][1]))
 assert(P.finish(s,w,t,"failed",mission[name][2],condition or "alive",name))
 return t
end

for _,name in ipairs(P.names) do
 local id=mission[name][1]
 for level=1,4 do
  check(name.." L"..level.." free roam before the choice, then declined",function()
   local w=world();local s=fresh(w,level);local see=watch(s,name)
   local t=fail(s,w,name)
   w.free=true
   for _=1,20 do assert(not P.tick(s,w,nil,nil,.5)) end
   assert(not P.resume(s,w));see(0,t,"waiting")
   assert(P.decline(s,t),"lost the pending retry decision")
   assert(not P.decline(s,t),"declined twice")
   local text=assert(P.tick(s,w,nil,nil,.1),"no answer to the decline")
   assert(text==s.data.history[#s.data.history].text);see(1,t,"declined")
   for _=1,5 do assert(not P.tick(s,w,nil,nil,.1)) end
   see(0,t,"afterwards");idle(s)
  end)
 end
 check(name.." immediate retry is silent and ends the old attempt",function()
  local w=world();local s=fresh(w);local see=watch(s,name)
  local old=fail(s,w,name)
  w.free=true;P.tick(s,w,nil,nil,.1)
  local new=assert(P.start(s,w,id))
  assert(new~=old and not s.result)
  assert(not P.decline(s,old) and not P.condition(s,old,"hospital") and not P.finish(s,w,old,"failed"))
  assert(P.finish(s,w,new,"failed",mission[name][2],"alive",name))
  w.free=true;assert(not P.tick(s,w));see(0,nil,"retried")
  assert(P.decline(s,new) and P.tick(s,w));see(1,new,"second attempt")
  idle(s)
 end)
 check(name.." declined, then retried before anyone spoke",function()
  local w=world();local s=fresh(w);local see=watch(s,name)
  local t=fail(s,w,name);assert(P.decline(s,t))
  assert(P.start(s,w,id));w.free=true
  assert(not P.tick(s,w));see(0)
 end)
 check(name.." success followed by a separate death",function()
  local w=world();w.gatRecovered=true;local s=fresh(w)
  local done=mission[name][3]
  local n,trust=#s.data.history,P.pointsFor(s,name)
  local t=assert(P.start(s,w,done));assert(P.finish(s,w,t,"complete"))
  assert(not P.condition(s,t,"hospital"),"a finished mission took the blame for a death")
  w.free=true;w.recovering=true;assert(not P.tick(s,w,nil,nil,.1))
  w.recovering=false;assert(P.tick(s,w,nil,nil,.1))
  assert(not P.condition(s,t,"hospital") and not P.tick(s,w,nil,nil,.1))
  assert(#s.data.history==n+1)
  local h=s.data.history[n+1]
  assert(h.who==name and h.id==done..".done" and h.attempt==t,"attempt "..tostring(h.attempt))
  assert(P.pointsFor(s,name)==trust+require("inner_trust").gain(name,trust,10) and s.phase=="idle","trust "..P.pointsFor(s,name)-trust)
 end)
 for _,condition in ipairs({"hospital","arrest"}) do
  for level=1,4 do
   check(name.." L"..level.." failed, duplicate "..condition.." signals, one check-in",function()
    local w=world();local s=fresh(w,level);local see=watch(s,name)
    local t=fail(s,w,name)
    assert(P.condition(s,t,condition))
    for _=1,3 do
     assert(not P.condition(s,t,"hospital") and not P.condition(s,t,"arrest"))
     assert(not P.finish(s,w,t,"failed",mission[name][2],condition,name))
     s:signal(t,condition)
    end
    assert(P.decline(s,t))
    w.free,w.recovering=true,true;assert(not P.tick(s,w,nil,nil,.1));see(0)
    w.recovering=false;assert(P.tick(s,w,nil,nil,.1));see(1,t,"check-in")
    assert(s.data.history[#s.data.history].id:find(condition,1,true),"wrong kind of check-in")
    assert(not P.condition(s,t,condition) and not P.tick(s,w,nil,nil,.1));see(0)
    local button=s.token
    assert(s.phase=="checkin" and button~=t,"input needs its own token")
    assert(not s:reply(w,"reassure",t),"the attempt is not a button")
    assert(s:reply(w,level%2==0 and "later" or "reassure",button) and not s:reply(w,"later",button))
    see(2,t,"reply");idle(s)
   end)
  end
 end
 check(name.." starting a mission ends the check-in",function()
  local w=world();local s=fresh(w);local see=watch(s,name)
  local t=fail(s,w,name,"hospital");P.decline(s,t);w.free=true
  assert(P.tick(s,w));see(1,t);local button=s.token
  assert(P.start(s,w,id));assert(not s:reply(w,"reassure",button));see(0)
 end)
 check(name.." cannot be reached",function()
  for _,field in ipairs({"known","informed"}) do
   local w=world();local s=fresh(w);local see=watch(s,name)
   local t=fail(s,w,name);P.decline(s,t);w.free=true
   if field=="known" then w.known[name]=false else w[name:lower().."Informed"]=false end
   assert(not P.tick(s,w,nil,nil,.1));see(0)
   w.known[name]=true;w[name:lower().."Informed"]=true
   assert(not P.tick(s,w,nil,nil,.1));see(0);idle(s)
  end
 end)
 check(name.." waits out a pause",function()
  local w=world();local s=fresh(w);local see=watch(s,name)
  local t=fail(s,w,name);w.free=true;w.paused=true
  for _=1,400 do assert(not P.tick(s,w,nil,nil,1)) end
  assert(P.decline(s,t),"the pause used up the choice")
  assert(not P.tick(s,w,nil,nil,1));see(0)
  w.paused=false;assert(P.tick(s,w,nil,nil,1));see(1,t)
 end)
 for _,how in ipairs({"replay","loading","multiplayer","cleanup","session"}) do
  for _,declined in ipairs({false,true}) do
   check(name.." "..how.." ends a "..(declined and "declined" or "pending").." retry",function()
    local w=world();local s=fresh(w);local see=watch(s,name)
    local t=fail(s,w,name)
    if declined then P.decline(s,t) else w.free=true;P.tick(s,w) end
    w.free=true
    if how=="replay" then w.replay=true;P.tick(s,w);w.replay=false
    elseif how=="loading" then w.loading=true;P.tick(s,w);w.loading=false
    elseif how=="multiplayer" then w.single=false;P.tick(s,w);w.single=true
    elseif how=="cleanup" then s:stop("manual")
    else s=C.new("next"..made,"save",{},s:snapshot());see=watch(s,name) end
    assert(not s.result and not P.decline(s,t) and not P.tick(s,w));see(0);idle(s)
   end)
  end
 end
end

check("another mission replaces a pending retry",function()
 for _,id in ipairs({"wr02","not_tracked"}) do
  local w=world();local s=fresh(w);local see=watch(s,"Lin")
  local t=fail(s,w,"Lin");w.free=true;P.tick(s,w)
  P.start(s,w,id)
  assert(not s.result and not P.decline(s,t),id);see(0)
 end
end)
check("an untracked mission does not swallow a finished one",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01");P.finish(s,w,t,"complete")
 P.start(s,w,"not_tracked");w.free=true
 assert(P.tick(s,w) and s.data.trust==18)
end)
check("a lost decision never keeps the phone busy",function()
 local w=world();local s=fresh(w);local see=watch(s,"Lin")
 local t=fail(s,w,"Lin");w.free=true
 local waited=0
 while s.result and waited<1000 do assert(not P.tick(s,w,nil,nil,1));waited=waited+1 end
 assert(waited>=60 and waited<=120,"waited "..waited)
 see(0);idle(s);assert(not P.decline(s,t))
 assert(P.open(s,w,"Gat","talk.good"),"still busy")
end)
check("a recovery that never ends does not keep the phone busy",function()
 local w=world();local s=fresh(w)
 local t=fail(s,w,"Lin","hospital");P.decline(s,t);w.free,w.recovering=true,true
 for _=1,200 do assert(not P.tick(s,w,nil,nil,1)) end
 assert(not s.result,"held for good")
end)
check("only free roam runs the wait down",function()
 local w=world();local s=fresh(w)
 local t=fail(s,w,"Lin")
 for _=1,300 do P.tick(s,w,nil,nil,1) end
 w.free,w.forced=true,true
 for _=1,300 do P.tick(s,w,nil,nil,1) end
 w.forced=false
 assert(P.decline(s,t) and P.tick(s,w,nil,nil,1),"the retry screen timed out")
end)
check("a broken clock ends the wait quietly",function()
 for _,bad in ipairs({-1,0/0}) do
  local w=world();local s=fresh(w);local see=watch(s,"Lin")
  fail(s,w,"Lin");w.free=true;P.tick(s,w,nil,nil,bad)
  assert(not s.result,tostring(bad));see(0)
 end
end)
check("a death after free roam returns is not the mission's",function()
 local w=world();local s=fresh(w);local see=watch(s,"Lin")
 local t=fail(s,w,"Lin")
 w.free,w.recovering=true,true;P.tick(s,w,nil,nil,.1)
 assert(P.condition(s,t,"hospital"),"a late confirmation during recovery was refused")
 t=fail(s,w,"Lin");w.free,w.recovering=true,false
 P.tick(s,w,nil,nil,.1)
 assert(not P.condition(s,t,"hospital"),"blamed the mission")
 assert(P.decline(s,t) and P.tick(s,w));see(1,t)
 assert(s.data.history[#s.data.history].id:match("^fail%.") and s.phase=="idle")
end)
check("nobody speaks over an undecided retry",function()
 local w=world();w.counts={hijacking=9};w.access,w.car=true,true
 local s=fresh(w,2);s.data.favors={Dex={base=0}}
 local n=#s.data.history
 local t=fail(s,w,"Lin");w.free=true
 local D=require("inner_reminders")
 assert(D.assign(s,w,"job","Gat","mission"))
 for day=1,3 do assert(not P.tick(s,w,day,{job={open=true,actionable=true}},.1)) end
 assert(#s.data.history==n and not P.open(s,w,"Gat","talk.good") and not s:contact(w,false))
 P.decline(s,t);assert(P.tick(s,w,nil,nil,.1) and s.data.history[n+1].attempt==t and #s.data.history==n+1)
end)
check("a save during the wait still keeps the memory",function()
 local store=require("inner_store").new()
 local w=world();local s=fresh(w)
 local t=fail(s,w,"Lin");w.free=true;P.tick(s,w)
 assert(store.put("save","r1",s),"refused over a retry nobody answered")
 P.decline(s,t);assert(not store.put("save","r2",s),"saved over an unread message")
 t=P.start(s,w,"wr01");P.finish(s,w,t,"complete")
 assert(not store.put("save","r3",s),"saved over an unread reward")
end)
check("a ride's check-in keeps the ride's attempt",function()
 local w=world();local s=fresh(w,2);local see=watch(s,"Lin")
 local t=s:begin("driving")
 s:signal(t,"hospital");w.confirmed=true
 P.tick(s,w,nil,nil,.1);see(1,t,"ride")
 assert(s.phase=="checkin" and s.token~=t and s:reply(w,"reassure",s.token));see(2,t,"ride reply");idle(s)
end)

-- Cancelling. Named checkpoints are voluntary exits, anything else says nothing.
local count=0
for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do
 for _,row in ipairs(X.options(id)) do
  local who,reason,result=row[1],row[2],row[3]
  local function run(s,w,condition)
   local t=assert(P.start(s,w,id));assert(P.finish(s,w,t,result,reason,condition or "alive",who))
   assert(P.decline(s,t))
   w.free=true
   return t
  end
  if who~="Lin" or result=="cancelled" then
   for level=1,4 do
    check(reason.." "..who.." L"..level.." new attempts get new lines",function()
     local w=world();local s=fresh(w,level);local see=watch(s,who)
     local heard={}
     for turn=1,4 do
      local t=run(s,w)
      local text=assert(P.tick(s,w,nil,nil,.1),"silent on attempt "..turn);see(1,t)
      assert(#text<=100 and not text:find("[^ -~]"),text)
      heard[turn]=text
      run(s,w);assert(not P.tick(s,w,nil,nil,.1),"nagged straight away");see(0)
      for _=1,X.rest do P.tick(s,w,nil,nil,1) end
      see(0)
     end
     assert(heard[1]~=heard[2] and heard[2]~=heard[3] and heard[1]==heard[3],"no rotation")
     count=count+1
    end)
   end
  end
  if result=="cancelled" then
   for _,condition in ipairs({"hospital","arrest"}) do
    check(reason.." "..who.." cancelled, then "..condition,function()
     local w=world();local s=fresh(w);local see=watch(s,who)
     local t=run(s,w);assert(P.condition(s,t,condition) and not P.condition(s,t,condition))
     w.recovering=true;assert(not P.tick(s,w,nil,nil,.1));see(0)
     w.recovering=false;local text=assert(P.tick(s,w,nil,nil,.1),"no concern");see(1,t)
     assert(s.phase=="checkin" and s.data.history[#s.data.history].id:find(condition,1,true))
     assert(s:reply(w,"reassure",s.token));see(2,t);idle(s)
    end)
   end
   check(reason.." "..who.." technical abort says nothing",function()
    for _,condition in ipairs({"alive","hospital","arrest"}) do
     for _,why in ipairs({"abort","none"}) do
      local w=world();local s=fresh(w);local see=watch(s,who)
      local t=P.start(s,w,id);P.finish(s,w,t,"cancelled",why~="none" and why or nil,condition,who)
      assert(P.decline(s,t))
      w.free=true;assert(not P.tick(s,w,nil,nil,.1));see(0);idle(s)
     end
    end
   end)
  end
 end
end
check("no clock means no second comment",function()
 local w=world();local s=fresh(w)
 for turn=1,3 do
  local t=P.start(s,w,"vk01");P.finish(s,w,t,"cancelled","vk01_follow","alive","Gat");assert(P.decline(s,t));w.free=true
  assert((P.tick(s,w)~=nil)==(turn==1),turn)
 end
end)
check("the rest survives a reload",function()
 local w=world();local s=fresh(w)
 local function cancel()
  local t=P.start(s,w,"vk01");P.finish(s,w,t,"cancelled","vk01_follow","alive","Gat");assert(P.decline(s,t));w.free=true
  return P.tick(s,w,nil,nil,.1)
 end
 local first=assert(cancel())
 s=C.new("later","save",{},s:snapshot());assert(not cancel())
 for _=1,X.rest do P.tick(s,w,nil,nil,1) end
 assert(cancel()~=first)
end)
check("every exit has its own second line at each level",function()
 local seen,n={},0
 for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do
  for _,row in ipairs(X.options(id)) do
   assert(#row[4]==4 and type(row[5])=="table" and #row[5]==4,row[2])
   for _,list in ipairs({row[4],row[5]}) do for _,x in ipairs(list) do
    assert(#x>0 and #x<=100 and not x:find("[^ -~]") and not seen[x],x);seen[x]=true;n=n+1
   end end
  end
 end
 assert(n==136,n);print("     "..n.." exit lines checked")
end)

check("a late decline gets its own full wait",function()
 local w=world();local s=fresh(w);local see=watch(s,"Lin")
 local t=fail(s,w,"Lin");w.free=true
 for _=1,P.hold-10 do P.tick(s,w,nil,nil,1) end
 assert(P.decline(s,t));w.recovering=true
 for _=1,P.hold-10 do assert(not P.tick(s,w,nil,nil,1)) end
 w.recovering=false;assert(P.tick(s,w,nil,nil,1),"the wait before the choice counted");see(1,t)
end)
check("a finished mission outlasts a stuck recovery",function()
 local w=world();local s=fresh(w);local n=#s.data.history
 local t=P.start(s,w,"wr01");P.finish(s,w,t,"complete");w.free,w.recovering=true,true
 local said=0
 for _=1,P.hold*2 do if P.tick(s,w,nil,nil,1) then said=said+1 end end
 assert(said==1 and s.data.trust==18 and #s.data.history==n+1,"reward lost or repeated: "..said)
end)
check("the first mission keeps its attempt",function()
 local w=world();w.tss01="unstarted";w.linIntroduced=false
 local s=C.new("first","save",{storySeed=7});s:sync(w)
 local t=assert(P.start(s,w,"tss01"));assert(P.finish(s,w,t,"complete"));w.free=true
 assert(P.tick(s,w,nil,nil,.1))
 assert(s.data.history[#s.data.history].attempt==t,"attempt "..tostring(s.data.history[#s.data.history].attempt))
end)
check("a pause does not run the rest down",function()
 local w=world();local s=fresh(w)
 local function cancel()
  local t=P.start(s,w,"vk01");P.finish(s,w,t,"cancelled","vk01_follow","alive","Gat");assert(P.decline(s,t));w.free=true
  return P.tick(s,w,nil,nil,.1)
 end
 assert(cancel());w.paused=true
 for _=1,X.rest*2 do P.tick(s,w,nil,nil,1) end
 w.paused=false;assert(not cancel(),"paused time counted")
end)
check("both lines come from the contact's own level",function()
 for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do for _,row in ipairs(X.options(id)) do
  if row[1]~="Lin" or row[3]=="cancelled" then for level=1,4 do
   local w=world();local s=fresh(w,level);local heard={}
   for _=1,2 do
    local t=P.start(s,w,id);P.finish(s,w,t,row[3],row[2],"alive",row[1]);P.decline(s,t);w.free=true
    heard[assert(P.tick(s,w,nil,nil,.1))]=true
    for _=1,X.rest do P.tick(s,w,nil,nil,1) end
   end
   assert(heard[row[4][level]] and heard[row[5][level]],row[2].." "..row[1].." L"..level)
  end end
 end end
end)
check("the exit itself refuses an undecided failure",function()
 local w=world();local s=fresh(w);local see=watch(s,"Gat")
 local t=fail(s,w,"Gat");w.free=true;assert(not X.deliver(s,w,s.result));see(0)
 P.decline(s,t);assert(X.deliver(s,w,s.result));see(1,t)
end)

check("a caller without a clock cannot jam the phone",function()
 for _,dt in ipairs({false,0}) do
  local w=world();local s=fresh(w);local see=watch(s,"Lin")
  fail(s,w,"Lin");w.free=true
  for _=1,P.calls+1 do assert(not P.tick(s,w,nil,nil,dt or nil)) end
  see(0);assert(not s.result and P.open(s,w,"Gat","talk.good"),"still busy")
 end
end)
check("nobody comments on clothes during the choice",function()
 local A=require("inner_style")
 local w=world();w.witness,w.committed="Gat",true
 local s=fresh(w);local look={hair="short",shirt="a"}
 A.observe(s,w,"Gat",look,0);fail(s,w,"Lin");w.free=true;P.tick(s,w,nil,nil,1)
 local n=#s.data.history
 assert(not A.observe(s,w,"Gat",{hair="long",shirt="c"},9999) and #s.data.history==n)
 s:stop("manual")
 assert(A.observe(s,w,"Gat",{hair="long",shirt="c"},19999),"the check proves nothing")
end)
check("a finished mission waits for unknown evidence",function()
 for _,name in ipairs(P.names) do
  local w=world();w.gatRecovered=true;local s=fresh(w);local trust=P.pointsFor(s,name)
  local key=name:lower().."Informed"
  local t=P.start(s,w,mission[name][3]);P.finish(s,w,t,"complete");w.free=true
  w[key]=nil;for _=1,20 do assert(not P.tick(s,w,nil,nil,1)) end
  w[key]=true;assert(P.tick(s,w,nil,nil,1),name.." lost the reward")
  assert(P.pointsFor(s,name)>trust and s.data.history[#s.data.history].attempt==t)
  w=world();s=fresh(w);t=P.start(s,w,mission[name][3]);P.finish(s,w,t,"complete");w.free=true
  w[key]=nil;for _=1,P.hold+2 do P.tick(s,w,nil,nil,1) end;assert(not s.result,name.." jammed")
 end
end)
check("loading does not use up a finished mission",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01");P.finish(s,w,t,"complete");w.free,w.loading=true,true
 assert(not P.resume(s,w));w.loading=false;assert(P.resume(s,w) and s.data.trust==18)
end)
check("multiplayer cannot finish a mission",function()
 local w=world();local s=fresh(w);local t=P.start(s,w,"wr01");w.single=false
 assert(not P.finish(s,w,t,"complete") and w.wr01~="complete")
end)
check("an untracked mission replaces an unread comment",function()
 for _,result in ipairs({"cancelled","failed"}) do
  local w=world();local s=fresh(w);local see=watch(s,"Gat")
  local t=P.start(s,w,"vk01")
  P.finish(s,w,t,result,result=="failed" and "vk01_fail_too_close" or "vk01_follow","alive","Gat");P.decline(s,t)
  P.start(s,w,"not_tracked");w.free=true;assert(not P.tick(s,w,nil,nil,.1));see(0)
 end
end)

check("the next mission keeps a finished one's trust",function()
 for _,name in ipairs(P.names) do for _,heard in ipairs({true,false}) do
  local w=world();w.gatRecovered=true;w[name:lower().."Informed"]=heard;local s=fresh(w)
  local id=mission[name][3];local trust,n=P.pointsFor(s,name),#s.data.history
  local t=P.start(s,w,id);P.finish(s,w,t,"complete")
  local other=id=="wr01" and "lc02" or "wr01"
  t=assert(P.start(s,w,other));P.finish(s,w,t,"cancelled");w.free=true
  assert(not P.tick(s,w,nil,nil,.1) and #s.data.history==n,name.." spoke late")
  assert(P.pointsFor(s,name)==trust+(heard and require("inner_trust").gain(name,trust,10) or 0),name.." trust "..P.pointsFor(s,name)-trust)
 end end
end)
check("someone who did not hear in time never brings it up",function()
 for _,name in ipairs(P.names) do for _,condition in ipairs({"alive","hospital","arrest"}) do
  local key=name:lower().."Informed"
  local w=world();local s=fresh(w);local see=watch(s,name);w[key]=false
  local t=fail(s,w,name,condition);P.decline(s,t);w.free=true;w[key]=true
  assert(not P.tick(s,w,nil,nil,.1),name.." "..condition);see(0);idle(s)
  for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do for _,row in ipairs(X.options(id)) do
   if row[1]==name and row[3]=="cancelled" then
    w=world();s=fresh(w);see=watch(s,name);w[key]=false
    t=P.start(s,w,id);P.finish(s,w,t,"cancelled",row[2],condition,name);assert(P.decline(s,t));w.free=true;w[key]=true
    assert(not P.tick(s,w,nil,nil,.1),name.." "..row[2].." "..condition);see(0);idle(s)
   end
  end end
 end end
end)
check("load, replay, multiplayer, cleanup and a new session end every kind of result",function()
 for _,name in ipairs(P.names) do
  local cases={{mission[name][3],"complete"}}
  for _,id in ipairs({"wr01","tss02","lc02","vk01","vk02"}) do for _,row in ipairs(X.options(id)) do
   if row[1]==name and row[3]=="cancelled" then cases[#cases+1]={id,"cancelled",row[2]} end
  end end
  assert(#cases==3,name.." needs an early and a late exit")
  for _,c in ipairs(cases) do for _,how in ipairs({"loading","replay","multiplayer","cleanup","session"}) do
   local w=world();w.gatRecovered=true;local s=fresh(w);local see=watch(s,name)
   local t=P.start(s,w,c[1]);assert(P.finish(s,w,t,c[2],c[3],"alive",name));w.free=true
   if how=="cleanup" then s:stop("manual")
   elseif how=="session" then s=C.new("fresh"..made,"save",{},s:snapshot());see=watch(s,name)
   else
    local key,on=how=="multiplayer" and "single" or how,how~="multiplayer"
    w[key]=on;P.tick(s,w,nil,nil,.1);w[key]=not on
   end
   assert(not P.tick(s,w,nil,nil,.1),name.." "..c[2].." spoke after "..how);see(0);idle(s)
  end end
 end
end)
check("the same exit rests five minutes",function()
 local w=world();local s=fresh(w)
 local function cancel()
  local t=P.start(s,w,"vk01");P.finish(s,w,t,"cancelled","vk01_follow","alive","Gat");assert(P.decline(s,t));w.free=true
  return P.resume(s,w,0)
 end
 local function pass(n) for _=1,n do P.tick(s,w,nil,nil,1) end end
 assert(cancel());pass(299);assert(not cancel());pass(1);assert(cancel())
end)
check("slow frames and other modes do not bend the clock",function()
 local w=world();local s=fresh(w)
 P.tick(s,w,nil,nil,1000);assert(s.data.clock==1)
 w.replay=true;P.tick(s,w,nil,nil,1);w.replay=false;w.single=false;P.tick(s,w,nil,nil,1);w.single=true
 assert(s.data.clock==1)
 local t=fail(s,w,"Lin");w.free=true;P.tick(s,w,nil,nil,1000)
 assert(P.decline(s,t),"one slow frame used up the choice")
end)
check("nobody names Johnny while he is held",function()
 local seen=0
 for _,condition in ipairs({"hospital","arrest"}) do for level=1,4 do
  local w=world();w.vk04a,w.gatRecovered="complete",false;local s=fresh(w,level)
  assert(not P.gatFree(w))
  for _=1,4 do
   local t=fail(s,w,"Aisha",condition);P.decline(s,t);w.free=true
   local text=P.tick(s,w,nil,nil,.1)
   if text then seen=seen+1;assert(not text:find("Johnny") and not text:find("Gat"),text) end
  end
 end end
 assert(seen>0,"never spoke, so this proves nothing")
end)

-- The same order through the developer page.
local function press(page,label)
 for _,row in ipairs(page.rows) do if row.label==label then return row.run() end end
 error("no row "..label)
end
local function has(page,label) for _,row in ipairs(page.rows) do if row.label==label then return true end end return false end
check("developer page waits for the choice",function()
 local w=world();w.counts={tags=0,vandalism=0,hijacking=0,fraud=0,cds=0}
 local s=fresh(w);local see=watch(s,"Lin")
 local page=require("inner_scenarios").page(s,w,function() return true end)
 press(page,"Start wr01");press(page,"Truck destroyed")
 local t=s.result.token
 press(page,"Free roam, no choice yet");assert(w.free);see(0)
 assert(not has(page,"Confirm hospital"),"offered to blame a later death on the mission")
 press(page,"Retry now");assert(s.phase=="mission" and s.token~=t);see(0)
 press(page,"Truck destroyed");t=s.result.token
 press(page,"Free roam, no choice yet");press(page,"Decline retry");see(1,t)
 press(page,"Start wr01");press(page,"Truck destroyed")
 press(page,"Free roam, no choice yet");press(page,"Wait out the choice");see(0);idle(s)
end)
check("developer page confirms recovery after a cancellation",function()
 local w=world();w.counts={tags=0,vandalism=0,hijacking=0,fraud=0,cds=0}
 local s=fresh(w);local see=watch(s,"Gat")
 local page=require("inner_scenarios").page(s,w,function() return true end)
 press(page,"Start vk01");press(page,"Cancel at vk01_follow / Gat")
 local t=s.result.token
 assert(has(page,"Decline retry"))
 press(page,"Confirm arrest");press(page,"Decline retry");see(1,t)
 s:stop("next")
 page=require("inner_scenarios").page(s,w,function() return true end)
 press(page,"Start vk01");press(page,"Simulate technical abort");press(page,"Confirm hospital");press(page,"Resume free roam");see(0)
end)
check("developer page shows and reaches every state",function()
 local w=world();w.counts={tags=0,vandalism=0,hijacking=0,fraud=0,cds=0}
 local s=fresh(w);local see=watch(s,"Gat")
 local page=require("inner_scenarios").page(s,w,function() return true end)
 local function cancel() press(page,"Start vk01");press(page,"Cancel at vk01_follow / Gat");return s.result.token end
 press(page,"Start vk01");press(page,"Contact will not hear about it");press(page,"Cancel at vk01_follow / Gat")
 press(page,"Decline retry");see(0)
 press(page,"Start vk01");press(page,"Contact will hear about it");press(page,"Cancel at vk01_follow / Gat")
 assert(page.title=="vk01 cancelled | alive | no choice yet",page.title)
 local t=s.result.token
 press(page,"Pause");press(page,"Decline retry");see(0);press(page,"Unpause")
 press(page,"Still recovering");press(page,"Resume free roam");see(0)
 assert(page.title:find("recovering"));press(page,"Recovery finished");press(page,"Resume free roam");see(1,t)
 cancel();press(page,"Decline retry");see(0)
 press(page,"Let five minutes pass");t=cancel();press(page,"Decline retry");see(1,t)
 for _,how in ipairs({"load","replay"}) do
  press(page,"Let five minutes pass");cancel();press(page,"Simulate "..how);see(0);idle(s)
 end
 press(page,"Start wr01");press(page,"Truck destroyed");assert(page.title:find("no choice yet"))
 press(page,"Confirm hospital");assert(page.title:find("hospital"))
end)
check("phone pages say what they are waiting for",function()
 wml={setting=function(k,d) if k=="inner_developer" then return true end return d end,read_u8=function() return 0 end,log=function() end}
 package.loaded.game={MULTIPLAYER=0,playing=function() return true end,player=function() return 1 end}
 local M=require("inner_menu");local F={enabled=true,items={},categories={}};M.install(F)
 F.items.inner_enabled.v=true
 local function open(label) for _,r in pairs(F.items.inner_circle.open().rows) do if r.label==label then return r.open() end end end
 press(open("Phone simulation"),"Start simulation")
 local phone=open("Phone simulation");assert(has(phone,"Text Lin") and not has(phone,"Waiting on the last mission"))
 local texts=open("Contact threads");press(texts,"Gat")
 local page=open("Mission simulation");press(page,"Start wr01");press(page,"Truck destroyed");press(page,"Free roam, no choice yet")
 phone=open("Phone simulation");assert(not has(phone,"Text Lin") and has(phone,"Waiting on the last mission"))
 texts=open("Contact threads");press(texts,"Gat")
 assert(texts.rows[1].run()=="Waiting on the last mission")
 F.items.inner_stop.run();assert(has(open("Phone simulation"),"Text Lin"),"cleanup left it busy")
end)
print("     "..checks.." outcome checks, "..count.." exits at every level")
assert(#failed==0,#failed.." outcome checks failed")
print("IC outcomes, retry, recovery and repeat attempts passed for six contacts")
