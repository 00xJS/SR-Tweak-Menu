-- The notification for unread texts and the map of the HUD it stands on.
package.path="SRTweakMenu/?.lua;"..package.path
local mem={}
wml={mod_folder="nowhere",log=function() end,read_u32=function(a) return mem[a] or 0 end,read_f32=function() return 0 end,
 read_u8=function() return 0 end,read_u16=function() return 0 end,setting=function(_,d) return d end,hook=function() end}
local PLAYER=0x40000000
package.loaded.game=setmetatable({PARTY_COUNT=2096,player=function() return PLAYER end},{__index=function() return 0 end})
local C=require("hud_settings")
local S=require("hud_space")
local A=require("inner_alert")
local V=C.values
local on,wheel=true,false
package.loaded.hud_layout={enabled=function() return on end,homie_anchor=function(i,n)
 -- As hud_layout.lua does it: its own for the first two styles, the map's for the others.
 local Q=require("map_geometry")
 if V.design==3 or V.design==5 then return Q.homie(i,n) end
 return 1190-(i%3)*54,625+(math.floor(i/3)-math.ceil(n/3)+1)*54,.8
end}
package.loaded.loadout={wheel_up=function() return wheel end}
package.loaded.e3_hud={geometry=function() return V.e3_x or 1060,V.e3_y or 24,.85 end}
local function names() local n={} for _,r in ipairs(S.list()) do n[r.name]=r;assert(r[3]>r[1] and r[4]>r[2]) end return n end
local W,H,R,B=A.w[2],A.h,A.right,A.bottom
-- What it stands on in each style, with and without people.
local function top(more) return S.above(W,H,R,B,more) end
local free=B-H
local function clear(y)
 for _,r in ipairs(S.list()) do assert(not (R>r[1] and R-W<r[3] and y<r[4] and y+H>r[2]),"covers "..r.name.." in "..S.style()) end
