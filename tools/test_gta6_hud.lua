-- GTA VI HUD (style 5): the GTA x Saints Row radar with the GPS unit, the stacked bars at the top left (notch at
-- half, length from the game's maximum, always on or dynamic), focus from Bullet Time, the food fill, the heat
-- plate inside the GPS screen, and the cash's full stop.
return function(E)
 local G=require('game')
 local B,H,C,G6,U=require('map_hybrid'),require('tribal_hud'),require('hud_settings'),require('gta6_hud'),require('map_upper')
 local BT=require('bullet_time')
 local design,preview,live,bars_mode=C.values.design,C.preview,BT.live,C.values.g6_bars
 local persist=G6.persist;G6.persist=false;G6.base={}
 C.preview=nil;C.values.design=5;C.values.g6_bars=1
 assert(B.active() and B.gta6() and G6.active() and not require('e3_hud').active(),'GTA VI runs on the radar HUD, not E3')
 C.preview=5;assert(BT.hud()=='gta6' and BT.STYLE.gta6,'Bullet Time knows the GTA VI HUD');C.preview=nil
 local function ops(s)
  s.alpha=1;s.player=s.player or E.player;s.handle=1;s.respect_text=s.respect_text or '12';s.health_glow=0;s.sprint_glow=0
  G6.sample(s,s.time or 1);return B.build(nil,s,H)
 end
 local function tags(list) local t={};for _,op in ipairs(list) do t[op.tag]=t[op.tag] or op end;return t end
 local function all(list,tag) local r={};for _,op in ipairs(list) do if op.tag==tag then r[#r+1]=op end end;return r end
 local function colour_safe(list)
  for _,op in ipairs(list) do
   local colours=op.colours or {};if op.colour then colours[#colours+1]=op.colour end
   for _,c in ipairs(colours) do for i=1,4 do assert(c[i]>=0 and c[i]<=255 and c[i]%1==0,'GTA VI vertex colours are bytes') end end
  end
 end
 -- Bullet Time off: no focus row
 BT.live=function() return false end;G6.v=nil
 local off=ops({health=.5,sprint=.25,respect_fill=.6,time=1});local t=tags(off)
 colour_safe(off)
 assert(t.g6_health_fill and t.g6_sprint_fill and not t.g6_focus_fill and not t.g6_focus_empty,'focus bar hidden while Bullet Time is off')
 assert(t.g6_logo and t.g6_logo.image=='phone_base' and t.g6_logo.part,'ILL Wireless logo cut from the phone sprite')
 assert(t.g6_unit_body and not t.g6_tribal and t.g6_unit_shadow and t.respect_fill and t.respect_meniscus and not t.health_empty and not t.meter_divider,
  'the matte GPS unit, its shadow, tribal art and the respect tube replace the old frame and bars')
 assert(t.g6_unit_chamfer and t.g6_unit_seam and t.g6_unit_screw and t.g6_unit_grille,'the shell has a chamfer, a seam, screws and the grille dots')
 assert(not t.g6_disc and not t.g6_icon_health and not t.g6_icon_sprint,'no icons beside the bars')
 assert(not t.g6_unit_gloss,'the GPS body is matte (no gloss band)')
 local L=B.layout
 local Q=require('map_geometry').map()   -- (the ops come back in screen units: the map's own place)
 for _,op in ipairs(off) do
  if op.tag and op.tag:match('^g6_unit') then
   local inside=op.x<Q.x+Q.w-.5 and op.x+op.w>Q.x+.5 and op.y<Q.y+Q.h-.5 and op.y+op.h>Q.y+.5
   assert(not inside,'nothing of the unit covers the radar screen ('..op.tag..')')
  end
 end
 assert(t.respect_fill.x>Q.x+Q.w and t.respect_fill.x+5*Q.k<Q.x+Q.w+G6.RIGHT*Q.k,'respect sits in the unit\'s right edge')
 -- Bars at the top left of the screen, health over stamina, exact fractions, a notch at half the bar
 local hf,he,sf,se=t.g6_health_fill,t.g6_health_empty,t.g6_sprint_fill,t.g6_sprint_empty
 assert(he.x<200 and he.y<120 and hf.y<sf.y,'bars at the top left, health over stamina')
 assert(math.abs(hf.w-he.w*.5)<.01 and math.abs(sf.w-se.w*.25)<.01,'bars show the exact fractions')
 -- (2.6.145: the bar box's map-style frame is ~90 quads; map_hybrid's lean mode drops it when the UI buffer is tight)
 assert(#off<260 and not t.respect_symbol, "GPS draw budget and symbol "..#off)
 local read=wml.read_u32
 wml.read_u32=function(addr) if addr==0x835E0B5C then return 55000 end return read(addr) end
 local lean=ops({health=.5,sprint=.25,respect_fill=.6,time=1})
 wml.read_u32=read
 -- (2.6.149: B.build no longer thins the HUD; tribal_hud drops only spare compass passes under pressure)
 assert(#lean==#off and tags(lean).g6_sprint_fill and tags(lean).respect_fill,'busy queue keeps every custom asset')
 local notch=all(off,'g6_health_notch')[1]
 assert(notch and notch.colour[1]==255 and notch.w>=2 and math.abs(notch.x+notch.w/2-(he.x+he.w/2))<.01,'the notch splits the bar at half: wider, bright chrome')
 local tri=all(off,'g6_bars_tribal')
 assert(#tri>80 and tags(lean).g6_bars_tribal and tags(lean).g6_unit_chamfer,'trim survives pressure')
 local lo,hi=math.huge,-math.huge
 for _,op in ipairs(tri) do lo=math.min(lo,op.x);hi=math.max(hi,op.x+op.w) end
 local wash=tags(off).g6_bars_wash
 assert(lo<wash.x and hi>wash.x+wash.w and lo>wash.x-12 and hi<wash.x+wash.w+12,'fitted round the box, fine')
 for _,k in ipairs({'health','sprint','focus'}) do for i=1,3 do assert(G6.COLOURS.focus[2]<G6.COLOURS.sprint[2]*.6,'focus is a deep orange, not gold') end end
 assert(G6.COLOURS.focus[3]<20,'no purple in the focus bar')
 -- Bar length follows the game's maximum: half the full length at the start, growing as it's raised
 G6.base={}
 assert(G6.length('health',100)==.5 and G6.length('sprint',10)==.5,'starting maximum = half the full length')
 assert(G6.length('health',150)>.5 and G6.length('health',150)<1 and G6.length('sprint',40)==1,'raised maximum = longer bar')
 assert(G6.length('health',500)==1,'past the expected top it fills the full length')
 G6.base={}
 -- Dynamic: the bars follow SR '22's visibility (calm = hidden, hurt or armed = shown)
 C.values.g6_bars=2;G6.v=nil
 local calm={health=1,sprint=1,visibility=0,time=20}
 for i=0,30 do calm.time=20+i/30;calm.alpha=1;calm.player=E.player;calm.handle=1;G6.sample(calm,calm.time) end
 assert(calm.g6_bars_alpha<.01 and #G6.bars(calm,H)==0,'dynamic: calm hides the bars')
 calm.visibility=1;for i=1,10 do G6.sample(calm,21+i/30) end
 assert(calm.g6_bars_alpha>.99 and #G6.bars(calm,H)>0,'dynamic: combat or a hit brings them back')
 C.values.g6_bars=1;G6.v=nil
 -- Bullet Time on: focus row, glowing while it runs
 local sm={meter=.4,active=true,blink=1}
 BT.live=function() return true,sm end
 local on=tags(ops({health=1,sprint=1,time=2}))
 assert(on.g6_focus_fill and on.g6_focus_glow and math.abs(on.g6_focus_fill.w-on.g6_focus_empty.w*.4)<.01,'focus bar = Bullet Time meter, lit while active')
 -- Food: health fills smoothly to where it brings you, glowing; damage shows at once with a draining chip
 BT.live=function() return false end;G6.v=nil
 local s={player=E.player,handle=1,health=.3};G6.sample(s,10)
 s.health=.8;G6.sample(s,10.1);assert(s.g6_health<.4 and s.g6_heal==1,'food: the bar starts filling, glowing')
 for i=1,60 do G6.sample(s,10.1+i/30) end
 assert(math.abs(s.g6_health-.8)<.001,'food: it reaches where the food brought you')
 G6.sample(s,13.5);assert(s.g6_heal==0,'food glow fades after')
 s.health=.5;G6.sample(s,13.55);assert(s.g6_health==.5 and s.g6_chip>.79,'a hit shows at once, with a chip')
 for i=1,60 do G6.sample(s,13.55+i/30) end
 assert(s.g6_chip<.6,'the chip drains away')
 s.health=.502;G6.sample(s,16);assert(s.g6_health==.502,'the game\'s slow refill is followed as it comes')
 -- Heat: a black plate inside the GPS screen at the lower left, police stars and the gang's icons, widening per level
 local function heat(pol,gang)
  local list={};local P=G6.painter(list,1)
  G6.heat(P,L,{e3_levels={[1]=gang,[4]=pol},e3_visual={[1]=gang,[4]=pol},e3_visibility={[1]=gang>0 and 1 or 0,[4]=pol>0 and 1 or 0},e3_gang=1})
  return list
 end
 assert(#heat(0,0)==0,'no heat, no plate')
 local h1,h3=heat(1,0),heat(3,2)
 local p1,p3=all(h1,'g6_heat_plate')[1],all(h3,'g6_heat_plate')
 assert(p1 and #p3==2 and p3[1].w>p1.w,'each level widens the plate; police and gang sides')
 assert(#all(h3,'g6_heat_star')==3 and #all(h3,'g6_heat_gang')==2 and all(h3,'g6_heat_gang')[1].image=='notoriety_crown','stars for police, the gang\'s icon for the gang')
 local before=C.values.g6_heat
 C.values.g6_heat=2
 local vert=heat(5,5)
 local star=all(vert,'g6_heat_star')[1];local gang=all(vert,'g6_heat_gang')[1]
 assert(star.uv_points and star.uv_points[1][1]==1 and star.x>L.x+L.w-25 and star.y<gang.y and gang.y+gang.h<=L.y+L.h,'vertical preview and icon rotation')
 C.values.g6_heat=before
 local p5=all(heat(5,5),'g6_heat_plate')
 for _,p in ipairs(p5) do
  assert(p.x>=L.x and p.x+p.w<=L.x+L.w and p.y>L.y+L.h*.7 and p.y+p.h<=L.y+L.h and p.h<=G6.HEAT_H+.01,'inside the screen, along the bottom, short')
  assert(math.abs(p.y+p.h-(L.y+L.h))<.01,'flush with the screen\'s bottom edge (built into it)')
 end
 assert(math.abs(p5[1].x-L.x)<.01 and math.abs(p5[2].x+p5[2].w-(L.x+L.w))<.01,'flush with the screen\'s sides')
 assert(#all(heat(5,5),'g6_heat_shadow')==0,'no shadow past the screen\'s edge')
 assert(p5[1].x<L.x+L.w*.4 and p5[2].x+p5[2].w>L.x+L.w*.6 and p5[2].x>p5[1].x+p5[1].w,'police at the lower left, the gang mirrored at the lower right, space between')
 local pts1,pts2=p5[1].points,p5[2].points
 assert(pts1[2][1]>pts1[4][1] and pts2[1][1]<pts2[3][1],'the two plates lean towards each other (mirrored)')
 -- Heat comes and goes: slides in from off the screen's edge, flashes white, shows its icons; when it's
 -- gone it turns 90% black and slides back out the way it came
 G6.hs=nil
 local hs={e3_levels={[4]=0},e3_visual={[4]=0},e3_gang=2}
 G6.heat_step(hs,50);assert(not hs.g6_heat.police,'no heat, nothing')
 hs.e3_levels[4]=1;hs.e3_visual[4]=1;G6.heat_step(hs,50.1)
 local d=hs.g6_heat.police;assert(d and d.slide>.9 and d.icons==0,'heat: the plate starts off screen')
 local function draw_at(t) G6.heat_step(hs,t);local list={};G6.heat(G6.painter(list,1),L,hs);return list end
 local early=all(draw_at(50.2),'g6_heat_plate')[1]
 for _,pt in ipairs(early and early.points or {}) do assert(pt[1]>=L.x-.001,'sliding in, nothing drawn past the screen\'s left side') end
 draw_at(50.55);assert(hs.g6_heat.police.white>0,'it flashes white once in place')
 local shown=draw_at(51.2);assert(hs.g6_heat.police.slide==0 and #all(shown,'g6_heat_star')==1,'then shows its star')
 hs.e3_levels[2]=1;hs.e3_visual[2]=1;draw_at(51.3);assert(hs.g6_heat.gang and hs.g6_heat.gang.slide>.5,'the gang plate comes in from the right')
 hs.e3_levels[4]=0;hs.e3_visual[4]=0;draw_at(51.4);draw_at(51.66)
 assert(hs.g6_heat.police.black==1 and hs.g6_heat.police.slide==0,'cleared: it turns black where it is')
 draw_at(51.9);assert(hs.g6_heat.police.slide>0,'then slides out')
 draw_at(52.6);assert(not hs.g6_heat.police and hs.g6_heat.gang,'and it\'s gone; the gang plate stays')
 G6.hs=nil
 -- Route distance: miles from a mile up, feet under it; the route walked from the game's road pieces
 assert(G6.distance_text(1609.344*2.34)=='2.3 MI' and G6.distance_text(1609.344)=='1.0 MI','miles in tenths')
 assert(G6.distance_text(100)=='330 FT' and G6.distance_text(nil)==nil and G6.distance_text(2)==nil,'feet under a mile, nothing with no route')
 do
  local ru,rf,r16,pok=wml.read_u32,wml.read_f32,wml.read_u16,G.pointer_ok
  local mem={}
  local function road(addr,pts) mem[addr+60]=#pts;mem[addr+84]=addr+0x100
   for i,p in ipairs(pts) do mem[addr+0x100+(i-1)*12]=p[1];mem[addr+0x100+(i-1)*12+8]=p[2] end end
  -- pieces A -> B, head H; road A runs backwards (from its far end), road B forwards
  local A,B2,H,RA,RB,PL=0x70000000,0x70001000,0x70002000,0x70003000,0x70004000,0x70005000
  mem[G6.ROUTE_FIRST]=A;mem[G6.ROUTE_HEAD]=H;mem[A]=B2;mem[B2]=H;mem[A+12]=RA;mem[B2+12]=RB
  road(RA,{{100,0},{0,0}});road(RB,{{100,0},{100,200}})
  mem[G.PLAYER]=PL;mem[PL+20]=10;mem[PL+28]=0
  mem[G6.ROUTE_TARGET]=110;mem[G6.ROUTE_TARGET+8]=150
  wml.read_u32=function(a) return mem[a] or 0 end;wml.read_f32=function(a) return mem[a] or 0 end
  wml.read_u16=function(a) return mem[a] or 0 end;G.pointer_ok=function(a) return a and a>=0x70000000 and a<0x71000000 end
  local m=G6.route_metres({})
  wml.read_u32,wml.read_f32,wml.read_u16,G.pointer_ok=ru,rf,r16,pok
  assert(m and math.abs(m-(90+150+10))<.01,'route distance follows the roads: '..tostring(m))
 end
 local dl={};G6.distance(dl,G6.painter(dl,1),L,{g6_route=3000})
 local dt=tags(dl);assert(not dt.g6_route_plate and dt.g6_route_text.text=='1.9 MI' and dt.g6_route_text.font=='compacta','distance plate at the top left')
 assert(dt.g6_route_text.x>=L.x and dt.g6_route_text.y>=L.y and dt.g6_route_text.y<L.y+20,'inside the screen, top left')
 -- Top right: no heat rows any more, cash with cents
 local up={player=E.player,handle=1,health=1,time=3,e3_levels={[1]=2,[4]=3},e3_visual={[1]=2,[4]=3},e3_visibility={[1]=1,[4]=1},e3_gang=1,e3_flash={},reference=true,cash_amount=940475}
 local u=tags(U.build(nil,up,H))
 assert(not u.e3_police_fill and not u.e3_gang_fill and not u.notoriety_icon,'no heat at the top right (it is in the GPS)')
 assert(u.map_cash,'cash with cents draws (Compacta full stop)')
 local F=require('map_font');local stop={}
 assert(F.text(stop,'$9,404.75','bold',1236,26,24,1,false,'t') and F.text({},'1.5','light',100,10,20,1,false,'t'),'the full stop measures in both weights')
 do
  local c=C.values
  local og,osize,ox,oy,oa,ov=c.g6_gps,c.g6_bar_size,c.g6_bars_dx,c.g6_bars_dy,c.g6_bars_at,c.g6_view
  c.g6_bars_at=2
  for _,view in ipairs({1,3}) do for _,gps in ipairs({55,70,85}) do for size=70,110,10 do
    c.g6_view,c.g6_gps,c.g6_bar_size=view,gps,size
    local L=require('map_geometry').map()
    for _,dx in ipairs({-100,0,100}) do for _,dy in ipairs({-12,0,20}) do for _,len in ipairs({.5,1}) do
      c.g6_bars_dx,c.g6_bars_dy=dx,dy
      local list=G6.bars({health=1,sprint=1,g6_focus={meter=.5},g6_health_len=len,g6_sprint_len=len,busy=true})
      assert(tags(list).g6_bars_tribal)
      for _,op in ipairs(list) do
        assert(op.x>=L.x-G6.SIDE*L.k-.01 and op.x+op.w<=L.x+L.w+G6.RIGHT*L.k+.01,'GPS width '..op.tag)
        assert(op.y+op.h<L.y-G6.TOP*L.k-8,'GPS clearance '..op.tag)
      end
    end end end
  end end end
  -- The Inner Circle's mission panel sits above the relocated bars, at every size and height they can have.
  c.g6_bars_at,c.g6_view,c.g6_bars_dx=1,1,0
  for size=70,110,10 do for _,dy in ipairs({-12,0,20}) do
    c.g6_bar_size,c.g6_bars_dy=size,dy
    local bottom,top=999,0
    for _,op in ipairs(G6.bars({health=1,sprint=1,g6_focus={meter=.5},g6_health_len=1,g6_sprint_len=1,busy=true,mission=true})) do bottom=math.min(bottom,op.y) end
    for _,op in ipairs(require('inner_screen').panel({title='FAVOR (LIN)',text='Test'},function(_,t) return #t*9 end)) do top=math.max(top,op.y+(op.h or 26)) end
    assert(bottom>200 and bottom<999 and top>73 and top<bottom,'the mission panel at '..top..' runs into bars that start at '..bottom)
  end end
  c.g6_gps,c.g6_bar_size,c.g6_bars_dx,c.g6_bars_dy,c.g6_bars_at,c.g6_view=og,osize,ox,oy,oa,ov
  assert(C.rows_for(5)[1].key=='g6_view' and C.rows_for(5)[2].key=='g6_bars_at')
 end
 local controls={}
 for _,r in ipairs(C.rows_for(5)) do if r.key then controls[r.key]=r end end
 for _,k in ipairs({'map_heat_x','map_heat_y','map_heat_scale','map_route_width','map_scale','g6_tribal'}) do assert(not controls[k],k) end
 for _,k in ipairs({'g6_map','g6_compass','g6_bars','g6_nav','g6_scale'}) do assert(not controls[k],'row gone: '..k) end
 assert(controls.g6_view and controls.g6_view.max==3 and controls.g6_gps.default==70 and controls.g6_gps.min==55,'navigation style; map size one step smaller')
 assert(controls.g6_bars_at and not controls.g6_mission and controls.g6_obj_size and controls.g6_obj and controls.g6_compass_heat,'bar placement, objective and compass notoriety rows')
 do
  local v=C.values.g6_view
  C.values.g6_view=2
  assert(controls.g6_gps.hidden() and controls.g6_heat.hidden() and controls.g6_heat_size.hidden() and controls.map_respect_glow.hidden() and not controls.g6_compass_heat.hidden(),'compass only: the GPS rows go, the compass notoriety layout shows')
  C.values.g6_view=1
  assert(not controls.g6_gps.hidden() and not controls.map_respect_glow.hidden() and controls.g6_compass_heat.hidden(),'map back: the GPS rows return')
  C.values.g6_view=v
 end
 for k,count in pairs({g6_heat_size=3,g6_gps=3,g6_bar_size=5}) do
  local r=controls[k];assert((r.max-r.min)/r.step+1==count,k)
 end
 local prevPose,priorActivity=U.pose,H.activity;U.pose=nil;H.activity=nil
 local previous=wml.read_f32;local bonus=1
 wml.read_f32=function(a) if a==0x8309ABE0 then return bonus end return previous(a) end
 G6.v=nil;C.values.g6_bars=2
 local runner={health=1,player=E.player,handle=1,sprint=.2,armed=false,sprinting=true}
 G6.sample(runner,50)
 runner.sprinting=false;runner.sprint=1
 for i=1,99 do G6.sample(runner,50+i/10) end
 assert(runner.g6_bars_alpha==1 and runner.g6_sprint_len==.5,'hold for ten seconds')
 bonus=2
 for i=100,110 do G6.sample(runner,50+i/10) end
 assert(runner.g6_bars_alpha==0 and runner.g6_sprint_len>.6,'fade and grow on reward '..runner.g6_bars_alpha..' '..runner.g6_sprint_len..' '..tostring(G6.v.reward))
 wml.read_f32=previous;U.pose=prevPose;H.activity=priorActivity
 local nav=C.values.g6_view
 C.values.g6_view=2
 local cl=ops({health=1,sprint=1,time=45,reference=true,contacts={{name='dot',dot=true,dist=15,metres=15,size=9,angle=.1,colour={128,20,20,255},pulse=.8},
   {name='map_store_clothing_mid',metres=40,angle=-.3,dist=20},{name='map_store_gun',metres=41,angle=-.29,dist=20},{name='map_start_mission_lc',metres=900,angle=.6,dist=30},
   {name='map_store_food',metres=300,angle=.2,dist=60,edge=true}}})
 local compass=tags(cl)
 assert(compass.compass_pointer and compass.compass_pointer.image=='map_blip' and compass.compass_goal and compass.compass_respect and compass.compass_pulse and not compass.g6_unit_body,'compass only')
 assert(compass.compass_label and compass.compass_label.font=='compacta' and not compass.compass_tribal and compass.compass_tick,'Compacta letters, no flourish, chrome ticks')
 local markers={};for _,op in ipairs(all(cl,'compass_marker')) do markers[op.image]=op end
 assert(markers.map_other_waypoint and markers.map_store_clothing_mid and markers.map_store_gun and not markers.map_start_mission_lc and not markers.map_store_food,'dots as the radar\'s white dot; stores within 310 ft; far missions left off')
 assert(math.abs(markers.map_store_clothing_mid.x-markers.map_store_gun.x)>=14.9,'clustered icons pushed apart')
 assert(compass.compass_pointer.w>=14,'the player arrow is the biggest thing on the band')
 -- (2.6.145) markers from the game's radar lists, at their real distance; objectives at any distance
 local yaw=math.atan(wml.read_f32(G.CAMERA+104),wml.read_f32(G.CAMERA+112))
 local function at(name,angle,m) return {name=name,x=math.sin(angle+yaw)*m,z=math.cos(angle+yaw)*m,y=0} end
 G6.trail={}
 local ml=ops({health=1,sprint=1,time=46,x=0,z=0,markers={at('map_act_kill',.2,600),at('map_store_gun',-.2,100),at('map_store_food',.4,400),
   at('map_other_waypoint',.3,50),at('map_store_tattoo_glow',-.5,30)},contacts={
   {name='dot',dot=true,dist=10,metres=10,angle=1.6,colour={128,20,20,255}},{name='dot',dot=true,dist=10,metres=10,angle=1.95,colour={20,128,20,255}}}})
 local mk={};for _,op in ipairs(all(ml,'compass_marker')) do mk[op.image]=(mk[op.image] or 0)+1 end
 assert(mk.map_act_kill and mk.map_store_gun and not mk.map_store_food and mk.map_store_tattoo and not mk.map_other_waypoint_glow,'objectives at any distance, stores close by, glow forms shown plain, no waypoint disc')
 assert(mk.map_other_waypoint==1,'a dot near the band\'s end fades there; one past it is cut off')
 local edge=all(ml,'compass_marker');local faded
 for _,op in ipairs(edge) do if op.image=='map_other_waypoint' then faded=op end end
 assert(faded.colour[4]<200 and faded.x>G6.CX+G6.HALF*.8,'sliding off the end, fading')
 -- a dot that stops being reported eases out where the person is instead of blinking off
 local gone=ops({health=1,sprint=1,time=46,x=0,z=0,markers={},contacts={}})
 local still=all(gone,'compass_marker');assert(#still>=1 and still[1].colour[4]<faded.colour[4]+1,'the dot fades out over half a second')
 G6.trail={}
 C.values.g6_view=nav
 do
  local MT=require('gta6_mission')
  assert(not MT.bitmap and not MT.ops)
  C.values.g6_view=3
  local gps=tags(ops({health=1,sprint=1,time=47,x=0,z=0,mission=true}))
  assert(gps.g6_unit_body and not gps.compass_pointer,'map only')
  local _,y=G6.bars_origin(3,true)
  assert(y<Q.y and y>200,'mission status')
  -- The same room for the panel of an Inner Circle outing.
  local ui0=require('gameui')
  ui0.outing=true;H.sample({player=E.player});local st={player=E.player};H.sample(st);assert(st.mission==true,'an outing counts as a mission')
  ui0.outing=nil;H.sample(st);assert(st.mission==false,'and gives the place back')
  C.values.g6_view=2
  local geo=require('map_geometry')
  local x1,y1=geo.homie(0,2)
  local x2,y2=geo.homie(1,2)
  assert(x2>x1 and y1==y2 and controls.map_homies_y.hidden() and controls.map_homies.hidden())
  assert(compass.compass_pointer.w==21)
  C.values.g6_view=nav
  local old=C.values.g6_obj
  C.values.g6_obj=2
  assert(not controls.g6_obj_dx.hidden() and MT.preview_ops()[2].y>580)
  C.values.g6_obj=1
  assert(controls.g6_obj_dx.hidden())
  local original=H.enabled
  H.enabled=function() return true end
  local ui=require('gameui')
  local fr,pr=ui.frame,ui.preview
  ui.frame,ui.preview=nil,nil
  local ctx=E.ctx()
  local k=math.max(wml.read_f32(0x82FFB4EC),wml.read_f32(0x82FFB4E8),1)
  local function draw(str,x,y)
    ctx:set_r(5,G.wstr(ctx,str))
    ctx:set_f(1,x*k);ctx:set_f(2,y*k);ctx:set_f(3,1)
    MT.on_text(ctx)
  end
  C.values.g6_obj=2
  do -- Our own objective, kept by the game as 32-bit floats and drawn later (0x8264C570), is still ours. A place on
     -- a rounding edge (width times .45 often is) was taken for one of the game's, and the objective blinked.
   local single=function(v) return (string.unpack('<f',string.pack('<f',v))) end
   -- (at the player's own scale, 1: at 2 no place falls on an edge)
   local sx,sy=wml.read_f32(0x82FFB4E8),wml.read_f32(0x82FFB4EC)
   wml.write_f32(0x82FFB4E8,1);wml.write_f32(0x82FFB4EC,1)
   local missed=0
   for width=100,400 do
    local x,y=640-width*.45,498
    ctx:set_r(5,G.wstr(ctx,'Powerslide for Dex'))
    ui.innerDrawing=true;ctx:set_f(1,x);ctx:set_f(2,y);assert(MT.own(ctx));ui.innerDrawing=nil
    ctx:set_f(1,single(x));ctx:set_f(2,single(y))
    if not MT.own(ctx) then missed=missed+1 end
    MT.ours={}
   end
   wml.write_f32(0x82FFB4E8,sx);wml.write_f32(0x82FFB4EC,sy)
   assert(missed==0,missed..' of 301 places not recognised')
  end
  draw('Pilsen is under attack',640,498)
  assert(ctx:f(2)==626*k,'lower neighbourhood notice')
  do -- the name of the neighborhood makes room for what somebody says, and only then
   local clock,t=os.clock,100
   os.clock=function() t=t+.05;return t end
   local function name(y,x)
    ctx:set_r(5,G.wstr(ctx,'Pilsen'));ctx:set_f(1,(x or 369)*k);ctx:set_f(2,y*k);ctx:set_f(3,1)
    MT.make_room(ctx);return ctx:f(2)/k
   end
   assert(math.abs(name(588)-588)<.01,'nobody talks')
   ui.talk={said={586,641}}
   local at;for _=1,20 do at=name(588) end
   assert(at>=641+6 and at<670,'below two lines, still on the screen: '..at)
   assert(math.abs(name(588,1100)-588)<.01 and math.abs(name(300)-300)<.01,'other places stay')
   assert(not MT.noticeAt);name(498,640);assert(MT.noticeAt,'the game shows an objective itself')
   ui.innerDrawing=true;assert(math.abs(name(588)-588)<.01,'never our own words');ui.innerDrawing=nil
   ui.talk={said={632,687},top=500};for _=1,20 do at=name(588) end
   assert(at>440 and at<=468,'above the box with the answers: '..at)
   ui.talk={said={632,687}};for _=1,20 do at=name(588) end;assert(math.abs(at-588)<.01,'words that stand below it leave it alone')
   ui.talk=nil;for _=1,20 do at=name(588) end;assert(math.abs(at-588)<.01,'and back')
   MT.noticeAt=nil;os.clock=clock
  end
  assert(MT.preview_ops()[1].font==ctx:r(7))
  draw('Press',428,498);draw('to start Carnales mission',549,498)
  assert(ctx:f(2)==498*k,'prompt runs stay together')
  MT.promptY=nil
  draw('Trojan Horse',179,97)
  assert(ctx:f(2)==97*k,'stock title')
  draw('MISSION COMPLETED',540,184)
  assert(MT.results(),'results guard')
  MT.until_time=nil
  H.enabled=original
  ui.frame,ui.preview=fr,pr
  C.values.g6_obj=old
  local nearList,farList={},{}
  G6.compass(nearList,{x=0,z=0,markers={at('map_store_gun',.6,5)}})
  G6.compass(farList,{x=0,z=0,markers={at('map_store_gun',.6,100)}})
  assert(tags(nearList).compass_marker.w>tags(farList).compass_marker.w,'proximity')
  local straight={}
  G6.compass(straight,{x=0,z=0,markers={at('map_store_gun',0,20)}})
  local center=tags(straight).compass_marker
  assert(math.abs(center.x+center.w/2-G6.CX)<.01)
  local close={}
  G6.compass(close,{x=0,z=0,markers={at('map_store_gun',0,4)}})
  assert(tags(close).compass_pointer.colour[4]<tags(straight).compass_pointer.colour[4])
  assert(tags(straight).compass_pointer.colour[4]==255)
  -- (2.6.150) sprites grow as you close in: stores over M.NEAR, enemy squares over 250 m, the waypoint never small
  assert(G6.icon_size(G6.NEAR)==G6.ICON_MIN and G6.icon_size(5)==G6.ICON_MAX and G6.icon_size(40)>G6.icon_size(100),'store sprites scale with distance')
  assert(G6.icon_size(200,true)>G6.ICON_MIN and G6.icon_size(200,true)<G6.icon_size(60,true) and G6.icon_size(5,true)==G6.ICON_MAX,'enemy squares scale with distance')
  assert(G6.icon_size(1000,'goal')==15 and G6.icon_size(5,'goal')==24,'waypoint sprite stays readable far away')
  local dupe={}
  G6.compass(dupe,{x=0,z=0,markers={at('map_store_gun',.2,27),at('map_store_gun',.23,34),
   at('map_act_location',.5,70),at('map_act_location_glow',.5,70),at('map_start_mission_lc',.1,5)}})
  assert(#all(dupe,'compass_marker')==2,'one store and one mission square')
  local back={}
  G6.compass(back,{x=wml.read_f32(G6.ROUTE_TARGET)+100*math.sin(yaw),z=wml.read_f32(G6.ROUTE_TARGET+8)+100*math.cos(yaw),g6_route=100})
  assert(tags(back).compass_goal and tags(back).compass_distance and math.abs(tags(back).compass_goal.x-G6.CX)<G6.HALF,'behind player')
  assert(ui.room(5,1000,50) and not ui.room(5,1000,20) and not ui.room(5,600,50))
 end
 BT.live=live;C.values.design,C.preview,C.values.g6_bars=design,preview,bars_mode;G6.v=nil;G6.persist=persist;G6.base=nil
 print('GTA VI HUD: GPS unit, top-left bars, notch, length, dynamic, focus, food fill, heat plate and cash OK')
end
