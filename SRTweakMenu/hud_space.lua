-- Which parts of the screen the HUD has at this moment, so that something new can be put beside it.
-- Every place comes from the module that draws the piece, so it follows the HUD style and the player's
-- own sliders. Units: 1280 x 720, from the top left. Nothing here moves or draws anything.
local C,G=require("hud_settings"),require("game")
local S={}
-- How far something new stays above a piece of the HUD: about two inches on a 55 inch television,
-- one on a 24 inch monitor.
S.GAP=60
S.TOP=24
local function call(name,f,...)
 local m=package.loaded[name]
 if type(m)~="table" or type(m[f])~="function" then return end
 local ok,a,b,c=pcall(m[f],...)
 if ok then return a,b,c end
end
-- "stock" when the mod's own HUD is off, else "sr22", "dplus", "gtax", "e3" or "gta6".
function S.style()
 if not C.preview and not call("hud_layout","enabled") then return "stock" end
 return ({"sr22","dplus","gtax","e3","gta6"})[C.preview or C.values.design] or "stock"
end
local function homies(add,style)
 local p=G.player()
 local n=p~=0 and wml.read_u32(p+G.PARTY_COUNT) or 0
 if n<1 or n>12 then return end
 local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
 for i=0,n-1 do
  local x,y,z=call("hud_layout","homie_anchor",i,n)
  if not x then return end
  local r=34*z   -- the portrait with its health ring
  x0,y0,x1,y1=math.min(x0,x-r),math.min(y0,y-r),math.max(x1,x+r),math.max(y1,y+r)
 end
 add("homies",x0,y0,x1,y1)
end
-- The game's own places (user_interface.xtbl, "XBox2"): offsets from the middle of the screen.
local function native(add,dx,dy)
 add("minimap",88,454,280,680)
 add("health, weapon and ammo",1010,62,1240,190)
 add("money",1040+dx,196-dy,1240+dx,240-dy)
end
local styles={}
function styles.stock(add) native(add,0,0) end
function styles.dplus(add,v)
 native(add,v.dp_money_x or 0,v.dp_money_y or 0)
 homies(add)
end
function styles.sr22(add,v)
 local L=package.loaded.tribal_hud and package.loaded.tribal_hud.LAYOUT or {x=1015.56,y=590.55,width=226.44,height=99.45}
 add("minimap",88,454,280,680)
 -- The painted block with its ink and the digits, which reach past the layout's own box.
 add("health, sprint, weapon and ammo",L.x-82,L.y-32,L.x+L.width+8,L.y+L.height+6)
 add("money",v.money_x-150,v.money_y,v.money_x,v.money_y+26)
 homies(add)
end
local function map(add,v,gta6)
 local ok,m=pcall(function() return require("map_geometry").map() end)
 if not ok then return end
 if not gta6 then add("map",m.x-20*m.k,m.y-22*m.k,m.x+m.w+60*m.k,m.y+m.h+24*m.k)
 elseif v.g6_view~=2 then add("GPS",m.x-12*m.k,m.y-12*m.k,m.x+m.w+22*m.k,m.y+m.h+22*m.k) end
 local x,y,k=require("map_geometry").cash()
 -- Cash, notoriety, ammo and the weapon hang under each other at the top right.
 add("cash, ammo and weapon",x-160*k,y,x+4,y+150*k+(v.map_ammo_y or 0)+(v.map_weapon_y or 0))
 homies(add)
end
styles.gtax=function(add,v) map(add,v,false) end
function styles.gta6(add,v)
 map(add,v,true)
 local H=package.loaded.gta6_hud
 if H and H.bars_origin then
  local mission=wml.read_u32(0x82B3106C)~=0
  local ok,x,y,fit=pcall(H.bars_origin,3,mission,H.BAR_W)
  local k=(v.g6_bar_size or 100)/100
  if ok and x then add("status bars",x-14*k,y-14*k,x+(H.BAR_W*k+16*k)*fit,y+(46*k+14*k)*fit) end
  if v.g6_view~=3 then add("compass",H.CX-H.HALF-24,H.CY-36,H.CX+H.HALF+24,H.CY+40) end
 end
 -- The lower objective line, for as long as it is written.
 local M=package.loaded.gta6_mission
 if M and M.lowAt and os.clock()-M.lowAt<.25 then add("objective",table.unpack(M.lowBox)) end
end
function styles.e3(add)
 local x,y,k=call("e3_hud","geometry")
 if x then add("health, weapon and gauges",x-14*k,y-2,x+208*k,y+152*k) end
 add("minimap",88,454,280,680)
 add("cash",1075,646,1240,686)
 homies(add)
end
local function wheel(add,style,v)
 if not call("loadout","wheel_up") then return end
 if style=="stock" then add("weapon wheel",850,330,1200,675)
 elseif style=="e3" then
  local k=(v.e3_wheel_scale or 100)/100*.85
  local x=math.max(440*k,math.min(1270-152*k,v.e3_wheel_x or 1000))
  local y=math.max(160*k,math.min(710-160*k,v.e3_wheel_y or 360))
  add("weapon wheel",x-440*k,y-156*k,x+152*k,y+156*k)
 else
  local x,y,k=640,360,1
  if style=="gtax" or style=="gta6" then x,y,k=v.map_wheel_x or 640,v.map_wheel_y or 360,(v.map_wheel_scale or 100)/100 end
  add("weapon wheel",x-190*k,y-190*k,x+376*k,y+190*k)
 end
end
local function meter(add,style)
 if style=="gta6" then return end   -- It is one of the status bars there.
 local on,sm,flat=call("bullet_time","live")
 if not on or type(sm)~="table" or (sm.alpha or 0)<=.02 then return end
 local x,y,k=call("bullet_time","where",flat==true)
 if not x then return end
 local w,h=flat and 70 or 18,flat and 18 or 70
 add("Bullet Time",x-w*k,y-h*k,x+w*k,y+h*k)
end
-- Every piece: {name=,x0,y0,x1,y1}.
function S.list()
 local out={}
 local function add(name,x0,y0,x1,y1)
  if x0==x0 and y0==y0 and x1>x0 and y1>y0 then out[#out+1]={x0,y0,x1,y1,name=name} end
 end
 local style=S.style()
 styles[style](add,C.values)
 wheel(add,style,C.values)
 meter(add,style)
 return out
end
-- Where the top of something w wide and h tall goes when it wants to end at right and bottom: there, or
-- S.GAP above whatever is in that spot, or closer when that is all the room there is. more: other rectangles
-- to keep clear of. Also returns the name of what it stands on. With no room at all it stays where it wanted to be.
function S.above(w,h,right,bottom,more)
 local list=S.list()
 for _,r in ipairs(more or {}) do list[#list+1]=r end
 for _,gap in ipairs({S.GAP,24,8}) do
  local y,on=bottom-h,nil
  for _=1,#list+1 do
   local hit
   for _,r in ipairs(list) do
    if right>r[1] and right-w<r[3] and y<r[4] and y+h>r[2]-(on and gap or 0)+.01 and (not hit or r[2]<hit[2]) then hit=r end
   end
   if not hit then return y,on end
   y,on=hit[2]-gap-h,hit.name or "other"
   if y<S.TOP then break end
  end
 end
 return bottom-h,nil
end
return S
