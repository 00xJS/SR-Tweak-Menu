-- Single-player handset. Only the game update dispatches an action.
local H=require("inner_handset")
local P=require("inner_progress")
local Motion=require("inner_motion")
local M={}
M.__index=M
local controls={{32,"toggle","F7"},{8192,"back","BACKSPACE"},{4096,"ok","ENTER"},
 {1,"up","UP"},{2,"down","DOWN"},{4,"left","LEFT"},{8,"right","RIGHT"}}
function M.new() return setmetatable({held=0,release=0,theme=1,last={}},M) end
-- wait: the pause menu is up. The phone stays as it is and hears nothing.
function M:pad(buttons,blocked,wait)
 local edge=buttons&~self.held
 self.held=buttons
 self.release=self.release&buttons
 if wait then self.request=nil;return self.release end
 if blocked or buttons&16~=0 then
  self.request=nil
  if self.open then self.yield=true end
  return 0
 end
 -- At the wheel too: the car keeps its speed meanwhile (inner_pilot.lua), so A is free. B would bring up the weapons.
 -- On the keyboard W comes through as A. That stays the gas.
 local gas=self.api and self.api.car and self.gasKey
 local mask=self.open and (gas and 0x202F or 0x302F) or self.ready and buttons==32 and 32 or 0
 if mask~=0 and edge~=0 and not self.request then
  for _,b in ipairs(controls) do
   if edge&mask==b[1] then self.request=b[2];break end
  end
 end
 self.release=self.release|(buttons&mask)
 if self.api and self.api.car and not self.open then self.release=self.release&~4096 end
 return mask|self.release
end
function M:wheel() local v=self.view return self.api and self.api.car and v and not v.move and not v.change or false end
function M:close()
 if self.owner and self.owned and self.owner.thread==self.owned and self.owner.phase=="conversation" then
  self.owner:stop("closed")
 end
 self.page,self.owned,self.request,self.open,self.yield,self.view,self.leaving=nil,nil,nil,nil,nil,nil,nil
 self.last={}
 self.ready=false
end
local function sms(m)
 return m and m.text and not m.archived and m.who~="Playa" and (not m.channel or m.channel=="sms")
end
local function contact(m) return m.contact or (m.who=="Playa" and "Lin" or m.who) end
-- key: a list that comes back where it was left, for as long as the phone is out.
function M:screen(title,rows,back,key)
 local v={title=title,rows=rows,index=1,back=back,key=key}
 local was=key and self.last[key]
 for i,r in ipairs(rows) do if was and r.label==was then v.index=i end end
 self.view=v
end
function M:note(title,body,back)
 self:screen(title,{},back)
 self.view.body=tostring(body);self.view.left="OK";self.view.ok=back
end
local function row(label,run) return {label=label,run=run} end
-- "Contacts | Solo", "Lin | Ride": the part a small screen has room for.
local function heading(pg) return pg.name or tostring(pg.title):match("^%s*([^|]-)%s*|") or pg.title end
function M:home()
 self.page=nil
 local function home() self:home() end
 self:screen("Home",{
 row("Contacts",function() self:contacts() end),
 row("Messages",function() self:inbox() end),
 row("Dial",function() self:dial() end),
 row("Audio Player",function() self:audio() end),
 row("Settings",function()
  local rows={}
  for i,t in ipairs(H.themes) do
   rows[i]=row(t[1],function() self.theme=i;home() end)
   rows[i].swatch,rows[i].dot=i,i==self.theme
  end
  self:screen("Theme",rows,home)
  self.view.index=self.theme
 end)},function() self:away() end,"home")
 self.view.right="Exit"
