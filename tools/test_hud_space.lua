-- hud_space.lua against what the HUDs really draw. Runs inside test_menu's memory/function harness.
return function(T)
 local C,UI,S=require("hud_settings"),require("gameui"),require("hud_space")
 local V=C.values
 local keep={}
 for k,v in pairs(V) do keep[k]=v end
 local layout=require("hud_layout")
 local was=layout.enabled
 layout.enabled=function() return true end
 local function inside(ops,style,slack)
  assert(#ops>5,style)
  local list=S.list()
  for _,op in ipairs(ops) do
   local c=op.colour
   local b=UI.bounds(T.ctx(),{op})
   if b and not (c and c[4] and c[4]<=8) then
    local ok
    for _,r in ipairs(list) do ok=ok or b[1]>=r[1]-slack and b[2]>=r[2]-slack and b[3]<=r[3]+slack and b[4]<=r[4]+slack end
    if not ok then error(string.format("%s: %s %s at %.0f %.0f %.0f %.0f is on no piece",style,tostring(op.tag),tostring(op.image or op.text),table.unpack(b))) end
   end
  end
 end
 local s={player=T.player,handle=99,health=.2,sprint=.2,respect_fill=.6,armed=true,weapon_data={name="ak47",capacity=30},weapon_icon=350,
  ammo_text="120/900",respect_text="12",alpha=1,time=4,health_warning=true,sprint_warning=true,
  e3_levels={[0]=5,[1]=0,[2]=0,[3]=0,[4]=5},e3_gang=0}
 V.motion=false
 local shown=C.preview
 C.preview=nil
 V.design=1;inside(require("tribal_hud").build(nil,s),"sr22",6)
 V.design=4;V.e3_x,V.e3_y=1060,24;inside(require("e3_hud").build(T.ctx(),s,require("tribal_hud")),"e3",6)
 V.e3_x,V.e3_y=900,560;inside(require("e3_hud").build(T.ctx(),s,require("tribal_hud")),"e3 moved",6)
 local B,H=require("map_hybrid"),require("tribal_hud")
 local G6=require("gta6_hud")
 s.reference,s.cash_amount,s.weapon_name,s.on_foot=true,1253075,"ak47",true
 for _,style in ipairs({"gtax","gta6"}) do
  V.design=style=="gtax" and 3 or 5
  for _,scale in ipairs({70,100,125}) do
   V.map_scale,V.map_cash_scale,V.map_ammo_scale,V.map_weapon_scale=scale,scale,scale,scale
   if style=="gta6" then V.g6_gps=math.min(85,scale);V.g6_bar_size=math.min(110,scale);G6.sample(s,4) end
   inside(B.build(nil,s,H),style.." "..scale,14)
   inside(B.build_upper(nil,s,H),style.." counters "..scale,14)
  end
 end
 C.preview=shown
 for k in pairs(V) do V[k]=keep[k] end
 layout.enabled=was
end
