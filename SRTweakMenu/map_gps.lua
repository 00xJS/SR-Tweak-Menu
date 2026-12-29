-- Continuous GPS presentation over native projected road segments.
-- Native route search, progression, rerouting and dot counters still run.
local G,UI,Q,C=require('game'),require('gameui'),require('map_geometry'),require('hud_settings')
local R={failed=false,ADDR={route=0x822A9E10,mission=0x822AA600,segment=0x822A9A90,dot=0x8227E450}}
R.DOT_SCALE=.7
R.colours={[0]={58,13,94},[1]={128,100,22}} -- Saints royal purple #741ABC; taxi yellow #FFC72C
R.casing={[0]={29,10,47},[1]={63,54,21}}
R.starts={[0]={49,14,76},[1]={104,82,23}}
function R.gradient(kind,t)
 kind=kind==1 and 1 or 0;t=math.max(0,math.min(1,t))
 local a,b=R.starts[kind],R.colours[kind];local c={}
 for i=1,3 do c[i]=math.floor(a[i]+(b[i]-a[i])*t+.5) end
 return c
end
local rf=wml.read_f32
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<1e7 end
function R.clip(ax,ay,bx,by,bounds,inset)
 if not (finite(ax) and finite(ay) and finite(bx) and finite(by)) then return nil end
 local l,t=bounds.x+inset,bounds.y+inset
 local right,bottom=bounds.x+bounds.w-inset,bounds.y+bounds.h-inset
 if right<=l or bottom<=t then return nil end
 local dx,dy=bx-ax,by-ay;local enter,leave=0,1
 for _,pq in ipairs({{-dx,ax-l},{dx,right-ax},{-dy,ay-t},{dy,bottom-ay}}) do
  local p,q=pq[1],pq[2]
  if math.abs(p)<1e-8 then if q<0 then return nil end
  else
   local u=q/p
   if p<0 then enter=math.max(enter,u) else leave=math.min(leave,u) end
   if enter>leave then return nil end
  end
 end
 return ax+dx*enter,ay+dy*enter,ax+dx*leave,ay+dy*leave