end
-- The game's own MP3 player (inner_player.lua): what the pause menu's Audio Player page can do.
function M:audio(at)
 -- Asked for again each time: what it does needs the frame the button was pressed in.
 local p=self.api.player
 local function now() return self.api.player end
 local function home() self:home() end
 local function audio(i) return function() self:audio(i) end end
 if not p then return self:note("Audio Player","Player unavailable.",home) end
 -- What the player did shows on the page. Only what went wrong gets words.
 local function tell(wrong,i) if wrong then self:note("Audio Player",wrong,audio(i)) end end
 -- To the pause menu: the phone goes away first.
 local function leave(wrong,i) if wrong then tell(wrong,i) else self:close();self.resume={row=i,time=0} end end
 self:screen("Audio Player",{
  row("Play",function() tell(now().play(),1) end),
  row("Next",function() tell(now().skip(1),2) end),
  row("Previous",function() tell(now().skip(-1),3) end),
  row("Shuffle",function() tell(now().shuffle(),4) end),
  row("Repeat Song",function() tell(now().again(),5) end),
  row("Playlists",function() self:playlists() end),
  row("New Playlist",function() leave(now().create(),7) end),
  row("Edit Playlist",function() leave(now().editor(),8) end)},home)
 local v=self.view
 v.index=at or 1
 v.live=function()
  local s=now().status()
  v.now={state=s.state,text=s.state=="stopped" and (s.list or "No playlist") or s.song or self.api.song() or "Unknown song"}
  v.rows[1].label=s.state=="playing" and "Pause" or "Play"
  v.rows[4].label="Shuffle: "..(s.shuffle and "On" or "Off")
  v.rows[5].label="Repeat Song: "..(s.once and "On" or "Off")
 end
 v.live()
end
-- A dot marks the one in use.
function M:playlists()
 local p,list,at=self.api.player,{},1
 for i,l in ipairs(p.lists()) do
  list[i]=row(l.name.." ("..l.songs..")",function()
   local wrong=self.api.player.choose(l.at)
   if wrong then self:note("Playlists",wrong,function() self:playlists() end) else self:audio(1) end
  end)
  if l.on then list[i].dot=true;at=i end
 end
 if #list==0 then list[1]=row("No playlists yet",function() self:audio(7) end) end
 self:screen("Playlists",list,function() self:audio(6) end)
 self.view.index=at
end
-- The keys, and what is typed so far. 1 to 12 are the keys, 13 is CALL and 14 is CLR/END.
local keys={"1","2","3","4","5","6","7","8","9","*","0","#"}
function M:keypad(digits)
 self:screen("Dial",{},function()
  local v=self.view
  if v.digits=="" then self:dial() else v.digits=v.digits:sub(1,-2) end
 end)
 local v=self.view
 v.keypad,v.digits,v.index=true,digits or "",5
 v.ok=function()
  if keys[v.index] then if #v.digits<14 then v.digits=v.digits..keys[v.index] end
  elseif v.index==14 then v.back()
  elseif v.digits~="" then self:ring(v.digits) end
 end
 v.move=function(a)
  local i=v.index
  if i>12 then
   if a=="up" then i=i==13 and 10 or 12 elseif a=="down" then i=i==13 and 1 or 3 else i=27-i end
  elseif a=="up" then i=i>3 and i-3 or i<3 and 13 or 14
  elseif a=="down" then i=i<10 and i+3 or i<12 and 13 or 14
  else
   local row=(i-1)//3*3
   i=row+(i-1-row+(a=="right" and 1 or 2))%3+1
  end
  v.index=i
 end
end
function M:ring(number,from)
 local call=self.api.dial
 if not call then return self:note("Dial","No signal.",function() self:keypad(number) end) end
 local c=call.start(number)
 self:note(c.cheat and "Cheats" or c.entry and c.entry.name or number,"",function() self.api.dial.stop();if from then from() else self:keypad(number) end end)
 local v=self.view
 v.call=c;v.left="";v.right="Hang Up"
 v.ok=function()
  if c.state then return end
  if c.cheat then local cheat=c.cheat;self.api.dial.stop();self:cheat(cheat) else v.back() end
 end
end
-- What the call has come to, each frame.
local function ringing(v)
 local c=v.call
 if c.state then v.body=c.state=="ring" and "Calling "..c.number.."..." or "Connected."
 else v.body,v.left,v.right=c.text or "Call ended.",c.cheat and "Activate" or "OK","Back" end
