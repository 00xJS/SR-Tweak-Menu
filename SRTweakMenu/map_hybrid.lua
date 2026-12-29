-- Standalone rectangular radar HUD. Native world projection, routes and blips stay native.
local G,C=require('game'),require('hud_settings')
local U=require('map_upper')
local F=require('map_font')
local Q,N=require('map_geometry'),require('map_notoriety')
local B={enabled=function() return false end,state=function() end,failed=false}
B.layout={x=44,y=486,w=260,h=158}
local r,w,rf=wml.read_u32,wml.write_u32,wml.read_f32
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function signed(v) return v>=0x80000000 and v-0x100000000 or v end
-- (2.6.136: the GTA VI style (5) is this radar too, with its own unit drawn round it: gta6_hud.lua)
function B.active() local d=C.preview or C.values.design;return d==3 or d==5 end
function B.gta6() return (C.preview or C.values.design)==5 end
function B.offset(s)
 if not C.values.motion then return 0,0 end
 return s.impact_x or 0,s.impact_y or 0
end
-- Camera movement never changes this HUD. Respect presentation is independent
-- of the SR22 rolling counter and only starts on a real banked-level increase.
function B.sample(s,now)
 N.update(s,now)
 if B.gta6() then require('gta6_hud').sample(s,now) end
 local old=B.level
 local n=tonumber(s.respect_text)
 if not old or old.player~=s.player or old.handle~=s.handle or now<(old.clock or 0) then
  old={player=s.player,handle=s.handle,value=n};B.level=old
 end
 if n and old.value and n>old.value and (s.health or 0)>0 then old.changed=now end
 if n and old.value and n<old.value then old.changed=nil end
 old.value=n;old.clock=now
 s.weapon_name=U.resolve(s)
 local last=B.last_weapon
 if not s.ammo_text and last and last.player==s.player and last.name==s.weapon_name then s.ammo_text=last.text end
 if old.changed and now-old.changed<3.6 and (s.health or 0)>0 then s.level_age=now-old.changed
 else old.changed=nil;s.level_age=nil end
 B.reference(s)
end
B.capture_weapon=U.capture
function B.build_upper(ctx,s,H)
 local ops=U.build(ctx,s,H)
 B.last_weapon={name=U.resolve(s),text=s.ammo_text,player=s.player,handle=s.handle}
 return ops
