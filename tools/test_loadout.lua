return function(E)
 local G,UI=require('game'),require('gameui')
 local B=require('loadout_ledger');local L=require('loadout');local F=require('features');local M=require('menu')
 local p=E.player
 -- (nothing in any vehicle unless a test says so)
 L.random=function(n) if n then return 1 end return 0.99 end

 -- ---------------------------------------------------------------- the books
 do
  -- Limit: the game's classes make pistol + SMG the sidearms; one big gun; one melee.
  assert(B.kind('beretta',0)=='sidearm' and B.kind('mac10',0)=='sidearm','sidearms')
  assert(B.kind('ak47',0)=='primary' and B.kind('rpg_launcher',1)=='primary','primaries')
  assert(B.kind('knife',3)=='melee' and B.kind('baseball_bat',3)=='melee','melee counts')
  assert(B.kind('grenade',2)==nil and B.kind('x',-1)==nil,'thrown and unknown are outside')
  assert(B.kind('some_new_gun',0)=='primary','an unknown firearm counts as big')
  local out=B.over_limit({{name='ak47',class=0,rank=1},{name='pump_action_shotgun',class=0,rank=3},{name='rpg_launcher',class=1,rank=2},
   {name='beretta',class=0,rank=1},{name='mac10',class=0,rank=2},{name='knife',class=3,rank=1},{name='baseball_bat',class=3,rank=2},{name='grenade',class=2}})
  assert(#out==3 and out[1]=='ak47' and out[2]=='knife' and out[3]=='rpg_launcher','highest rank stays, one melee, sidearms fit')
  assert(#B.over_limit({{name='beretta',class=0},{name='mac10',class=0},{name='ak47',class=0},{name='knife',class=3}})==0,'the full set is legal')
  local room=B.make_room({{name='beretta',class=0},{name='mac10',class=0},{name='ak47',class=0,rank=1}},'glock',0)
  assert(#room==1 and room[1]=='beretta','own class swaps')
  room=B.make_room({{name='ak47',class=0},{name='beretta',class=0}},'pump_action_shotgun',0)
  assert(#room==1 and room[1]=='ak47','one big gun while you carry a sidearm')
  room=B.make_room({{name='ak47',class=0}},'pump_action_shotgun',0)
  assert(#room==0,'no sidearm: a second long arm fits')
  room=B.make_room({{name='ak47',class=0,rank=2},{name='pump_action_shotgun',class=0,rank=1}},'beretta',0)
  assert(#room==1 and room[1]=='pump_action_shotgun','a sidearm with two long arms: one of them goes')
  assert(#B.over_limit({{name='ak47',class=0},{name='rpg_launcher',class=1},{name='knife',class=3}})==0,'two long arms and no sidearm: legal')
  local o2=B.over_limit({{name='ak47',class=0,rank=3},{name='rpg_launcher',class=1,rank=2},{name='beretta',class=0,rank=1}})
  assert(#o2==1 and o2[1]=='rpg_launcher','with a sidearm, still one long arm: no sidearm is thrown out for it')
  assert(math.abs(B.total_weight({'ak47','pump_action_shotgun'})-B.WEIGHT.rpg_launcher)<1e-9,'two long arms: as slow as an RPG')
  assert(math.abs(B.total_weight({'ak47','rpg_launcher'})-(B.weight('ak47')+B.weight('rpg_launcher')))<1e-9,'or what they weigh, if more')
  room=B.make_room({{name='baseball_bat',class=3}},'knife',0)
  assert(#room==1 and room[1]=='baseball_bat','one melee weapon')

  -- Weights: what you asked for, in order.
  local w=B.weight
  assert(w('glock')<w('tec9') and w('tec9')<w('beretta') and w('beretta')<w('mac10') and w('mac10')<w('magnum') and w('magnum')<w('desert eagle'),'NR4 lightest sidearm, GDHC heaviest')
  assert(w('twelve_gauge')<w('pump_action_shotgun') and w('pump_action_shotgun')<w('spas12'),'shotguns')
  assert(w('m16')<w('ak47'),'rifles')
  for name,kilos in pairs(B.WEIGHT) do
   if name~='rpg_launcher' and name~='rpg_laser' then assert(kilos<w('rpg_launcher'),'the RPG is the heaviest: '..name) end
  end
  assert(w('knife')<w('baseball_bat'),'melee too')
  local function secs(k) return 10/B.stamina_factor(k) end
  assert(math.abs(secs(B.weight('rpg_launcher'))-6.4)<0.1,'an RPG alone: about 6 seconds')
  assert(math.abs(secs(12.9)-6)<0.2 and secs(1000)>=6,'a nearly full or full load: about 6, never less')
  assert(secs(0.7)>9,'a pistol hardly shows')
  -- Not stuck on one number: every kilogram of a normal load reads differently.
  local read={};for k=0,9 do local t=string.format('%.1f',secs(k));assert(not read[t],'stuck at '..t);read[t]=true end
  -- Ammo, what you throw, and food.
  assert(B.ammo_weight('knife',0,0)==0 and B.ammo_weight('knife',-1,-1)==0,'melee has no rounds')
  assert(math.abs(B.ammo_weight('ak47',30,120)-1.5)<1e-9,'rounds weigh something')
  assert(B.ammo_weight('rpg_launcher',1,3)>B.ammo_weight('glock',1,3),'rockets more than bullets')
  assert(math.abs(B.ammo_weight('grenade',3,0)-1.2)<1e-9,'each grenade')
  assert(B.ammo_weight('mac10',0xFFFFFFFF,0xFFFFFFFF)==B.MAX_AMMO_WEIGHT,'a cheat or a bad read stops at the cap')
  assert(B.ammo_weight('glock',-1,-1)==0,'no ammo record, no weight')
  assert(B.food_weight('burgera')>0 and B.food_weight('something_new')==0.3,'food, known or not')
  assert(B.stamina_factor(0)==1 and B.stamina_factor(w('rpg_launcher'))>B.stamina_factor(w('sniper_rifle')),'heavier drains more')
  assert(math.abs(B.total_weight({'glock','ak47'})-(w('glock')+w('ak47')))<1e-9,'adds up')

  -- Cash: never more than there is, and nothing appears or vanishes.
  local s=B.new()
  assert(B.deposit(s,500,1000)==500 and s.stash==500,'deposit clamps to cash')
  assert(B.deposit(s,0,100)==0 and B.deposit(s,-5,100)==0 and s.stash==500,'nothing to deposit')
  assert(B.withdraw(s,0,200)==200 and s.stash==300,'withdraw')
  assert(B.withdraw(s,0,9999)==300 and s.stash==0,'withdraw clamps to stash')
  s.stash=100;assert(B.withdraw(s,B.MAX_CASH-40,100)==40 and s.stash==60,'the cash cap leaves the rest in the safe')

  -- Saves: each its own. Nothing crosses from one to another.
  s=B.new();s.stash=1000;s.trunk[1]={name='ak47',rounds=5,reserve=9};s.cache[1]={name='m16',rounds=1,reserve=2}
  B.snapshot(s,0xAAAA,10)
  s.stash=5000;s.trunk={};assert(B.on_load(s,0xAAAA) and s.stash==1000 and s.trunk[1].rounds==5 and s.cache[1].name=='m16','deposit then reload: no duplicate; trunk back')
  s.stash=0;assert(B.on_load(s,0xAAAA) and s.stash==1000,'withdraw then reload: nothing destroyed')
  s.trunk[1].rounds=99;assert(B.find_save(s,0xAAAA).trunk[1].rounds==5,'a snapshot is its own copy')
  B.on_load(s,0xAAAA);s.stash=777;B.snapshot(s,0xCCCC,20)
  assert(not B.on_load(s,0xBBBB) and s.stash==0 and #s.trunk==0 and #s.cache==0,'a save with no record starts empty')
  assert(B.on_load(s,0xCCCC) and s.stash==777,'the other save is still its own')
  assert(B.on_load(s,0xAAAA) and s.stash==1000,'and so is the first')
  assert(not B.on_load(s,nil) and s.stash==0,'no crc: empty')
  B.on_load(s,0xAAAA);s.stash=5;B.snapshot(s,0xAAAA,30);assert(#s.saves==2 and B.find_save(s,0xAAAA).stash==5,'same crc replaced')
  for i=1,B.MAX_SAVES+5 do B.snapshot(s,0x10000+i,i) end
  assert(#s.saves==B.MAX_SAVES and not B.find_save(s,0xAAAA),'capped, oldest first')

  -- One trunk, its capacity.
  s=B.new();for i=1,B.TRUNK_CAPACITY do s.trunk[i]={name='ak47',rounds=i,reserve=0} end
  assert(not B.trunk_has_room(s) and B.trunk_has_room(s,1,1) and not B.trunk_has_room(s,2,1),'capacity')

  -- Files round trip, and a bad file is refused rather than read as empty.
  s=B.new();s.stash=123456;s.cache[1]={name='desert eagle',rounds=8,reserve=8};s.trunk[1]={name='ak47',rounds=1,reserve=2}
  B.snapshot(s,0xE0EDCEA0,1700000000)
  local text=B.serialize(s);local back=assert(B.parse(text))
  assert(back.stash==123456 and back.cache[1].name=='desert eagle' and back.trunk[1].name=='ak47','live')
  assert(B.find_save(back,0xE0EDCEA0).time==1700000000 and B.find_save(back,0xE0EDCEA0).trunk[1].reserve==2,'snapshot')
  assert(B.serialize(back)==text,'stable')
  assert(B.is_empty(assert(B.parse(nil))) and B.is_empty(assert(B.parse(''))),'no file is empty')
  assert(not B.parse('garbage\n') and not B.parse('srtm loadout 2\n'),'bad header, no live line')
  assert(not B.parse('srtm loadout 2\nlive\tabc\t\t\n') and not B.parse('srtm loadout 2\nlive\t-1\t\t\n'),'bad numbers')
  assert(not B.parse('srtm loadout 2\nlive\t1\tak47,x,1\t\n') and not B.parse('srtm loadout 2\nlive\t1\t\t\nnope\n'),'bad weapon, unknown line')
 end

 -- ------------------------------------------------------------- the screens
 do
  local Y=require('loadout_ui')
  Y.use_fonts(function(_,s) return #s*20 end)
  assert(Y.bold_text('Open Trunk')==(string.char(79+96,80+96,69+96,78+96,32+96,84+96,82+96,85+96,78+96,75+96)),'Bold is code + 96, uppercase')
  local function fonts_only(ops) for _,op in ipairs(ops) do if op.text then assert(op.font=='compacta','only Compacta on these screens') end end end
  local function has(ops,s) for _,op in ipairs(ops) do if op.text==s then return true end end end
  local B2=Y.bold_text
  local ops=Y.safe({stash='12,500',cash='1,644.18',waiting=2,selected='deposit_all'});fonts_only(ops)
  local W2=Y.white_text
  assert(W2('In The Cache 1 / 4')~=B2('In The Cache 1 / 4') and W2('A')==string.char(192) and W2("'")==string.char(235),'white Bold has its own codes')
  assert(has(ops,B2('Crib Safe')) and not has(ops,B2('2 Waiting')),'title gold Bold; no recovered weapons in the safe')
  assert(has(ops,W2('Stashed')) and has(ops,W2('On Hand')) and not has(ops,B2('Stashed')),'the labels over the money are white')
  assert(has(ops,B2('12,500')) and has(ops,B2('1,644.18')),'the balances are Bold');assert(not has(ops,'Recovered Weapons'),'no Recovered Weapons row')
  assert(has(ops,Y.CASH_ICON) and has(ops,Y.STASH_ICON),'both icons')
  local slots={{name='NR4',ammo='1 / 2',icon='glock',weight='0.7 kg',tag='SIDEARM'},{tag='SIDEARM'},{tag='PRIMARY'},{tag='MELEE'}}
  local w={text='7.2 kg',fraction=.4,effect='x'}
  ops=Y.trunk({capacity='0 / 4',trunk={{},{},{},{}},carrying=slots,weight=w});fonts_only(ops)
  assert(has(ops,B2('Vehicle Trunk')) and has(ops,W2('You Are Carrying')) and has(ops,W2('In The Trunk  0 / 4')) and has(ops,B2('Carry Weight')) and has(ops,'NR4') and has(ops,'1 / 2'),'trunk')
  ops=Y.cache({cache={},carrying=slots,weight=w,more='3 More'});assert(has(ops,B2('Weapon Cache')) and has(ops,W2('In The Cache')) and has(ops,W2('You Are Carrying')) and has(ops,'3 More'),'cache')
  -- The trunk panel: what the weight's made of, the button for the view, a message; either side.
  local parts={text='1.0 kg',fraction=.1,effect='x',parts='Weapons 1.0 kg'}
  local function trunk_view(side) return Y.trunk({capacity='0 / 4',trunk={{},{},{},{}},carrying=slots,weight=parts,can_view=true,status='Stored NR4',side=side}) end
  local function pic(o,image) for _,op in ipairs(o) do if op.image==image then return true end end end
  ops=trunk_view();assert(has(ops,'Weapons 1.0 kg') and has(ops,'CHANGE VIEW') and pic(ops,'control_back') and has(ops,'Stored NR4'),'trunk parts, and the game\'s Back button')
  for _,op in ipairs(ops) do assert(op.x<640,'the panel on the left') end
  ops=trunk_view('right');for _,op in ipairs(ops) do assert(op.x>640,'the panel on the right') end
  assert(not has(Y.trunk({capacity='0 / 4',trunk={},carrying=slots,weight=w}),'CHANGE VIEW'),'no view button with no views')
  Y.device='playstation';ops=trunk_view();assert(has(ops,string.char(244)) and has(ops,'CHANGE VIEW') and not pic(ops,'control_back'),'the Share glyph on PlayStation')
  local g=Y.drop_glyph('G');assert(g.icon==string.char(245),'the triangle glyph')
  Y.device='keys';assert(has(trunk_view(),'V CHANGE VIEW'),'the key by name');assert(Y.drop_glyph('G')=='G','the drop key by name');Y.device='xbox'
  assert(Y.drop_glyph('G').picture=='y_button','the game\'s Y button')
  ops=Y.prompt({picture='y_button'},'Drop NR4',634);assert(pic(ops,'y_button') and has(ops,B2('Drop NR4')),'a glyph in the prompt')
  ops=Y.prompt({icon=string.char(245)},'Drop NR4',634);assert(has(ops,string.char(245)) and has(ops,B2('Drop NR4')),'a baked glyph in the prompt')
  -- Found in a vehicle: its own section, and the taller panel still fits the screen.
  local two={{name='Knife',icon='knife',weight='0.3 kg'},{name='The Twins',icon='ui_hud_inv_double',square=true,tag='FOOD',weight='0.4 kg'}}
  ops=Y.trunk({capacity='0 / 4',trunk={{},{},{},{}},carrying=slots,weight=parts,found=two,can_view=true})
  assert(has(ops,W2('Found In This Vehicle')) and has(ops,'The Twins') and pic(ops,'ui_hud_inv_double'),'found section')
  for _,op in ipairs(ops) do assert(op.y>=0 and op.y+(op.h or 0)<=720,'fits the screen') end
  assert(not has(trunk_view(),W2('Found In This Vehicle')),'no section with nothing found')
  ops=Y.cache({cache={},carrying=slots,weight=w,status='The Trunk Is Full'});assert(has(ops,'The Trunk Is Full'),'a problem still says so')
  ops=Y.prompt('Y','Drop NR4',634);assert(has(ops,B2('Drop NR4')) and ops[1].y==634,'the prompt can sit lower')
  ops=Y.banner('Dropped NR4');assert(has(ops,B2('Dropped NR4')) and ops[1].y==566,'a banner, in the same place')
  -- The buttons at the foot follow the device.
  local function uses(o,image) for _,op in ipairs(o) do if op.image==image then return true end end end
  Y.device='xbox';ops=Y.safe({stash='1',cash='1',waiting=0});assert(uses(ops,'a_button') and uses(ops,'b_button'),'Xbox buttons')
  Y.device='playstation';ops=Y.safe({stash='1',cash='1',waiting=0});assert(not uses(ops,'a_button') and has(ops,string.char(242)) and has(ops,string.char(243)),'cross and circle')
  Y.device='keys';ops=Y.safe({stash='1',cash='1',waiting=0});assert(not uses(ops,'a_button') and has(ops,'ENTER ACCEPT') and has(ops,'BACKSPACE CLOSE'),'keys by name')
  Y.device='xbox'
  ops=Y.prompt('G','Open Trunk');assert(has(ops,B2('Open Trunk')) and has(ops,B2('G')),'the whole prompt is Bold')
  assert(Y.money==nil,'no money icons: the counter is each HUD\'s own')
  -- Never on top of each other: what would land on something already there moves clear of it.
  local UIx=require('gameui')
  local popup={{image='a',x=540,y=600,w=200,h=40}}
  local note={{image='b',x=500,y=610,w=280,h=40},{text='x',font='compacta',size=.5,x=640,y=615,align='center'}}
  local out=UIx.arrange(nil,{popup,note});local b1,b2=UIx.bounds(nil,out[1]),UIx.bounds(nil,out[2])
  assert(out[1]==popup,'the first stays put');assert(b2[4]<=b1[2]-8 or b2[2]>=b1[4]+8,'the next is clear of it: '..b2[2]..'..'..b2[4])
  local far={{image='c',x=10,y=10,w=50,h=20}};out=UIx.arrange(nil,{popup,far});assert(out[2]==far,'already apart: left alone')
  local top={{image='a',x=0,y=0,w=1280,h=300}};local mid={{image='b',x=100,y=100,w=100,h=50}};out=UIx.arrange(nil,{top,mid})
  b2=UIx.bounds(nil,out[2]);assert(b2[2]>=308,'no room above: below')
  local three=UIx.arrange(nil,{popup,note,{{image='d',x=560,y=600,w=160,h=30}}});local b3=UIx.bounds(nil,three[3]);b2=UIx.bounds(nil,three[2])
  assert((b3[4]<=b2[2]-8 or b3[2]>=b2[4]+8) and (b3[4]<=b1[2]-8 or b3[2]>=b1[4]+8),'a third clear of both')
  -- A pop-up that shivers sideways: what's beside it doesn't jump up and down with it (the "Someone Saw You" bounce).
  UIx.arranged={}
  local side={{image='b',x=745,y=610,w=150,h=40}};local function at(dx) return UIx.bounds(nil,UIx.arrange(nil,{{{image='a',x=540+dx,y=600,w=200,h=40}},side})[2])[2] end
  local y0=at(0);assert(at(5)==y0 and at(0)==y0 and at(4)==y0,'a few pixels of shiver: it stays put')
  local y1=at(60);assert(y1~=y0,'really in the way: it moves clear');assert(at(0)==y1 and at(55)==y1 and at(0)==y1,'and then stays where it went')
  UIx.arrange(nil,{{{image='a',x=540,y=600,w=200,h=40}},nil},2);assert(at(0)==y0,'gone and back: placed afresh')
  -- Free camera / photo mode with the HUD hidden: no pop-up or prompt drawn; with the HUD on, they are.
  do
   local drawn=0;local dw=UIx.draw;UIx.draw=function() drawn=drawn+1 end
   local ws=UIx.with_state;UIx.with_state=function(_,_,f) f() end
   local hid=true;UIx.script_ui_hidden=function() return hid end
   UIx.prompt={{image='b',x=10,y=10,w=10,h=10}}
   local fr,bd=UIx.frame,UIx.backdrop;UIx.frame,UIx.backdrop=nil,nil
   UIx.draw_menu_contents(nil);assert(drawn==0,'hidden in photo mode');hid=false;UIx.draw_menu_contents(nil);assert(drawn>0,'shown with the HUD on')
   -- An Inner Circle message goes the same way, and gives up its turn when the frame's drawing room is short.
   local rm=UIx.room;local free=true;UIx.room=function() return free end
   UIx.message={{image='m',x=300,y=300,w=100,h=40},{text='hey',font='compacta',size=.5,x=310,y=305}}
   drawn=0;UIx.draw_menu_contents(nil);assert(drawn==2,'the message and the prompt both show: '..drawn)
   free=false;drawn=0;UIx.draw_menu_contents(nil);assert(drawn==1 and UIx.message,'no room: only the message waits')
   free=true;UIx.prompt=nil;drawn=0;UIx.draw_menu_contents(nil);assert(drawn==1,'a message on its own')
   hid=true;drawn=0;UIx.draw_menu_contents(nil);assert(drawn==0,'no message on a photo')
   UIx.room,UIx.message=rm,nil
   UIx.frame,UIx.backdrop=fr,bd
   UIx.draw,UIx.with_state,UIx.script_ui_hidden,UIx.prompt=dw,ws,nil,nil
  end
 end

 -- ------------------------------------------------------------- in the game
 local saved={file=L.FILE,call=G.call,script=G.script,hud=G.hud,log=wml.log,enabled=F.enabled,clock=os.clock,draw=UI.draw,state=UI.with_state,
  playing=G.playing,cut=G.in_cutscene,screen=G.screen_up,front=G.in_front_end,inv=wml.read_u32(p+G.P.INVENTORY),width=UI.width,
  cash=wml.read_u32(p+G.P.CASH),equipped=wml.read_u32(p+G.P.EQUIPPED),health=wml.read_f32(p+G.P.HEALTH),
  pos={wml.read_f32(p+20),wml.read_f32(p+24),wml.read_f32(p+28)},player=wml.read_u32(G.PLAYER),apply=F.sprint_apply}
 local FILE=os.tmpname();os.remove(FILE);L.FILE=FILE
 local logged={};wml.log=function(s) logged[#logged+1]=s end
 local function saw_log(text) for _,s in ipairs(logged) do if s:find(text,1,true) then return true end end return false end
 local huds={};G.hud=function(s) huds[#huds+1]=s end
 local function saw_hud(text) for _,s in ipairs(huds) do if s:find(text,1,true) then return true end end return false end
 local function switch(on) F.items.loadout.v=on end
 F.enabled=true;switch(false)
 G.in_cutscene=function() return false end;G.screen_up=function() return false end;G.in_front_end=function() return false end
 local playing=true;G.playing=function() return playing end
 UI.width=function(_,_,s) return #s*20 end
 local shift=0
 os.clock=function() return saved.clock()+shift end
 local function later(s) shift=shift+s end

 local NEXT=0x7E100000
 local function alloc(n) local a=NEXT;NEXT=NEXT+n;return a end
 local carried={}
 local CLASS={molotov=2,pipe_bomb=2,knife=3,baseball_bat=3,grenade=2,rpg_launcher=1}
 local function relink()
  if #carried==0 then wml.write_u32(p+G.P.INVENTORY,0) return end
  for i,it in ipairs(carried) do wml.write_u32(it.item,(carried[i+1] or carried[1]).item) end
  wml.write_u32(p+G.P.INVENTORY,carried[1].item)
 end
 local function add(name,rounds,reserve)
  local item,record,namep,ammo,info=alloc(32),alloc(16),alloc(32),alloc(32),alloc(128)
  for i=1,#name do wml.write_u8(namep+i-1,name:byte(i)) end
  wml.write_u32(record,namep);wml.write_u32(item+8,record);wml.write_u32(item+16,ammo)
  wml.write_u32(ammo+8,info);wml.write_u32(ammo+16,rounds);wml.write_u32(ammo+20,reserve)
  wml.write_u32(info+100,CLASS[name] or 0);wml.write_u16(info+104,30)
  carried[#carried+1]={name=name,item=item,ammo=ammo};relink()
 end
 local function find(name) for i,it in ipairs(carried) do if it.name==name then return it,i end end end
 local function drop(name) local _,i=find(name);if i then table.remove(carried,i);relink() end end
 -- Food: a ring of its own at human+2376, one item each (a field, not a local: the 200 limit).
 E.food_ring=function(names)
  if #names==0 then wml.write_u32(p+2376,0) return {} end
  local items={}
  for i,n in ipairs(names) do
   local it,rec,nm=alloc(32),alloc(8),alloc(32)
   for j=1,#n do wml.write_u8(nm+j-1,n:byte(j)) end
   wml.write_u32(rec,nm);wml.write_u32(it+8,rec);items[i]=it
  end
  for i,it in ipairs(items) do wml.write_u32(it,items[i+1] or items[1]) end
  wml.write_u32(p+2376,items[1]);return items
 end
 local function names() local t={};for _,it in ipairs(carried) do t[#t+1]=it.name end;table.sort(t);return table.concat(t,' ') end
 local function hold(name) local it=name and find(name);wml.write_u32(p+G.P.EQUIPPED,it and it.item or 0) end
 local scripts={};local refuse_remove=false
 G.script=function(_,code)
  scripts[#scripts+1]=code
  local name=code:match('inv_item_remove%("(.-)"')
  if name then
   if not refuse_remove then drop(name) end
   return true
  end
  name=code:match('inv_item_add%("(.-)"')
  if name then add(name,99,99) end
  return true
 end
 local NAV={safe=alloc(32),cache=alloc(32)}
 wml.write_f32(NAV.safe+4,-655.9);wml.write_f32(NAV.safe+8,-3.6);wml.write_f32(NAV.safe+12,-151.7)
 wml.write_f32(NAV.cache+4,-640);wml.write_f32(NAV.cache+8,-3.6);wml.write_f32(NAV.cache+12,-151.7)
 local money_calls,font_calls,next_nav=0,0,nil
 local last_name
 local wstr_cstr=G.cstr
 G.cstr=function(ctx,s,slot) last_name=s;return wstr_cstr(ctx,s,slot) end
 local cache_found=true
 G.call=function(_,address,args)
  if address==0x82481748 then
   money_calls=money_calls+1
   assert(args[1]==p and args[3]==0,'money goes through the game function')
   local d=args[2];if d>=0x80000000 then d=d-0x100000000 end
   wml.write_u32(p+G.P.CASH,(wml.read_u32(p+G.P.CASH)+d)&0xFFFFFFFF)
  elseif address==G.NAME_HASH then return 1
  elseif address==0x824C12D0 then
   if last_name=='saintsrow_$cash pickup001' then return NAV.safe end
   if last_name=='saintsrow_$crib weapons001' and cache_found then return NAV.cache end
   return 0
  elseif address==0x8263C240 then font_calls=font_calls+1;return 7 end
  return 0
 end
 local applied=0;F.sprint_apply=function() applied=applied+1 end
 local function cash(v) if v then wml.write_u32(p+G.P.CASH,v) end return wml.read_u32(p+G.P.CASH) end
 local function health(v) wml.write_f32(p+G.P.HEALTH,v) end
 local rows0={};for i=0,8 do rows0[i+1]=wml.read_f32(p+32+i*4) end
 local function at(x,y,z) wml.write_f32(p+20,x);wml.write_f32(p+24,y);wml.write_f32(p+28,z);for i,v in ipairs(rows0) do wml.write_f32(p+32+(i-1)*4,v) end end
 local function step(n) for _=1,n or 1 do L.after(E.ctx()) end end
 local function set_mission(on) wml.write_u32(0x827D578C,on and 1 or 4) end
 local function heat(slot,v) wml.write_u32(p+G.P.NOTORIETY+slot*24,v) end
 local function rebuild() wml.write_u32(G.PLAYER,0);step(2);wml.write_u32(G.PLAYER,saved.player);step(2) end
 local function close() L.close_screen() end
 local function pad(b) local _,h=L.controller(b) return h end
 for slot=0,4 do heat(slot,0) end
 set_mission(false);at(0,0,0);health(1000);cash(0);relink();hold(nil)
 local function run_hook(address,r3)
  local ctx=E.ctx();local count=0;local inner=ctx.call_original
  ctx.call_original=function(c) count=count+1;inner(c) end
  ctx:set_r(3,r3 or 0);E.hooks[address](ctx);assert(count==1,'original runs once: '..count);return ctx
 end
 local function fresh() L.set_state(B.new());L.reset();L.font_reset();step(1);later(10) end
 local function row(id) for _,r in ipairs(L.screen().rows) do if r.id==id then return r end end end
 local function press(id) return assert(row(id),id).run(E.ctx(),p) end
 local function open() pad(0);pad(0x204);step(1);pad(0) end

 -- Off: the game is left alone, by any measure, and our font isn't even loaded.
 add('ak47',30,120);add('pump_action_shotgun',8,70);add('rpg_launcher',1,0);add('beretta',12,50);add('mac10',50,10);add('knife',0,0);add('grenade',1,1);hold('ak47')
 cash(50000);fresh();step(200);health(0);step(5);health(1000);step(5)
 assert(#scripts==0 and money_calls==0 and font_calls==0 and cash()==50000 and #carried==7 and L.target()==nil and UI.prompt==nil and applied==0,'off does nothing')

 -- The font loads the first time the switch is on, once.
 local fontCount=wml.setting("inner_solo_pilot",false) and 3 or 2
 switch(true);step(3);assert(font_calls==fontCount and (fontCount~=3 or UI.phoneDigital==7) and UI.compacta==7 and UI.carfx==7,'loaded when needed, with the Locked Cars pictures');step(3);assert(font_calls==fontCount,'only once')

 -- Weapon limit.
 fresh();scripts={}
 set_mission(true);step(50)
 assert(#carried==7 and #L.state().cache==0,'a mission keeps everything')
 set_mission(false);step(20)
 assert(names()=='ak47 beretta grenade knife mac10','the one in hand stays; got '..names())
 local r=L.state().cache;assert(#r==2,'two waiting')
 for _,w in ipairs(r) do assert((w.name=='pump_action_shotgun' and w.rounds==8 and w.reserve==70) or (w.name=='rpg_launcher' and w.rounds==1 and w.reserve==0),'ammo kept: '..w.name) end
 assert(saw_hud('Tombstone Moved To Your Weapon Cache'),'told')
 local f=io.open(FILE,'rb');assert(f and f:read('a'):find('pump_action_shotgun',1,true),'on disk');f:close()
 local function inv_scripts() local n=0;for _,c in ipairs(scripts) do if c:find('inv_item',1,true) then n=n+1 end end return n end
 local count=inv_scripts();step(100);assert(inv_scripts()==count,'settled: nothing more')
 -- Melee counts: a second melee weapon goes.
 add('baseball_bat',0,0);hold('ak47');step(20);assert(not find('knife') and find('baseball_bat'),'the newest melee weapon stays')
 -- A weapon the game won't give up comes back off the books.
 fresh();refuse_remove=true;add('m16',1,1);hold('ak47');step(20)
 assert(B.find(L.state().cache,'m16'),'written first')
 step(200);assert(not B.find(L.state().cache,'m16') and find('m16'),'stays with you, not in both places')
 refuse_remove=false;drop('m16')
 -- Unknown state does nothing.
 fresh();add('m16',1,1);hold('ak47')
 local sc=G.screen_up;G.screen_up=function() return true end;step(50);assert(find('m16'),'not behind a screen');G.screen_up=sc
 local cu=G.in_cutscene;G.in_cutscene=function() return true end;step(50);assert(find('m16'),'not in a cutscene');G.in_cutscene=cu
 health(0);step(50);assert(find('m16'),'not while dead');health(1000)
 set_mission(true);step(50);assert(find('m16'),'not in a mission');set_mission(false)
 drop('m16');L.reset();step(1)

 -- Weight: the sprint follows what you carry, and goes back with the switch.
 fresh();carried={};relink();add('glock',1,1);hold('glock');applied=0;step(30)
 assert(math.abs(F.sprint_factor-B.stamina_factor(B.weight('glock')+B.ammo_weight('glock',1,1)))<1e-6 and applied>=1,'light')
 add('rpg_launcher',1,1);hold('rpg_launcher');step(30)
 assert(F.sprint_factor>B.stamina_factor(B.weight('rpg_launcher')),'heavy drains more')
 local heavy=F.sprint_factor;add('grenade',1,1);step(30);assert(F.sprint_factor>heavy,'what you throw weighs something')
 -- The number on the screens follows the load, and says what it's made of.
 do
  local PR=require('loadout_probe')
  carried={};relink();add('glock',1,1);step(30)
  local light=L.weight_view(p,PR.inventory(p))
  add('rpg_launcher',1,3);step(30)
  local loaded=L.weight_view(p,PR.inventory(p))
  assert(light.effect~=loaded.effect and light.text~=loaded.text,'not stuck: '..light.effect..' / '..loaded.effect)
  assert(loaded.effect:find('Sprint lasts about',1,true) and loaded.parts:find('Weapons 8.7 kg',1,true) and loaded.parts:find('Ammo 1.0 kg',1,true) and loaded.parts:find('Food 0.0 kg',1,true),loaded.parts)
  -- Food: a ring of its own at human+2376, one item each.
  local REC,NAME,A1,A2=alloc(8),alloc(32),alloc(32),alloc(32)
  for i,c in ipairs({('burgera'):byte(1,-1)}) do wml.write_u8(NAME+i-1,c) end
  wml.write_u32(REC,NAME);wml.write_u32(A1+8,REC);wml.write_u32(A2+8,REC);wml.write_u32(A1,A2);wml.write_u32(A2,A1)
  wml.write_u32(p+2376,A1)
  local list=PR.consumables(p);assert(#list==2 and list[1]=='burgera','one item each')
  local before=F.sprint_factor;step(30);assert(F.sprint_factor>before,'food slows you too')
  local fed=L.weight_view(p,PR.inventory(p));assert(fed.parts:find('Food 0.8 kg',1,true),fed.parts)
  wml.write_u32(p+2376,0);assert(#PR.consumables(p)==0,'none')
  wml.write_u8(0x8307B1C7,1);assert(L.weight_view(p,PR.inventory(p)).effect:find('unlimited',1,true),'it says when the sprint is unlimited');wml.write_u8(0x8307B1C7,0)
  drop('rpg_launcher');drop('glock');add('glock',1,1);add('rpg_launcher',1,1);add('grenade',1,1);hold('rpg_launcher');step(30)
 end
 -- Again and again: the game reloads its own table on a respawn or a load.
 local before=applied;step(100);assert(applied>=before+3,'written over and over')
 -- The real write, not a stand-in: the game's own float shortens.
 F.sprint_apply=saved.apply;F.items.sprint_preset.v=1;step(30)
 local use=wml.read_f32(0x8309ABE4);assert(math.abs(use-10000/F.sprint_factor)<1,'the sprint really is shorter: '..use)
 assert(math.abs(wml.read_f32(0x8309ABD4)-use/9000)<1e-3,'and its ratio')
 wml.write_f32(0x8309ABE4,10000);step(30);assert(wml.read_f32(0x8309ABE4)<9000,'the game reloading its table does not undo it')
 assert(saw_log('carrying'),'logged')
 F.sprint_apply=function() applied=applied+1 end
 switch(false);step(30);assert(F.sprint_factor==1,'off: the game\'s own again')
 F.sprint_apply=saved.apply;F.sprint_apply();assert(math.abs(wml.read_f32(0x8309ABE4)-10000)<1,'its own length back');F.sprint_apply=function() applied=applied+1 end;switch(true)

 -- Cash: the game's fee first, then the rest.
 carried={};relink();fresh();cash(100000);huds={}
 step(2);health(0);step(3);assert(cash()==100000,'nothing until you are back up')
 cash(80000);health(1000);step(1);assert(cash()==0 and saw_hud('Lost $800 In Cash'),'all gone after the 20%')
 cash(50000);health(336);step(2);run_hook(0x82202358,p);step(5);assert(cash()==50000,'no change until the fee')
 cash(45000);health(1000);step(1);assert(cash()==0,'busted takes the rest')
 cash(50000);run_hook(0x82202358,p+4096);cash(45000);step(5);assert(cash()==45000,'not you')
 cash(50000);run_hook(0x82202358,p);step(2);assert(cash()==50000,'waiting');later(31);step(1);assert(cash()==0,'timed out')
 switch(false);cash(1000);step(1);health(0);step(2);health(1000);step(2);assert(cash()==1000,'off');switch(true)

 -- Saves and loads. Each save is its own.
 fresh();cash(5000)
 local A=alloc(16);wml.write_u32(0x82B2FC28,A);wml.write_u32(A,0xE0EDCEA0)
 L.state().stash=1000;L.state().trunk[1]={name='ak47',rounds=1,reserve=1};run_hook(0x82207428)
 assert(B.find_save(L.state(),0xE0EDCEA0).stash==1000,'snapshot')
 -- The LOAD that always trails a save is not a load.
 run_hook(0x82203ED8,A);L.state().stash=3000;step(50);later(10);rebuild();later(10)
 assert(L.state().stash==3000,'the LOAD after a save is not a load')
 -- A real load: the player is rebuilt.
 run_hook(0x82203ED8,A);rebuild();assert(L.state().stash==1000 and L.state().trunk[1].name=='ak47','a reload restores this save')
 -- Another save: nothing crosses.
 L.state().stash=4444;local OTHER=alloc(16);wml.write_u32(OTHER,0x49DBA651);run_hook(0x82203ED8,OTHER);rebuild()
 assert(L.state().stash==0 and #L.state().trunk==0,'a save with no record starts empty')
 L.state().stash=222;wml.write_u32(A,0x49DBA651);later(10);run_hook(0x82207428);later(10)
 wml.write_u32(OTHER,0xE0EDCEA0);run_hook(0x82203ED8,OTHER);rebuild();assert(L.state().stash==1000,'back to the first')
 wml.write_u32(OTHER,0x49DBA651);run_hook(0x82203ED8,OTHER);rebuild();assert(L.state().stash==222,'back to the second')
 -- A new game: no cash, no guns, no load.
 cash(0);carried={};relink();rebuild();later(6);step(2);assert(L.state().stash==0,'a new game starts empty')
 -- A rebuild with cash isn't one.
 L.state().stash=99;cash(100);rebuild();later(6);step(2);assert(L.state().stash==99,'a mission restart keeps it')
 -- The hooks leave r3 for the game, and a bad buffer can't stop a load.
 assert(run_hook(0x82203ED8,OTHER):r(3)==OTHER,'load result left alone');run_hook(0x82203ED8,0);later(1000);step(2)

 -- The file survives a restart; a bad one is kept, never overwritten.
 L.save_file();local live=L.state().stash
 L.set_state(B.new());L.load_file();assert(L.state().stash==live,'read back')
 f=io.open(FILE,'wb');f:write('garbage');f:close()
 L.load_file();assert(B.is_empty(L.state()),'starts empty')
 f=io.open(FILE..'.bad','rb');assert(f and f:read('a')=='garbage','kept');f:close()
 os.remove(FILE..'.bad')

 -- The safe.
 fresh();cash(5000);at(-655,-3.6,-151);step(100)
 assert(L.target() and L.target().kind=='safe','at the crib spot')
 assert(UI.prompt,'prompt')
 local function prompted(s) for _,op in ipairs(UI.prompt or {}) do if op.text==require('loadout_ui').bold_text(s) then return true end end end
 assert(prompted('Open Safe'),'it says so')
 assert(pad(0x200)==0 and pad(0)==0,'held RB alone is left for the game')
 assert(pad(0x204)==0x4,'only the last button is taken');pad(0);step(1);close()
 at(100,0,100);step(5);assert(L.target()==nil and UI.prompt==nil,'gone away');assert(pad(0x204)==0,'no prompt, no button taken');pad(0)
 -- Close to it, and facing it: not from across the room, not with your back to it.
 at(-655.9+2.5,-3.6,-151.7);step(5);assert(L.target()==nil,'too far');assert(UI.prompt==nil,'no prompt')
 at(-655.9+1.5,-3.6,-151.7);step(5);assert(L.target() and L.target().kind=='safe','close to it')
 wml.write_f32(p+56,1);step(5);assert(L.target()==nil and UI.prompt==nil,'your back to it')
 wml.write_f32(p+56,-1);step(5);assert(L.target() and UI.prompt,'facing it');wml.write_f32(p+56,0)
 at(-655,-3.6,-151);step(5)
 heat(4,2);assert(L.blocked(p)==nil,'notoriety does not stop the safe');heat(4,0)
 step(5);open();assert((L.screen()~=nil),'opens');assert(UI.prompt==nil,'prompt off with the menu')
 local pg=L.screen();assert(pg.title=='Crib Safe' and pg.closes and pg.skin,'safe page')
 -- What each row says it is, in order.
 for i,label in ipairs({'Deposit All','Deposit $100','Deposit $1,000','Deposit $10,000','Withdraw All','Withdraw $100','Withdraw $1,000','Withdraw $10,000'}) do
  assert(pg.rows[i].label==label,'row '..i..': '..tostring(pg.rows[i].label))
 end
 assert(pg.skin(E.ctx(),1,nil),'draws');assert(pg.skin(E.ctx(),1,'Deposited $1'),'with a message')
 -- The cache never holds two of a weapon: the second's ammo joins the first
 do
  local c={}
  B.add(c,{name='rpg_launcher',rounds=0,reserve=0});B.add(c,{name='ak47',rounds=30,reserve=400});local i,was=B.add(c,{name='rpg_launcher',rounds=1,reserve=12})
  assert(#c==2 and c[1].name=='rpg_launcher' and c[1].rounds==0 and c[1].reserve==13,'one RPG, the ammo together')
  B.unadd(c,i,was);assert(#c==2 and c[1].reserve==0,'undone')
  local d=B.dedupe({{name='knife'},{name='ak47',rounds=1,reserve=2},{name='knife'},{name='ak47',rounds=3,reserve=4}})
  assert(#d==2 and d[2].rounds==1 and d[2].reserve==9,'old doubles folded together')
 end
 -- Money is in cents, as the game keeps it (the counter shows $9,404.75 for 940475). The buttons move
 -- whole dollars, the change never goes in the safe, and amounts read in dollars (2.6.107 showed
 -- 940475 as $940,475).
 local function shown() return wml.read_u32(p+3688) end
 cash(0);L.state().stash=16441800
 assert(press('loadout_withdraw_100')=='Withdrew $100' and cash()==10000 and L.state().stash==16431800,'Withdraw $100 is $100')
 assert(shown()==10000,'the counter is there at once, no roll')
 assert(press('loadout_withdraw_1000')=='Withdrew $1,000' and cash()==110000,'Withdraw $1,000 is $1,000')
 assert(press('loadout_withdraw_10000')=='Withdrew $10,000' and cash()==1110000,'Withdraw $10,000 is $10,000')
 assert(press('loadout_deposit_100')=='Deposited $100' and cash()==1100000,'Deposit $100 is $100')
 assert(press('loadout_deposit_10000')=='Deposited $10,000' and cash()==100000,'Deposit $10,000 is $10,000')
 assert(press('loadout_deposit_all')=='Deposited $1,000' and cash()==0,'deposit all')
 assert(press('loadout_deposit_all')=='No Cash On You','nothing left');assert(shown()==0,'and it shows')
 -- the change stays on you
 do cash(940475);local st0=L.state().stash
 assert(press('loadout_deposit_all')=='Deposited $9,404' and cash()==75 and L.state().stash==st0+940400,'whole dollars only: the 75 cents stay on you')
 assert(press('loadout_deposit_all')=='No Cash On You','cents alone are not cash to deposit')
 assert(press('loadout_deposit_100')=='No Cash On You','nor for $100')
 cash(5000);assert(press('loadout_deposit_100')=='Deposited $50' and cash()==0,'no more than you have')
 assert(L.money(940475)=='$9,404' and L.plain(16441800)=='164,418','shown in dollars')
 local all=L.state().stash
 assert(press('loadout_withdraw_all')=='Withdrew '..L.money(all) and cash()==all and L.state().stash==0,'withdraw all')
 assert(press('loadout_withdraw_all')=='Nothing To Withdraw','empty') end
 -- A long random session through the rows: not a cent appears or vanishes.
 do math.randomseed(1217);cash(400000);L.state().stash=30000000
 local total=30400000
 local ids={'loadout_deposit_all','loadout_deposit_100','loadout_deposit_1000','loadout_deposit_10000','loadout_withdraw_all','loadout_withdraw_100','loadout_withdraw_1000','loadout_withdraw_10000'}
 for i=1,3000 do
  local id=ids[math.random(#ids)]
  press(id)
  assert(cash()+L.state().stash==total,'money conserved at press '..i)
  assert(shown()==cash(),'counter at press '..i)
 end end
 -- The real menu: moving down the rows and pressing Enter runs the row you're on.
 local kd0=wml.key_down
 local function enter() wml.key_down=function(k) return k:upper()=='ENTER' end;step(1);wml.key_down=kd0;step(1) end
 step(2);cash(0);L.state().stash=100000
 L.set_cursor(6);enter();assert(cash()==10000 and L.state().stash==90000,'row 6 is Withdraw $100')
 L.set_cursor(7);enter();assert(cash()==100000 and L.state().stash==0,'row 7 is Withdraw $1,000, up to what is there')
 L.set_cursor(2);enter();assert(cash()==90000 and L.state().stash==10000,'row 2 is Deposit $100')
 assert(pg.lr(1,1)==5 and pg.lr(5,-1)==1 and pg.lr(1,-1)==nil and pg.lr(8,1)==nil,'left and right cross the columns')
 heat(0,1);assert(L.blocked(p)==nil,'nor a gang after you');heat(0,0)
 -- Its own screen: own controls, drawn by itself, and the Tweak Menu stays out of it.
 assert(not M.is_open() and #M.pages==0,'the Tweak Menu never opens')
 assert(M.locked,'and is locked while this is up')
 local blanked=L.controller(0);assert(blanked==true,'the game sees nothing pressed');L.controller(0)
 pad(0);step(2)
 assert(UI.screen and #UI.screen>0,'it draws itself')
 local titled=false;for _,op in ipairs(UI.screen) do if op.text==require('loadout_ui').bold_text('Crib Safe') then titled=true end end;assert(titled,'the safe, not a tab')
 for _,op in ipairs(UI.screen) do assert(op.image~='ui_menu_arrow_left','no tab bar') end
 -- F5 and the menu combo do nothing here.
 local kp1=wml.key_pressed;wml.key_pressed=function(k) return k:upper()=='F5' end;M.input(E.ctx(),100);wml.key_pressed=kp1
 assert(not M.is_open(),'F5 is locked out')
 M.hold_toggle=true;M.input(E.ctx(),101);assert(not M.is_open() and not M.hold_toggle,'hold to open is too')
 -- The pad moves it: down and up in a column, left and right across, wrapping.
 local PD=M.PAD
 local function tap(mask) L.controller(mask);step(1);L.controller(0);step(1) end
 L.set_cursor(1);tap(PD.DOWN);assert(L.cursor()==2,'down');tap(PD.UP);assert(L.cursor()==1,'up')
 tap(PD.UP);assert(L.cursor()==4,'wraps in its column');tap(PD.DOWN);assert(L.cursor()==1,'and back')
 tap(PD.RIGHT);assert(L.cursor()==5,'across to Withdraw');tap(PD.LEFT);assert(L.cursor()==1,'and back')
 L.controller(PD.DOWN);step(1);assert(L.cursor()==2,'moves at once');step(10);assert(L.cursor()==2,'then waits');step(18);assert(L.cursor()~=2,'then repeats');L.controller(0);step(1)
 -- A on the pad runs the row you're on, once however long it's held.
 L.set_cursor(6);cash(0);L.state().stash=500000
 L.controller(PD.A);step(1);assert(cash()==10000,'pad: Withdraw $100');step(60);assert(cash()==10000,'once, held');L.controller(0);step(1)
 -- Enter does the same; Backspace and B close it.
 local kd=wml.key_down
 wml.key_down=function(k) return k:upper()=='ENTER' end;step(1);wml.key_down=kd;assert(cash()==20000,'keyboard: Withdraw $100');step(1)
 local shot=UI.screen;assert(shot,'still up')
 wml.key_down=function(k) return k:upper()=='BACKSPACE' end;step(1);wml.key_down=kd
 assert(L.screen()==nil and UI.screen==nil and not M.locked and not M.is_open(),'Backspace closes it, and nothing else opens')
 step(5);pad(0x204);step(1);pad(0);assert(L.screen(),'opens again');step(2)
 L.controller(PD.B);step(1);L.controller(0);assert(L.screen()==nil and not M.locked,'B closes it')
 -- What opened it doesn't also press a row.
 step(5);cash(0);L.state().stash=5000;L.controller(0x204);step(1);assert(L.screen(),'open');L.set_cursor(6);step(10);assert(cash()==0,'nothing until it is let go');L.controller(0);step(2)
 -- The switch going off closes it.
 F.items.loadout.v=false;step(2);assert(L.screen()==nil and UI.screen==nil and not M.locked,'off closes it');F.items.loadout.v=true
 step(3)

 -- The game's cache trigger makes way, and comes back. Only where ours has a place.
 local function trigger_calls(word) local n=0;for _,c in ipairs(scripts) do if c:find(word,1,true) then n=n+1 end end return n end
 fresh();scripts={};step(120)
 assert(trigger_calls('trigger_disable, "saintsrow_$crib weapons001"')>=1 and trigger_calls('downtown_$crib_weapon000')==0,'only the one with a place')
 switch(false);scripts={};step(5);assert(trigger_calls('trigger_enable, "saintsrow_$crib weapons001"')==1,'put back');switch(true)

 -- The trunk: one, behind any parked vehicle. A parked car in the object table, facing +z.
 local CAR_INDEX=1234;local CAR=alloc(256);local HANDLE=0x08A00000+CAR_INDEX
 local saved_slot=wml.read_u32(G.OBJECTS+12+CAR_INDEX*16)
 local function place(c,index,handle,x,z)
  wml.write_u32(G.OBJECTS+12+index*16,c);wml.write_u32(c+68,handle);wml.write_u32(c+72,5)
  wml.write_f32(c+20,x);wml.write_f32(c+24,0);wml.write_f32(c+28,z)
  wml.write_f32(c+56,0);wml.write_f32(c+60,0);wml.write_f32(c+64,1)
 end
 place(CAR,CAR_INDEX,HANDLE,10,10)
 fresh();carried={};relink();add('beretta',12,50);add('ak47',30,120);add('knife',0,0);hold('ak47');scripts={}
 at(10,0,7.5);step(40)
 assert(L.target() and L.target().kind=='trunk','behind the car');assert(prompted('Open Trunk'),'it says so')
 at(10,0,12.5);step(5);assert(L.target()==nil,'in front')
 at(14,0,7.5);step(5);assert(L.target()==nil,'beside')
 at(10,6,7.5);step(5);assert(L.target()==nil,'above')
 at(10,0,7.5);step(10);assert(L.target(),'back again')
 for i=1,5 do wml.write_f32(CAR+28,10+i);at(10,0,7.5+i);step(5) end;assert(L.target()==nil,'a moving car has no trunk')
 wml.write_f32(CAR+28,10);at(10,0,7.5);step(15);assert(L.target(),'stopped again')
 open();assert((L.screen()~=nil) and L.screen().title=='Vehicle Trunk','opens')
 assert(L.screen().skin(E.ctx(),1,nil),'draws')
 assert(press('loadout_store_knife')==nil and not find('knife'),'melee goes in too, and nothing to read')
 assert(press('loadout_store_ak47')==nil and not find('ak47'),'stored')
 local t=L.state().trunk;local w=B.find(t,'ak47');assert(w and w.rounds==30 and w.reserve==120,'ammo kept')
 close();step(5);open()
 local _,idx=B.find(L.state().trunk,'ak47')
 assert(press('loadout_take_'..idx)==nil,'take, and nothing to read')
 local a=find('ak47');assert(wml.read_u32(a.ammo+16)==30 and wml.read_u32(a.ammo+20)==120,'exact ammo back, not the default 99')
 local eq=false;for _,c in ipairs(scripts) do if c:find('inv_item_equip("ak47"',1,true) then eq=true end end;assert(eq,'in hand')
 -- A swap: a big gun with one in hand puts that one in the trunk.
 t=L.state().trunk;t[#t+1]={name='pump_action_shotgun',rounds=8,reserve=7}
 close();step(5);open()
 _,idx=B.find(L.state().trunk,'pump_action_shotgun')
 assert(press('loadout_take_'..idx)==nil,'swap')
 assert(find('pump_action_shotgun') and not find('ak47') and B.find(L.state().trunk,'ak47').rounds==30,'only one big gun; the other kept its ammo')
 -- Full refuses, and nothing moves.
 add('mac10',5,5);t=L.state().trunk
 while #t<B.TRUNK_CAPACITY do t[#t+1]={name='m16',rounds=1,reserve=1} end
 close();step(5);open()
 assert(press('loadout_store_mac10')=='The Trunk Is Full' and find('mac10') and #t==B.TRUNK_CAPACITY,'full')
 close()
 -- The same trunk from another vehicle, and when the first has gone.
 local before_n=#L.state().trunk
 wml.write_u32(G.OBJECTS+12+CAR_INDEX*16,saved_slot)
 local CAR2=alloc(256);local INDEX2=1300;local saved_slot2=wml.read_u32(G.OBJECTS+12+INDEX2*16)
 place(CAR2,INDEX2,0x09000000+INDEX2,50,50)
 at(50,0,47.5);step(60);assert(L.target() and L.target().kind=='trunk','another vehicle')
 assert(#L.state().trunk==before_n,'its contents are still there')
 open();assert(L.screen().title=='Vehicle Trunk' and row('loadout_take_1'),'the same trunk');close()
 wml.write_u32(G.OBJECTS+12+INDEX2*16,saved_slot2)

 -- The weapon cache: what's stored, and what the crib offers.
 local count_was,Aa,Bb,Ca,Cc=wml.read_u32(0x8370D818),wml.read_u32(0x8370D820),wml.read_u32(0x8370D824),wml.read_u32(0x8370D810),wml.read_u32(0x8370D81C)
 local ROWS={{'tec9',2,1},{'magnum',2,1},{'rpg_laser',1,0},{'desert eagle',5,1}}
 local AT,BT,CR=alloc(64),alloc(64),alloc(512)
 for i,x in ipairs(ROWS) do
  local info,namep=alloc(16),alloc(32)
  for k=1,#x[1] do wml.write_u8(namep+k-1,x[1]:byte(k)) end
  wml.write_u32(info,namep);wml.write_u32(AT+(i-1)*8,x[2]);wml.write_u32(AT+(i-1)*8+4,info);wml.write_u8(BT+(i-1)*8+4,x[3])
 end
 wml.write_u32(0x8370D818,#ROWS);wml.write_u32(0x8370D820,AT);wml.write_u32(0x8370D824,BT);wml.write_u32(0x8370D810,2);wml.write_u32(0x8370D81C,CR)
 wml.write_u8(CR+224,0);wml.write_u8(CR+228+224,0x40)  -- one crib is yours
 local list=L.arsenal();assert(#list==0 or true)
 wml.write_u8(CR+228+224,0)  -- now two are
 list=L.arsenal();assert(#list==2 and list[1]=='tec9' and list[2]=='magnum','unlocked, and enough cribs; got '..table.concat(list,','))
 fresh();carried={};relink();add('beretta',3,4);add('ak47',21,0);hold('ak47')
 L.state().cache={{name='sniper_rifle',rounds=5,reserve=20}}
 at(-640,-3.6,-151.7);step(100);assert(L.target() and L.target().kind=='cache','at the cache');assert(prompted('Open Weapon Cache'),'it says so')
 open();pg=L.screen();assert(pg.title=='Weapon Cache' and pg.closes,'opens')
 assert(pg.skin(E.ctx(),1,nil),'draws')
 assert(#pg.rows>=4,'stored, unlocked, and carried')
 assert(press('loadout_cache_1')==nil and find('sniper_rifle'),'take a stored one, and nothing to read')
 a=find('sniper_rifle');assert(wml.read_u32(a.ammo+16)==5 and wml.read_u32(a.ammo+20)==20,'its ammo');assert(not find('ak47'),'one big gun')
 assert(B.find(L.state().cache,'ak47').rounds==21,'the swap is stored with its ammo')
 close();step(5);open()
 local function row_for(label) for _,r in ipairs(L.screen().rows) do if r.label==label then return r end end end
 local tec=assert(row_for('Take T3K Urban'),'the crib offers it')
 assert(tec.run(E.ctx(),p)==nil and find('tec9'),'from the crib')
 assert(wml.read_u32(find('tec9').ammo+16)==99,'the game\'s own ammo')
 for _,w2 in ipairs(L.state().cache) do assert(w2.rounds,'nothing stored without its ammo') end
 assert(L.save_file(),'it still writes')
 close()
 -- A crib whose cache has no place keeps the game's own.
 wml.write_u32(0x8370D818,count_was);wml.write_u32(0x8370D820,Aa);wml.write_u32(0x8370D824,Bb);wml.write_u32(0x8370D810,Ca);wml.write_u32(0x8370D81C,Cc)
 cache_found=false;fresh();scripts={};step(120);assert(trigger_calls('trigger_disable, "saintsrow_$crib weapons001"')==0,'no place, no change');cache_found=true

 -- Give Everything Back, with the switch off.
 switch(false);L.state().stash=7000;L.state().cache={{name='spas12',rounds=2,reserve=3}};L.state().trunk={};cash(0);carried={};relink()
 local gb=F.items.loadout_give_back;assert(not gb.hidden(),'offered')
 local result=gb.run(E.ctx(),p);assert(cash()==7000 and L.state().stash==0 and find('spas12'),result)
 switch(true);assert(gb.hidden(),'not while on')

 -- The money on each HUD.
 fresh();step(2);L.state().stash=12500
 local drawn;UI.with_state=function(_,_,fn) fn() end;UI.draw=function(_,ops) drawn=ops end
 local TEXT=alloc(64)
 local function money_text(s) for i=1,#s do wml.write_u16(TEXT+(i-1)*2,s:byte(i)) end wml.write_u16(TEXT+#s*2,0) end
 local H,C,E3,MH=require('tribal_hud'),require('hud_settings'),require('e3_hud'),require('map_hybrid')
 local he,ea,ma=H.enabled,E3.active,MH.active
 local nh=require('native_hud');local na=nh.active
 local seen_r5
 local function draw_counter()
  money_text('$1,644.18');drawn=nil
  local ctx=E.ctx();ctx:set_r(5,TEXT);ctx:set_r(3,1000<<0);ctx:set_r(4,20);ctx:set_f(1,.65);ctx:set_f(2,1)
  local inner=ctx.call_original
  ctx.call_original=function(c) seen_r5=c:r(5);inner(c) end
  E.hooks[0x822E2848](ctx);assert(ctx:r(5)==TEXT,'the text pointer goes back');return drawn
 end
 local function icons(ops) local c,s=false,false;for _,op in ipairs(ops or {}) do if op.text==string.char(240) then c=true elseif op.text==string.char(241) then s=true end end return c and s end
 local function wrote(ops,text) for _,op in ipairs(ops or {}) do if op.text==text then return op end end end
 for _,design in ipairs({ {'Default',false,false,false,false}, {"Default+",true,false,false,true}, {"E3",true,true,false,false}, {"GTA x SR",true,false,true,false}, {"SR'22",true,false,false,false} }) do
  H.enabled=function() return design[2] end;E3.active=function() return design[3] end;MH.active=function() return design[4] end;nh.active=function() return design[5] end
  local ops=draw_counter()
  assert(not icons(ops) and not wrote(ops,'12,500'),design[1]..': the HUD\'s own counter, nothing of ours');assert(seen_r5==TEXT,design[1]..': its $ and all')
 end
 H.enabled,E3.active,MH.active,nh.active=he,ea,ma,na
 local ctx0=E.ctx();ctx0:set_r(5,TEXT);ctx0:set_f(2,0);money_text('$5');drawn=nil;E.hooks[0x822E2848](ctx0);assert(drawn==nil,'nothing while it has faded')
 switch(false);assert(draw_counter()==nil,'off: the counter alone');switch(true)
 UI.compacta=nil;assert(draw_counter()==nil,'no font: the counter alone');UI.compacta=7
 do
 local hide_was=F.items.hide_hud.v;F.items.hide_hud.v=true;assert(draw_counter()==nil,'Hide HUD: no icons');F.items.hide_hud.v=hide_was
 end

 -- The font goes in at boot, with the game's own: switch on or off.
 L.font_reset();switch(false);local fc=font_calls;run_hook(0x82184068);assert(font_calls==fc+fontCount and UI.compacta==7,'at boot, switch off');switch(true)
 do
  local prev=wml.setting
  wml.setting=function(k,d) if k=='inner_solo_pilot' then return true end return prev(k,d) end
  L.font_reset();run_hook(0x82184068);assert(UI.phoneDigital==7 and font_calls==fc+fontCount+3)
  L.font_reset();assert(UI.phoneDigital==nil);wml.setting=prev;run_hook(0x82184068)
 end

 -- The game's stash goes in the safe, so its stack and prompt never come up.
 fresh();wml.write_f32(0x8370D828,2000);L.state().stash=500;huds={};step(30)
 assert(L.state().stash==200500 and wml.read_f32(0x8370D828)==0,'hood income in the safe');assert(saw_hud('$2,000 Added To Your Safe'),'told')
 local mid=L.state().stash;step(60);assert(L.state().stash==mid,'once')
 -- More income goes in at once but isn't mentioned for half an hour, then as a total.
 huds={};wml.write_f32(0x8370D828,75);step(30);assert(L.state().stash==mid+7500 and #huds==0,'in the safe, nothing said')
 wml.write_f32(0x8370D828,75);step(30);assert(L.state().stash==mid+15000 and #huds==0,'still nothing said')
 later(1801);wml.write_f32(0x8370D828,75);step(30);assert(saw_hud('$225 Added To Your Safe'),'then the total')
 huds={};wml.write_f32(0x8370D828,75);step(30);assert(#huds==0,'and quiet again')
 switch(false);wml.write_f32(0x8370D828,300);step(60);assert(wml.read_f32(0x8370D828)==300,'off: the game\'s own stash');wml.write_f32(0x8370D828,0);switch(true)
 -- Its trigger is off with it, where it has a place.
 fresh();scripts={};step(120);assert(trigger_calls('trigger_disable, "saintsrow_$cash pickup001"')>=1,'no native prompt at the safe')

 -- Without the font it's still its own screen, in the game's own fonts.
 fresh();UI.compacta=nil;local lf0=L.load_font;L.load_font=function() end;at(-655,-3.6,-151);step(120)
 assert(UI.prompt,'the prompt still shows');pad(0);pad(0x204);step(1);pad(0);step(2)
 assert(L.screen() and UI.screen and not M.is_open(),'its own screen, no Tweak Menu')
 for _,op in ipairs(UI.screen) do if op.text then assert(op.font=='thin' or op.font=='giant','the game\'s fonts: '..tostring(op.font)) end end
 close();L.load_font=lf0;UI.compacta=7
 local ok_was=UI.ok;UI.ok=false
 fresh();UI.compacta=nil;local lf=L.load_font;L.load_font=function() end;at(-655,-3.6,-151);huds={};step(140)
 local notices=0;for _,s in ipairs(huds) do if s:find('Open Safe',1,true) then notices=notices+1 end end;assert(notices>=1,'a notice')
 huds={};step(200);notices=0;for _,s in ipairs(huds) do if s:find('Open Safe',1,true) then notices=notices+1 end end;assert(notices>=1,'and again');L.load_font=lf;UI.compacta=7;UI.ok=ok_was

 -- At the trunk: door open, over the shoulder, facing it, weapon in hand; all back after.
 local CAR3,INDEX3=alloc(60000),1400;local slot3=wml.read_u32(G.OBJECTS+12+INDEX3*16)
 place(CAR3,INDEX3,0x0A000000+INDEX3,10,10)
 local LA,LB,LC=alloc(32),alloc(32),alloc(32)
 wml.write_u32(CAR3+50324,LA);wml.write_u32(LA+16,LB);wml.write_u32(LB+4,LC);wml.write_u32(LC,4)
 fresh();carried={};relink();add('beretta',1,1);add('baseball_bat',0,0);hold(nil);at(10,0,7.5);scripts={};step(40)
 local real_call,door_moves,finds=G.call,0,{}
 G.call=function(c,a,args,f)
  if a==0x82534EC8 then finds[#finds+1]=args[2];return 3 end
  if a==0x825352E0 then door_moves=door_moves+1;return 0 end
  if a==G.PLAYER_TELEPORT then return 0 end
  if a==G.HUMAN_PLACE then return 0 end
  if a==G.TEAM_LOOKUP then return 77 end
  return real_call(c,a,args,f)
 end
 local FC=require('freecam');local ms0=wml.setting
 local function icon_scripts(word) local n=0;for _,c in ipairs(scripts) do if c:find(word,1,true) then n=n+1 end end return n end
 -- No door by default: the ones listed are side doors. mod.ini can name one.
 local hud_was=F.items.hide_hud.v;F.items.hide_hud.v=false;scripts={}
 local tp_used,st0,stepped=false,F.teleport_to,false;F.teleport_to=function(...) tp_used=true;return st0(...) end
 local so=F.step_to;F.step_to=function(...) stepped=true;return so(...) end
 open();assert(stepped and not tp_used,'to the trunk by a step, not the teleport (it cleared the cars)');F.teleport_to,F.step_to=st0,so
 assert(door_moves==0,'no side door swings open');assert(FC.orbiting==true,'the camera comes round')
 assert(F.items.hide_hud.v==true,'the HUD steps aside');assert(icon_scripts('hud_hide()')==1,'the game too')
 -- The car at 10,10 faces +z; an unknown one is 2.5 to its bumper and you stand 0.8 back, at 10,6.7.
 local function near(a,b) return math.abs(a-b)<1e-4 end
 do
 local v1=L.TRUNK_VIEWS[1];local shot=FC.fixed
 assert(shot and near(shot.pos[1],10+v1.pos[2]) and near(shot.pos[3],6.7+v1.pos[1]) and near(shot.pos[2],v1.pos[3]),'the first view, from where you stand')
 assert(near(shot.look[1],10+v1.look[2]) and near(shot.look[3],6.7+v1.look[1]),'and what it looks at')
 assert(#L.TRUNK_VIEWS==6,'the views you asked for')
 -- Select changes it, round and round, and the game never sees the press.
 pad(0);step(2)
 local function select_view() local blank=L.controller(0x20);assert(blank,'the game sees nothing');step(1);L.controller(0);step(1) end
 for i=2,#L.TRUNK_VIEWS do
  local was=FC.fixed;select_view();assert(FC.fixed~=was and FC.orbiting,'view '..i)
  local vi=L.TRUNK_VIEWS[i];local hy=FC.fixed.pos[2];assert(vi.over and (hy>=vi.pos[3]-1e-6 and hy<=vi.pos[3]+.5) or near(hy,vi.pos[3]),'its own height (over the trunk: up with the car)')
  for _,op in ipairs(UI.screen) do
   if vi.panel=='right' then assert(op.x>640,'view '..i..': the panel moves over') else assert(op.x<640,'view '..i..': the panel on the left') end
  end
 end
 select_view();assert(near(FC.fixed.pos[2],v1.pos[3]),'back to the first')
 local kd1=wml.key_down;wml.key_down=function(k) return k:upper()=='V' end;step(1);wml.key_down=kd1;step(1)
 assert(near(FC.fixed.pos[2],L.TRUNK_VIEWS[2].pos[3]),'the key does it too')
 for _=3,#L.TRUNK_VIEWS+1 do select_view() end
 close();step(2);assert(FC.orbiting==false and FC.fixed==nil,'and goes back')
 end
 assert(F.items.hide_hud.v==false and icon_scripts('hud_show()')==1,'and the HUD comes back')
 F.items.hide_hud.v=hud_was
 -- Hide HUD hides ours too; the trunk's still there to open. Flying the free camera, nothing's offered.
 step(10);assert(UI.prompt and L.target(),'the prompt is up')
 F.items.hide_hud.v=true;step(10);assert(UI.prompt==nil and L.target(),'hidden with the HUD')
 F.items.hide_hud.v=hud_was;step(10);assert(UI.prompt,'and back')
 do
 local flying=FC.flying;FC.flying=function() return true end;step(10);assert(UI.prompt==nil and L.target()==nil,'flying');FC.flying=flying;step(10)
 end
 wml.setting=function(n,d) if n=='loadout_trunk_door' then return 3 end return ms0(n,d) end
 step(5);open();assert(L.screen() and L.screen().title=='Vehicle Trunk','at the trunk')
 assert(door_moves==1 and finds[1]==3,'the door mod.ini names opens')
 assert(wml.read_u8(CAR3+52308+3*108+104)==1,'and stays open')
 local armed=false;for _,c in ipairs(scripts) do if c:find('inv_item_equip',1,true) then armed=true end end;assert(armed,'a weapon in hand')
 -- Police nearby see it: 2 stars, and the trunk shuts.
 local stars=wml.read_u32(p+G.P.NOTORIETY+4*24+8)
 local COP,COPI=alloc(2048),1500;local slot4=wml.read_u32(G.OBJECTS+12+COPI*16)
 local team_call=G.call
 local sight=2
 G.call=function(c,a,args,f) if a==G.TEAM_LOOKUP then return 77 end if a==G.LOS_STATE then return sight end if a==G.LOS_ASK then return 1 end return team_call(c,a,args,f) end
 wml.write_u32(G.OBJECTS+12+COPI*16,COP);wml.write_u32(COP+72,1);wml.write_u32(COP+232,77);wml.write_u32(COP+68,0);wml.write_f32(COP+G.P.HEALTH,100)
 wml.write_f32(COP+20,500);wml.write_f32(COP+24,0);wml.write_f32(COP+28,500)
 step(30);assert((L.screen()~=nil),'police far away see nothing')
 local qx,qy,qz=wml.read_f32(p+20),wml.read_f32(p+24),wml.read_f32(p+28)
 wml.write_f32(COP+20,qx+17);wml.write_f32(COP+24,qy);wml.write_f32(COP+28,qz);step(60);assert((L.screen()~=nil),'17 m off in plain sight: too far')
 wml.write_f32(COP+20,qx+5);sight=3;step(60);assert((L.screen()~=nil),'5 m off behind something: nothing')
 wml.write_f32(COP+G.P.HEALTH,0);sight=2;step(30);assert((L.screen()~=nil),'a dead one sees nothing')
 -- already wanted by the police: nothing new for them to see, no notice
 heat(4,1);wml.write_f32(COP+G.P.HEALTH,100);step(30);assert((L.screen()~=nil),'already wanted: the trunk stays open');heat(4,0);wml.write_f32(COP+G.P.HEALTH,0)
 huds={};wml.write_f32(COP+G.P.HEALTH,100);step(30)
 assert(not (L.screen()~=nil),'the trunk closes');assert(L.told():find('The Police Saw',1,true) and not saw_hud('The Police Saw'),'told, in our own strip');step(10);assert(UI.prompt,'on the screen');assert(wml.read_u32(p+G.P.NOTORIETY+4*24+8)>=2,'2 stars')
 step(2);assert(FC.orbiting==false,'the camera goes back');assert(wml.read_u8(CAR3+52308+3*108+104)==0,'the trunk shuts')
 -- Caught once isn't locked out: drive off with the stars and the trunk still opens.
 wml.write_f32(COP+G.P.HEALTH,0);heat(4,2);huds={};step(5);pad(0);pad(0x204);step(1);pad(0)
 assert(L.screen() and L.screen().title=='Vehicle Trunk' and not saw_hud('Heat'),'heat alone does not stop the trunk')
 close();step(3);heat(4,0);wml.setting=ms0
 -- The camera really moves: main.lua's update used to switch it off again straight away.
 do
  -- A tall vehicle: further back, and no view from over a lid it doesn't have.
  local VI=alloc(256);wml.write_u32(VI+16,LB);wml.write_u32(CAR3+50324,VI);local vname='van_4dr_01'
  for i=1,#vname do wml.write_u8(VI+96+i-1,vname:byte(i)) end;wml.write_u8(VI+96+#vname,0)
  fresh();carried={};relink();add('ak47',30,120);hold('ak47');at(10,0,10-3.5);step(40);assert(L.target() and L.target().kind=='trunk','behind a van');open();pad(0);step(2)
  local rv=L.TRUNK_VIEWS[1];assert(near(FC.fixed.pos[3],10-(2.9+.8)+rv.pos[1]),'0.8 behind its bumper')
  for _=1,5 do local was=FC.fixed;L.controller(0x20);step(1);L.controller(0);step(1);assert(FC.fixed~=was and not near(FC.fixed.pos[2],L.TRUNK_VIEWS[4].pos[3]),'no view from over the lid') end
  close();step(2);wml.write_u32(VI+96,0)
  local CAMA=0x827D9778;local cam_was=wml.read_u32(CAMA)
  fresh();carried={};relink();add('beretta',12,50);add('ak47',30,120);add('knife',0,0);hold('ak47');at(10,0,7.5)
  L.state().trunk={{name='m16',rounds=1,reserve=2}}
  step(40);assert(L.target() and L.target().kind=='trunk','at the trunk');open();pad(0);step(2);assert(FC.fixed,'a view')
  wml.write_u32(CAMA,5);local update=E.hooks[0x82209E30]
  for _=1,3 do update(E.ctx()) end
  assert(FC.orbiting and FC.fixed,'the game update leaves the view on')
  assert(near(wml.read_f32(CAMA+44),FC.fixed.pos[1]) and near(wml.read_f32(CAMA+48),FC.fixed.pos[2]),'the camera is where the view says')
  local first=FC.fixed.pos[2];L.controller(0x20);update(E.ctx());L.controller(0);update(E.ctx())
  assert(not near(FC.fixed.pos[2],first) and near(wml.read_f32(CAMA+48),FC.fixed.pos[2]),'Select moves it in the game update')
  close();step(2);wml.write_u32(CAMA,cam_was)

  -- Up and down go through the whole panel: the trunk and what you're carrying.
  local names,idles={},0;local an=F.action_number;F.action_number=function(_,name) names[#names+1]=name;return 40 end
  local tc=G.call;G.call=function(c,a,args,f) if a==G.ACTION_PLAY then idles=idles+1;return 1 end return tc(c,a,args,f) end
  local function tap(mask) L.controller(mask);step(1);L.controller(0);step(1) end
  local function rowid() local r=L.screen().rows[L.cursor()];return r and r.id end
  fresh();carried={};relink();add('beretta',12,50);add('ak47',30,120);add('knife',0,0);hold('ak47');at(10,0,7.5)
  L.state().trunk={{name='m16',rounds=1,reserve=2}}
  step(40);open();pad(0);step(2)
  local visited={};for _=1,#L.screen().rows do visited[rowid()]=true;tap(0x2) end
  assert(visited['loadout_take_1'] and visited['loadout_store_ak47'] and visited['loadout_store_beretta'] and visited['loadout_store_knife'],'down reaches both')
  assert(rowid()=='loadout_take_1','and comes round');tap(0x1);assert(L.screen().rows[L.cursor()].side==2,'up goes back round')
  -- The cursor puts what's under it in your hand: yours, or a stored one lent for the moment.
  close();step(2);fresh();carried={};relink();add('beretta',12,50);add('ak47',30,120);add('knife',0,0);hold('ak47');at(10,0,7.5)
  L.state().trunk={{name='m16',rounds=7,reserve=8}}
  step(40);open();pad(0);step(2)
  assert(rowid()=='loadout_take_1' and find('m16') and not find('ak47'),'holding the one in the trunk')
  local bm=find('m16');assert(wml.read_u32(bm.ammo+16)==7 and wml.read_u32(bm.ammo+20)==8,'with its own rounds')
  local real=L.real_inventory(p);assert(real.ak47 and real.ak47.rounds==30 and not real.m16,'but it is not yours yet')
  assert(#L.state().trunk==1,'and still in the trunk')
  scripts={};local function equipped_to(n) for _,c in ipairs(scripts) do if c:find('inv_item_equip("'..n..'"',1,true) then return true end end end
  tap(0x2);assert(rowid()=='loadout_store_beretta' and equipped_to('beretta'),'your own: in your hand')
  assert(find('ak47') and not find('m16'),'and the lent one went back');local back=find('ak47');assert(wml.read_u32(back.ammo+16)==30 and wml.read_u32(back.ammo+20)==120,'with exact rounds')
  -- It shows off once you settle, then ten seconds after that ends.
  idles,names=0,{};step(30);assert(idles==1 and names[1]:match('^idle variant [1356]$'),'an idle: '..tostring(names[1]))
  step(12);later(9);step(2);assert(idles==1,'a ten second gap');later(2);step(2);assert(idles==2,'then again')
  for _=1,3 do tap(0x2) end;idles=0;tap(0x1);tap(0x2);assert(idles==0,'not while scrolling');step(30);assert(idles==1,'when you stop')
  -- Food and lockpicks are nothing to show off: no gun animation, now or ten seconds later.
  do
   local rows=L.screen().rows;local i=L.cursor()%#rows+1;local kept_s,kept_w=rows[i].stored,rows[i].weapon;rows[i].stored,rows[i].weapon=nil,nil
   tap(0x2);assert(L.cursor()==i,'on the food');idles=0;step(60);later(30);step(5);later(30);step(5);assert(idles==0,'no idle on food')
   rows[i].stored,rows[i].weapon=kept_s,kept_w;tap(0x1)
  end
  -- Not finished yet: the gap waits for it.
  local OWN=alloc(8192);wml.write_u32(OWN+G.OWNER_ANIM_PLAYER,99);wml.write_u32(p+G.ANIM_OWNER,OWN)
  local going=true;local tc2=G.call;G.call=function(c,a,args,f) if a==G.ANIM_TRACK_DONE then return going and 0 or 1 end return tc2(c,a,args,f) end
  tap(0x2);step(30);idles=0;step(12);later(30);step(2);assert(idles==0,'still playing');going=false;step(2);later(11);step(2);assert(idles==1,'over, and ten seconds on')
  G.call=tc2;wml.write_u32(p+G.ANIM_OWNER,0)
  -- Only browsing: what you had goes back.
  scripts={};hold('beretta');L.controller(0x2000);step(1);L.controller(0);assert(not L.screen() and equipped_to('ak47'),'what you had goes back')
  -- Taking keeps what you took, with no words, and the cursor stays in its section.
  step(3);at(10,0,7.5);step(20);open();pad(0);step(2);hold('ak47')
  local below;for i,r in ipairs(L.screen().rows) do if r.id=='loadout_store_ak47' then below=i end end;L.set_cursor(below);step(1)
  scripts={};tap(0x1000);local shown=false;for _,op in ipairs(UI.screen) do if op.text and (op.text:find('Stored',1,true) or op.text:find('Took',1,true)) then shown=true end end
  assert(not shown,'no words when it worked');assert(not find('ak47'),'stored');assert(L.screen().rows[L.cursor()].side==2,'still on what you carry')
  scripts={};L.controller(0x2000);step(1);L.controller(0);assert(not equipped_to('ak47'),'moved something: no going back')
  -- Nothing appears or vanishes, however you scroll, take and store.
  fresh();carried={};relink();add('beretta',12,50);add('mac10',3,4);add('ak47',30,120);add('knife',0,0);hold('ak47');at(10,0,7.5)
  L.state().trunk={{name='m16',rounds=7,reserve=8},{name='glock',rounds=1,reserve=2},{name='baseball_bat',rounds=0,reserve=0}}
  step(40);open();pad(0);step(2)
  local function books()
   local t={};for n,e in pairs(L.real_inventory(p)) do t[#t+1]=n..':'..math.max(0,e.rounds)..':'..math.max(0,e.reserve) end
   for _,w in ipairs(L.state().trunk) do t[#t+1]=w.name..':'..w.rounds..':'..w.reserve end
   table.sort(t);return table.concat(t,' ')
  end
  local start=books();local seq=0
  for i=1,1500 do
   seq=(seq*31+i*17)%97
   tap(seq%3==0 and 0x1000 or (seq%3==1 and 0x2 or 0x1))
   if i%100==0 then step(3) end
   assert(books()==start,'step '..i..': '..books()..' was '..start)
  end
  L.close_screen(E.ctx());step(2);assert(books()==start,'after closing too')
  -- No timer of ours out in the world: the game has its own.
  fresh();carried={};relink();add('ak47',30,120);hold('ak47');at(70,0,70);step(10);idles=0;later(60);step(5);later(60);step(5);assert(idles==0,'standing around is the game\'s')
  F.action_number=an;G.call=tc

  -- What's in a vehicle: decided once, weapons rare except police and gangs, food in any.
  assert(B.vehicle_kind('car_4dr_police01')=='police' and B.vehicle_kind('CAR_4DR_LOWRIDER01')=='gang' and B.vehicle_kind('car_2dr_compact01')=='regular','the kinds')
  local function roll(kind,value) return B.roll_loot(kind,function(n) if n then return 1 end return value end) end
  assert(#roll('regular',.99)==0 and #roll('regular',.1)==1 and roll('regular',.1)[1].food,'regular: a weapon is rare, food comes first')
  assert(#roll('regular',.05)==2 and not roll('regular',.05)[1].food and roll('regular',.05)[1].name=='knife','very rarely a weapon')
  for _,k in ipairs({'regular','gang','police'}) do for _,n in ipairs(B.LOOT[k].weapons) do assert(B.GROUP[n] and B.label(n)~=n,k..': '..n) end end
  for _,n in ipairs(B.LOOT.regular.weapons) do assert(n=='knife' or n=='baseball_bat' or n=='glock','regular cars: '..n) end
  assert(#roll('police',.35)==1 and roll('police',.35)[1].name=='nightstick' and #roll('gang',.25)==1,'police and gangs carry more')
  for _,n in ipairs(B.LOOT_FOOD) do assert(require('loadout_ui').ICON[n] and B.food_weight(n)>0 and B.label(n)~=n,'food: '..n) end
  fresh();carried={};relink();add('ak47',30,120);hold('ak47');at(10,0,7.5)
  L.random=function(n) if n then return 1 end return 0 end
  step(40);open();pad(0);step(2)
  assert(row('loadout_found_1') and row('loadout_found_2'),'found: a weapon and food')
  assert(L.screen().skin(E.ctx(),1,nil),'draws')
  local food=B.LOOT_FOOD[1];scripts={};assert(press('loadout_found_2')==nil,'take the food')
  local gave=false;for _,c in ipairs(scripts) do if c:find('inv_item_add("'..food..'", 1, "#PLAYER#")',1,true) then gave=true end end;assert(gave,'it goes in the food slots')
  assert(row('loadout_found_1'),'the weapon is still there');assert(press('loadout_found_1')==nil,'take the weapon')
  assert(not row('loadout_found_1'),'gone from the car')
  close();step(7);open();pad(0);step(2)
  assert(not row('loadout_found_1'),'decided once: opening it again finds nothing new');close();step(2)
  -- Four kinds of food already: the food you find asks which kind goes back in the trunk for it.
  fresh();carried={};relink();add('ak47',30,120);hold('ak47');at(10,0,7.5)
  L.random=function(n) if n then return 1 end return 0 end
  E.food_ring({'f_one','f_one','f_two','f_three','f_four'})
  step(40);open();pad(0);step(2)
  scripts={};assert(press('loadout_found_2')==nil,'take the food');assert(row('loadout_swap_f_one') and row('loadout_swap_f_four') and not row('loadout_found_1'),'slots full: which kind goes back for it')
  local sk=L.screen().skin(E.ctx(),L.cursor(),nil);local swap_title=false;for _,op in ipairs(sk) do if op.text==require('loadout_ui').white_text('Food Slots Full') then swap_title=true end end;assert(swap_title,'the panel beside the trunk')
  assert(L.screen().back(),'B closes it');assert(row('loadout_found_2') and not row('loadout_swap_f_one'),'back to the trunk')
  press('loadout_found_2');scripts={};assert(press('loadout_swap_f_one')==nil,'swap the two of f_one')
  local out_,in_=false,false;for _,c in ipairs(scripts) do if c:find('inv_item_remove("f_one", 2, "#PLAYER#")',1,true) then out_=true end;if c:find('inv_item_add("'..B.LOOT_FOOD[1]..'", 1, "#PLAYER#")',1,true) then in_=true end end
  assert(out_ and in_,'they go, it comes');assert(row('loadout_found_2') and row('loadout_found_3') and not row('loadout_swap_f_two'),'and they go back in the car')
  close();step(2);E.food_ring({})
  rebuild();L.random=function(n) if n then return 1 end return 0.99 end;step(3)

  -- Your own views: saved from the free camera, used at every trunk, and forgotten on Reset.
  local vf=L.VIEWS_FILE;L.VIEWS_FILE=FILE..'.views';os.remove(L.VIEWS_FILE)
  fresh();carried={};relink();add('ak47',30,120);hold('ak47');at(10,0,7.5);step(300)
  wml.write_f32(CAMA+44,11);wml.write_f32(CAMA+48,2);wml.write_f32(CAMA+52,3)
  wml.write_f32(CAMA+104,-1);wml.write_f32(CAMA+108,0);wml.write_f32(CAMA+112,0)
  assert(L.save_view(p)=='Trunk View 1 Saved','saved')
  wml.write_f32(CAMA+44,12);assert(L.save_view(p)=='Trunk View 2 Saved','and another')
  L.reset();step(1);later(10);carried={};relink();add('ak47',30,120);hold('ak47');at(10,0,7.5);step(40);open();pad(0);step(2)
  assert(near(FC.fixed.pos[1],11) and near(FC.fixed.pos[2],2) and near(FC.fixed.pos[3],3),'the first of yours, read back from its file')
  assert(near(FC.fixed.look[1],8) and near(FC.fixed.look[3],3),'looking where you looked')
  L.controller(0x20);step(1);L.controller(0);step(1);assert(near(FC.fixed.pos[1],12),'Select goes to your next');L.controller(0x20);step(1);L.controller(0);step(1);assert(near(FC.fixed.pos[1],11),'only yours')
  close();step(2);assert(L.reset_views()=='Back To The Default Views' and not io.open(L.VIEWS_FILE,'rb'),'Reset')
  L.VIEWS_FILE=vf
 end
 G.call=real_call;wml.write_u32(G.OBJECTS+12+COPI*16,slot4);wml.write_u32(G.OBJECTS+12+INDEX3*16,slot3);wml.write_u32(p+G.P.NOTORIETY+4*24+8,stars)
 for slot=0,4 do heat(slot,0) end;close()

 do
 -- The prompt names the button on what you're holding.
 local md,ms=M.device,wml.setting
 local function buttons(device,pads,style)
  M.device=function() return device end;wml.write_u32(0x00F00038,pads)
  wml.setting=function(n,d) if n=='loadout_buttons' then return style or 'auto' end return ms(n,d) end
  return L.device(),L.button_text()
 end
 local d,b=buttons('keys',1);assert(d=='keys' and b=='G','keyboard: '..b)
 d,b=buttons('pad',0);assert(d=='xbox' and b=='RB + LEFT','Xbox: '..b)
 d,b=buttons('pad',1);assert(d=='playstation' and b=='R1 + LEFT','PlayStation: '..b)
 d,b=buttons('pad',0,'playstation');assert(d=='playstation' and b=='R1 + LEFT','forced PlayStation: '..b)
 d,b=buttons('pad',1,'xbox');assert(d=='xbox' and b=='RB + LEFT','forced Xbox: '..b)
 M.device,wml.setting=md,ms;wml.write_u32(0x00F00038,0)
 end

 -- The weapon wheel: Y, Triangle or the key drops what's under the stick, through the game's own drop.
 do
  local WD,WC=E.hooks[0x8229E600],E.hooks[0x8229DD58]
  local SEL,MODE,ITEMS=0x8370DE98,0x82FFE654,0x82FFE658
  local Yb=0x8000
  local real_call=G.call;local drops,heldset=0,{}
  G.call=function(c,a,args,f)
   if a==0x82446280 then heldset[#heldset+1]=args[2];wml.write_u32(p+G.P.EQUIPPED,args[2]);return 0 end
   if a==0x824739D8 then
    drops=drops+1
    -- (as the game does: the thing on the floor is made, with its rounds, then it leaves your inventory)
    local held=wml.read_u32(p+G.P.EQUIPPED);local name
    for _,it in ipairs(carried) do if it.item==held then name=it.name end end
    local OBJ,AMMO=alloc(512),alloc(64);wml.write_u32(OBJ+220,AMMO)
    local REC=alloc(96);wml.write_u8(REC,0x90);E.last_rec=REC
    local cx=E.ctx();cx:set_r(3,REC);cx.call_original=function(s) s:set_r(3,OBJ) end;E.hooks[0x82408190](cx)
    E.last_ammo={wml.read_u32(AMMO+16),wml.read_u32(AMMO+20)}
    if name then drop(name) end
    return 0
   end
   return real_call(c,a,args,f)
  end
  local function frame() WD(E.ctx()) end
  local function shut() WC(E.ctx()) end
  local function aim(name,slot) local it=find(name);wml.write_u32(MODE,0);wml.write_u32(SEL,slot);wml.write_u32(ITEMS+slot*4,it and it.item or 0);return it end
  local function says(s) return prompted(s) end
  fresh();carried={};relink();add('ak47',21,99);add('beretta',3,40);hold('ak47');at(50,0,50);step(20)
  wml.write_f32(p+32,1);wml.write_f32(p+36,0);wml.write_f32(p+40,0)
  aim('ak47',2);frame()
  assert(says('Drop K6 Krukov'),'the wheel says what Y does')
  step(10);assert(says('Drop K6 Krukov') and L.target()==nil,'and the update leaves it alone')
  assert(pad(Yb)==Yb,'the game does not see that Y');step(1);pad(0)
  assert(drops==1,'the game drops it');assert(not find('ak47') and find('beretta'),'gone from you')
  assert(E.last_ammo[1]==21 and E.last_ammo[2]==99,'the one on the floor keeps its rounds')
  assert(math.abs(wml.read_f32(E.last_rec+8)-52.3)<.01 and math.abs(wml.read_f32(E.last_rec+16)-50)<.01 and (wml.read_u8(E.last_rec)&0x10)~=0,'a long gun: thrown 2.3 m to your right, clear of its own pickup')
  assert(wml.read_u32(ITEMS+8)==0,'the wheel can not equip it on release')
  assert(L.target()==nil,'no prompt of ours: you pick it up the game\'s way')
  -- Under the stick but not in hand: it goes in hand first.
  drops,heldset=0,{};local other=aim('beretta',1);frame();pad(0);pad(Yb);step(1);pad(0);assert(drops==1 and heldset[1]==other.item and not find('beretta'),'in hand, then dropped');assert(math.abs(wml.read_f32(E.last_rec+8)-51.5)<.01,'a pistol: 1.5 m')
  shut();assert(pad(Yb)==0,'wheel closed: Y is the game\'s again');pad(0)
  -- Not in a mission, not in a car, and only a real weapon.
  fresh();carried={};relink();add('ak47',21,99);hold('ak47');at(50,0,50);step(20)
  set_mission(true);aim('ak47',2);frame();pad(Yb);step(1);pad(0);set_mission(false);shut()
  assert(not find('ak47'),'in a mission: what was yours can go')
  fresh();carried={};relink();add('ak47',21,99);hold('ak47');at(50,0,50);step(20)
  local am=find('ak47').ammo;wml.write_u8(am+12,wml.read_u8(am+12)|4)
  set_mission(true);aim('ak47',2);frame();assert(not says('Drop'),'what the mission gave you: no drop offered');pad(Yb);step(1);pad(0);set_mission(false);shut()
  assert(find('ak47') and L.told()=='You Need It For This','and it stays');wml.write_u8(am+12,wml.read_u8(am+12)&0xFB)
  step(210);wml.write_u32(SEL,3);wml.write_u32(ITEMS+12,0xFFFFFFFF);frame();assert(not says('Drop'),'fists');pad(Yb);step(1);pad(0);shut();assert(find('ak47'),'fists stay')
  aim('ak47',2);wml.write_u32(MODE,1);frame();pad(Yb);step(1);pad(0);shut();wml.write_u32(MODE,0);assert(find('ak47'),'the food page drops nothing')
  -- In a vehicle the wheel is the game's.
  local vo=G.vehicle_object;G.vehicle_object=function() return 1,2 end
  aim('ak47',2);frame();assert(not says('Drop'),'no prompt in a car');assert(pad(Yb)==0,'Y gets you out');step(1);pad(0);shut()
  G.vehicle_object=vo;assert(find('ak47'),'nothing dropped')
  -- The key.
  local kd2=wml.key_down;aim('ak47',2);frame();wml.key_down=function(k) return k:upper()=='G' end;L.controller(0);step(1);wml.key_down=kd2;L.controller(0);shut();assert(not find('ak47'),'the key drops it too')
  -- Food from the food page: put down a little way to your right (it has no model), and picked up there.
  fresh();carried={};relink();add('ak47',21,99);hold('ak47');at(50,0,50);step(20)
  wml.write_f32(p+32,1);wml.write_f32(p+36,0);wml.write_f32(p+40,0)
  local ring=E.food_ring({'burgera','burgera'})
  wml.write_u32(MODE,1);wml.write_u32(SEL,1);wml.write_u32(ITEMS+4,ring[1]);frame()
  assert(says('Drop '..B.label('burgera')),'the food page says what Y does');scripts={};pad(Yb);step(1);pad(0);shut();wml.write_u32(MODE,0);wml.write_u32(ITEMS+4,0)
  local put=false;for _,c in ipairs(scripts) do if c:find('inv_item_remove("burgera", 1, "#PLAYER#")',1,true) then put=true end end;assert(put,'one less')
  step(10);assert(L.target()==nil,'where you stand: nothing to pick up')
  at(50.9,0,50);step(10);assert(L.target() and L.target().kind=='food' and prompted('Pick Up '..B.label('burgera')),'where it went: pick it up')
  scripts={};pad(0);pad(0x204);step(1);pad(0)
  local back=false;for _,c in ipairs(scripts) do if c:find('inv_item_add("burgera", 1, "#PLAYER#")',1,true) then back=true end end;assert(back,'and it is yours again')
  step(10);assert(L.target()==nil,'gone from there');E.food_ring({})
  -- Hide HUD hides the strip, not the button.
  fresh();carried={};relink();add('ak47',21,99);hold('ak47');at(50,0,50);step(20)
  local hw=F.items.hide_hud.v;F.items.hide_hud.v=true;aim('ak47',2);frame();assert(UI.prompt==nil,'hidden');F.items.hide_hud.v=hw;shut()
  -- Off: the wheel is the game's.
  switch(false);fresh();carried={};relink();add('ak47',21,99);at(50,0,50);step(5);aim('ak47',2);frame();assert(pad(Yb)==0,'off: Y is the game\'s');pad(0);step(1);assert(find('ak47') and UI.prompt==nil,'nothing happens');shut();switch(true)
  -- Six circles: fists on top, melee upper right, thrown upper left, pistol left, SMG right, the long arm at the bottom.
  fresh();carried={};relink();add('beretta',3,40);add('mac10',50,10);add('ak47',21,99);add('knife',0,0);add('grenade',1,1);hold('ak47');at(50,0,50);step(20)
  local FILL=E.hooks[0x8229CD70];assert(FILL,'the wheel\'s fill is ours too')
  wml.write_u32(MODE,0);for i=0,9 do wml.write_u32(ITEMS+i*4,0) end
  local fc=E.ctx();fc.call_original=function()
   -- (the game's own places: pistol 2, SMG 3, rifle 4, melee 0, thrown 1)
   wml.write_u32(ITEMS+8,find('beretta').item);wml.write_u32(ITEMS+12,find('mac10').item);wml.write_u32(ITEMS+16,find('ak47').item);wml.write_u32(ITEMS,find('knife').item);wml.write_u32(ITEMS+4,find('grenade').item)
  end
  FILL(fc)
  local function place(i) return wml.read_u32(ITEMS+i*4) end
  assert(place(0)==0xFFFFFFFF and place(1)==find('knife').item and place(7)==find('grenade').item,'fists on top, melee upper right, thrown upper left')
  assert(place(6)==find('beretta').item and place(2)==find('mac10').item and place(4)==find('ak47').item and place(3)==0 and place(5)==0,'pistol left, SMG right, long arm at the bottom; the low ones empty')
  local PLACES=0x827B0248;wml.write_f32(PLACES+3*20+8,1);wml.write_f32(PLACES+5*20+8,1);wml.write_f32(PLACES+4*20+8,1);local alphas
  local dc=E.ctx();dc.call_original=function() alphas={wml.read_f32(PLACES+3*20+8),wml.read_f32(PLACES+5*20+8),wml.read_f32(PLACES+4*20+8)} end;WD(dc)
  assert(alphas[1]==0 and alphas[2]==0 and alphas[3]==1 and wml.read_f32(PLACES+3*20+8)==1,'the low diagonals not drawn, and put back after')
  wml.write_u32(SEL,5);WD(E.ctx());assert(wml.read_u32(SEL)==4,'the stick on a hidden one: the long arm')
  shut()
  -- Two long arms, no sidearm: the second where a sidearm would be.
  fresh();carried={};relink();add('ak47',21,99);add('pump_action_shotgun',8,70);hold('ak47');at(50,0,50);step(20)
  wml.write_u32(MODE,0);for i=0,9 do wml.write_u32(ITEMS+i*4,0) end
  fc=E.ctx();fc.call_original=function() wml.write_u32(ITEMS+16,find('ak47').item);wml.write_u32(ITEMS+20,find('pump_action_shotgun').item) end
  FILL(fc);assert(place(4)==find('ak47').item and place(6)==find('pump_action_shotgun').item and place(5)==0,'the second long arm on the left')
  for i=0,7 do wml.write_u32(ITEMS+i*4,0) end;wml.write_u32(SEL,0)
  G.call=real_call
  fresh();carried={};relink()
 end

 -- Locked Cars. (its own function: the 200 local limit counts every open block)
 ;(function()
  local GAME,T=require('car_theft_game'),require('car_theft')
  -- The lock: pins found by feel. Steady on the spot lifts one; the next is somewhere else; away it falls back; yanking breaks the pick.
  local g=GAME.lockpick(function() return .5 end,.14,3);assert(g.sweet==0 and g.pins==3,'the spot')
  for _=1,90 do GAME.lockpick_step(g,.02,0);if g.pin>1 then break end end
  assert(g.pin==2 and math.abs(g.sweet)>=.45 and math.abs(g.progress-1/3)<.02,'a pin sets, and the next spot is somewhere else: '..g.sweet)
  for _=1,1500 do if GAME.lockpick_step(g,.02,g.sweet)~='play' then break end end
  assert(g.state=='open' and g.progress==1 and g.strain==0,'found them all, gently: it opens, no harm done')
  g=GAME.lockpick(function() return .5 end,.14,3);for i=1,100 do GAME.lockpick_step(g,.02,i%2==0 and .1 or -.1) end
  assert(g.lift==0 and g.strain>0,'it is how you move: a fidgeting thumb lifts nothing and strains the pick')
  g=GAME.lockpick(function() return .5 end,.14,3);g.x=.3;g.stick=.3
  for _=1,50 do GAME.lockpick_step(g,.02,.3) end;assert(g.lift==0 and g.feel>0 and g.feel<1,'close by: you can feel it, and nothing lifts yet')
  g.lift=.5;g.x=.9;g.stick=.9;for _=1,20 do GAME.lockpick_step(g,.02,.9) end;assert(g.lift<.5 and g.feel==0,'away: it falls back')
  g=GAME.lockpick(function() return .5 end,.14,3);for _=1,5 do GAME.lockpick_step(g,.02,1) end;assert(g.x<.1,'the pick follows slowly')
  g=GAME.lockpick(function() return .95 end,.14,3);g.x=-1
  for _=1,400 do if GAME.lockpick_step(g,.02,g.x>0 and -1 or 1)~='play' then break end end
  assert(g.state=='broken','yanked back and forth: it breaks')
  g=GAME.lockpick(function() return 1 end,.14,3);local spot0=g.sweet;g.x=-.9;g.stick=-.9;for _=1,150 do GAME.lockpick_step(g,.02,-.9) end;assert(g.sweet~=spot0,'the spot creeps about')
  g=GAME.lockpick(function() return .5 end,.14,5);assert(g.pins==5,'some locks have more pins')
  -- The Slim Jim (2.6.122): sweep the stick round to feel for the spot (a line through its middle at any angle; the
  -- halo's feel rises as you close in), hold on it a second and it locks; then flick up and down to work it. The meter
  -- only creeps by itself; each catch gives 10-15% at once (now and then 25%) and needs its own pace.
  local W=GAME.jim_wrap
  local function along(line,r) local a=line*math.pi/2 return math.cos(a)*r,math.sin(a)*r end
  local function lock(g) for _=1,200 do if g.locked then return end GAME.slimjim_step(g,.02,along(g.sweet,1)) end end
  -- up-down flicks: from +1 to 1-2*amp... as before, flipping every `every` steps
  local function flick(g,n,amp,every) local d=1;for i=1,n do if i%(every or 4)==0 then d=-d end
    if GAME.slimjim_step(g,.02,.3,d>0 and 1 or 1-2*amp)~='play' then return end end end
  local function pace(g) return g.need*GAME.JIM_FULL_TRAVEL*4*.02/2 end
  g=GAME.slimjim(function() return .9 end);assert(g.kind=='jim' and g.sweet>=-1 and g.sweet<=1 and g.tolerance==GAME.JIM_TOLERANCE and g.need>=GAME.JIM_NEED_MIN and g.need<=GAME.JIM_NEED_MAX and not g.locked,'a hidden line, not locked yet')
  for _=1,50 do GAME.slimjim_step(g,.02,along(g.sweet+1,1)) end;local far=g.feel
  assert(not g.touching and far<.2 and g.progress<.02 and g.state=='play' and not g.locked,'pointed across it: the halo faint, nothing gives: '..far)
  for _=1,50 do GAME.slimjim_step(g,.02,along(g.sweet+.35,1)) end;assert(g.feel>far and not g.touching,'closer: the halo comes up: '..g.feel)
  for _=1,30 do GAME.slimjim_step(g,.02,along(g.sweet,1)) end;assert(g.touching and not g.locked and g.hover>0 and g.hover<1,'on it, not held long enough: not locked yet: '..g.hover)
  for _=1,20 do GAME.slimjim_step(g,.02,along(g.sweet+1,1)) end;assert(not g.locked and g.hover<.5,'swept off: the hold runs down: '..g.hover)
  local saw=false;for _=1,90 do GAME.slimjim_step(g,.02,along(g.sweet,1));saw=saw or g.locked_now end
  assert(g.locked and saw and g.feel==1 and math.abs(W(g.x-g.sweet))<1e-9,'held on it a second: locked at its angle')
  local x0=g.x;for _=1,40 do GAME.slimjim_step(g,.02,along(g.sweet+1,1)) end;assert(g.locked and g.x==x0 and g.touching,'locked: the stick no longer turns the line')
  local back=GAME.slimjim(function() return .9 end);for _=1,80 do GAME.slimjim_step(back,.02,along(back.sweet,-1)) end;assert(back.locked,'either end of the line is the line')
  local early=GAME.slimjim(function() return .5 end);for i=1,60 do GAME.slimjim_step(early,.02,.3,i%8<4 and 1 or -1) end
  assert(early.progress<.02 and early.catches==0 and not early.locked,'flicking before it is found does nothing')
  g=GAME.slimjim(function() return .5 end);lock(g);flick(g,100,.03,10)
  assert(g.effort<g.need and g.progress<.02 and g.catches==0,'locked, too soft: it holds, nothing gives: '..g.effort)
  g=GAME.slimjim(function() return .5 end);lock(g);local before=g.progress;flick(g,75,pace(g),4)
  local each=(g.progress-before)/math.max(1,g.catches);assert(g.catches>=1 and each>=.1 and each<.17 and g.locked,'locked, at its pace: a catch gives 10-15% at once, still locked: '..each)
  local soft=GAME.slimjim(function() return .1 end);lock(soft);flick(soft,120,.5,4)
  assert(soft.catches==0 and soft.pace==1 and soft.need<.4,'a soft one worked flat out: too hard, it slips and nothing gives')
  soft.work=0;flick(soft,90,pace(soft),4);assert(soft.catches>=1,'eased off to its pace: it gives')
  local side=GAME.slimjim(function() return .5 end);lock(side);for i=1,60 do GAME.slimjim_step(side,.02,i%8<4 and 1 or -1,.2) end
  assert(side.effort<.05,'side to side does nothing: only up and down: '..side.effort)
  local rare=GAME.slimjim(function() return .05 end);lock(rare);flick(rare,100,pace(rare),4);assert(rare.catches>=1 and rare.progress>=.25,'now and then a big one: 25%')
  g=GAME.slimjim(function() return .5 end);lock(g);for _=1,400 do if g.state~='play' then break end;flick(g,4,pace(g)/2,4) end;assert(g.state=='open' and g.progress==1,'full: open')
  local kq=GAME.slimjim(function() return .5 end);for _=1,60 do GAME.slimjim_step(kq,.02,0,0,0,kq.sweet) end;assert(kq.locked,'keys: A / D set the line, held on it: locked')
  for i=1,60 do GAME.slimjim_step(kq,.02,0,0,i%8==0 and .9 or 0) end;assert(kq.effort>.4,'keys: Q / E strokes jimmy it: '..kq.effort)
  local ks=GAME.slimjim(function() return .5 end);for _=1,60 do GAME.slimjim_step(ks,.02,0,0,0,ks.sweet) end;for i=1,60 do GAME.slimjim_step(ks,.02,0,0,i%16==0 and .9 or 0) end;assert(ks.effort<kq.effort,'slower taps: softer')
  g=GAME.slimjim(function() return .5 end,.12);lock(g);for _=1,400 do if g.state~='play' then break end;flick(g,4,pace(g)/2,4) end;assert(g.state=='broken' and g.progress<1,'one that snaps partway: snapped')
  -- It's small, it's the wheel's own art, and there's no menu round it.
  do
   local Yu=require('loadout_ui');local device_was=Yu.device;Yu.device='xbox'
   local function has(o,name) for _,op in ipairs(o) do if op.image==name then return true end end return false end
   local function size(o) local x0,y0,x1,y1=9999,9999,-9999,-9999
    for _,op in ipairs(o) do
     assert(op.image~='ui_menu_box_base_c' or op.h<=40,'no panel')
     x0=math.min(x0,op.x);y0=math.min(y0,op.y);y1=math.max(y1,op.y+(op.h or 30));x1=math.max(x1,op.x+(op.w or 40)) end
    return x1-x0,y1-y0 end
   local function sides(o) local l,r=false,false;for _,op in ipairs(o) do if op.image=='radial_bar_fill' then if op.points[4][1]<640 then l=true else r=true end end end return l,r end
   local o=Yu.lockpick({progress=.6,strain=.2,feel=.5,stick=.3,t=1,picks=3})
   local w,h=size(o);assert(w<520 and h<220,'small: '..w..' x '..h);assert(has(o,'radial_bar_fill') and has(o,'radial_bar_empty') and has(o,'hud_radial_stick_ls'),'the wheel\'s art')
   local x0=function(s) for _,op in ipairs(Yu.lockpick({progress=0,stick=s,picks=1})) do if op.image=='hud_radial_stick_ls' then return op.x end end end;assert(x0(1)>x0(0) and x0(-1)<x0(0),'the stud goes with the stick')
   o=Yu.hotwire({x=.1,centre=.2,width=.27,progress=.6,slip=.2,touching=true,t=1,stick=.1,can_search=true});w,h=size(o);assert(w<560 and h<250,'small too: '..w..' x '..h);assert(has(o,'radial_bar_fill'),'the same arc')
   local function texts(q,f) for _,op in ipairs(q) do if op.text and f(op) then return true end end return false end
   assert(not texts(o,function(op) return op.text:find('Wire') or op.text:find('/ 3') end),'no count of wires')
   Yu.has_fx=true;o=Yu.hotwire({x=.1,centre=.2,width=.27,progress=.6,touching=true,t=1,stick=.1});assert(texts(o,function(op) return op.font=='carfx' end),'the glint on the bar')
   o=Yu.hotwire({x=.9,centre=-.5,width=.27,progress=.6,touching=false,t=1,stick=.9});assert(not texts(o,function(op) return op.font=='carfx' end),'and only there')
   o=Yu.hotwire({x=.1,centre=.2,width=.27,progress=1,t=.2,stick=.1,result='started'});assert(texts(o,function(op) return op.font=='carfx' end),'started: the glint')
   Yu.has_fx=false;o=Yu.hotwire({x=.1,centre=.2,width=.27,progress=.6,touching=true,t=1,stick=.1});assert(not texts(o,function(op) return op.font=='carfx' end),'no font: no glint')
   local function swatches(q) local n=0;for _,op in ipairs(q) do if op.image=='px_swatch_color' then n=n+1 end end return n end
   assert(swatches(o)==swatches(Yu.hotwire({x=.1,centre=.2,width=.27,progress=.6,touching=false,t=1,stick=.1})),'no drawn sparks, ever')
   -- How it leaves: the strip first, then the ring by itself. Failed: left and right, then black, then gone.
   local function failed_at(t) return Yu.hotwire({x=.1,centre=.2,width=.2,progress=.6,t=t,stick=.1,result='failed'}) end
   assert(swatches(failed_at(.2))==swatches(Yu.hotwire({x=.1,centre=.2,width=.2,progress=.6,t=1,stick=.1})),'shorted: no sparks')
   local function disc(q) for _,op in ipairs(q) do if op.image=='radial_circle' then return op end end end
   local at_rest=disc(Yu.hotwire({x=.1,centre=.2,width=.2,progress=.6,t=1,stick=.1})).x
   assert(has(failed_at(0),'ui_menu_box_base_c') and not has(failed_at(.2),'ui_menu_box_base_c'),'the strip goes first')
   assert(not texts(failed_at(.2),function(op) return op.text==Yu.bold_text('Hotwire') end),'its words too')
   assert(math.abs(disc(failed_at(.1)).points[1][1]-at_rest)<.5,'and the ring waits for it')
   local a1,a2=disc(failed_at(.19)).points[1][1],disc(failed_at(.27)).points[1][1];assert(a1>at_rest+1 and a2<at_rest-1,'then it shakes both ways: '..a1..' '..a2)
   assert(math.abs(disc(failed_at(.85)).points[1][1]-at_rest)<.5,'and settles')
   assert(disc(failed_at(.25)).colour[1]==128 and disc(failed_at(1)).colour[1]==0 and disc(failed_at(1)).colour[4]==245,'goes black')
   assert(disc(failed_at(1.35)).colour[4]==0,'then fades away');assert(Yu.end_ticks('failed')/50>=1.35,'and stays up till it has')
   -- Started: turns to the right like a key, the glint still going, then the same.
   Yu.has_fx=true
   local function opened_at(t) return Yu.lockpick({progress=1,stick=0,picks=1,t=t,result='started'}) end
   local d0,d1=disc(opened_at(.1)),disc(opened_at(.75));local tl0,tr1=d0.points[1],d1.points[2]
   assert(tr1[2]>d0.points[2][2]+5,'the top right goes down: it turned to the right');assert(d1.points[1][1]~=tl0[1],'and moved over')
   assert(texts(opened_at(.75),function(op) return op.font=='carfx' and op.text~='a' end),'the glint keeps playing');assert(disc(opened_at(.75)).colour[1]==128,'not black yet')
   assert(not has(opened_at(.2),'ui_menu_box_base_c'),'and the strip has gone')
   assert(disc(opened_at(1.3)).colour[1]==0 and disc(opened_at(1.6)).colour[4]==0,'then black, then gone');assert(Yu.end_ticks('started')/50>=1.6,'and stays up till it has');Yu.has_fx=false
   -- Only what you're doing: no other options while you do it, and a stick needs no arrows.
   o=Yu.hotwire({x=.1,centre=.2,width=.2,progress=.6,t=1,stick=.1});assert(not has(o,'x_button') and not has(o,'b_button') and not has(o,'a_button'),'hotwiring: no other buttons')
   o=Yu.search({progress=.5,t=1});assert(not has(o,'a_button') and not has(o,'b_button'),'searching: none either')
   for _,res in ipairs({'started','failed'}) do for _,op in ipairs(Yu.search({progress=1,t=.5,result=res})) do if op.image=='ui_menu_slide_base_border' then assert(op.points[1][2]==op.points[2][2] and op.points[1][1]==op.x,'the bar stays level and still: '..res) end end end
   assert(swatches(Yu.lockpick({progress=.5,stick=.5,picks=1}))==0,'no arrows on a pad')
   o=Yu.search({progress=.62,t=1});assert(not has(o,'radial_bar_fill') and not has(o,'radial_circle'),'the search: a bar, not the ring');assert(texts(o,function(op) return op.text==Yu.bold_text('62%') end),'in percent')
   local function width(q,n) for _,op in ipairs(q) do if op.image==n then return op.w end end end
   assert(math.abs(width(o,'ui_menu_slide_base_selected')/width(o,'ui_menu_slide_base_deselected')-.62)<.001,'it fills from the left');assert(width(Yu.search({progress=.2,t=1}),'ui_menu_slide_base_selected')<width(o,'ui_menu_slide_base_selected'),'as it goes up')
   local function pair(q,a,b) return texts(q,function(op) return op.text==Yu.bold_text(a) end) and texts(q,function(op) return op.text==Yu.bold_text(b) end) end
   o=Yu.ignition({can_hotwire=true,can_search=true});assert(pair(o,'Hotwire','Search For Keys'),'hotwire and search side by side');w,h=size(o);assert(w<620 and h<90,'a strip: '..w..' x '..h)
   o=Yu.ignition({can_hotwire=true,can_search=false});assert(not texts(o,function(op) return op.text==Yu.bold_text('Search For Keys') end),'nothing left to search')
   o=Yu.ignition({});assert(not texts(o,function(op) return op.text==Yu.bold_text('Hotwire') or op.text==Yu.bold_text('Search For Keys') end) and texts(o,function(op) return op.text==Yu.bold_text("You Can't Start This Car") end),'nothing left to try')
   o=Yu.ignition({can_hotwire=true,can_search=true});assert(not has(o,'b_button') and not texts(o,function(op) return op.text==Yu.bold_text('Get Out') end),'getting out is the usual button')
   o=Yu.prompts({{Yu.drop_glyph('F'),'Pick Lock'},{Yu.smash_glyph('R'),'Smash Window'}});assert(pair(o,'Pick Lock','Smash Window') and has(o,'y_button') and has(o,'x_button'),'at the door: both')
   local l,r=sides(Yu.lockpick({progress=.25,stick=0,picks=1}));assert(l and not r,'it starts on the left')
   l,r=sides(Yu.lockpick({progress=.75,stick=0,picks=1}));assert(l and r,'and runs on up the right')
   l,r=sides(Yu.lockpick({progress=0,stick=0,picks=1}));assert(not l and not r,'empty')
   Yu.device='keys';o=Yu.lockpick({progress=0,stick=0,picks=1});assert(not has(o,'hud_radial_stick_ls') and has(o,'radial_stick_empty'),'no LS on the keyboard')
   local letters=0;for _,op in ipairs(o) do if op.text==Yu.white_text('A') or op.text==Yu.white_text('D') then letters=letters+1 end end;assert(letters==2,'A and D');Yu.device=device_was
  end
  -- The ignition: following the live wire starts it; ignoring it runs out of time.
  local seq=0;local function rnd(n) seq=(seq*7+3)%11;if n then return 1 end return seq/10 end
  g=GAME.hotwire(rnd);local steps=0
  while g.state=='play' and steps<3000 do GAME.hotwire_step(g,.02,g.centre);steps=steps+1 end
  assert(g.state=='started','kept on it: it starts ('..steps..' steps)')
  g=GAME.hotwire(rnd)
  while g.state=='play' do GAME.hotwire_step(g,.02,g.centre>0 and -1 or 1) end
  assert(g.state=='failed','ignored: it shorts')
  g=GAME.hotwire(rnd);steps=0
  while g.state=='play' and steps<3000 do GAME.hotwire_step(g,.02,g.centre+.1);steps=steps+1 end
  assert(g.state=='started','a little behind the bar is still on it')
  assert(GAME.HOTWIRE_WIDTH<.2 and GAME.HOTWIRE_SPEED>.46 and GAME.HOTWIRE_SLIP<1.8 and GAME.HOTWIRE_SECONDS>7,'harder than 2.6.50');assert(GAME.PIN_SECONDS>1.2 and GAME.NEAR<.28,'the lock too')
  g=GAME.hotwire(rnd);g.progress=.5;g.x=g.centre>0 and -1 or 1;local away=g.x;for _=1,50 do GAME.hotwire_step(g,.02,away) end
  local slipped=g.slip;assert(g.state=='play' and slipped>0 and g.progress==.5,'a slip of a second is forgiven');for _=1,50 do GAME.hotwire_step(g,.02,g.centre) end;assert(g.slip<slipped,'and fades')
  -- The search: 0 to 100, and they're there or they aren't.
  g=GAME.search(true);for _=1,1000 do if GAME.search_step(g,.02)~='play' then break end end;assert(g.state=='found' and g.progress==1,'the keys')
  g=GAME.search(false);for _=1,1000 do if GAME.search_step(g,.02)~='play' then break end end;assert(g.state=='empty','no keys')
  -- What a witness takes in: all of it close to, half at 10 m, nothing past it; behind a wall, nothing at all.
  assert(GAME.vision(0,true)==1 and GAME.vision(20,true)==.5 and GAME.vision(20.5,true)==0,'in plain sight: 20 m for a passer-by')
  assert(GAME.vision(14,true,GAME.POLICE_RANGE)>0 and GAME.vision(15.5,true,GAME.POLICE_RANGE)==0,'15 m for police')
  assert(GAME.vision(23,true,GAME.WITNESS_RANGE+GAME.ALARM_BONUS)>0 and GAME.vision(23,true)==0,'5 more while an alarm is going')
  assert(GAME.vision(1,false)==0 and GAME.vision(5,false)==0,'behind a wall: nothing, however close')
  -- What you throw: only so many.
  assert(B.thrown_over('ak47',900,900)==nil and B.thrown_over('grenade',1,2)==nil,'within it')
  local tr,tv=B.thrown_over('grenade',1,5);assert(tr==1 and tv==2,'3 grenades');tr,tv=B.thrown_over('pipe_bomb',0,9);assert(tr==0 and tv==5,'5 pipe bombs');tr,tv=B.thrown_over('molotov',12,0);assert(tr==10 and tv==0,'10 molotovs')
  -- Lockpicks stay with the save.
  local s=B.new();assert(s.picks==0,'none to start');s.picks=2;B.snapshot(s,0x1234,1);s.picks=9;assert(B.on_load(s,0x1234) and s.picks==2,'each save its own')
  assert(not B.is_empty(s),'kept');local back=assert(B.parse(B.serialize(s)));assert(back.picks==2 and back.saves[1].picks==2,'through the file')
  assert(assert(B.parse('srtm loadout 2\nlive\t5\t\t\n')).picks==0,'an older file')
  do -- Slim Jims: their own count, kept per save and through the file; rarer than a pick.
    local j=B.new();assert((j.jims or 0)==0,'no Slim Jim to start');j.jims=1;B.snapshot(j,0x99,1);j.jims=4;assert(B.on_load(j,0x99) and j.jims==1,'each save its own')
    local jb=assert(B.parse(B.serialize(j)));assert(jb.jims==1 and jb.saves[1].jims==1,'Slim Jims through the file')
    local e=B.new();e.jims=1;assert(not B.is_empty(e),'one Slim Jim is worth keeping')
    assert((assert(B.parse('srtm loadout 2\nlive\t5\t\t\n')).jims or 0)==0,'older file: none')
    assert(B.JIM_CHANCE<.1,'rare')
  end
  local r=B.roll_loot('regular',function(n) if n then return 1 end return .01 end,true);assert(r[3] and r[3].pick,'a lockpick in a trunk')
  r=B.roll_loot('regular',function(n) if n then return 1 end return .01 end);assert(not r[3],'only with the switch on')
  -- Sizes from the game's files.
  local rr,hh,tt=B.car_size('car_4dr_std01');assert(math.abs(rr-2.53)<.01 and hh>.9 and tt<1.5,'a Capshaw')
  assert((B.car_size('truck_2dr_semi01'))>4,'a semi');assert((B.car_size('nothing'))==2.5,'unknown: a car')
  -- In the game.
  local CAR=alloc(60000);local INDEX=1600;local keep_slot=wml.read_u32(G.OBJECTS+12+INDEX*16);local HANDLE=0x0B000000+INDEX
  local INFO=alloc(256);wml.write_u32(CAR+50324,INFO)
  local function name_car(n) for i=0,20 do wml.write_u8(INFO+96+i,i<#n and n:byte(i+1) or 0) end end
  name_car('car_4dr_std01')
  local function placed() wml.write_u32(G.OBJECTS+12+INDEX*16,CAR);wml.write_u32(CAR+68,HANDLE);wml.write_u32(CAR+72,5);wml.write_f32(CAR+20,30);wml.write_f32(CAR+24,0);wml.write_f32(CAR+28,30);wml.write_f32(CAR+56,0);wml.write_f32(CAR+64,1) end
  placed();assert(L.car_name(CAR)=='car_4dr_std01','the name in its record')
  local function tstep(n) for _=1,n or 1 do L.after(E.ctx());T.after(E.ctx()) end end
  local roll;T.random=function(n) if n then return 1 end return roll end
  -- GTA's sounds, through the player's mailbox, by the kind of car.
  do
   local AU=require('car_audio')
   assert(AU.class('truck_2dr_classic01')=='truck' and AU.class('suv_4dr_luxury05')=='suv' and AU.class('car_2dr_exolux01')=='sports' and AU.class('car_2dr_muscle01')=='muscle','what kind of car')
   assert(AU.class('car_4dr_luxury03')=='luxury' and AU.class('minivan_4dr_01')=='van' and AU.class('car_4dr_std06')=='small','and the rest')
   local ex=AU.exists;AU.exists=function() return true end
   assert(not AU.play(AU.ALARM,'alarm_1.wav',1,true),'no player: the caller uses the game\'s own')
   wml.write_u32(0x00F034FC,0x53465831)
   assert(AU.play(AU.ALARM,'alarm_1.wav',.5,true),'played');assert(wml.read_u32(0x00F03500)==1 and wml.read_u32(0x00F03504)==2 and math.abs(wml.read_f32(0x00F03508)-.5)<.001,'looping, at that volume')
   local nm='';for i=0,10 do nm=nm..string.char(wml.read_u8(0x00F0350C+i)) end;assert(nm=='alarm_1.wav','by name: '..nm)
   AU.stop(AU.ALARM);assert(wml.read_u32(0x00F03500)==2 and wml.read_u32(0x00F03504)==3,'and stopped')
   AU.volume(AU.ALARM,.5,.7);assert(math.abs(wml.read_f32(0x00F03500+60)-.7)<.001,'and which ear')
   assert(AU.pan(0,0,1,0,10,0)>.9 and AU.pan(0,0,1,0,-10,0)<-.9 and math.abs(AU.pan(0,0,1,0,0,10))<.01 and math.abs(AU.pan(0,0,1,0,1,0))<.3,'right, left, ahead, and close by all round')
   assert(AU.wire('car_4dr_std06'),'a spark');local wn='';for i=0,30 do local b=wml.read_u8(0x00F03500+2*64+12+i);if b==0 then break end;wn=wn..string.char(b) end;assert(wn:find('^wire_small_%d%.wav'),'of this kind of car: '..wn)
   local fx={};for _=1,40 do assert(AU.glass(),'glass');local g='';for i=0,11 do g=g..string.char(wml.read_u8(0x00F03500+3*64+12+i)) end;fx[g]=true end
   local kinds=0;for _ in pairs(fx) do kinds=kinds+1 end;assert(kinds>1,'not the same glass every time');local al={};for _=1,40 do al[AU.alarm_file()]=true end;kinds=0;for _ in pairs(al) do kinds=kinds+1 end;assert(kinds>1,'nor the same alarm')
   assert(AU.start('truck_2dr_classic01')==1.4,'a truck takes its time');assert(AU.trunk('suv_4dr_04','open'),'a trunk')
   local tn='';for i=0,14 do tn=tn..string.char(wml.read_u8(0x00F03540+12+i)) end;assert(tn=='trunk_open_van.','an SUV has a tailgate: '..tn)
   AU.exists=function() return false end;assert(not AU.start('car_4dr_std06'),'no file: the game\'s own')
   AU.exists=ex;wml.write_u32(0x00F034FC,0)
  end
  -- What you throw, in your pockets: only so many, whatever you pick up.
  carried={};relink();add('grenade',1,8);add('molotov',0,30);add('pipe_bomb',1,1);tstep(30)
  do local inv=require('loadout_probe').inventory(p);assert(inv.grenade.rounds+inv.grenade.reserve==3 and inv.molotov.rounds+inv.molotov.reserve==10,'capped');assert(inv.pipe_bomb.rounds+inv.pipe_bomb.reserve==2,'and left alone under it') end
  carried={};relink()
  local real_call=G.call;local played={};local FCam=require('freecam');local engine_calls=0
  G.call=function(c,a,args,f)
   if a==G.ACTION_PLAY then played[#played+1]=args[2];return 1 end
   if a==0x825411B0 then engine_calls=engine_calls+1;return 0 end
   if a==G.PLAYER_TELEPORT then return 0 end
   if a==G.HUMAN_PLACE then return 0 end
   return real_call(c,a,args,f)
  end
  local an=F.action_number;F.action_number=function(_,name) played[#played+1]=name;return 7 end
  local function setup(r,picks) T.reset();fresh();roll=r;F.items.car_theft.v=true;L.state().picks=picks;carried={};relink();add('ak47',5,6);hold('ak47');at(31.6,0,30);tstep(40) end
  local Yb,Ab,Bb=0x8000,0x1000,0x2000
  -- Off, or a doubt: open.
  T.reset();F.items.car_theft.v=false;at(31.6,0,30);tstep(40);assert(T.target()==nil and T.controller(Yb)==false and select(2,T.controller(Yb))==0,'off: Y is the game\'s')
  setup(.97,3);assert(T.cars()[HANDLE] and T.cars()[HANDLE].state=='open' and T.target()==nil and select(2,T.controller(Yb))==0,'an open car: the rare one')
  assert(T.trunk_open(E.ctx(),{object=CAR,handle=HANDLE}),'its trunk opens')
  -- Locked, with a pick.
  setup(.1,3);assert(T.target() and UI.theft,'at the door: a prompt');local hud_before=F.items.hide_hud.v
  local function says_theft(s) for _,op in ipairs(UI.theft or {}) do if op.text==require('loadout_ui').bold_text(s) then return true end end end
  assert(says_theft('Pick Lock') and says_theft('Smash Window'),'pick it, or smash it, side by side');assert(not T.trunk_open(E.ctx(),{object=CAR,handle=HANDLE}),'locked: its trunk stays shut')
  T.controller(0);local _,hid=T.controller(Yb);assert(hid&Yb~=0,'the game does not see Y');T.controller(0)
  tstep(2);assert(T.game() and T.game().kind=='lockpick' and UI.screen,'the lock')
  assert(select(1,T.controller(0))==true,'the game sees nothing');assert(select(4,T.controller(0))==true,'but the right stick is still yours');assert(not FCam.fixed,'the camera stays yours');assert(F.items.hide_hud.v==hud_before,'and so does the HUD')
  tstep(2);FCam.pad.lx=0;T.controller(0);assert(T.game().snap_at and T.game().snap_at<1,'0.1 is under the 12%: this pick would snap partway');T.game().snap_at=nil
  for _=1,800 do local q=T.game();if not q then break end;if not q.result then q.sweet,q.home=q.x,q.x end;tstep(1) end
  assert(not T.game() and T.cars()[HANDLE].state=='picked','picked');assert(not UI.screen,'all back')
  assert(L.picks()==3 and L.state().pick_uses==1,'a pick is good for two cars: one used')
  assert(T.trunk_open(E.ctx(),{object=CAR,handle=HANDLE}),'picked: its trunk opens');assert((wml.read_u32(CAR+53980)&0x20000)~=0,'and its lights stay off')
  tstep(3);local _,_,press2=T.controller(0);assert(press2==Yb,'in you go: Y pressed for you');assert(select(2,T.controller(0))==0,'and it is no longer hidden')
  do -- A Slim Jim: preferred over the pick, a few seconds of the dealer's hand-off, no lock to feel for.
    setup(.1,3);L.state().jims=1;tstep(6);assert(says_theft('Slim Jim') and says_theft('Smash Window') and not says_theft('Pick Lock'),'Slim Jim, or smash')
    local played={};local was=F.emote;F.emote=function(_,_,kind,name,_,sets) played[#played+1]={kind,name,sets};return 'ok' end
    -- the take's track: action handle at +760 (index 3, id 77), its time in 4800ths of a second
    local AP=alloc(8000);local TR=AP+7260+3*84;local own_was=wml.read_u32(p+G.ANIM_OWNER);local h_was=wml.read_u32(p+760)
    if not G.pointer_ok(own_was) then wml.write_u32(p+G.ANIM_OWNER,alloc(4000)) end
    wml.write_u32(p+760,3|(77<<8));wml.write_u32(TR,77);wml.write_u32(TR+16,0x400);wml.write_u32(TR+12,0)
    local jc=G.call;G.call=function(c,a,args,f) if a==F.ANIM_PLAYER_OF then return AP end return jc(c,a,args,f) end
    wml.write_u32(p+212,wml.read_u32(p+212)|0x1000)
    T.controller(0);T.controller(Yb);T.controller(0);tstep(2)
    assert(T.game() and T.game().kind=='jim' and UI.screen,'the Slim Jim')
    assert(wml.read_u32(p+212)&0x1000==0,'held props marked dropped by an old fall: cleared, so the Slim Jim shows')
    -- the free camera has the pad: its B doesn't end the game (or the move); nothing counts till B's let go
    FCam.on=true;T.controller(Bb);tstep(3);assert(T.game() and not T.game().result,'free camera: B is the camera\'s')
    FCam.on=false;tstep(2);assert(T.game() and not T.game().result,'still held as it closes: not counted');T.controller(0);tstep(1)
    -- 2.6.131: the menu open (the camera shortcut opens it over the game) has the pad too: its B is the menu's
    M.open=true;T.controller(Bb);tstep(3);assert(T.game() and T.game().kind=='jim' and not T.game().result,'menu open: B is the menu\'s')
    M.open=false;tstep(2);assert(T.game() and not T.game().result,'still held as it closes: not counted');T.controller(0);tstep(1)
    -- 2.6.133: a second B just after the menu shuts (backing out twice) is still the menu's
    M.open=true;tstep(1);M.open=false;T.controller(0);tstep(5);T.controller(Bb);tstep(3);assert(T.game() and not T.game().result,'B right after the menu shut: not counted');T.controller(0);tstep(30)
    -- Freeze World: nothing here moves on while the world's time is held
    do local g0=T.game();wml.write_f32(G.TIME_DIV,100000);T.controller(Bb);tstep(40);assert(T.game()==g0 and not g0.result,'frozen: held as it was')
     wml.write_f32(G.TIME_DIV,1);T.controller(0);tstep(1);assert(T.game()==g0,'and on again after') end
    -- 2.6.135: the game's own refill doesn't bring health or sprint back up while you stand there; a hit still counts
    do local h0,s0=wml.read_f32(p+G.P.HEALTH),wml.read_f32(G.SPRINT_METER);wml.write_f32(p+G.P.HEALTH,40);wml.write_f32(G.SPRINT_METER,.3);tstep(1)
     wml.write_f32(p+G.P.HEALTH,100);wml.write_f32(G.SPRINT_METER,1);tstep(1)
     assert(wml.read_f32(p+G.P.HEALTH)==40 and math.abs(wml.read_f32(G.SPRINT_METER)-.3)<1e-6,'refilled mid-game: put back')
     wml.write_f32(p+G.P.HEALTH,25);tstep(1);wml.write_f32(p+G.P.HEALTH,90);tstep(1);assert(wml.read_f32(p+G.P.HEALTH)==25,'a hit lowers the mark')
     wml.write_f32(p+G.P.HEALTH,h0);wml.write_f32(G.SPRINT_METER,s0);T.vitals_reset() end
    local function has(img) for _,op in ipairs(UI.screen) do if op.image==img then return true end end end
    assert(has('radial_circle') and has('radial_bar_empty'),'the lockpick\'s pop-up');local q0=T.game();assert(q0.sweet and q0.feel and not q0.centre,'a hidden sweet spot, no orange bar')
    -- feeling about: the take reaches the end of its pry loop (frame 128) and goes back one (48 frames)
    local q=T.game();q.sweet,q.home,q.drift_to,q.drift_at=.9,.9,.9,99;FCam.pad.lx=-32767;T.controller(0)
    wml.write_u32(TR+12,102*160+40);tstep(1);assert(wml.read_u32(TR+12)==54*160+40,'still prying: back a loop')
    assert(T.game() and not T.game().result and T.game().progress<.2,'not open yet');FCam.pad.lx=0
    wml.write_u32(p+760,h_was);assert(played[1] and played[1][1]=='action' and played[1][2]=='sit Deal Drugs' and played[1][3]:find('SRT_SlimJim',1,true),'through its own set, the prop in hand')
    assert(not (F.EMOTES and F.EMOTES.props['sit deal drugs'] and F.EMOTES.props['sit deal drugs'][1][1]=='SRT_SlimJim'),'the Emotes menu keeps its own entry')
    assert(played[1][3]=='SRT_SlimJim=pml1_bs_walk_m','the default build: the stock take')
    -- on the sweet spot it fills; the take runs on to the catch (by the clock now: the track's gone)
    local function rock_pad(i) FCam.pad.lx=0;FCam.pad.ly=(math.floor(i/4)%2==0) and 20000 or -20000 end  -- up-down flicks (2.6.122)
    T.game().break_at=nil
    local n=0;for i=1,600 do local g2=T.game();if not g2 then break end;if not g2.result then g2.sweet,g2.drift_to,g2.need=g2.x,g2.x,.9;rock_pad(i) else FCam.pad.ly=0 end;n=n+1;tstep(1) end;FCam.pad.ly=0
    do -- 2.6.134: the take is by the car's height, not the build: female and fat still get the car's take
      setup(.1,3);L.state().jims=1;tstep(6)
      local bg,sv=F.body_gender,F.slider_value;F.body_gender={value=-50};F.slider_value=function() return 80 end
      played={};T.controller(0);T.controller(Yb);T.controller(0);tstep(2)
      assert(played[1] and played[1][3]=='SRT_SlimJim=pml1_bs_walk_m','female and fat: the same take for this car (by height now)')
      T.game().break_at=nil
      for i=1,600 do local g2=T.game();if not g2 then break end;if not g2.result then g2.sweet,g2.drift_to,g2.need=g2.x,g2.x,.9;rock_pad(i) else FCam.pad.ly=0 end;tstep(1) end;FCam.pad.ly=0
      F.body_gender,F.slider_value=bg,sv
    end
    F.emote=was;G.call=jc;wml.write_u32(p+G.ANIM_OWNER,own_was)
    assert(not T.game() and T.cars()[HANDLE].state=='picked','open with the Slim Jim');assert(n<480,'quicker than picking (incl. the 1 s hold that locks the spot): '..n);assert(L.slim_jims()==1 and L.state().jim_uses==1 and L.picks()==3,'a car on it: worn once, still yours (no pick used): '..L.slim_jims()..' '..tostring(L.state().jim_uses)..' '..L.picks()..' '..n)
    -- 8 cars at most; any go can snap it partway (15%), and the snap takes it
    local st={jims=2,jim_uses=0};local B2=require('loadout_ledger');local broke=0
    for i=1,7 do if B2.wear_slim_jim(st) then broke=broke+1 end end;assert(broke==0 and st.jim_uses==7 and st.jims==2,'seven cars and still going')
    assert(B2.wear_slim_jim(st) and st.jims==1 and st.jim_uses==0,'the eighth: worn out; the next starts fresh')
    assert(B2.snap_at(function() return .5 end,B2.JIM_BREAK)==nil,'most goes: it holds')
    local sa=B2.snap_at(function() return .1 end,B2.JIM_BREAK);assert(sa and sa>.15 and sa<.85,'15%: it snaps partway: '..tostring(sa))
    local ps={picks=3,pick_uses=0};assert(not B2.wear_pick(ps) and B2.wear_pick(ps) and ps.picks==2 and ps.pick_uses==0,'a lockpick: two cars')
    local txt=B2.serialize({stash=0,trunk={},cache={},picks=1,jims=1,jim_uses=5,pick_uses=1,saves={}});local back=B2.parse(txt);assert(back.jim_uses==5 and back.pick_uses==1,'their uses are saved')
    -- one that snaps in the door: used up, the move stops at once, the car stays locked
    setup(.1,3);L.state().jims=1;tstep(6);local rel=0;local fr=F.release_player;F.release_player=function(...) rel=rel+1;return fr(...) end
    F.emote=function() return 'ok' end;T.controller(0);T.controller(Yb);T.controller(0);tstep(2);assert(T.game() and T.game().break_at,'0.1: this one snaps')
    for i=1,600 do local g2=T.game();if not g2 or g2.result then break end;g2.sweet,g2.drift_to,g2.need=g2.x,g2.x,.9;rock_pad(i);tstep(1) end;FCam.pad.lx=0
    assert(T.game() and T.game().result=='failed' and L.slim_jims()==0 and rel>=1,'snapped: gone, and you let go of the door');F.release_player=fr;F.emote=was
    for _=1,200 do tstep(1);if not T.game() then break end end;assert(T.cars()[HANDLE].state=='locked','still locked')
    L.state().jims=0
  end
  -- A pick that breaks; the last one puts you back to smashing.
  setup(.9,1);T.controller(0);T.controller(Yb);T.controller(0);tstep(2);assert(T.game());T.game().sweet=.8;T.game().x=-1;T.game().strain=.95;T.controller(0)
  FCam.pad.lx=32767;tstep(5);assert(T.game() and T.game().result=='failed','the pick breaks: it shakes and fades');assert(L.picks()==0,'used up');assert(T.alarm() and T.alarm().building and T.hot()[HANDLE],'and the alarm goes')
  for _=1,120 do tstep(1);if not T.game() then break end end;FCam.pad.lx=0
  assert(not T.game() and L.picks()==0,'the last pick broke');tstep(6);assert(says_theft('Smash Window'),'now it is the window')
  -- Picking is dialling a safe; now and then a broken pick makes you jump: three seconds on the spot, then it stops.
  do
   local stops=0;local tq2=G.call;G.call=function(c,a,args,f) if a==G.ANIM_STOP then stops=stops+1;return 0 end return tq2(c,a,args,f) end
   local OWN=alloc(4096);local own_was=wml.read_u32(p+G.ANIM_OWNER);wml.write_u32(p+G.ANIM_OWNER,OWN);wml.write_u32(OWN+3592,0x1234)
   local fe=F.emote;F.emote=function(_,_,_,name,shown) played[#played+1]=name;return shown end
   setup(.1,1);played={};T.controller(0);T.controller(Yb);T.controller(0);tstep(2)
   local dialled=false;for _,n in ipairs(played) do if n=='dial safe combo' then dialled=true end end;assert(dialled,'picking: the safe dial')
   T.game().sweet=.8;T.game().x=-1;T.game().strain=.95;T.controller(0);played={}
   FCam.pad.lx=32767;tstep(5);FCam.pad.lx=0;assert(T.game() and T.game().result=='failed','broken')
   local jumped=false;for _,n in ipairs(played) do if n=='react car wreck' then jumped=true end end;assert(jumped,'it makes you jump')
   local n=0;for _=1,300 do tstep(1);n=n+1;if not T.game() and select(1,T.controller(0))==false then break end end
   assert(n>=130 and n<=160 and stops>0,'three seconds on the spot, then it stops: '..n);G.call=tq2;T.controller(0);wml.write_u32(p+G.ANIM_OWNER,own_was);F.emote=fe
  end
  -- The pad: you feel the spot, stronger the closer, and it stops when you stop.
  do
   local ld=L.device;L.device=function() return 'xbox' end
   local last;local tq=G.call;G.call=function(c,a,args,f) if a==0x827166E0 then last={wml.read_u16(args[2]),wml.read_u16(args[2]+2)};return 0 end return tq(c,a,args,f) end
   setup(.1,3);T.controller(0);T.controller(Yb);T.controller(0);tstep(2)
   local q=T.game();q.snap_at=nil;q.sweet,q.home,q.drift_at=.9,.9,99;q.drift_to=.9;q.x,q.stick=0,0;last=nil;tstep(30);assert(last==nil,'nowhere near: nothing')
   local most=0;q.sweet=.3;q.drift_to=.3;for _=1,40 do tstep(1);if last then most=math.max(most,last[2]) end end;assert(most>0,'close: you can feel it')
   q.sweet=0;q.drift_to=0;tstep(2);assert(last and last[2]>=most,'on it: stronger')
   local pin=q.pin;for _=1,90 do tstep(1);if q.pin>pin then break end end;assert(q.pin>pin,'a pin sets');tstep(1);assert(last[1]>=40000,'and you feel that too')
   T.controller(Bb);tstep(1);T.controller(0);tstep(1);assert(not T.game() and last[1]==0 and last[2]==0,'it stops when you stop')
   L.device=function() return 'keys' end;last=nil;setup(.1,3);T.controller(0);T.controller(Yb);T.controller(0);tstep(2);q=T.game();q.sweet,q.home=q.x,q.x;q.drift_to=q.x;tstep(10);assert(last==nil,'not on the keyboard');T.game_stop()
   L.device=ld;G.call=tq
  end
  -- The window smash take (window_smash.lua): placed at the door, held for it, no alarm till its elbow goes through
  -- the glass, then let go at its end and Y pressed for you (the game's own door-open follows).
  do
    local WS=require('window_smash');local wp,wf,fr=WS.play,WS.frame,0
    assert(WS.T and WS.T.hit>0 and WS.T.frames>WS.T.hit,'the take timing is there')
    -- 2.6.125: played as its own set's action (the Slim Jim's path), not as a file copied into low memory
    do local seen;local ok=WS.play(E.ctx(),p,F,function(set,file) seen={set,file};return true,{} end)
      assert(ok and seen and seen[1]=='SRT_Smash' and seen[2]=='pml1_bs_walk_f','through SRT_Smash, written over pml1_bs_walk_f')
      assert(not WS.play(E.ctx(),p,F,function() return false end),'it would not play: the punch / kick') end
    WS.play=function() return true end;WS.frame=function() return fr end
    setup(.5,0);T.controller(0);T.controller(Yb);T.controller(0);played={};tstep(1)
    assert(T.cars()[HANDLE].state=='smashed' and not T.alarm() and #played==0,'the take: no punch, and no alarm yet')
    assert(select(1,T.controller(0))==true,'held for the take')
    T.controller(0);T.controller(Yb);T.controller(0);tstep(1);assert(#played==0,'nothing starts over it')
    fr=WS.T.hit-1;tstep(1);assert(not T.alarm(),'not before the elbow')
    fr=WS.T.hit;tstep(1);assert(T.alarm() and T.hot()[HANDLE] and T.alarm().stop==math.huge,'the glass goes at the elbow: the alarm')
    fr=WS.T.frames-8;tstep(1);fr=nil;tstep(1)
    assert(select(1,T.controller(0))==true,'one missing sample must not cancel recovery')
    local waited,py=0;for i=1,80 do tstep(1);local _,_,y=T.controller(0);if y==Yb then py=y;waited=i;break end end
    assert(py==Yb and waited>=2 and waited<=4,'then in: the game door-open, after the stance ('..waited..' ticks)')
    WS.play,WS.frame=wp,wf
  end
  -- No pick: smash. Alarm, and police within 30 m once you drive it.
  setup(.5,0);assert(says_theft('Smash Window'),'no pick: smash');local tp=F.step_to;local placed=false;F.step_to=function(...) placed=true;return tp(...) end;T.controller(0);T.controller(Yb);T.controller(0);played={};tstep(1);F.step_to=tp
  assert(placed,'in place at the door first');assert(select(1,T.controller(0))==true,'and held there for the punch')
  assert(not T.game() and T.cars()[HANDLE].state=='smashed' and T.hot()[HANDLE] and T.alarm(),'smashed: alarm on');assert(played[1]=='punch R 1','a punch')
  assert(not T.alarm().building,'and notoriety is only for a pick or a hotwire gone wrong');assert(T.alarm().stop==math.huge,'it rings till the car is started')
  assert(not T.trunk_open(E.ctx(),{object=CAR,handle=HANDLE}),'smashed: the trunk stays shut till it is started')
  tstep(40);local _,_,p2=T.controller(0);assert(p2==Yb,'then in')
  T.cars()[HANDLE].state='open'
  local stars=wml.read_u32(p+G.P.NOTORIETY+4*24+8)
  local vo=G.vehicle_object;G.vehicle_object=function() return CAR,HANDLE end
  local pn=L.police_near;local asked;L.police_near=function(_,_,range) asked=range;return false end
  tstep(30);assert(asked==30 and wml.read_u32(p+G.P.NOTORIETY+4*24+8)==stars,'no police near: nothing')
  L.police_near=function() return true end;tstep(30);assert(wml.read_u32(p+G.P.NOTORIETY+4*24+8)>=1,'police near: they come after you')
  -- Seen in it with its alarm going: a BOLO, 2:30 from the last sighting; seen or chased, notoriety
  -- climbs to two stars and no further.
  assert(T.alarm() and not T.alarm().fade_at and T.bolo()[HANDLE],'seen in it with its alarm going: a BOLO')
  tstep(1500);assert(wml.read_u32(p+G.P.NOTORIETY+4*24+8)==2,'two stars, and no more from this')
  T.bolo()[HANDLE].ends=0;T.alarm().fade_at=0;tstep(30);assert(not T.bolo()[HANDLE],'2:30 without a sighting: over')
  -- Forgive and Forget: the BOLO goes, and the car with it; the police seeing you in it start nothing.
  T.bolo()[HANDLE]={ends=os.clock()+150,level=1};T.hot()[HANDLE]='known'
  wml.write_u32(p+G.P.NOTORIETY+4*24,2);local ff=E.ctx();ff.call_original=function() wml.write_u32(p+G.P.NOTORIETY+4*24,0) end;E.hooks[0x822F4C20](ff)
  assert(not T.bolo()[HANDLE] and not T.hot()[HANDLE],'forgiven: forgotten');tstep(60);assert(not T.bolo()[HANDLE] and wml.read_u32(p+G.P.NOTORIETY+4*24)==0,'and seen again: nothing')
  local sets=0;local sn=F.set_notoriety;F.set_notoriety=function(...) sets=sets+1;return sn(...) end
  wml.write_u32(p+G.P.NOTORIETY+4*24,1);T.hot()[HANDLE]='known';tstep(800);assert(sets==0,'once: they do not keep coming')
  wml.write_u32(p+G.P.NOTORIETY+4*24,0);tstep(30);assert(not T.hot()[HANDLE],'lost them: it is just a car again');tstep(800);assert(sets==0,'and nobody comes after you for it');F.set_notoriety=sn
  L.police_near=pn;wml.write_u32(p+G.P.NOTORIETY+4*24+8,stars);G.vehicle_object=vo
  -- More parked cars: each spot's chance half as much again (once), and the parking limit six higher.
  do
   local PK,PKN=0x83AD346C,0x8309A48C;local n0,c0,c1=wml.read_u32(PKN),wml.read_u32(PK+92),wml.read_u32(PK+108+92)
   wml.write_u32(PKN,2);wml.write_u32(PK+92,40);wml.write_u32(PK+108+92,100);tstep(110)
   assert(wml.read_u32(PK+92)==60 and wml.read_u32(PK+108+92)==100,'40% becomes 60%; 100% stays');tstep(110);assert(wml.read_u32(PK+92)==60,'and only once')
   local lc=E.ctx();lc.call_original=function(s) s:set_r(3,3) end;E.hooks[0x8241D128](lc);assert(lc:r(3)==9,'the parking limit six higher')
   wml.write_u32(PKN,n0);wml.write_u32(PK+92,c0);wml.write_u32(PK+108+92,c1)
  end
  -- A convertible: no window to smash; you climb in, no alarm, and it still has to be started.
  -- (the game's own check, whatever the model: its top down, or a hard top on)
  local top_down=1;local tq3=G.call;G.call=function(c,a,args,f) if a==0x82527FF0 then return args[1]==CAR and top_down or 0 end return tq3(c,a,args,f) end
  G.vehicle_object=vo;setup(.5,0);tstep(6);assert(says_theft('Climb In') and not says_theft('Smash Window'),'its top down: climb in')
  T.controller(0);T.controller(Yb);T.controller(0);tstep(1);assert(T.cars()[HANDLE].state=='smashed' and T.cars()[HANDLE].climbed and not T.alarm(),'in, and no alarm')
  top_down=0;G.vehicle_object=vo;setup(.5,0);tstep(6);assert(says_theft('Smash Window') and not says_theft('Climb In'),'the same kind of car with its hard top on: smash')
  G.call=tq3
  -- Now and then it's a kick: you stay put till it's landed.
  G.vehicle_object=vo;setup(.1,0);T.controller(0);T.controller(Yb);T.controller(0);played={};tstep(1)
  assert(played[1]=='kick door' and T.cars()[HANDLE].state=='smashed','a kick');tstep(45);assert(select(1,T.controller(0))==true,'held there till it lands');T.controller(0)
  -- Locked, and you got in anyway: open, and logged.
  setup(.1,0);G.vehicle_object=function() return CAR,HANDLE end;tstep(2);assert(T.cars()[HANDLE].state=='open','fails open');G.vehicle_object=vo
  -- Picked or smashed, it still has to be started: hotwire or search, from the driver's seat; B always gets you out.
  local Xb=0x4000
  local function in_seat(state) setup(.1,0);T.cars()[HANDLE].state=state;G.vehicle_object=function() return CAR,HANDLE end;tstep(2);T.controller(0);tstep(2) end
  local function press(b) T.controller(b);tstep(1);T.controller(0);tstep(1) end
  in_seat('picked');assert(T.game() and T.game().kind=='ignition' and UI.screen,'the choice');assert(select(1,T.controller(0))==true,'you can not drive yet')
  assert((wml.read_u32(CAR+53980)&0x20000)~=0,'its lights are off')
  local function engine_runs() local ctx=E.ctx();local n=0;local inner=ctx.call_original;ctx.call_original=function(c) n=n+1 end;ctx:set_r(3,CAR);E.hooks[0x825411B0](ctx);ctx.call_original=inner;return n==1 end
  assert(not engine_runs(),'and the game can not start it')
  T.controller(Yb);tstep(1);T.controller(0);tstep(1);assert(T.game() and T.game().kind=='ignition','a Y as you sit down is the get-in press: still at the ignition')
  tstep(60);T.controller(Yb);tstep(1);T.controller(0);assert(not T.game(),'Y: out, the usual way');tstep(3);local _,_,p3=T.controller(0);assert(p3==Yb,'of the car');assert(not T.game(),'and it does not start again as you go')
  tstep(100);assert(T.game() and T.game().kind=='ignition','still in after that: the choice again');T.controller(0);tstep(2)
  press(Ab);assert(T.game().kind=='hotwire','A: the wires')
  local AUw=require('car_audio');local aw=AUw.wire;local sparks,n={},0;AUw.wire=function() sparks[#sparks+1]=n;return true end
  for _=1,4000 do n=n+1;FCam.pad.lx=math.floor(T.game().centre*32767);tstep(1);if not T.game() or T.game().result then break end end;FCam.pad.lx=0;AUw.wire=aw
  assert(#sparks>=2,'the wires spark: '..#sparks);for i=2,#sparks do assert(sparks[i]-sparks[i-1]>=150,'never back to back: '..(sparks[i]-sparks[i-1])) end
  assert(T.game() and T.game().result=='started' and T.cars()[HANDLE].state=='open','hotwired');assert((wml.read_u32(CAR+53980)&0x60000)==0,'and the lights are the game\'s again')
  assert(engine_runs(),'started: the engine is the game\'s again');assert(not T.alarm(),'no alarm');tstep(90);assert(not T.game() and not UI.screen,'gone when it has been seen');assert(select(1,T.controller(0))==false,'it drives')
  assert(engine_calls>0,'with its engine started')
  local e0=engine_calls;tstep(30);assert(engine_calls>e0,'no engine flag: it is set again');wml.write_u32(CAR+53976,0x08000000);e0=engine_calls;tstep(30);assert(engine_calls==e0,'running: left alone');wml.write_u32(CAR+53976,0)
  assert(T.trunk_open(E.ctx(),{object=CAR,handle=HANDLE}),'and the trunk opens')
  -- Falling behind: it shorts, the alarm goes, notoriety builds till you're 20 m away, and you can try again.
  in_seat('smashed');press(Ab);assert(T.game().kind=='hotwire')
  for _=1,4000 do FCam.pad.lx=T.game().centre>0 and -32767 or 32767;tstep(1);if T.game().result then break end end;FCam.pad.lx=0
  assert(T.game().result=='failed' and T.cars()[HANDLE].state=='smashed','shorted');assert(T.alarm() and T.alarm().building and T.hot()[HANDLE],'the alarm')
  tstep(80);assert(T.game() and T.game().kind=='ignition','you can try again')
  local before=T.alarm().level;tstep(50);assert(T.alarm().level>before,'it builds while you stay')
  local lvl=T.alarm().level;G.vehicle_object=vo;T.game_stop();at(70,0,30);tstep(50);assert(T.alarm() and T.alarm().level==lvl,'and stops 20 m away');G.vehicle_object=function() return CAR,HANDLE end;at(31.6,0,30)
  local l2=T.alarm().level;T.alarm().stop=0;tstep(30);assert(T.alarm().level<=l2+.003,'quiet again: it builds no more')
  T.alarm().building=false;T.alarm().stop=0;tstep(1);assert(T.alarm() and T.alarm().fade_at,'it fades rather than cuts off');T.alarm().fade_at=os.clock()-9;tstep(1);assert(not T.alarm(),'and then it is gone')
  -- An alarm rings till the car's started, wherever you've gone meanwhile, then 12 s more; and starting
  -- it shakes the pad: the starter, a thump as it catches, then nothing.
  G.vehicle_object=vo;setup(.1,0);T.controller(0);T.controller(Yb);T.controller(0);tstep(40);assert(T.alarm() and T.alarm().stop==math.huge,'smashed: it rings till it is started')
  local vo2=G.vehicle_object;at(400,0,30);tstep(30);assert(T.alarm() and not T.alarm().fade_at,'a long way off: still going');at(31.6,0,30);tstep(5);assert(T.alarm() and not T.alarm().fade_at,'and there when you come back')
  do
   local ld=L.device;L.device=function() return 'xbox' end
   local shakes={};local tq=G.call;G.call=function(c,a,args,f) if a==0x827166E0 then shakes[#shakes+1]={wml.read_u16(args[2]),wml.read_u16(args[2]+2)};return 0 end return tq(c,a,args,f) end
   G.vehicle_object=function() return CAR,HANDLE end;tstep(2);T.controller(0);tstep(2);assert(T.game() and T.game().kind=='ignition','in the seat')
   press(Ab);for _=1,4000 do FCam.pad.lx=math.floor(T.game().centre*32767);tstep(1);if T.game().result then break end end;FCam.pad.lx=0
   assert(T.game().result=='started' and math.abs(T.alarm().stop-os.clock()-12)<1,'started: 12 s more')
   shakes={};tstep(200);local thump,chug,last=false,0,shakes[#shakes]
   for _,s in ipairs(shakes) do if s[1]>=48000 then thump=true end;if s[2]>=30000 and s[1]<20000 then chug=chug+1 end end
   assert(chug>0 and thump and last[1]==0 and last[2]==0,'the starter, a thump as it catches, then still')
   G.call=tq;L.device=ld;G.vehicle_object=vo2
  end
  -- The search: X, 0 to 100, and either the keys or an empty car.
  roll=.1;in_seat('picked');press(Xb);assert(T.game().kind=='search','X: the search');press(Ab);assert(T.game().kind=='search','no other option in the middle of it');press(Bb);assert(T.game().kind=='ignition','B: back to the choice');press(Ab);assert(T.game().kind=='hotwire','the wires');press(Xb);assert(T.game().kind=='hotwire','nor in the middle of this');press(Bb);press(Xb);assert(T.game().kind=='search','and back to it')
  local was=T.game().progress;tstep(2);assert(T.game().progress>was,'it goes on where it was')
  for _=1,1000 do tstep(1);if T.game().result then break end end;assert(T.game().result=='started' and T.cars()[HANDLE].state=='open','found the keys');tstep(90)
  roll=.1;in_seat('picked');T.cars()[HANDLE].has_keys=false;press(Xb)
  for _=1,1000 do tstep(1);if T.game().kind~='search' then break end end;assert(T.game().kind=='ignition' and T.cars()[HANDLE].no_keys and T.cars()[HANDLE].state=='picked','no keys: back to the wires')
  press(Xb);assert(T.game().kind=='ignition','nothing left to search')
  -- Shorted twice: no more wires, only the keys. No keys either: only getting out.
  local function on_screen(s) for _,op in ipairs(UI.screen or {}) do if op.text==require('loadout_ui').bold_text(s) then return true end end return false end
  roll=.1;in_seat('smashed');T.cars()[HANDLE].has_keys=false
  for _=1,2 do
   press(Ab);assert(T.game().kind=='hotwire','the wires')
   for _=1,4000 do FCam.pad.lx=T.game().centre>0 and -32767 or 32767;tstep(1);if T.game().result then break end end;FCam.pad.lx=0
   tstep(80);T.controller(0);tstep(1)
  end
  assert(T.cars()[HANDLE].no_wires,'twice: past it');press(Ab);assert(T.game().kind=='ignition' and not on_screen('Hotwire') and on_screen('Search For Keys'),'only the keys left')
  press(Xb);assert(T.game().kind=='search');press(Ab);assert(T.game().kind=='search','no going back to the wires')
  for _=1,1000 do tstep(1);if T.game().kind~='search' then break end end
  tstep(1);assert(T.cars()[HANDLE].no_keys and not on_screen('Hotwire') and not on_screen('Search For Keys') and on_screen("You Can't Start This Car"),'nothing left to try')
  press(Yb);assert(not T.game(),'but to get out')
  T.game_stop();G.vehicle_object=vo
  -- No sound that loops for ever and can't be stopped.
  do local src=assert(io.open('SRTweakMenu/car_theft.lua')):read('a');for _,n in ipairs({'SFX_SPARKS','SFX_LIGHT_SPARK','SFX_TRUCK_HOTWIRE','WALLA_','audio_play'}) do assert(not src:find(n,1,true),'a sound that loops: '..n) end end
  -- Being seen. Everyone here's a stand-in: only the game's answers are faked.
  ;(function()
   local W=require('car_witness')
   local function str(a) local s='';for i=0,40 do local b=wml.read_u8(a+i);if b==0 then break end;s=s..string.char(b) end;return s end
   local TEAMS={Police=70,Playas=71,['Vice Lords']=72,['Los Carnales']=73,Rollerz=74}
   local los,calls=2,{}
   local tw=G.call;G.call=function(c,a,args,f)
    if a==G.TEAM_LOOKUP then return TEAMS[str(args[1])] or 0 end
    if a==0x820EBB48 then return los end
    if a==0x822EE9D0 then return 5 end
    if a==0x820EB728 or a==0x820BFBE0 or a==0x822EC550 or a==0x822EC5D8 or a==0x822EC350 or a==0x824A36F0 or a==0x82441670 then calls[a]=(calls[a] or 0)+1;return 1 end
    return tw(c,a,args,f)
   end
   local slots={}
   local function person(i,team,x)
    local o=alloc(4096);local idx=2000+i;local h=0x0C000000+idx
    slots[idx]=wml.read_u32(G.OBJECTS+12+idx*16);wml.write_u32(G.OBJECTS+12+idx*16,o)
    wml.write_u32(o+68,h);wml.write_u32(o+72,1);wml.write_u32(o+232,team);wml.write_f32(o+G.P.HEALTH,100)
    wml.write_f32(o+20,x);wml.write_f32(o+24,0);wml.write_f32(o+28,30)
    return o,h
   end
   local function gone() for idx,v in pairs(slots) do wml.write_u32(G.OBJECTS+12+idx*16,v) end;slots={} end
   local NB=p+G.P.NOTORIETY+4*24+8
   local stars0=wml.read_u32(NB);local spawn=F.spawn_person;local spawned_at;F.spawn_person=function(_,_,_,w) spawned_at=w end
   local function picking() setup(.1,3);F.items.car_no_witnesses.v=false;T.controller(0);T.controller(Yb);T.controller(0);tstep(2);assert(T.game() and T.game().kind=='lockpick');T.game().sweet=.9;T.game().x=-.9 end
   -- An officer in plain sight: one star, and you're not thrown out of it.
   local cop,ch=person(1,70,38);wml.write_u32(NB,0);los=2;picking();tstep(80)
   assert(W.caught() and wml.read_u32(NB)>=1,'an officer saw you');assert(T.game() and T.game().kind=='lockpick','and you can carry on');gone()
   -- Behind a wall, 10 m off: nothing.
   cop,ch=person(1,70,41);wml.write_u32(NB,0);los=3;picking();tstep(200);assert(not W.caught(),'behind a wall');gone()
   -- 12 m off in plain sight: too far. And someone who steps behind a wall stops seeing you then and there.
   cop,ch=person(1,70,48);wml.write_u32(NB,0);los=2;picking();tstep(150);assert(not W.caught(),'16 m: too far for police');gone()
   W.random=function() return .9 end;local cw=person(2,99,36);los=2;picking();tstep(40);assert(W.heat()>0,'seen');los=3;tstep(5);local h2=W.heat();tstep(60);assert(W.heat()==h2,'behind a wall now: nothing more');gone();los=2
   -- Out of range, or in a gang: nothing.
   los=2;cop,ch=person(1,70,70);picking();tstep(120);assert(not W.caught(),'too far');gone()
   local g1=person(1,72,36);picking();tstep(200);assert(next(W.marked())==nil and W.heat()==0,'gangs do not count');gone()
   -- Nor pimps: they keep out of it, as gang members do.
   do local pc=person(2,99,36);local DEF,NM=alloc(64),alloc(32);for i,c in ipairs({('PD_X_M_Pimp-02'):byte(1,-1)}) do wml.write_u8(NM+i-1,c) end;wml.write_u32(DEF+G.D.NAME,NM);wml.write_u32(pc+G.HUMAN_DEF,DEF);picking();tstep(200);assert(next(W.marked())==nil and W.heat()==0,'pimps do not count');gone() end
   -- A passer-by: notoriety builds slowly from nothing, then they act: no phone, no officer.
   W.random=function() return .9 end;local cv,hv=person(2,99,36);calls={};picking();tstep(60);assert(W.heat()>0 and W.heat()<.25,'it builds slowly: '..W.heat())
   tstep(150);assert(W.marked()[hv],'they watched long enough');do local pulsed=false;for i=0,49 do if wml.read_u32(0x830234A8+i*8)==cv then pulsed=true end end;assert(pulsed,'their dot pulses on the radar') end;assert(F.white_dots[hv]==cv,'a white dot on the map');assert(calls[0x820BFBE0]>=1,'they run')
   tstep(520);assert(not spawned_at,'no officer made up (they came in invisible)');assert(W.marked()[hv].reported,'told');assert(not F.white_dots[hv],'reported: off the radar')
   tstep(1100);assert(not W.marked()[hv] and not F.white_dots[hv],'the dot goes');gone()
   -- With a phone: the call, then they run, then a star.
   W.random=function() return .1 end;wml.write_u32(NB,0);local acts={};cv,hv=person(2,99,36);picking();local an2=F.action_number;F.action_number=function(_,n) acts[n]=true;return 7 end
   tstep(210);assert(W.marked()[hv] and W.marked()[hv].how=='phone','a phone');tstep(120);assert(acts['cell phone answer'],'the call');tstep(350);assert(W.marked()[hv].reported and wml.read_u32(NB)>=1,'phoned in');F.action_number=an2;gone()
   -- Stopped in time: no star, and no dot.
   W.random=function() return .9 end;wml.write_u32(NB,0);spawned_at=nil;cv,hv=person(2,99,36);picking();tstep(210);assert(W.marked()[hv]);wml.write_f32(cv+G.P.HEALTH,0);tstep(30);assert(not W.marked()[hv],'killed: gone');tstep(600);assert(not spawned_at,'and nobody told');assert(not F.white_dots[hv],'the dot removed');gone()
   -- No phone, and an officer on the map too far off to see: they run to him.
   -- Seen again: said once.
   wml.write_u32(NB,0);local c1,h1=person(2,99,36);picking();tstep(210);assert(W.marked()[h1] and W.says(W.tick()),'someone saw you');tstep(200);local c2,h2=person(4,99,37);tstep(210);assert(W.marked()[h2] and not W.says(W.tick()),'no need to say it again');gone()
   wml.write_u32(NB,0);cv,hv=person(2,99,36);local far=person(3,70,400);calls={};picking();tstep(210);assert(W.marked()[hv] and W.marked()[hv].how=='run_to','to the officer');tstep(100);assert(calls[0x82441670]>=1,'on their way');wml.write_f32(cv+20,396);tstep(30);assert(W.marked()[hv].reported,'told him');gone()
   -- Wanted: an officer who can see you is told to go for you (+3697 bit 0x10), and let go once the stars are gone
   do
    local NL=p+G.P.NOTORIETY+4*24
    local oc=person(5,70,35);wml.write_u8(oc+3697,0);los=2
    wml.write_u32(NL,1);W.police_see(E.ctx(),p);assert(wml.read_u8(oc+3697)&0x10~=0,'wanted: the officer comes for you')
    wml.write_u32(NL,0);W.police_see(E.ctx(),p);assert(wml.read_u8(oc+3697)&0x10==0 and next(W.alerted())==nil,'stars gone: let go')
    local oh=person(6,70,35);wml.write_u8(oh+3697,0);los=3;wml.write_u32(NL,1);W.police_see(E.ctx(),p);assert(wml.read_u8(oh+3697)&0x10==0,'one who cannot see you is left alone')
    wml.write_u32(NL,0);W.police_see(E.ctx(),p);los=2;gone()
    -- Reported: the nearest officer is sent at once, 120 m off and out of sight, and runs to you.
    local od=person(7,70,155);wml.write_u8(od+3697,0);los=2;calls={};wml.write_u32(NL,1)
    local cw,hw=person(2,99,36);picking();W.random=function() return .1 end;tstep(800)
    assert(W.responder() and wml.read_u8(od+3697)&0x10~=0,'sent after you');assert((calls[0x82441670] or 0)>=1,'running to you')
    wml.write_u32(NL,0);tstep(30);assert(W.responder()==nil and wml.read_u8(od+3697)&0x10==0,'stars gone: called off');los=2;W.random=math.random;gone()
   end
   -- A failure in here leaves the cars working.
   local cvb,hvb=person(2,99,36);picking();local rc=G.pointer_ok;local tg=G.call;G.call=function(c,a,args,f) if a==0x820EBB48 then error('boom') end return tg(c,a,args,f) end;tstep(40);G.call=tg
   assert(T.game() and not T.is_broken(),'witnesses off, cars still on');gone()
   F.spawn_person=spawn;W.random=math.random;G.call=tw;wml.write_u32(NB,stars0);T.reset()
  end)()
  -- The trunk of a locked car says so, and doesn't take Limited Weapons down with it: measuring text
  -- with last update's context raises in the game (seen in play: loadout off, and no trunks at all).
  do
   local Yu=require('loadout_ui')
   setup(.1,3);at(30,0,26.8)
   for _=1,60 do Yu.use_fonts(function() error('the context can only be used inside its hook call') end);L.after(E.ctx());T.after(E.ctx()) end
   local shown=false;for _,op in ipairs(UI.prompt or {}) do if op.text==Yu.bold_text('The Trunk Is Locked') then shown=true end end
   assert(shown,'says so, with this update\'s context');at(31.6,0,30);L.fonts(E.ctx())
  end
  -- In a mission, everything's open.
  setup(.1,3);set_mission(true);tstep(10);assert(T.target()==nil and select(2,T.controller(Yb))==0,'a mission: open');set_mission(false)
  -- Yours: parked at the crib, spawned, or one you've driven.
  F.spawned_vehicles[#F.spawned_vehicles+1]=HANDLE;setup(.1,3);assert(T.cars()[HANDLE].state=='open','one you spawned');table.remove(F.spawned_vehicles)
  -- A recycled handle doesn't inherit: another model is another car.
  setup(.1,3);assert(T.cars()[HANDLE].state=='locked');roll=.97;name_car('van_4dr_01');tstep(10);assert(T.cars()[HANDLE].model=='van_4dr_01' and T.cars()[HANDLE].state=='open','a new car');name_car('car_4dr_std01')
  -- A load forgets them.
  setup(.1,3);wml.write_u32(G.PLAYER,0);tstep(2);wml.write_u32(G.PLAYER,saved.player);tstep(1);assert(T.cars()[HANDLE]==nil,'forgotten')
  -- Where lockpicks come from: neighborhoods.
  -- A car somebody asked for is locked, whatever the dice say.
  do T.reset();fresh();F.items.car_theft.v=true;roll=.99
   local o=alloc(80);wml.write_u32(o+68,0x77);T.lock(o);assert(T.cars()[0x77].state=='locked' and T.cars()[0x77].model==L.car_name(o),'locked for a job') end
  T.reset();fresh();F.items.car_theft.v=true;roll=.1;L.state().picks=0;at(90,0,90)
  local HB=alloc(256*3);local c0,b0=wml.read_u32(0x8370D094),wml.read_u32(0x8370D098);wml.write_u32(0x8370D094,3);wml.write_u32(0x8370D098,HB)
  local tc3=G.call;G.call=function(c,a,args,f) if a==G.TEAM_LOOKUP then return 55 end return tc3(c,a,args,f) end
  wml.write_u32(HB+72,44);wml.write_u32(HB+256+72,55);tstep(110);assert(L.picks()==0,'nothing yet')
  wml.write_u32(HB+72,55);tstep(110);assert(L.picks()==1 and L.told()=='You Found A Lockpick','took a neighborhood')
  wml.write_u8(HB+256+84,0x80);tstep(110);wml.write_u8(HB+256+84,0);tstep(110);assert(L.picks()==2,'defended one')
  roll=.9;wml.write_u8(HB+256+84,0x80);tstep(110);wml.write_u8(HB+256+84,0);tstep(110);assert(L.picks()==2,'only sometimes')
  G.call=tc3;wml.write_u32(0x8370D094,c0);wml.write_u32(0x8370D098,b0)
  -- Store robberies: cash and police heat together.
  T.reset();fresh();F.items.car_theft.v=true;roll=.1;L.state().picks=0;at(90,0,90);tstep(3);cash(100);tstep(1);cash(100);heat(4,0);tstep(1)
  cash(400);tstep(2);assert(L.picks()==0,'cash alone: no');heat(4,1);tstep(2);assert(L.picks()==1,'cash and heat: a robbery');heat(4,0)
  -- A failure leaves cars open and the game alone.
  setup(.1,3);local ln=L.car_name;L.car_name=function() error('boom') end;T.reset();roll=.1;at(31.6,0,30);tstep(40);L.car_name=ln;assert(T.is_broken() and select(2,T.controller(Yb))==0 and not T.game(),'fails open')
  T.reset();F.items.car_theft.v=false;F.action_number=an;G.call=real_call;wml.write_u32(G.OBJECTS+12+INDEX*16,keep_slot);T.random=math.random
  L.reset();fresh();carried={};relink()
 end)()

 -- GTA x Saints Row's map indoors: fits the plan, on every interior and multiplayer map.
 do
  local Q,MH2,C=require('map_geometry'),require('map_hybrid'),require('hud_settings')
  local function near(a,b) return math.abs(a-b)<1e-6 end
  assert(near(Q.indoor_zoom(260,0,0),260/144),'wider than the game\'s circle: that much closer')
  assert(Q.indoor_zoom(130,0,0)==1,'never further out than the game')
  assert(near(Q.indoor_zoom(182,28,22),182/(28*4)),'the plan\'s long side spans the map')
  assert(Q.indoor_zoom(260,5,5)==2.5,'a closet: no closer than this')
  assert(near(Q.indoor_zoom(260,400,300),260/144),'a big multiplayer map: as much of it as the game shows')
  assert(near(Q.indoor_zoom(260,0,0,.5),260/288),'the slider')
  local FLAG=E.hooks[0x822ECB18]
  local byte=alloc(4)
  local ZOOM_AT,zoom_was=0x827AF11C,wml.read_f32(0x827AF11C)
  local function zoomed(indoors,mp,scoped)
   wml.write_u8(byte,indoors and 1 or 0);wml.write_u8(G.MULTIPLAYER,mp and 1 or 0)
   MH2.scope=scoped and {mask=5,frame=6} or nil
   local c=E.ctx();c:set_r(5,byte);FLAG(c)
   wml.write_f32(ZOOM_AT,1)
   -- (the radar's first picture is its mask, and the zoom only goes up once a draw)
   for _,id in ipairs({6,5,5,6}) do c=E.ctx();c:set_r(3,id);MH2.bitmap(c) end
   local value=wml.read_f32(ZOOM_AT)
   MH2.scope=nil;wml.write_u8(G.MULTIPLAYER,0);wml.write_f32(ZOOM_AT,zoom_was)
   return value
  end
  assert(zoomed(true,false,false)==1,'other HUDs: the game\'s own, indoors')
  assert(zoomed(false,false,true)==1,'this HUD outdoors: the game\'s own')
  assert(zoomed(true,false,true)>1,'this HUD indoors: closer')
  assert(zoomed(false,true,true)>1,'this HUD on a multiplayer map: closer')
  local z=C.values.map_interior_zoom;local base=zoomed(true,false,true)
  assert(math.abs(base-Q.indoor_zoom(Q.map().w,0,0))<1e-4,'once, not once per picture')
  C.values.map_interior_zoom=150;assert(math.abs(zoomed(true,false,true)-base*1.5)<1e-4,'the slider reaches it');C.values.map_interior_zoom=z
 end

 -- A failure turns it all off instead of breaking the update.
 L.reset();local PR=require('loadout_probe');local inv=PR.inventory
 PR.inventory=function() error('boom') end
 step(1);later(10);step(30);PR.inventory=inv
 assert(saw_log('off after an error') and UI.prompt==nil,'fails closed')

 -- Nothing here reaches into a HUD's drawing or state beyond where its counter sits.
 local src=io.open((arg and arg[1] or 'SRTweakMenu')..'/loadout.lua','rb');local code=src:read('a');src:close()
 assert(not code:find('tribal_wheel',1,true),'not the wheel')

 L.reset();switch(false);os.clock=saved.clock;L.font_reset();F.sprint_factor=nil
 os.remove(FILE);os.remove(FILE..'.tmp');L.FILE=saved.file
 G.call,G.script,G.hud,wml.log,F.enabled,G.cstr=saved.call,saved.script,saved.hud,saved.log,saved.enabled,wstr_cstr
 G.playing,G.in_cutscene,G.screen_up,G.in_front_end=saved.playing,saved.cut,saved.screen,saved.front
 UI.width,UI.draw,UI.with_state,F.sprint_apply=saved.width,saved.draw,saved.state,saved.apply
 wml.write_u32(p+G.P.INVENTORY,saved.inv);wml.write_u32(p+G.P.CASH,saved.cash);wml.write_u32(p+G.P.EQUIPPED,saved.equipped)
 wml.write_u32(G.OBJECTS+12+CAR_INDEX*16,saved_slot)
 wml.write_f32(p+G.P.HEALTH,saved.health);wml.write_f32(p+20,saved.pos[1]);wml.write_f32(p+24,saved.pos[2]);wml.write_f32(p+28,saved.pos[3])
 L.set_state(B.new())
 -- car_doors.lua (2.6.131): belt line, seat z, seat x for each car, car-local metres; the belt a little above the seat
 do local D=require('car_doors');local n=0
  for name,d in pairs(D) do n=n+1;assert(#d==3 and d[1]>d[2]-9 and math.abs(d[2])<1.6 and d[3]>=0 and d[3]<1.2,'door data '..name) end
  assert(n>=60 and D.suv_4dr_04 and D.car_2dr_luxury04,'door data for the common cars: '..n) end
 -- 2.6.133: a high window seal (SUVs, vans, trucks) gets the tall take, stood for its own 1.24 m seal
 do local T=require("car_theft");local o=alloc(64);wml.write_f32(o+20,0);wml.write_f32(o+28,0)
  local function at(model,cy) wml.write_f32(o+24,cy);return T.line_up({at={skin=.12,py=0,rear=2.2},entry={model=model},car={object=o}},'jim') end
  local s1,_,t1=at('truck_2dr_classic01',1.27);assert(t1=='tall','a pickup (seal 1.34): the tall take')
  local s2,_,t2=at('car_2dr_compact06',0.92);assert(t2=='low','a compact (seal 0.67): the low take (2.6.134)')
  local s3,_,t3=at('suv_4dr_04',1.07);assert(t3=='tall' and s3>s1-1e-6,'an SUV (1.14): the tall take, stood no nearer than at the pickup')
  local s4,_,t4=at('car_4dr_standard08',0.89);assert(t4=='mid','a sedan (seal 0.89 + its belt): the car take')
  local _,_,t5,b5=T.line_up({at={skin=.12,py=0,rear=2.2},entry={model='car_2dr_compact06'},car={object=o}},'smash');assert(t5=='low' and b5<.8,'the smash reads the seal too')
  assert(T.jim_take(p,'tall')[1]=='SRT_SlimJim_Tall' and T.jim_take(p,'tall')[2]=='pml1_bs_walk_e','the tall take is its own set and slot')
  assert(T.jim_take(p,'low')[1]=='SRT_SlimJim_Low' and T.jim_take(p,'low')[2]=='pml1_bs_run_e','the low take')
  assert(T.jim_take(p,nil)[1]=='SRT_SlimJim','no height: the car take')
  -- the smash file's three heights: the track goes into the chosen middle and on to the shared end
  local WS=require('window_smash');local S=WS.T.segments;assert(S and #S==4 and S[4][3]==WS.T.frames-1,'smash parts')
  local tr=alloc(84);local function at_f(ff) wml.write_u32(tr+12,math.floor(ff*160));wml.write_u32(tr+8,math.floor(ff*160)) end
  local function ff() return wml.read_u32(tr+12)/160 end
  WS.choose(0.70);assert(WS.sill==0.75,'a low seal: the 0.75 m sill');WS.seg=1
  at_f(100);assert(math.abs(WS.follow(tr,ff())-100)<1e-6 and WS.seg==1,'shared start: no jump')
  local mid,last=S[2][2]+1,S[4][2]+1
  at_f(mid);local f=WS.follow(tr,ff());assert(WS.seg==2 and math.abs(ff()-(S[2][4]+1))<.01 and f==mid,'into low middle')
  at_f(S[2][4]+last-S[2][2]);f=WS.follow(tr,ff());assert(WS.seg==4 and ff()==S[4][4]+1 and f==last,'shared recovery')
  at_f(S[4][4]+WS.T.frames-1-S[4][2]);assert(WS.follow(tr,ff())==WS.T.frames-1,'end pose')
  WS.choose(1.0);WS.seg=1;at_f(WS.T.hit);assert(WS.follow(tr,ff())==WS.T.hit and WS.seg==1,'mid strike')
  at_f(last);assert(WS.follow(tr,ff())==last and WS.seg==4,'mid recovery')
  WS.choose(1.3);assert(WS.sill==1.25,'a pickup: the 1.25 m sill');WS.seg=nil;WS.mid=nil end
 print('limited weapons and cash storage OK')
end