end
function M:book()
 local call,list=self.api.dial,{}
 for _,r in ipairs(call and call.known() or {}) do list[#list+1]=row(r.name,function() self:ring(r.number,function() self:book() end) end) end
 if #list==0 then list[1]=row("No numbers yet") end
 self:screen("Phone Book",list,function() self:dial() end)
end
-- The cheats that were dialed, as on the pause phone. A dot marks one that is on.
function M:cheats(index)
 local call,list=self.api.dial,{}
 for i,c in ipairs(call and call.cheats() or {}) do
  list[i]=row(c.name,function() self:cheat(c,i) end)
  list[i].dot=c.on or nil
 end
 if #list==0 then list[1]=row("Dial a # code to unlock one") end
 self:screen("Cheats",list,function() self:dial() end,index)
end
function M:cheat(c,index)
 local function back() self:cheats(index) end
 if c.on then return self:note(c.name,"This cheat is already active.",back) end
 self:note(c.name,"If you activate any cheats, Achievements will be disabled. The only way to turn off a cheat is to exit the game.",back)
 local v=self.view
 v.left="Activate"
 v.ok=function() self:note(c.name,self.api.dial.activate(c),back) end
end
function M:dial()
 local list={row("Keypad",function() self:keypad() end),row("Phone Book",function() self:book() end),row("Cheats",function() self:cheats() end)}
 self:screen("Dial",list,function() self:home() end,"dial")
end
-- A call to one of the six (inner_call.lua). It rings first. from: where the phone goes back to afterwards.
function M:callUp(name,from)
 if self.api.calling and self.api.calling.beside and self.api.calling.beside(name) then return self:home() end
 local function quiet() if self.api.ring then self.api.ring.stop() end end
 local function stop() quiet();from() end
 self:note(name,"Calling "..name.."...",stop)
 local v=self.view
 v.left,v.right,v.ok="","Hang Up",function() end
 v.ringing,v.rung=M.ring_for,0
 v.pick=function()
  quiet()
  if name=="Lin" and self.api.w and self.api.w.known and require("inner_late").dead(self.owner,self.api.w) then
   return self:note("Lin","No answer.",function() self:lastLin(from,"call") end)
  end
  -- They stand right there, and say so. The phone is back on its first page meanwhile.
  if self.api.calling.beside and self.api.calling.beside(name) then return self:home() end
  local call=self.api.calling.start(name)
  if not call then return self:note(name,"Nobody picks up.",from) end
  self:onCall(call,from)
 end
 if self.api.ring then self.api.ring.start() end
end
-- Seconds before they pick up. A ring that has begun is heard to its end, but nobody waits longer than ring_most.
M.ring_for,M.ring_most=2.4,7
-- What they just said. Then what the player can say to that.
function M:onCall(call,from)
 self:note(call.name,call.text,from)
 local v=self.view
 v.line=true
 if not call.over then v.contact=call.name end
 local gone=self.owner.phase=="dialing"
 v.left,v.right=call.over and "OK" or "Talk",call.over and "Back" or "Hang Up"
 v.ok=function()
  -- They are on the way: the phone goes back into the pocket.
  if gone then return self:away() end
  if call.over then return from() end
  local rows={}
  for i,r in ipairs(call:rows()) do rows[i]=row(r.label,function() r.run();self:onCall(call,from) end) end
  self:screen(call.name,rows,function() call.over=true;from() end)
  self.view.line=true
  self.view.contact=call.name
  self.view.right="Hang Up"
 end
 if gone then v.back=function() self:away() end end
end
function M:contacts(name)
 local pg=self.api.page()
 local home=function() self:home() end
 if type(pg)~="table" then return self:note("Contacts","Nobody's picking up right now.",home) end
 self.page=pg
 if name and self.owner.phase=="idle" then
  for _,r in ipairs(pg.rows) do if r.label==name then r.run();break end end
 end
 self:choices()
end
function M:choices()
 local pg=self.page
 local function back()
  -- From the page about work to the rest of what there is to say.
  if pg.up and self.owner.phase=="idle" then pg.up();return self:choices() end
  local named=pg.name
  if pg.back then pg.back() end
  self.owned=nil
  -- From one of them back to the list of them, and from there home.
  if named and self.owner.phase=="idle" then self:contacts() else self:home() end
 end
 local rows,empty={},nil
 for _,it in ipairs(pg.rows) do
  if it.kind=="header" then empty=it.label end
  local who=pg.name and it.label=="Call "..pg.name and pg.name
  if it.call then rows[#rows+1]=row(it.label,function() self:callUp(it.call,function() self:contacts() end) end)
  elseif who then rows[#rows+1]=row(it.label,function() self:callUp(who,function() self:contacts(who) end) end)
  elseif it.gone then rows[#rows+1]=row(it.label,function()
   self:callUp("Lin",function() self:contacts() end)
  end)
  elseif it.run and not it.nav then rows[#rows+1]=row(it.label,function()
   local phase=self.owner.phase
   local target=pg.name or (self.owner.thread and self.owner.thread.name)
   if not target and (phase=="opening" or phase=="offer" or phase=="checkin" or phase=="ride_offer") then
    target=self.owner.checkin or self.owner.rider or pg.title
   end
   if target and self.api.nearText and self.api.nearText(target) then self:close();return end
   local prior=#self.owner.data.history
   local msg=it.run()
   -- Things moved on in the meantime: what can be said now.
   if msg=="Expired choice" then return self:contacts() end
   local history=self.owner.data.history
   for i=prior+1,#history do if history[i].who=="Playa" then self.sent=true end end
   local last=history[#history]
   if #history>prior and sms(last) and (not msg or msg=="Done" or msg==last.text) then
    last.read=true;msg=last.text
   end
   local s=self.owner
   if s.phase=="pickup" and #history>prior and (last.id=="ride.keys" or last.id=="job.wheels" or last.id=="ride.wheels") then
    self.owned=nil
    return self:note(last.who,last.text,function() self:close() end)
   end
   if pg.close_after or s.phase=="dialing" or s.phase=="pickup" then
    if msg and msg~="Done" and s.phase=="idle" then self:note(heading(pg),msg,function() self:home() end)
    else self:close() end
    return
   end
   self.owned=s.phase=="conversation" and s.thread or nil
   if msg and msg~="Done" then
    self:note(heading(pg),msg,function() self:choices() end)
    self.view.back=back
   else self:choices() end
  end) end
 end
 if #rows==0 then
  self:note(empty and heading(pg) or "Contacts",empty or "Nobody available.",back)
  return
 end
 self:screen(heading(pg),rows,back,not pg.name and self.owner.phase=="idle" and "contacts" or nil)
end
function M:lastLin(back,channel)
 local s,L=self.owner,require("inner_late")
 local key,v=L.goodbye(s,self.api.w)
 if not key then return back() end
 local rows={}
 local messages=channel=="sms" and {"Lin? You get out?","I'm by the Dome. Where are you?","Just send me a word. Anything."} or
  {"It's me. Call when you get this, okay?","Lin, I made it out. Tell me you did too.","I keep getting your machine. I'm still looking for you."}
 if key=="last" then
  messages=channel=="sms" and {"Still got your number.","Passed the Dome today. Thought of you.","I wish I'd said thanks."} or
   {"Hey, Lin. Just wanted to hear your voice.","Took the long way back today. You'd have liked it.","I don't know what to say. I miss you."}
 end
 for i,label in ipairs(messages) do
  rows[i]=row(label,function()
   if self.owner==s and L.goodbye(s,self.api.w)==key then
    s.data.late[key]=i
    table.insert(s.data.history,{who="Playa",contact="Lin",text=label,id="late.bye."..key,read=true,channel=channel})
   end
   back()
  end)
 end
 self:screen(channel=="sms" and "Text Lin" or "Leave a message",rows,back)
end
function M:inbox()
 local history=self.owner.data.history
 local names,rows,seen={},{},{}
 local s,w=self.owner,self.api.w
 local b=s.data.late
 if w and self.api.repair then
  for _,name in ipairs(P.names) do
   if (s.data.repairs or {})[name] and P.allowed(s,w,name) then
    local label="Pay "..name.." $"..(require("inner_keys").cost[name]//100).." for car"
    rows[#rows+1]=row(label,function()
     if self.owner~=s then return end
     if self.api.nearText and self.api.nearText(name) then self:close();return end
       if self.api.repair(name) then self:inbox()
     else self:note(name,"Can't pay for repairs right now.",function() self:inbox() end) end
    end)
   end
  end
 end
 if w and s.data.priceNote and not s.data.priceReplied and P.allowed(s,w,"Gat") then
  rows[#rows+1]=row("Reply to Johnny",function()
   local replies={}
   for _,answer in ipairs({"Miss her too.","You driving?","Good to hear."}) do
    replies[#replies+1]=row(answer,function()
     if self.owner==s and self.api.w==w and not s.data.priceReplied and P.allowed(s,w,"Gat") then
      if self.api.nearText and self.api.nearText("Gat") then self:close();return end
      s.data.priceReplied=true
      table.insert(history,{who="Playa",contact="Gat",channel="sms",id="price.reply",text=answer,read=true})
     end
     self:inbox()
    end)
   end
   self:screen("Gat",replies,function() self:inbox() end)
  end)
 end
 if w and b and b.shore and not b.replied and (self.api.storyNow or w.wr07) and (self.api.storyNow=="wr07" or not self.api.storyNow and w.wr07=="active") and P.belongs(s,w,"Gat") then
  rows[#rows+1]=row("Reply to Gat",function()
   local replies={}
   for i,tail in ipairs({"I got out. I couldn't find Lin.","I kept diving. I don't know if she got out.","Johnny, I'm scared. I can't find her."}) do
    local text="Sharp put us in the trunk. Shot us. Dumped the car in the water. I'm at the canals by the Dome. "..tail
    replies[#replies+1]=row(({"I lost Lin.","I kept diving.","I'm scared."})[i],function()
     if self.owner==s and (self.api.storyNow=="wr07" or not self.api.storyNow and self.api.w.wr07=="active") and not b.replied and P.belongs(s,self.api.w,"Gat") then
      if self.api.nearText and self.api.nearText("Gat") then self:close();return end
      b.replied=true
      s.searchWait=25
      table.insert(history,{who="Playa",contact="Gat",channel="sms",id="late.shore.reply",text=text,read=true})
      local line="She's not picking up. She's gotta be out there. I'll check the shore, ask around the suburbs. Stay by the phone."
      table.insert(history,{who="Gat",channel="sms",id="late.search.plan",text=line,read=false})
     end
     self:inbox()
    end)
   end
   replies[#replies+1]=row("Leave it there",function() self:inbox() end)
   self:screen("Gat",replies,function() self:inbox() end)
  end)
 end
 if require("inner_late").goodbye(self.owner,self.api.w) then
  rows[#rows+1]=row("Text Lin",function() self:lastLin(function() self:inbox() end,"sms") end)
 end
 for i=#history,math.max(1,#history-79),-1 do
  local h=history[i]
  local n=contact(h)
  if n and not names[n] and (not h.channel or h.channel=="sms") then
   names[n]=true
   rows[#rows+1]=row(n,function() self:thread(n) end)
   seen[n]=rows[#rows]
  end
  -- Any of theirs that waits, not only the newest.
  if n and seen[n] and sms(h) and not h.read then seen[n].dot=true end
 end
 if #rows==0 then return self:note("Messages","No messages yet.",function() self:home() end) end
 self:screen("Messages",rows,function() self:home() end,"messages")
end
function M:thread(name,target)
 local history=self.owner.data.history
 local list,pos={},1
 for i=#history,math.max(1,#history-79),-1 do
  local h=history[i]
  if contact(h)==name and (not h.channel or h.channel=="sms") then
   list[#list+1]=h
   if h==target then pos=#list end
  end
 end
 local function show()
  local m=list[pos]
  if not m then return self:inbox() end
  if sms(m) then m.read=true end
  local function inbox() self:inbox() end
  self:note(m.who,m.text,inbox)
  local v=self.view
  if #list>1 then v.counter=(#list-pos+1).."/"..#list;v.older,v.newer=pos<#list,pos>1 end
  v.left="Messages"
  if not m.archived and pos==1 and P.allowed(self.owner,self.api.w,name) and
   (self.owner.phase=="idle" or self.api.waiting(name)) then
   v.left="Reply";v.ok=function() self:contacts(name) end
  end
  v.change=function(d) pos=math.min(#list,math.max(1,pos-d));show() end
 end
 show()
end
function M:input(action)
 local v=self.view
 if action=="back" then v.back()
 elseif action=="ok" then (v.ok or v.rows[v.index].run)()
 elseif v.move then v.move(action)
 elseif action=="up" or action=="down" then
  local d=action=="down" and 1 or -1
  if v.body then v.scroll=math.max(1,math.min(v.maxScroll or 1,(v.scroll or 1)+d))
  else
   v.index=(v.index-1+d)%#v.rows+1
   if v.key then self.last[v.key]=v.rows[v.index].label end
  end
 elseif v.change and (action=="left" or action=="right") then v.change(action=="left" and -1 or 1) end
end
-- Put away by the player: the picture drops off the screen while the controls are already the game's.
function M:away()
 local v=self.view
 self:close()
 self.leaving=v
end
function M:frame(api,dt)
 -- Put away for the pause menu: it comes back out on the same row when that is closed.
 local r=self.resume
 if r then
  if not api then r.gone=true
  elseif r.gone then
   self.resume=nil
   if not self.open and not self.yield then
    self:close()
    self.owner,self.api,self.open,self.slide,self.speed=api.s,api,true,0,0
    self:audio(r.row)
   end
  else
   r.time=r.time+dt
   if r.time>12 then self.resume=nil end
  end
 end
 if not api or self.yield or self.owner and self.owner~=api.s then
  self:close();self.owner=nil;self.api=nil;return
 end
 self.ready=true;self.owner=api.s;self.api=api
 if self.owned and self.owned~=api.s.thread then self:close();return end
 local caller=self.open and self.view and self.view.contact
 if caller and api.calling and api.calling.beside and api.calling.beside(caller) then
  self.request=nil
  self:close()
  return
 end
 local action=self.request;self.request=nil
 if not action and api.key then
  for _,b in ipairs(controls) do if (self.open or b[2]=="toggle") and api.key(b[3]) then action=b[2];break end end
 end
 if action and self.open and self:wheel() then action=action=="right" and "ok" or action=="left" and "back" or action end
 local sound=action and (action=="ok" and "select" or action=="back" and "back" or action=="toggle" and (self.open and "close" or "open") or "scroll")
 self.sent=nil
 if action=="toggle" then
  if self.open then self:away()
  else
   self.open=true;self.slide,self.speed=self.leaving and self.slide or 0,self.leaving and self.speed or 0;self.leaving=nil
   local m=api.incoming
   if sms(m) then self:thread(contact(m),m) else self:home() end
  end
 elseif self.open and action then self:input(action) end
 -- After the key has done its work: only then is it known whether it sent something.
 if sound and api.sound then api.sound(self.sent and "send" or sound) end
 if self.open and self.owned and self.owned~=api.s.thread then self:close();return end
 local v=self.view
 if not self.open then
  v=self.leaving
  if not v then return end
 end
 if Motion.steady() then self.slide,self.speed=self.open and 1 or 0,0
 elseif self.open then
  self.slide,self.speed=Motion.spring(self.slide,self.speed,1,dt,11,1)
  if math.abs(1-self.slide)<.001 and math.abs(self.speed)<.02 then self.slide,self.speed=1,0 end
 else self.slide,self.speed=Motion.spring(self.slide,self.speed,-.5,dt,7.5,1) end
 if not self.open and self.slide<=0 then self.leaving=nil;return end
 if v.call then
  if self.open then api.dial.step(dt) end
  ringing(v)
 end
 if v.ringing and self.open then
  v.ringing,v.rung=v.ringing-dt,v.rung+dt
  if v.ringing<=0 and (v.rung>=M.ring_most or not (api.ring and api.ring.playing())) then v.ringing=nil;v.pick();v=self.view end
 end
 if v.live and self.open then v.live() end
 v.icons=api.icons
 v.theme,v.time,v.progress,v.unread=self.theme,api.time,self.slide,0
 local history=api.s.data.history
 for i=#history,math.max(1,#history-79),-1 do local m=history[i];if sms(m) and not m.read then v.unread=v.unread+1 end end
 if v.key=="home" then v.rows[2].badge=v.unread>0 and tostring(math.min(99,v.unread)) or nil end
 v.fallback=api.fallback;v.digital=api.digital
 return H.draw(v,api.width)
end
return M
