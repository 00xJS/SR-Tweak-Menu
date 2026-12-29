package.path="SRTweakMenu/?.lua;"..package.path
local Phone=require("inner_phone")
local Core=require("inner_circle")
local s=Core.new("solo","test",{random=function() return .2 end,storySeed=11})
s.data.seen.welcome=1
local w={single=true,free=true,control=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",
 linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",known={Lin=true},past={tss01=true}}
local calls,skips=0,0
local api={s=s,w=w,time="21:04",width=function(_,v) return #v*11 end,
 song=function() return "Test song" end,player={status=function() return {state="playing",song="Test song"} end,play=function() end,skip=function() skips=skips+1 end},
 calling={can=function(n) return n=="Lin" and s:level(n)>=3 end,beside=function() local t=api_beside;return t end,start=function(n)
  calls=calls+1
  local c={name=n,text="What."}
  function c:rows() return {{label="Did I call at a bad time?",run=function() c.text="It's always a bad time." end},
   {label="You want to come roll with me?",run=function() c.text,c.over,s.phase="Stay there.",true,"dialing" end},{label="Hang Up",run=function() c.text,c.over="Bye.",true end}} end
  return c
 end},waiting=function() return false end}
-- The row that calls them comes with the field (inner_field.lua, extras).
local callable
api.page=function()
 local pg=require("inner_contacts").page(s,w,function() return true end,nil,true,callable and {choices=function() return {} end,extras=function(_,_,_,n) return {{"Call "..n,function() end}} end} or nil)
 return pg
end
local phone=Phone.new()
local heard={}
api.sound=function(n) heard[#heard+1]=n end
local function last() return heard[#heard] end
-- What inner_menu.lua asks the engine room for: one piece for a picture, one for each letter.
-- What it really takes of the game's drawing room (gameui.lua, UI.cost).
local function weight(ops)
 local n=0
 for _,op in ipairs(ops) do n=n+(op.text and math.ceil((66+2*#op.text)/144) or 1) end
 return n
end
local function tick()
 local ops=phone:frame(api,.25)
 if ops then
  assert(ops[1].image=="phone_base" and weight(ops)<=48,weight(ops))
  for _,v in ipairs(ops) do
   -- On its way it may be lower, never higher or to the side.
   local moving=phone.slide~=1
   local r=require("inner_handset").rect()
   assert(v.x>=math.floor(r[1]) and v.y>=math.floor(r[2]) and v.x+(v.w or 0)<=r[3]+.5 and (moving or v.y+(v.h or 0)<=r[4]+.5))
  end
 end
 return phone.view
end
local function key(k)
 api.key=function(b) return b==k end
 local view=tick()
 api.key=nil
 return view
end
local function press(mask)
 assert(phone:pad(mask,false)&mask==mask)
 local v=tick()
 phone:pad(0,false)
 return v
end
tick();assert(phone:pad(1,false)==0);phone:pad(0)
assert(press(32).title=="Home" and last()=="open")
assert(press(4096).rows[1].label=="Lin" and last()=="select")
local v=press(4096);assert(v.title=="Lin")
-- At the wheel A and B do what they always do, on a pad. W on the keyboard comes through as A and stays the gas.
-- RIGHT and LEFT do the same as A and B in a list there.
do
 api.car=true;tick()
 phone.gasKey=true;assert(phone:pad(4096,false)&4096==0 and not phone.request,"gas");phone:pad(0,false);phone.gasKey=nil
 assert(press(8192).title~="Lin","back");assert(press(4096).title=="Lin","picked")
 assert(press(4).title~="Lin","back")
 assert(press(8).title=="Lin","picked")
 api.car=nil;tick()
end
local before=#s.data.history
press(4096);assert(s.phase=="conversation")
press(4096);assert(phone.view.rows[1])
press(4096);assert(s.phase=="idle")
local mine=0;for i=before+1,#s.data.history do if s.data.history[i].who=="Playa" then mine=mine+1 end end
local sent=0;for _,n in ipairs(heard) do if n=="send" then sent=sent+1 end end
assert(mine>0 and sent>0 and sent<=mine,"what the player sends sounds sent")
press(32);assert(not phone.open and last()=="close")
tick()
local m={who="Lin",text="You still got that car?",id="new"}
s.data.history={m}
api.incoming=m
assert(press(32).body==m.text and m.read and phone.view.left=="Reply")
api.incoming=nil
assert(key("ENTER").title=="Lin")
key("F7");tick()
s.data.history={{archived=true,who="Lin",text="Last week.",read=true},m}
key("F7");key("DOWN");assert(last()=="scroll");key("ENTER");assert(key("ENTER").body==m.text and last()=="select")
assert(key("LEFT").left=="Messages");assert(key("RIGHT").left=="Reply")
key("BACKSPACE");key("BACKSPACE");assert(last()=="back")
assert(phone.view.title=="Home" and phone.view.index==2,"home comes back where it was left")
key("UP");key("UP");assert(key("ENTER").title=="Theme" and phone.view.index==1 and phone.view.rows[1].dot);key("DOWN");key("ENTER");assert(phone.theme==2)
key("UP");key("ENTER");key("DOWN");key("ENTER");assert(skips==1 and phone.view.now.text=="Test song" and phone.view.index==2)
phone:frame(nil,0);assert(not phone.open and not phone.ready)
s.level=function() return 3 end;callable=true
-- Dial is for numbers. Nobody's name is in it: they are called from Contacts (2.6.181).
tick();key("F7");key("DOWN");key("DOWN");key("ENTER");assert(phone.view.title=="Dial")
for _,r in ipairs(phone.view.rows) do assert(r.label~="Lin","a name in Dial") end
key("BACKSPACE");key("UP");key("UP");key("ENTER");key("ENTER");assert(phone.view.title=="Lin")
local function call()
 for i,r in ipairs(phone.view.rows) do if r.label=="Call Lin" then phone.view.index=i;return key("ENTER") end end
 error("no way to call Lin")
end
call()
assert(calls==0 and phone.view.body=="Calling Lin..." and phone.view.right=="Hang Up")
-- It rings for a moment, then somebody is there, and every answer is one more line of theirs.
for _=1,12 do tick() end
assert(calls==1 and phone.view.body=="What." and phone.view.left=="Talk")
key("ENTER");assert(#phone.view.rows==3 and phone.view.title=="Lin");key("ENTER");assert(phone.view.body=="It's always a bad time.")
key("ENTER");key("DOWN");key("DOWN");key("ENTER");assert(phone.view.body=="Bye." and phone.view.left=="OK");key("ENTER");assert(phone.view.title=="Lin" and phone.view.rows)
-- The key that goes back hangs up, also while it rings.
call();assert(phone.view.body=="Calling Lin...");key("BACKSPACE");for _=1,12 do tick() end;assert(phone.view.title=="Lin" and phone.view.rows and calls==1)
-- Somebody who stands right there says it out loud: no call, and the phone is back on its first page.
api_beside="I'm right here."
call();for _=1,12 do tick() end;assert(calls==1 and phone.open and phone.view.title=="Home",phone.view.title)
api_beside=nil;key("ENTER");key("ENTER");assert(phone.view.title=="Lin")
call();for _=1,12 do tick() end;key("ENTER");assert(phone.view.contact=="Lin")
api_beside=true;tick();assert(not phone.open and not phone.view)
api_beside=nil;tick();press(32);key("ENTER");key("ENTER");assert(phone.view.title=="Lin")
-- Asked along, they say so, and the phone is put away.
call();for _=1,12 do tick() end;key("ENTER");key("DOWN");key("ENTER");assert(phone.open and phone.view.body=="Stay there." and s.phase=="dialing")
key("ENTER");for _=1,20 do tick() end;assert(not phone.open)
s.phase="idle";tick();press(32)
phone:pad(2);tick();assert(phone.view.index==2);phone:pad(2);tick();assert(phone.view.index==2)
phone:pad(2,true);tick();assert(not phone.open)
phone:pad(0);tick();press(32)
api.s={};tick();assert(not phone.owner and not phone.open)
api.s=s;api.fallback=true
tick();api.key=function(k) return k=="F7" end
local ops=phone:frame(api,.25)
assert(ops[1].image=="ui_menu_box_base_c")
for _,op in ipairs(ops) do assert(op.image~="phone_base") end
api.key=nil
phone:frame(nil,0)
api.fallback=nil
local long={who="Lin",text=string.rep("Long message ",15)}
s.data.history={long}
api.incoming=long;tick();key("F7")
assert(phone.view.maxScroll>1)
key("DOWN");assert(phone.view.scroll==2)
phone:frame(nil,0)
for i=1,100 do
 tick();press(32);press(32);assert(not phone.open and not phone.owned and not phone.page)
end
print("handset: input, contacts, messages, dial, settings, track, interruption OK")
local H=require("inner_handset")
local function lum(c)
 local function f(n) local x=n/255;return x<=.04045 and x/12.92 or ((x+.055)/1.055)^2.4 end
 return .2126*f(c[1])+.7152*f(c[2])+.0722*f(c[3])
end
local function near(a,b) for k=1,3 do if math.abs(a[k]-b[k])>1 then return false end end return true end
local function raw(p) return {p[1]*.52,p[2]*.52,p[3]*.52} end
local reply="I can't tell you that, but if you keep asking me I might just have to show you where I left it."
for i,t in ipairs(H.themes) do
 assert(lum(t[2])<lum(t[4]) and lum(t[4])<lum(t[5]))
 local list=function(n) local rows={} for k=1,n do rows[k]={label="Row "..k} end return rows end
 local views={
  {title="Home",rows=list(6),index=2},{title="Lin",body="You ready?"},{title="Theme",rows=list(5),index=5},
  {title="Lin",body=string.rep("Long message ",15),counter="2/3",older=true,newer=true},{title="Lin",rows=list(4),index=1}}
 views[5].rows[1].label=reply
 for n,v in ipairs(views) do
  v.theme,v.time,v.unread,v.digital=i,"11:58",12,7
  local ops=H.layout(v,api.width)
  assert(weight(ops)<=48,weight(ops))
  -- Nothing of the stock blue is left at the edges: the panels meet and cover the whole display.
  local at=H.screen[2]
  for k=2,5 do
   local op=ops[k]
   assert(op.x==912+H.screen[1] and op.w==H.screen[3] and op.y==226+at,k);at=at+op.h
  end
  assert(at==H.screen[2]+H.screen[4])
  local rowTop,rowEnd
  for _,op in ipairs(ops) do
   if op.x==954 and op.w>=213 and op.image and near(op.colour,raw(t[2])) and op.y>=380 and op.y<522 then
    assert(not rowTop);rowTop,rowEnd=op.y,op.y+op.h
    assert(op.y+op.h<=522,"selection stays off the soft keys")
   end
  end
  assert((rowTop~=nil)==(v.rows~=nil))
  for _,op in ipairs(ops) do
   if op.text then
    assert(op.font==7 and op.x>=912+45 and op.x+api.width(7,op.text)*op.size<=912+258)
    if op.text=="11:58" then assert(math.abs(op.x+api.width(7,op.text)*op.size-1166)<.01) end
    local y=op.y-226
    local bg=(y<126 or y>=296) and t[4] or y<154 and t[4] or rowTop and op.y>=rowTop and op.y<rowEnd and t[2] or t[5]
    local a,b=lum(bg),lum(op.colour)
    assert((math.max(a,b)+.05)/(math.min(a,b)+.05)>=4.5,t[1].." "..op.text)
   end
  end
  if n==5 then
   local said={}
   for _,op in ipairs(ops) do if op.text and op.y>=rowTop and op.y<rowEnd then said[#said+1]=op.text end end
   assert(table.concat(said," ")==reply,"a long reply can be read whole")
  end
 end
end
-- Every row can be reached and is drawn whole, whatever the lengths around it.
for total=1,9 do for index=1,total do for _,size in ipairs({1,3,8,14}) do
 local rows={}
 for k=1,total do rows[k]={label=string.rep("word ",k==index and size or 2)..k} end
 local seen=false
 for _,op in ipairs(H.layout({title="T",rows=rows,index=index,theme=1,time="1",unread=0,digital=7},api.width)) do
  if op.text and op.y>=380 and op.y<522 then
   assert(op.y+17<=522,"cut off")
   if op.text:match("(%d+)$")==tostring(index) then seen=true end
  end
 end
 assert(seen,total.." "..index.." "..size)
end end end
-- An older text that waits still marks its sender, and going away takes a moment but not the controls.
s=Core.new("solo","test",{random=function() return .2 end,storySeed=11})
api.s=s;s.data.seen.welcome=1
s.data.history={{who="Lin",text="One.",id="a"},{who="Playa",contact="Lin",text="Two.",id="b"}}
api.incoming=nil;phone:frame(nil,0);tick();key("F7")
assert(phone.view.rows[2].badge=="1")
key("DOWN");key("ENTER");assert(phone.view.title=="Messages" and phone.view.rows[1].dot)
key("ENTER");assert(phone.view.counter=="2/2" and phone.view.older and not phone.view.newer)
key("LEFT");assert(phone.view.counter=="1/2" and phone.view.newer and not phone.view.older and s.data.history[1].read)
key("BACKSPACE");assert(not phone.view.rows[1].dot)
key("BACKSPACE");assert(phone.view.index==2)
key("UP");key("ENTER");assert(phone.view.title=="Contacts","a short heading")
key("ENTER");assert(phone.view.title=="Lin");key("BACKSPACE");assert(phone.view.title=="Contacts")
key("BACKSPACE");assert(phone.view.title=="Home" and phone.view.index==1)
api.key=function(k) return k=="BACKSPACE" end
local out=phone:frame(api,.05);api.key=nil
assert(not phone.open and out and out[1].y>require("inner_handset").rect()[2]+1 and phone:pad(1,false)==0);phone:pad(0)
assert(phone:frame(api,.05)[1].y>out[1].y);for _=1,8 do phone:frame(api,.05) end;assert(not phone.leaving)
key("F7");key("F7");phone:frame(nil,0);assert(not phone.leaving)
-- Straight up from below the screen to its place and straight down again: no sideways, no overshoot, no jerk.
do
 local r=H.rect()
 assert(math.abs(r[4]-r[2]-446*H.scale)<.01 and r[4]-r[2]<330 and r[3]==1236 and r[4]==676,"small, in the corner")
 local step=1/60
 local X
 local function base(o)
  if not o then return end
  X=X or o[1].x
  assert(o[1].x==X,"it moved sideways")
  return o[1].y
 end
 local function f7(dt) api.key=function(k) return k=="F7" end;local o=phone:frame(api,dt or step);api.key=nil;return o end
 local y=base(f7());assert(y>715,"it starts off the screen: "..y)
 local speed,frames=nil,0
 while phone.slide~=1 do
  frames=frames+1
  local n=base(phone:frame(api,step))
  assert(n<=y and n>=math.floor(r[2]),"up only, and not past its place")
  assert(math.abs((y-n)-(speed or y-n))<9,"a jerk of "..((y-n)-(speed or 0)));speed=y-n;y=n
  assert(frames<80)
 end
 assert(math.abs(y-r[2])<=.5)
 -- Turned round half way there is no jump.
 phone:away();local a;for _=1,10 do a=base(phone:frame(api,step)) end
 assert(a>r[2]+5 and a<715)
 local b=base(f7());assert(math.abs(b-a)<20,"no jump: "..a.." to "..b)
 for _=1,90 do phone:frame(api,step) end
 phone:away();local last,n=0,0
 while true do
  n=n+1;local c=base(phone:frame(api,step))
  if not c then break end
  assert(c>=last and n<30);last=c
 end
 assert(last>690 and n>12 and not phone.leaving,"gone from "..last.." after "..n)
 -- One very slow frame on the way does not make it leap.
 f7();local c=base(phone:frame(api,step));local d=base(phone:frame(api,.25));assert(c-d<75,"leap "..c-d)   -- (three ordinary frames at its fastest are 68)
 for _=1,60 do phone:frame(api,.05) end;assert(phone.slide==1)
 -- Movement switched off: it is there, and it is gone.
 local was=package.loaded.hud_settings;package.loaded.hud_settings={values={motion=false}}
 phone:away();assert(not phone:frame(api,step))
 assert(math.abs(base(f7())-r[2])<=.5);package.loaded.hud_settings=was
 phone:frame(nil,0)
end
print("handset: themes, long replies, scrolling, unread marks, going away OK")
