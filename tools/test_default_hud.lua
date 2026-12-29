return function(E)
 local G,F,H,C,N,L,R,UI=require('game'),require('features'),require('tribal_hud'),require('hud_settings'),require('native_hud'),require('hud_layout'),require('hud_reactions'),require('gameui')
 local saved={};for k,v in pairs(C.values) do saved[k]=v end
 local old={front=G.in_front_end,cut=G.in_cutscene,screen=G.screen_up,ready=UI.ready,enabled=F.enabled,on=F.items.tribal_hud.v,health=wml.read_f32(E.player+G.P.HEALTH)}
 G.in_front_end=function() return false end;G.in_cutscene=function() return false end;G.screen_up=function() return false end;UI.ready=function() return true end
 C.values.design=2;C.values.motion=true;F.enabled=true;F.items.tribal_hud.v=true;H.failed=false
 local oldmax=wml.read_u32(E.player+G.P.HEALTH_MAX)
 wml.write_f32(E.player+G.P.HEALTH,1000);wml.write_u32(E.player+G.P.HEALTH_MAX,1000)
 local shared={};for _,a in ipairs({0x82FFB4E8,0x82FFB4EC,0x82FFB4F0,0x82FFB4F4}) do shared[a]=wml.read_u32(a) end
 wml.write_f32(0x82FFB4E8,1);wml.write_f32(0x82FFB4EC,1);wml.write_u32(0x82FFB4F0,360);wml.write_u32(0x82FFB4F4,640)
 local n=0
 N.scope(E.ctx(),{impact_x=7,impact_y=-4,camera_x=0,camera_y=0},function()
  assert(wml.read_u32(0x82FFB4F4)==647 and wml.read_u32(0x82FFB4F0)==356,'damage/shot/blast offsets move native cluster as one group');n=n+1
 end)
 assert(wml.read_u32(0x82FFB4F4)==640,'native draw transform restored')
 local ok=pcall(N.scope,E.ctx(),{impact_x=8},function() error('draw failed') end)
 assert(not ok and wml.read_u32(0x82FFB4F4)==640 and wml.read_f32(0x82FFB4E8)==1,'failure restores native camera state')
 C.values.motion=false;local x,y,k=N.transform({impact_x=20,camera_x=1});assert(x==0 and y==0 and k==1,'motion off keeps original placement');C.values.motion=true
 local bitmap,text,respect,arcs=0,0,0,0
 local pass=E.ctx();pass.call_original=function()
  for _,part in ipairs({'health','sprint','icons','weapon','respect'}) do
   local c=E.ctx();c.regs[3]=E.player;c.fregs[1]=1
   c.call_original=function()
    local d=E.ctx();d.regs[3]=350;d.call_original=function() bitmap=bitmap+1 end;E.hooks[H.ADDR.bitmap](d)
    d=E.ctx();d.regs[7]=99;d.call_original=function() assert(d:r(7)==99,'native font preserved');text=text+1 end;E.hooks[H.ADDR.text](d)
    d=E.ctx();d.call_original=function() respect=respect+1 end;E.hooks[H.ADDR.respect_text](d)
    d=E.ctx();d.call_original=function() arcs=arcs+1 end;E.hooks[H.ADDR.arc](d)
   end
   E.hooks[H.ADDR[part]](c)
  end
 end
 E.hooks[H.ADDR.pass](pass)
 assert(bitmap==5 and text==5 and respect==5 and arcs==5 and not H.failed,'native counts '..bitmap..'/'..text..'/'..respect..'/'..arcs..' failed '..tostring(H.failed))
 local dc,fill=0x5CD00000,wml.read_u32(0x827AF1DC)
 local fake_dc,fake_colour,fake_arc,fake_bitmap=E.fake[0x8263D818],E.fake[G.DRAW_COLOR],E.fake[H.ADDR.arc],E.fake[H.ADDR.bitmap]
 E.fake[0x8263D818]=function(c) c:set_r(3,dc) end
 for i=1,4 do wml.write_f32(dc+48+i*4,1) end
 local colours,glows={},0
 E.fake[G.DRAW_COLOR]=function(c) colours[#colours+1]={c:r(3),c:r(4),c:r(5),c:r(6)} end
 E.fake[H.ADDR.arc]=function(c) glows=glows+1;assert(c:r(3)==350 and c:f(4)>1,'glow reuses native fill sprite with expanding feather') end
 wml.write_u32(0x827AF1DC,350)
 local glow=E.ctx();glow.regs[3]=350;glow.fregs[1]=-3.14;glow.fregs[2]=0;glow.fregs[3]=.1;glow.fregs[4]=1
 N.glow(glow,'health',{health_warning=true,health=.1,low_health=.25,time=0,alpha=1})
 assert(glows==3 and colours[#colours][1]==255 and colours[#colours][4]==255,'three native glow passes restore original draw colour')
 local clock,real_clock=20,os.clock;os.clock=function() return clock end
 local skeletons=0;E.fake[H.ADDR.bitmap]=function() skeletons=skeletons+1 end
 N.owner=123;N.frame={{kind='bitmap',args={350,0,0},floats={1},stack={}}};N.last=nil
 N.finish(E.ctx(),{health=1,handle=123,alpha=1})
 N.finish(E.ctx(),{health=0,handle=123});clock=20.7;N.finish(E.ctx(),{health=0,handle=123})
 assert(skeletons==2,'death replays latched native background while callbacks are absent')
 clock=21.3;N.finish(E.ctx(),{health=0,handle=123});assert(skeletons==2,'death fade finishes without lingering weapon or text')
 os.clock=real_clock
 wml.write_u32(0x827AF1DC,fill)
 E.fake[0x8263D818],E.fake[G.DRAW_COLOR],E.fake[H.ADDR.arc],E.fake[H.ADDR.bitmap]=fake_dc,fake_colour,fake_arc,fake_bitmap
 C.values.homies_layout=3;C.values.homies_placement=1;local left,top=L.homie_anchor(0,3)
 C.values.homies_placement=2;local right,bottom=L.homie_anchor(0,3)
 assert(left<1080 and right>left and bottom>top+400,'left-of-HUD and bottom-right placements')
 for placement=1,2 do C.values.homies_placement=placement
  for mode=1,3 do C.values.homies_layout=mode
   for i=0,11 do local a,b,z=L.homie_anchor(i,12);assert(a-z*32>=800 and a+z*32<=1260 and b-z*32>=25 and b+z*32<=695,'twelve homies stay on-screen') end
  end
 end
 for a,v in pairs(shared) do wml.write_u32(a,v) end
 wml.write_f32(E.player+G.P.HEALTH,old.health)
 wml.write_u32(E.player+G.P.HEALTH_MAX,oldmax)
 G.in_front_end,G.in_cutscene,G.screen_up,UI.ready=old.front,old.cut,old.screen,old.ready
 F.enabled,F.items.tribal_hud.v=old.enabled,old.on;C.values=saved;H.motion=nil;H.failed=false;N.last=nil;N.frame=nil;R.reset()
 print('Default+ HUD: native art/fonts/symbol preserved, shared motion, failure restoration and both homie placements OK')
end
