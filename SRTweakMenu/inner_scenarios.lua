-- Developer fixtures only. These events never write to game mission records.
local P=require("inner_progress")
local R=require("inner_failures")
local M={}
function M.page(s,w,current)
 local page={title="Mission simulation"}
 local function refresh()
  local rows={}
  page.rows=rows
  local token,event=s.token,s.result
  local function action(label,fn)
   rows[#rows+1]={label=label,kind="action",needs="none",run=function()
    if not current() or rows~=page.rows or event~=s.result or s.token~=token then return "Expired choice" end
    local msg=fn()
    refresh()
    page.focus=1
    return msg or "Simulation updated"
   end}
  end
  if s.phase=="mission" then
   page.title=s.mission.." | Simulation"
   for _,outcome in ipairs({"complete","failed"}) do
    action("Simulate "..outcome,function()
     local id=s.mission
     P.finish(s,w,token,outcome)
     if outcome=="complete" then
      local witness=({tss02="Troy",vk07="Julius",wr03="Lin",vk01="Gat",lc02="Dex",vk02="Aisha"})[id]
      if witness then
       w.storyWitness=w.storyWitness or {}
       w.storyWitness[id]=witness
      end
     end
    end)
   end
   for _,suffix in ipairs(R.reasons[s.mission] or {}) do
    local key=s.mission.."_"..suffix
    action(R.label(key),function() P.finish(s,w,token,"failed",key,"alive") end)
   end
   for _,row in ipairs(require("inner_exits").options(s.mission)) do
    local who,key,result=row[1],row[2],row[3]
    action((result=="cancelled" and "Cancel at " or "Fail ")..key.." / "..who,function()
     w[who:lower().."Informed"]=not w.unheard
     P.finish(s,w,token,result,key,"alive",who)
    end)
   end
   action(w.unheard and "Contact will hear about it" or "Contact will not hear about it",function() w.unheard=not w.unheard end)
   action("Simulate technical abort",function() if P.finish(s,w,token,"cancelled") then s.result.choice="abort" end end)
  elseif s.result then
   page.title=event.id.." "..event.result.." | "..(event.condition or "no condition").." | "..
    (event.choice or P.undecided(event) and "no choice yet" or "settled")..(w.recovering and " | recovering" or "")..(w.paused and " | paused" or "")
   if P.undecided(event) then
    action("Retry now",function() P.retry(s,w,event.token) end)
   end
   if event.id=="vk05" and event.result=="complete" and w.gatRecovered~=true then
    action("Confirm Gat recovered",function() w.gatRecovered=true end)
   end
   action(P.undecided(event) and "Decline retry" or "Resume free roam",function()
    if P.undecided(event) then P.decline(s,event.token) end
    w.free=true
    return P.resume(s,w)
   end)
   if event.result~="complete" and not event.returned and (event.condition or "alive")=="alive" then
    for _,value in ipairs({"hospital","arrest"}) do
     action("Confirm "..value,function() P.condition(s,event.token,value) end)
    end
   end
   if P.undecided(event) then
    action("Free roam, no choice yet",function()
     w.free=true
     return P.tick(s,w,nil,nil,.1) or "Waiting on the retry choice"
    end)
    if event.returned then
     action("Wait out the choice",function()
      for _=0,P.hold do P.tick(s,w,nil,nil,1) end
      return s.result and "Still waiting" or "Dropped without a message"
     end)
    end
   end
   action(w.recovering and "Recovery finished" or "Still recovering",function() w.recovering=not w.recovering end)
   action(w.paused and "Unpause" or "Pause",function() w.paused=not w.paused end)
   for _,how in ipairs({"load","replay"}) do
    action("Simulate "..how,function()
     local key=how=="load" and "loading" or "replay"
     w[key]=true;P.tick(s,w);w[key]=false
     w.free,w.recovering,w.paused=true,false,false
     return s.result and "Still waiting" or "Dropped without a message"
    end)
   end
  else
   page.title="Mission simulation"
   local ids=s:unlocked() and {"wr01","wr06","wr07","vk04a","wr02","wr03","wr04","wr05","tss02","lc02","vk01","vk02","lc07","vk05","wr08","vk07"} or {"tss01"}
   for _,id in ipairs(ids) do
    if w[id]~="complete" and (id~="wr07" or w.wr06=="complete") and
      (id~="wr08" or w.wr07=="complete") and (id~="vk05" or w.vk04a=="complete") and
      (not id:match("^wr0[1-5]$") or w.wr06=="unstarted") then
     action("Start "..id,function()
      w.linInformed=true
      local row=require("inner_moments").done[id]
      if row then w[row[1]:lower().."Informed"]=true end
      P.start(s,w,id)
     end)
    end
   end
   if s:unlocked() then
    local D=require("inner_reminders")
    action("Assign Lin truck job",function() D.assign(s,w,"wr01","Lin","mission") end)
    action("Assign two demo strongholds",function()
     for i=1,2 do D.assign(s,w,"demo"..i,"Lin","stronghold") end
    end)
    action("Simulate day / helped Dex",function()
     local facts={}
     for id in pairs(s.data.jobs or {}) do
      facts[id]={open=true,actionable=true,juliusKnows=true,other="Dex",witnessed=true,confirmedComplete=true}
     end
     local day=(s.data.jobDay or 0)+1
     return D.day(s,w,s.id,day,facts) or "Day "..day.." | Lin "..s.data.trust
    end)
   end
   if s:unlocked() and s.phase=="idle" then
    for _,name in ipairs(P.names) do
     if P.allowed(s,w,name) and not (s.data.parting or {})[name] then
      action("Rehearse closing / "..name,function()
       return require("inner_replay").close(s,w,s.id,name,true)
      end)
     end
    end
   end
   if s.phase=="idle" and next(s.data.favors or {}) then
    action("Simulate finished favor work",function()
     for name in pairs(s.data.favors) do
      local job=require("inner_favors").jobs[name]
      w.counts[job.stat]=w.counts[job.stat]+job.need
     end
     return P.tick(s,w)
    end)
   end
   if s:unlocked() and w.troy=="early" then
    action("Troy starts pulling away",function() w.troy="remote" end)
   end
   if w.wr08=="complete" and not w.knowsLin then
    action("Confirm the crew heard about Lin",function()
     w.knowsLin={}
     for _,name in ipairs(P.names) do w.knowsLin[name]=name~="Lin" end
    end)
   end
   if s:unlocked() then
    action("Let five minutes pass",function()
     local text
     for _=1,require("inner_exits").rest do text=P.tick(s,w,nil,nil,1) or text end
     return text or "Five minutes later"
    end)
   end
   action("Review status",function()
    return "Lin "..s.data.trust.." | WR06 "..w.wr06.." | Gat "..w.vk04a
   end)
  end
 end
 refresh()
 return page
end
return M
