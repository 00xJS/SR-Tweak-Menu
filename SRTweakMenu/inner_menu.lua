local Core=require("inner_circle")
local G=require("game")
local M={}
local Answers=require("inner_answers")
local Dialog=require("inner_dialog")
-- The box in the car and the box on foot are never up together.
function M.answerPad(buttons,blocked)
 -- Behind the pause menu, and for the press that closes it, the boxes wait. They are not closed.
 if M.frozen or M.thaw then return Answers.box:pad(buttons,true)|Dialog.box:pad(buttons,true) end
 return Answers.pad(buttons,blocked)|Dialog.pad(buttons,blocked)
end
local loaded,Phone=pcall(require,"inner_phone")
local handset=loaded and Phone.new()
function M.phoneVisible()
 return handset and not M.dead and not M.phoneError and (handset.open or handset.leaving) or false
end
local Ringer=require("inner_ringer")
local ringer=Ringer.new()
local Alert,Space=require("inner_alert"),require("hud_space")
local alert=Alert.new()
local theme={id="inner_phone_theme",label="Phone Theme",kind="value",v=1,min=1,max=5,step=1,needs="none",
 fmt=function(v) return (require("inner_handset").themes[math.floor(v)] or {tostring(v)})[1] end}
local phoneKeys={"UP","DOWN","LEFT","RIGHT","ENTER","BACKSPACE","SPACE"}
local function ownKeys(active,menuOpen)
 if not handset or (handset.keys==true)==active or not wml.take_key then return end
 handset.keys=active
 if not active and menuOpen then return end
 for _,k in ipairs(phoneKeys) do wml.take_key(k,active) end
end
-- The phone is a part of it since 2.6.183: there is no switch for it any more, and what an older version saved does not count.
local phoneOption={v=true}
M.phoneOption=phoneOption
function M.phonePad(buttons,blocked)
 if not handset or M.dead then return 0 end
 return handset:pad(buttons,blocked or not phoneOption.v or M.phoneError,M.frozen or M.thaw~=nil)
end
local function pressed(k) return not M.thaw and wml.key_pressed and wml.key_pressed(k) end
local session,world,serial=nil,nil,0
local enabled={id="inner_enabled",label="Inner Circle",kind="toggle",needs="none",v=false,help="Texts, calls and visits from the Saints while you play alone."}
local function stop()
 if session then
  if session.phase=="mission" then world[session.mission]="unknown" end
  world.free,world.recovering,world.paused=true,false,false
  session:stop("manual")
 end
end
local function reset()
 stop()
 session,world=nil,nil
end
local function start(lowTrust,before)
 serial=serial+1
 world={single=true,free=true,replay=false,forced=false,tss01="complete",julius=true,linIntroduced=true,
 wr06="unstarted",wr07="unstarted",access=true,car=true,seat=true,actorSlot=true,modelSlot=true,
 unique=true,path=true,partySpace=true,vehicle="demo",control=true,confirmed=true}
 world.vk02,world.lc03,world.wr04="unstarted","unstarted","unstarted"
 world.shopOpen,world.rollerzShop=true,true
 world.counts={tags=0,vandalism=0,hijacking=0,fraud=0,cds=0}
 world.known={Julius=true,Lin=true,Gat=true,Dex=true,Troy=true,Aisha=true}
 world.arrested,world.epilogue,world.dexAvailable=false,false,true
 world.troy,world.aishaPrivate,world.vk04a="early",true,"unstarted"
 session=Core.new("demo"..serial,"demo",{
  storySeed=serial*7919,dialogueSeed=serial-1, reserve=function(id) return id end,release=function() end,valid=function() return true end,
  random=function() return .2 end,alwaysAnswers=true,joined=function(id) return world.join==id end,transfer=function() end})
 session.data.trust=lowTrust and 0 or 20
 if before then
  world.tss01="unstarted"
  return "Complete Canonized in Mission simulation"
 end
 session:sync(world)
 return session.data.history[1].text
end
local function safe()
 return M.F.enabled and enabled.v and wml.read_u8(G.MULTIPLAYER)==0 and G.playing(G.player())
end
local preview,lastClock,bridge
local ME,PLAYERS,NEXT=0x8309ABEC,0x8309AC54,4100
-- The game's list of active players holds the local player as well. Anybody else in it
-- is a co-op partner. Nil while there is no local player to compare with.
local function partner()
 local me,first=wml.read_u32(ME),wml.read_u32(PLAYERS)
 if me==0 then return nil end
 local node=first
 for _=1,32 do
  if node==0 then return false end
  if node~=me then return true end
  if not G.pointer_ok(node) then return true end
  node=wml.read_u32(node+NEXT)
  if node==first then return false end
 end
 return true
end
-- Why live texts cannot run right now, or nil when they can. mission: whether one is on does not matter.
local function blocked(mission)
 if not M.F.enabled then return "SR Tweaks is off" end
 if not enabled.v then return "Turn on Enable Inner Circle" end
 if wml.read_u8(G.MULTIPLAYER)~=0 then return "Multiplayer" end
 if wml.read_u8(0x8370DB31)~=0 then return "Mission replay" end
 if not mission and (wml.read_u32(0x82B31080)~=0 or wml.read_u32(0x82B3106C)~=0) then return "Finish the mission first" end
 local with=partner()
 if with==nil then return "No player yet" end
 if with then return "Co-op partner present" end
 if not mission and wml.read_u8(0x8370DB32)~=0 then return "Finish the mission first" end
 if G.player()==0 or G.in_cutscene() or G.screen_up() or G.in_front_end() then return "Get back to free roam" end
