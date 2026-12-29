return function(T)
 local E,C,G,UI,H,L=require('e3_hud'),require('hud_settings'),require('game'),require('gameui'),require('tribal_hud'),require('hud_layout')
 local saved={};for k,v in pairs(C.values) do saved[k]=v end
 local preview,ready,bitmap,draw,call=C.preview,UI.bitmap_ready,UI.bitmap,UI.draw,G.call
 local eon,pose,heat,failed=E.enabled,E.pose,E.heat,E.failed
 C.values.design=4;C.preview=nil;C.values.motion=true;E.pose=nil;E.heat=nil;E.failed=false
 UI.bitmap_ready=function(id) return id~=nil end;UI.bitmap=function() return 350 end
 -- E3 must activate without loading an unused native VF3 font at runtime.
 local ui_ready=UI.ready;local FNT=require('e3_font');local font_ready=FNT.ready
 UI.ready=function() return true end
 assert(E.ready(T.ctx()) and E.wait_reason=='renderer ready','E3 activates with atlas glyphs and resident HUD assets')
 FNT.ready=function() return false end
 assert(not E.ready(T.ctx()) and E.wait_reason:find('glyph data',1,true),'missing font glyph data identifies its blocker')
 FNT.ready=font_ready
 UI.bitmap=function(_,name) if name=='srt_e3_sheet_01' then return nil end;return 350 end
 assert(not E.ready(T.ctx()) and E.wait_reason:find('srt_e3_sheet_01',1,true),'missing atlas is identified precisely')
 UI.ready=ui_ready;UI.bitmap=function() return 350 end;E.wait_reason=nil
 for _,str in ipairs({'100','30','0','R'}) do
  local glyphops=FNT.build({text=str,font='e3_white',x=100,y=100,size=1,align='center',colour={255,0,0,255}})
  assert(#glyphops>0 and UI.width(nil,'e3_white',str)==FNT.width(str),'Compacta Bold text has atlas geometry and matching width')
  for _,op in ipairs(glyphops) do assert(not op.text and op.image and op.part and op.colour[1]==128 and op.colour[2]==0,'font uses resident HUD sprites and preserves ammo tint') end
 end
 local function state(name) return {player=T.player,handle=99,health=.73,respect_fill=.6,armed=name~='fist',weapon_data={name=name,capacity=30},weapon_icon=350,ammo_text='12/90',alpha=1} end
 local full,low,empty=E.ammo_colour(.25),E.ammo_colour(.125),E.ammo_colour(0)
 assert(full[1]==255 and full[2]==255 and full[3]==255,'clip stays white above low-ammo threshold')
 assert(low[1]==255 and low[2]>0 and low[2]<255 and low[3]==low[2],'low clip smoothly blends toward red')
 assert(empty[1]==255 and empty[2]==0 and empty[3]==0,'empty clip reaches full red')
 local s=state('glock');assert(E.spin(s,1)==0,'initial weapon does not spin')
 s=state('ak47');assert(E.spin(s,1.1)==0,'switch begins at rest');local angle=E.spin(s,1.2);assert(angle>0 and angle<2*math.pi,'committed weapon change spins chrome ring')
 s.weapon_icon=351;assert(E.spin(s,1.25)>angle,'renderer icon changes do not restart ring')
 assert(E.spin(s,2)==0,'ring settles after configured duration')
 C.values.motion=false;s=state('glock');assert(E.spin(s,2.1)==0,'motion off stops all ring movement');C.values.motion=true
 local badge={{x=80,y=20,w=40,h=40,colour={128,128,128,255},tag='badge'}}
 E.coin(badge,1,100,math.pi/2)
 local edges=0;local minx,maxx=math.huge,-math.huge
 for _,op in ipairs(badge) do
  if op.tag=='e3_weapon_edge' then edges=edges+1 end
  assert(op.points,'coin geometry is projected into quads')
  for _,p in ipairs(op.points) do minx=math.min(minx,p[1]);maxx=math.max(maxx,p[1]);assert(p[1]==p[1] and p[2]==p[2],'projection stays finite at edge on') end
 end
 assert(edges>0 and maxx-minx>3 and maxx-minx<8,'edge-on coin retains visible physical thickness')
 s=state('glock');E.sample(s,3,{[0]=0,[1]=0,[2]=0,[3]=0,[4]=0})
 local function tag(ops,want) local out={} for _,op in ipairs(ops) do if op.tag==want then out[#out+1]=op end end return out end
 local ops=E.build(T.ctx(),s,H)
 assert(#tag(ops,'e3_respect_rail')>0 and #tag(ops,'e3_gang_rail')==0 and #tag(ops,'e3_police_rail')==0,'only Respect persists without notoriety')
 assert(tag(ops,'e3_health')[1].text=='73','health uses actual normalized value')
 assert(tag(ops,'e3_ammo')[1].text=='12','native clip text preserved; reserve is not merged or invented')
 local weapon=tag(ops,'e3_weapon')[1];local gx,gy,gk=E.geometry()
 assert(math.abs(weapon.x+weapon.w/2-(gx+52*gk))<.001,'weapon sits left of the spinning circle')
 assert(math.abs(tag(ops,'e3_ammo')[1].x-(gx+63*gk))<.001,'ammo retains original badge-centered position')
 for gang=0,3 do
  local levels={[0]=0,[1]=0,[2]=0,[3]=0,[4]=2};levels[gang]=3
  E.sample(s,4+gang,levels);ops=E.build(T.ctx(),s,H)
  local respect,gangop,police=tag(ops,'e3_respect_fill')[1],tag(ops,'e3_gang_fill')[1],tag(ops,'e3_police_fill')[1]
  assert(s.e3_gang==gang and respect.x<gangop.x and gangop.x<police.x,'Respect, any active gang, police in fixed order')
  assert(#tag(ops,'e3_gang_notch')==3 and s.e3_levels[gang]==3 and s.e3_visual[gang]>0 and s.e3_visual[gang]<=3,'three visual notches preserve native heat level three')
 end
 E.sample(s,9,{[0]=0,[1]=0,[2]=0,[3]=0,[4]=0});ops=E.build(T.ctx(),s,H)
 assert(#tag(ops,'e3_gang_fill')>0 and s.e3_flash[4]>0,'abrupt clear flashes before draining')
 local fading=false
 for i=1,150 do
  E.sample(s,9+i/30,{[0]=0,[1]=0,[2]=0,[3]=0,[4]=0})
  if s.e3_visual[4]==0 and s.e3_visibility[4]>0 and s.e3_visibility[4]<1 then
   local fadeops=E.build(T.ctx(),s,H);assert(#tag(fadeops,'e3_police_rail')>0,'empty chrome casing remains during fade');fading=true
  end
 end
 assert(fading,'empty notoriety softly fades before disappearing')
 ops=E.build(T.ctx(),s,H);assert(#tag(ops,'e3_gang_fill')==0 and #tag(ops,'e3_police_fill')==0,'empty bars hide after smooth decay')
 -- Respect rollover and mission spending use native whole-level changes.
 E.heat=nil;s=state('glock');s.respect_text='2';s.respect_fill=.9
 local zero={[0]=0,[1]=0,[2]=0,[3]=0,[4]=0}
 E.sample(s,20,zero);s.respect_text='3';s.respect_fill=.15;E.sample(s,20.1,zero)
 E.sample(s,20.45,zero);assert(s.e3_respect_fill==1 and s.e3_respect_flash>0,'level up completes the purple gauge and flashes before rollover')
 E.sample(s,21,zero);assert(s.e3_respect_fill>0 and s.e3_respect_fill<.15,'rollover eases into remaining progress')
 s.respect_text='2';E.sample(s,22,zero);assert(s.e3_respect_flash>0,'mission spending flashes the gauge')
 E.sample(s,22.5,zero);assert(s.e3_respect_fill>0 and s.e3_respect_fill<1,'mission spending drains smoothly')
 ops=E.build(T.ctx(),s,H);local label=tag(ops,'e3_respect_label')[1]
 local gx,gy,gk=E.geometry();assert(label.align=='center' and math.abs(label.x-(gx+127*gk))<.001,'Respect R is centered beneath the gauge interior')
 assert(math.abs(label.y-(gy+123.5*gk))<.001,'Respect R shares the notoriety symbol row')
 local a=E.spin(state('ak47'),10);local w={slots={},drugs={},hover={[2]=1},time=10}
 for i=0,7 do w.slots[i]={icon=350+i,alpha=1} end
 for i=0,3 do w.drugs[i]={icon=400+i} end
 E.hover_pose=nil
 local phase=E.ping({time=30,selected=2});assert(phase==0,'hover ping starts bright at selection entry')
 phase=E.ping({time=30.8,selected=2});assert(phase>.7 and (1-phase)^1.8<.12,'ping fades toward faint as it travels outward')
 phase=E.ping({time=30.85,selected=3});assert(phase==0,'new selection restarts its own bright ping')
 phase=E.ping({time=31.96,selected=3});assert(phase<.02,'held selection repeats the outward ping')
 local wheel=E.wheel(w)
 assert(#wheel<180,'wheel glow stays within compact draw budget')
 assert(#tag(wheel,'e3_wheel_weapon')==8 and #tag(wheel,'e3_drug_icon')==4,'stock icons and all consumable slots are present')
 assert(#tag(wheel,'e3_wheel_highlight')>0 and #tag(wheel,'e3_wheel_pulse')>0,'selected slot has separate glow and pulse layers')
 local m=tag(wheel,'e3_wheel_weapon')[1];assert(m.bitmap==350 and not m.image,'stock icon ID, no replacement weapon artwork')
 local expectedw=wml.read_u32(0x82FF5EC8+350*20+12);local expectedh=wml.read_u32(0x82FF5EC8+350*20+16)
 local aspect=expectedw>0 and expectedh>0 and expectedh/expectedw or 64/84
 assert(math.abs(m.h/m.w-aspect)<.0001,'stock weapon aspect ratio retained')
 for _,scale in ipairs({75,120}) do for _,xx in ipairs({860,1060}) do for _,yy in ipairs({220,480}) do
  C.values.e3_wheel_scale=scale;C.values.e3_wheel_x=xx;C.values.e3_wheel_y=yy
  for _,op in ipairs(E.wheel(w)) do assert(op.x>=0 and op.y>=0 and op.x+op.w<=1280 and op.y+op.h<=720,'wheel controls keep complete art on-screen') end
 end end end
 for i=0,11 do local x,y,k=E.homie(i,12);assert(x>0 and x<1060 and y>0 and y<720 and k>0,'all native follower portraits fit beside badge') end
 L.preview({key='e3_wheel_scale'},true);assert(UI.preview and #UI.preview>0,'wheel controls show chrome preview')
 L.preview({key='e3_x'},true);assert(UI.preview==nil,'upper HUD sliders do not duplicate live counters')
 -- Native radar anchors and dimensions must be restored on success and error.
 local mask=350;local addresses={0x8302367C,0x827AF100,0x827AF104,0x82FF5EC8+mask*20+12,0x82FF5EC8+mask*20+16,0x82FFB4EC,0x82FFB4E8}
 local old={};for _,addr in ipairs(addresses) do old[addr]=wml.read_u32(addr) end
 wml.write_u32(addresses[1],mask);wml.write_f32(0x82FFB4EC,1);wml.write_f32(0x82FFB4E8,1)
 local before={};for _,addr in ipairs(addresses) do before[addr]=wml.read_u32(addr) end
 E.enabled=function() return true end;G.call=function() return 0 end;UI.draw=function() end
 local ctx=T.ctx();ctx:set_f(1,1);local n=0
 E.radar(ctx,function() n=n+1;assert(E.radar_scope and wml.read_u32(addresses[4])==168,'native projection sees circular requested size') end)
 assert(n==1 and not E.radar_scope,'radar scope released')
 for _,addr in ipairs(addresses) do assert(wml.read_u32(addr)==before[addr],'successful radar restores native memory') end
 E.radar(ctx,function() error('intentional radar failure') end)
 assert(E.failed and not E.radar_scope,'radar failure fails closed')
 for _,addr in ipairs(addresses) do assert(wml.read_u32(addr)==before[addr],'failed radar restores native memory') end
 for addr,v in pairs(old) do wml.write_u32(addr,v) end
 for k,v in pairs(saved) do C.values[k]=v end
 C.preview,UI.bitmap_ready,UI.bitmap,UI.draw,G.call=preview,ready,bitmap,draw,call
 E.enabled,E.pose,E.heat,E.failed=eon,pose,heat,failed;UI.preview=nil
 print('E3 2005: native weapon icons and all consumables, committed ring spin, fixed Respect/gang/police slots, heat decay, homies, preview bounds and radar error restoration OK')
end
