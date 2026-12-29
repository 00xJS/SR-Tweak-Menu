-- Events use native level changes, never a repeating acquisition animation.
local C,G,F=require('hud_settings'),require('game'),require('map_font')
local N={}
N.colours={[0]={128,12,10},[1]={128,103,12},[2]={17,49,128},[3]={68,15,120},[4]={128,22,38}}
N.names={[0]='cross',[1]='crown',[2]='rim',[4]='star'}
function N.update(s,now,levels)
 if not N.owner or N.owner~=s.player or N.handle~=s.handle or now<(N.clock or 0) or (N.clock and now-N.clock>2) then
  N.owner=s.player;N.handle=s.handle;N.rows={};N.clock=now
 end
 for slot=0,4 do
  local level=levels and levels[slot] or wml.read_u32(s.player+G.P.NOTORIETY+slot*24)
  level=math.max(0,math.min(5,level<0x80000000 and level or 0))
  local row=N.rows[slot]
  if not row then row={slot=slot,level=level,events={}};N.rows[slot]=row end
  if level~=row.level then
   if row.level==5 then row.full_end=now end
   if level==5 then row.full_at=now;row.full_end=nil end
   local direction=level>row.level and 1 or -1
   row.events={}
   for i=math.min(level,row.level)+1,math.max(level,row.level) do
    row.events[i]={at=now+(i-math.min(level,row.level)-1)*.10,direction=direction,duration=.85+i*.13}
   end
   row.level=level;row.changed=now;N.last_gang=slot~=4 and slot or N.last_gang
  end
  local render=level
  for i,e in pairs(row.events) do
   if now-e.at>e.duration then row.events[i]=nil
   elseif e.direction<0 then render=math.max(render,i) end
  end
  row.render=render
 end
 N.clock=now;s.heat_rows=N.rows
end
function N.selected(s)
 local rows={};local gang,police
 for _,slot in ipairs(s.notoriety_order or {}) do
  local native=(s.notoriety or {})[slot]
  local visual=(s.heat_rows or {})[slot] or native
  if native and native.level>0 and native.alpha>.005 then
   local row={};for k,v in pairs(visual) do row[k]=v end
   row.render=row.render or row.level;row.alpha=native.alpha
   if slot==4 then police=row elseif not gang then gang=row end
  end
 end
 -- The last lost icon remains just long enough to play its glow in reverse.
 for slot,row in pairs(s.heat_rows or {}) do
  if row.render>0 and next(row.events) then
   if slot==4 and not police then police=row elseif slot~=4 and not gang then gang=row end
  end
 end
 if police then rows[#rows+1]=police end;if gang then rows[#rows+1]=gang end
 return rows
end
function N.effect(row,index,now)
 local e=(row.events or {})[index];local progress,alpha,gain=nil,1,0
 if e then
  local t=math.max(0,math.min(1,(now-e.at)/e.duration));progress=e.direction>0 and t or 1-t
  local p=(progress*index)%1
  gain=(1-math.exp(-p*28))*math.exp(-p*3.5)
  if e.direction<0 then alpha=1-t*t*(3-2*t) end
 end
 if row.level==5 then gain=math.max(gain,.29*(row.full_at and math.min(1,(now-row.full_at)/.4) or 1))
 elseif row.full_end then gain=math.max(gain,.29*math.exp(-math.max(0,now-row.full_end)*4)) end
 return gain,alpha,progress
end
function N.glow(ops,row,index,x,y,size,now)
 local gain,alpha,p=N.effect(row,index,now)
 if not C.values.motion then gain=row.level==5 and .29 or 0;p=nil end
 gain=gain*(C.values.map_heat_glow or 100)/100
 if gain<=.001 or not N.names[row.slot] then return alpha end
 local rgb=N.colours[row.slot];local start=#ops
 F.picture(ops,'srt_map_heat_'..N.names[row.slot],x-size*.25,y-size*.25,size/24,{rgb[1],rgb[2],rgb[3],255*math.min(.80,gain)*alpha*(row.alpha or 1)},'notoriety_glow')
 for i=start+1,#ops do
  local op=ops[i]
  op.colours={}
  for j,pt in ipairs({{op.x,op.y},{op.x+op.w,op.y},{op.x,op.y+op.h},{op.x+op.w,op.y+op.h}}) do
   local u=(pt[1]-x)/size;local v=(pt[2]-y)/size
   local c={rgb[1],rgb[2],rgb[3],op.colour[4]}
   if row.slot==4 then
    local mix=math.max(0,math.min(1,u*.8+.1+.1*math.sin(now*3)))
    c[1]=128*(1-mix)+10*mix;c[2]=22*(1-mix)+85*mix;c[3]=60*(1-mix)+128*mix
   end
   if p then c[4]=c[4]*(.35+.65*math.exp(-((u+v*.25-p*1.4)/.6)^2)) end
   for k=1,4 do c[k]=math.floor(math.max(0,math.min(255,c[k]))+.5) end
   op.colours[j]=c
  end
 end
 return alpha
end
return N