end
local function solo() return blocked()==nil end
-- In a mission, a stronghold or an activity, with the player at the controls: the phone can be read.
local function reading() return blocked()~=nil and blocked(true)==nil end
local partnerTicks=0
local field,lastTick,linkWait,talkAsked=nil,nil,0,false
local hush=require("inner_quiet").new()
-- The running game's session and the people it owns belong together.
local function link(ctx)
 local gen=bridge:activate()
 if gen then field:link(bridge.live.s) end
 return gen
end
-- Somebody at the church. Opens the menu on their page, and ends when they are left behind.
local function visit(ctx)
 local who,s=field.talk,bridge.live.s
 if not who or not s then return end
 if field:brush(s,bridge.live.w) then return end
 local function current()
  if bridge.failed or s~=bridge.live.s or not solo() or not field.crew:valid(who.id) then return false end
  local obj,p=field.crew:object(who.id),G.player()
  return obj~=nil and p~=0 and require("inner_crew").distance(G,p,obj)<5
 end
 local pg
 local function make()
  pg=require("inner_contacts").page(s,bridge.live.w,current,who.name,true,field)
  pg.visitor=true
  return pg
 end
 -- In the menu only when the box could not be drawn earlier.
 local shown
 if M.boxError then shown=require("menu").show_page(ctx,"Gameplay",make)
 else Dialog.open(make(),who.name);shown=true end
 if shown then
  local h=field.hall.V:get(who.id)
  if h then h.interrupted,h.health=nil,nil end
  field.talkTo,field.visitPage,field.visitBroken=who.id,pg,nil
 end
end
-- The controller's half of the talk button. Returns what the game should not see.
local hold,press,held=nil,0,0
-- While the box is up on foot, LT and RT throw no punches at whoever is being talked to.
local FISTS=0x10000|0x20000
function M.pad(buttons)
 local mine=not M.dead and not M.frozen and enabled.v and M.F and M.F.enabled and M.F.innerCar and M.F.innerCar.near and 0x8000 or 0
 if field and field.talk and not M.dead and hold and buttons&hold==hold and buttons&press~=0 then
  mine=mine|press
  if held&press==0 then talkAsked=true end
 end
 held=buttons
 M.jumpHeld=(M.jumpHeld or 0)&buttons
 if (Answers.active or Dialog.page or field and field.visitPage) and not M.dead then
  M.jumpHeld=0x4000|0x1000|0x0100
  local p=G.player()
  if p~=0 and not G.vehicle_object(p) then mine=mine|FISTS end
 end
 return mine|M.jumpHeld|(talkAsked and (buttons&0x5100) or 0)
end
-- What is said now is said by somebody who is there, or in a mission. It is no text.
local function spoken(s)
 return s.phase=="driving" and s.rider or s.result~=nil or s.phase=="mission" or s.phase=="resolving"
