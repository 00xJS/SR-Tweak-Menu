-- What of the HUD stays while somebody talks to the player. Runs inside test_menu's harness.
return function(E)
 local G,UI,H,B,C,F=require('game'),require('gameui'),require('tribal_hud'),require('map_hybrid'),require('hud_settings'),require('features')
 local r8,w8,w32,wf=wml.read_u8,wml.write_u8,wml.write_u32,wml.write_f32
 local ON,RADAR_ON,FADE,RADAR=0x827AEDF2,0x82FFB592,0x822E3C10,0x822ECDB0
 local old={front=G.in_front_end,cut=G.in_cutscene,screen=G.screen_up,ready=H.ready,on=F.items.tribal_hud.v,enabled=F.enabled,design=C.values.design,
  preview=C.preview,view=C.values.g6_view,overlay=UI.draw_overlay,draw=UI.draw,state=UI.with_state,radar=B.radar,build=B.build,sample=H.sample,
  switch=r8(ON),radarOn=r8(RADAR_ON),health=wml.read_f32(E.player+G.P.HEALTH),fade=E.fake[FADE],native=E.fake[RADAR],clock=os.clock,log=wml.log,failed=H.failed}
 G.in_front_end=function() return false end;G.in_cutscene=function() return false end;G.screen_up=function() return false end
 H.ready=function() return true end;H.sample=function() end;H.failed=false;C.preview=nil;F.enabled=true
 UI.with_state=function(_,_,f) f() end
 local overlays,drawn,radars,direct,alpha=0,nil,0,nil,.75
 UI.draw_overlay=function() overlays=overlays+1 end
 UI.draw=function(_,ops) drawn=ops end
 E.fake[FADE]=function(c) c:set_f(1,alpha) end
 E.fake[RADAR]=function(c) radars=radars+1;direct=B.direct;assert(c:r(3)==E.player and c:f(1)==alpha,'the game\'s own player and fade') end
 wf(E.player+G.P.HEALTH,1000);w8(ON,1);w8(RADAR_ON,1)
 local flag,passes
 local function frame(mode,fail)
  drawn,radars,direct,flag,passes=nil,0,nil,nil,0
  UI.hush(mode)
  local c=E.ctx();c.call_original=function() passes=passes+1;flag=r8(ON);if fail then error('native') end end
  local ok=pcall(E.hooks[H.ADDR.pass],c)
  assert(ok==not fail and passes==1 and r8(ON)==1 and not B.direct,'the switch is back after every frame')
 end
 F.items.tribal_hud.v=false
 frame(nil);assert(flag==1,'nobody talks: the HUD is the game\'s business')
 frame('all');assert(flag==0 and radars==0 and not drawn,'face to face: nothing of it')
 frame('all',true)
 frame('map');assert(flag==0 and radars==1,'a call on foot: the map, once')
 alpha=0;frame('map');assert(radars==0,'a HUD that is faded out has no map either');alpha=.75
 w8(RADAR_ON,0);frame('map');assert(radars==0,'nor does a mission that took the map away');w8(RADAR_ON,1)
 -- A cutscene or Hide HUD has the switch off already. It stays off.
 w8(ON,0);UI.hush('map');radars=0
 do local c=E.ctx();c.call_original=function() end;E.hooks[H.ADDR.pass](c) end
 assert(r8(ON)==0 and radars==0);w8(ON,1)
 -- The designs that move the map: moved once, only the map's own frame round it.
 F.items.tribal_hud.v=true
 local moved=0
 B.radar=function(ctx,draw) moved=moved+1;draw();B.state().map_seen=true end
 for _,design in ipairs({3,5}) do
  C.values.design=design;C.values.g6_view=1;moved=0
  B.build=function() local out={};for _,t in ipairs({'frame','tribal','g6_unit_body','g6_logo','health_fill','sprint_empty','meter_divider','respect_fill','g6_heat_plate','g6_bars_wash','compass_back'}) do out[#out+1]={tag=t} end return out end
  frame('map')
  assert(moved==1 and radars==1 and direct==true and flag==0,'design '..design)
  local got={};for _,op in ipairs(drawn) do got[#got+1]=op.tag end
  assert(table.concat(got,' ')=='frame tribal g6_unit_body g6_logo',table.concat(got,' '))
 end
 C.values.g6_view=2;frame('map');assert(drawn[#drawn].tag=='compass_back','the compass is that view\'s map');C.values.g6_view=1
 -- The hook on the radar lets the direct call through and moves the map for the game's own.
 do
  local through=0
  local c=E.ctx();c.call_original=function() through=through+1 end
  B.direct=true;moved=0;E.hooks[RADAR](c);B.direct=nil;assert(through==1 and moved==0)
 end
 B.build=old.build
 C.values.design=3
 local real=H.map_only(B.build(nil,{health=.5,sprint=.5,respect_fill=.5,alpha=1,respect_text='12',health_glow=0,sprint_glow=0},H))
 local sides,ink=0,0
 for _,op in ipairs(real) do if op.tag=='frame' then sides=sides+1 elseif op.tag=='tribal' then ink=ink+1 else error(op.tag) end end
 assert(sides==4 and ink>0,'the real map frame: four sides and the tribal')
 -- Whoever hid it stops talking to us: the HUD comes back by itself.
 local now=50;os.clock=function() return now end
 UI.hush('all');now=50.9;assert(UI.hushed()=='all');now=51.1;assert(UI.hushed()==nil and UI.hushed()==nil)
 os.clock=old.clock
 -- A map that cannot be drawn alone leaves the whole HUD up from then on.
 local said;wml.log=function(t) said=t end
 B.radar=function() error('radar') end
 frame('map');assert(said and said:find('Map during a call',1,true) and flag==0)
 frame('map');assert(flag==1 and H.map_failed)
 frame('all');assert(flag==0,'face to face still works')
 H.map_failed=nil;UI.hush(nil)
 wml.log=old.log;G.in_front_end,G.in_cutscene,G.screen_up,H.ready,H.sample,H.failed=old.front,old.cut,old.screen,old.ready,old.sample,old.failed
 UI.draw_overlay,UI.draw,UI.with_state,B.radar,B.build=old.overlay,old.draw,old.state,old.radar,old.build
 F.items.tribal_hud.v,F.enabled,C.values.design,C.preview,C.values.g6_view=old.on,old.enabled,old.design,old.preview,old.view
 E.fake[FADE],E.fake[RADAR]=old.fade,old.native
 w8(ON,old.switch);w8(RADAR_ON,old.radarOn);wf(E.player+G.P.HEALTH,old.health)
 -- Who hides what.
 local Q=require('inner_quiet').new()
 local function t(o) o.at=o.at or {0,0,0};o.health=o.health or 100;return Q:want(o) end
 assert(t({})==nil and t({line=true})==nil)
 assert(t({page=true})=='all' and t({line=true})=='all' and t({line=true,at={3,0,0}})=='all','until they are done')
 assert(t({line=true,at={5,0,0}})==nil and t({line=true})==nil,'walked off')
 assert(t({page=true})=='all' and t({line=true,health=90})==nil,'hurt')
 assert(t({call=true})=='map')
 for _,k in ipairs({'mission','outing','car'}) do assert(t({page=true,[k]=true})==nil and t({call=true,[k]=true})==nil,k) end
 print('talk and call HUD OK')
end
