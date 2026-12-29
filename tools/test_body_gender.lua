return function(T)
 local B,C,G,F=require('body_gender'),require('body_gender_data'),require('game'),require('features')
 local p=T.player;local w32,r32,wf=wml.write_u32,wml.read_u32,wml.write_f32
 local old={enabled=B.enabled,inputs=B.inputs,front=G.in_front_end,cut=G.in_cutscene,screen=G.screen_up,
  banks=B.banks,value=B.value,alloc=T.fake[B.ADDR.alloc],register=T.fake[B.ADDR.register]}
 local path=wml.mod_folder..'/body_gender.txt';local file=io.open(path,'rb');local saved=file and file:read('*a');if file then file:close() end
 local words={};local function put(a,v) if words[a]==nil then words[a]=r32(a) end;w32(a,v) end
 local function text(a,s) for i=1,#s+1 do wml.write_u8(a+i-1,i<=#s and s:byte(i) or 0) end end
 local page=F.page_sliders(T.ctx(),p,'Body','Body');local sliders={}
 for _,row in ipairs(page.rows) do if row.kind=='value' then sliders[#sliders+1]=row end end
 assert(#sliders==3 and sliders[1].label=='Muscle' and sliders[2].label=='Fat' and sliders[3].label=='Body Type','third Body slider preserves native slider order')
 assert(#C.banks==36,'complete body library catalog')
 local converted,fixed=0,0
 for _ in pairs(C.meshes) do converted=converted+1 end
 for _ in pairs(C.fixed) do fixed=fixed+1 end
 assert(converted==559 and fixed>=38 and C.meshes.htop_flattopb,
  'the stock Flat Top keeps its original body-shape morph')
 for _,m in ipairs(C.banks) do
  local f=assert(io.open(wml.mod_folder..'/body_gender/'..m.file,'rb'));local s=f:read('*a');f:close()
  assert(B.validate(s,m),'real body bank validation')
  assert(not B.validate(s:sub(1,-2),m),'truncation rejected')
  assert(not B.validate(s:sub(1,50)..string.char(s:byte(51)~1)..s:sub(52),m),'corrupt body bank rejected')
 end
 B.banks={};B.enabled=function() return true end;B.inputs=function() return .15,.75 end
 local front=false;G.in_front_end=function() return front end;G.in_cutscene=function() return false end;G.screen_up=function() return false end
 local owner,record,model,body,node,component,shirt,name=0x5D800000,0x5D802000,0x5D803000,0x5D804000,0x5D805000,0x5D806000,0x5D807000,0x5D808000
 put(p+G.ANIM_OWNER,owner);put(p+G.CUSTOM,record);put(p+G.P.HEALTH,0x42C80000)
 put(owner+3732,model);put(owner+3740,0x01000000);put(model+88,body)
 local root,buffers,resource=0x5D809000,0x5D80A000,0x5D80B000
 put(body+48,root);put(root+28,0x00010000);put(root+32,buffers);put(buffers+8,resource);put(resource+12,3295<<16)
 put(record,node);put(node+12,component);put(node+16,node);put(component,name);put(component+8,shirt)
 text(name,'covrs_baseballjrb_cl.cmeshx')
 put(B.ADDR.free,B.ADDR.registry+200*24)
 for i=200,210 do put(B.ADDR.registry+i*24,i<210 and B.ADDR.registry+(i+1)*24 or 0);put(B.ADDR.registry+i*24+8,0) end
 local allocations,registrations=0,0
 T.fake[B.ADDR.alloc]=function(ctx) allocations=allocations+1;ctx:set_r(3,0x5C000000+(allocations-1)*0x200000) end
 T.fake[B.ADDR.register]=function(ctx)
  registrations=registrations+1;local id=180+registrations;local ptr=ctx:r(4)
  -- Model the original format-2 parser's relative pointer fixups.
  local count=r32(ptr+8);local table_at=r32(ptr+28)
  for i=0,count-1 do local at=ptr+table_at+i*48+44;w32(at,ptr+r32(at)) end
  for _,off in ipairs({16,20,28,36}) do w32(ptr+off,ptr+r32(ptr+off)) end
  put(B.ADDR.registry+id*24+8,ptr);put(B.ADDR.registry+id*24+20,0);ctx:set_r(3,id)
 end
 B.disarm();front=true
 local real_open=io.open;local loading_bank_reads=0
 io.open=function(path,mode) if path:find('/body_gender/',1,true) then loading_bank_reads=loading_bank_reads+1 end;return real_open(path,mode) end
 assert(not B.set(T.ctx(),p,-50),'cannot activate during front end/save loading')
 B.update(T.ctx(),p);io.open=real_open
 assert(loading_bank_reads==0 and allocations==0 and registrations==0,'save loading performs no bank reads, allocation or registration')
 front=false;assert(B.set(T.ctx(),p,-50));B.update(T.ctx(),p)
 assert(not B.ready and allocations==1 and registrations==0,'bank upload is incremental and body waits for clothes')
 local bodybank=B.banks[C.meshes.pc_body.bank];assert(bodybank.at==32768,'bounded writes per update')
 for _=1,100 do B.update(T.ctx(),p);if B.ready and not B.pending then break end end
 assert(B.ready and not B.error and registrations==2,'body and worn shirt ready together: '..tostring(B.error))
 local commands=B.commands(p,body);local clothes=B.commands(p,shirt)
 assert(#commands==4 and #clothes==4,'four Fat/Muscle corners reach body and clothing')
 local total=0
 for i,c in ipairs(commands) do total=total+c.weight;assert(c.weight==clothes[i].weight,'same blend for body and clothing') end
 assert(math.abs(total-255)<=1 and B.commands(p+4,body)==nil,'gender normalized; NPCs untouched')
 assert(B.set(T.ctx(),p,-25));B.update(T.ctx(),p)
 local half=B.commands(p,body);local half_total=0
 for _,c in ipairs(half) do half_total=half_total+c.weight end
 assert(math.abs(half_total-127.5)<=2,'-25 continuously halves the breast, body and face blend')
 assert(B.set(T.ctx(),p,-50));B.update(T.ctx(),p)
 put(p+G.P.HEALTH,0);G.in_cutscene=function() return true end;B.update(T.ctx(),p)
 assert(B.commands(p,body) and B.commands(p,shirt),'stable player retains body and clothes through death/cutscenes')
 put(p+G.P.HEALTH,0x42C80000);G.in_cutscene=function() return false end
 local descriptor=0x5D900000;wml.write_u16(descriptor+52,1);wml.write_u8(descriptor+54,100);wml.write_u8(descriptor+55,3);wml.write_u16(descriptor+56,7)
 local function bytes() local s={};for i=0,81 do s[i+1]=string.char(wml.read_u8(descriptor+52+i)) end;return table.concat(s) end
 local before=bytes();local ctx=T.ctx();ctx.regs[3],ctx.regs[4],ctx.regs[5]=body,p,descriptor
 ctx.call_original=function() assert(wml.read_u16(descriptor+52)==5,'body commands append to native descriptor') end
 T.hooks[0x82195330](ctx);assert(bytes()==before,'draw descriptor restored')
 ctx.call_original=function() error('test draw failure') end
 assert(not pcall(T.hooks[0x82195330],ctx) and bytes()==before,'descriptor restored on render error')
 G.screen_up=function() return true end;B.update(T.ctx(),p)
 assert(B.ready and B.commands(p,body),'ordinary screens retain cached body; front-end loading is gated separately')
 G.screen_up=function() return false end;B.update(T.ctx(),p);assert(B.ready,'same player resumes safely')
 text(name,'unsupported_custom_coat.cmeshx');B.update(T.ctx(),p)
 assert(B.warning and B.ready and B.commands(p,body),'unknown clothing cannot reset the prepared body')
 -- A changed native render mesh on the same player reconnects without
 -- writing preference files or allocating a replacement bank.
 text(name,'covrs_baseballjrb_cl.cmeshx')
 local replacement=0x5D80C000;put(replacement+48,root);put(model+88,replacement)
 local was_allocations=allocations
 B.update(T.ctx(),p)
 assert(B.ready and B.commands(p,replacement) and allocations==was_allocations,'same-player outfit rebuild rebinds cached banks')
 local actor=0x5D810000
 put(actor+G.ANIM_OWNER,owner);put(actor+G.CUSTOM,record)
 G.in_cutscene=function() return true end
 assert(B.commands(actor,replacement),'cutscene actor sharing exact player customization stays shaped')
 put(actor+G.CUSTOM,record+4)
 assert(not B.commands(actor,replacement),'unrelated cutscene actor is excluded')
 G.in_cutscene=function() return false end
 -- A missing garment bank must not turn off the body while it streams.
 local shirt_index=C.meshes.covrs_baseballjrb_cl.bank
 local cached=B.banks[shirt_index];B.banks[shirt_index]=nil
 B.update(T.ctx(),p)
 assert(B.ready and B.pending and B.commands(p,replacement) and not B.commands(p,shirt),'new garment upload retains body')
 B.banks[shirt_index]=cached
 front=true
 B.update(T.ctx(),p)
 assert(not B.armed and not B.session and not B.commands(p,replacement),'front end ends authorization; no automatic loading work')
 front=false
 assert(B.set(T.ctx(),p,0) and not B.armed,'zero instantly restores native render')
 assert(not B.set(T.ctx(),p,0/0),'NaN slider rejected')
 B.disarm();B.enabled=old.enabled;B.inputs=old.inputs;B.banks=old.banks;B.value=old.value;B.error=nil
 G.in_front_end,G.in_cutscene,G.screen_up=old.front,old.cut,old.screen
 T.fake[B.ADDR.alloc],T.fake[B.ADDR.register]=old.alloc,old.register
 for a,v in pairs(words) do w32(a,v) end
 if saved then local f=assert(io.open(path,'wb'));f:write(saved);f:close() else os.remove(path) end
 print('Body gender: third slider, 596 mesh catalog, real bank checksums, incremental upload, save-load gate, shared clothing blend, render restoration, streaming continuity, cutscene rebind and unknown-clothing isolation OK')
end
