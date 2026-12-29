return function(E)
 local G,B,U,L,C,H,K=require('game'),require('map_hybrid'),require('map_upper'),require('hud_layout'),require('hud_settings'),require('tribal_hud'),require('map_markers')
 local design,preview=C.values.design,C.preview;C.values.design=3;C.preview=nil
 local pose,balance=U.pose,U.balance;U.pose=nil
 assert(U.resolve({weapon_name='glock',weapon_data={name='beretta'}})=='beretta','equipped Vice 9 overrides stale/dummy NR4')
 local s={player=E.player,handle=1,health=1,armed=true,weapon_alpha=0}
 local alpha,weapon=U.visibility(s,'beretta',0);assert(alpha>0 and weapon=='beretta','drawn firearm remains visible when native icon timer fades')
 s.freecam=true;s.attacking=true;alpha,weapon=U.visibility(s,'beretta',.1);assert(alpha==0 and weapon=='beretta','freecam input cannot turn firearm into a visible fist')
 s.freecam=false;s.attacking=false;alpha,weapon=U.visibility(s,'beretta',.2);assert(alpha>0 and weapon=='beretta','exiting freecam restores equipped weapon')
 s.armed=false;alpha,weapon=U.visibility(s,'fist',.3);assert(alpha>0 and weapon=='fist','switch to unarmed reveals briefly')
 for i=1,50 do alpha=U.visibility(s,'fist',.3+i*.1) end
 assert(alpha==0,'standing unarmed fades completely after the equip reveal')
 s.attacking=true;alpha=U.visibility(s,'fist',5.5);assert(alpha>0,'hand-to-hand combat reveals fist again')
 U.pose,U.balance=pose,balance
 local prior=L.map_reference;L.map_reference={key='map_respect_glow',age=.75}
 local ref={player=E.player,health=1,respect_fill=.4};B.reference(ref)
 assert(ref.reference and ref.block_visibility==1 and ref.level_age==.75,'respect control plays the actual full animation phase')
 L.map_reference={key='map_heat_glow',age=.4};B.reference(ref)
 assert(ref.notoriety[ref.notoriety_order[1]].level==5,'notoriety reference reserves space in the same full layout')
 L.map_reference=prior
 local page=C.rows_for(3);local reactions
 for _,row in ipairs(page) do if row.id=='map_impact_reactions' then reactions=row.open().rows end end
 local have={};for _,row in ipairs(reactions or {}) do have[row.key]=true end
 assert(have.car_intensity and have.fall_intensity and have.bail_intensity and have.knockdown_intensity and have.blast_intensity,'map has dedicated environmental impact controls')
 assert(not have.heavy44_intensity and not have.pump_intensity and not have.rpg_intensity and not have.grenade_intensity,'map omits every firing and throw reaction')
 for _,row in ipairs(C.rows_for(1)) do if row.key=='pump_intensity' then have.other_pump=true end end
 assert(have.other_pump,'other HUD weapon controls remain available')
 local R=require('hud_reactions');local enabled=R.enabled;R.enabled=function() return true end
 local health=wml.read_f32(E.player+G.P.HEALTH);wml.write_f32(E.player+G.P.HEALTH,100)
 local motion,impacts=C.values.motion,C.values.impacts;C.values.motion=true;C.values.impacts=true
 assert(not R.emit('pump',0) and not R.emit('grenade',0),'map suppresses live firing and throwing too')
 assert(R.emit('blast',0,{captured=true,gain=1,distance=5,side=1}),'nearby explosions remain enabled')
 R.reset();R.enabled=enabled;C.values.motion,C.values.impacts=motion,impacts;wml.write_f32(E.player+G.P.HEALTH,health)
 local edge={left=44,top=480,right=304,bottom=638,k=1}
 local ex,ey=K.edge(edge,174,520,12,true);assert(ex==174 and ey==492,'north reaches top rectangular inset')
 ex,ey=K.edge(edge,500,559,12,false);assert(ex==292 and ey==559,'distant mission ray reaches right rectangle border')
 ex,ey=K.edge(edge,190,570,12,false);assert(ex==190 and ey==570,'near mission coordinates remain unchanged')
 local Q=require('map_geometry');local seen={}
 for mode=1,3 do
  local old=C.values.map_homies;C.values.map_homies=mode;seen={}
  for i=0,11 do local x,y,z=Q.homie(i,12);local key=('%f:%f'):format(x,y);assert(not seen[key] and x>0 and x<1280 and y>0 and y<720 and z>0,'all twelve portraits have distinct on-screen positions');seen[key]=true end
  C.values.map_homies=old
 end
 local rect={left=44,top=480,right=304,bottom=638,k=1}
 local oldscope=B.scope;B.scope={rect=rect}
 local ids,count,call=K.ids,K.count,G.call
 K.count=wml.read_u32(0x8370DD60);K.ids={[200]='map_store_gun'}
 local draws=0;G.call=function() return 0 end
 local native=E.ctx();native:set_r(3,200);native:set_f(1,120);native:set_f(2,530);native:set_f(3,24);native:set_f(4,24)
 native.call_original=function()
  draws=draws+1;assert(native:f(1)==120 and native:f(2)==530 and native:f(3)==24 and native:f(4)==24,'native marker position and size remain byte-for-byte unchanged')
 end
 assert(K.draw(native) and draws==1,'nearby shop follows native draw')
 native:set_f(1,900);native:set_f(2,900);assert(K.draw(native) and draws==1,'distant shop is never moved onto the map border')
 local output,raw,alpha=0x91011000,0x91011100,0x91011200
 local radial=E.ctx();radial:set_r(3,output);radial:set_r(6,raw)
 wml.write_f32(alpha,.35)
 radial.call_original=function() wml.write_f32(output,220);wml.write_f32(output+4,559);radial:set_r(3,0) end
 K.radial(radial);assert(wml.read_f32(output)==220,'unclamped nearby markers are untouched')
 radial:set_r(3,output);wml.write_f32(raw,500);wml.write_f32(raw+4,559)
 radial.call_original=function() radial:set_r(3,1) end
 K.radial(radial);assert(wml.read_f32(output)==292 and wml.read_f32(output+4)==559 and radial:r(3)==1 and math.abs(wml.read_f32(alpha)-.35)<.001,'only native offscreen output is fitted, retaining native flag and alpha')
 B.scope=nil;assert(not K.draw(native),'other map styles remain native')
 B.scope=oldscope;K.ids,K.count,G.call=ids,count,call
 assert(K.visible(rect,100,510,24,24) and not K.visible(rect,900,900,24,24),'nearby visible markers remain; distant markers are not dragged into view')
 local UI=require('gameui');local frame,previewops,backdrop=UI.frame,UI.preview,UI.backdrop
 UI.frame=nil;UI.preview=nil;UI.backdrop=nil
 local origcall=G.call;local dc=0x91010000;local clips={}
 local values={1280,720,30,300,40,700};local offsets={0,4,80,92,88,84}
 for i,offset in ipairs(offsets) do wml.write_u32(dc+offset,values[i]) end
 G.call=function(_,addr,args)
  if addr==0x8263D818 then return dc end
  if addr==0x8263E210 then clips[#clips+1]=args end
  return 0
 end
 UI.draw_menu(E.ctx());assert(#clips==2 and clips[1][3]==1280 and clips[1][4]==720 and clips[2][1]==30 and clips[2][4]==300,'wheel editor gets a full viewport and restores prior scissor')
 G.call=origcall;UI.frame,UI.preview,UI.backdrop=frame,previewops,backdrop
 -- Extra passes must not write to the tail, including partial final batches.
 local HH=require('homies');local player=E.player;local saved={};local oldactive=L.active;local oldcount=L.count
 for n=2096,2340,4 do saved[n]=wml.read_u32(player+n) end
 local mode=wml.read_u32(player+4012);wml.write_u32(player+4012,1)
 for _,count in ipairs({10,12}) do
  wml.write_u32(player+2096,count)
  for i=0,count-1 do wml.write_u32(player+2100+i*20,100+i) end
  local calls,handles=0,{};local ctx=E.ctx();ctx:set_r(3,player);ctx:set_f(1,1)
  ctx.call_original=function()
   calls=calls+1
   for i=0,math.min(3,wml.read_u32(player+2096))-1 do handles[#handles+1]=wml.read_u32(player+2100+i*20) end
  end
  HH.draw_heads(ctx)
  assert(calls==4 and #handles==count,'four passes draw every declared follower, including the last partial batch')
  for i=1,count do assert(handles[i]==99+i and wml.read_u32(player+2100+(i-1)*20)==99+i,'portrait order and original list restored') end
 end
 for n,v in pairs(saved) do wml.write_u32(player+n,v) end
 wml.write_u32(player+4012,mode);L.active,L.count=oldactive,oldcount
 C.values.design,C.preview=design,preview
 print('Map polish: current weapon reference, unarmed/freecam visibility, respect playback, full reactions and rectangular marker clipping OK')
end
