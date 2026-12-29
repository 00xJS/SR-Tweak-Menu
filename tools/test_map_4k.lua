return function(E)
 local G,M,D,F=require('game'),require('map_4k'),require('map_4k_runtime_data'),require('features')
 local r,w,wf=wml.read_u32,wml.write_u32,wml.write_f32
 local count=r(0x8370DD60);local record=0x82FF5EC8;local saved={}
 for a=record,record+16,4 do saved[a]=r(a) end
 local find=E.fake[0x82643430];E.fake[0x82643430]=function(c) c:set_r(3,0) end
 local output=0x5CE00000;w(0x8370DD60,1)
 local old_enabled=F.enabled;F.enabled=false
 for _,prefix in ipairs({'map_store_','map_mp_','map_blip','map_act_kill','map_act_location','map_act_protectacquire','map_other_blip_human','map_other_blip_vehicle','map_start_mission_','ui_comp_gang_','mp_player_arrow_','act_ico_'}) do
  local row
  for _,v in ipairs(D.markers) do if v.name:sub(1,#prefix)==prefix then row=v;break end end
  assert(row,'city and multiplayer marker definitions')
  for i=1,4 do w(record+i*4,row.new[i]) end
  M.count=-1
  local c=E.ctx();c.regs[7]=0;c.regs[5]=output;c.regs[6]=output+4
  c.call_original=function() wf(output,row.new[3]*1.5);wf(output+4,row.new[4]*1.5) end
  E.hooks[0x8227E2E0](c)
  assert(wml.read_f32(output)==row.old[3]*1.5 and wml.read_f32(output+4)==row.old[4]*1.5,'4K city/MP marker keeps native size with tweaks off')
  local arc=E.ctx();arc.regs[3]=0;arc.fregs[4]=1
  arc.call_original=function() assert(arc:f(4)==1/row.scale,'native circular marker size') end
  assert(M.arc(arc) and arc:f(4)==1,'arc size restored after native draw')
  arc.call_original=function() error('native draw failure') end
  assert(not pcall(M.arc,arc) and arc:f(4)==1,'failed marker draw restores scale')
 end
 w(record+4,0);w(record+8,0);w(record+12,17);w(record+16,19);M.count=-1
 local c=E.ctx();c.regs[7]=0;c.regs[5]=output;c.regs[6]=output+4
 c.call_original=function() wf(output,17);wf(output+4,19) end
 E.hooks[0x8227E2E0](c)
 assert(wml.read_f32(output)==17 and wml.read_f32(output+4)==19,'stock or missing-atlas marker remains native')
 for a,v in pairs(saved) do w(a,v) end
 w(0x8370DD60,count);E.fake[0x82643430]=find;M.count=-1;F.enabled=old_enabled
 print('4K maps: city/MP marker sizes, always-on presentation, native fallback and error restoration OK')
end
