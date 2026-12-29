-- From a stranger to level four with each of the six, using only what the live pages offer:
-- talk, questions, a favor the game's own counters confirm, and the last step.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Contacts=require("inner_circle"),require("inner_progress"),require("inner_contacts")
local Favors,Moments,Screen=require("inner_favors"),require("inner_moments"),require("inner_screen")
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true},
  counts={tags=5,vandalism=1,hijacking=0,fraud=2,cds=7}}
 for _,n in ipairs(P.names) do w.known[n]=true end
 return w
end
local yes=function() return true end
local function open(name,visit)
 local s=Core.new("t","save",{storySeed=31,random=function() return .4 end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 local w=world()
 local field={words=require("inner_words").new(),choices=function() end,extras=function() return {} end,rides=function() return {} end}
 s.words=field.words
 local page=Contacts.page(s,w,yes,visit and name or nil,true,field)
 local function rows() return page.rows end
 local function press(label)
  for _,r in ipairs(rows()) do if r.label==label then return r.run() end end
  local l={};for _,r in ipairs(rows()) do l[#l+1]=r.label end
  error(name..": no row "..label.." in "..table.concat(l," | "))
 end
 if not visit then press(name) end
 return s,w,rows,press,page
end
local function has(rows,label) for _,r in ipairs(rows()) do if r.label==label then return true end end return false end
local skip={["Back to Contacts"]=true,["Leave It There"]=true,["Stay Quiet"]=true,["Don't Answer"]=true}
math.randomseed(7)
local hours={}
-- "2/3" as the argument runs the second of three parts, so that the parts can run side by side. Without it: all of it.
local part,parts=((arg and arg[1]) or "1/1"):match("(%d+)/(%d+)")
local mine=0
for i,name in ipairs(P.names) do if i%tonumber(parts)==tonumber(part)-1 then
 mine=mine+1
 for _,visit in ipairs({false,true}) do
  local s,w,rows,press,page=open(name,visit)
  local job=Favors.jobs[name]
  local reached,asked,steps={},false,0
  local clock0=s.data.clock or 0
  while s:level(name)<4 do
   steps=steps+1;assert(steps<4000,name.." stuck at level "..s:level(name).." with "..P.pointsFor(s,name))
   s.data.clock=(s.data.clock or 0)+130
   reached[s:level(name)]=true
   -- Lin has no counter favor: her first good ride (test_inner_rides) is part of the way up.
   if name=="Lin" and s:level()==2 then P.award(s,name,"dome",10) end
   local fin=s:level(name)==3 and P.topic(s,name,"finale",visit)
   local fav=job and P.topic(s,name,"favor",visit)
   if s.phase=="conversation" then rows()[1].run()
   elseif fin and has(rows,fin[2]) then
    assert(s:level(name)==3)
    press(fin[2])
    -- By phone and face to face are not the same words where it would not make sense.
    local said=rows()[1].help
    press(fin[5][1])
    if visit then assert(not s.data.history[#s.data.history].text:find("hang up"),"nobody hangs up face to face") end
    assert(said)
   elseif fav and not asked and has(rows,fav[2]) then
    assert(s:level(name)>=2)
    press(fav[2]);press(fav[5][1]);asked=true
    assert(Favors.state(s,name) and not has(rows,fav[2]),"asked once")
    local n=Favors.progress(s,w,name);assert(n==0)
    -- One thing at a time, and it shows.
    for i=1,job.need do
     w.counts[job.stat]=w.counts[job.stat]+1
     local n,need,text=Favors.progress(s,w,name)
     assert(n==i and need==job.need and text:find(i.."/"..need,1,true),text)
    end
    local before=P.pointsFor(s,name)
    P.tick(s,w,nil,nil,.1)
    assert(P.pointsFor(s,name)==before,"the player may say it first")
    s.data.clock=s.data.clock+Favors.tell;P.tick(s,w,nil,nil,.1)
    assert(P.pointsFor(s,name)==before+15 and Favors.state(s,name).done)
    assert(not Favors.progress(s,w,name))
   else
    -- Any talk that is on the page, and by phone now and then the next page of it.
    local list={}
    for _,r in ipairs(rows()) do if r.run and not skip[r.label] then list[#list+1]=r end end
    if #list>0 then list[math.random(#list)].run() end
   end
   if s.phase=="idle" then P.tick(s,w,nil,nil,.1);page.refresh() end
  end
  assert(reached[1] and reached[2] and reached[3],name)
  assert(not job or asked,name.." never asked for the favor")
  hours[#hours+1]=string.format("%s %s %.1fh",name,visit and "church" or "phone",(s.data.clock-clock0)/3600)
 end
end end
assert(mine==#P.names//tonumber(parts),"every person is in one of the parts")
-- Losing Lin can be talked about, once, by phone and in person.
for _,name in ipairs({"Julius","Gat","Dex","Troy","Aisha"}) do
 for _,visit in ipairs({false,true}) do
  local s,w,rows,press,page=open(name,visit)
  w.wr06,w.wr07,w.wr08="complete","complete","complete"
  w.knowsLin={};for _,n in ipairs(P.names) do w.knowsLin[n]=true end
  page.refresh()
  local row=P.topic(s,name,"lin",visit)
  assert(has(rows,row[2]),name)
  press(row[2]);assert(s.phase=="conversation");local before=P.pointsFor(s,name);rows()[1].run()
  assert(s.phase=="idle" and P.pointsFor(s,name)==before and not has(rows,row[2]),name)
 end
end
-- The panel: when the favor is taken and each time the counter moves, for eight seconds.
do
 local w=world()
 local s=Core.new("t","save",{storySeed=31})
 s.data.seen.welcome,s.data.contacts=1,{Julius=40}
 local T=Favors.tracker()
 assert(not T:tick(s,w,1),"nothing taken, nothing shown")
 Favors.answered(s,w,"Julius",1)
 local p=T:tick(s,w,.1)
 assert(p.name=="Julius" and p.text:find("0/3",1,true))
 assert(T:tick(s,w,7) and not T:tick(s,w,2),"eight seconds")
 w.counts.tags=w.counts.tags+1
 assert(T:tick(s,w,.1).text:find("1/3",1,true));assert(not T:tick(s,w,9))
 -- A loaded save with a favor half done does not announce itself.
 assert(not Favors.tracker():tick(s,w,.1))
 -- The last one stays up although the favor is settled at the same moment.
 w.counts.tags=w.counts.tags+2
 p=T:tick(s,w,.1);assert(p.text:find("3/3",1,true))
 s.data.favors.Julius.done=true
 assert(T:tick(s,w,1) and T:tick(s,w,1).text:find("3/3",1,true))
 assert(not T:tick(s,w,9))
 -- The count is lost for a moment, or goes back with an older save: no noise.
 local s2=Core.new("t","save",{storySeed=31});s2.data.seen.welcome=1
 w.counts=nil;assert(not T:tick(s2,w,.1))
 local ops=Screen.panel({title=Screen.title("favor","Julius"),count=p.text},function(_,t) return #t*9 end)
 local seen;for _,op in ipairs(ops) do if op.text=="FAVOR (JULIUS)" then seen=true end end;assert(seen)
end
print(table.concat(hours,", "))
print("level one to four for six, by phone and face to face, favors counted on screen")
