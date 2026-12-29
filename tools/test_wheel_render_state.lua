return function(E)
 local G,UI,W,H,C=require('game'),require('gameui'),require('tribal_wheel'),require('tribal_hud'),require('hud_settings')
 local r,w,f=wml.read_u32,wml.write_u32,wml.write_f32
 local call,draw,ready,bitmap,bitmap_ready,enabled,map_ready=G.call,UI.draw,UI.ready,UI.bitmap,UI.bitmap_ready,W.enabled,W.map_ready
 local frame,preview,backdrop=UI.frame,UI.preview,UI.backdrop
 local design,cp=C.values.design,C.preview;C.values.design=2;C.preview=nil
 local dc=0x91018000
 local offsets={44,48,52,56,60,64,68,80,84,88,92}
 w(dc,1920);w(dc+4,1080);w(dc+44,0x0FF00015);w(dc+48,0x20)
 for i=1,4 do f(dc+48+i*4,.25+i*.1) end
 w(dc+68,23);w(dc+80,100);w(dc+84,300);w(dc+88,90);w(dc+92,200)
 local original={};for _,off in ipairs(offsets) do original[off]=r(dc+off) end
 local texts=0
 G.call=function(ctx,addr,args)
  if addr==0x8263D818 then return dc end
  if addr==0x8263E210 then
   w(dc+80,args[1]);w(dc+88,args[2]);w(dc+84,args[3]);w(dc+92,args[4])
  elseif addr==0x82641370 then w(dc+44,r(args[1]));w(dc+48,r(args[1]+4))
  elseif addr==0x8263E960 then w(dc+68,args[1])
  elseif addr==0x8263E7D8 then for i=1,4 do f(dc+48+i*4,args[i]/255) end
  elseif addr==0x8264EAA8 then
   assert(r(args[6])==0x0FF00005 and r(args[6]+4)==0x20,'text must not inherit the native wheel mutable draw flags')
   assert(r(dc+80)==0 and r(dc+88)==0 and r(dc+84)==1920 and r(dc+92)==1080,'every menu row has the whole viewport after a wheel preview')
   texts=texts+1
  end
  return 0
 end
 local function restored()
  for _,off in ipairs(offsets) do assert(r(dc+off)==original[off],'engine draw state restored at '..off) end
 end
 local ok=pcall(UI.with_state,E.ctx(),true,function()
  w(dc+44,123);w(dc+48,456);w(dc+68,99);w(dc+84,10);f(dc+64,0)
  error('intentional draw error')
 end)
 assert(not ok,'draw error propagated');restored()
 -- Model a preview that changes render state then fails. All lower menu rows
 -- must still draw, and the caller must receive exactly its original state.
 UI.draw=function() w(dc+44,123);w(dc+84,7);w(dc+68,99);error('intentional preview failure') end
 UI.preview={{}};UI.backdrop=nil;UI.frame={}
 for i=1,20 do UI.frame[i]={text='Row '..i,x=35,y=100+i*24,size=.6,font='thin',colour={255,255,255,255}} end
 UI.draw_menu(E.ctx());assert(texts==20 and UI.preview==nil,'all twenty rows survive preview failure');restored()
 -- Exercise the real capture hooks with all native consumable positions equal.
 -- Native slot order, not nearest-coordinate guessing, must keep four icons.
 UI.ready=function() return true end;UI.bitmap=function() return 350 end;UI.bitmap_ready=function() return true end
 W.enabled=function() return true end;W.map_ready=function() return true end;W.failed=false
 local saved={};for _,a in ipairs({0x827B022C,0x827B0230,0x827B0234,0x827B0238,W.ADDR.selected,W.ADDR.drug_mode,W.ADDR.drug_selected}) do saved[a]=r(a) end
 w(0x827B022C,400);w(0x827B0230,401);w(0x827B0234,402);w(0x827B0238,403)
 local wheels=0
 UI.draw=function(_,ops)
  local weapons,drugs={},{}
  for _,op in ipairs(ops) do
   if op.tag=='wheel_weapon' then weapons[op.slot]=op.bitmap end
   if op.tag=='drug_icon' then drugs[#drugs+1]=op.bitmap end
  end
  for i=0,7 do assert(weapons[i]==350+i,'each weapon stays in its own slot across selection changes') end
  for i=1,4 do assert(drugs[i]==410+i,'all consumables retain native inventory order') end
  assert(#drugs==4,'all four consumables present');wheels=wheels+1
 end
 local function capture(h)
  local c=E.ctx();c:set_r(3,h);c:set_r(6,0);c:set_r(7,0)
  assert(W.bitmap(c),'bitmap intercepted during wheel capture')
 end
 for selected=0,15 do
  w(W.ADDR.selected,selected%8);w(W.ADDR.drug_mode,selected%2);w(W.ADDR.drug_selected,selected%4)
  for i=0,7 do f(0x827B0248+i*20+8,1) end
  local c=E.ctx();c.call_original=function()
   for i=0,7 do
    local slot=E.ctx();slot:set_r(3,i);slot.call_original=function() capture(350+i) end
    E.hooks[W.ADDR.slot](slot)
   end
   for i=0,3 do capture(401);capture(400);capture(411+i) end
   w(dc+84,15);w(dc+44,123)
  end
  E.hooks[W.ADDR.draw](c)
  assert(not W.failed and not G.radial_bitmap_hidden(),'capture released on every frame');restored()
 end
 assert(wheels==16,'every changed selection draws its complete inventory')
 for a,v in pairs(saved) do w(a,v) end
 G.call,UI.draw,UI.ready,UI.bitmap,UI.bitmap_ready,W.enabled,W.map_ready=call,draw,ready,bitmap,bitmap_ready,enabled,map_ready
 UI.frame,UI.preview,UI.backdrop=frame,preview,backdrop
 C.values.design,C.preview=design,cp
 print('Wheel rendering: isolated draw flags, complete menu after preview failure, exact state restoration and all 8 weapons / 4 consumables across 16 selections OK')
end
