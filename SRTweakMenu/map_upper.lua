-- GTA x Saints Row: side-profile firearms, native melee, Compacta counts, cash and heat.
local G,UI=require('game'),require('gameui')
local sprites,F=require('map_weapon_sprites'),require('map_font')
local C,Q,N=require('hud_settings'),require('map_geometry'),require('map_notoriety')
local U={ids={},count=-1}
local r=wml.read_u32
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
function U.name(ctx,id)
 local count=r(0x8370DD60)
 if count~=U.count then
  U.count=count;U.ids={}
  for name in pairs(sprites) do
   local bitmap=UI.bitmap(ctx,name)
   if bitmap and bitmap~=0xFFFF and bitmap<count then U.ids[bitmap]=name end
  end
 end
 return U.ids[id]
end
local aliases={mac10='mak10',tec9='tek9',m16='m32',pump_action_shotgun='shotgun',twelve_gauge='dbshotgun',
 ['desert eagle']='deseagle',desert_eagle_gold='deserteagleb',sniper_rifle='sniper',rpg_launcher='rpg',rpg_laser='lrpg',
 baseball_bat='bat',nightstick='nitestik',tire_iron='tireiron',pimp_slap='pimpslap',pipe_bomb='pipebomb',unarmed='fist',none='fist'}
function U.resolve(s)
 local n=(s.weapon_data or {}).name
 if n and n~='' then n=aliases[n] or n;if sprites[n] then return n end end
 return s.weapon_name
end
function U.capture(ctx,s)
 local name=U.resolve(s) or U.name(ctx,ctx:r(3)&0xFFFF)
 if name then s.weapon_name=name;s.weapon_icon=ctx:r(3)&0xFFFF end
