return function(E)
 local B,U,C,L,H=require('map_hybrid'),require('map_upper'),require('hud_settings'),require('hud_layout'),require('tribal_hud')
 local old_design,old_preview=C.values.design,C.preview;C.values.design=3;C.preview=nil
 local old_state=B.state;local old_money=L.money;local old_balance=U.balance
 local s={player=E.player,handle=1,health=1};B.state=function() return s end;L.money=true
 local cash=E.ctx();cash:set_r(3,57448);cash:set_f(1,.72);local native=0;cash.call_original=function() native=native+1 end
 E.hooks[0x822DE010](cash)
 assert(native==0 and s.cash_amount==57448 and math.abs(s.cash_alpha-.72)<.001,'real native money amount and fade captured before string formatting')
 assert(U.currency(57448)=='$574.48' and U.currency(940475)=='$9,404.75' and U.currency(0)=='$0.00','currency in cents, as the game shows it')
 local balance=wml.read_u32(E.player+3688);wml.write_u32(E.player+3688,100);U.balance=nil
 local amount,a=U.cash_state({player=E.player,handle=1},0);assert(amount==100 and a==0,'no fake pickup on first sample')
 wml.write_u32(E.player+3688,135);amount,a=U.cash_state({player=E.player,handle=1},.1);assert(amount==135 and a==1,'live pickup wakes cash even if native amount pass is omitted')
 amount,a=U.cash_state({player=E.player,handle=1},3.5);assert(a==0,'cash naturally fades after the real balance change')
 wml.write_u32(E.player+3688,balance);U.balance=old_balance
 L.money=false;E.hooks[0x822DE010](cash);assert(native==1,'unrelated native cash formatter untouched')
 local real=require('map_weapon_bounds')
 for _,name in ipairs({'glock','shotgun','ak47','rpg'}) do
  assert(real[name] and real[name][3]>real[name][1] and real[name][4]>real[name][2],'side-profile firearm visible bounds are available for alignment')
 end
 local oldscope,oldheat=B.scope,B.notoriety_scope
 B.scope={};local arc=E.ctx();arc.call_original=function() native=native+1 end
 local before=native;E.hooks[H.ADDR.arc](arc);E.hooks[H.ADDR.respect_arc](arc)
 assert(native==before,'both native radar arc families suppressed within rectangular map')
 B.scope=nil;B.notoriety_scope=true;E.hooks[H.ADDR.respect_arc](arc);assert(native==before,'police respect-arc renderer suppressed in notoriety scope')
 B.notoriety_scope=nil;E.hooks[H.ADDR.arc](arc);assert(native==before+1,'arcs outside custom radar remain native')
 B.scope,B.notoriety_scope=oldscope,oldheat;B.state=old_state;L.money=old_money;C.values.design,C.preview=old_design,old_preview
 print('HUD corrections: native live cash, pickup fallback, fade, currency and police/gang arc suppression OK')
end
