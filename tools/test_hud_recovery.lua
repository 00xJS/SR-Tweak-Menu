return function(E)
 local H,C,M,L,G,UI,F=require('tribal_hud'),require('hud_settings'),require('hud_motion'),require('hud_layout'),require('game'),require('gameui'),require('features')
 local wf,w32,r32=wml.write_f32,wml.write_u32,wml.read_u32
 local saved={};for k,v in pairs(C.values) do saved[k]=v end
 local function reset() for _,s in ipairs(C.schema) do C.values[s.key]=s.default end;C.values.design=1;C.values.homies_placement=3;M.reset();H.motion=nil;H.beat=nil end
 -- Migrate only placements saved while the UI was off screen. Explicitly
 -- disabled reactive motion and sensitivity choices must survive the fix.
 local file=C.file;C.file='tools/test_hud_migration.tmp'
 local prefs=assert(io.open(C.file,'wb'))
 prefs:write('motion=true\nimpacts=false\ncamera=130\nstrength=200\nmoney_x=1210\nmoney_y=290\nhomies_x=1105\nhomies_y=65\n');prefs:close()
 C.load(C.file)
 assert(C.values.money_x==1235 and C.values.money_y==565 and C.values.homies_x==1190 and C.values.homies_y==105,'legacy off-screen placement attempts reset once to requested defaults')
 assert(not C.values.impacts and C.values.camera==130 and C.values.strength==200,'migration preserves motion choices')
 C.flush(os.clock(),true);C.set('money_y',300);C.flush(os.clock(),true);C.load(C.file)
 assert(C.values.money_y==300,'new valid positions persist without resetting on later load')
 os.remove(C.file);C.file=file;C.dirty=false
 reset()
 local function sample(t,patch)
  local s={player=E.player,health=1,sprint=1,armed=true,on_foot=true,x=0,z=0}
  for k,v in pairs(patch or {}) do s[k]=v end
  return H.update(s,t)
 end
 local energy={r32(0x8309ABD0),r32(0x8309ABDC)}
 wf(0x8309ABD0,2.5);wf(0x8309ABDC,10)
 assert(H.sprint_threshold()==.25,'native PantPercentage threshold')
 assert(not sample(0,{sprint=.251}).sprint_warning,'above exhaustion threshold remains clear')
 local s=sample(.02,{sprint=.25,exhausted=false})
 assert(s.sprint_warning and s.sprint_glow==1,'descending meter glows at exhaustion before zero or native standing pant flag')
 s=sample(.1,{sprint=.1,exhausted=true});assert(s.sprint_glow==1,'empty approach continues warning')
 s=sample(.2,{sprint=.6,exhausted=true});assert(s.sprint_glow==1,'native exhaustion holds on recovery')
 s=sample(.3,{sprint=.6,exhausted=false});assert(s.sprint_glow==1,'recovery release starts without a cut')
 s=sample(.5,{sprint=.8});local middle=s.sprint_glow
 assert(middle>0 and middle<1,'sprint recovery fades gradually')
 s=sample(1,{sprint=1});assert(s.sprint_glow==0 and not s.sprint_warning,'sprint glow fully releases')
 w32(0x8309ABD0,energy[1]);w32(0x8309ABDC,energy[2])
 H.motion=nil
 sample(10,{health=.2});H.note_health_beat(10,E.player)
 s=sample(10.1,{health=.8});assert(s.health_glow==1 and s.health_warning,'leaving low health completes last submitted heartbeat')
 s=sample(11.3,{health=.9});assert(s.health_glow==1,'1.32 second native heartbeat finishes first')
 s=sample(11.6,{health=1});assert(s.health_glow>0 and s.health_glow<1,'health warning gently fades after audio tail')
 assert(H.glow(s,'health').pulse<.001,'recovered health cannot create fake new heartbeat peaks')
 assert(not sample(12,{health=1}).health_warning and not H.beat,'health glow and old beat retire completely')
 H.motion=nil;sample(20,{health=.2});H.note_health_beat(20,E.player,true)
 assert(sample(22.5,{health=1}).health_glow==1,'enabled echo is included in final audible tail')
 assert(not sample(23.4,{health=1}).health_warning,'echo tail also fades to zero')
 -- Recovery state affects the actual drawn feather and every piece's fade.
 H.motion=nil;H.beat=nil;sample(30,{sprint=.2})
 local a=sample(30.1,{sprint=.6});local b=sample(30.4,{sprint=.8})
 local aa,bb=H.glow(a,'sprint'),H.glow(b,'sprint')
 assert(b.sprint_glow>0 and b.sprint_glow<a.sprint_glow and bb.opacity<aa.opacity,'rendered recovery glow loses opacity smoothly')
 local page={rows=C.rows_for(1)};local rows={}
 for _,r in ipairs(page.rows) do rows[r.id]=r end
 assert(rows.sr22_impacts.label=='Reactive motions','requested reactive menu name')
 C.values.impacts=false
 for _,id in ipairs({'strength','car','fall','bail','knockdown'}) do assert(rows['sr22_'..id].hidden(),'reactive child hides with parent off') end
 assert(not rows.sr22_camera.hidden() and not rows.sr22_impacts.hidden(),'camera controls remain independent')
 C.values.motion=false
 for _,id in ipairs({'camera','impacts','strength','car','fall','bail','knockdown'}) do assert(rows['sr22_'..id].hidden(),'motion off hides all child motion controls') end
 assert(not rows.sr22_money_x.hidden and not rows.sr22_homies_y.hidden,'stationary layout sliders remain available')
 reset()
 local scale_addrs={0x82FFB4EC,0x82FFB4E8,0x82FFB4F4,0x82FFB4F0}
 local scale_was={};for _,addr in ipairs(scale_addrs) do scale_was[addr]=r32(addr) end
 -- Real HUD centre values: a missing regression in 1.9.16 made both groups
 -- disappear. Test native centre-relative conversion, not helper internals.
 for _,resolution in ipairs({{1,640,360},{1.5,960,540},{2,1280,720},{1.5,1280,540}}) do
  local scale,cx,cy=table.unpack(resolution)
  wf(0x82FFB4EC,scale);wf(0x82FFB4E8,scale);w32(0x82FFB4F4,cx);w32(0x82FFB4F0,cy)
  for _,mx in ipairs({1040,1235}) do for _,my in ipairs({65,565}) do
   C.values.money_x,C.values.money_y=mx,my
   local x,y=L.money_position(100,scale,scale,cx,cy)
   assert(math.abs((x+100*.65*scale)/scale-mx)<.5/scale+.001 and math.abs(y/scale-my)<.5/scale+.001,'money edge tracks both slider limits without adding screen centre')
   assert(x>=900*scale and y>=60*scale and x+100*.65*scale<=1240*scale and y+24*.65*scale<590*scale,'native money pixels stay in visible right region')
  end end
  for _,hx in ipairs({1060,1190,1210}) do for _,hy in ipairs({65,105,365}) do
   C.values.homies_x,C.values.homies_y=hx,hy
   for pass=0,3 do for i=0,2 do
    local x,y=L.homie_position(i,pass)
    -- Exact formula in native 8227E2E0 with temporarily-zero base anchors.
    local px,py=x*scale+cx,y*scale+cy
    local ax,ay=L.homie_anchor(pass*3+i)
    assert(math.abs(px/scale-ax)<=.501 and math.abs(py/scale-ay)<=.501,'native homie anchor rounding stays within half a layout unit')
    assert(px-40*scale>880*scale and px+40*scale<1280*scale and py-40*scale>=25*scale and py+40*scale<610*scale,'homie slots remain visible at all bounded slider extremes')
   end end
  end end
 end
 reset();wf(0x82FFB4EC,1);wf(0x82FFB4E8,1);w32(0x82FFB4F4,640);w32(0x82FFB4F0,360)
 local old_enabled=L.enabled;L.enabled=function() return true end
 local oldcount,oldmode=r32(E.player+2096),r32(E.player+4012)
 w32(E.player+2096,0);w32(E.player+4012,1)
 local h=E.ctx();h.regs[3]=E.player;h.call_original=function()
  assert((r32(0x8301AF48)+640)==1190,'default first homie on screen')
  assert(r32(0x8301AF4C)==((-255)&0xFFFFFFFF),'negative native y offset is preserved as signed guest word')
 end
 E.hooks[L.ADDR.homies](h)
 w32(E.player+2096,oldcount);w32(E.player+4012,oldmode);L.enabled=old_enabled
 for addr,v in pairs(scale_was) do w32(addr,v) end
 -- Delayed vehicle exit, with native collision stronger than a fixed timer.
 local function motion(t,patch)
  local s={player=E.player,health=100,x=0,y=2,z=0,vy=0,vehicle=nil,speed=0,ragdoll=false,grounded=false}
  for k,v in pairs(patch or {}) do s[k]=v end
  M.sample(s,t)
 end
 local available=M.contact_available;M.contact_available=true
 M.reset();motion(0,{vehicle=123,speed=24});motion(.05,{ragdoll=true});motion(.2,{ragdoll=true});motion(.25,{ragdoll=true})
 assert(#M.events==0 and M.bail,'bailing airborne does not kick at exit or fixed 0.2 seconds when native contact is available')
 M.note_contact(E.player,.3);motion(.32,{ragdoll=true})
 assert(#M.events==1 and M.events[1].kind=='bail','ragdoll world impact starts fast-exit motion')
 M.reset();motion(0,{vehicle=123,speed=24});motion(.05,{grounded=false});motion(.2,{grounded=true})
 assert(#M.events==1,'upright native ground support can confirm landing')
 M.contact_available=false;M.reset()
 M.sample({player=E.player,health=100,x=0,y=2,z=0,vy=0,vehicle=123,speed=24},0)
 M.sample({player=E.player,health=100,x=0,y=2,z=0,vy=0},.05)
 M.sample({player=E.player,health=100,x=0,y=2,z=0,vy=0},.21)
 assert(#M.events==1,'0.2 second fallback used only without contact/support feedback')
 M.contact_available=available
 -- Default effects are visibly strong and scale on BOTH sides of 100%.
 for _,kind in ipairs({'car','fall','bail','knockdown'}) do
  local peak={}
  for _,strength in ipairs({0,50,100,200}) do
   C.values.strength=strength;M.reset();M.trigger(kind,0,1)
   local n=0
   for i=0,80 do local x,y=M.offset(i*.01);n=math.max(n,math.sqrt(x*x+y*y)) end
   peak[strength]=n
  end
  assert(peak[0]==0 and peak[100]>8 and peak[50]<peak[100]*.6 and peak[200]>peak[100]*1.25,'default impact is noticeable, half scales down, double scales up: '..kind)
 end
 reset()
 local getplayer=G.player;G.player=function() return E.player end
 local oldmem={}
 local function put(addr,v) if oldmem[addr]==nil then oldmem[addr]=r32(addr) end;w32(addr,v) end
 local attacker,vehicle,record=0x5BB10000,0x5BB20000,0x5BB30000
 put(attacker+72,1);put(attacker+G.P.EQUIPPED,0);wf(attacker+20,0);wf(attacker+28,0)
 put(E.player+20,0);put(E.player+28,0)
 M.reset();motion(0);M.combat_hit(E.player,attacker,20,.01);motion(.05,{ragdoll=true})
 assert(#M.events==0 and M.knockdown,'melee knockdown queues while falling')
 M.note_contact(E.player,.12);motion(.14,{ragdoll=true})
 assert(#M.events==1 and M.events[1].kind=='knockdown','hand-to-hand knockdown reacts on floor contact')
 -- Test the real native vehicle collision hook, whose damage attacker can
 -- be zero or a driver. No input, physics or health writes by this feature.
 local on=M.enabled;M.enabled=function() return true end
 local handle=r32(E.player+68)
 local health=r32(E.player+G.P.HEALTH);wf(E.player+G.P.HEALTH,100)
 M.reset();local car=E.ctx();car.regs[3]=handle;car.regs[4]=999;car.fregs[1]=15
 local calls=0
 car.call_original=function()
  calls=calls+1;M.car_hit(E.player,0,10,os.clock())
 end
 E.hooks[M.ADDR.car](car)
 assert(calls==1 and #M.events==1 and M.events[1].kind=='car' and not M.car_context,'native collision context recognises no-attacker damage and restores scope')
 M.reset();motion(0);M.combat_hit(E.player,attacker,20,.01);motion(.05,{ragdoll=true})
 put(E.player+780,1);put(record,handle);put(record+4,0);put(record+8,1)
 local contact=E.ctx();contact.regs[3]=record;contact.call_original=function() calls=calls+1 end
 -- A side-wall contact must not prematurely fire the floor reaction.
 wf(record+24,1);wf(record+28,0);wf(record+32,0);wf(record+16,wml.read_f32(E.player+24))
 M.contact=nil;E.hooks[M.ADDR.ragdoll_contact](contact)
 assert(not M.contact,'ragdoll side wall does not count as floor landing')
 wf(record+24,0);wf(record+28,1);wf(record+16,wml.read_f32(E.player+24)+2)
 E.hooks[M.ADDR.ragdoll_contact](contact)
 assert(not M.contact,'ceiling contact above the player does not count as floor landing')
 wf(record+16,wml.read_f32(E.player+24)-.1)
 E.hooks[M.ADDR.ragdoll_contact](contact)
 assert(M.contact and calls==4,'real ragdoll collision hook reports native world contact and still runs game logic')
 -- White Ex reserve/respect, heavy italic loaded ammo. Optical alignment
 -- must remain exact despite different faces and variable digit widths.
 local bitmap=UI.bitmap_ready;UI.bitmap_ready=function() return true end
 for _,ammo in ipairs({'03/42','1/999','123/00','9'}) do
  local ops=H.build(nil,{health=1,sprint=1,respect_text='12',ammo_text=ammo})
  local cl,rl
  for _,op in ipairs(ops) do
   if op.tag=='clip_digit' then assert(op.image=='srt_slate_digits','loaded ammo keeps bold face');cl=math.min(cl or op.ink[1],op.ink[1])
   elseif op.tag=='reserve_digit' or op.tag=='respect_digit' then
    assert(op.image:match(op.tag=='reserve_digit' and '^srt_ammo_%d$' or '^srt_reserve_%d$'),'reserve and respect use supplied Bold face')
    if op.tag=='reserve_digit' then rl=math.min(rl or op.ink[1],op.ink[1]) end
   end
  end
  if rl then assert(cl==rl,'mixed fonts preserve shared left edge') end
 end
 UI.bitmap_ready=bitmap;M.enabled=on;G.player=getplayer
 for addr,v in pairs(oldmem) do w32(addr,v) end
 w32(E.player+G.P.HEALTH,health)
 C.values=saved;M.reset();H.motion=nil;H.beat=nil
 print('SR22 recovery: native-centre visibility/slider bounds, smooth exhaustion/audio-tail release, mixed Helvetica fonts, reactive menu hiding, delayed grounded bail, stronger scaled impacts and melee knockdown contact OK')
end

