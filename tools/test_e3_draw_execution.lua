return function(T)
 local UI,G,C,E,H,W,B,L=require('gameui'),require('game'),require('hud_settings'),require('e3_hud'),require('tribal_hud'),require('tribal_wheel'),require('map_hybrid'),require('hud_layout')
 local call,bitmap=G.call,UI.bitmap
 local old={design=C.values.design,preview=C.preview,last=H.last_design,h=H.failed,e=E.failed,w=W.failed,b=B.failed,gps=B.GPS.failed,l=L.failed}
 local memory={};local r,w=wml.read_u32,wml.write_u32
 local function put(a,n) if memory[a]==nil then memory[a]=r(a) end;w(a,n) end
 local id,vb,table,rec=350,0x91034000,0x91032000,0x91033000
 put(0x8370DD60,1000);put(0x82FF5EC8+id*20,0)
 put(0x82FF5EC8+id*20+4,0);put(0x82FF5EC8+id*20+8,0)
 put(0x82FF5EC8+id*20+12,512);put(0x82FF5EC8+id*20+16,512)
 put(0x82FFAEC8+4,1);put(0x832B61CC,10);put(0x832B6024,table)
 put(table+24,rec);put(rec+4,(512<<16)|512)
 UI.bitmap=function() return id end
 local draws=0;local packed
 G.call=function(ctx,addr,args)
  assert(addr~=0x8263C240,'E3 must never invoke the failed runtime font loader')
  if addr==0x82641418 then draws=draws+1;return vb end
  if addr==0x826414E8 then packed=r(vb+16) end
  return 0
 end
 local ctx=T.ctx()
 local queued=r(0x835E0B5C);put(0x835E0B5C,45000)
 local before=draws
 UI.draw(ctx,{{bitmap=id,x=0,y=0,w=20,h=20,tag='e3_radar_shadow'}})
 assert(draws==before,'busy frame omits optional shadow allocation')
 UI.draw(ctx,{{text='100',font='e3_white',size=.8,x=0,y=0,colour={255,255,255,255}}})
 assert(draws>before,'busy frame retains Compacta instead of switching fonts')
 w(0x835E0B5C,queued);draws=0

 UI.draw(ctx,{{bitmap=id,x=0,y=0,w=20,h=20,colour={128.5,-2,300,127.5}}})
 assert(draws==1 and packed==0x808100FF,'real quad path rounds and clamps fractional RGB and alpha before packing')
 UI.draw(ctx,{{bitmap=id,x=0,y=0,w=20,h=20,colour={128,128,128,255},colours={{1.4,2.6,3.2,4.8},{5.1,6.7,7.1,8.9},{9.1,10.7,11.1,12.9},{13.1,14.7,15.1,16.9}}}})
 assert(packed==0x05010303,'per-vertex gradients use the same safe integer conversion')
 C.values.design=4;C.preview=nil
 for i,angle in ipairs({0,.43,math.pi/2,math.pi,math.pi*1.73}) do
  local s={health=.73,respect_fill=.63,armed=true,weapon_icon=id,weapon_data={name='glock',capacity=30},ammo_text='3/90',e3_levels={[1]=3,[4]=5},e3_gang=1,e3_siren=true,time=i*.17,e3_angle=angle,alpha=.83}
  UI.draw(ctx,E.build(ctx,s,{ammo=function() return {text='3'} end}))
 end
 local wheel={slots={},drugs={},hover={[2]=.73},selected=2,time=.17}
 for i=0,7 do wheel.slots[i]={icon=id,alpha=.83} end
 for i=0,3 do wheel.drugs[i]={icon=id} end
 UI.draw(ctx,E.wheel(wheel));assert(draws>200,'full live E3 lists execute through the native vertex-writing path')
 H.last_design=4;H.failed=true;E.failed=true;W.failed=true;B.failed=true
 assert(not H.select_design() and H.failed,'same failed style stays safely latched')
 C.values.design=1;assert(H.select_design() and not H.failed and not E.failed and not W.failed and not B.failed,'selecting another HUD clears the shared failure without toggling HUD Styles')
 H.failed=true;C.preview=2;assert(H.select_design() and not H.failed,'entering another HUD preview also recovers')
 for _,row in ipairs(C.schema) do assert(row.key~='e3_mp_damage','removed multiplayer option is absent') end
 assert(not T.hooks[0x822DE550],'experimental multiplayer hit draw hook is not installed')
 for a,n in pairs(memory) do w(a,n) end
 G.call,UI.bitmap=call,bitmap
 C.values.design,C.preview=old.design,old.preview
 H.last_design,H.failed,E.failed,W.failed,B.failed,B.GPS.failed,L.failed=old.last,old.h,old.e,old.w,old.b,old.gps,old.l
 print('E3 live draw regression: fractional colors, gradients, coin, Compacta text, bars and wheel execute; style changes recover; multiplayer hook removed OK')
end