end
-- Make ordered paths, simplify straight runs, then round short corners.
-- Fillet cuts are bounded in screen pixels, not world metres: streets stay
-- authoritative and neighbouring roads can never be joined across a gap.
function R.paths(segments,bounds,width)
 local raw={};local chain
 local function near(a,b) return (a[1]-b[1])^2+(a[2]-b[2])^2<.000001 end
 local function add(list,p)
  local n=#list
  if n>0 and near(list[n],p) then return end
  if n>1 then
   local a,b=list[n-1],list[n]
   local ax,ay=b[1]-a[1],b[2]-a[2];local bx,by=p[1]-b[1],p[2]-b[2]
   local l=math.sqrt((ax*ax+ay*ay)*(bx*bx+by*by))
   if l>0 and math.abs(ax*by-ay*bx)<l*.0005 and ax*bx+ay*by>0 then list[n]=p;return end
  end
  list[#list+1]=p
 end
 for _,v in ipairs(segments) do
  if finite(v[1]) and finite(v[2]) and finite(v[3]) and finite(v[4]) then
   local a,b={v[1],v[2]},{v[3],v[4]}
   if not near(a,b) then
    if not chain or not near(chain[#chain],a) then chain={a};raw[#raw+1]=chain end
    add(chain,b)
   end
  else chain=nil end
 end
 local rounded={};local total=0
 for _,points in ipairs(raw) do
  local smooth={points[1]}
  for i=2,#points-1 do
   local a,p,b=points[i-1],points[i],points[i+1]
   local ax,ay=p[1]-a[1],p[2]-a[2];local bx,by=b[1]-p[1],b[2]-p[2]
   local al,bl=math.sqrt(ax*ax+ay*ay),math.sqrt(bx*bx+by*by)
   local dot=(ax*bx+ay*by)/(al*bl)
   if dot>.998 or dot<-.85 then smooth[#smooth+1]=p
   else
    local cut=math.min(width*.9+.6,al*.20,bl*.20)
    if cut<width*.7+.8 then smooth[#smooth+1]=p
    else
     local q={p[1]-ax/al*cut,p[2]-ay/al*cut};local r={p[1]+bx/bl*cut,p[2]+by/bl*cut}
     smooth[#smooth+1]=q
     for j=1,4 do
      local t=j/4;local u=1-t
      smooth[#smooth+1]={u*u*q[1]+2*u*t*p[1]+t*t*r[1],u*u*q[2]+2*u*t*p[2]+t*t*r[2]}
     end
    end
   end
  end
  smooth[#smooth+1]=points[#points]
  smooth[1][3]=total
  for i=2,#smooth do
   local a,b=smooth[i-1],smooth[i]
   total=total+math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2);b[3]=total
  end
  rounded[#rounded+1]=smooth
 end
 local paths={}
 if total<=.00001 then return paths end
 for _,smooth in ipairs(rounded) do
  local visible
  for i=1,#smooth-1 do
   local a,b=smooth[i],smooth[i+1]
   local ax,ay,bx,by=R.clip(a[1],a[2],b[1],b[2],bounds,width/2+1.2)
   if ax and (bx-ax)^2+(by-ay)^2>.000001 then
    local length=math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
    local function progress(x,y)
     return (a[3]+math.sqrt((x-a[1])^2+(y-a[2])^2))/total
    end
    local start,finish={ax,ay,progress(ax,ay)},{bx,by,progress(bx,by)}
    if not visible or not near(visible[#visible],start) then visible={start};paths[#paths+1]=visible end
    visible[#visible+1]=finish
   else visible=nil end
  end
 end
 return paths
end
function R.build(segments,kind,alpha,bounds,width)
 local ops={};width=width or 3;kind=kind==1 and 1 or 0
 alpha=math.max(0,math.min(1,alpha or 1))
 local paths=R.paths(segments,bounds,width)
 local function rgba(c,a) return {c[1],c[2],c[3],math.floor(math.max(0,math.min(255,a*alpha))+.5)} end
 local function quad(points,c,colours)
  for _,p in ipairs(points) do
   p[1]=math.max(bounds.x+.1,math.min(bounds.x+bounds.w-.1,p[1]))
   p[2]=math.max(bounds.y+.1,math.min(bounds.y+bounds.h-.1,p[2]))
  end
  ops[#ops+1]={image='px_swatch_color',part={10,8,26,14},x=points[1][1],y=points[1][2],w=1,h=1,points=points,colour=c,colours=colours,tag='gps_line',route_type=kind}
 end
 local function cap(p,r,c,clear,feather)
  for i=0,7 do
   local a,b=i*math.pi/4,(i+1)*math.pi/4
   local function at(angle,radius) return {p[1]+math.cos(angle)*radius,p[2]+math.sin(angle)*radius} end
   quad({{p[1],p[2]},at(a,r),{p[1],p[2]},at(b,r)},c)
   quad({at(a,r),at(b,r),at(a,r+feather),at(b,r+feather)},c,{c,c,clear,clear})
  end
 end
 local function stroke(radius,rgb,opacity,feather,fill)
  for _,path in ipairs(paths) do
   local colours,clears={},{}
   for i,p in ipairs(path) do
    local shade=fill and R.gradient(kind,p[3]) or rgb
    colours[i],clears[i]=rgba(shade,opacity),rgba(shade,0)
   end
   local normals={}
   for i,p in ipairs(path) do
    local a,b=path[math.max(1,i-1)],path[math.min(#path,i+1)]
    local ax,ay=p[1]-a[1],p[2]-a[2];local bx,by=b[1]-p[1],b[2]-p[2]
    local al,bl=math.sqrt(ax*ax+ay*ay),math.sqrt(bx*bx+by*by)
    if al<.00001 then ax,ay,al=bx,by,bl end
    if bl<.00001 then bx,by,bl=ax,ay,al end
    local nx,ny=-ay/al-by/bl,ax/al+bx/bl;local n=math.sqrt(nx*nx+ny*ny)
    if n<.00001 then nx,ny,n=-by/bl,bx/bl,1 end
    nx,ny=nx/n,ny/n
    local miter=1/math.max(.67,nx*(-by/bl)+ny*(bx/bl))
    normals[i]={nx*miter,ny*miter}
   end
   local function point(i,r)
    local p,n=path[i],normals[i];return {p[1]+n[1]*r,p[2]+n[2]*r}
   end
   -- Shared vertices join each segment into one constant-width ribbon.
   for i=1,#path-1 do
    local a,b,clear_a,clear_b=colours[i],colours[i+1],clears[i],clears[i+1]
    quad({point(i,radius),point(i+1,radius),point(i,-radius),point(i+1,-radius)},a,{a,b,a,b})
    for _,side in ipairs({-1,1}) do
     quad({point(i,radius*side),point(i+1,radius*side),point(i,(radius+feather)*side),point(i+1,(radius+feather)*side)},a,{a,b,clear_a,clear_b})
    end
   end
   cap(path[1],radius,colours[1],clears[1],feather);cap(path[#path],radius,colours[#path],clears[#path],feather)
  end
 end
 -- Colour-matched casing replaces the heavy black per-segment outline.
 -- Dark palette references: GTA V's local HUD_COLOUR_WAYPOINTDARK /
 -- HUD_COLOUR_YELLOWDARK. Saints-purple base is the user's chosen colour.
 stroke(width/2+.55,R.casing[kind],220,.55)
 stroke(width/2,R.colours[kind],255,.30,true)
 return ops
end

function R.attach(B)
 local function route(ctx,forced)
  -- GTA VI: the game's own route dots, drawn a little smaller (R.DOT_SCALE) so they leave the GPS clear
  if B.active() and B.gta6 and B.gta6() then
   R.small=true;local ok,err=pcall(function() ctx:call_original() end);R.small=false
   if not ok then error(err) end;return
  end
  if R.failed or not B.scope or not B.active() then ctx:call_original();return end
  local prior=R.scope
  local scale=math.max(rf(0x82FFB4EC),rf(0x82FFB4E8))
  if scale<=0 then ctx:call_original();return end
  local s=B.state() or {};local bounds=Q.map();local dx,dy=B.offset(s)
  bounds.x,bounds.y=bounds.x+dx,bounds.y+dy
  local capture={segments={},scale=scale,kind=forced or wml.read_u8(0x8370E0EC),alpha=ctx:f(2),bounds=bounds}
  R.scope=capture
  local ok,err=pcall(function() ctx:call_original() end)
  R.scope=prior
  if not ok then error(err) end
  local drawn,why=pcall(function()
   UI.draw(ctx,R.build(capture.segments,capture.kind,capture.alpha,capture.bounds,(C.values.map_route_width or 3)*bounds.k))
  end)
  if not drawn then R.failed=true;wml.log('Map Hybrid GPS: native dots restored next frame: '..tostring(why)) end
 end
 wml.hook(R.ADDR.route,function(ctx) route(ctx) end)
 wml.hook(R.ADDR.mission,function(ctx) route(ctx,1) end)
 wml.hook(R.ADDR.segment,function(ctx)
  local capture=R.scope
  if capture then
   local a,b=ctx:r(4),ctx:r(5)
   if G.pointer_ok(a) and G.pointer_ok(b) and #capture.segments<2048 then
    local k=capture.scale
    capture.segments[#capture.segments+1]={rf(a)/k,rf(a+4)/k,rf(b)/k,rf(b+4)/k}
   end
  end
  ctx:call_original()
 end)
 wml.hook(R.ADDR.dot,function(ctx)
  if R.saints_icon(ctx) then return end
  if R.small then
   -- f1, f2 where it goes, f3, f4 its size: shrunk about its middle
   local k=R.DOT_SCALE;local w,h=ctx:f(3),ctx:f(4)
   if w>0 and h>0 and w<64 and h<64 then
    ctx:set_f(1,ctx:f(1)+w*(1-k)/2);ctx:set_f(2,ctx:f(2)+h*(1-k)/2);ctx:set_f(3,w*k);ctx:set_f(4,h*k)
   end
   ctx:call_original();return
  end
  if not R.scope and not (B.markers and B.markers.draw(ctx)) then ctx:call_original() end
 end)
end
-- The default HUD's Saints notoriety meter (features.lua NOTORIETY_METER) shows the small fleur-de-lis from the
-- health ring. While it draws, G.saints_logo holds that bitmap's id; if this generic bitmap draw is asked for it
-- (r3 id, f1/f2 top left, f3/f4 size, screen pixels), the Saints' own notoriety icon from the carfx font is drawn
-- in its place. Unproven in play that the meter's icon comes through here: the first swap is logged.
function R.saints_icon(ctx)
 local logo=G.saints_logo
 if not logo or (ctx:r(3)&0xFFFFFFFF)~=logo then return false end
 local ok,G6=pcall(require,'gta6_hud')
 if not ok or not G6.has_glyphs() then return false end
 local UI=require('gameui')
 local scale=math.max(rf(0x82FFB4EC),rf(0x82FFB4E8))
 if scale<=0 then return false end
 local x,y,w,h=ctx:f(1)/scale,ctx:f(2)/scale,ctx:f(3)/scale,ctx:f(4)/scale
 if not (w>0 and w<200 and h>0 and h<200) then return false end
 local ops={}
 local side=math.max(w,h)
 G6.glyph(ops,G6.SAINTS_GLYPH,x+(w-side)/2,y+(h-side)/2,side,{75,35,110,255},'native_saints')
 local drew=pcall(UI.draw,ctx,ops)
 if drew and not R.saints_logged then R.saints_logged=true;wml.log('Saints notoriety meter: the Saints\' own icon drawn in place of the fleur-de-lis') end
 return drew
end
return R