end
on=false;assert(S.style()=="stock" and top()==free);clear(free)
wheel=true;local y,what=top();assert(what=="weapon wheel" and y==330-24-H,"between the wheel and the money");clear(y);wheel=false
on=true
V.design=2;assert(S.style()=="dplus" and top()==free)
V.dp_money_y=-440;y,what=top();assert(what=="money");clear(y);V.dp_money_y=0
mem[PLAYER+2096]=3;y,what=top();assert(what=="homies");clear(y);mem[PLAYER+2096]=0
V.design=1;y,what=top();assert(S.style()=="sr22");clear(y)
local high,name=1e9 for n,r in pairs(names()) do if r[3]>R-W and r[2]<high then high,name=r[2],n end end
assert(what==name and math.abs(high-S.GAP-(y+H))<.1,"a gap above the highest piece")
V.design=3;assert(top()==free)
mem[PLAYER+2096]=6;V.map_homies=1;y,what=top();assert(what=="homies");clear(y)
V.map_homies=3;assert(top()==free);clear(free)
V.design=5;assert(S.style()=="gta6" and top()==free)
wheel=true;y=top();clear(y);wheel=false
package.loaded.gta6_mission={lowAt=os.clock(),lowBox={400,620,1080,660}}
y,what=top();assert(what=="objective");clear(y);package.loaded.gta6_mission.lowAt=-9;assert(top()==free)
V.design=4;mem[PLAYER+2096]=0;y,what=top();assert(what=="cash" and names()["health, weapon and gauges"]);clear(y)
-- The Bullet Time meter, only while it shows.
local sm={alpha=0}
package.loaded.bullet_time={live=function() return true,sm,false end,where=function() return 1200,400,1 end}
V.design=2;V.dp_money_x=0;assert(top()==free);sm.alpha=1
package.loaded.bullet_time.where=function() return 1200,640,1 end;y,what=top();assert(what=="Bullet Time");clear(y);sm.alpha=0
-- Something of our own in the way, and no room at all.
assert(top({{900,560,1250,700}})==560-S.GAP-H)
assert(top({{900,30,1250,700}})==free)
-- ---------------------------------------------------------------- the words
assert(A.words(1)=="NEW MESSAGE" and A.words(2)=="2 UNREAD MESSAGES" and A.words(12)=="12 UNREAD MESSAGES")
-- ---------------------------------------------------------------- coming, staying, going
local measure=function(_,s) return #s*13 end
local spot=free
local function place() return spot end
local a=A.new()
local function near(x,y) return math.abs(x-y)<.6 end
local function step(n,dt) local o for _=1,n or 1 do o=a:frame(dt or 1/60,place,measure,true) end return o end
assert(not step() and not a:up());a:show(0);assert(not a:up())
a:show(1)
local o=step();W,H=a.w,a.h
assert(o[1].image=="ui_dialog_box_tl" and o[1].x>R-W and o[1].x<R-W/2 and o[1].y>spot,"it pops up where it belongs, out of its middle")
local left=1e9
for _=1,150 do o=step();left=math.min(left,o[1].x) end
assert(H==A.h and W<A.w[2],"small")
assert(near(o[1].x,R-W) and left<R-W and left>=R-W-8,"in place, a little bigger first: "..left)
local n=0
for _,p in ipairs(o) do
 n=n+(p.text and #p.text or 1)
 assert(p.x>=R-W-1 and p.y>=spot-1 and p.x+(p.text and measure(p.font,p.text)*p.size or p.w)<=R+1 and p.y+(p.h or 20)<=B+1)
end
assert(n<=60,"lean: "..n)
-- Changing HUD: it glides, never jumps.
spot=300;local before=o[1].y
for _=1,90 do o=step();assert(math.abs(o[1].y-before)<50);before=o[1].y end
assert(near(before,300))
-- All of it blinks for two seconds from the start, box and words alike, stands still for a moment, and only then goes.
do
 local b,low,high,steady,t=A.new(),1,0,true,0
 local total,full,offs,was,words=0,0,0
 b:show(2)
 while b:up() and t<9 do
  local o=b:frame(1/60,place,measure,true);t=t+1/60
  local least,most=1,0
  for _,p in ipairs(o or {}) do
   assert(p.font~="carfx" and p.image~="px_swatch_color","no envelope")
   local k=p.colour[4]/(p.text and 255 or 235);least,most=math.min(least,k),math.max(most,k)
  end
  if o then
   local s=o[#o];assert(s.text);local at=s.x.." "..s.y.." "..s.size
   assert(at==(words or at),"the words never move or change size: "..at);words=at
   for _,p in ipairs(o) do if not p.text then assert(p.x%2==0 and p.y%2==0 and p.w%2==0 and p.h%2==0 and p.w>0 and p.h>0,"no seams in the frame") end end
   assert(most-least<.02,"the box and its words blink as one")
   if t<A.blink then low,high=math.min(low,most),math.max(high,most) end
   -- A blinker: mostly on or off, a few frames in between.
   if t>.1 and t<A.blink then
    total=total+1
    if most<.1 or most>.9 then full=full+1 end
    if was and most<=.5 and was>.5 then offs=offs+1 end
    assert(not was or math.abs(most-was)<.6,"not a hard switch");was=most
   end
   if t>A.blink+.05 and t<A.stay then steady=steady and least>.99 end
  end
 end
 assert(offs==4 and full/total>.7,offs.." blinks, "..full/total)
 assert(low<.15 and high>.99 and steady,low.." "..high)
 assert(t>A.stay and t<A.stay+1 and A.stay-A.blink>=2,"a moment to read it: "..t)
end
-- Its time is up.
for _=1,60*7 do o=step() end
assert(not o and not a:up())
-- A second one while it is up starts the time again; put away early it leaves.
a:show(1);step(60*4);a:show(2);step(60*4);assert(a:up() and a.title=="2 UNREAD MESSAGES")
a:hide();step(30);assert(not a:up())
-- Not loaded: the plain box. A long one still fits.
a:show(12);step(60)
o=a:frame(1/60,place,measure,false);assert(o[1].image=="ui_menu_box_base_c")
for _,p in ipairs(o) do if p.text then assert(p.x+measure(p.font,p.text)*p.size<=R) end end
V.motion=false;a:clear();a:show(1);assert(near(step()[1].x,R-a.w));a:hide();assert(not step());V.motion=true
print("notification: every HUD style, the gap, coming and going OK")
