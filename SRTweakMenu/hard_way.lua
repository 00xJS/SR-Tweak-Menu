-- Presentation only. Settings and stored property remain with the original modules.
local H={}
local function head(label) return {kind="header",label=label} end
local function line(label,help) return {kind="action",fixed=true,needs="none",label=label,help=help} end
local function page(id,label,help,open)
 return {kind="page",id=id,label=label,needs="none",help=help,open=open}
end
local cars="Boosting & Entering"
local gear="Weapons & Wages"
function H.tutorial()
 return {title="Tutorial",rows={
  head(cars),
  line("At the Door","Walk up to a parked car. If the door is locked, follow the prompt to pick it or smash the window."),
  line("Behind the Wheel","Getting inside is half the job. Look for the keys or hotwire the car to get moving."),
  line("Witnesses","A witness can call the cops or flag down an officer. Turn on No Witnesses to go unnoticed at the car."),
  head(gear),
  line("What You Can Carry","Carry a pistol, an SMG, one big gun and one melee weapon. Use the weapon wheel to drop gear."),
  line("Trunks & Caches","Open the car before using its trunk. Store spare weapons there or in a cache at your crib."),
  line("Cash on Hand","You lose the cash in your pockets when you get busted or die. Leave money in the safe at your crib."),
  line("Getting It Back","Turn off Limited Weapons & Cash to reclaim your stash. Any weapon that would replace one you carry stays stored.")
 }}
end
local function notice(label,help) return line(label,help) end
function H.notes(auto)
 return {title="What's New  "..H.version,autoUpdate=auto,updates=true,
 prompts={{pad="X",key="X",label=function() return H.alerts and "Alerts Off" or "Alerts On" end,run=H.toggle}},
 rows={
  head("Inner Circle"),
  notice("Three's Company","A third Saint can walk over and join a talk at the church."),
  notice("Rescues","The police station can be held by a gang, the cops or both. How it ends depends on you."),
  notice("Out Hunting","Johnny sometimes comes along to clear a corner himself."),
  notice("Shotgun","Whoever sends you after a car may ride with you."),
  head("Patch Notes"),
  notice("Troy's Lockup Job","Troy gets in the car, waits at the drop-off and drives the car away."),
  notice("The Church","People no longer fall through the floor before the building has loaded."),
  notice("Bullet Time","The afterimages hold your weapon, too."),
  notice("This Window","It is smaller now and leaves the game in view."),
  head("Updates"),
  notice("Update Alerts","See this page once per version. Change alerts or read these notes again in Settings > Updates.")
 }}
end
function H.load(file,version)
 H.file,H.version,H.alerts,H.seen,H.wait,H.warned=file,version,true,{},0,false
 local f=io.open(file,"r")
 if f then
  for l in f:lines() do
   local v,a=l:match("^([%d.]+) ([01])$")
   if v then H.seen[v]=true;H.alerts=a=="1" end
  end
  f:close()
 end
 H.pending=not H.seen[version]
 if H.pending and not H.alerts then H.record() end
end
function H.record()
 H.pending=false
 H.seen[H.version]=true
 local f=io.open(H.file,"a")
 if f then
  local ok=f:write("\n",H.version,H.alerts and " 1\n" or " 0\n")
  if f:close() and ok then return true end
 end
 if not H.warned then H.warned=true;wml.log("Updates: cannot save update_notices.txt") end
 return false
end
function H.toggle(ctx)
 H.alerts=not H.alerts
 require("gameui").sound(ctx,H.alerts and "yes" or "no")
 if not H.record() then return "Alerts changed for this session only" end
 return H.alerts and "Update alerts on" or "Update alerts off"
end
function H.settings()
 return {title="Updates",rows={
 {id="update_alerts",label="Update Alerts",kind="action",needs="none",note=function() return H.alerts and "ON" or "OFF" end,
 help="Show the notes once when you play a new version.",run=H.toggle},
 page("read_notes","What's New","Read the notes for "..H.version..".",function() return H.notes(false) end)}}
end
function H.setup(F)
 if F.items.hard_way then return end
 local version=require("inner_probe").version
 local file=io.open(wml.mod_folder.."/mod.ini","r")
 if file then
  for l in file:lines() do local v=l:match("^version%s*=%s*(%d+%.%d+%.%d+)%s*$");if v then version=v;break end end
  file:close()
 end
 H.load(wml.mod_folder.."/update_notices.txt",version)
 local items=F.items
 local rows={page("hard_tutorial","Tutorial","Learn both sets of rules.",H.tutorial),head(cars)}
 for _,id in ipairs({"car_theft","car_no_witnesses","loadout","loadout_reset_views","loadout_give_back"}) do
  if id=="loadout" then rows[#rows+1]=head(gear) end
  rows[#rows+1]=assert(items[id],id)
 end
 local gameplay,settings
 for _,cat in ipairs(F.categories) do
  if cat.name=="Gameplay" then gameplay=cat end
  if cat.name=="Settings" then settings=cat end
 end
 assert(settings)
 if not gameplay then gameplay={name="Gameplay",items={}};table.insert(F.categories,gameplay) end
 for _,cat in ipairs(F.categories) do
  for i=#cat.items,1,-1 do
   local id=cat.items[i].id
   if id=="vehicles_gameplay" or id=="weapons_loadout" then table.remove(cat.items,i) end
  end
 end
 items.loadout.label="Limited Weapons & Cash"
 items.hard_way=page("hard_way","Saints Row: The Hard Way","Set the rules for cars, weapons and cash.",function() if H.shared then return {title="Saints Row: The Hard Way",rows={rows[1],line("Single Player Only","Car and inventory rules are suspended while a partner is present. Your settings are unchanged.")}} end
  return {title="Saints Row: The Hard Way",rows=rows} end)
 items.updates=page("updates","Updates","Read the latest changes or turn update alerts on or off.",H.settings)
 table.insert(gameplay.items,items.hard_way)
 table.insert(settings.items,1,items.updates)
end
-- Same active-player list as Inner Circle. A lone network host is not detectable here.
function H.session(g,adapter)
 local me=wml.read_u32(g.PLAYER)
 local first=wml.read_u32(0x8309AC54)
 local other=first~=0 and first~=me
 if first~=0 and first==me then
  if not g.pointer_ok(first) then other=true
  else local nextPlayer=wml.read_u32(first+4100);other=nextPlayer~=0 and nextPlayer~=me end
 end
 H.shared=other or wml.read_u8(g.MULTIPLAYER)~=0
 if adapter then
  local ok,solo=pcall(adapter)
  H.shared=H.shared or not ok or solo~=true
 end
 return H.shared
end
function H.tick(ctx,menu,inner,camera)
 if not H.pending then return end
 local g,ui=require("game"),require("gameui")
 if H.shared or menu.is_open() or menu.locked or camera or (menu.pad or 0)~=0 or not menu.canNotice()
  or not g.world_ready() or not g.playing(g.player()) or wml.read_u8(g.MULTIPLAYER)~=0
  or wml.read_u32(0x82B3106C)~=0 or wml.read_u32(0x82B31080)~=0 or wml.read_u8(0x8370DB31)~=0
  or ui.screen or ui.prompt or ui.theft or ui.message or (inner and inner.noticeBusy())
  or wml.key_down("ENTER") or wml.key_down("BACKSPACE") or wml.key_down("X") then H.wait=0;return end
 H.wait=H.wait+1
 if H.wait>=120 and menu.show_page(ctx,"Settings",function() return H.notes(true) end) then H.record() end
end
return H
