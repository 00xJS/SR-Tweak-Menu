-- Bullet Time meter: where it goes for each HUD style, its look there, saved places, the
-- vignette's slow entrance, and the E3 2005 wheel's stick glyph.
return function(T)
 local BT,C,E,UI=require('bullet_time'),require('hud_settings'),require('e3_hud'),require('gameui')
 local saved_design,saved_preview=C.values.design,C.preview
 local folder=wml.mod_folder
 local scratch=(os.getenv('TEMP') or os.getenv('TMP') or '.')..'/srtm_bt_test'
 os.execute('mkdir "'..scratch:gsub('/','\\')..'" 2>nul')
 wml.mod_folder=scratch
 os.remove(scratch..'/bullet_time_place.txt')
 BT.load_places()
 local function on_screen(ops,what)
  assert(#ops>40 and #ops<260,what..': a lean meter ('..#ops..' pieces)')
  for _,op in ipairs(ops) do
   local pts=op.points or {{op.x,op.y},{op.x+op.w,op.y+op.h}}
   for _,p in ipairs(pts) do
    assert(p[1]>=-2 and p[1]<=1282 and p[2]>=-2 and p[2]<=722,what..': stays on the screen ('..p[1]..','..p[2]..')')
   end
  end
 end
 local function has(ops,tag) for _,op in ipairs(ops) do if op.tag==tag then return true end end return false end
 for design,hud in pairs({[1]='sr22',[2]='dplus',[3]='gtax',[4]='e3'}) do
  C.preview=design
  assert(BT.hud()==hud,'HUD style '..design..' is '..hud)
  for _,horizontal in ipairs({false,true}) do
   local x,y,k=BT.where(horizontal)
   local ops=BT.meter(.6,1,true,1,x,y,k,1.5,horizontal)
   on_screen(ops,hud..(horizontal and ' horizontal' or ' vertical'))
   if hud=='e3' then assert(has(ops,'e3_bullet_time_rail'),'E3 2005 gets the chrome gauge')
   else assert(has(ops,'bullet_time_track') and not has(ops,'e3_bullet_time_rail'),hud..' gets the plain track') end
   assert(BT.STYLE[hud]==({e3='chrome',gtax='track',sr22='paint',dplus='native'})[hud],hud..' has its own look')
  end
 end
 -- E3 2005: the fourth gauge, after police, at the HUD's own size
 C.preview=4
 local hx,hy,hk=E.geometry()
 local x,y,k=BT.where(false)
 assert(x>hx+196*hk and math.abs(k-hk)<1e-6 and math.abs((y-54*k)-(hy+4*hk))<1e-6,'E3 meter lines up after the police gauge')
 -- GTA x Saints Row: beside the respect bar, as tall as the map
 C.preview=3
 local m=require('map_geometry').map()
 x,y,k=BT.where(false)
 assert(x>m.x+m.w+(C.values.map_respect_gap or 24)+5 and math.abs(y-(m.y+m.h/2))<1e-6,'GTA x Saints Row meter sits right of the respect bar')
 -- SR '22: left of its block, level with it
 C.preview=1
 do local L=require('tribal_hud').LAYOUT;local sx,sy=BT.where(false);assert(sx<L.x and sy>L.y and sy<L.y+L.height,"SR '22 meter beside its HUD") end
 C.preview=3
 -- each style keeps its own place, saved and read back
 local x0,y0,k0=BT.where(false)
 BT.set_placement('gtax',false,'dx',-40);BT.set_placement('gtax',false,'size',150)
 BT.load_places()
 x,y,k=BT.where(false)
 assert(math.abs(x-(x0-40))<1e-6 and math.abs(k-k0*1.5)<1e-6,'a moved and resized meter is saved and read back')
 C.preview=4;local ex=BT.where(false);assert(math.abs(ex-(hx+225*hk))<1e-6,'another style keeps its own place')
 C.preview=3;BT.reset_placement('gtax',false);x=BT.where(false);assert(math.abs(x-x0)<1e-6,'reset puts it back')
 BT.set_placement('gtax',false,'dx',5000);x=BT.where(false);assert(x<=1280,'never pushed off the screen')
 BT.reset_placement('gtax',false)
 -- the vignette comes in from the edges as the flash fades
 local function vignette_after(meter,seconds)
  BT.frame_off()
  local t=0
  while t<seconds do BT.frame(true,1/30,meter);t=t+1/30 end
  local v=BT.fx.v
  BT.frame_off()
  return v
 end
 assert(vignette_after(1,.1)<.01,'no vignette during the flash')
 local mid=vignette_after(1,BT.RIPPLE_TIME*.8)
 assert(mid>.05 and mid<.99,'coming in as the flash fades ('..mid..')')
 assert(vignette_after(1,BT.RIPPLE_TIME+.1)>.99,'all there once the flash is gone')
 assert(vignette_after(.1,BT.RIPPLE_TIME+.1)>.99,'the same with a low meter (it shows the time left by its depth)')
 -- the E3 2005 wheel shows the game's stick and D-pad glyphs
 local ready=UI.bitmap_ready;UI.bitmap_ready=function(id) return id~=nil end
 local ops=E.wheel({slots={},drugs={},hover={},stick=77,dpad=78,sx=.5,sy=0})
 UI.bitmap_ready=ready
 assert(has(ops,'e3_wheel_stick') and has(ops,'e3_drug_dpad'),'E3 wheel draws the stick and D-pad glyphs')
 -- bullets in flight: from the gun to the hit, slow while the world is slowed, smoke behind, then gone
 local TR=require('bullet_trails')
 TR.clear()
 local cam={0,1.5,0, 1,0,0, 0,1,0, 0,0,1}
 assert(TR.shot(0,1.4,1, 0,1.4,41, 0),'a shot is seen')
 assert(not TR.shot(0,1,1, 0,1,1.5, 0),'a shot that hits at once is not')
 TR.update(.1,.33)
 local b=TR.list[1]
 assert(b.head>2 and b.head<8,'slow enough to follow in Bullet Time ('..b.head..' m in 0.1 s)')
 local ops=TR.ops(cam,60)
 assert(has(ops,'bullet_round') and has(ops,'bullet_trail_smoke'),'a round with smoke behind it')
 assert(#ops<40,'lean ('..#ops..')')
 for _,op in ipairs(ops) do for _,pt in ipairs(op.points) do assert(pt[1]>500 and pt[1]<780,'drawn where the shot went') end end
 for _=1,11 do TR.update(.1,.33) end
 assert(TR.list[1] and TR.list[1].done,'it lands and its smoke lingers')
 ops=TR.ops(cam,60)
 assert(not has(ops,'bullet_round'),'no round once it has landed')
 for _=1,10 do TR.update(.1,.33) end
 assert(not TR.busy(),'and the smoke clears')
 TR.shot(0,1.4,-1, 0,1.4,-41, 0);TR.update(.05,.33)
 assert(#TR.ops(cam,60)==0,'nothing drawn behind the camera')
 for i=1,10 do TR.shot(0,1.4,1, i,1.4,41, 0) end
 assert(#TR.list==TR.MAX,'six at most')
 TR.clear()
 -- afterimages: copies of you drawn by the game's own character draw (body and outfit), each with
 -- your record as it was, a stand-in animation owner and a copy of that moment's bones
 do
  local AI,G=require('afterimage'),require('game')
  AI.install(G)
  local hook=T.hooks[AI.ADDR.draw]
  assert(hook,'the character draw is hooked')
  local keep={}
  for _,a in ipairs({'alloc','copy','bones','draw'}) do keep[a]=T.fake[AI.ADDR[a]] end
  local draws,fail={},false
  T.fake[AI.ADDR.alloc]=function(c) c:set_r(3,0x5D000000) end
  T.fake[AI.ADDR.copy]=function(c) local d,s,n=c:r(3),c:r(4),c:r(5);for i=0,n-4,4 do wml.write_u32(d+i,wml.read_u32(s+i) or 0) end end
  T.fake[AI.ADDR.bones]=function(c) c:set_r(3,c:r(3)==0x1234 and 60 or 0) end
  T.fake[AI.ADDR.draw]=function(c)
   if fail then error('test draw failure') end
   local d=c:r(5)
   draws[#draws+1]={mesh=c:r(3),person=c:r(4),alpha=wml.read_f32(d+4),light=wml.read_f32(d+16),fade=wml.read_u32(d+40),flag=wml.read_u32(d+48)}
  end
  local person,owner,bones,record,mesh,desc=0x7C100000,0x7C700000,0x7C710000,0x7C720000,0x7C730000,0x7C740000
  wml.write_u32(person+568,owner);wml.write_u32(owner+3592,0x1234);wml.write_u32(owner+3616,bones)
  wml.write_u32(person+4484,record);wml.write_u32(person+228,0x7C750000)
  for i=0,59 do wml.write_f32(bones+i*48,i) end
  wml.write_f32(desc+4,1);for c=0,2 do wml.write_f32(desc+16+c*4,.5) end;wml.write_u32(desc+40,person+88);wml.write_u32(desc+48,77)
  local function place(z) wml.write_f32(person+20,0);wml.write_f32(person+24,0);wml.write_f32(person+28,z) end
  local originals=0
  local function draw_you()
   local c=T.ctx();c:set_r(3,mesh);c:set_r(4,person);c:set_r(5,desc)
   -- (the game changes the descriptor as it draws you: the echoes must get it as it was)
   c.call_original=function() originals=originals+1;wml.write_f32(desc+4,.123);wml.write_u32(desc+48,0) end
   hook(c)
   wml.write_f32(desc+4,1);wml.write_u32(desc+48,77)
  end
  AI.clear();AI.off,AI.mem,AI.no_memory,AI.timer=false,nil,nil,AI.EVERY
  local behind={0,1.5,0, 0,0,1, 0}                       -- camera well behind, looking along +z
  draw_you();assert(originals==1 and #draws==0,'nothing extra before Bullet Time')
  assert(AI.prepare(T.ctx(),G) and AI.mem==0x5D000000,'memory of its own')
  place(10);AI.update(.08,1,5,person,behind);draw_you()
  assert(originals==2 and #AI.list==1,'an echo made at your draw ('..#AI.list..')')
  local e=AI.list[1]
  local p,o,b=AI.slot(e.slot)
  assert(wml.read_u32(p+568)==o and wml.read_u32(o+3616)==b and wml.read_u32(o+3592)==0x1234,'a stand-in owner with its own bones')
  assert(wml.read_f32(b+59*48)==59 and wml.read_u32(p+4484)==record and wml.read_u32(p+228)==0x7C750000,'your bones, outfit and model copied')
  assert(#draws==0,'not drawn while it is still inside you')
  for i=1,4 do place(10+i*.6);AI.update(.08,1,5,person,behind);draw_you() end
  assert(#draws>0,'drawn once you pull away')
  local d=draws[#draws]
  assert(d.mesh==mesh and d.person~=person and d.alpha>.02 and d.alpha<.95,'see-through copies of you ('..d.alpha..')')
  assert(math.abs(d.light-.5*AI.DARK)<1e-4 and d.fade==0 and d.flag==77,'darker, from the descriptor as it was before your draw')
  assert(originals==6,'you drawn once each time')
  -- out of your way: none right at the camera, none across your sights in Precise Aim
  draws={};AI.update(0,1,0,person,{0,1.5,10.5, 0,0,1, 0});draw_you()
  local near=0
  for _,x in ipairs(draws) do if wml.read_f32(x.person+28)<11.8 then near=near+1 end end
  assert(near==0,'none right at the camera')
  draws={};AI.update(0,1,0,person,{0,1.5,0, 0,0,1, 1});draw_you()
  assert(#draws==0,'aiming: none between you and the camera')
  draws={};AI.update(0,1,0,person,{0,1.5,20, 0,0,-1, 1});draw_you()
  assert(#draws>0,'aiming: the ones off past you still show')
  for _,x in ipairs(draws) do assert(x.alpha<=AI.ALPHA*.5+1e-6,'and fainter') end
  for j=1,10 do place(12.4+j*.6);AI.update(.08,1,5,person,behind);draw_you() end
  assert(#AI.list==5)
  for _,v in ipairs({behind,{0,1,30,0,0,-1,0},{-10,1,15,1,0,0,0},{10,1,15,-1,0,0,0}}) do
   draws={};AI.update(0,1,0,person,v);draw_you()
   assert(#draws>=3 and #draws<=5)
   local prev=0
   for _,x in ipairs(draws) do assert(x.alpha>prev and x.alpha<=.34);prev=x.alpha end
  end
  -- a change of clothes: the old copies are left out
  draws={};wml.write_u32(person+4484,record+16);AI.update(0,1,0,person,behind);draw_you()
  assert(#draws==0,'not drawn in an outfit you no longer wear');wml.write_u32(person+4484,record)
  -- they fade away
  for _=1,math.ceil(AI.LIFE/.08)+1 do AI.update(.08,0,0,person,behind) end
  assert(#AI.list==0,'they fade away')
  -- a failure in the game's draw turns them off, and you're still drawn
  fail=false;AI.timer=AI.EVERY
  for i=1,3 do place(20+i*.6);AI.update(.08,1,5,person,behind);draw_you() end
  fail=true;local before=originals;place(23);AI.update(.08,1,5,person,behind);draw_you()
  assert(AI.off and originals==before+1,'off after a failure, you still drawn once')
  AI.off,fail=false,false;AI.clear()
  for a,f in pairs(keep) do T.fake[AI.ADDR[a]]=f end
 end
 -- the world's sound: slowed with the world only once music_player.dll says it can
 wml.write_u32(0x00F03024,0);BT.sound_speed=1;BT.world_sound(1)
 assert(BT.sound_speed==1,'nothing without the DLL')
 wml.write_u32(0x00F03024,0x53504431);BT.world_sound(1)
 assert(math.abs(wml.read_f32(0x00F03020)-.7)<1e-3,'slowed in Bullet Time')
 BT.world_sound(0);assert(math.abs(wml.read_f32(0x00F03020)-1)<1e-6,'back to normal after')
 -- menus keep their sound at full speed, and Bullet Time's comes back after
 BT.world_sound(1);BT.menu_sound(true)
 assert(math.abs(wml.read_f32(0x00F03020)-1)<1e-6,'a menu up: full speed')
 BT.world_sound(1);assert(math.abs(wml.read_f32(0x00F03020)-1)<1e-6,'still full speed while it is up')
 BT.menu_sound(false);assert(math.abs(wml.read_f32(0x00F03020)-.7)<1e-3,'slowed again as it closes')
 BT.world_sound(0)
 -- the look: the flash (a plain wash, no ring), a vignette dark enough to see at the edges, the bloom
 do
  BT.frame_off();BT.frame(true,.016,1)
  local o=BT.overlay(1)
  assert(not has(o,'bullet_time_ripple'),'no ring with the flash')
  local function middle(list)               -- the corner nearest the middle of the screen
   for _,op in ipairs(list) do if op.x>=550 and op.x<570 and op.y>=310 and op.y<330 then return op.colours[1] end end
  end
  local m0=middle(o)
  assert(m0 and m0[4]>=120 and m0[1]>=110,'the flash wash ('..(m0 and m0[4] or -1)..')')
  for _=1,200 do BT.frame(true,.016,1) end
  o=BT.overlay(1)
  local edge=0
  for _,op in ipairs(o) do
   assert(op.tag=='bullet_time_look','one grid')
   if op.x==0 and op.y==0 then edge=op.colours[1][4] end
  end
  -- (2.6.106: lighter than 2.6.105's 215 at most, but still a clear frame in the corners)
  assert(edge>=100 and edge<=185,'the vignette shows, softer ('..edge..')')
  local m=middle(o)
  assert(m[4]>=15 and m[4]<=90,'only a soft bloom in the middle, no milky wash ('..m[4]..')')
  -- the cover's oranges: amber in the middle, burnt orange toward the edges
  local mid,out=BT.grade(0),BT.grade(1)
  assert(mid[2]>out[2]+40 and mid[1]>out[1],'amber in the middle, burnt orange out')
  assert(m[2]>m[1]*.55,'the middle is amber, not a flat brown ('..m[1]..','..m[2]..','..m[3]..')')
  assert(#o<=144,'lean ('..#o..')')
  -- steady: no breathing with the heartbeat
  local function edge_now()
   local e,c0=0,nil
   for _,op in ipairs(BT.overlay(1)) do
    for _,c in ipairs(op.colours) do if c[1]<60 and c[4]>e then e,c0=c[4],c end end
   end
   return e,c0
  end
  local _,full_c=edge_now()
  local seen={}
  for _=1,40 do BT.frame(true,.03,1);seen[#seen+1]=edge_now() end
  for i=2,#seen do assert(math.abs(seen[i]-seen[1])<=3,'the vignette holds still (only the haze under it swells a touch) ('..seen[1]..' then '..seen[i]..')') end
  -- the time left: thinner and duller as the meter drains, never gone
  for _=1,200 do BT.frame(true,.016,.05) end
  local low,lc=edge_now()
  assert(low<edge-30 and low>=30,'thinner with little time left, still there ('..low..' vs '..edge..')')
  local function even(c) return (c[2]+c[3])/(2*math.max(1,c[1])) end
  assert(even(lc)>even(full_c) and lc[1]>=18,'and duller, greyer ('..lc[1]..','..lc[2]..','..lc[3]..' vs '..full_c[1]..','..full_c[2]..','..full_c[3]..')')
  BT.frame_off()
  -- the blur keeps you sharp: no steady full-screen blur, the depth of field focused on your distance
  do
   local G=require('game');local FX=BT.FX
   local keep=G.player;local you=0x7C900000
   G.player=function() return you end
   wml.write_f32(you+G.P.POS,0);wml.write_f32(you+G.P.POS+4,0);wml.write_f32(you+G.P.POS+8,0)
   wml.write_f32(G.CAMERA+44,0);wml.write_f32(G.CAMERA+48,1);wml.write_f32(G.CAMERA+52,-4)
   wml.write_u8(FX.ON_DOF,0);wml.write_f32(FX.DOF_COC,3)
   for i=0,3 do wml.write_f32(FX.DOF_DEPTH+i*4,100+i) end
   -- the burst: blown out toward white, blurred and smeared for a moment
   BT.frame(true,.016,1)
   local r0=wml.read_f32(FX.TINT)
   assert(r0>1.6,'the burst blows the picture out ('..r0..')')
   assert(wml.read_u8(FX.ON_BLUR)==1 and wml.read_f32(FX.BLUR_R)>4,'the burst blurs')
   assert(wml.read_f32(FX.FEEDBACK)>.4,'and smears')
   for _=1,150 do BT.frame(true,.016,1) end
   assert(wml.read_u8(FX.ON_BLUR)==0 or wml.read_f32(FX.BLUR_R)<.05,'no full-screen blur once the flash is gone')
   assert(wml.read_u8(FX.ON_DOF)==1,'depth of field on')
   local d={};for i=0,3 do d[i+1]=wml.read_f32(FX.DOF_DEPTH+i*4) end
   assert(d[2]<1.5 and d[3]>6 and d[1]<d[2] and d[4]>d[3]+30,'a wide sharp band around you and your copies, 4 m off, long soft ramps ('..table.concat(d,' ')..')')
   assert(wml.read_f32(FX.DOF_COC)<=4,'only a slight blur ('..wml.read_f32(FX.DOF_COC)..')')
   -- the pulse: a slow swell of light, about 2.35 s apart
   local lo,hi=9,0
   for _=1,160 do BT.frame(true,.016,1);local r=wml.read_f32(FX.TINT);lo=math.min(lo,r);hi=math.max(hi,r) end
   assert(hi-lo>.06 and hi-lo<.2,'a gentle swell ('..lo..' to '..hi..')')
   BT.frame_off()
   assert(wml.read_u8(FX.ON_DOF)==0 and math.abs(wml.read_f32(FX.DOF_DEPTH)-100)<1e-4 and math.abs(wml.read_f32(FX.DOF_COC)-3)<1e-4,'the game own values put back')
   G.player=keep
  end
  BT.frame_off()
 end
 -- 2.6.106: nothing through the loader's look (it grades the finished frame, HUD, map and meter included);
 -- the deeper shadows are in the game's own tint, which comes before the HUD
 do
  local looks,keep={},wml.set_look
  wml.set_look=function(t) looks[#looks+1]=t or 'clear' end
  BT.frame_off();looks={}
  for _=1,60 do BT.frame(true,.016,1) end
  assert(#looks==0 and not BT.look_on,'no swap-time look while it runs ('..#looks..')')
  assert(BT.DEEPEN>0 and BT.DEEPEN<.15,'the shadows a touch deeper in the tint')
  for _=1,200 do BT.frame(false,.016,1) end
  assert(#looks==0,'and none after')
  BT.frame_off();wml.set_look=keep
 end
 -- the depth of field goes out to what you aim at (Precise Aim's target), and back to you after
 do
  local G=require('game')
  local keepP,keepF=G.player,G.precise_aim_focus
  local p=0x40100000
  wml.write_f32(p+G.P.POS,0);wml.write_f32(p+G.P.POS+4,0);wml.write_f32(p+G.P.POS+8,0)
  wml.write_f32(G.CAMERA+44,0);wml.write_f32(G.CAMERA+48,1);wml.write_f32(G.CAMERA+52,-4)
  G.player=function() return p end
  local function band() return wml.read_f32(0x838B4B4C),wml.read_f32(0x838B4B50) end
  BT.frame_off()
  G.precise_aim_focus=function() return 30 end
  for _=1,120 do BT.frame(true,.016,1) end
  local n,f=band()
  assert(n<=2 and f>=30,'focused out on the target, you still sharp ('..n..' to '..f..')')
  G.precise_aim_focus=function() return nil end
  for _=1,120 do BT.frame(true,.016,1) end
  n,f=band()
  assert(f<12,'back on you after ('..f..')')
  G.player,G.precise_aim_focus=keepP,keepF
  BT.frame_off()
 end
 -- Precise Aim: a person counts as hit only if the reticle's line goes through their body
 do
  local F=package.loaded.features
  assert(F and F.precise_hit,'precise_hit')
  local h=0x40200000
  wml.write_f32(h+20,10);wml.write_f32(h+24,0);wml.write_f32(h+28,0)
  wml.write_f32(h+244,1.8);wml.write_f32(h+256,0)
  local function shot(y) return F.precise_hit(h,{0,y,0,1,0,0}) end
  assert(shot(1.6)==true,'a head shot hits')
  assert(shot(1.0)==true,'a body shot hits')
  assert(shot(1.9)==false,'just over the head misses')
  assert(F.precise_hit(h,{0,1.2,.6,1,0,0})==false,'past the shoulder misses')
  wml.write_f32(h+244,9)
  assert(shot(1.9)==nil,'unreadable size: the game decides')
 end
 -- at the wheel the world eases off more (the car has the edge); a cutscene or a mission's end stops it at once
 do
  BT.frame_off();BT.in_car=true
  for _=1,120 do BT.frame(true,.016,1) end
  local k=BT.drive_k(.5)
  assert(math.abs(k-(1/.72-1)/(1/.5-1))<.02,'driving: the world at 0.72, not 0.5 ('..k..')')
  BT.in_car=false
  for _=1,120 do BT.frame(true,.016,1) end
  assert(math.abs(BT.drive_k(.5)-1)<.02,'on foot: the full slow-down')
  BT.stop_now()
  assert(BT.fx.s==0 and BT.fx.flash==0 and BT.overlay(0)==nil and BT.player_boost==1,'stopped at once, nothing left on screen')
 end
 -- echoes wait until you've moved SPACING from the last (no bunching up behind you)
 do
  local AI=require('afterimage')
  assert(AI.SPACING>=.4 and AI.MAX==5 and AI.CAP<=.34,'five translucent poses at most')
 end
 -- the world catches up as the bar runs low
 assert(BT.catch_up(1)==1 and BT.catch_up(BT.CATCH_UP)==1 and BT.catch_up(0)==0,'full slow-down until the last stretch')
 assert(BT.catch_up(BT.CATCH_UP/2)>.2 and BT.catch_up(BT.CATCH_UP/2)<.8,'easing back as it empties')
 -- your voice keeps its speed: the world's sound comes back up while you speak
 do
  wml.write_u32(0x00F03024,0x53504431)
  BT.frame_off();BT.voice_till=0
  for _=1,60 do BT.frame(true,.016,1) end
  assert(math.abs(wml.read_f32(0x00F03020)-.7)<.02,'slowed ('..wml.read_f32(0x00F03020)..')')
  BT.voice_heard(1)
  for _=1,30 do BT.frame(true,.016,1) end
  assert(wml.read_f32(0x00F03020)>.97,'full speed while you speak ('..wml.read_f32(0x00F03020)..')')
  BT.voice_till=0
  for _=1,60 do BT.frame(true,.016,1) end
  assert(wml.read_f32(0x00F03020)<.72,'slowed again after')
  -- and with the bar nearly empty the world (and its sound) is back near speed
  for _=1,200 do BT.frame(true,.016,.02) end
  assert(wml.read_f32(0x00F03020)>.95,'caught up at the end ('..wml.read_f32(0x00F03020)..')')
  BT.frame_off()
 end
 -- your animations a little quicker than the world's, nobody else's
 do
  local G=require('game')
  BT.install_anim(G)
  local hook=T.hooks[BT.ANIM_STEP]
  assert(hook,'the animation step is hooked')
  local got
  local function step(player)
   local c=T.ctx();c:set_r(3,player);c:set_f(1,.02);c.call_original=function(cc) got=cc:f(1) end;hook(c)
  end
  BT.frame_off();BT.anim_player=0x7C800000
  for _=1,60 do BT.frame(true,.016,1) end
  step(0x7C800000);assert(got>.02*1.2 and got<.02*2,'yours quicker ('..got..')')
  step(0x7C810000);assert(math.abs(got-.02)<1e-9,'everyone else at the world speed')
  BT.frame_off();step(0x7C800000);assert(math.abs(got-.02)<1e-9,'and yours back to normal after')
  BT.anim_player=0
 end
 wml.write_u32(0x00F03024,0)
 C.values.design,C.preview=saved_design,saved_preview
 os.remove(scratch..'/bullet_time_place.txt')
 wml.mod_folder=folder
 BT.load_places()
 print('bullet time: OK')
end
