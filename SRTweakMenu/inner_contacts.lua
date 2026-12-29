local P=require("inner_progress")
local Talks=require("inner_talks")
local Trust=require("inner_trust")

local M={}
local together={
 Lin={"What are you two up to? And why do I smell gas?","You two need a car or an alibi?"},
 Gat={"How come you two get to have all the fun?","You two going somewhere without me?"},
 Julius={"What you two got goin' on?","Everything all right with you two?"},
 Dex={"Am I gonna have to pay for whatever you two are doing?","You two got a plan?"},
 Troy={"What're you two up to?","You two staying out of trouble?"},
 Aisha={"Where are you two sneaking off to?","How come nobody invited me?"}}
local cover={
 Lin={"I'm teaching somebody how to drive.","We just need a little air."},
 Gat={"We're getting ice cream. The fuck does it look like?","You really wanna know?"},
 Dex={"I need a second pair of eyes.","We're just checking something out."},
 Troy={"Just running an errand.","I'll tell you when we get back."},
 Julius={"We got business to take care of.","Just takin' a look around."},
 Aisha={"Taking the long way home.","I needed to get out for a minute."}}
-- field: what the running game adds to a contact's page (inner_field.lua).
function M.page(session,world,current,visitor,live,field)
 local page={title="Contacts",name=visitor}
 -- Nobody answers for somebody else, and what was asked on the phone is answered on the phone.
 if visitor and session.offered then
  local who,face=session:offered()
  if who and not (who==visitor and face) then session:shelve(visitor) end
 end
 local function theirs()
  local who,face
  if session.offered then who,face=session:offered() end
  if who then return who==visitor and face end
  return session.rider==visitor
 end
 local function refresh()
  local rows={}
  page.rows=rows
  page.quickReplies=nil
  local token=session.token
  page.up=nil
  if session.phase~="idle" then page.part=nil end
  -- does: what it leads to besides talk (ride, favor, pay, leave), for the box of inner_choice.lua.
  -- nav: only for a page without a back button of its own; the phone leaves it out.
  local function add(label,fn,help,does,nav)
   table.insert(rows,label:match("^%[Let .+ talk%]$") and 1 or #rows+1,{kind="action",nav=nav,needs="none",label=label,help=help or label,does=does,run=function()
    if not current() and visitor and session.thread and session.thread.visit==current then session:stop("visit ended") end
    if not current() or rows~=page.rows or token~=session.token then return "Expired choice" end
    local msg=fn()
    refresh()
    page.focus=1
    return msg
   end})
  end
  local function back()
   if session.phase=="conversation" then session:stop("back") end
   page.name=visitor
  end
  local words=field and field.words
  local t,other=session.task,world.company
  if visitor and t and other and other~=visitor and together[visitor] and cover[other] and session.phase=="idle"
   and P.present(session,world,other) and not t.q and not (t.greeted and t.greeted[visitor]) then
   local choice=session:level(visitor)>=3 and 1 or 2
   local ask=together[visitor][choice]
   local what=({stash="Picking up a car.",rob="We're hitting a store.",check="Scouting a place.",hold="Taking a stronghold.",turf="Running somebody off a corner.",hang="Out with friends.",houses="Looking at houses.",lessons="Going for a drive.",last="Going for a ride."})[t.kind]
   if other=="Gat" and visitor=="Aisha" then ask="Johnny, do I want to know where you're taking my friend?"
   elseif other=="Aisha" and visitor=="Gat" then ask="Eesh, you two gonna be back for dinner?"
   elseif other=="Lin" and visitor=="Gat" then ask="Lin, whose car you two in this time?"
   elseif other=="Gat" and visitor=="Lin" then ask="You driving or is Johnny? I wanna know if I should stay off the road." end
   local function reply(quiet)
    if session.task~=t or world.company~=other or not P.present(session,world,other) then return "Expired choice" end
    t.greeting=true;t.greeted=t.greeted or {};t.greeted[visitor]=true;page.close_after=true
    if quiet then
     page.answerBy=other
     return cover[other][choice]
    end
    return choice==1 and "All right. Don't let me keep you." or "Yeah, I figured."
   end
   add(what or session:level(visitor)>=3 and "We got something to take care of." or "Business.",function() return reply(false) end,ask)
   add("[Let "..other.." talk]",function() return reply(true) end,ask)
   return
  end
  if session.phase=="conversation" and session.thread.ask then
   local last=session.data.history[#session.data.history].text
   for i,text in ipairs(words:answers(session)) do add(text,function() return words:reply(session,world,token,i) end,last) end
   add(visitor and "Stay Quiet" or "Don't Answer",function() return words:reply(session,world,token,4) end,last)
  elseif session.phase=="conversation" then
   local t=session.thread
   local topic=P.topic(session,t.name,t.index,t.visit)
   local last=session.data.history[#session.data.history].text
   local job=t.index=="favor"
   for i=1,2 do
    -- Something they want done: yes, what is it exactly, no.
    local more=job and i==2 and not t.more and require("inner_favors").more(session,t.name)
    if more then
     local ask=require("inner_playa").say("job_more",session:level(t.name),t.name)
     add(ask,function()
      t.more=true
      local h=session.data.history
      local channel=t.visit and "in person" or nil
      h[#h+1]={who="Playa",id="favor.what",text=ask,contact=t.name,channel=channel}
      h[#h+1]={who=t.name,id="favor.more",text=more,read=true,channel=channel}
      return more
     end,last)
    end
    add(topic[i+4][1],function() return P.reply(session,world,token,i) end,last)
   end
   if t.name=="Aisha" and t.index=="finale" then
    for _,opt in ipairs({{"[Stay quiet]","That's all right. You can listen first."},{"Not this time.","Fair enough. You know where to find me."}}) do
     add(opt[1],function() session.data.songLater=(session.data.clock or 0)+1800;session:stop("declined");return opt[2] end,last)
    end
   elseif not job then add("Leave It There",back,nil,"leave",not visitor) end
  elseif visitor and live and session.phase~="idle" and not theirs() then
   add(require("inner_playa").say("busy",session:level(visitor)),function()
    page.close_after=1
    return require("inner_status").line(session,world,visitor,"busy")
   end,nil,"leave")
  elseif session.phase~="idle" and field and field:choices(session,world) then
   local list,title=field:choices(session,world)
   local last=session.data.history[#session.data.history]
   page.title=title
   for _,c in ipairs(list) do
    add(c[1],function()
     local n=#session.data.history
     local said=c[2]()
     local h=session.data.history[#session.data.history]
     -- Agreed: off they go.
     if session.phase=="pickup" or session.phase=="dialing" then page.close_after=1 end
     return #session.data.history>n and h.who~="Playa" and h.text or said or "Done"
    end,last and last.text)
   end
  elseif session.phase~="idle" then
   rows[1]={kind="header",label="Not now."}
  elseif page.name and P.allowed(session,world,page.name) and Trust.mad(session,page.name) then
   local name=page.name
   page.title=name.." | "..Trust.standing(session,name)
   for _,c in ipairs(Trust.rows(session,world,name,visitor and true)) do
    add(c[1],function() if visitor then page.close_after=1 end;return c[2]() end,nil,visitor and "leave" or nil)
   end
   if not visitor then add("Back to Contacts",back,nil,nil,true) end
  elseif page.name and P.allowed(session,world,page.name) then
   local name=page.name
   page.title=name.." | Level "..session:level(name).." | Trust "..P.pointsFor(session,name)
   -- Work is a page of its own. What answers an offer comes alone, before anything else.
   local work,only={},false
   local function job(label,fn,more)
    if not P.work(world,name) and not session.task then return end
    work[#work+1]={label,fn,does=more and more.does,only=more and more.only}
    only=only or more~=nil and more.only==true
   end
   -- Something that only fits now (inner_late.lua). In the middle of it there is nothing else.
   local late=visitor and require("inner_late").rows(session,world,name) or {}
   for _,c in ipairs(late) do add(c[1],c[2]) end
   if late[1] and late[1].only then return end
   if name=="Gat" and require("inner_late").angry(world) and not session.task then
    add("How you holding up?",function() return require("inner_late").noRide(session,world,name) end)
    if field and field.crewWork then for _,c in ipairs(field:crewWork(session,world,name)) do add(c[1],c[2]) end end
    if not visitor then add("Back to Contacts",back,nil,nil,true) end
    return
   end
   if visitor then require("inner_weather").rows(session,world,name,add) end
   require("inner_shore").rows(session,world,name,visitor,function(label,run)
    add(label,function()
     local reply=run()
     if visitor and session.task then page.close_after=true end
     return reply
    end)
   end)
   if require("inner_duo").rows(session,world,name,page,visitor,add) then return end
   if name=="Aisha" and world.wr08=="complete" and not session.data.aishaMemory then
    add("You and Lin...",function()
     session.data.aishaMemory=true
     local n=math.min(3,(session.data.outDone or {}).lessons or 0)
     local close=session:level("Lin")>=3
     local line=({"Never got in a car with her. I wish I had. She could tell you the truth without making you feel small.",
      "That first drive, I had both hands on the door. She slowed down before I had to ask.",
      "Second time out she turned the radio down. We talked the whole way home.",
      "By that third ride I was telling you to go faster. You should've seen her smile."})[n+1]
     return line..(close and " You knew that side of her." or " People forget how kind she was.")..(session:level("Aisha")>=3 and " I miss her, baby." or "")
    end)
   end
   local list={}
   local moments=require("inner_moments")
   for _,kind in ipairs({"favor","finale","lin"}) do
    if moments.available(session,world,name,kind) then table.insert(list,1,kind) end
   end
   local asks=words and (visitor or live) and words:question(session,world,name,visitor and current)
   for _,i in ipairs(P.hand(session,world,name,visitor and current or nil,asks and true or false)) do list[#list+1]=i end
   for _,i in ipairs(list) do
    if i=="ask" then
     add(visitor and ("[Let "..name.." talk]") or words.prompt[session:level(name)],function()
      local _,text=words:open(session,world,name,visitor and current)
      return text or "Another time"
     end)
    elseif P.ways(session,world,name,i,visitor) then
     local topic=P.topic(session,name,i,visitor)
     local put=i=="favor" and job or add
     put(visitor and topic[9] or topic[2],function()
      local _,text=P.open(session,world,name,i,visitor and current)
      return text or session.result and "Waiting on the last mission"
     end)
    end
   end
   local talk=#rows
   if visitor and words then require("inner_social").rows(session,world,name,words,add) end
   if visitor and field then
    -- What they sent for the player for.
    for _,c in ipairs(session.phase=="idle" and not session.result and world.finished and require("inner_briefs").pending(session,world,name,true) or {}) do job(c[1],c[2],c) end
    for _,c in ipairs(require("inner_favors").rows(session,world,name,P.award,true)) do job(c[1],c[2]) end
    if field.crewWork then for _,c in ipairs(field:crewWork(session,world,name)) do
     -- Agreed: off they go.
     job(c[1],function() local had=session.task;local said=c[2]();if session.task and not had then page.close_after=1 end;return said end,c)
    end end
    if field.leads then for _,c in ipairs(field:leads(session,world,name)) do job(c[1],c[2],c) end end
   end
   if visitor and field and field.rides then
    for _,c in ipairs(field:rides(session,world,name,true)) do
     if c.does=="favor" then job(c[1],c[2],c) else add(c[1],c[2],nil,c.does) end
    end
   end
   if visitor and field and name=="Lin" then
    for _,c in ipairs(require("inner_repayment").rows(field,session,world,true)) do add(c[1],c[2],nil,"pay") end
   end
   local extras=not visitor and field and field:extras(session,world,name) or {}
   for _,c in ipairs(extras) do if c.work then job(c[1],c[2],c) end end
   local function show() for _,c in ipairs(work) do if not only or c.only then add(c[1],c[2],nil,visitor and "favor" or nil) end end end
   local function leave() page.part,page.up=nil,nil end
   if name=="Lin" and session.data.linLast then
    work,only={},nil
    add("Any work?",function() return require("inner_late").busy(session) end)
   end
   if #work==0 then page.part=nil end
   if only or page.part=="work" then
    for i=#rows,1,-1 do rows[i]=nil end
    show()
    if not only then
     local say=require("inner_playa").say("work_back",session:level(name))
     page.up=function() leave();refresh() end
     add(say,function() leave();return "Done" end,nil,nil,true)
    end
    return
   end
   if #work==1 then show()
   elseif #work>1 then
    add(require("inner_playa").say("work_talk",session:level(name)),function() page.part="work";return "Done" end,nil,visitor and "favor" or nil)
   end
   -- Nothing left between them: they say so and send the player off.
   if visitor and #rows==0 then
    add(Talks.ask.more[session:level(name)],function() page.close_after=1;return Talks.busyLine(session,name) end,nil,"leave")
   end
   if not visitor then
    if talk==0 and Talks.joke(session,name) then
     add(Talks.ask.minute[session:level(name)],function() return Talks.answerJoke(session,name) end)
    end
    for _,c in ipairs(extras) do if not c.work then add(c[1],c[2]) end end
    if #rows==0 then rows[1]={kind="header",label=Talks.nothing} end
    add("Back to Contacts",back,nil,nil,true)
   end
  else
   page.title="Contacts"
   for _,name in ipairs(P.names) do
    if P.allowed(session,world,name) then add(name,function() page.name=name end) end
   end
   -- Her number is still in there.
   if require("inner_late").dead(session,world) then
    add("Lin",function() return "That number is not in service." end)
    rows[#rows].gone=true
   end
  end
  if visitor and live and session.phase=="conversation" and session.thread.visit==current then
   page.quickReplies=true
   for i,row in ipairs(rows) do
    row.replyHint=({"Up","Right","Down","Left"})[i].." / "..i.."   "
   end
  end
  if #rows==0 then add("No Available Contacts",back) end
 end
 page.back=function()
  page.practice=nil
  if session.phase=="conversation" and (visitor and session.thread.visit==current or not visitor and current() and not session.thread.visit) then session:stop("back") end
  if visitor and session.offered then
   -- They asked, and the player walked away without a word.
   local who,face=session:offered()
   if who==visitor and face then session:stop("left") end
   session:unshelve()
  end
 end
 page.refresh=refresh
 refresh()
 return page
end
return M
