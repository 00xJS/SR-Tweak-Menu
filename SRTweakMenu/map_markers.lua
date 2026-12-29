-- Rectangular radar placement/clipping. Other radar styles and pause map stay native.
local G,UI,F=require('game'),require('gameui'),require('map_font')
local K={ids={},count=-1}
local r,rf,wf=wml.read_u32,wml.read_f32,wml.write_f32
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
-- Ray/rectangle intersection with room for the complete marker. Nearby
-- sprites never use this: it is only for native off-screen directions/north.
function K.edge(rect,x,y,pad,always)
 local cx,cy=(rect.left+rect.right)/2,(rect.top+rect.bottom)/2
 local dx,dy=x-cx,y-cy;pad=pad or 12*rect.k
 local hx,hy=math.max(1,(rect.right-rect.left)/2-pad),math.max(1,(rect.bottom-rect.top)/2-pad)
 local ratio=math.max(math.abs(dx)/hx,math.abs(dy)/hy)
 if ratio<.00001 then return cx,cy end
 local k=always and 1/ratio or math.min(1,1/ratio)
 return cx+dx*k,cy+dy*k
end
function K.radial(ctx)
 local rect=K.B.scope and K.B.scope.rect
 local out,raw=ctx:r(3),ctx:r(6)
 ctx:call_original()
 -- Never change selection, range alpha or the native off-screen flag.
 if not rect or ctx:r(3)~=1 or not G.pointer_ok(out) then return end
 local x,y=rf(out),rf(out+4)
 if G.pointer_ok(raw) then x,y=rf(raw),rf(raw+4) end
 x,y=K.edge(rect,x,y,12*rect.k,not G.pointer_ok(raw))
 wf(out,x);wf(out+4,y)
end
function K.refresh(ctx)
 local count=r(0x8370DD60);if count==K.count then return end
 K.ids={};K.count=count
 for _,name in ipairs(require('map_marker_names')) do
  local id=UI.bitmap(ctx,name);if id and id<count and id~=0xFFFF then K.ids[id]=name end
 end
end
-- Do not rewrite projection, range fading, native scales or off-screen flags.
function K.visible(rect,x,y,w,h)
 return x+w>rect.left and x<rect.right and y+h>rect.top and y<rect.bottom
end
function K.with_clip(ctx,draw)
 local rect=K.B.scope and K.B.scope.rect
 if not rect then draw();return end
 local dc=G.call(ctx,0x8263D818,{})
 if not G.pointer_ok(dc) then draw();return end
 local old={r(dc+80),r(dc+88),r(dc+84),r(dc+92)}
 G.call(ctx,0x8263E210,{math.floor(rect.left+.5),math.floor(rect.top+.5),math.floor(rect.right+.5),math.floor(rect.bottom+.5)})
 local ok,err=pcall(draw)
 G.call(ctx,0x8263E210,old)
 if not ok then error(err) end
