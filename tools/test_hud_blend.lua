return function(E)
 local H,C=require('tribal_hud'),require('hud_settings')
 local function reserve(ammo,patch)
  local s={health=1,sprint=1,ammo_text=ammo,weapon_data={capacity=12,maximum=120}}
  for k,v in pairs(patch or {}) do s[k]=v end
  local result={}
  for _,op in ipairs(H.build(nil,s)) do
   if op.tag=='reserve_digit' or op.tag=='reserve_digit_infinity' then result[#result+1]=op end
  end
  return result
 end
 local function coloured(ops,red,alpha)
  assert(#ops>0)
  local r,b=0,0
  for _,op in ipairs(ops) do
   assert(op.colours,'regular reserve must follow paint, not translucent white')
   for _,c in ipairs(op.colours) do
    assert(c[4]==(alpha or 153),'paint tint keeps exactly 60% opacity times native fade')
    assert(c[1]~=c[2] and c[2]~=c[3],'reserve ink must stay coloured')
    r,b=r+c[1],b+c[3]
    if red then assert(c[1]>c[2]*2,'empty gun/reserve follows red paint, with exposed purple bristles')
    else assert(c[3]>c[1] and c[1]>c[2],'available gun follows purple paint') end
   end
  end
  if red then assert(r>b,'empty paint gives the reserve a predominantly red hue') end
 end
 coloured(reserve('03/42'),false)
 coloured(reserve('03/00'),false) -- loaded rounds still use purple paint
 coloured(reserve('00/00',{time=1/6}),true)
 coloured(reserve('00/00',{time=1/6,alpha=.4}),true,61)
 coloured(reserve('03/<img ui_hud_infinity>'),false)
 for _,op in ipairs(reserve('1/4',{weapon_data={single=true}})) do
  assert(not op.colours and op.colour[4]==255,'RPG/special split counts keep their accepted style')
 end
 -- Light paint peeks through the exact ABR mask beneath the number; a reload
 -- temporarily adds brighter paint too. Both must affect the sampled ink.
 local a,b=reserve('03/42'),reserve('03/42',{reloaded=1})
 local varied,changed=false,false
 for i,op in ipairs(a) do for j,c in ipairs(op.colours) do
  if c[1]~=op.colours[1][1] or c[3]~=op.colours[1][3] then varied=true end
  if c[1]~=b[i].colours[j][1] or c[2]~=b[i].colours[j][2] then changed=true end
 end end
 assert(varied and changed,'ink follows local light/dark bristles and reload paint')
 local saved=C.values.motion;C.values.motion=true
 local silver,bright=false,false
 for _,op in ipairs(H.build(nil,{health=1,sprint=1,respect_shine=.3})) do
  if op.tag=='respect_symbol_shine' then for _,c in ipairs(op.colours) do
   silver=silver or (c[1]<60 and c[4]>100)
   bright=bright or (c[1]==255 and c[4]>200)
  end end
 end
 assert(silver and bright,'moving reflection needs a visible silver band and bright core')
 C.values.motion=saved
 print('SR22 paint tint: 60% coloured reserve, local ABR coverage, empty/reload/infinity/type guards and stronger clipped shine OK')
end
