-- E3 2005 presentation. Inventory, radar projection and heat remain native.
local G,UI,C=require('game'),require('gameui'),require('hud_settings')
local tiles=require('e3_tiles')
local E={enabled=function() return false end,state=function() end,failed=false}
local r,w,rf=wml.read_u32,wml.write_u32,wml.read_f32
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function byte(n) return math.floor(clamp(n,0,255)+.5) end
local function signed(n) return n>=0x80000000 and n-0x100000000 or n end
function E.active() return (C.preview or C.values.design)==4 end
function E.status(reason)
 if E.wait_reason~=reason then
  E.wait_reason=reason;wml.log('E3 2005: '..reason)
 end
end
function E.ready(ctx)
 if E.failed then E.status('blocked: renderer previously failed');return false end
 for _,address in ipairs({0x822ECDB0,G.NOTORIETY_METER,0x822EAA20}) do
  if G.broken and G.broken[address] then E.status(string.format('blocked: native hook %08X unavailable',address));return false end
 end
 if not UI.ready() then E.status('waiting: native UI font table');return false end
 if not require("e3_font").ready() then
  E.status('blocked: Compacta Bold glyph data missing');return false
 end
 for _,im in ipairs(require('e3_assets')) do
  local id=UI.bitmap(ctx,im[2])
  if not UI.bitmap_ready(id) then E.status('blocked: bitmap '..im[2]..' id='..tostring(id));return false end
 end
 for _,name in ipairs({'radial_circle','radial_circle_glow','hud_health_ico_health','px_swatch_color','fist'}) do
  local id=UI.bitmap(ctx,name)
  if not UI.bitmap_ready(id) then E.status('blocked: native bitmap '..name..' id='..tostring(id));return false end
 end
 E.status('renderer ready');return true
end
function E.geometry()
 local c=C.values;local k=(c.e3_scale or 100)/100*.85
 return clamp(c.e3_x or 1060,700,1255-203*k),clamp(c.e3_y or 24,16,690-150*k),k
end
function E.picture(ops,name,cx,cy,size,alpha,tag,angle,tint)
 local t=tiles[name];if not t then return end
 local k=size/t.size;local co,si=math.cos(angle or 0),math.sin(angle or 0)
 local function point(x,y) x=(x-t.size/2)*k;y=(y-t.size/2)*k;return {cx+x*co-y*si,cy+x*si+y*co} end
 for index,p in ipairs(t.parts) do
  local a,b,c,d=point(p[2],p[3]),point(p[2]+p[4],p[3]),point(p[2],p[3]+p[5]),point(p[2]+p[4],p[3]+p[5])
  ops[#ops+1]={image=p[1],x=cx+(p[2]-t.size/2)*k,y=cy+(p[3]-t.size/2)*k,w=p[4]*k,h=p[5]*k,
   glow_size=name=='selection_glow' and size or nil,glow_first=index==1,glow_cx=cx,glow_cy=cy,part={p[6],p[7],p[4],p[5]},points=(angle and angle~=0) and {a,b,c,d} or nil,colour={tint or 128,tint or 128,tint or 128,byte(255*alpha)},tag=tag}
 end