end
local Backup=require("inner_backup")
local function drawPhone(ctx,ui,dt,card)
 local s,w=bridge.live.s,bridge.live.w
 local read=reading()
 if not s or not s:unlocked() or s.phase=="resolving" or w.recovering or w.down or not read and (s.result or not w.control or w.forced or w.paused)
  or not ui.ready() then return end
 if not handset.open and not handset.leaving and not handset.request and not pressed("F7") then
  if handset.owner and handset.owner~=s then handset:frame(nil,0) end
  handset.ready=true;handset.owner=s;M.phoneFrame=true
  return
 end
 if not handset.open and not handset.request and pressed("F7") then handset.request="toggle" end
 local incoming=card and card:now()
 local m
 if incoming and not incoming.ours then
  local h=s.data.history
  for i=#h,math.max(1,#h-79),-1 do
   if h[i].who==incoming.who and h[i].text==incoming.text then m=h[i];break end
  end
 end
 local api={s=s,w=w,incoming=m,key=function(k) return k~="F7" and pressed(k) end}
 api.car=field.wheel
 api.repair=function(name)
  if read or bridge.live.s~=s or not solo() then return end
  local p=G.player()
  if p==0 then return end
  local at=p+G.P.CASH
  return require("inner_keys").settle(s,w,name,wml.read_u32(at),function(cost)
   local cash=wml.read_u32(at)
   if cash<cost or cash>0x7fffffff then return false end
   wml.write_u32(at,cash-cost)
   return true
  end)
 end
 api.nearText=function(name)
  if not require("inner_street").near(w,name) then return end
  local msg=require("inner_late").line(s,w,name,"beside") or require("inner_street").shy(s,name)
  if msg then field.api.say(name,msg);return true end
 end
 api.storyNow=read and field.world:running() or nil
 handset.gasKey=wml.key_down and wml.key_down("W") or nil
 field.phoneOut=handset.open
 api.digital=ui.phoneDigital
 api.icons=ui.carfx~=nil
 M.dialer=M.dialer or require("inner_dialer").new(G,field.guard)
 api.dial={start=function(n) return M.dialer:start(ctx,n) end,step=function(t) M.dialer:step(ctx,t) end,stop=function() M.dialer:stop(ctx) end,
  tone=function() M.dialer:tone(ctx) end,known=function() return M.dialer:known() end,cheats=function() return M.dialer:cheats() end,activate=function(c) return M.dialer:activate(ctx,c) end}
 -- The ring at the other end of a call to one of the six. It is heard in a mission as well.
 api.ring={start=function() M.dialer:tone(ctx) end,playing=function() return M.dialer:playing(ctx) end,stop=function() M.dialer:stop(ctx) end}
 if read then api.dial=nil end
 api.width=function(font,text) return ui.width(ctx,font,text) end
 api.page=function()
  if read then
   local id=Backup.on(field.world)
   return id and Backup.page(field,s,w,id) or "Not now"
  end
  return bridge:page(solo)
 end
 api.waiting=function(name) return not read and bridge:waiting(s) and (s.rider or s.checkin or "Lin")==name end
 api.song=function()
  local song=M.F.music and M.F.music.song
  local filename=song and song:match("([^/]+)$")
  if not filename then return end
  local base=filename:lower():gsub("%.%w+$","")
  for _,track in ipairs(require("inner_tips").tracks) do
   if track[1]:lower():gsub("%.%w+$","")==base then return track[3] end
  end
  return filename:gsub("%.%w+$",""):gsub("_"," ")

 end
 M.player=M.player or require("inner_player").new(G,field.guard)
 local player=M.player
 api.player={status=function() return player:status() end,lists=function() return player:lists() end,play=function() return player:play(ctx) end,
  skip=function(way) return player:skip(ctx,way) end,shuffle=function() return player:shuffle(ctx) end,again=function() return player:again() end,
  choose=function(list) return player:choose(ctx,list) end,create=function() return player:create(ctx) end,editor=function() return player:editor() end}
 local Call=require("inner_call")
 api.calling={can=function(name) if read then return Backup.can(field,s,w,name,Backup.on(field.world)) end return solo() and Call.can(s,w,name) end,
  start=function(name) if read then return Backup.start(field,s,w,name,Backup.on(field.world)) end return Call.start(s,w,name) end,beside=function(name) return field:called(s,w,name) end}
 local keyboard=handset.open and pressed("F7")
 if keyboard then handset.request="toggle" end
 if handset.open or handset.request or handset.leaving then
  local minute=field.world:minute()
  api.time=minute and string.format("%02d:%02d",minute//60%24,minute%60) or "--:--"
  -- As much as the last picture took, and a little more.
  if not ui.room((M.phoneCost or 36)+12,76000,2850) then
   -- One crowded frame does not put the phone away. A crowded second does.
   M.phoneCrowded=(M.phoneCrowded or 0)+1
   M.phoneFrame=handset.open and M.phoneCrowded<30 or nil
   return
  end
  M.phoneCrowded=0
  if not ui.bitmap_ready(ui.bitmap(ctx,"phone_base")) then
   if not M.phoneMissing then
    M.phoneMissing=true
    wml.log("[IC phone] phone_base unavailable, text fallback")
   end
   api.fallback=true
  end
 end
 M.phoneFrame=true
 if not handset.open then handset.theme=math.max(1,math.min(5,math.floor(theme.v))) end
 api.sound=function(name) Ringer.play(name,function(stock) ui.sound(ctx,stock) end) end
 local ops=handset:frame(api,dt)
 theme.v=handset.theme
 if ops then
  M.phoneCost=ui.cost and ui.cost(ops) or nil
  if m and m.read and m.channel~="in person" and card:now()==incoming then card.card=nil end
  M.liveOps=ops;ui.message=ops
  field.talk=nil;talkAsked=false
  return true
 end
end
-- The notification for texts that wait. Not while the phone is out: it shows them itself.
local function drawAlert(ctx,ui,dt)
 if handset.open or ringer:unread()==0 then alert:hide() end
 if not alert:up() then return end
 local more={}
 for _,list in ipairs({ui.goal or false,ui.talk or false,not handset.open and not handset.leaving and ui.message or false}) do
  more[#more+1]=list and ui.bounds(ctx,list) or nil
 end
 ui.alert=alert:frame(dt,function(w,h,right,bottom) return Space.above(w,h,right,bottom,more) end,
  function(font,text) return ui.width(ctx,font,text) end,ui.bitmap_ready(ui.bitmap(ctx,"ui_dialog_box_c")))
end
local function updateLive(open,ctx)
 if field then field.private=nil end
 local ui=require("gameui")
 if M.liveOps and ui.message==M.liveOps then ui.message=nil end
 M.liveOps=nil
 ui.task,ui.talk,ui.goal,ui.outing,ui.alert=nil,nil,nil,nil,nil
 if bridge.failed or wml.read_u8(G.MULTIPLAYER)~=0 then
  if bridge.crc then bridge:clear() end
  return
 end
 local state=wml.read_u32(0x82B31080)
 -- States 7 to 9 are a replay. 10 is the next mission of a chain.
 if wml.read_u8(0x8370DB31)~=0 or state>=7 and state<=9 then require("inner_repayment").reset(field);return end
 -- The local player can be swapped for a moment, so a partner has to stay in the list.
 local active=wml.read_u32(0x82B3106C)
 -- A route left from a session that has ended. Never touched while a mission may own it.
 if field.marked and not bridge.live.s and active==0 then field:unmark(ctx) end
 partnerTicks=partner() and partnerTicks+1 or 0
 if partnerTicks>=30 then
  if bridge.crc then
   wml.log("[IC] co-op partner seen, live texts ended")
   field:clear(ctx,G.player())
   local route=field.marked
   bridge:part()
   field.marked=route
  end
  return
 end
 local now,p=wml.read_u32(0x827AA6E0),G.player()
 local dt=lastTick and math.min(.25,(now-lastTick)%1800000000/1000) or 0
 lastTick=now
 local free=solo()
 if not enabled.v or not M.F.enabled then
  require("inner_repayment").reset(field)
  field.tipRoute=nil
  if (next(field.tags.icons) or field.tags.rates) and p~=0 and active==0 then field.tags:clear(ctx) end
  field.hall.wasOff=true
  -- Switched off: whoever is out goes home, and nobody new comes.
  if field.marked and active==0 then field:unmark(ctx) end
  if p~=0 then
   field.jobs:leave(ctx,p)
   if field.voxel.car then field.voxel:leave(ctx,p)
   elseif free and #field.voxel.left>0 then
    field.voxel.tidyWait=(field.voxel.tidyWait or 0)-dt
    if field.voxel.tidyWait<=0 then
     field.voxel.tidyWait=.5
     field.voxel:tidy(ctx,p,{G.vec(p+20)},true)
    end
   end
  end
  if #field.crew.list>0 then
   if bridge.live.s then bridge:stop() end
   field:stop()
   if p~=0 then field.crew:tick(ctx,p,dt,true) end
  end
 end
 if not bridge.live.s then
  linkWait=linkWait-dt
  if not free or not bridge.crc or linkWait>0 then return end
  linkWait=2
  if not link(ctx) then return end
 end
 -- The pause menu: whatever is going on waits behind it, exactly as it is. Only her garage bill is kept, since the
 -- shop's own page counts as a menu, too, and what a save needs.
 if G.screen_up() and not G.in_front_end() and bridge.live.s and p~=0 and enabled.v and M.F.enabled then
  if bridge.live.s.rim then field:sense(ctx,p,bridge.live.s,bridge.live.w,dt,false,true,active==0 and state==0,active~=0) end
  bridge:update(now,false,true,p)
  M.frozen=bridge.live.s~=nil
  return
 end
 if M.wasFrozen then M.thaw=.25 end
 local mission
 -- A story mission brings its own cast. Activities and strongholds do not.
 mission=active~=0 and G.pointer_ok(active) and wml.read_u32(active+44)==0
 -- The screens before and after a mission. Behind a stronghold or an activity there is no cast to make room for, and
 -- whoever came along stays (2.6.182: they were gone when it was over). Not known yet which it is: a moment.
 if active~=0 then M.side,M.between=not mission,0
 elseif state==0 then M.side,M.between=nil,0
 else M.between=(M.between or 0)+dt end
 -- Whoever was called during this mission stays, also behind it, unless another one follows at once.
 local keep=field.world and field.world:running()
 if active~=0 then M.last=keep end
 keep=keep or state~=10 and M.last or nil
 if (mission or state~=0 and active==0 and not M.side and (state==10 or M.side==false or M.between>1)) and field.crew:others(keep) then field:clear(ctx,p,keep) end
 field.fight=reading() and active~=0
 local s,w=bridge.live.s,bridge.live.w
 if enabled.v and M.F.enabled and s and w and w.single and w.replay==false then
  if keep=="wr07" and field.fight and s.searchWait then
   local text=require("inner_late").search(s,w,dt)
   if text then bridge.live.card:push("Gat",text) end
  elseif keep~="wr07" then s.searchWait=nil end
  if keep=="wr06" and bridge.lights then
   bridge.lights=nil
   field.crew.separate=true
  elseif keep=="wr07" and bridge.shore and field.fight then
   local n=#s.data.history
   if require("inner_late").shore(s,w) then
    bridge.shore=nil
    if #s.data.history>n then bridge.live.card:push("Gat",s.data.history[n+1].text) end
   end
  end
 end
 if enabled.v and M.F.enabled then
  field.talkLine=Dialog.page and select(2,Dialog.saying(0)) or nil
  field:sense(ctx,p,bridge.live.s,bridge.live.w,dt,free,open or Dialog.page~=nil,active==0 and state==0,mission)
 end
 if not open and not Dialog.page and not (handset and handset.open) and bridge.live.s.phase=="conversation" then bridge.live.s:stop("closed") end
 local busy=open or Dialog.page~=nil or preview or ui.screen or ui.prompt or ui.theft or ui.message
 -- Something closed the game last time and stays off now. Said once.
 if field.guard.notice then bridge.live.card:push("Inner Circle",field.guard.notice,true);field.guard.notice=nil end
 -- (a question in the car waits as long as the phone is out)
 bridge.live.w.phone=handset and handset.open or nil
 local card=bridge:update(now,free,busy or handset and handset.open,p)
 local calls=handset and enabled.v and M.F.enabled and phoneOption.v and not M.phoneError
 if not calls then alert:clear() end
 local shows=calls and not busy and free and not M.F.on("hide_hud")
 if shows then
  -- The reminder keeps quiet, and its clock stops, during an activity.
  local rings=ringer:tick(bridge.live.s,card and card:now(),handset.open==true,active==0 and state==0 and dt or 0,
   bridge.live.s and spoken(bridge.live.s),field.hall:saying()~=nil,bridge.live.w)
  if rings then Ringer.play(rings,function(stock) ui.sound(ctx,stock) end) end
  if rings=="message" or rings=="waiting" then alert:show(ringer:unread()) end
 end
 if handset and enabled.v and M.F.enabled and phoneOption.v and not M.phoneError and not busy and not M.cameraBusy and (free or reading())
  and not M.F.on("hide_hud") and not (card and card:now() and card:now().ours) then
  local ok,shown=pcall(drawPhone,ctx,ui,dt,card)
  if not ok then
   M.phoneError=true;M.phoneFrame=nil;wml.log("[IC phone] unavailable this session")
  elseif shown then card=nil end
 end
 -- A text is told by the notification and read on the phone. What is said, and the mod's own words, keep the box.
 -- (2.6.181: what is said stands under the picture like everything else that is said, so the box is the mod's own.)
 if card and calls and not M.alertError and not M.phoneError and card:now() and not card:now().ours then
  local now=card:now()
  if shows and not ringer.texted and not now.told then
   now.told=true
   if ringer.channel~="call" and ringer.channel~="in the car" and not field:saying(now.text) then field.api.say(now.who,now.text) end
  end
  -- It keeps nothing waiting that comes after it.
  if #card.queue>0 and shows then now.left=math.min(now.left,.5) end
  card=nil
 end
 if card then
  M.liveOps=card:ops(function(font,text) return ui.width(ctx,font,text) end,true)
  ui.message=M.liveOps
 end
 if ui.screen or ui.prompt or ui.theft then field.talk=nil end
 if field.visitPage then
  local menu=require("menu")
  local pg=field.visitPage
  local boxed=Dialog.page==pg
  -- Too far off to go on with it: whoever was left standing there says something.
  if boxed and field.visitBroken and free and not open then field.walked=field.talkTo end
  if boxed and (open or field.visitBroken or not free or state~=0 or active~=0) then Dialog.close() end
  if not boxed and open and menu.pages[#menu.pages]==pg and (field.visitBroken or not free or state~=0 or active~=0) then
   menu.dismissVisitor(pg)
  end
  if boxed and not Dialog.page or not boxed and (not open or menu.pages[#menu.pages]~=pg) then
   field.visitPage,field.talkTo,field.visitBroken=nil,nil,nil
  end
 end
 if not open and not Dialog.page then field.talkTo=nil end
 -- A talk that nobody keeps track of any more cannot hold the prompt back.
 if Dialog.page and not field.visitPage then Dialog.close() end
 local asked=talkAsked or field.talk and M.key~="" and pressed(M.key)
 talkAsked=false
 if asked and field.talk and free and not open and not Dialog.page then
  visit(ctx)
  if not Dialog.page then return end
  field.talk=nil
 end
 ui.outing=enabled.v and M.F.enabled and active==0 and state==0 and not G.in_cutscene() and bridge.live.s and field:outing(bridge.live.s) or nil
 if free and active==0 and state==0 and not open and not ui.screen and not ui.prompt and not ui.theft and bridge.live.s and (Dialog.page or not M.F.on("hide_hud")) then
  local H=package.loaded.gta6_mission
  local L=require("loadout")
  require("inner_choice").trim=ui.carfx~=nil
  local look={device=L.device and L.device() or "keys",baked=ui.compacta~=nil,talk=M.key}
  local function measure(font,text) return ui.width(ctx,font,text) end
  local box
  if Dialog.page then
   local ok,ops=pcall(Dialog.frame,ctx,ui,dt,pressed,look,measure)
   if ok then box=ops
   else M.boxError=true;Dialog.page=nil;Dialog.close();wml.log("[IC] talk box off this session: "..tostring(ops)) end
   M.showTalk=box~=nil
  end
  -- A box that was just left goes out in a tenth of a second. The prompt waits for it.
  local gone=not box and Dialog.box:fading(dt,measure)
  ui.task,ui.talk,ui.goal=field:hud(bridge.live.s,measure,not gone and field.talk and L.button_text(),dt,H and H.noticeAt and os.clock()-H.noticeAt<.2,
   look,{Dialog.saying(dt)})
  if box then
   for _,op in ipairs(ui.talk or {}) do box[#box+1]=op end
   box.said=ui.talk and ui.talk.said
   box.top=box.box and box.box.y
   ui.talk,ui.goal=box,nil
  end
  if not busy and not card and not (handset and handset.open) and enabled.v and M.F.enabled then
   M.showAnswers=Answers.frame(bridge.live.s,bridge.live.w,ui,measure,pressed,dt,look,ctx)
   if M.showAnswers then ui.goal=nil end
  end
  gone=not box and not M.showAnswers and (gone or Answers.box:fading(dt,measure))
  if gone and not (ui.talk and ui.talk.box) then
   for _,op in ipairs(ui.talk or {}) do gone[#gone+1]=op end
   gone.said=ui.talk and ui.talk.said
   ui.talk,ui.goal=gone,nil
  end
 end
 -- Who is talked to has the screen (inner_quiet.lua).
 local quiet
 if p~=0 and enabled.v and M.F.enabled and bridge.live.s and not M.F.on("hide_hud") then
  local view=handset and handset.open and handset.view
  quiet=hush:want({mission=active~=0 or state~=0 or not free,outing=field:outing(bridge.live.s),car=G.vehicle_object(p)~=nil,
   page=Dialog.page~=nil and M.showTalk,line=Dialog.left~=nil,call=view and view.call~=nil,at={G.vec(p+20)},health=wml.read_f32(p+G.P.HEALTH)})
 end
 if quiet=="all" then ui.task,ui.goal=nil,nil end
 ui.hush(quiet)
 -- Last, when everything it has to stand clear of is known. While the game is busy it waits with its time left.
 local w=bridge.live.w
 if shows and quiet~="all" and bridge.live.s and not M.cameraBusy and w.control and not w.down and not w.recovering and not w.paused and not w.forced and not M.alertError then
  local ok,err=pcall(drawAlert,ctx,ui,dt)
  if not ok then M.alertError=true;ui.alert=nil;wml.log("[IC phone] notification off this session: "..tostring(err)) end
 end
end
local lastDark
function M.tick(open,ctx)
 -- Before everything else, and whatever else is switched off: a black screen of ours has to end.
 if field and field.screen then
  local now=wml.read_u32(0x827AA6E0)
  field.screen:tick(ctx,lastDark and math.min(.25,(now-lastDark)%1800000000/1000) or 0)
  lastDark=now
 end
 if bridge and M.dead and not bridge.failed and not bridge.suspended and bridge.crc then
  M.dead,lastTick,linkWait=nil,nil,0
 end
 if bridge and not M.dead then
  M.showAnswers,M.showTalk=nil,nil;M.phoneFrame=nil
  require("gameui").hush(nil)
  -- On its way to the playlist editor. That goes on while the pause menu is up.
  if M.player then M.player:tick() end
  M.wasFrozen,M.frozen=M.frozen,nil
  local ok,err=xpcall(updateLive,debug and debug.traceback or tostring,open,ctx)
  if M.F then M.F.innerCar=ok and not M.dead and field and field.private or nil end
  if M.thaw then
   local now=wml.read_u32(0x827AA6E0)
   M.thaw=M.thawAt and M.thaw-math.min(.1,(now-M.thawAt)%1800000000/1000) or M.thaw
   M.thawAt=now
   if M.thaw<=0 then M.thaw,M.thawAt=nil,nil end
  end
  if ok and M.frozen then
   if handset and handset.resume then handset:frame(nil,0) end
   ownKeys(false,open)
   return
  end
  if handset and (not ok or not M.phoneFrame) and (handset.ready or handset.owner or handset.open or handset.request) then handset:frame(nil,0) end
  -- The phone is away or shows something else: the call is over.
  if M.dialer and (M.dialer.handle or M.dialer.state) and not (handset and handset.open and handset.view and (handset.view.call or handset.view.keypad or handset.view.ringing)) then M.dialer:stop(ctx) end
  if field then
   local v,q=handset and handset.open and handset.view,G.player()
   field.activeCaller=v and v.contact or nil
  end
  if not ok or not M.showAnswers then Answers.reset() end
  if Dialog.page and (not ok or bridge.failed or not bridge.live.s or not enabled.v or not M.F.enabled) then pcall(Dialog.close) end
  if not M.showTalk then Dialog.box:hide() end
  ownKeys(handset and handset.open==true or Dialog.page~=nil,open)
  if not ok then
   M.dead=true
   wml.log("[IC] live paused "..tostring(err))
   pcall(function() field:clear(ctx,G.player()) end)
   local kept,why=pcall(bridge.quarantine,bridge)
   if not kept then bridge.failed=true;wml.log("[IC] snapshot failed "..tostring(why)) end
   local ui=require("gameui")
   ui.task,ui.talk,ui.goal,ui.outing,ui.alert=nil,nil,nil,nil,nil
  end
 end
 if preview then
  local ui=require("gameui")
  if ui.message==M.ops then ui.message=nil end
  if not enabled.v or not M.F.enabled then preview=nil;return end
  local now=wml.read_u32(0x827AA6E0)
  local dt=lastClock and (now-lastClock)%1800000000/1000 or 0
  lastClock=now
  local busy=open or not safe() or ui.screen or ui.prompt or ui.theft or ui.message
  preview:tick(dt,busy)
  if not busy then
   M.ops=preview:ops(function(font,text) return ui.width(ctx,font,text) end,true)
   ui.message=M.ops
   if not preview:now() then preview=nil end
  end
 end
 if session and (not open or not safe()) then reset() end
end
local function phone(ctx,p,it,existing)
 local page=existing or {title="Phone simulation"}
 local rows={}
 local function action(label,fn)
  rows[#rows+1]={kind="action",label=label,needs="none",run=function()
   if not safe() then return "Unavailable" end
   if page.rows~=rows then return "Expired choice" end
   local ok,msg=pcall(fn)
   if not ok then reset();return "Demo stopped" end
   phone(nil,nil,nil,page)
   page.focus=page.rows[1].kind=="header" and 2 or 1
   return msg
  end}
 end
 if not session then
  action("Start simulation",start)
  action("Start at zero trust",function() return start(true) end)
  action("Before Canonized",function() return start(true,true) end)
 else
  local s=session
  local token=s.token
  local function command(label,fn)
   action(label,function()
    if s~=session or s.token~=token then return "Reopen the phone" end
    local previous=s.data.history[#s.data.history]
    fn()
    local last=s.data.history[#s.data.history]
    if last and last.who=="Lin" and last~=previous then return last.text end
    return s.phase.." | "..math.floor(s.rim and s.rim.score or s.score or 0).."%"
   end)
  end
  rows[1]={kind="header",label=s.phase.." | Trust "..s.data.trust.." | "..math.floor(s.score or 0).."%"}
  local function choice(key,label)
   label=label or require("inner_playa").say(key,s:level(s.checkin or "Lin"))
   command(label,function() s:reply(world,key,token) end)
  end
  if s:unlocked() and s.phase=="idle" and not s.result and world.free and world.wr06=="unstarted" and world.wr07=="unstarted" then
   command("Text Lin",function() s:contact(world,false) end)
   if s:level()>=require("inner_circle").call then command("Call Lin",function() s:contact(world,true) end) end
   local lin=require("inner_lin")
   if lin.available(s,world) then command("Rim Jobs favor",function() lin.offer(s,world) end) end
  elseif not s:unlocked() then
   action("Waiting for Julius",function() return "Finish Canonized and return to free roam" end)
  elseif s.result then
   action("Waiting on the last mission",function() return "Answer it in Mission simulation" end)
  elseif s.rim then
   require("inner_rim_menu").rows(s,world,command,rows)
  elseif s.phase=="opening" then
   choice("which");choice("wreck");choice("ride")
  elseif s.phase=="offer" then
   choice("accept");choice("details");choice("later")
  elseif s.phase=="pickup" then
   command("Simulate pickup",function()
    world.driver,world.seated=true,s.owned
    s:step(world,0,token)
   end)
  elseif s.phase=="driving" then
   command("Drive 30 seconds",function()
    world.speed=12
    for i=1,30 do s:step(world,1,token) end
    world.speed=0;s:step(world,0,token)
   end)
   if s.pausePoint and not s.choice then choice("talk");choice("quiet","Stay quiet") end
   for _,event in ipairs({"hospital","arrest","failure","abandoned","abort"}) do
    command("Simulate "..event,function() s:signal(token,event);s:step(world,0,token) end)
   end
  elseif s.phase=="dropoff" then
   command("Park at drop-off",function() world.atDrop=true;world.speed=0;s:step(world,0,token) end)
  elseif s.phase=="dialing" then
   command("Simulate confirmed join",function() world.join=s.owned;s:step(world,0,token) end)
  elseif s.phase=="checkin" then choice("reassure");choice("later") end
  for i=#s.data.history,1,-1 do
   local line=s.data.history[i]
   rows[#rows+1]={kind="action",needs="none",label=line.who.." #"..i,help=line.text,run=function() return line.text end}
  end
 end
 page.rows=rows
 return page
end
function M.noticeBusy()
 return partner()~=false or Dialog.page or Answers.active or (handset and (handset.open or handset.leaving))
end
function M.install(F)
 if M.F then return end
 M.F=F
 local pilot=wml.setting("inner_solo_pilot",false)==true
 local verbose=wml.setting("inner_probe",false)==true
 if not verbose and not pilot then
  local ok=pcall(function() require("inner_probe").install(G,wml,nil,true,true) end)
  if not ok then wml.log("[SRT] Player profile observer unavailable") end
 else
  local ok,err=pcall(function()
   if pilot then
    local save=require("inner_save")
    local world=require("inner_world").new(wml,G.pointer_ok)
    bridge=require("inner_bridge").new(save.open(wml.mod_folder.."/"..save.file,wml.log),wml.log,world)
    field=require("inner_field").new(G,F,world,wml.log)
    bridge.field=field
    local waypoint=package.loaded.waypoint
    if waypoint then waypoint.innerGoal=function()
     if not bridge or bridge.failed or M.dead or not enabled.v or not M.F.enabled then return end
     local s=bridge.live.s
     if not s or not field.fixedGoal or not field.marked or not solo() then return end
     local r=field.tipRoute
     if r and r.owner==s and s.phase=="idle" and field.goalToken==r and field.marked==r.dest
      and not waypoint.routeBusy(true) and field.world:spot(r.id) then
      return field.fixedGoal,r
     end
     local car=s.task or s.data.theftJob
     if car and field.goalToken==car and s.phase=="idle" and not waypoint.routeBusy(true) then return field.fixedGoal,car end
     if not s.token or field.goalToken~=s.token then return end
     if s.phase=="pickup" or s.phase=="dropoff" or s.phase=="rim_find" or s.phase=="rim_pickup" or s.phase=="rim_drop"
      or s.job and s.phase=="driving" and s.job.stage~="lose" then
      return field.fixedGoal,s.token
     end
    end end
    local wired,reason=pcall(function()
     return require("inner_checkout").install(G,field,function()
      if bridge and not bridge.failed and not M.dead and M.F.enabled and enabled.v and
       wml.read_u8(G.MULTIPLAYER)==0 and wml.read_u8(0x8370DB31)==0 and partner()==false and
       wml.read_u32(0x82B31080)==0 and wml.read_u32(0x82B3106C)==0 then return bridge.live.s end
     end)
    end)
    if not wired then wml.log("[IC garage] receipt fallback "..tostring(reason)) end
    bridge.onclear=function() field:drop() end
    bridge.live.after=function(...) field:after(...) end
    M.key=tostring(wml.setting("loadout_key","G")):upper()
   end
   require("inner_probe").install(G,wml,bridge,not verbose)
  end)
  if not ok then bridge=nil end
  if not ok then wml.log("[IC probe] unavailable "..tostring(err)) end
 end
 local trace=wml.setting("inner_probe",false)==true
 M.title="Saints Row: The Inner Circle"
 local name=wml.setting("inner_title",M.title)
 if name=="Inner Circle" then name=M.title end   -- (the name of older versions, still in their mod.ini)
 local dev=wml.setting("inner_developer",false)==true
 require("inner_reminders").configure(wml.setting("inner_trust_loss",100))
 local escape={kind="action",id="inner_stop",label="Call It Off",help="Ends the ride, favor or call that is on now.",needs="none",run=function() stop();if field then field.tipRoute=nil;field.follow=nil;require("inner_repayment").reset(field) end;if bridge then bridge:stop() end;if preview then preview:clear() end;return "Called off" end}
 local root={kind="page",id="inner_circle",label=name,needs="none",help="The people of the Saints: rides, favors, calls and texts.",open=function()
  local rows={enabled}
  if dev then rows[2]=escape end
  if dev and safe() then
   rows[3]={kind="page",label="Phone simulation",needs="none",open=phone}
   rows[12]={kind="page",label="Church rehearsal",needs="none",open=function()
    if not session or not session:unlocked() or not safe() or session.phase~="idle" then return "Start an idle phone simulation first" end
    local owner=session
    return require("inner_church").page(owner,world,function() return session==owner and safe() end)
   end}
   rows[11]={kind="page",label="Tips rehearsal",needs="none",open=function()
    if not session or not session:unlocked() or not safe() then return "Waiting for Julius" end
    local owner=session
    return require("inner_tips").page(owner,world,function() return session==owner and safe() end)
   end}
   rows[9]={kind="page",label="Appearance rehearsal",needs="none",open=function()
    if not session or not session:unlocked() or not safe() then return "Waiting for Julius" end
    local owner=session
    return require("inner_style").preview(owner,world,function() return session==owner and safe() end)
   end}
   rows[10]={kind="action",label="Inspect outfit",needs="player",run=function(ctx,p)
    if not safe() or M.outfitFailed then return "Unavailable" end
    local ok,msg=pcall(function() return require("inner_style").inspect(ctx,p,F) end)
    if ok then return msg end
    M.outfitFailed=true
    wml.log("Inner Circle outfit inspection disabled")
    return "Unavailable"
   end}
   rows[8]={kind="page",label="Trust preview",needs="none",open=function()
    if not session or not session:unlocked() or not safe() then return "Waiting for Julius" end
    local owner=session
    local choices={}
    for level,points in ipairs({0,30,75,100}) do
     choices[level]={kind="page",label="Preview level "..level,needs="none",open=function()
      if session~=owner or not safe() or owner.phase~="idle" then return "Finish current interaction" end
      local preview=Core.new("preview","fixture",{})
      preview.data.seen.welcome=1
      preview.data.contacts,preview.data.finales={},{}
      for _,name in ipairs(require("inner_progress").names) do
       preview.data.contacts[name]=points
       preview.data.finales[name]=level==4
      end
      preview.data.trust,preview.data.finale=points,level==4
      return require("inner_contacts").page(preview,world,function() return session==owner and safe() end)
     end}
    end
    return {title="Isolated preview",rows=choices}
   end}
   rows[7]={kind="page",label="Mission simulation",needs="none",open=function()
    if not session or not safe() then return "Start the phone simulation first" end
    local owner=session
    return require("inner_scenarios").page(owner,world,function() return session==owner and safe() end)
   end}
   rows[6]={kind="page",label="Contact threads",needs="none",open=function()
    if not session or not safe() then return "Start the phone simulation first" end
    if not session:unlocked() then return "Waiting for Julius" end
    local owner=session
    return require("inner_contacts").page(owner,world,function() return session==owner and safe() end)
   end}
   rows[5]={kind="action",label="Inspect mission flags",needs="none",run=function(ctx)
    if not safe() or M.probeFailed then return "Reader unavailable" end
    local ok,flags,report=pcall(function() return require("inner_story").read(ctx) end)
    if not ok then
     M.probeFailed=true
     wml.log("Inner Circle mission reader disabled")
     return "Reader unavailable"
    end
    if not flags then return "Wait for free roam" end
    wml.log("Inner Circle probe "..report)
    return "Canonized "..flags.tss01.." / WR01 "..flags.wr01
   end}
   rows[4]={kind="action",label="Diagnostics",needs="none",run=function()
    return session and (session.phase.." / "..(session.last or "demo").." / releases "..session.cleanups) or "Simulation idle"
   end}
  end
  if dev and trace and safe() then
   rows[#rows+1]={kind="page",needs="none",label="Earlier texts preview",open=function(ctx)
    if not safe() or M.probeFailed then return "Unavailable" end
    local ok,flags,report=pcall(function() return require("inner_story").read(ctx) end)
    if not ok then M.probeFailed=true;wml.log("[IC probe] reader unavailable");return "Unavailable" end
    if not flags then return "Wait for free roam" end
    local seed=M.previewSeed or (wml.read_u32(0x827AA6E0)%2147483647)
    M.previewSeed=seed
    local s=Core.new("preview","preview",{storySeed=seed})
    if flags.tss01=="complete" then s.data.seen.welcome=1 end
    require("inner_history").seed(s,flags,seed)
    wml.log("[IC probe] archive preview "..#s.data.history.." lines "..report)
    return require("inner_history").page(s.data)
   end}
   rows[#rows+1]={kind="action",needs="none",label="Preview Lin message",run=function()
    if not safe() then return "Unavailable" end
    preview=require("inner_card").new()
    lastClock=nil
    preview:push("Lin","Test message. Close the menu to check the card.")
    return "Close the menu to preview"
   end}
  end
  local why=bridge and (bridge.failed and "Reader unavailable" or M.dead and "Reload your solo save to resume Inner Circle" or blocked())
  if bridge and M.lastWhy~=(why or "ready") then
   M.lastWhy=why or "ready"
   wml.log("[IC] solo texts: "..M.lastWhy)
  end
  if why then
   rows[#rows+1]={kind="action",needs="none",label=why,help=why,run=function() return why end}
  elseif bridge then
   if not bridge.live.s then
    rows[#rows+1]={kind="action",needs="none",label="Start Inner Circle",help="This starts on its own once a story save is loaded. Use it if it has not.",run=function(ctx)
     if bridge.failed or not solo() or not bridge.crc then return "Load a solo save first" end
     local ok,gen=pcall(function() return link(ctx) or bridge:activate(require("inner_story").read(ctx)) end)
     if not ok then bridge.failed=true;bridge:clear();return "Reader unavailable" end
     if gen then field:link(bridge.live.s) end
     return gen and "Reopen Inner Circle" or "Finish Canonized first"
    end}
   else
    local owner=bridge.live.s
    rows[#rows+1]={kind="page",needs="none",label="The Crew",help="Trust, missions, activities and rewards, one by one.",open=function()
     local function current() return owner==bridge.live.s and not bridge.failed and solo()==true end
     if not current() then return "Expired" end
     return require("inner_ledger").page(owner,bridge.live.w,current)
    end}
   end
  end
  local owner=bridge and not why and bridge.live.s
  -- To look back at, also in the middle of a mission.
  local mine=bridge and not bridge.failed and bridge.live.s
  if mine then
   rows[#rows+1]={kind="page",needs="none",label="Message Log",help="What they wrote, and what was said on the phone.",open=function()
    if mine~=bridge.live.s then return "Expired" end
    return require("inner_history").log(mine.data)
   end}
  end
 -- Only when the phone cannot be drawn.
  if owner and not (handset and phoneOption.v and not M.phoneError) then
   rows[#rows+1]={kind="page",needs="none",label="Contacts",help="Text or call somebody from here.",open=function()
    if owner~=bridge.live.s or bridge.failed then return "Expired" end
    return bridge:page(solo)
   end}
  end
  if bridge then
   rows[#rows+1]={kind="page",needs="none",label="Tutorial",help="Everything there is, one page a subject.",open=function()
    return require("inner_tutorial").page(tostring(wml.setting("loadout_pad","RB+LEFT")):upper().." or "..tostring(M.key or "G"))
   end}
  end
  if not dev and bridge and bridge.live.s and (bridge.live.s.phase~="idle" or field and (field.tipRoute or field.follow)) then rows[#rows+1]=escape end
  for _,row in ipairs(rows) do if row~=enabled and row.label~=why then row.help=nil end end
  return {title=name,rows=rows}
 end}
 F.items.inner_phone_theme=theme
 F.items.inner_circle,F.items.inner_enabled,F.items.inner_stop=root,enabled,escape
 table.insert(F.categories,{name="Gameplay",items={root}})
 -- menu.lua counts the tabs when it first loads, so not before ours is in.
 if field then hold,press=require("menu").parse_combo(tostring(wml.setting("loadout_pad","RB+LEFT")):upper()) end
end
return M
