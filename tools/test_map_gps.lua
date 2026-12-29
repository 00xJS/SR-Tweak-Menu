return function(E)
 local R,B,C,UI=require('map_gps'),require('map_hybrid'),require('hud_settings'),require('gameui')
 local bounds={x=44,y=486,w=260,h=158}
 local purple=R.build({{40,520,100,520},{100,520,100,580}},0,1,bounds,3)
 local yellow=R.build({{60,520,280,520}},1,.5,bounds,3)
 local p,y=false,false
 for _,op in ipairs(purple) do
  assert(op.tag=='gps_line' and op.image=='px_swatch_color','route is continuous geometry, not dot sprites')
  if op.colour[1]==58 and op.colour[2]==13 and op.colour[3]==94 then p=true end
  for _,pt in ipairs(op.points) do assert(pt[1]>=bounds.x and pt[1]<=bounds.x+bounds.w and pt[2]>=bounds.y and pt[2]<=bounds.y+bounds.h,'line and outline stay inside the rectangular map') end
 end
 for _,op in ipairs(yellow) do if op.colour[1]==128 and op.colour[2]==100 and op.colour[3]==22 then y=true;assert(op.colour[4]==128,'native route alpha preserved') end end
 assert(p and y,'deep Saints purple and mission taxi yellow')
 local start,finish=R.gradient(0,0),R.gradient(0,1)
 assert(start[3]<finish[3] and start[3]>finish[3]*.7,'route begins in a moderately darker purple')
 assert(finish[1]==58 and finish[2]==13 and finish[3]==94,'destination reaches the full Saints colour')
 local clipped=R.paths({{60,530,600,530}},bounds,3)
 assert(clipped[1][#clipped[1]][3]<.5,'map edge does not falsely become the brightest destination')
 local gradient_mesh=R.build({{60,530,280,530}},0,1,bounds,3)
 local transition=false
 for _,op in ipairs(gradient_mesh) do
  if op.colours and op.colours[1][4]>0 and op.colours[2][4]>0 and op.colours[1][3]~=op.colours[2][3] then transition=true end
  for _,c in ipairs(op.colours or {}) do for i=1,4 do assert(c[i]%1==0 and c[i]>=0 and c[i]<=255,'gradient colours use native integer channels') end end
 end
 assert(transition,'gradient interpolates along the road, not across its width')
 local straight={};for i=0,19 do straight[#straight+1]={60+i*4,530,64+i*4,530} end
 local paths=R.paths(straight,bounds,3)
 assert(#paths==1 and #paths[1]==2,'straight runs share one ribbon instead of repeating overlapping caps')
 local corners=R.paths({{60,520,130,520},{130,520,130,600}},bounds,3)
 assert(#corners==1 and #corners[1]>3,'long street corners have a small bounded fillet')
 local separated=R.paths({{60,520,90,520},{130,550,160,550}},bounds,3)
 assert(#separated==2,'disconnected road pieces are never bridged')
 local compact=R.build(straight,0,1,bounds,3)
 assert(#compact<100,'twenty collinear segments do not multiply draw work')
 for _,line in ipairs(compact) do assert(line.colour[1]~=3 or line.colour[2]~=3,'colour-matched casing replaces black beads') end
 assert(#R.build({{0,0,10,10},{55,520,55,520},{0/0,0,100,520}},0,1,bounds,3)==0,'outside, duplicate and invalid points are ignored')
 local design,preview,scope,state,draw,failed=C.values.design,C.preview,B.scope,B.state,UI.draw,R.failed
 C.values.design=3;C.preview=nil;B.scope={};B.state=function() return {} end;R.failed=false
 local sx,sy=wml.read_u32(0x82FFB4EC),wml.read_u32(0x82FFB4E8)
 wml.write_f32(0x82FFB4EC,2);wml.write_f32(0x82FFB4E8,2)
 local a,b=0x58010000,0x58010010
 wml.write_f32(a,120);wml.write_f32(a+4,1040);wml.write_f32(b,240);wml.write_f32(b+4,1040)
 local called,dots,rendered=0,0,0
 UI.draw=function(_,ops) rendered=#ops;assert(R.scope==nil,'scope restored before drawing the replacement');assert(#ops>0,'captured road points produce a line') end
 local ctx=E.ctx();ctx:set_f(2,.8)
 ctx.call_original=function()
  called=called+1
  local seg=E.ctx();seg:set_r(4,a);seg:set_r(5,b);seg.call_original=function() called=called+1 end
  E.hooks[R.ADDR.segment](seg)
  local dot=E.ctx();dot.call_original=function() dots=dots+1 end;E.hooks[R.ADDR.dot](dot)
 end
 E.hooks[R.ADDR.route](ctx)
 assert(called==2 and dots==0 and rendered>0,'native route/progression execute, only dot rendering is suppressed: '..called..'/'..dots..'/'..rendered..' failed='..tostring(R.failed))
 local dot=E.ctx();dot.call_original=function() dots=dots+1 end;E.hooks[R.ADDR.dot](dot);assert(dots==1,'unrelated bitmap drawing remains native')
 local bad=E.ctx();bad:set_f(2,1);bad.call_original=function() error('route failure test') end
 assert(not pcall(E.hooks[R.ADDR.route],bad) and R.scope==nil,'native error restores route suppression scope')
 B.scope=nil;local pass=E.ctx();pass.call_original=function() called=called+1 end
 E.hooks[R.ADDR.route](pass);assert(called==3,'pause map and other HUD paths retain native rendering')
 wml.write_u32(0x82FFB4EC,sx);wml.write_u32(0x82FFB4E8,sy)
 C.values.design,C.preview,B.scope,B.state,UI.draw,R.failed=design,preview,scope,state,draw,failed
 print('Map Hybrid GPS: native road segments, colours, clipping, dot suppression and error restoration OK')
end