end
function K.draw(ctx)
 local scope=K.B.scope;if not scope or not scope.rect then return false end
 K.refresh(ctx);local name=K.ids[ctx:r(3)&0xFFFF]
 if not name then return false end
 local x,y,w,h=ctx:f(1),ctx:f(2),ctx:f(3),ctx:f(4)
 if w<=0 or h<=0 or not K.visible(scope.rect,x,y,w,h) then return true end
 if K.B.gta6 and K.B.gta6() then
  local state=K.B.state()
  local b=scope.rect
  local dx,dy=x+w/2-(b.left+b.right)/2,y+h/2-(b.top+b.bottom)/2
  local dist=math.sqrt(dx*dx+dy*dy)/math.max(.1,b.k)
  local dot=name:find('blip',1,true)
  if name=='map_blip' or name=='map_other_blip_human' then dist=math.huge end
  -- Metres for the compass (2.6.144): the radar draws HUD units (pixels / the HUD's scale) at the
  -- final zoom 0x827AF11C per metre outdoors (4 x that indoors, already in the zoom). Unproven:
  -- logged once. A marker the game pinned to the radar's edge (off screen) is far, whatever it says.
  local hud=math.max(rf(0x82FFB4EC),rf(0x82FFB4E8))
  local zoom=rf(0x827AF11C)
  if not (zoom>.02 and zoom<50) then zoom=1 end
  local metres=math.sqrt(dx*dx+dy*dy)/math.max(.01,hud)/zoom
  local hx,hy=(b.right-b.left)/2,(b.bottom-b.top)/2
  local edge=math.max(math.abs(dx)/math.max(1,hx-w*.5-2*b.k),math.abs(dy)/math.max(1,hy-h*.5-2*b.k))>.97
  if not K.zoom_logged then K.zoom_logged=true;wml.log(string.format('GTA VI compass: radar zoom %.3f, HUD scale %.3f (metres = pixels / scale / zoom)',zoom,hud)) end
  local base=name:gsub('_glow$',''):gsub('_offscr$',''):gsub('_up$',''):gsub('_down$','')
  local skip=name:find('_glow',1,true) or name:find('_offscr',1,true) or name:find('radius',1,true) or name=='map_north'
    or name:find('waypoint',1,true) or name:find('crosshair',1,true) or name:find('mask',1,true) or name:find('full',1,true) or name=='map_empty'
  -- Scale about the projected centre without changing the stored bearing.
  if not scope.hidden and not edge and not dot and not skip and
    (base:match('^map_start_') or base:match('^map_act_') or base:match('^map_store_') or base:match('^map_mp_') or base:find('save',1,true)) then
   local gain=.25*clamp(1-metres/30,0,1)
   if gain>0 then
    ctx:set_f(1,x-w*gain/2);ctx:set_f(2,y-h*gain/2)
    ctx:set_f(3,w*(1+gain));ctx:set_f(4,h*(1+gain))
   end
  end
  if state and state.contacts and #state.contacts<32 and dist>1 and not skip and (dot and dist<70 or not dot) then
   local colour={128,128,128,255}
   if dot then
    local dc=G.call(ctx,0x8263D818,{})
    if G.pointer_ok(dc) then
     -- (the draw colour is 0..1 with 1 as painted: 128 in the HUD's vertex colours)
     for j=1,3 do colour[j]=math.floor(clamp(rf(dc+48+j*4),0,2)*128+.5) end
     colour[4]=math.floor(clamp(rf(dc+64),0,1)*255+.5)
    end
   end
   state.contacts[#state.contacts+1]={name=base,angle=math.atan(dx,-dy),colour=colour,dot=dot,dist=dist,
     metres=edge and math.huge or metres,edge=edge,size=w/b.k}
  end
 end
 if K.B.gta6 and K.B.gta6() and name:match('^map_start_mission_') then
  local b=scope.rect
  local dx,dy=x+w/2-(b.left+b.right)/2,y+h/2-(b.top+b.bottom)/2
  if dx*dx+dy*dy<(.32*math.max(w,h))^2 then require('gta6_hud').corona=os.clock()+.4 end
 end
 if scope.hidden then return true end
 local purple=name=='map_other_waypoint' or name=='map_other_waypoint_dot' or name=='map_other_waypoint_glow' or name=='map_other_waypoint_offscr'
 if not purple then K.with_clip(ctx,function() ctx:call_original() end);return true end
 local id=ctx:r(3)&0xFFFF;local width=r(0x82FF5EC8+id*20+12);local height=r(0x82FF5EC8+id*20+16)
 if width<=0 or height<=0 then ctx:call_original();return true end
 local dc=G.call(ctx,0x8263D818,{});local alpha=G.pointer_ok(dc) and clamp(rf(dc+64),0,1) or 1
 local ops={};F.picture(ops,'srt_purple_'..name,0,0,1,{128,128,128,255*alpha},'map_waypoint')
 local scale=math.max(rf(0x82FFB4EC),rf(0x82FFB4E8));if scale<=0 then ctx:call_original();return true end
 for _,op in ipairs(ops) do
  op.x=(x+op.x*w/width)/scale;op.y=(y+op.y*h/height)/scale
  op.w=op.w*w/width/scale;op.h=op.h*h/height/scale
 end
 K.with_clip(ctx,function() UI.draw(ctx,ops) end);return true
end
function K.rotated(ctx)
 local scope=K.B.scope;if not scope or not scope.rect then return false end
 K.refresh(ctx);local id=ctx:r(3)&0xFFFF
 if not K.ids[id] and id~=(r(0x83023680)&0xFFFF) and id~=(r(0x83023684)&0xFFFF) then return false end
 -- North is a permanent direction marker, not a nearby-world blip.
 local north=K.ids[id]=='map_north' or id==(r(0x83023680)&0xFFFF)
 local x,y=ctx:f(1),ctx:f(2)
 if north and K.B.gta6 and K.B.gta6() then
  local b=scope.rect
  local state=K.B.state()
  if state then state.north=math.atan(x-(b.left+b.right)/2,(b.top+b.bottom)/2-y) end
 end
 if scope.hidden then return true end
 if north then
  local nx,ny=K.edge(scope.rect,x,y,12*scope.rect.k,true)
  ctx:set_f(1,nx);ctx:set_f(2,ny)
 end
 local ok,err=pcall(function() K.with_clip(ctx,function() ctx:call_original() end) end)
 ctx:set_f(1,x);ctx:set_f(2,y)
 if not ok then error(err) end;return true
end
-- Every radar object the game keeps, read straight from its own lists (2.6.145), for the GTA VI compass:
-- stores, activities, mission starts and mission objectives at any distance, not only what the radar
-- happens to draw inside its little window. Six circular lists, heads at 0x83027008 + list*4 (filled by
-- 0x822EB200; 0x822EC630 draws one list): node +4 next, +12 kind, +16 handle (0 = gone), +32 icon index
-- (-1 = none; names: the 142 pointers at 0x82038DF8, the same table 0x822EB650 turns into bitmap ids),
-- +44 bit 0x40 hidden. The world position comes from the game's own 0x822EE5E8(node, out x/y/z), which
-- the radar calls for every node it draws. Positions are cached a second for objects far off and read
-- every frame within 160 m, so a moving objective follows smoothly.
K.LISTS,K.NAMES,K.POSITION=0x83027008,0x82038DF8,0x822EE5E8
K.names,K.cache={},{}
function K.icon_name(index)
 local n=K.names[index]
 if n==nil then
  local p=r(K.NAMES+index*4);local out={}
  if G.pointer_ok(p) then
   for i=0,47 do local b=wml.read_u8(p+i);if b==0 then break end;out[#out+1]=string.char(b) end
  end
  n=#out>0 and table.concat(out) or false
  K.names[index]=n
 end
 return n or nil
end
function K.scan(ctx,s,filter)
 if not s or not s.x or not s.z then return end
 local now=os.clock()
 local buf=G.buffer(ctx,2)+0x200
 local out,seen={},{}
 for list=0,5 do
  local head=r(K.LISTS+list*4);local node,n=head,0
  while G.pointer_ok(node) and n<300 do
   n=n+1
   local handle,icon=r(node+16),r(node+32)
   if handle~=0 and icon<142 and (wml.read_u8(node+44)&0x40)==0 then
    local name=K.icon_name(icon)
    if name and (not filter or name:gsub('_glow$','')==filter) then
     local c=K.cache[node]
     if not c or c.handle~=handle or c.icon~=icon or c.near or now-c.t>1 then
      wf(buf,1e30);wf(buf+8,1e30)
      local ok=G.call(ctx,K.POSITION,{node,buf})
      local x,z=rf(buf),rf(buf+8)
      if ok~=0 and x<1e29 and z<1e29 and x==x and z==z then
       local dx,dz=x-s.x,z-s.z
       c={x=x,y=rf(buf+4),z=z,handle=handle,icon=icon,t=now,near=dx*dx+dz*dz<160*160}
      else c=nil end
      K.cache[node]=c
     end
     if c then
      seen[node]=true
      out[#out+1]={name=name,x=c.x,y=c.y,z=c.z,list=list,kind=r(node+12),glow=r(node+36),node=node}
     end
    end
   end
   node=r(node+4)
   if node==head then break end
  end
 end
 if filter then s.markers=out;return end
 for k in pairs(K.cache) do if not seen[k] then K.cache[k]=nil end end
 s.markers=out
 if not K.scan_logged and #out>0 then
  K.scan_logged=true
  local names={}
  for i=1,math.min(#out,12) do names[i]=out[i].name end
  wml.log(string.format('GTA VI compass: %d radar objects from the game\'s lists (%s ...)',#out,table.concat(names,', ')))
 end
end
function K.attach(B)
 K.B=B;G.map_marker_rotated=K.rotated
 -- Guarded native helper, original first; no projection replacement/global clip.
 G.hook(0x822E88B0,K.radial)
end
return K