end
-- A shallow chrome cylinder, projected in perspective around the upright axis.
-- Sidewall faces are lit independently; the stock weapon stays outside this mesh.
function E.coin(ops,first,cx,angle)
 angle=angle or 0
 if math.abs(math.sin(angle))<.00001 and math.cos(angle)>.99999 then return end
 local face={};for i=first,#ops do face[#face+1]=ops[i] end
 local disc=face[1];if not disc then return end
 local cy=disc.y+disc.h/2;local radius=disc.w*.475;local depth=disc.w*.10
 local co,si=math.cos(angle),math.sin(angle);local distance=disc.w*3.2
 local function project(x,y,z)
  local xx=x*co+z*si;local zz=-x*si+z*co;local scale=distance/(distance-zz)
  return {cx+xx*scale,cy+y*scale}
 end
 for i=#ops,first,-1 do ops[i]=nil end
 local alpha=disc.colour[4]
 for i=0,63 do
  local t=(i+.5)*2*math.pi/64;local nx,ny,nz=math.cos(t)*co,math.sin(t),-math.cos(t)*si
  if nz>0 then
   local t0,t1=i*2*math.pi/64,(i+1)*2*math.pi/64
   local x0,y0=radius*math.cos(t0),radius*math.sin(t0)
   local x1,y1=radius*math.cos(t1),radius*math.sin(t1)
   local diffuse=math.max(0,-.35*nx-.55*ny+.76*nz)
   local spec=math.max(0,-.19*nx-.30*ny+.935*nz)^26
   local silver=clamp(25+75*diffuse+145*spec,18,245)
   ops[#ops+1]={image='px_swatch_color',part={10,8,26,14},x=cx-radius,y=cy-radius,w=radius*2,h=radius*2,
    points={project(x0,y0,-depth/2),project(x0,y0,depth/2),project(x1,y1,-depth/2),project(x1,y1,depth/2)},
    colour={silver*.5,silver*.51,silver*.53,alpha},tag='e3_weapon_edge'}
  end
 end
 local z=co>=0 and depth/2 or -depth/2
 for _,op in ipairs(face) do
  local x,y=op.x-cx,op.y-cy
  op.points={project(x,y,z),project(x+op.w,y,z),project(x,y+op.h,z),project(x+op.w,y+op.h,z)}
  local reflected=.70+.30*math.abs(co)+.17*math.sin(angle-.6)
  for q=1,3 do op.colour[q]=op.colour[q]*reflected end
  ops[#ops+1]=op
 end
end
function E.spin(s,now)
 local name=s.armed and ((s.weapon_data or {}).name or '') or 'fist'
 local key=name~='' and name or tostring(s.weapon_icon or 'unknown')
 local p=E.pose
 if not p or p.player~=s.player or p.handle~=s.handle or now<p.clock or now-p.clock>2 then
  p={player=s.player,handle=s.handle,key=key};E.pose=p
 elseif p.key~=key then p.at=now;p.key=key end
 p.clock=now
 local duration=(C.values.e3_spin or 480)/1000
 local t=p.at and clamp((now-p.at)/duration,0,1) or 1
 if not C.values.motion or t>=1 then return 0 end
 return 2*math.pi*(t*t*(3-2*t))
end
function E.sample(s,now,levels)
 local old=E.heat
 if not old or old.player~=s.player or old.handle~=s.handle or now<(old.clock or 0) then
  old={player=s.player,handle=s.handle,levels={},initial=true};E.heat=old
 end
 s.e3_levels={};s.e3_visual={};s.e3_flash={};s.e3_visibility={}
 local dt=clamp(now-(old.clock or now),0,.1);old.visual=old.visual or {};old.flash=old.flash or {};old.empty_at=old.empty_at or {}
 for slot=0,4 do
  local n=levels and levels[slot] or r(s.player+G.P.NOTORIETY+slot*24)
  n=n<0x80000000 and math.floor(clamp(n,0,5)) or 0
  s.e3_levels[slot]=n
  local previous=old.levels[slot] or n
  if n==0 and previous>1 then old.flash[slot]=now end
  local v=old.visual[slot];if v==nil then v=n end
  local flash=old.flash[slot] and clamp(1-(now-old.flash[slot])/.24,0,1) or 0
  if flash<=0 then v=v+(n-v)*(1-math.exp(-dt*5.5)) end
  if math.abs(v-n)<.008 then v=n end
  old.visual[slot]=v;s.e3_visual[slot]=v;s.e3_flash[slot]=flash
  if v>0 or n>0 then old.empty_at[slot]=nil;s.e3_visibility[slot]=1
  elseif previous>0 or old.empty_at[slot] or (old.visible and old.visible[slot]) then
   old.empty_at[slot]=old.empty_at[slot] or now
   local t=clamp((now-old.empty_at[slot])/.75,0,1)
   s.e3_visibility[slot]=1-t*t*(3-2*t)
  else s.e3_visibility[slot]=0 end
  old.visible=old.visible or {};old.visible[slot]=s.e3_visibility[slot]>0
  if slot==4 then if n==5 then old.siren=true elseif v==0 then old.siren=false end end
  if slot<4 and not old.initial and n>(old.levels[slot] or 0) then old.gang=slot end
  old.levels[slot]=n
 end
 if not old.gang or (s.e3_visibility[old.gang] or 0)==0 then
  old.gang=nil
  for i=0,3 do if s.e3_levels[i]>0 and (not old.gang or s.e3_levels[i]>s.e3_levels[old.gang]) then old.gang=i end end
 end
 local target=clamp(s.respect_fill or 0,0,1);local count=tonumber(s.respect_text)
 local rp=old.respect or {fill=target,count=count};old.respect=rp
 if count and rp.count and count~=rp.count then
  rp.event={at=now,kind=count>rp.count and 'gain' or 'spend',from=rp.fill};rp.count=count
 elseif count then rp.count=count end
 local event=rp.event;local flash=0
 if event and C.values.motion then
  local age=now-event.at
  if event.kind=='gain' then
   if age<.32 then local t=clamp(age/.32,0,1);rp.fill=event.from+(1-event.from)*(t*t*(3-2*t))
   elseif age<.50 then rp.fill=1;flash=1-(age-.32)/.18
   else rp.fill=target*(1-math.exp(-(age-.50)*7));if age>1.5 then rp.event=nil end end
  else
   if age<.18 then rp.fill=1;flash=1-age/.18
   elseif age<.80 then local t=(age-.18)/.62;rp.fill=1-t*t*(3-2*t)
   else rp.fill=target*(1-math.exp(-(age-.80)*7));if age>1.8 then rp.event=nil end end
  end
 else rp.fill=rp.fill+(target-rp.fill)*(1-math.exp(-dt*7));if not C.values.motion then rp.fill=target;rp.event=nil end end
 s.e3_respect_fill=rp.fill;s.e3_respect_flash=flash
 old.initial=nil;old.clock=now;s.e3_gang=old.gang;s.e3_siren=old.siren;s.time=now
 local item=r(s.player+G.P.EQUIPPED)
 if G.pointer_ok(item) then
  local info=r(item+8);local ammo=r(item+16)
  if G.pointer_ok(info) then local id=r(info+8)&0xFFFF;if UI.bitmap_ready(id) then s.weapon_icon=id end end
  if not s.ammo_text and G.pointer_ok(ammo) then
   local a,b=r(ammo+16),r(ammo+20)
   if a<100000 and b<100000 then s.ammo_text=tostring(a)..'/'..tostring(b) end
  end
 end
 s.e3_angle=E.spin(s,now)
end
local function image(ops,name,x,y,width,height,c,tag)
 if name=='radial_circle_glow' then c={23,69,116,c[4]} end
 ops[#ops+1]={image=name,x=x,y=y,w=width,h=height,colour=c,tag=tag}
end
local function rect(ops,x,y,width,height,c,tag)
 ops[#ops+1]={image='px_swatch_color',part={10,8,26,14},x=x,y=y,w=width,h=height,colour={c[1]*.5,c[2]*.5,c[3]*.5,c[4]},tag=tag}
end
local function text(ops,value,x,y,size,alpha,tag,font,align,rgb)
 for shadow=1,0,-1 do
  ops[#ops+1]={text=tostring(value),x=x+shadow*2,y=y+shadow*2,size=size,font=font or 'e3_white',align=align,colour=shadow==1 and {0,0,0,byte(210*alpha)} or {rgb and rgb[1] or 255,rgb and rgb[2] or 255,rgb and rgb[3] or 255,byte(255*alpha)},tag=shadow==1 and tag..'_shadow' or tag}
 end
end
function E.bar(ops,x,y,k,fill,rgb,alpha,tag,label,icon,flash,siren,now)
 local height=108*k;local n=clamp(fill,0,1);local aa=byte(255*alpha)
 if siren then
  local pulse=.5+.5*math.sin((now or 0)*5)
  for edge=1,3 do rect(ops,x-(4+edge)*k,y,(11+2*edge)*k,height,{160*pulse,15,170*(1-pulse),byte(aa*.055)},tag..'_glow') end
 end
 rect(ops,x-5*k,y+2*k,13*k,height+4*k,{0,0,0,byte(aa*.35)},tag..'_shadow')
 -- Narrow strips form a rounded, reflective chrome casing.
 for j=-4,6 do
  local v=({30,85,220,125,35,12,12,35,245,150,45})[j+5]
  rect(ops,x+j*k,y+math.abs(j-1)*.35*k,k,height-math.abs(j-1)*.7*k,{v,v,v,aa},tag..'_rail')
 end
 if n>0 then
  local segments=tag=='e3_police' and 8 or 1
  local function paint(t,col)
   local c={rgb[1],rgb[2],rgb[3]}
   if tag=='e3_police' then
    local lo,hi,f
    if t<.5 then lo={12,33,120};hi={12,10,28};f=t*2 else lo={12,10,28};hi={195,14,28};f=(t-.5)*2 end
    for q=1,3 do c[q]=lo[q]+(hi[q]-lo[q])*f end
    if siren then local wave=.5+.5*math.sin((now or 0)*5-t*6);c={c[1]*(.65+.6*wave),c[2],c[3]*(1.25-.6*wave)} end
   elseif tag=='e3_respect' then
    local lo,hi={42,9,88},{139,67,220};for q=1,3 do c[q]=lo[q]+(hi[q]-lo[q])*t end
   elseif tag=='e3_bullet_time' then
    local lo,hi={155,55,9},{255,186,64};for q=1,3 do c[q]=lo[q]+(hi[q]-lo[q])*t end
   else for q=1,3 do c[q]=c[q]*(.55+.65*t) end end
   local gloss=({.7,1.55,1.12,.85,.55})[col+1];local f=flash or 0
   return {(c[1]*gloss*(1-f)+255*f)*.5,(c[2]*gloss*(1-f)+255*f)*.5,(c[3]*gloss*(1-f)+255*f)*.5,aa}
  end
  local surface
  if tag=='e3_bullet_time' and now then
   local amplitude=math.min(2.9*k, height*n*.75, height*(1-n)*.75)
   surface=function(col)
    local across=col/5
    return height*(1-n)+amplitude*(.70*math.sin(now*4.6)*(2*across-1)+.30*math.cos(now*5.7+across*math.pi*2))
   end
  end
  for row=0,segments-1 do
   local lo,hi=row/segments,math.min(n,(row+1)/segments)
   if hi>lo then for col=0,4 do
    local top,bottom=paint(hi,col),paint(lo,col)
    local left,right=x+col*k,x+(col+1)*k
    local op={image='px_swatch_color',part={10,8,26,14},x=left,y=y+height*(1-hi),w=k,h=height*(hi-lo),colours={top,top,bottom,bottom},tag=tag..'_fill'}
    if surface then
     local a,b=surface(col),surface(col+1)
     op.points={{left,y+a},{right,y+b},{left,y+height},{right,y+height}}
    end
    ops[#ops+1]=op
    if surface then
     local a,b=surface(col),surface(col+1)
     local shine={128,106,56,byte(aa*.72)}
     ops[#ops+1]={image=op.image,part=op.part,x=left,y=y+a,w=k,h=k,colour=shine,
      points={{left,y+a},{right,y+b},{left,y+math.min(a+k,height)},{right,y+math.min(b+k,height)}},tag=tag..'_surface'}
    end
   end end
  end
 end
 for i=0,2 do rect(ops,x-4*k,y+i*height/2,11*k,1*k,{175,180,190,aa},tag..'_notch') end
 if icon=='hud_health_ico_saints' and require('gta6_hud').has_glyphs() then
  -- (2.6.144: the Saints' own notoriety icon, carfx J)
  local G6=require('gta6_hud');G6.glyph(ops,G6.SAINTS_GLYPH,x-9*k,y+height+5*k,22*k,{128,128,128,aa},tag..'_icon')
 elseif icon then image(ops,icon,x-9*k,y+height+5*k,22*k,22*k,{128,128,128,aa},tag..'_icon')
 elseif label then text(ops,label,x+2*k,y+height+11.5*k,.38*k,alpha,tag..'_label',nil,'center') end
end
function E.ammo_colour(fraction)
 local t=clamp((.25-fraction)/.25,0,1);t=t*t*(3-2*t)
 return {255,byte(255*(1-t)),byte(255*(1-t))}
end
function E.weapon(ops,id,name,cx,cy,size,alpha,tag,slot)
 local width,height=84,64
 if id then
  local at=0x82FF5EC8+id*20
  local w,h=r(at+12),r(at+16)
  if w>0 and h>0 then width,height=w,h end
 end
 local h=size*height/width
 ops[#ops+1]={bitmap=id,image=name,x=cx-size/2,y=cy-h/2,w=size,h=h,colour={128,128,128,byte(alpha*255)},tag=tag,slot=slot}
end
function E.build(ctx,s,H)
 local ops={};local x,y,k=E.geometry();local a=s.alpha or 1
 local health=clamp(s.health or 0,0,1)
 image(ops,'hud_health_ico_health',x,y+3*k,24*k,25*k,{150,110,20,byte(a*255)},'e3_health_cross')
 text(ops,math.floor(health*100+.5),x+63*k,y,.82*k,a,'e3_health',nil,'center')
 local cx,cy=x+63*k,y+77*k
 local weapon_x=cx-11*k
 local badge_first=#ops+1
 image(ops,'radial_circle',cx-39.5*k,cy-39.5*k,79*k,79*k,{128,128,128,byte(a*255)},'e3_weapon_disc')
 E.picture(ops,'chrome_ring',cx,cy,79*k,a,'e3_weapon_ring')
 E.coin(ops,badge_first,cx,s.e3_angle or 0)
 if health>0 then
  local id=s.armed and s.weapon_icon or (ctx and UI.bitmap(ctx,'fist'))
  if not s.armed and not ctx then E.weapon(ops,nil,'fist',weapon_x,cy,86*k,a,'e3_weapon') end
  if id and UI.bitmap_ready(id) then E.weapon(ops,id,nil,weapon_x,cy,86*k,a,'e3_weapon') end
  local clip=H.ammo(s.ammo_text)
  if s.armed and clip and not ({baseball_bat=true,nightstick=true,tire_iron=true,knife=true,pimp_slap=true,unarmed=true})[(s.weapon_data or {}).name] then
   local width=54*k;local value=tonumber(clip.text)
   local capacity=(s.weapon_data or {}).capacity or 0
   if capacity<=0 then capacity=math.max(1,(s.weapon_data or {}).maximum or value or 1) end
   local fraction=clip.infinite and 1 or clamp((value or 0)/capacity,0,1)
   for row=-2,3 do
    local inset=(math.abs(row-.5)>2 and 2 or 0)*k
    rect(ops,cx-width/2+inset,cy+(45+row)*k,width-2*inset,k,{0,0,0,byte(a*85)},'e3_ammo_shadow')
   end
   for row=0,5 do
    local inset=(math.abs(row-2.5)>2 and 2 or 0)*k
    rect(ops,cx-width/2+inset,cy+(42+row)*k,width-2*inset,k,{35,35,40,byte(a*255)},'e3_ammo_empty')
   end
   if fraction>0 then for row=0,5 do
    local inset=(math.abs(row-2.5)>2 and 2 or 0)*k
    local v=({75,190,245,170,120,65})[row+1]
    rect(ops,cx-width/2+inset,cy+(42+row)*k,math.max(k,width*fraction-2*inset),k,{v,v,v,byte(a*255)},'e3_ammo_fill')
   end end
   if clip.infinite then image(ops,'ui_hud_infinity',cx-14*k,cy+49*k,28*k,20*k,{128,128,128,byte(a*255)},'e3_ammo')
   else local n=tostring(value or 0);text(ops,n,cx,cy+51*k,.55*k,a,'e3_ammo',nil,'center',E.ammo_colour(fraction)) end
  end
 end
 local levels=s.e3_visual or s.e3_levels or {};local gang=s.e3_gang;local visibility=s.e3_visibility or {}
 E.bar(ops,x+125*k,y+4*k,k,s.e3_respect_fill or s.respect_fill or 0,{105,35,180},a,'e3_respect','R',nil,s.e3_respect_flash)
 if gang and (visibility[gang] or ((levels[gang] or 0)>0 and 1 or 0))>0 then
  local rgb=({[0]={143,34,30},[1]={165,128,25},[2]={48,100,168},[3]={115,48,155}})[gang]
  local icon=({[0]='notoriety_cross',[1]='notoriety_crown',[2]='notoriety_rim',[3]='hud_health_ico_saints'})[gang]
  E.bar(ops,x+158*k,y+4*k,k,levels[gang]/5,rgb,a*(visibility[gang] or 1),'e3_gang',nil,icon,(s.e3_flash or {})[gang])
 end
 if (visibility[4] or ((levels[4] or 0)>0 and 1 or 0))>0 then E.bar(ops,x+191*k,y+4*k,k,levels[4]/5,{38,97,175},a*(visibility[4] or 1),'e3_police',nil,'notoriety_star',(s.e3_flash or {})[4],s.e3_siren,s.time) end
 return ops
end
function E.cash(ctx)
 local ptr=ctx:r(5);if not G.pointer_ok(ptr) then return false end
 local chars={};local glyphs=require('e3_font_data');local done=false
 for i=0,63 do
  local n=wml.read_u16(ptr+i*2)
  if n==0 then done=true;break end
  if n>127 then return false end
  local ch=string.char(n);if not glyphs[ch] then return false end
  chars[#chars+1]=ch
 end
 if not done then return false end
 local value=table.concat(chars);if value=='' then return false end;local F=require('e3_font');local size=.65
 local x=1235-F.width(value)*size;local y=650;local alpha=byte(clamp(ctx:f(2),0,1)*255)
 local ops={{text=value,x=x+2,y=y+2,size=size,font='e3_white',colour={0,0,0,byte(alpha*.75)},tag='e3_cash_shadow'}}
 for _,ch in ipairs(chars) do
  ops[#ops+1]={text=ch,x=x,y=y,size=size,font='e3_white',colour=ch=='$' and {16,91,44,alpha} or {255,255,255,alpha},gloss=ch=='$',tag='e3_cash'}
  x=x+(glyphs[ch].width+3)*size
 end
 UI.with_state(ctx,true,function() UI.draw(ctx,ops) end)
 return true
end
function E.homie(index,count)
 local x,y,k=E.geometry();local columns=3;local step=42*k
 return x-38*k-(index%columns)*step,y+60*k+math.floor(index/columns)*step,.52*k
end
function E.ping(s)
 local now=s.time or 0;local selected=s.selected
 if selected==nil then
  local best=0
  for i=0,7 do local h=(s.hover or {})[i] or 0;if h>best then selected=i;best=h end end
 end
 local key=s.drug_mode and ('d'..tostring(s.drug_selected)) or ('w'..tostring(selected))
 local p=E.hover_pose
 if not p or p.key~=key or now<p.clock or now-p.clock>1.5 then p={key=key,at=now};E.hover_pose=p end
 p.clock=now
 local t=((now-p.at)/1.1)%1
 return t,selected
end
function E.wheel(s)
 local ops={};local moving=C.values.motion;local x=C.values.e3_wheel_x or 1000;local y=C.values.e3_wheel_y or 360
 local phase,selected=E.ping(s)
 local k=(C.values.e3_wheel_scale or 100)/100*.85;local radius=110*k
 x=clamp(x,440*k,1270-152*k);y=clamp(y,160*k,710-160*k)
 for i=0,7 do
  local slot=s.slots[i] or {};local angle=slot.angle or (-math.pi/2+i*math.pi/4)
  local px,py=x+math.cos(angle)*radius,y+math.sin(angle)*radius;local alpha=clamp(slot.alpha or 1,0,1)
  local h=clamp((s.hover or {})[i] or 0,0,1)
  if h>.002 then
   image(ops,'radial_circle_glow',px-49*k,py-49*k,98*k,98*k,{128,128,128,byte(alpha*h*50)},'e3_wheel_highlight')
   local t=moving and phase or .3;local pulse=moving and (1-t)^1.8 or .3
   local size=(94+30*(t*t*(3-2*t)))*k
   image(ops,'radial_circle_glow',px-size/2,py-size/2,size,size,{128,128,128,byte(alpha*(i==selected and 1 or h*.15)*pulse*255)},'e3_wheel_pulse')
  end
  image(ops,'radial_circle',px-32*k,py-32*k,64*k,64*k,{128,128,128,byte(alpha*255)},'e3_wheel_disc')
  E.picture(ops,'chrome_ring',px,py,64*k,alpha,'e3_wheel_ring')
  if slot.image or (slot.icon and UI.bitmap_ready(slot.icon)) then E.weapon(ops,slot.icon,slot.image,px,py,70*k,alpha*(slot.disabled and .38 or 1),'e3_wheel_weapon',i) end
 end
 -- Native consumables remain accessible in a compact diamond left of the wheel.
 for i=0,3 do
  local angle=-math.pi/2+i*math.pi/2;local px=x-270*k+math.cos(angle)*40*k;local py=y+math.sin(angle)*40*k
  image(ops,'radial_circle',px-21*k,py-21*k,42*k,42*k,{128,128,128,255},'e3_drug_disc')
  E.picture(ops,'chrome_ring',px,py,42*k,1,'e3_drug_ring')
  if s.drug_mode and s.drug_selected==i then
   local t=moving and phase or .3;local size=(60+20*t*t*(3-2*t))*k
   image(ops,'radial_circle_glow',px-size/2,py-size/2,size,size,{128,128,128,byte(255*(moving and (1-t)^1.8 or .4))},'e3_drug_glow')
  end
  local d=(s.drugs or {})[i]
  if d and d.icon then ops[#ops+1]={bitmap=d.icon,x=px-23*k,y=py-23*k,w=46*k,h=46*k,colour={128,128,128,255},tag='e3_drug_icon'} end
 end
 -- The game's own stick glyph in the middle of the wheel (leaning the way the stick is
 -- pushed) and its D-pad glyph in the middle of the consumables, as the other wheels show them.
 local function glyph(h,cx,cy,size,a,tag)
  if not h or not UI.bitmap_ready(h) then return end
  ops[#ops+1]={bitmap=h,x=cx-size/2,y=cy-size/2,w=size,h=size,colour={128,128,128,a},tag=tag}
 end
 local sx,sy=clamp(s.sx or 0,-1,1),clamp(s.sy or 0,-1,1)
 glyph(s.stick,x+sx*7*k,y+sy*7*k,52*k,230,'e3_wheel_stick')
 glyph(s.dpad,x-270*k,y,34*k,210,'e3_drug_dpad')
 return ops
end
-- Only the native radar's draw call temporarily owns these anchors/metadata.
function E.radar(ctx,draw)
 if not E.active() or not E.enabled() or E.failed then return draw() end
 local alpha=clamp(ctx:f(1),0,1)
 local mask=r(0x8302367C)&0xFFFF
 if mask>=r(0x8370DD60) then return draw() end
 local sx,sy=rf(0x82FFB4EC),rf(0x82FFB4E8);local scale=math.max(sx,sy)
 if sx<=0 or sy<=0 then return draw() end
 local size=C.values.e3_map_size or 168;local cx,cy=C.values.e3_map_x or 126,C.values.e3_map_y or 590
 local addresses={0x827AF100,0x827AF104,0x82FF5EC8+mask*20+12,0x82FF5EC8+mask*20+16};local saved={}
 for i,addr in ipairs(addresses) do saved[i]=r(addr) end
 local previous=E.radar_scope;E.radar_scope={mask=mask,width=saved[3],height=saved[4],size=size}
 local ok,err=pcall(UI.with_state,ctx,false,function()
  w(addresses[1],math.floor((cx*scale-signed(r(0x82FFB4F4)))/sx+.5)&0xFFFFFFFF)
  w(addresses[2],math.floor((cy*scale-signed(r(0x82FFB4F0)))/sy+.5)&0xFFFFFFFF)
  w(addresses[3],size);w(addresses[4],size)
  draw()
 end)
 E.radar_scope=previous;for i,addr in ipairs(addresses) do w(addr,saved[i]) end
 if not ok then E.failed=true;wml.log('E3 2005 radar: native layout restored: '..tostring(err));return end
 UI.with_state(ctx,true,function() local ops={};E.picture(ops,'radar_ring',cx,cy+3,size+16,alpha*.16,'e3_radar_shadow',0,0);E.picture(ops,'radar_ring',cx,cy,size+12,alpha,'e3_radar_ring');UI.draw(ctx,ops) end)
end
function E.bitmap(ctx)
 local scope=E.radar_scope
 if not scope then return false end
 local id=ctx:r(3)&0xFFFF
 if id==(r(0x83023660)&0xFFFF) then return true end
 if id~=scope.mask then return false end
 -- Bitmap dimensions are also UV source bounds. Project with the desired size,
 -- but draw the mask using its original source rectangle and a render scale.
 local at=0x82FF5EC8+scope.mask*20;local width,height=r(at+12),r(at+16);local scale=ctx:f(1)
 w(at+12,scope.width);w(at+16,scope.height)
 ctx:set_f(1,scale*scope.size/math.max(1,scope.width))
 local ok,err=pcall(function() ctx:call_original() end)
 ctx:set_f(1,scale);w(at+12,width);w(at+16,height)
 if not ok then E.failed=true;wml.log('E3 mask: source bounds restored after error: '..tostring(err)) end
 return true
end
function E.notoriety(ctx)
 if not E.active() or not E.enabled() then ctx:call_original();return end
 local previous=E.notoriety_scope;E.notoriety_scope=true
 local ok,err=pcall(UI.with_state,ctx,false,function() ctx:call_original() end)
 E.notoriety_scope=previous
 if not ok then E.failed=true;wml.log('E3 notoriety: native state restored after error: '..tostring(err)) end
end
G.hook(G.NOTORIETY_METER,E.notoriety)
G.hook(0x822EAA20,E.notoriety)
G.hook(0x822ECDB0,function(ctx) if require('map_hybrid').direct then ctx:call_original();return end;E.radar(ctx,function() ctx:call_original() end) end)
return E
