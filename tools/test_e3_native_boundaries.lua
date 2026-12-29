return function(T)
 local G,C,E,H,L,UI=require('game'),require('hud_settings'),require('e3_hud'),require('tribal_hud'),require('hud_layout'),require('gameui')
 local menu=require('menu');local is_open=menu.is_open;local music_calls=0
 local music=T.ctx();music.call_original=function() music_calls=music_calls+1 end
 menu.is_open=function() return true end
 music:set_r(4,1);T.hooks[0x82217118](music);T.hooks[0x82217280](music)
 assert(music_calls==0,'menu navigation cannot manually skip music')
 music:set_r(4,0);T.hooks[0x82217118](music)
 assert(music_calls==1,'automatic song advancement still works with menu open')
 menu.is_open=function() return false end
 music:set_r(4,1);T.hooks[0x82217118](music);T.hooks[0x82217280](music)
 assert(music_calls==3,'native music controls work with menu closed')
 menu.is_open=is_open
 local cashctx=T.ctx();local ptr=0x91068000;cashctx:set_r(5,ptr);cashctx:set_f(2,.8)
 local amount='$53,964.29'
 for j=1,#amount do wml.write_u16(ptr+(j-1)*2,amount:byte(j)) end
 wml.write_u16(ptr+#amount*2,0)
 local draw,with_state=UI.draw,UI.with_state;local cashops
 UI.with_state=function(ctx,full,fn) fn() end;UI.draw=function(ctx,ops) cashops=ops end
 assert(E.cash(cashctx),'native decimal currency renders through Compacta')
 assert(cashops[1].text==amount and cashops[1].tag=='e3_cash_shadow','full decimal amount has shared shadow')
 assert(cashops[2].text=='$' and cashops[2].gloss and cashops[2].colour[2]>cashops[2].colour[1],'dollar sign is glossy green')
 for _,op in ipairs(cashops) do assert(#require('e3_font').build(op)>0,'every currency glyph is drawable') end
 UI.draw,UI.with_state=draw,with_state
 local old={design=C.values.design,preview=C.preview,death=C.values.death,call=G.call,player=G.player,draw=UI.draw,state=UI.with_state,enabled=E.enabled,failed=E.failed,radar=E.radar_scope,heat=E.notoriety_scope,money=L.money}
 C.values.design=4;C.preview=nil;E.failed=false;E.enabled=function() return true end
 local r,w,rf,wf=wml.read_u32,wml.write_u32,wml.read_f32,wml.write_f32
 local saved={};local function put(a,n) if saved[a]==nil then saved[a]=r(a) end;w(a,n) end
 -- Match WML's luaL_checkinteger boundary, rather than allowing fake registers to accept fractions.
 local c=T.ctx();local set=c.set_r;c.set_r=function(self,index,n) assert(math.tointeger(n),'fraction reached native integer register');set(self,index,n) end
 c:set_r(3,40);c:set_r(4,60);c:set_r(5,0x91060000);c:set_r(10,2);c:set_f(1,1);c:set_f(2,.7)
 local sx,sy=r(0x82FFB4EC),r(0x82FFB4E8);wf(0x82FFB4EC,1.5);wf(0x82FFB4E8,1.5)
 G.call=function(ctx,addr,args) if addr==0x8264EF48 then w(args[1],101) end;return 0 end
 L.money=true;local calls=0;c.call_original=function(self) calls=calls+1;assert(self:r(3)==1754 and self:r(4)==975,'cash position is rounded at fractional scale') end
 T.hooks[L.ADDR.money_text](c)
 assert(calls==1 and c:r(3)==40 and c:r(4)==60 and c:f(1)==1 and c:f(2)==.7,'cash native call executes once and restores its input registers')
 c.call_original=function() error('intentional cash failure') end
 local ok=pcall(T.hooks[L.ADDR.money_text],c);assert(not ok and c:r(3)==40 and c:r(4)==60 and c:f(1)==1,'cash error still restores native arguments')
 w(0x82FFB4EC,sx);w(0x82FFB4E8,sy)
 -- The larger projection size must NOT alter source UV bounds during the mask draw.
 local id=350;local at=0x82FF5EC8+id*20
 put(at+12,168);put(at+16,168)
 E.radar_scope={mask=id,width=144,height=144,size=168}
 local mask=T.ctx();mask:set_r(3,id);mask:set_f(1,1);calls=0
 mask.call_original=function(self) calls=calls+1;assert(r(at+12)==144 and r(at+16)==144 and math.abs(self:f(1)-168/144)<1e-6,'native mask uses original source UVs and render-only scaling') end
 assert(E.bitmap(mask) and calls==1 and r(at+12)==168 and r(at+16)==168 and mask:f(1)==1,'mask projection and arguments restore after the real draw')
 mask.call_original=function() error('intentional mask failure') end
 assert(E.bitmap(mask) and E.failed and r(at+12)==168 and mask:f(1)==1,'mask failure restores UV metadata and arguments')
 E.failed=false;E.radar_scope=nil
 -- Native heat smoothing/state must still run; only its picture/arc calls are hidden.
 UI.with_state=function(ctx,full,draw) draw() end;calls=0
 local heat=T.ctx();heat.call_original=function()
  calls=calls+1;assert(E.notoriety_scope,'native meter executes inside the artwork suppression scope')
  local pic=T.ctx();pic:set_r(3,1);pic.call_original=function() error('stock meter picture must be hidden') end;T.hooks[H.ADDR.bitmap](pic)
 end
 E.notoriety(heat);assert(calls==1 and not E.notoriety_scope,'native heat update executes exactly once and releases scope')
 heat.call_original=function() error('intentional heat failure') end
 E.notoriety(heat);assert(E.failed and not E.notoriety_scope,'heat scope restores after failure');E.failed=false
 -- Each pass owns a single E3 animation sample, even though native values are refreshed again at flush.
 local base_sample,sample,build,ready,henabled=H.sample,E.sample,E.build,E.ready,H.enabled
 local screen,cut,front=G.screen_up,G.in_cutscene,G.in_front_end
 G.player=function() return T.player end;G.screen_up=function() return false end;G.in_cutscene=function() return false end;G.in_front_end=function() return false end
 local healthword=r(T.player+G.P.HEALTH);wf(T.player+G.P.HEALTH,100)
 H.enabled=function() return true end;H.failed=false;C.values.death=false;E.ready=function() return true end
 local frames,samples,fullscreen=0,0,false
 H.sample=function(s) frames=frames+1;s.health=1;s.visibility=1;s.alpha=s.alpha or 1 end
 E.sample=function() samples=samples+1 end;E.build=function() return {} end
 UI.with_state=function(ctx,full,draw) local previous=fullscreen;fullscreen=full;local success,err=pcall(draw);fullscreen=previous;if not success then error(err) end end
 UI.draw=function() assert(fullscreen,'E3 HUD draw owns a full viewport state scope') end
 local pass=T.ctx();pass.call_original=function()
  local h=T.ctx();h:set_r(3,T.player);h:set_f(1,1);h.call_original=function() end;T.hooks[H.ADDR.health](h)
 end
 T.hooks[H.ADDR.pass](pass)
 assert(samples==1 and frames==2,'E3 animation model samples once, not twice during native HUD capture')
 w(T.player+G.P.HEALTH,healthword)
 H.sample,E.sample,E.build,E.ready,H.enabled=base_sample,sample,build,ready,henabled
 G.screen_up,G.in_cutscene,G.in_front_end=screen,cut,front
 for a,n in pairs(saved) do w(a,n) end
 C.values.design,C.preview,C.values.death=old.design,old.preview,old.death
 G.call,G.player,UI.draw,UI.with_state=old.call,old.player,old.draw,old.state
 E.enabled,E.failed,E.radar_scope,E.notoriety_scope,L.money=old.enabled,old.failed,old.radar,old.heat,old.money
 print('E3 native boundaries: strict cash registers, mask UV/render-size separation, preserved native heat updates, draw-state isolation and one animation sample per pass OK')
end