end
function B.reference(s)
 local ref=require('hud_layout').map_reference
 if not ref then return end
 s.reference=true;s.block_visibility=1
 local key,age=ref.key,ref.age
 if key=='map_respect_glow' then s.level_age=age%4;s.respect_fill=.08;s.respect_text=tostring((tonumber(s.respect_text) or 0)+1) end
 if B.gta6() then
  if key:match('^g6_heat') then
   s.g6_heat={police={slot=4,v=5,icons=1},gang={slot=1,v=5,icons=1}}
  end
  if key:match('^g6_bar') then s.g6_bars_alpha=1 end
 end
 if key:match('^map_heat') then
  local gang=N.last_gang or 1
  if not N.rows or not N.rows[gang] or N.rows[gang].level==0 then
   gang=1;for slot=0,3 do if N.rows and N.rows[slot] and N.rows[slot].level>0 then gang=slot;break end end
  end
  s.notoriety_order={gang};s.notoriety={[gang]={slot=gang,level=5,alpha=1}};s.heat_rows=nil
  if N.rows and N.rows[4] and N.rows[4].level>0 then
   s.notoriety[4]={slot=4,level=N.rows[4].level,alpha=1};s.notoriety_order[#s.notoriety_order+1]=4
  end
 end
 local kind=key:match('^(.-)_intensity$')
 if kind or key=='strength' then
  local curves=require('hud_reaction_curves');local t=age%1.8
  local dx,dy
  if kind=='car' or kind=='fall' or kind=='bail' or kind=='knockdown' or key=='strength' then
   local motion=require('hud_motion');local events,last=motion.events,motion.last
   motion.events={{kind=key=='strength' and 'car' or kind,at=0,strength=1}}
   dx,dy=motion.offset(t);motion.events,motion.last=events,last
   s.impact_x,s.impact_y=dx,dy;return
  elseif kind=='rpg' or kind=='platinum_rpg' then dx,dy=curves.launch(kind,t)
  elseif kind=='grenade' or kind=='pipe' then dx,dy=curves.throw(kind,t)
  elseif kind=='blast' then dx,dy=curves.blast({},{captured=true,gain=1,distance=6,side=.6,at=0},t)
  else dx,dy=curves.shot(kind,t,1) end
  s.impact_x=(dx or 0)*(C.values[key] or 100)/100;s.impact_y=(dy or 0)*(C.values[key] or 100)/100
 end
end
function B.respect_state(s)
 local actual=clamp(s.respect_fill or 0,0,1)
 if (s.health or 1)<=0 then return 0,0,0,'empty' end
 local age=s.level_age
 if not age or age<0 or age>=1.18 then return actual,0,0,'idle' end
 local function ease(t) t=clamp(t,0,1);return t*t*(3-2*t) end
 if age<.42 then return 1,ease(age/.42),0,'glow' end
 if age<.62 then return 1,1,ease((age-.42)/.20),'flash' end
 if age<.88 then return actual+(1-actual)*(1-ease((age-.62)/.26)),1-ease((age-.62)/.40),1,'reset' end
 return actual,1-ease((age-.62)/.40),1-ease((age-.88)/.30),'recover'
end
local function capture_notoriety(ctx,slot,alpha)
 local state=B.state()
 if not state or not B.active() or not B.enabled() then ctx:call_original();return end
 if slot<0 or slot>4 then ctx:call_original();return end
 local level=r(state.player+G.P.NOTORIETY+slot*24)
 level=level>=0x80000000 and 0 or clamp(level,0,5)
 state.notoriety=state.notoriety or {};state.notoriety_order=state.notoriety_order or {}
 state.notoriety[slot]={slot=slot,level=level,alpha=clamp(alpha,0,1)}
 state.notoriety_order[#state.notoriety_order+1]=slot
 local previous=B.notoriety_scope;B.notoriety_scope=true
 local ok,err=pcall(function() ctx:call_original() end)
 B.notoriety_scope=previous
 if not ok then error(err) end
end
wml.hook(G.NOTORIETY_METER,function(ctx) capture_notoriety(ctx,ctx:r(4),ctx:f(2)) end)
-- Police has its own renderer; it never passes through the gang-meter call.
wml.hook(0x822EAA20,function(ctx) capture_notoriety(ctx,4,ctx:f(1)) end)
-- Reuse the game's own faction and follower decisions. Never scan the world.
function G.compass_contact(pos,colour,pulse)
 if not B.scope or not B.gta6() or not G.pointer_ok(pos) then return end
 local s=B.state()
 if not s or not s.contacts or not s.x or not s.z then return end
 local dx,dz=rf(pos)-s.x,rf(pos+8)-s.z
 local dist=math.sqrt(dx*dx+dz*dz)
 if not (dist>.1 and dist<75) then return end
 for _,d in ipairs(s.contacts) do
  if d.pos==pos then d.pulse=pulse or d.pulse;if colour[1]==255 and colour[2]==255 then d.colour={128,128,128,255} end;return end
 end
 if #s.contacts>=32 then return end
 local yaw=math.atan(rf(G.CAMERA+104),rf(G.CAMERA+112))
 s.contacts[#s.contacts+1]={name='dot',pos=pos,angle=math.atan(dx,dz)-yaw,
   dot=true,size=9,dist=dist,metres=dist,pulse=pulse,colour={colour[1]/2,colour[2]/2,colour[3]/2,255}}
end
function B.bitmap(ctx)
 if not B.scope then return false end
 local id=ctx:r(3)&0xFFFF
 -- The mask is the first thing the radar draws once its zoom is final (0x827AF11C), and
 -- the plan, its blips and the route all read that afterwards.
 if id==B.scope.mask and not B.scope.zoomed then
  B.scope.zoomed=true
  if B.scope.indoors or wml.read_u8(G.MULTIPLAYER)~=0 then wml.write_f32(0x827AF11C,rf(0x827AF11C)*B.indoor_zoom()) end
 end
 return id==B.scope.mask or id==B.scope.frame
end
function B.radar(ctx,draw)
 if not B.active() or not B.enabled() or B.failed then draw();return end
 local mask=r(0x8302367C)&0xFFFF
 if mask>=r(0x8370DD60) then draw();return end
 local metadata=0x82FF5EC8+mask*20
 local saved={}
 local function replace(a,v)
  -- Geometry is fractional at most slider sizes; native bitmap metadata is u32.
  local integer=math.floor(v+.5)
  saved[#saved+1]={a,r(a)};w(a,integer&0xFFFFFFFF)
 end
 local s=B.state() or {};local dx,dy=B.offset(s);local L=Q.map()
 local sx,sy=rf(0x82FFB4EC),rf(0x82FFB4E8)
 if sx<=0 or sy<=0 then draw();return end
 if (s.health or 1)<=0 and C.values.death then s.map_seen=true;return end
 local dc=G.call(ctx,0x8263D818,{})
 local clip
 if G.pointer_ok(dc) then clip={r(dc+80),r(dc+88),r(dc+84),r(dc+92)} end
 local previous=B.scope
 if B.gta6() then
  s.contacts={}
 end
 local scale=math.max(sx,sy)
 B.scope={mask=mask,frame=r(0x83023660)&0xFFFF,rect={
  left=(L.x+dx)*scale,top=(L.y+dy)*scale,right=(L.x+L.w+dx)*scale,bottom=(L.y+L.h+dy)*scale,k=L.k*scale}}
 local ok,err=pcall(function()
  replace(0x827AF100,math.floor(((L.x+L.w/2+dx)*scale-signed(r(0x82FFB4F4)))/sx+.5))
  replace(0x827AF104,math.floor(((L.y+L.h/2+dy)*scale-signed(r(0x82FFB4F0)))/sy+.5))
  replace(metadata+12,L.w);replace(metadata+16,L.h)
  if B.gta6() and C.values.g6_view==2 then
   -- Project native radar sprites off screen. Retain the actual positions
   -- relative to the shifted centre for bearing and distance filtering.
   local shift=-2048*scale
   replace(0x827AF100,math.floor(((L.x+L.w/2+dx)*scale-shift-signed(r(0x82FFB4F4)))/sx+.5))
   B.scope.rect.left=B.scope.rect.left-shift
   B.scope.rect.right=B.scope.rect.right-shift
   B.scope.hidden=true
  end
  draw()
 end)
 for i=#saved,1,-1 do w(saved[i][1],saved[i][2]) end
 B.scope=previous
 if clip then G.call(ctx,0x8263E210,clip) end
 -- (GTA VI compass: every radar object from the game's own lists, map_markers K.scan)
 if ok and B.gta6() and C.values.g6_view~=3 and B.markers and not B.scan_off then
  local ok2,err2=pcall(B.markers.scan,ctx,s)
  if not ok2 then B.scan_off=true;s.markers=nil;wml.log('GTA VI compass: radar list reading off after an error: '..tostring(err2)) end
 end
 if ok then s.map_seen=true else B.failed=true;if B.on_error then B.on_error() end;wml.log('Map Hybrid: radar restored after error: '..tostring(err)) end
end
B.GPS=require('map_gps');B.GPS.attach(B)
-- (GTA VI: stock mission UI, optional notice adjustment; gta6_mission.lua)
pcall(function() require('gta6_mission').install() end)
B.markers=require('map_markers');B.markers.attach(B)
wml.hook(0x822ECDB0,function(ctx) if B.direct then ctx:call_original();return end;B.radar(ctx,function() ctx:call_original() end) end)
wml.hook(0x82641370,function(ctx)
 if not B.scope then ctx:call_original();return end
 -- Remove the circular stencil descriptor; the native rectangular scissor remains.
 local descriptor=ctx:r(3);ctx:set_r(3,0x82839AA0)
 local ok,err=pcall(function() ctx:call_original() end)
 ctx:set_r(3,descriptor);if not ok then error(err) end
end)
-- Interiors and multiplayer maps: 0x822ECB18 says whether you're inside one (r5 -> flag).
-- Only while this HUD's radar is drawing. (0x822E8488, the zoom itself, can't be hooked: the
-- loader refuses it, and that one refusal once stopped the whole mod from starting.)
function B.indoor_zoom()
 local L=Q.map()
 return Q.indoor_zoom(L.w,rf(0x83A08410)-rf(0x83A08408),rf(0x83A08414)-rf(0x83A0840C),(C.values.map_interior_zoom or 100)/100)
end
G.hook(0x822ECB18,function(ctx)
 local scope=B.scope
 if not scope then ctx:call_original();return end
 local flag=ctx:r(5);ctx:call_original()
 scope.indoors=wml.read_u8(flag)~=0
end)
function B.build(ctx,s,H)
 if B.gta6() and (s.health or 1)<=0 then return {} end
 local L=B.layout;local ops={};local a=s.alpha or 1
 local function rect(x,y,width,height,c,tag,extra)
  local op={image='px_swatch_color',part={10,8,26,14},x=x,y=y,w=width,h=height,
   colour={c[1],c[2],c[3],math.floor((c[4] or 255)*a)},tag=tag}
  if extra then for k,v in pairs(extra) do op[k]=v end end
  ops[#ops+1]=op;return op
 end
 local function gradient(x,y,width,height,top,bottom,tag)
  local op=rect(x,y,width,height,top,tag)
  local function col(c) return {c[1],c[2],c[3],math.floor((c[4] or 255)*a)} end
  op.colours={col(top),col(top),col(bottom),col(bottom)}
 end
 local rx
 if B.gta6() then rx=require('gta6_hud').device(ops,L,s,H,a,F) else
 -- Fine rectangular frame: tribal flourishes carry the character instead of a thick bezel.
 rect(L.x-2,L.y-2,L.w+4,2,{8,8,8,245},'frame')
 rect(L.x-2,L.y+L.h,L.w+4,2,{8,8,8,245},'frame')
 rect(L.x-2,L.y,2,L.h,{8,8,8,245},'frame')
 rect(L.x+L.w,L.y,2,L.h,{8,8,8,245},'frame')
 -- The game's own radar tribal art is fitted to the connected perimeter.
 F.picture(ops,'srt_map_border',L.x-18,L.y-18,1,{0,0,0,255*a},'tribal')
 local function bar(id,x,width,rgb)
  local y=L.y+L.h+2;local h=8;local fill=clamp(s[id] or 1,0,1)
  rect(x,y+h,width,1,{0,0,0,55},id..'_shadow')
  rect(x-1,y-1,width+2,h+2,{0,0,0,240},id..'_stroke')
  rect(x,y,width,h,{2,2,2,235},id..'_empty')
  if fill>0 then
   gradient(x,y,width*fill,h,{rgb[1],rgb[2],rgb[3],255},{rgb[1]*.52,rgb[2]*.52,rgb[3]*.52,255},id..'_fill')
   gradient(x,y,width*fill,h*.45,{128,128,128,100},{128,128,128,0},id..'_gloss')
   rect(x,y,width*fill,.65,{128,128,128,140},id..'_highlight')
  end
  local g=H.glow(s,id)
  if g.opacity>.1 then
   local endx=x+width*fill
   -- Nested feathered bands surround the moving endpoint, including an empty bar.
   for i=7,1,-1 do
    local v=g.opacity*(1-i/8)*.16
    gradient(endx-i*1.5,y-i,3*i,h+2*i,{rgb[1],rgb[2],rgb[3],v},{rgb[1],rgb[2],rgb[3],0},id..'_glow')
   end
   rect(endx-1,y,2,h,{128,128,128,g.opacity*.65},id..'_pulse')
  end
 end
 bar('health',L.x-2,(L.w+2)/2,{119,16,20})
 bar('sprint',L.x+(L.w+2)/2,(L.w+2)/2,{126,91,18})
 rect(L.x+L.w/2-1,L.y+L.h+1,2,10,{0,0,0,255},'meter_divider')
 rx=L.x+L.w+(C.values.map_respect_gap or 24)
 end
 -- Feathered shadow sits behind the entire track, including its outline.
 local function shadow_quad(x,y,w,h,alphas)
  local op=rect(x,y,w,h,{0,0,0,0},'respect_shadow');op.colours={}
  for i,v in ipairs(alphas) do op.colours[i]={0,0,0,v*a} end
 end
 local sx,sy,sw,sh=rx,L.y+1,7,L.h+2
 if not B.gta6() then
 shadow_quad(sx,sy,sw,sh,{48,48,48,48})
 shadow_quad(sx-4,sy,4,sh,{0,48,0,48})
 shadow_quad(sx+sw,sy,4,sh,{48,0,48,0})
 shadow_quad(sx,sy-4,sw,4,{0,0,48,48})
 shadow_quad(sx,sy+sh,sw,4,{48,48,0,0})
 shadow_quad(sx-4,sy-4,4,4,{0,0,0,48})
 shadow_quad(sx+sw,sy-4,4,4,{0,0,48,0})
 shadow_quad(sx-4,sy+sh,4,4,{0,48,0,0})
 shadow_quad(sx+sw,sy+sh,4,4,{48,0,0,0})
 end
 local f,level_glow,level_flash=B.respect_state(s)
 local strength=(C.values.map_respect_glow or 100)/100
 if level_glow>0 and strength>0 then
  local c={84,24,128,45*level_glow*strength};local clear={84,24,128,0}
  local function soft(x,y,w,h,cols)
   local op=rect(x,y,w,h,c,'respect_level_glow');op.colours={}
   for i,v in ipairs(cols) do op.colours[i]={v[1],v[2],v[3],v[4]*a} end
  end
  soft(rx-8,L.y,8,L.h,{clear,c,clear,c})
  soft(rx+5,L.y,8,L.h,{c,clear,c,clear})
  soft(rx,L.y-8,5,8,{clear,clear,c,c})
  soft(rx,L.y+L.h,5,8,{c,c,clear,clear})
  soft(rx-8,L.y-8,8,8,{clear,clear,clear,c})
  soft(rx+5,L.y-8,8,8,{clear,clear,c,clear})
  soft(rx-8,L.y+L.h,8,8,{clear,c,clear,clear})
  soft(rx+5,L.y+L.h,8,8,{c,clear,clear,clear})
 end
 if B.gta6() then
  -- GTA VI: the meter is a lit glass tube sunk in the GPS's edge (gta6_hud.respect).
  require('gta6_hud').respect(ops,rx,L,f,clamp(level_flash*strength,0,1),a)
 else
 rect(rx-1,L.y-1,7,L.h+2,{0,0,0,220},'respect_track')
 rect(rx,L.y,5,L.h,{24,17,30,220},'respect_empty')
 end
 if f>0 and not B.gta6() then
  local fy=L.y+L.h*(1-f);local fh=L.h*f
  -- Colour is anchored to the full track: the lightest purple is at its top.
  local white=clamp(level_flash*strength,0,1)
  local function mix(c)
   local target={123,121,126}
   for i=1,3 do c[i]=c[i]+(target[i]-c[i])*white end
   return c
  end
  gradient(rx,fy,5,fh,mix({28+58*f,4+28*f,49+74*f,255}),mix({28,4,49,255}),'respect_fill')
  -- The whiteout belongs to the current fill, never a full-track overlay.
  -- No white cap is drawn at the moving fill endpoint.
  local gloss=(1-white)
  local shine=rect(rx,fy,5,fh,{128,128,128,68*gloss},'respect_gloss')
  shine.colours={{128,128,128,68*a*gloss},{128,128,128,8*a*gloss},{128,128,128,30*a*gloss},{128,128,128,3*a*gloss}}
 end
 if B.gta6() then
  local n=tonumber(s.respect_text)
  if n and (s.g6_number or 0)>0 then
   F.text(ops,tostring(n),'light',rx+2.5,L.y+L.h+5,n>=100 and 9 or 12,a*s.g6_number,false,'respect_digit','centre')
  end
 else
 -- One centred slot: chrome shine -> new level -> chrome symbol again.
 local age=s.level_age;local number_alpha=0
 if age then
  if age>=.7 and age<1 then number_alpha=(age-.7)/.3
  elseif age>=1 and age<2.5 then number_alpha=1
  elseif age>=2.5 and age<2.9 then number_alpha=1-(age-2.5)/.4 end
 end
 local copy={};for k,v in pairs(s) do copy[k]=v end
 copy.camera_x=0;copy.camera_y=0;copy.impact_x=0;copy.impact_y=0
 copy.respect_from=nil;copy.respect_progress=nil;copy.respect_shine=nil
 if age and age<.7 then copy.respect_shine=age/.7*.65
 elseif age and age>=2.9 then copy.respect_shine=(age-2.9)/.7 end
 local glyphs=H.build(ctx,copy);local left,right
 for _,op in ipairs(glyphs) do if op.tag=='respect_digit' then
  left=math.min(left or op.x,op.x);right=math.max(right or op.x+op.w,op.x+op.w)
 end end
 local centre=rx+2.5;local symbol_size=18;local baseline=L.y+L.h+7
 local symbol_start=#ops+1;local symbol_shadows={}
 for _,op in ipairs(glyphs) do
  local symbol=op.tag and op.tag:match('^respect_symbol')
  local digit=false -- Compacta level glyphs are added below, independently of SR22.
  if symbol and number_alpha<1 or digit then
   local factor=symbol and symbol_size/(22*H.LAYOUT.scale) or 1.15
   if symbol then
    op.x=centre-symbol_size/2+(op.x-H.LAYOUT.x-14*H.LAYOUT.scale)*factor
    op.y=baseline+(op.y-H.LAYOUT.y-71*H.LAYOUT.scale)*factor
   else
    op.x=centre+(op.x-(left+right)/2)*factor
    op.y=baseline+symbol_size/2+(op.y-H.LAYOUT.y-83*H.LAYOUT.scale)*factor
   end
   op.w=op.w*factor;op.h=op.h*factor;op.points=nil
   local opacity=symbol and 1-number_alpha or number_alpha
   if op.colour then op.colour[4]=op.colour[4]*opacity end
   if op.colours then for _,c in ipairs(op.colours) do c[4]=c[4]*opacity end end
   if op.tag=='respect_symbol' then
    -- Offset alpha-silhouette samples blur only the symbol, not its bounding box.
    for _,v in ipairs({{0,0,12},{-1,0,7},{1,0,7},{0,-1,7},{0,1,7},{-2,0,3},{2,0,3},{0,-2,3},{0,2,3}}) do
     local sh={};for k,value in pairs(op) do sh[k]=value end
     sh.x=op.x+.7+v[1];sh.y=op.y+1.5+v[2]
     sh.colours=nil;sh.colour={0,0,0,v[3]*a*opacity};sh.tag='respect_symbol_shadow'
     symbol_shadows[#symbol_shadows+1]=sh
    end
   end
   ops[#ops+1]=op
  end
 end
 for i=#symbol_shadows,1,-1 do table.insert(ops,symbol_start,symbol_shadows[i]) end
 if number_alpha>0 then F.text(ops,tostring(s.respect_text or ''),'light',centre,baseline+1,16,a*number_alpha,false,'respect_digit','centre') end
 end
 local target=Q.map();local k=target.k
 local dx,dy=B.offset(s)
 for _,op in ipairs(ops) do
  op.x=target.x+(op.x-L.x)*k;op.y=target.y+(op.y-L.y)*k
  if op.w then op.w=op.w*k;op.h=op.h*k end
  if op.size then op.size=op.size*k end -- (text: the GTA VI route distance)
  if op.points then for _,pt in ipairs(op.points) do pt[1]=target.x+(pt[1]-L.x)*k;pt[2]=target.y+(pt[2]-L.y)*k end end
  op.x=op.x+dx;op.y=op.y+dy
  local function quantize(c) for i=1,4 do c[i]=math.floor(clamp(c[i] or 255,0,255)+.5) end end
  if op.colour then quantize(op.colour) end
  if op.colours then for _,c in ipairs(op.colours) do quantize(c) end end
  if op.points then for _,point in ipairs(op.points) do point[1]=point[1]+dx;point[2]=point[2]+dy end end
 end
 -- GTA VI: the stacked bars sit at the top left of the screen, in screen units (not scaled with the map).
 if B.gta6() then
  local m=require('gta6_hud')
  local only=C.values.g6_view==2
  local shown=s.reference or s.map_seen~=false
  if only or not shown then ops={} end
  local attached=not only and (s.mission or C.values.g6_bars_at==2)
  for _,op in ipairs(m.bars(s,H)) do
   if attached then
    op.x,op.y=op.x+dx,op.y+dy
    for _,pt in ipairs(op.points or {}) do pt[1],pt[2]=pt[1]+dx,pt[2]+dy end
   end
   ops[#ops+1]=op
  end
  if not s.busy and C.values.g6_view~=3 and (only or shown) then m.compass(ops,s) end
 end
 -- Fixed detail across changing camera angles, missions and menus.
 return ops
end
return B
