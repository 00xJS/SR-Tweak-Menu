return function(E)
 local B,H,C,UI=require('map_hybrid'),require('tribal_hud'),require('hud_settings'),require('gameui')
 local r,w,wf=wml.read_u32,wml.write_u32,wml.write_f32
 local saved={};local function save(a,v,flt) saved[#saved+1]={a,r(a)};if flt then wf(a,v) else w(a,v) end end
 local failed=H.failed;local design,preview=C.values.design,C.preview;C.preview=nil;C.values.design=3
 local ready=UI.bitmap_ready;UI.bitmap_ready=function() return true end
 local function ops(s) s.alpha=1;s.respect_text='123';s.health_glow=s.health_glow or 0;s.sprint_glow=s.sprint_glow or 0;return B.build(nil,s,H) end
 local found={};for _,op in ipairs(ops({health=.5,sprint=.25,respect_fill=.6})) do found[op.tag]=op end
 assert(found.health_fill.x<found.sprint_fill.x and found.health_fill.w>found.sprint_fill.w,'health left, sprint right, accurate fractions')
 assert(found.health_empty.y==B.layout.y+B.layout.h+2 and found.sprint_empty.x==found.health_empty.x+found.health_empty.w+2 and found.meter_divider.w==2,'meters attached to map with a single black divider')
 assert(found.respect_fill.h==B.layout.h*.6 and found.respect_fill.y==B.layout.y+B.layout.h*.4,'respect fills upward')
 assert(not found.respect_digit and found.respect_symbol and found.respect_gloss and found.health_gloss and found.sprint_gloss,'respect digits hidden while idle; all meters glossy')
 assert(found.health_empty.x==B.layout.x-2 and found.sprint_empty.x+found.sprint_empty.w==B.layout.x+B.layout.w+2,'meter tracks reach both outer radar frame edges')
 assert(found.respect_shadow and found.respect_symbol_shadow,'respect bar and Saint silhouette have soft shadows')
 local motion=C.values.motion;C.values.motion=true
 local dx,dy=B.offset({camera_x=1,camera_y=-1});assert(dx==0 and dy==0,'camera never moves map hybrid')
 local dx2,dy2=B.offset({impact_x=7,impact_y=-3,camera_x=1});assert(dx2==7 and dy2==-3,'impact reactions remain independent')
 local level=B.level;B.level=nil
 local initial={player=E.player,handle=1,respect_text='12',health=1};B.sample(initial,1);assert(initial.level_age==nil,'loading a level does not animate')
 local up={player=E.player,handle=1,respect_text='13',health=1};B.sample(up,2);assert(up.level_age==0,'a real increase starts the sequence')
 local after={player=E.player,handle=1,respect_text='13',health=1};B.sample(after,6);assert(after.level_age==nil,'level number returns to symbol')
 B.level=level;C.values.motion=motion
 local show={};for _,op in ipairs(ops({health=1,sprint=1,level_age=1.5})) do show[op.tag]=op end
 assert(show.respect_digit and not show.respect_symbol,'new number occupies the symbol slot during level-up')
 local function colour_safe(list)
  for _,op in ipairs(list) do
   local colours=op.colours or {};if op.colour then colours[#colours+1]=op.colour end
   for _,c in ipairs(colours) do for i=1,4 do assert(c[i]>=0 and c[i]<=255 and c[i]%1==0,'native vertex colours must be bytes') end end
  end
 end
 colour_safe(ops({health=.17,sprint=.02,level_age=.83,alpha=.73,health_glow=.51,sprint_glow=.42}))
 local upper={health=1,armed=true,weapon_name='glock',weapon_alpha=.63,ammo_text='3/42',weapon_data={capacity=12,maximum=120},notoriety_order={1},notoriety={[1]={slot=1,level=3,alpha=.73}}}
 local count,weapon=0,0
 local u=B.build_upper(nil,upper,H);colour_safe(u)
 for _,op in ipairs(u) do if op.tag=='notoriety_icon' then count=count+1 end;if op.tag=='weapon_sprite' then weapon=weapon+1 end end
 assert(count==3 and weapon>0,'three Vice Kings symbols and original weapon sprite appear without a meter')
 assert(#require('map_assets')<=12,'shared atlas aliases stay inside native bitmap capacity')
 local sprite=require('map_weapon_sprites').glock
 assert(sprite and #require('map_asset_tiles')[sprite]>0,'original sprite texture has packed tiles')
 local font=require('map_font');local glyphs={}
 local width=font.text(glyphs,'$1,348,100','bold',1236,32,24,.42,false,'map_cash')
 assert(width and width>30 and #glyphs>0,'Compacta Bold cash supports separators and currency')
 for _,op in ipairs(glyphs) do assert(op.colour[4]==107,'native cash fade preserved');assert(op.part[1]>=0 and op.part[2]>=0,'glyph texture region valid') end
 assert(font.measure('9','light',23) and font.measure('13','light',16),'Compacta Light covers ammo and respect')
 assert(not font.measure('unsupported','bold',24),'unknown native labels are not swallowed')
 upper.notoriety_order={4,1};upper.notoriety[4]={slot=4,level=2,alpha=.4}
 local stars,crowns=0,0;local ammo_y
 for _,op in ipairs(B.build_upper(nil,upper,H)) do
  if op.image=='notoriety_star' then stars=stars+1 end
  if op.image=='notoriety_crown' then crowns=crowns+1 end
  if op.tag=='map_loaded_ammo' then ammo_y=ammo_y or op.y end
 end
 assert(stars==2 and crowns==3,'simultaneous police and active gang retain separate exact counts')
 upper.notoriety_order={1};upper.notoriety[4]=nil
 local one_y
 for _,op in ipairs(B.build_upper(nil,upper,H)) do if op.tag=='map_loaded_ammo' then one_y=one_y or op.y end end
 assert(one_y and ammo_y,'ammo can fit both heat layouts')
 upper.armed=false;upper.attacking=false
 for i=1,30 do upper.time=i*.08;B.build_upper(nil,upper,H) end
 for _,op in ipairs(B.build_upper(nil,upper,H)) do assert(op.tag~='weapon_sprite' and op.tag~='map_loaded_ammo','unarmed shows no fist or ammo') end
 upper.armed=true;upper.weapon_name='bat';upper.ammo_text=nil;upper.attacking=true;upper.time=2.5
 local melee=false;for _,op in ipairs(B.build_upper(nil,upper,H)) do if op.tag=='weapon_sprite' then melee=true end;assert(op.tag~='map_loaded_ammo','melee has no false ammo') end;assert(melee,'drawn melee remains visible')
 upper.weapon_name='glock';upper.ammo_text='<img ui_hud_infinity>';upper.attacking=false;upper.time=2.6
 local infinity=false;for _,op in ipairs(B.build_upper(nil,upper,H)) do if op.tag=='map_loaded_ammo' and op.image=='ui_hud_infinity' then infinity=true end end;assert(infinity,'infinite ammo is represented honestly')
 local low=ops({health=.1,sprint=.05,health_glow=1,sprint_glow=1,health_beat_age=0})
 local glow=false;for _,op in ipairs(low) do if op.tag=='health_glow' then glow=true end end;assert(glow,'shared warning pulse drawn')

 local N,U,Q=require('map_notoriety'),require('map_upper'),require('map_geometry')
 local prior_pose=U.pose;U.pose=nil
 local clean={player=99,handle=1,health=1,armed=false,weapon_name='fist',sprint=1,time=0}
 assert(#B.build_upper(nil,clean,H)==0,'idle unarmed display is hidden')
 clean.attacking=true;clean.time=.1
 local seen=false;for _,op in ipairs(B.build_upper(nil,clean,H)) do if op.tag=='weapon_sprite' then seen=true end end
 assert(seen,'fist appears immediately on an attack')
 clean.attacking=false
 for i=1,65 do clean.time=.1+i*.07;B.build_upper(nil,clean,H) end
 assert(#B.build_upper(nil,clean,H)==0,'fist fades while the map remains available')
 U.pose=nil;clean.armed=true;clean.weapon_name='glock';clean.ammo_text='9/120';clean.time=10
 local compact
 for _,op in ipairs(B.build_upper(nil,clean,H)) do if op.tag=='map_loaded_ammo' then compact=compact or op.y end end
 clean.notoriety_order={1};clean.notoriety={[1]={slot=1,level=3,alpha=1}}
 for i=1,20 do clean.time=10+i*.04;B.build_upper(nil,clean,H) end
 local expanded
 for _,op in ipairs(B.build_upper(nil,clean,H)) do if op.tag=='map_loaded_ammo' then expanded=expanded or op.y end end
 assert(expanded>compact+20,'heat makes space below cash; zero heat stays compact')
 clean.weapon_data={capacity=12,maximum=120};clean.ammo_text='9/0';clean.time=11
 local red=false
 for _,op in ipairs(B.build_upper(nil,clean,H)) do if op.tag=='map_reserve_ammo' and op.colour[1]>op.colour[2]*3 then red=true end end
 assert(red,'empty reserve is red rather than transparent white')
 local levels={[0]=0,[1]=0,[2]=0,[3]=0,[4]=0};local ns={player=999,handle=7}
 N.update(ns,0,levels);levels[1]=1;N.update(ns,.1,levels)
 assert(ns.heat_rows[1].events[1].direction==1,'gain creates a single acquisition event')
 N.update(ns,.5,levels);assert(ns.heat_rows[1].events[1].at==.1,'holding heat does not restart the animation')
 levels[1]=0;N.update(ns,.6,levels)
 assert(ns.heat_rows[1].events[1].direction==-1 and ns.heat_rows[1].render==1,'lost icon persists for reverse playback')
 local forward={level=1,events={[1]={at=0,duration=1,direction=1}}}
 local reverse={level=0,events={[1]={at=0,duration=1,direction=-1}}}
 local g,_,p=N.effect(forward,1,.2);local rg,_,rp=N.effect(reverse,1,.8)
 assert(math.abs(g-rg)<.000001 and math.abs(p-rp)<.000001,'loss evaluates the exact effect backwards')
 local steady=N.effect({level=5,events={}},3,10);assert(steady>.2 and steady<.4,'full heat has a restrained persistent outline')
 for _,slot in ipairs({0,1,2,4}) do
  local c=N.colours[slot];assert(c and c[1]<=128 and c[2]<=128 and c[3]<=128,'native faction tint remains bounded')
 end
 local mode=C.values.map_homies
 for m=1,3 do C.values.map_homies=m
  local positions={}
  for i=0,11 do
   local x,y,z=Q.homie(i,12)
   assert(x-32*z>=0 and x+32*z<=1280 and y-32*z>=0 and y+32*z<=720,'all twelve followers fit on screen')
   for _,p in ipairs(positions) do assert(math.abs(x-p[1])>=32*(z+p[3]) or math.abs(y-p[2])>=32*(z+p[3]),'portrait cells do not overlap') end
   positions[#positions+1]={x,y,z}
  end
 end
 C.values.map_homies=mode;U.pose=prior_pose
 local keys={};for _,row in ipairs(C.rows_for(3)) do if row.key then keys[row.key]=true end end
 assert(keys.map_x and keys.map_ammo_x and keys.map_weapon_scale and keys.map_heat_glow and keys.map_homies and keys.map_wheel_scale,'each Map Hybrid group has bounded menu controls')

 local wheel=require('tribal_wheel')
 local wheel_ops=wheel.build({slots={[0]={icon=11,weapon_name='glock',alpha=1}},drugs={},circle='radial_circle',hover={[0]=1}})
 local gray,white=false,false
 for _,op in ipairs(wheel_ops) do
  if op.tag=='wheel_weapon' then assert(op.image and op.image:match('^srt_map_sheet_') and not op.bitmap,'map wheel uses the original grayscale texture');gray=true end
  if op.tag=='wheel_highlight' then assert(op.colour[1]==op.colour[2] and op.colour[2]==op.colour[3],'hover glow is white rather than blue');white=true end
 end
 assert(gray and white,'grayscale weapon and white hover both present')
 local check=ops({health=1,sprint=1})
 for _,op in ipairs(check) do if op.tag=='tribal' then assert(op.colour[1]==0 and op.colour[2]==0 and op.colour[3]==0,'tribal ink is black') end end
 local L=require('hud_layout');local oldpreview=UI.preview
 L.preview({key='map_wheel_x'},true);assert(UI.preview and #UI.preview>0,'wheel sliders show the bounded preview')
 L.preview({key='map_ammo_x'},true);assert(not UI.preview and L.map_reference and L.map_reference.key=='map_ammo_x','map sliders request a unified live reference instead of duplicate dummy ammo')
 L.preview(nil,true);assert(UI.preview==nil and not L.map_reference,'adjustment previews disappear off the control')
 UI.preview=oldpreview

 local f,g,flash,phase=B.respect_state({health=1,respect_fill=.12,level_age=.3})
 assert(f==1 and g>0 and flash==0 and phase=='glow','true level gain briefly fills and charges the respect track')
 local ff,gg,fl,pp=B.respect_state({health=1,respect_fill=.12,level_age=.52})
 assert(ff==1 and gg==1 and fl>.45 and fl<.55 and pp=='flash','one flash follows the glow before reset')
 local rf,_,_,rp=B.respect_state({health=1,respect_fill=.12,level_age=.72})
 assert(rf>.6 and rf<.9 and rp=='reset','track empties smoothly after the flash')
 local final,fg,fx=B.respect_state({health=1,respect_fill=.12,level_age=1.3})
 assert(final==.12 and fg==0 and fx==0,'new native progress resumes without repeated flashes')
 local dead,dg,df=B.respect_state({health=0,respect_fill=.12,level_age=.52})
 assert(dead==0 and dg==0 and df==0,'death cannot leave a respect flash behind')
 local normal=ops({health=1,sprint=1,respect_fill=.6})
 for _,op in ipairs(normal) do
  if op.tag=='respect_fill' then assert(op.colours[1][3]>op.colours[3][3] and op.colours[1][1]>op.colours[3][1],'respect is dark at the bottom and lighter at the top') end
  assert(op.tag~='respect_level_glow' and op.tag~='respect_level_flash','idle respect never loops the level-up effect')
 end
 colour_safe(ops({health=1,sprint=1,respect_fill=.12,level_age=.52}))

 local reset_ops=ops({health=1,sprint=1,respect_fill=.12,level_age=.75})
 local reset_fill
 for _,op in ipairs(reset_ops) do
  assert(op.tag~='respect_level_flash' and op.tag~='respect_highlight','no full-track flash box or white tip overlay')
  if op.tag=='respect_fill' then reset_fill=op;assert(op.h<B.layout.h and op.colours[1][1]>115 and op.colours[3][1]>115,'whiteout retreats with the actual fill') end
 end
 assert(reset_fill,'reset retains a visible white fill')
 local settle=ops({health=1,sprint=1,respect_fill=.12,level_age=1.0})
 for _,op in ipairs(settle) do if op.tag=='respect_fill' then
  assert(math.abs(op.h-B.layout.h*.12)<.00001,'settle preserves new progress')
  assert(op.colours[1][1]>40 and op.colours[1][1]<120,'white fades gently back into purple at the new amount')
 end end
 local enabled,state=B.enabled,B.state;B.enabled=function() return true end
 local sample={player=E.player};B.state=function() return sample end
 save(E.player+require('game').P.NOTORIETY+4*24,4)
 local police=E.ctx();police:set_r(3,E.player);police:set_f(1,.7)
 police.call_original=function() assert(B.notoriety_scope,'native police drawings are scoped out') end
 E.hooks[0x822EAA20](police)
 assert(not B.notoriety_scope and sample.notoriety[4].level==4 and math.abs(sample.notoriety[4].alpha-.7)<.001,'police heat captured independently without a meter')
 local failed_police=E.ctx();failed_police:set_r(3,E.player);failed_police.call_original=function() error('test police render') end
 assert(not pcall(E.hooks[0x822EAA20],failed_police) and not B.notoriety_scope,'police error restores drawing scope')
 save(0x8302367C,10);save(0x83023660,11);save(0x8370DD60,100)
 save(0x82FFB4EC,1,true);save(0x82FFB4E8,1,true);save(0x82FFB4F4,640);save(0x82FFB4F0,360)
 save(0x827AF100,88);save(0x827AF104,77)
 local metadata=0x82FF5EC8+10*20;save(metadata+12,128);save(metadata+16,128)
 B.radar(E.ctx(),function()
  assert(r(metadata+12)==260 and r(metadata+16)==158,'temporary rectangular scissor dimensions')
  local c=E.ctx();c:set_r(3,10);assert(B.bitmap(c),'circle mask hidden');c:set_r(3,11);assert(B.bitmap(c),'circle frame hidden');c:set_r(3,12);assert(not B.bitmap(c),'native blips remain')
  assert(B.scope,'only native radar has clip override')
 end)
 assert(sample.map_seen and not B.scope and r(metadata+12)==128 and r(0x827AF100)==88,'success restores all native state')
 local old_scale=C.values.map_scale
 for percent=70,125 do
  C.values.map_scale=percent;sample.map_seen=nil
  B.radar(E.ctx(),function()
   assert(r(metadata+12)==math.floor(260*percent/100+.5) and r(metadata+16)==math.floor(158*percent/100+.5),'all map slider sizes use integer native dimensions')
  end)
  assert(sample.map_seen and not B.failed and not B.scope and r(metadata+12)==128 and r(metadata+16)==128,'resizing including persisted 95 percent restores state and keeps HUD available')
 end
 C.values.map_scale=old_scale
 B.radar(E.ctx(),function() error('test radar failure') end)
 assert(B.failed and not B.scope and r(metadata+16)==128 and r(0x827AF104)==77,'error restores all native state')
 B.failed=false;H.failed=failed;C.values.design=2;local n=0;B.radar(E.ctx(),function() n=n+1;assert(not B.scope) end);assert(n==1,'other styles untouched')
 for _,v in ipairs(saved) do w(v[1],v[2]) end
 B.enabled,B.state=enabled,state;UI.bitmap_ready=ready;C.values.design,C.preview=design,preview
 print('Map Hybrid: original sprites, Compacta counts, simultaneous heat, progress, warnings, native blips and state restoration OK')
end

