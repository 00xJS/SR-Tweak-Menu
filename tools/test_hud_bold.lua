return function(E)
 local H,C,UI=require('tribal_hud'),require('hud_settings'),require('gameui')
 local motion=C.values.motion;C.values.motion=true
 local ready=UI.bitmap_ready;UI.bitmap_ready=function() return true end
 local function update(t,level,patch)
  local s={player=E.player,health=1,sprint=1,armed=true,on_foot=true,x=0,z=0,
   ammo_text='3/42',respect_text=tostring(level),weapon_icon=350}
  for k,v in pairs(patch or {}) do s[k]=v end
  return H.update(s,t)
 end
 local function tagged(ops,tag) local list={} for _,op in ipairs(ops) do if op.tag==tag then list[#list+1]=op end end;return list end
 H.motion=nil
 local a=update(0,0)
 assert(a.respect_progress==nil,'initial count is a baseline, not a level gain')
 local b=update(.02,1)
 assert(b.respect_from=='0' and b.respect_progress==0,'zero to one starts one numbers-only transition')
 local half=update(.25,1)
 assert(half.respect_progress>0 and half.respect_progress<1,'level gain animates across frames')
 local ops=H.build(nil,half)
 local old,new=tagged(ops,'respect_previous'),tagged(ops,'respect_digit')
 assert(#old>0 and #new>0 and old[1].colour[4]>0 and new[1].colour[4]>0,'old and new number crossfade')
 assert(new[1].ink[2]+new[1].ink[4]/2>83,'new number rises into its baseline')
 assert(old[1].ink[2]+old[1].ink[4]/2<83,'old number lifts out')
 assert(new[1].ink[4]>13 and new[1].ink[4]<=15,'number has a restrained scale pop')
 local baseline=H.build(nil,{health=1,sprint=1,ammo_text='3/42',respect_text='1',weapon_icon=350})
 local function rest(list)
  local out={}
  for _,op in ipairs(list) do if op.tag~='respect_digit' and op.tag~='respect_previous' and op.tag~='respect_symbol_shine' then out[#out+1]=op end end
  return out
 end
 local function equal(x,y)
  if type(x)~=type(y) then return false end
  if type(x)~='table' then return x==y end
  for k,v in pairs(x) do if not equal(v,y[k]) then return false end end
  for k in pairs(y) do if x[k]==nil then return false end end
  return true
 end
 assert(equal(rest(ops),rest(baseline)),'respect effect cannot move emblem base, bars, paint, weapon or ammo')
 local tail=update(.85,1)
 assert(not tail.respect_progress and tail.respect_shine,'number settles while chrome shine continues briefly')
 assert(#tagged(H.build(nil,tail),'respect_symbol_shine')>0,'shine continues inside the emblem after number settles')
 local spent=update(.9,0);assert(not spent.respect_progress and not spent.respect_shine,'spending respect does not play a level-up')
 assert(not update(2,4).respect_progress,'load or frame gap does not play a false gain')
 H.motion=nil;update(10,9)
 local multi=update(10.02,12)
 assert(multi.respect_from=='9' and multi.respect_text=='12','multi-level grant is one transition to actual native count')
 local rapid=update(10.1,13)
 assert(rapid.respect_from=='12','rapid new grant replaces the previous transient rather than queuing fake counts')
 assert(not update(10.2,15,{health=0}).respect_progress,'death clears the effect')
 assert(not update(10.3,15).respect_progress,'respawn baselines respect without a level-up')
 assert(not update(10.4,20,{player=E.player+0x100}).respect_progress,'player changes do not inherit a gain')
 H.motion=nil;update(20,4)
 C.values.motion=false
 local disabled=update(20.02,5)
 assert(not disabled.respect_progress and not disabled.respect_shine,'motion off switches number immediately and disables moving shine')
 C.values.motion=true
 assert(not update(20.1,5).respect_progress,'re-enabling motion cannot resurrect a hidden transition')
 local reused=update(20.2,6)
 H.update(reused,22)
 assert(not reused.respect_progress and not reused.respect_from and not reused.respect_shine,'reused state clears expired presentation metadata')
 local function check_ammo(s,expected)
  local ops=H.build(nil,s)
  local count=0
  for _,op in ipairs(ops) do
   if op.tag=='reserve_digit' or op.tag=='reserve_digit_infinity' then
    count=count+1;assert(op.colour[4]==expected,'reserve opacity respects weapon type and global fade')
   elseif op.tag=='clip_digit' then assert(op.colour[4]==math.floor(255*(s.alpha or 1)+.5),'loaded count remains fully opaque relative to native fade')
   elseif op.tag=='respect_digit' then assert(op.colour[4]==math.floor(255*(s.alpha or 1)+.5),'respect remains fully opaque') end
  end
  return ops,count
 end
 local gun={health=1,sprint=1,ammo_text='3/42',respect_text='1',weapon_icon=350}
 local full,n=check_ammo(gun,153);assert(n==2,'ordinary reserve digits are sixty percent')
 gun.alpha=.4;check_ammo(gun,61)
 gun.alpha=1;gun.ammo_text='3/<img ui_hud_infinity>'
 local _,n=check_ammo(gun,153);assert(n==1,'ordinary infinite reserve also blends into paint')
 gun.ammo_text='1/4';gun.weapon_data={single=true};check_ammo(gun,255)
 gun.ammo_text='27';local _,n=check_ammo(gun,255);assert(n==0,'throwable total stays full opacity')
 gun.ammo_text='1';check_ammo(gun,255)
 gun.ammo_text='12/00';gun.weapon_data={capacity=12,maximum=120};check_ammo(gun,153)
 -- Chrome base stays fixed; animated overlay must stay inside its tiled
 -- silhouette UVs and stop completely after its 1.6 second lifetime.
 local shine=H.build(nil,{health=1,sprint=1,respect_text='3',respect_shine=.3})
 assert(#tagged(shine,'respect_symbol')==4 and #tagged(shine,'respect_symbol_shine')>0,'new chrome emblem and internal reflection are present')
 for _,op in ipairs(tagged(shine,'respect_symbol_shine')) do
  assert(op.image:match('^srt_respect_[0-3]$') and op.part[1]>=0 and op.part[2]>=0 and op.part[1]+op.part[3]<=32 and op.part[2]+op.part[4]<=32,'shine uses clipped emblem alpha, never an external rectangle')
 end
 local ended=H.build(nil,{health=1,sprint=1,respect_text='3',respect_shine=1})
 assert(#tagged(ended,'respect_symbol_shine')==0,'shine fully ends')
 C.values.motion=false
 assert(#tagged(H.build(nil,{health=1,sprint=1,respect_text='3',respect_shine=.3}),'respect_symbol_shine')==0,'motion off suppresses even a supplied shine state')
 C.values.motion=true
 local normal=H.build(nil,{health=1,sprint=1,ammo_text='03/42',respect_text='12'})
 local cl,rl
 for _,op in ipairs(normal) do
  if op.tag=='clip_digit' then cl=math.min(cl or op.ink[1],op.ink[1]);assert(op.image=='srt_slate_digits','loaded ammo retains heavy italic')
  elseif op.tag=='reserve_digit' then rl=math.min(rl or op.ink[1],op.ink[1]);assert(op.image:match('srt_ammo_%d'),'reserve uses supplied Bold glyphs with a soft shadow')
  elseif op.tag=='respect_digit' then assert(op.image:match('srt_reserve_%d'),'respect uses supplied Bold glyphs') end
 end
 assert(cl==rl,'different fonts retain exact shared left edge')
 UI.bitmap_ready=ready;C.values.motion=motion;H.motion=nil;H.beat=nil
 print('SR22 Bold: regular reserve opacity/type exceptions/native fades, respect number gain/chrome shine, initial/load/spend/respawn guards and motion-off behavior OK')
end


