-- SR22 presentation preferences. No executable configuration is loaded.
local C={values={},dirty=false}
C.file=(wml.mod_folder or '.')..'/hud_preferences.txt'
C.schema={
 {key='design',label='HUD Style',default=2,min=1,max=5,step=1,choices={"SR '22",'Default+','GTA x Saints Row','E3 2005','GTA VI'},help='Choose the HUD artwork and its matching weapon-wheel presentation.'},
 {key='homies_placement',label='Homie placement',default=1,min=1,max=3,step=1,choices={'Left of default HUD','Bottom right','Custom position'},help='Choose a position for follower portraits. Keeps the native health and revival meters.'},
 {key='homies_layout',label='Homie Layout',default=3,min=1,max=3,step=1,choices={'Vertical column','Horizontal row','Rows of three'},help='One vertical column, one horizontal row, or rows of three.'},
 {key='motion',label='HUD motion',default=true,help='Turn off all movement of the HUD and wheel for a steady view.'},
 {key='camera',label='Camera sensitivity',default=100,min=0,max=200,step=5,help='Depth movement from camera turns. Zero keeps the HUD steady while looking around.'},
 {key='impacts',label='Reactive motions',default=true,help='Car impacts, high landings and fast vehicle exits. Money and homie meters always stay steady.'},
 {key='strength',label='Impact sensitivity',default=100,min=0,max=200,step=5,help='Strength of the whole HUD reaction. Zero removes impact movement.'},
 {key='car',label='Car Impact Shake',default=true,help='A brief horizontal reaction when a vehicle hurts you.'},
 {key='fall',label='High landing reaction',default=true,help='A downward landing followed by a short vertical settle.'},
 {key='bail',label='Fast Vehicle Exit Shake',default=true,help='A short two-axis reaction after leaving a fast moving vehicle.'},
 {key='knockdown',label='Combat knockdown reaction',default=true,help='Landing impact when melee or hand-to-hand combat knocks you to the floor.'},
 {key='car_intensity',label='Car impact intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='fall_intensity',label='High landing intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='bail_intensity',label='Fast vehicle exit intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='knockdown_intensity',label='Combat knockdown intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='heavy44_intensity',label='.44 Shepherd intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='heavy50_intensity',label='GDHC .50 intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='pump_intensity',label='Tombstone intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='auto_intensity',label='AS12 Riot intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='platinum_intensity',label='Platinum AS12 intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='double_intensity',label='12 Gauge intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='cane_intensity',label='Pimp Cane intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='ak_intensity',label='K6 Krukov intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='ar_intensity',label='AR40 Xtnd intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='rpg_intensity',label='RPG launch intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='platinum_rpg_intensity',label='Platinum RPG launch intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='grenade_intensity',label='Grenade throw intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='pipe_intensity',label='Pipe Bomb throw intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='blast_intensity',label='Nearby explosion intensity',default=100,min=0,max=200,step=5,help='How strong this reaction is. 0% turns it off, 100% is normal, 200% is double.'},
 {key='death',label='Death fade animation',default=true,help='Empty and blacken the HUD on death, then fade it away. Off restores the game death HUD.'},
 {key='dp_money_x',label='Money horizontal',default=0,min=-1100,max=150,step=5,help='Moves the money counter left or right from where the game puts it.'},
 {key='dp_money_y',label='Money vertical',default=0,min=-600,max=600,step=5,help='Moves the money counter down or up from where the game puts it.'},
 {key='money_x',label='Money horizontal',default=1235,min=1040,max=1235,step=5,help='Right edge of the compact money counter, within the right side of the screen.'},
 {key='money_y',label='Money vertical',default=565,min=65,max=565,step=5,help='Counter height. The default leaves space above the tribal artwork.'},
 {key='homies_x',label='Homies horizontal',default=1190,min=1060,max=1210,step=5,help='Rightmost homie slot. Layouts stay within the right section of the screen.'},
 {key='homies_y',label='Homies Vertical',default=105,min=65,max=365,step=5,help='Homie slot height, inset from the top edge.'},
}
for _,row in ipairs(require('map_options')) do C.schema[#C.schema+1]=row end
-- GTA VI (2.6.136): the GTA x Saints Row map rows plus these
local function option(k,label,d,lo,hi,step,choices,help)
 C.schema[#C.schema+1]={key='g6_'..k,label=label,default=d,min=lo,max=hi,step=step,choices=choices,help=help}
end
-- (2.6.144: Navigation style replaced the old GPS / compass rows; the GPS and compass follow the game.
-- The bars are always dynamic: g6_bars is no longer a row, tests may still set it.)
option('view','Navigation style',1,1,3,1,{'Map + compass','Compass only','Map only'},'Choose the GPS, the compass, or both.')
option('gps','Map size',70,55,85,15,nil,'Resize the GPS and its bezel.')
option('heat','Notoriety layout',1,1,2,1,{'Horizontal','Vertical'},'Built into the bottom edge of the GPS screen, or along its right edge.')
option('compass_heat','Notoriety layout',1,1,2,1,{'Compass ends','Middle'},'Police from the left end of the compass and the gang from its right end, or both growing out from the middle.')
option('heat_size','Notoriety size',100,90,110,10,nil,'Scale both plates inside the GPS.')
option('weapon','Weapon icons',true,nil,nil,nil,nil,'Show the equipped weapon icon. Ammo stays visible.')
option('bar_size','Status bar size',100,70,110,10,nil,'Scale the bars, chrome notches and ink together.')
option('bars_at','Status bar placement',1,1,2,1,{'Top left','Above the GPS'},'Missions keep status bars above the GPS.')
option('bars_dx','Status bars horizontal',0,-100,100,10,nil,'Slide between the left and right edges of the available space.')
option('bars_dy','Status bars vertical',0,-12,20,4,nil,'Three steps up or five down. The GPS always has clearance.')
option('obj','Objective placement',1,1,2,1,{'Default','Lower'},'Move objective and neighbourhood notices to the bottom.')
option('obj_dx','Objective horizontal',0,-100,100,4,nil,'Adjust the lower notice.')
option('obj_dy','Objective vertical',0,-40,40,2,nil,'Adjust the lower notice.')
option('obj_size','Objective size',100,80,120,5,nil,'Scale objective notices.')
function C.clean(s,v)
 if type(s.default)=='boolean' then return v=='true' or v==true end
 v=tonumber(v)
 if s.key=="g6_gps" and v and v==v then return v<62.5 and 55 or v<77.5 and 70 or 85 end
 if not v or v~=v or v==math.huge or v==-math.huge then return s.default end
 return math.max(s.min,math.min(s.max,math.floor(v/s.step+.5)*s.step))
end
function C.load(path)
 for _,s in ipairs(C.schema) do C.values[s.key]=s.default end
 local f=io.open(path or C.file,'rb')
 local legacy=f~=nil;local current=false
 if f then
  for line in f:lines() do
   if line=='layout_version=2' then current=true end
   local k,v=line:match('^([%w_]+)=([%w%.%-]+)$')
   if k then for _,s in ipairs(C.schema) do if s.key==k then C.values[k]=C.clean(s,v);break end end end
  end
  f:close()
 end
 C.dirty=legacy and not current
 if C.dirty then
  -- Positions chosen against the broken centre-offset layout never had a
  -- visible meaning. Reset those four once; retain every motion preference.
  for _,s in ipairs(C.schema) do
   if s.key=='money_x' or s.key=='money_y' or s.key=='homies_x' or s.key=='homies_y' then C.values[s.key]=s.default end
  end
  C.changed=os.clock()
 end
end
function C.set(key,v)
 for _,s in ipairs(C.schema) do if s.key==key then
  C.values[key]=C.clean(s,v);C.dirty=true;C.changed=os.clock();return C.values[key]
 end end
end
function C.flush(now,force)
 if not C.dirty or (not force and now-(C.changed or now)<.5) then return end
 -- Debounce held sliders. Preserve a pending change if a file cannot open.
 local f=io.open(C.file,'wb');if not f then return end
 local lines={'layout_version=2\n'}
 for _,s in ipairs(C.schema) do lines[#lines+1]=s.key..'='..tostring(C.values[s.key])..'\n' end
 local ok=f:write(table.concat(lines));f:close()
 if ok then C.dirty=false end
end
-- Rows each design leaves out: Default+ moves the game's own money counter
-- from its own place, and has no camera depth (its weapon wheel still has depth).
local SKIP={[3]={design=true,camera=true,dp_money_x=true,dp_money_y=true,money_x=true,money_y=true},[1]={design=true,dp_money_x=true,dp_money_y=true},[2]={design=true,camera=true,money_x=true,money_y=true}}
SKIP[4]={design=true,camera=true,dp_money_x=true,dp_money_y=true,money_x=true,money_y=true}
SKIP[5]={map_scale=true,map_respect_gap=true,map_route_width=true,map_heat_x=true,map_heat_y=true,map_heat_scale=true,map_heat_glow=true}
for k,v in pairs(SKIP[3]) do SKIP[5][k]=v end
local function mapped(d) return d==3 or d==5 end
local function rows_for(design)
 if design==4 then
  local rows={}
  for _,s in ipairs(C.schema) do if s.key=='motion' or s.key:match('^e3_') then
   local row={id='sr22_'..s.key..'_e3',key=s.key,label=s.label,help=s.help,needs='none',default=s.default,v=C.values[s.key]}
   if type(s.default)=='boolean' then row.kind='toggle' else
    row.kind='value';row.bar=true;row.min=s.min;row.max=s.max;row.step=s.step
    row.fmt=function(n) return tostring(n)..(s.key:match('scale$') and '%' or s.key=='e3_spin' and ' ms' or '') end
   end
   row.change=function(_,_,_,it) it.v=C.set(s.key,it.v) end;rows[#rows+1]=row
  end end
  rows[#rows+1]={id='e3_layout_reset',label='Reset E3 2005 layout',kind='action',needs='none',help='Restores the E3 layout and animation timing.',run=function()
   for _,s in ipairs(C.schema) do if s.key:match('^e3_') then C.set(s.key,s.default) end end
   for _,row in ipairs(rows) do if row.key then row.v=C.values[row.key] end end
   return 'E3 2005 layout reset.'
  end}
  return rows
 end
 local rows={}
 for _,s in ipairs(C.schema) do if not s.key:match('^e3_') and not SKIP[design][s.key] and (not s.key:match('^map_') or mapped(design)) and (not s.key:match('^g6_') or design==5) and (not mapped(design) or not s.key:match('^homies_')) then
  local row={id='sr22_'..s.key..(design==2 and '_dp' or ''),label=s.label,needs='none',help=s.help,default=s.default,v=C.values[s.key],key=s.key}
  if s.key:match('_intensity$') then
   row.hidden=function() return not C.values.motion or not C.values.impacts end
  elseif s.key=='camera' or s.key=='impacts' then
   row.hidden=function() return not C.values.motion end
  elseif s.key=='strength' or s.key=='car' or s.key=='fall' or s.key=='bail' or s.key=='knockdown' then
   row.hidden=function() return not C.values.motion or not C.values.impacts end
  end
  if type(s.default)=='boolean' then row.kind='toggle'
  else
   row.kind='value';row.bar=true;row.min=s.min;row.max=s.max;row.step=s.step;row.wrap=s.choices~=nil  -- (choices cycle round)
   row.fmt=function(n) return s.choices and s.choices[n] or tostring(n)..((s.max==200 or s.key=='g6_gps' or s.key:match('^g6_.*size$')) and '%' or '') end
   -- (the move rows only mean something for the placement they adjust)
   if s.key=='g6_obj_dx' or s.key=='g6_obj_dy' then row.hidden=function() return C.values.g6_obj~=2 end end
   if s.choices and s.key:match('^g6_') then row.bar=false end
  end
  -- (2.6.145, user: with Compass only, the rows for the GPS go until the map is back; the compass gets its own
  -- notoriety layout)
  if s.key=='map_interior_zoom' or s.key=='map_homies' or s.key=='map_homies_y' or s.key=='map_x' or s.key=='map_y' or s.key=='g6_bars_at' or s.key=='g6_heat' or s.key=='g6_heat_size' or s.key=='g6_gps' or s.key=='map_respect_glow' then
   row.hidden=function() return C.values.g6_view==2 and (C.preview or C.values.design)==5 end
  elseif s.key=='g6_compass_heat' then
   row.hidden=function() return C.values.g6_view~=2 end
  end
  row.change=function(_,_,_,it) it.v=C.set(s.key,it.v) end
  rows[#rows+1]=row
 end end
 if mapped(design) then
  local reactions,keep={},{}
  local weapon={heavy44=true,heavy50=true,pump=true,auto=true,platinum=true,double=true,cane=true,ak=true,ar=true,rpg=true,platinum_rpg=true,grenade=true,pipe=true}
  local impact={motion=true,impacts=true,strength=true,car=true,fall=true,bail=true,knockdown=true,car_intensity=true,fall_intensity=true,bail_intensity=true,knockdown_intensity=true,blast_intensity=true}
  for _,row in ipairs(rows) do
   local kind=row.key and row.key:match('^(.-)_intensity$')
   if impact[row.key] then reactions[#reactions+1]=row elseif not weapon[kind] then keep[#keep+1]=row end
  end
  if design==5 then
   local rank={}
   for i,key in ipairs({'g6_view','g6_bars_at','g6_bar_size','g6_bars_dx','g6_bars_dy',
     'g6_gps','map_x','map_y','map_interior_zoom','g6_heat','g6_heat_size','g6_compass_heat','map_respect_glow',
     'map_homies','map_homies_x','map_homies_y','map_homies_scale',
     'g6_obj','g6_obj_size','g6_obj_dx','g6_obj_dy','g6_weapon'}) do rank[key]=i end
   for i,row in ipairs(keep) do row.order=rank[row.key] or 100+i end
   table.sort(keep,function(a,b) return a.order<b.order end)
  end
  rows=keep
  rows[#rows+1]={id='map_impact_reactions',label='Map impact reactions',kind='page',needs='none',
   help='Car hits, landings, vehicle exits, knockdowns and nearby explosions. Only the connected map and meters move; upper counters and homies stay steady.',
   open=function() return {title='Map impact reactions',rows=reactions} end}
 end
 rows[#rows+1]={id='sr22_layout_reset'..(design==2 and '_dp' or design==5 and '_g6' or ''),label=design==5 and 'Reset GTA VI layout' or design==3 and 'Reset GTA x Saints Row layout' or 'Reset money and homie positions',kind='action',needs='none',
  help=mapped(design) and 'Restores the map, counters, heat, wheel and follower layout. Keeps the chosen glow strengths.' or (design==2 and "Puts the money counter back in the game's place and the homies back in the top right." or 'Puts the money counter above the HUD and the homies back in the top right.'),run=function()
  if mapped(design) then
   for _,s in ipairs(C.schema) do if (s.key:match('^map_') or s.key:match('^g6_')) and not s.key:match('_glow$') then C.set(s.key,s.default) end end
   for _,r in ipairs(rows) do if r.key then r.v=C.values[r.key] end end
   return design==5 and 'GTA VI layout reset.' or 'GTA x Saints Row layout reset.'
  end
  for _,s in ipairs(C.schema) do
   if (s.key=='money_x' or s.key=='money_y') and design==1 or (s.key=='dp_money_x' or s.key=='dp_money_y') and design==2
    or s.key=='homies_x' or s.key=='homies_y' then
    C.set(s.key,s.default)
    for _,r in ipairs(rows) do if r.key==s.key then r.v=s.default end end
   end
  end
  return 'Money and homie positions reset.'
 end}
 rows[#rows+1]={id='sr22_reset'..(design==2 and '_dp' or design==5 and '_g6' or ''),label='Reset all HUD settings',kind='action',needs='none',help='Puts motion, reactions and positions back to their defaults.',run=function()
  for _,s in ipairs(C.schema) do if s.key~='design' then C.set(s.key,s.default) end end
  for _,r in ipairs(rows) do if r.key then r.v=C.values[r.key] end end
  return 'HUD settings reset.'
 end}
 return rows
end
C.rows_for=rows_for
-- Customizing a design shows that HUD (even with HUD Styles off) until you
-- leave its page; then the chosen one is back.
C.preview=nil
function C.preview_page(title,design)
 C.preview=design
 return {title=title,rows=rows_for(design),back=function() C.preview=nil end}
end
-- HUD Options: the switch, the design, a page per design, then the extra
-- screen effects (rows made in features.lua).
function C.page(enable,extras)
 local s=C.schema[1]
 local rows={enable,
  {id='sr22_design',label=s.label,kind='value',needs='none',min=1,max=5,step=1,wrap=true,default=s.default,v=C.values.design,key='design',
   help='Picks the HUD artwork and its matching weapon wheel.',
   fmt=function(n) return s.choices[n] end,change=function(_,_,_,it) it.v=C.set('design',it.v) end},
  {id='hud_default_plus',label='Default+ HUD',kind='page',needs='none',help="Motion, reactions and homie placement for the game's own HUD.",
   open=function() return C.preview_page('Default+ HUD',2) end},
  {id='hud_sr22',label="SR '22 HUD",kind='page',needs='none',help="Motion, camera depth, reactions, and money and homie placement for the Saints Row '22 HUD.",
   open=function() return C.preview_page("SR '22 HUD",1) end}}
 rows[#rows+1]={id='hud_map_hybrid',label='GTA x Saints Row',kind='page',needs='none',help='Fitted tribal radar, glossy respect, level-up emblem, and weapon, cash and notoriety at the top right.',open=function() return C.preview_page('GTA x Saints Row',3) end}
 rows[#rows+1]={id='hud_e3_2005',label='E3 2005 HUD',kind='page',needs='none',help='Chrome radar and weapon rings, Compacta Bold counters, and Respect, gang and police bars.',open=function() return C.preview_page('E3 2005 HUD',4) end}
 rows[#rows+1]={id='hud_gta6',label='GTA VI HUD',kind='page',needs='none',help='Glossy Saints-coloured health and stamina bars at the top left with a focus bar for Bullet Time, and a matte 2006 ILL Wireless GPS round the map with respect in its edge and police and gang heat inside the screen.',open=function() return C.preview_page('GTA VI HUD',5) end}
 if extras and #extras>0 then
  rows[#rows+1]={kind='header',label='Extra Visuals'}
  for _,r in ipairs(extras) do rows[#rows+1]=r end
 end
 return {title='HUD Options',rows=rows}
end
C.load()
return C