end
function U.cash(ctx)
 local p=ctx:r(5);if not G.pointer_ok(p) then return false end
 local chars={};local terminated=false
 for i=0,63 do
  local c=wml.read_u16(p+i*2)
  if c==0 then terminated=true;break end
  if c>127 then return false end
  chars[#chars+1]=string.char(c)
 end
 if not terminated then return false end
 local text=table.concat(chars)
 if not F.measure(text,'bold',24) then return false end
 local x,y,k=Q.cash()
 local ops={};F.text(ops,text,'bold',x,y,24*k,clamp(ctx:f(2),0,1),false,'map_cash')
 UI.draw(ctx,ops)
 return true
end
-- Capture before native currency formatting, preserving the game's fade and amount.
function U.cash_amount(ctx,state)
 local amount=ctx:r(3)&0xFFFFFFFF
 if not state or amount>2147483647 then return false end
 state.cash_amount=amount;state.cash_alpha=clamp(ctx:f(1),0,1)
 return true
end
-- The game keeps money in cents and shows it with them ($9,404.75 for 940475): the same here.
function U.currency(amount)
 local cents=math.floor(math.abs(amount)+.5)
 local text=tostring(cents//100)
 local grouped=text:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')
 return (amount<0 and '-$' or '$')..grouped..string.format('.%02d',cents%100)
end
function U.cash_state(s,now)
 if not s.player then return 0,0 end
 local amount=r(s.player+3688)
 local prior=U.balance
 if not prior or prior.player~=s.player or prior.handle~=s.handle or now<prior.clock then
  prior={player=s.player,handle=s.handle,value=amount,until_time=-1};U.balance=prior
 elseif amount~=prior.value then prior.until_time=now+3 end
 prior.value=amount;prior.clock=now
 if s.cash_amount~=nil then return s.cash_amount,s.cash_alpha or 0 end
 -- A real balance change also wakes the display if the native HUD skips its cash pass.
 local alpha=clamp((prior.until_time-now)/.6,0,1)
 return amount,alpha
end
local melee={bat=true,knife=true,nitestik=true,tireiron=true,stungun=true,pimpslap=true,kabob=true,fist=true}
function U.visibility(s,weapon,now)
 local p=U.pose
 if not p or p.owner~=s.player or p.handle~=s.handle or now<p.clock or now-p.clock>1 then
  p={owner=s.player,handle=s.handle,clock=now-.05,health=s.health,alpha=0,until_time=-1};U.pose=p
 end
 local dt=clamp(now-p.clock,0,.1);p.dt=dt;p.clock=now
 local hurt=s.health<(p.health or s.health)-.0001;p.health=s.health
 if not s.armed and p.armed then weapon='fist' end
 p.armed=s.armed
 if s.freecam then p.alpha=0;p.until_time=-1;p.weapon=weapon;return 0,weapon,p end
 if weapon=='fist' and p.weapon and p.weapon~='fist' then p.until_time=now+1.25 end
 if s.attacking or hurt then p.until_time=now+2.6 end
 if not s.armed and (s.attacking or hurt) then weapon='fist' end
 weapon=weapon or p.weapon
 if not s.armed and not weapon then weapon='fist' end
 local gun=s.armed and weapon and not melee[weapon]
 local show=gun or now<p.until_time
 p.alpha=p.alpha+((show and 1 or 0)-p.alpha)*(1-math.exp(-dt*12))
 if p.alpha<.002 then p.alpha=0 end
 p.weapon=weapon
 return s.block_visibility or p.alpha,weapon,p
end
function U.build(ctx,s,H)
 local ops={}
 if (s.health or 0)<=0 then return ops end
 local function image(name,x,y,w,h,c,tag)
  for i=1,4 do c[i]=math.floor(clamp(c[i] or 255,0,255)+.5) end
  ops[#ops+1]={image=name,x=x,y=y,w=w,h=h,colour=c,tag=tag}
 end
 local now=s.time or os.clock();local c=C.values
 local amount,cash_alpha=U.cash_state(s,now)
 if s.reference then amount=s.cash_amount or r(s.player+3688);cash_alpha=1 end
 local cx,cy,ck=Q.cash()
 if cash_alpha>.001 then F.text(ops,U.currency(amount),'bold',cx,cy,24*ck,cash_alpha,false,'map_cash') end
 local hk=(c.map_heat_scale or 100)/100
 local hx=clamp(cx+(c.map_heat_x or 0),1030,1240);local hy=cy+24*ck+12+(c.map_heat_y or 0)
 local names={[0]='notoriety_cross',[1]='notoriety_crown',[2]='notoriety_rim',[4]='notoriety_star'}
 local rows=N.selected(s)
 -- GTA VI style: no heat rows here; police and gang heat are a plate inside the GPS screen (gta6_hud.heat)
 if (C.preview or c.design)==5 then rows={} end
 for j,row in ipairs(rows) do
  local level=math.floor(clamp(row.render or row.level,0,5));local y=hy+(j-1)*23*hk
  for i=0,level-1 do
   local x=hx-20*hk-(level-1-i)*23*hk
   local icon_alpha=N.glow(ops,row,i+1,x,y,20*hk,now)*(row.alpha or 1)
   local G6=require('gta6_hud')
   if row.slot==3 and G6.has_glyphs() then
    -- (2.6.144: the Saints' own notoriety icon, carfx J, in place of the respect emblem)
    G6.glyph(ops,G6.SAINTS_GLYPH,x,y,20*hk,{128,128,128,255*icon_alpha},'notoriety_saints')
   elseif row.slot==3 then
    for rr=0,1 do for cc=0,1 do
     image('srt_respect_'..(rr*2+cc),x+cc*10*hk,y+rr*10*hk,10*hk,10*hk,{128,128,128,255*icon_alpha},'notoriety_saints_tile')
    end end
   else image(names[row.slot],x,y,20*hk,20*hk,{128,128,128,255*icon_alpha},'notoriety_icon') end
  end
 end
 local weapon=U.resolve(s)
 if not weapon and ctx and s.weapon_icon then weapon=U.name(ctx,s.weapon_icon) end
 local alpha;local pose;alpha,weapon,pose=U.visibility(s,weapon,now)
 local data=weapon and sprites[weapon]
 local target=(#rows>0 and hy+#rows*23*hk+10 or cy+24*ck+12)+(c.map_ammo_y or 0)
 pose.ammo_y=s.reference and target or (pose.ammo_y or target);pose.ammo_y=pose.ammo_y+(target-pose.ammo_y)*(1-math.exp(-pose.dt*12))
 if not data or alpha<=.001 then return ops end
 local ammo_y=pose.ammo_y;local ax=clamp(cx+(c.map_ammo_x or 0),1030,1240)
 local ak=(c.map_ammo_scale or 100)/100
 local clip,reserve=H.ammo(s.ammo_text)
 if melee[weapon] then clip,reserve=nil,nil end
 local low_clip,low_reserve=H.ammo_warning(s)
 if clip then
  local width=0
  if clip.infinite then image('ui_hud_infinity',ax-24*ak,ammo_y,24*ak,22*ak,{128,128,128,alpha*255},'map_loaded_ammo');width=24*ak
  else width=F.text(ops,clip.text,'light',ax,ammo_y,23*ak,alpha,low_clip,'map_loaded_ammo') or 0 end
  if reserve and reserve.text then
   local n=tonumber(reserve.text) or 0;local threshold=math.max(1,math.floor(((s.weapon_data or {}).maximum or 0)*.1))
   local mix=clamp(1-n/threshold,0,1)
   F.text(ops,reserve.text,'light',ax-width-10*ak,ammo_y+5*ak,18*ak,alpha,mix,'map_reserve_ammo',nil,.82)
  elseif reserve and reserve.infinite then image('ui_hud_infinity',ax-width-32*ak,ammo_y+4*ak,22*ak,18*ak,{105,105,105,alpha*255},'map_reserve_ammo') end
 end
 if (C.preview or c.design)==5 and c.g6_weapon==false then return ops end
 local wk=1.25*(c.map_weapon_scale or 100)/100
 local wx=clamp(ax-88*wk+(c.map_weapon_x or 0),900,1240-88*wk)
 local wy=clamp(ammo_y+23*ak+(c.map_weapon_y or 0),50,650-68*wk)
 local bounds=require('map_weapon_bounds')[weapon]
 if bounds then wx=clamp(ax+(c.map_weapon_x or 0),1000,1240)-bounds[3]*wk;wy=wy-bounds[2]*wk end
 F.picture(ops,data,wx,wy,wk,{128,128,128,alpha*255},'weapon_sprite')
 -- The upper counters and weapon remain steady; only the connected radar reacts.
 return ops
end
return U
