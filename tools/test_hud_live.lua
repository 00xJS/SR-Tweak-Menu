return function(E)
 local G,F,C,H,R,L,UI,D=require('game'),require('features'),require('hud_settings'),require('tribal_hud'),require('hud_reactions'),require('hud_layout'),require('gameui'),require('hud_death')
 local P=require('hud_reaction_curves')
 local r32,w32,wf=wml.read_u32,wml.write_u32,wml.write_f32
 local saved={};for k,v in pairs(C.values) do saved[k]=v end
 for _,s in ipairs(C.schema) do C.values[s.key]=s.default end;C.values.design=1;C.values.homies_placement=3
 C.values.design=1;C.values.homies_placement=3
 local enabled=R.enabled;R.enabled=function() return true end
 local now,real_clock=100,os.clock;os.clock=function() return now end
 -- The earlier health multiplier test can leave maximum HP at zero.
 -- Establish a living player before checking that death preserves the last frame.
 local priorMax=r32(E.player+G.P.HEALTH_MAX)
 w32(E.player+G.P.HEALTH_MAX,1000)
 local health,equipped=wml.read_f32(E.player+G.P.HEALTH),r32(E.player+G.P.EQUIPPED)
 wf(E.player+G.P.HEALTH,1000)
 local item,ammo,info,str=0x5C100000,0x5C101000,0x5C102000,0x5C103000
 w32(E.player+G.P.EQUIPPED,item);w32(item+16,ammo);w32(ammo+8,info);w32(info,str)
 local function named(n) for i=1,#n do wml.write_u8(str+i-1,n:byte(i)) end;wml.write_u8(str+#n,0) end
 local rocket=F.items.rocket_ammo.v;F.items.rocket_ammo.v=false
 for n,kind in pairs(R.names) do if kind~='rpg' and kind~='platinum_rpg' and kind~='pipe' and kind~='grenade' then
  R.reset();named(n);w32(info+100,1);w32(ammo+16,6)
  local ctx=E.ctx();ctx.regs[3]=E.player
  ctx.call_original=function() w32(ammo+16,5);ctx:set_r(3,1) end
  E.hooks[G.FIRE](ctx)
  assert(#R.events==1 and R.events[1].kind==kind,'confirmed round selects proper recoil: '..n)
  local x,y=R.offset(now+.04);assert(x~=0 or y~=0,'actual curve produces motion')
  ctx.call_original=function() end;E.hooks[G.FIRE](ctx)
  assert(#R.events==1,'dry trigger/cooldown never emits a second shot')
 end end
 named('pump_action_shotgun');w32(info+100,0);w32(ammo+16,6)
 R.reset();R.emit('pump',now);local _,half=R.offset(now+.05)
 C.values.pump_intensity=50;local _,small=R.offset(now+.05)
 C.values.pump_intensity=150;local _,large=R.offset(now+.05)
 assert(math.abs(small)<math.abs(half) and math.abs(half)<math.abs(large),'individual slider changes impact on both sides of default')
 C.values.pump_intensity=0;assert(select(3,R.offset(now+.05))==false,'zero removes pending effect')
 C.values.pump_intensity=100
 C.values.motion=false;assert(not R.emit('pump',now),'master motion off prevents new events');C.values.motion=true
 C.values.impacts=false;R.emit('pump',now);assert(#R.events==0,'reactive off prevents shots');C.values.impacts=true
 for _,pair in ipairs({{'rpg_launcher','rpg'},{'rpg_laser','platinum_rpg'},{'grenade','grenade'},{'pipe_bomb','pipe'}}) do
  R.reset();named(pair[1]);w32(info+100,2)
  local projectile=0x5C110000;w32(projectile+228,r32(E.player+68));w32(projectile+208,info)
  local ctx=E.ctx();ctx.regs[3]=r32(E.player+68);ctx.regs[4]=info
  ctx.call_original=function() ctx:set_r(3,projectile) end
  E.hooks[R.ADDR.projectile](ctx)
  assert(#R.events==1 and R.events[1].kind==pair[2],'actual successful release handles '..pair[1])
  ctx.regs[3]=r32(E.player+68);ctx.call_original=function() ctx:set_r(3,0) end
  E.hooks[R.ADDR.projectile](ctx);assert(#R.events==1,'rejected release stays still')
 end
 local near=P.capture({x=0,y=0,z=0,right_x=1,right_z=0},{x=5,y=0,z=0,audibility=1,at=now})
 local far=P.capture({x=0,y=0,z=0},{x=24,y=0,z=0,audibility=1,at=now})
 local muted=P.capture({x=0,y=0,z=0},{x=5,y=0,z=0,audibility=0,at=now})
 assert(near.gain>far.gain and far.gain>0 and muted.gain==0,'full 3D distance and audibility attenuation')
 assert(P.strength({x=0,y=30,z=0},{x=0,y=0,z=0,audibility=1})==0,'vertical separation counts')
 -- Exercise universal explosion -> submitted native cue -> post-spatial
 -- voice gain, including handle generation and a zero occlusion gain.
 local definition,pos,req,out=0x5C120000,0x5C121000,0x5C122000,0x5C123000
 local voice=0x82911AE8+7*416;local px,py,pz=G.vec(E.player+G.P.POS)
 w32(definition+68,2);w32(0x829CE4E8+2*52+16,4321)
 wf(pos,px+5);wf(pos+4,py);wf(pos+8,pz)
 w32(req+4,4321);wf(req+32,px+5);wf(req+36,py);wf(req+40,pz)
 w32(out+8,(55<<8)|7);w32(voice+172,55);w32(voice+8,0x5C130000)
 for _,off in ipairs({28,32,36,40}) do wf(voice+off,1) end
 local function blast()
  local ctx=E.ctx();ctx.regs[3]=definition;ctx.regs[7]=pos
  ctx.call_original=function() G.hud_sound(req,out);ctx:set_r(3,1) end
  E.hooks[R.ADDR.explosion](ctx)
 end
 R.reset();blast();assert(#R.pending==1 and #R.events==0,'blast awaits real spatial sound update')
 R.audio_updated(now+.01);assert(#R.events==1 and R.events[1].kind=='blast','post-spatial cue creates exactly one blast')
 R.audio_updated(now+.02);assert(#R.events==1,'no per-voice/per-victim duplicate')
 local gain=R.events[1].gain
 R.reset();wf(voice+36,.05);blast();R.audio_updated(now+.01)
 assert(#R.events==1 and R.events[1].gain<gain*.5,'native obstruction softens the same nearby blast')
 R.reset();wf(voice+36,0);blast();R.audio_updated(now+.01);assert(#R.events==0,'inaudible explosion has no shake')
 R.reset();wf(voice+36,1);blast();w32(voice+172,56);R.audio_updated(now+.01);assert(#R.events==0,'recycled voice handle rejected')
 R.reset();R.emit('rpg',now);R.tick(now);assert(#R.events==1,'first update preserves newly emitted event')
 R.tick(now+1);assert(#R.events==0,'large pause/time gap clears pending motion')
 local rows={};for _,row in ipairs(C.rows_for(1)) do if row.id then rows[row.id]=row end end
 C.values.motion=false;assert(rows.sr22_blast_intensity.hidden() and not rows.sr22_death.hidden,'motion children hide, death toggle independent')
 C.values.motion=true;C.values.impacts=false;assert(rows.sr22_rpg_intensity.hidden(),'reactive children hide');C.values.impacts=true
 -- All twelve layout preview anchors stay in bounds and use each selected
 -- arrangement; drawing previews never touches native party entries.
 for mode=1,3 do C.values.homies_layout=mode
  for _,x in ipairs({1060,1210}) do for _,y in ipairs({65,365}) do
   C.values.homies_x,C.values.homies_y=x,y
   local firstx,firsty=L.homie_anchor(0,12)
   for i=0,11 do
    local ax,ay,size=L.homie_anchor(i,12)
    assert(ax-size*32>=800 and ax+size*32<=1260 and ay-size*32>=25 and ay+size*32<=695,'12 portrait layout stays inside right screen region')
    if mode==1 then assert(ax==firstx and (i==0 or ay>firsty),'vertical column') end
    if mode==2 then assert(ay==firsty and (i==0 or ax<firstx),'horizontal row') end
   end
  end end
  L.preview({id='sr22_homies_layout'},true);assert(#UI.preview==60,'all twelve empty-party preview markers are visible')
 end
 L.preview({id='sr22_money_y'},true);assert(UI.preview and UI.preview[1].text:sub(1,1)=='$','money preview shows on its slider')
 L.preview({id='sr22_camera'},true);assert(UI.preview==nil,'leaving slider hides preview')
 L.preview({id='sr22_money_y'},false);assert(UI.preview==nil,'feature off hides preview')
 local layout_enabled,measure,format=L.enabled,E.fake[0x8264EF48],E.fake[0x822DE010]
 local saved_motion=H.motion;L.enabled=function() return true end;H.motion={alpha=.75}
 local scaling={};for _,a in ipairs({0x82FFB4EC,0x82FFB4E8}) do scaling[a]=r32(a);wf(a,1) end
 E.fake[0x8264EF48]=function(c) w32(c:r(3),100);w32(c:r(4),24) end
 local cash=E.ctx();cash.fregs[1]=1;cash.fregs[2]=0
 cash.call_original=function() assert(cash:f(2)==.75 and cash:f(1)==.65,'cash actual '..cash:f(2)..' size '..cash:f(1)..' health '..wml.read_f32(E.player+G.P.HEALTH)..' failed '..tostring(L.failed)..' player '..G.player()) end
 local money=E.ctx();money.call_original=function() E.hooks[L.ADDR.money_text](cash) end
 E.hooks[L.ADDR.money](money);assert(cash:f(2)==0 and cash:f(1)==1,'cash alpha/size arguments restored')
 local fallbacks=0;money.call_original=function() end
 E.fake[0x822DE010]=function(c) fallbacks=fallbacks+1;assert(c:f(1)==.75 and L.money,'native currency formatter used when game skips timed money drawing') end
 E.hooks[L.ADDR.money](money);assert(fallbacks==1 and not L.failed,'expired native money timer cannot hide visible SR22 cash')
 L.enabled,E.fake[0x8264EF48],E.fake[0x822DE010]=layout_enabled,measure,format;H.motion=saved_motion
 for a,v in pairs(scaling) do w32(a,v) end
 -- Death removes all contents immediately, empties all eight bars, freezes
 -- the cluster pose, fades monotonically and resets on respawn.
 local bitmap_ready=UI.bitmap_ready;UI.bitmap_ready=function() return true end
 local tracker={};local state={player=E.player,health=1,sprint=.6,armed=true,alpha=.8,ammo_text='12/42',respect_text='3',weapon_icon=350,impact_x=5}
 local function build(s) return H.build(nil,s) end
 D.update(tracker,state,now,build);state.health=0
 local ops,phase,alpha=D.update(tracker,state,now+.01,build)
 assert(phase=='empty' and alpha==.8 and #ops>0,'death starts with last visible native opacity')
 local empties=0
 for _,op in ipairs(ops) do
  if op.tag=='health_empty' or op.tag=='sprint_empty' then empties=empties+1 end
  assert(not op.number and op.tag~='weapon' and op.tag~='brush' and op.tag~='respect_symbol','death removes all contents')
  if op.colour then assert(op.colour[1]==0 and op.colour[2]==0 and op.colour[3]==0,'black skeleton') end
 end
 assert(empties==8,'four empty bars in each meter')
 local _,_,fading=D.update(tracker,state,now+.7,build);assert(fading>0 and fading<alpha,'gentle death fade')
 assert(#D.update(tracker,state,now+1.3,build)==0,'fully gone')
 state.health=1;assert(select(2,D.update(tracker,state,now+2,build))=='alive','respawn resets death')
 UI.bitmap_ready=bitmap_ready
 -- Runtime death fallback still draws after native health callbacks stop;
 -- disabling death presentation gives native death drawing its own path.
 local native_ready,draw,feature=H.ready,UI.draw,F.items.tribal_hud.v
 local front,cut,screen=G.in_front_end,G.in_cutscene,G.screen_up
 G.in_front_end=function() return false end;G.in_cutscene=function() return false end;G.screen_up=function() return false end
 H.ready=function() return true end;F.items.tribal_hud.v=true;UI.bitmap_ready=function() return true end
 local draws={};UI.draw=function(_,list) draws[#draws+1]=list end
 H.motion=nil;R.reset();now=110;wf(E.player+G.P.HEALTH,1000)
 local pass=E.ctx();pass.call_original=function()
  local c=E.ctx();c.regs[3]=E.player;c.fregs[1]=1;c.call_original=function() end;E.hooks[H.ADDR.health](c)
  c=E.ctx();c.call_original=function() end;E.hooks[H.ADDR.after_cluster](c)
 end
 E.hooks[H.ADDR.pass](pass);assert(#draws==1,'live HUD snapshot drawn')
 now=110.02;wf(E.player+G.P.HEALTH,0);pass.call_original=function() end
 E.hooks[H.ADDR.pass](pass);assert(#draws==2 and #draws[2]>0,'death draws even without native health/after-cluster callback')
 C.values.death=false;local passed=false
 pass.call_original=function()
  local c=E.ctx();c.regs[3]=E.player;c.call_original=function()
   local b=E.ctx();b.regs[3]=99;b.call_original=function() passed=true end;E.hooks[H.ADDR.bitmap](b)
  end;E.hooks[H.ADDR.health](c)
 end
 E.hooks[H.ADDR.pass](pass);assert(passed and #draws==2,'death off restores original native bitmap drawing')
 C.values.death=true;wf(E.player+G.P.HEALTH,1000)
 now=111.5;E.hooks[H.ADDR.pass](pass);assert(#draws==2,'hidden native cluster stays hidden alive')
 H.ready,UI.draw,F.items.tribal_hud.v=native_ready,draw,feature
 G.in_front_end,G.in_cutscene,G.screen_up=front,cut,screen;UI.bitmap_ready=bitmap_ready
 -- The woman's unarmed stance can be selected without replacing a rifle's
 -- hold. A genuine female pistol hold is still allowed when present.
 local m=F.move;local old={srt=m.srt,over=m.over,chain=m.chain,armed=m.armed,melee=m.melee}
 m.srt=0x5C150000;m.over={[42]={default={chain={2,1}}}};m.chain={0};m.armed=nil;m.melee={}
 local memory={};local function patch(a,n,width)
  memory[#memory+1]={a,width==1 and wml.read_u8(a) or (width==2 and wml.read_u16(a) or r32(a)),width}
  if width==1 then wml.write_u8(a,n) elseif width==2 then wml.write_u16(a,n) else w32(a,n) end
 end
 for _,spec in ipairs({{0,{{2,701},{0,702}}},{2,{{2,703},{0,704}}},{3,{{0,705}}}}) do
  local group=G.ANIM_GROUPS+spec[1]*G.ANIM_GROUP_SIZE;local slot=18000+spec[1]*4
  patch(group,spec[1]==0 and 0 or G.ANIM_GROUPS,4)
  patch(group+4+42,#spec[2],1);patch(group+872+42*2,slot,2)
  for i,pair in ipairs(spec[2]) do patch(G.ANIM_POOL_SET+(slot+i-1)*4,pair[1],4);patch(G.ANIM_POOL_ANIM+(slot+i-1)*4,pair[2],4) end
 end
 local function lookup(group)
  local c=E.ctx();c.regs[3]=m.srt;c.regs[4]=group;c.regs[5]=42;E.hooks[G.ANIM_LOOKUP](c);return c:r(3)
 end
 assert(lookup(0)==701 and lookup(2)==703 and lookup(3)==705,'female stance unarmed, actual female pistol hold, native rifle fallback')
 for _,v in ipairs(memory) do if v[3]==1 then wml.write_u8(v[1],v[2]) elseif v[3]==2 then wml.write_u16(v[1],v[2]) else w32(v[1],v[2]) end end
 m.srt,m.over,m.chain,m.armed,m.melee=old.srt,old.over,old.chain,old.armed,old.melee
 -- Early music redirection occurs before the native WMA/MP3 discriminator.
 local file=assert(io.open('../game/data/audio/MP3_Stocks/AISHA_DFM.mp3','wb'));file:write('ID3');file:close()
 local path=0x5C140000;local text='GAME:\\data\\audio\\MP3_Player\\AISHA_DFM.wma'
 for i=1,#text do wml.write_u8(path+i-1,text:byte(i)) end;wml.write_u8(path+#text,0)
 local ctx=E.ctx();ctx.regs[3]=path;local original_calls=0
 ctx.call_original=function()
  original_calls=original_calls+1;local t={};for i=0,300 do local b=wml.read_u8(ctx:r(3)+i);if b==0 then break end;t[#t+1]=string.char(b) end
  assert(table.concat(t)=='GAME:\\data\\audio\\MP3_Stocks\\AISHA_DFM.mp3','native metadata sees actual MP3 path')
  ctx:set_r(3,77)
 end
 E.hooks[0x82102B08](ctx);assert(original_calls==1 and ctx:r(3)==77,'native return preserved')
 os.remove('../game/data/audio/MP3_Stocks/AISHA_DFM.mp3')
 local native_next=E.fake[0x82217118];local called=0
 E.fake[0x82217118]=function(c) called=called+1;assert(r32(0x827E69D4)==1 and c:r(4)==0,'EOF next keeps playback intent and repeat-one semantics');c:set_r(3,1) end
 F.music={song='test',length=10,played=10,last=now,started=true};w32(0x827E69D4,0)
 F.update_music(E.ctx());now=now+.3;F.update_music(E.ctx());assert(called==1,'EOF state zero advances exactly once')
 F.music={song='stopped',length=100,played=10,last=now,started=true};w32(0x827E69D4,0)
 F.update_music(E.ctx());now=now+.5;F.update_music(E.ctx());assert(called==1,'stopping mid-song does not auto-resume')
 E.fake[0x82217118]=native_next;F.music=nil;w32(0x827E69D4,0)
 local T=require('facial_import_test');assert(#T.page().rows==25,'Juiced compatibility link opens the 25 playable expression choices (Blank removed)')
 w32(E.player+G.P.HEALTH_MAX,priorMax)
 F.items.rocket_ammo.v=rocket;wf(E.player+G.P.HEALTH,health);w32(E.player+G.P.EQUIPPED,equipped)
 R.reset();R.enabled=enabled;C.values=saved;C.dirty=false;UI.preview=nil;H.motion=nil;H.beat=nil;os.clock=real_clock
 print('1.9.22: native shot/release events, spatial explosion gain, sliders, three 12-slot layouts, hover previews, death skeleton/fade, MP3 metadata and EOF recovery OK')
end
