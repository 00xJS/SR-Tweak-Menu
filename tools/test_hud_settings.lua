return function(E)
 local H,G,C,M,L,F=require('tribal_hud'),require('game'),require('hud_settings'),require('hud_motion'),require('hud_layout'),require('features')
 local wf,w32=wml.write_f32,wml.write_u32
 local saved={};for k,v in pairs(C.values) do saved[k]=v end
 local oldfile=C.file;C.file='tools/test_hud_preferences.tmp'
 local function defaults() for _,s in ipairs(C.schema) do C.values[s.key]=s.default end;C.values.design=1;C.values.homies_placement=3;C.values.design=1;C.values.homies_placement=3;M.reset() end
 defaults()
 local page=F.items.sr22_hud_settings.open()
 assert(page.title=='HUD Options' and page.rows[1]==F.items.tribal_hud and page.rows[2].id=='sr22_design' and page.rows[3].id=='hud_default_plus' and page.rows[4].id=='hud_sr22','HUD Options: switch, design, a page per design')
 local ex={};for _,r in ipairs(page.rows) do if r.id then ex[r.id]=true end end
 assert(page.rows[5].id=='hud_map_hybrid' and page.rows[6].id=='hud_e3_2005' and page.rows[7].id=='hud_gta6' and page.rows[8].kind=='header' and page.rows[8].label=='Extra Visuals' and ex.low_health_fx and ex.low_sprint_fx and ex.low_health_echo,'Extra Visuals last')
 local dp={};for _,r in ipairs(page.rows[3].open().rows) do if r.key then dp[r.key]=true end end
 assert(not dp.camera and not dp.money_x and not dp.money_y and not dp.design and dp.motion and dp.homies_x,'Default+: no depth, no money position')
 local rows={};for _,r in ipairs(page.rows[4].open().rows) do rows[r.id]=r end
 assert(rows.sr22_motion and rows.sr22_camera and rows.sr22_money_x,"SR '22: motion, depth, money position")
 local c=E.ctx()
 F.adjust(c,rows.sr22_camera,-1);assert(C.values.camera==95,'real menu slider updates sensitivity')
 F.toggle(c,rows.sr22_impacts);assert(not C.values.impacts,'situational toggle works separately')
 F.activate(c,rows.sr22_reset);assert(C.values.impacts and C.values.camera==100,'reset refreshes settings and rows')
 for _,s in ipairs(C.schema) do if s.min then
  C.set(s.key,-100000);assert(C.values[s.key]==s.min,'clamp lower bound')
  C.set(s.key,100000);assert(C.values[s.key]==s.max,'clamp upper bound')
 end end
 C.flush(os.clock(),true);C.load(C.file)
 assert(C.values.money_x==1235 and C.values.homies_y==365,'preferences persist without executable config')
 local f=assert(io.open(C.file,'wb'));f:write('layout_version=2\ncamera=nan\nmoney_x=999999\nunknown=1\nhomies_y=-900\nmotion=false\n');f:close()
 C.load(C.file);assert(C.values.camera==100 and C.values.money_x==1235 and C.values.homies_y==65 and not C.values.motion,'invalid preferences are bounded or defaulted')
 os.remove(C.file);defaults()
 local function update(s,t)
  s.player=E.player;s.armed=true;s.on_foot=true;s.health=1;s.sprint=s.sprint or 1
  return H.update(s,t)
 end
 H.motion=nil
 assert(not update({sprint=.3},0).sprint_warning,'sprint above native exhaustion threshold stays unlit')
 assert(update({sprint=0,exhausted=true},.1).sprint_warning,'empty/exhausted starts glow')
 assert(update({sprint=.7,exhausted=true},.2).sprint_warning,'native exhaustion keeps warning beyond forty percent')
 assert(update({sprint=.7,exhausted=false},.3).sprint_warning,'exhaustion clearing starts a gentle release')
 assert(not update({sprint=.7,exhausted=false},1).sprint_warning,'exhaustion release settles completely')
 local function count(ops,tag) local n=0;for _,op in ipairs(ops) do if op.tag==tag then n=n+1 end end;return n end
 local UI=require('gameui');local ready=UI.bitmap_ready;UI.bitmap_ready=function() return true end
 local base={health=1,sprint=1,weapon_icon=350,respect_text='2'}
 local melee=H.build(nil,base)
 assert(count(melee,'brush')==0,'melee/fists omit paint immediately')
 for _,op in ipairs(melee) do if op.tag=='weapon' then assert(math.abs(op.x+op.w/2-(H.LAYOUT.x+148*H.LAYOUT.scale))<1e-6,'melee/fist centres in panel') end end
 base.ammo_text='12/88';local gun=H.build(nil,base)
 assert(count(gun,'brush')==4 and count(gun,'health_stroke')==4 and count(gun,'sprint_gloss_rim')==4,'guns restore paint and polished meters')
 local function bounds(ops,tag)
  local left,right,top,bottom
  for _,op in ipairs(ops) do if op.tag==tag then
   local b=op.ink;left=math.min(left or b[1],b[1]);right=math.max(right or 0,b[1]+b[3])
   top=math.min(top or b[2],b[2]);bottom=math.max(bottom or 0,b[2]+b[4])
  end end
  return left,right,top,bottom
 end
 local cl,cr,ct,cb=bounds(gun,'clip_digit');local rl,rr,rt,rb=bounds(gun,'reserve_digit')
 assert(math.abs((cl+cr)/2-222)<1e-6 and cl==rl and cb<rt and rt-cb<12 and cb-ct>rb-rt,'large clip centred; smaller reserve left edge exactly aligned and spacing controlled')
 for _,line in ipairs({'1/12','12/999','999/1','00/00'}) do
  base.ammo_text=line;local ops=H.build(nil,base)
  local a=bounds(ops,'clip_digit');local b=bounds(ops,'reserve_digit');assert(math.abs(a-b)<1e-6,'reserve alignment across digit widths')
 end
 local function low(text,capacity,maximum,single)
  return H.ammo_warning({ammo_text=text,weapon_data={capacity=capacity,maximum=maximum,single=single}})
 end
 assert(low('3/80',12,120) and not low('4/80',12,120),'magazine warning respects actual capacity')
 local a,b=low('12/0',12,120);assert(a and b,'empty reserve warns even with full clip')
 assert(not low('1/5',1,100,true) and low('1/0',1,100,true),'RPG only warns on final round')
 assert(not low('2',1,30,true) and low('1',1,30,true),'throwable only warns on last one')
 assert(not low('<img ui_hud_infinity>',0,0,true),'infinite total never warns')
 assert(not select(2,low('2/<img ui_hud_infinity>',12,120)),'infinite reserve never warns as low total')
 local item,ammo,info,name=0x5BA00000,0x5BA01000,0x5BA02000,0x5BA03000
 local equipped=wml.read_u32(E.player+G.P.EQUIPPED)
 w32(E.player+G.P.EQUIPPED,item);w32(item+16,ammo);w32(ammo+8,info);w32(info,name)
 for i=1,#'rpg_launcher' do wml.write_u8(name+i-1,('rpg_launcher'):byte(i)) end
 wml.write_u8(name+#'rpg_launcher',0);wml.write_u16(info+104,1);wml.write_u16(info+106,30)
 assert(H.weapon_data(E.player).single and H.weapon_data(E.player).capacity==1,'runtime weapon data identifies RPG from native record')
 w32(E.player+G.P.EQUIPPED,equipped)
 base.ammo_text='3/42';base.weapon_data={capacity=12,maximum=120};base.time=0
 local glow=H.build(nil,base);assert(count(glow,'ammo_warning')>0,'low ammo has a feathered red aura')
 for _,op in ipairs(glow) do if op.tag=='clip_digit' then assert(op.colour[1]>op.colour[2]*2,'low clip red face') end end
 -- Every piece uses one common group transform, including the same scale.
 base.camera_x=0;base.camera_y=0;base.impact_x=0;base.impact_y=0
 local still=H.build(nil,base)
 base.camera_x=.7;base.camera_y=.6;base.impact_x=3;base.impact_y=5
 local moving=H.build(nil,base);local k=1+.6*.006
 for i,op in ipairs(moving) do
  local p=still[i]
  assert(math.abs(op.w/p.w-k)<1e-6 and math.abs(op.h/p.h-k)<1e-6,'shared uniform scale')
  local cx=H.LAYOUT.x+148*H.LAYOUT.scale;local cy=H.LAYOUT.y+70*H.LAYOUT.scale
  assert(math.abs(op.x-(cx+(p.x-cx)*k+(-.7*3+3)*H.LAYOUT.scale))<1e-6,'shared horizontal transform')
  assert(math.abs(op.y-(cy+(p.y-cy)*k+(-.6*2+5)*H.LAYOUT.scale))<1e-6,'shared vertical transform')
 end
 C.values.motion=false;local off=H.build(nil,base)
 for i,op in ipairs(off) do assert(op.x==still[i].x and op.y==still[i].y,'motion off is fully steady') end
 defaults()
 local function sample(t,y,vy,vehicle,speed,x)
  M.sample({player=E.player,health=100,x=x or 0,y=y,z=0,vy=vy,vehicle=vehicle,speed=speed or 0},t)
 end
 sample(0,20,0);sample(.05,19,-8);sample(.1,15,-12);sample(.15,12,-14);sample(.2,12,0)
 assert(#M.events==1 and M.events[1].kind=='fall','high landing triggers on arrest of downward velocity')
 local x,y=M.offset(.26);assert(x==0 and y>0,'high landing first slams downward')
 x,y=M.offset(1.1);assert(x==0 and y==0,'landing settles completely')
 M.reset();sample(0,1,0,123,24);sample(.05,1,-2,nil)
 assert(#M.events==0,'fast exit waits for world contact')
 M.note_contact(E.player,.1);sample(.12,1,0,nil)
 assert(#M.events==1 and M.events[1].kind=='bail','fast vehicle exit triggers on world contact')
 x,y=M.offset(.2);assert(x~=0 and y~=0,'bail reacts on both axes')
 M.reset();sample(0,1,0,123,3);sample(.05,1,0,nil);assert(#M.events==0,'normal car exit stays steady')
 M.reset();sample(0,20,-10);sample(.05,0,0,nil,0,100);assert(#M.events==0,'teleport is not an impact')
 local player=G.player;G.player=function() return E.player end
 local attacker=0x5BA04000;w32(attacker+G.P.TYPE,1)
 M.reset();M.car_hit(E.player,attacker,20,0);assert(#M.events==0,'human damage is not car shake')
 w32(attacker+G.P.TYPE,5);M.car_hit(E.player,attacker,20,0)
 assert(#M.events==1 and M.events[1].kind=='car','vehicle damage triggers horizontal shake')
 x,y=M.offset(.15);assert(x~=0 and y==0,'car hit is horizontal')
 C.values.impacts=false;M.trigger('car',1,1);x,y=M.offset(1);assert(x==0 and y==0,'situational off clears active impulses')
 G.player=player;defaults()
 -- Native follower layout moves complete slots, restores shared anchors even
 -- when a draw throws, and has no dependence on HUD camera or impact state.
 local enabled=L.enabled;L.enabled=function() return true end
 local old={};for _,addr in ipairs({0x8370E28C,0x8370E390,0x8301AF48,0x8301AF4C,0x8301AF58,0x8301AF5C,0x8301AF68,0x8301AF6C}) do old[addr]=wml.read_u32(addr) end
 local h=E.ctx();local calls=0
 h.call_original=function()
  calls=calls+1
  assert(wml.read_u32(0x8370E28C)==0 and wml.read_u32(0x8301AF48)==1190 and wml.read_u32(0x8301AF68)==1082,'three top-right follower slots')
 end
 E.hooks[L.ADDR.homies](h);assert(calls==1,'native portraits/arcs run')
 for addr,v in pairs(old) do assert(wml.read_u32(addr)==v,'all shared HUD anchors restored') end
 h.call_original=function() error('simulated homie draw error') end
 E.hooks[L.ADDR.homies](h)
 for addr,v in pairs(old) do assert(wml.read_u32(addr)==v,'failed native draw restores shared anchors') end
 L.failed=false;L.enabled=enabled
 local x1,y1=L.money_position(100,1,1,0,0)
 base.impact_x=7;base.camera_x=1
 local x2,y2=L.money_position(100,1,1,0,0)
 assert(x1==1170 and y1==565 and x1==x2 and y1==y2,'compact money right alignment ignores main HUD motion')
 -- Money relocation modifies only draw arguments and keeps native alpha,
 -- font, currency string and registers intact outside its own native call.
 local measure=E.fake[0x8264EF48]
 E.fake[0x8264EF48]=function(ctx) w32(ctx.regs[3],100);w32(ctx.regs[4],24) end
 local scales={};for _,addr in ipairs({0x82FFB4EC,0x82FFB4E8,0x82FFB4F4,0x82FFB4F0}) do scales[addr]=wml.read_u32(addr) end
 wf(0x82FFB4EC,1);wf(0x82FFB4E8,1);w32(0x82FFB4F4,0);w32(0x82FFB4F0,0)
 L.enabled=function() return true end
 local motion_was=H.motion;H.motion=nil
 local text=E.ctx();text.regs[3]=20;text.regs[4]=30;text.regs[5]=0x5BB00000;text.regs[10]=99;text.fregs[1]=1;text.fregs[2]=.4
 text.call_original=function()
  assert(text:r(3)==1170 and text:r(4)==565 and text:f(1)==.65 and text:f(2)==.4 and text:r(5)==0x5BB00000,'native money content and fade preserved at compact position')
 end
 local money=E.ctx();money.call_original=function() E.hooks[L.ADDR.money_text](text) end
 E.hooks[L.ADDR.money](money)
 H.motion=motion_was
 assert(not L.money and text:r(3)==20 and text:r(4)==30 and text:f(1)==1,'money scope and argument restoration')
 -- The same shared native hook still draws every extra homie. They wrap to
 -- extra rows, all in the right region, rather than travelling across screen.
 local original={}
 for _,addr in ipairs({E.player+2096,E.player+4012,0x8370E28C,0x8370E390,0x8301AF48,0x8301AF4C,0x8301AF58,0x8301AF5C,0x8301AF68,0x8301AF6C}) do original[addr]=wml.read_u32(addr) end
 for i=0,199,4 do original[E.player+2100+i]=wml.read_u32(E.player+2100+i) end
 w32(E.player+2096,7);w32(E.player+4012,1)
 for i=0,9 do w32(E.player+2100+i*20,100+i) end
 local heads=E.ctx();heads.regs[3]=E.player;heads.fregs[1]=.6
 local passes=0
 heads.call_original=function()
  assert(wml.read_u32(E.player+2100)==100+passes*3,'each original homie pass sees its own party entries')
  assert(wml.read_u32(0x8301AF48)==1190 and wml.read_u32(0x8301AF68)==1082 and wml.read_u32(0x8301AF4C)==105+passes*54,'extra homie rows remain top-right and steady')
  passes=passes+1
 end
 E.hooks[L.ADDR.homies](heads)
 assert(passes==3 and wml.read_u32(E.player+2096)==7,'all seven homies preserved by shared layout hook')
 for i=0,9 do assert(wml.read_u32(E.player+2100+i*20)==100+i,'party list restored after native draws') end
 for addr,v in pairs(original) do w32(addr,v) end
 for addr,v in pairs(scales) do w32(addr,v) end
 E.fake[0x8264EF48]=measure;L.enabled=enabled
 UI.bitmap_ready=ready;C.values=saved;C.dirty=false;C.file=oldfile;M.reset();H.motion=nil
 print('SR22 settings: exhaustion recovery, weapon-type ammo warnings, melee layout, aligned Helvetica ammo, glossy meters, whole HUD motion, car/fall/bail events, steady followers/money and bounded saved sliders OK')
end

