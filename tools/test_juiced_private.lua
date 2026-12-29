return function(T)
 require('talk_face').stop()   -- (a line said by an earlier test must not add mouth shapes here)
 local J0=require('juiced_player');local real_blend=J0.BLEND;J0.BLEND=0   -- (blends are tested on their own at the end)
 local J,R,E,A,G,F=require('juiced_player'),require('juiced_runtime'),require('facial_expressions'),require('facial_attachments'),require('game'),require('features')
 local p=T.player;local w32,r32,w8,r8,wf=wml.write_u32,wml.read_u32,wml.write_u8,wml.read_u8,wml.write_f32
 local base=0x5D000000
 local owner,mesh,text,descriptor,count,list=base,base+0x10000,base+0x11000,base+0x12000,base+0x13000,base+0x14000
 local old={enabled=E.enabled,selected=E.selected,preview=E.preview,expression=F.expression,
  screen=G.screen_up,cut=G.in_cutscene,front=G.in_front_end,health=wml.read_f32(p+G.P.HEALTH),
  banks=R.banks,pending=R.pending,failed=R.failed,armed=R.armed,open=io.open}
 local words,bytes={},{}
 local function patch(a,v) if words[a]==nil then words[a]=r32(a) end;w32(a,v) end
 local function patchbyte(a,v) if bytes[a]==nil then bytes[a]=r8(a) end;w8(a,v) end
 local model,record,node,component=base+0x20000,base+0x21000,base+0x22000,base+0x23000
 patch(p+G.ANIM_OWNER,owner);patch(mesh+4,0xFFFFFFFF)
 patch(owner+3732,model);patchbyte(owner+3740,1);patch(model+88,mesh)
 patch(p+G.CUSTOM,record);patch(record,node);patch(node+12,component);patch(node+16,node)
 patch(component,text);patch(component+8,mesh+0x100);patch(component+44,0xFFFFFFFF)
 local saved={}
 for _,address in pairs(R.ADDR) do saved[address]=T.fake[address] end
 saved[E.ADDR.incapacitated]=T.fake[E.ADDR.incapacitated]
 patch(R.ADDR.free,R.ADDR.registry+180*24)
 for id=180,229 do
  local e=R.ADDR.registry+id*24
  for at=0,20,4 do patch(e+at,0) end
  patch(e,R.ADDR.registry+(id==229 and 180 or id+1)*24)
  patch(e+4,R.ADDR.registry+(id==180 and 229 or id-1)*24)
  patch(e+16,id)
 end
 local allocs,registers,reads,next_memory,alloc_fail=0,0,0,0x56000000,false
 T.fake[R.ADDR.alloc]=function(c)
  allocs=allocs+1
  assert(c:r(3)==0 and c:r(5)==0x3000 and c:r(6)==4,'committed private memory allocation')
  if alloc_fail then c:set_r(3,0);return end
  local memory=next_memory;next_memory=next_memory+((c:r(4)+65535)&~65535)
  c:set_r(3,memory)
 end
 T.fake[R.ADDR.register]=function(c)
  registers=registers+1
  local memory=c:r(4);local node=r32(R.ADDR.free)
  assert(node~=0 and r32(node+8)==0,'native free slot required')
  -- Format-2 relocation performed by native 8222BE18.
  for _,at in ipairs({28,32,36,16,20}) do
   local off=r32(memory+at);w32(memory+at,off==0xFFFFFFFF and 0 or memory+off)
  end
  for i=0,r32(memory+8)-1 do
   local at=r32(memory+28)+i*48+44
   local off=r32(at);assert(off<0x100000,'never relocate a parsed buffer twice')
   w32(at,off==0xFFFFFFFF and 0 or memory+off)
  end
  local following,previous=r32(node),r32(node+4)
  w32(R.ADDR.free,following);w32(previous,following);w32(following+4,previous)
  w32(node,node);w32(node+4,node);w32(node+8,memory)
  c:set_r(3,r32(node+16))
 end
 T.fake[E.ADDR.incapacitated]=function(c) c:set_r(3,0) end
 local corrupt,missing=false,false
 io.open=function(path,mode)
  local file=old.open(path,mode)
  if path:find('/juiced_runtime/',1,true) and mode=='rb' then
   reads=reads+1
   if missing then if file then file:close() end;return nil end
   if corrupt and file then
    return {read=function(_,n) local s=file:read(n);return string.char(s:byte(1)~1)..s:sub(2) end,
     close=function() file:close() end}
   end
  end
  return file
 end
 R.banks={};R.pending={};R.failed={};R.armed=nil
 E.enabled=function() return true end;E.release();E.preview=nil
 G.screen_up=function() return false end;G.in_cutscene=function() return false end
 G.in_front_end=function() return false end;wf(p+G.P.HEALTH,100)
 local function mesh_name(name)
  for i=0,95 do w8(text+i,i<#name and name:byte(i+1) or 0) end
  -- Render objects are opaque: their +4 is never a wear-option name.
  w32(mesh+4,0xFFFFFFFF)
  w32(model+88,name=='pc_body' and mesh or mesh+0x200)
  w32(component+8,name~='pc_body' and mesh or mesh+0x100)
 end
 mesh_name('pc_body')
 assert(R.mesh(mesh,p)=='pc_body','body resolves through model resource +88, with opaque render +4')
 patchbyte(owner+3740,0);assert(R.mesh(mesh,p)==nil,'do not dereference a different owner resource kind')
 patchbyte(owner+3740,1)
 E.selected='Juiced_angry';F.expression='Juiced_angry';J.disarm()
 G.in_front_end=function() return true end
 for _=1,20 do F.update_expression(T.ctx(),p,false) end
 assert(not E.request(T.ctx(),'Juiced_angry'),'no import from frontend/loading')
 G.in_front_end=function() return false end;G.screen_up=function() return true end
 assert(not E.request(T.ctx(),'Juiced_angry'),'no import on native loading/pause screen')
 for _=1,20 do F.update_expression(T.ctx(),p,false) end
 G.screen_up=function() return false end
 for _=1,100 do F.update_expression(T.ctx(),p,false) end
 assert(not J.ready(T.ctx(),p,'Juiced_angry'),'saved selection waits for menu choice')
 assert(allocs==0 and registers==0 and reads==0,'saved imported selection has zero loading-time asset work')
 local function build()
  local c=T.ctx();c.regs[3]=p;c.regs[4]=count;c.regs[5]=list
  c.call_original=function() w8(count,1);w32(list+4,0x12345678);wf(list+8,.6) end
  T.hooks[E.ADDR.build](c)
  assert(r8(count)==1 and r32(list+4)==0x12345678,'native command stream intact')
 end
 local observed,fail_draw={},false
 local function draw(n,actor)
  local c=T.ctx();c.regs[3]=mesh;c.regs[4]=actor or p;c.regs[5]=descriptor
  wml.write_u16(descriptor+52,n or 1)
  for i=0,19 do local at=descriptor+54+i*4;w8(at,180);w8(at+1,7+i);wml.write_u16(at+2,50) end
  local before={};for i=0,81 do before[i]=r8(descriptor+52+i) end
  local a,b,d=allocs,registers,reads
  c.call_original=function()
   observed={};local total=wml.read_u16(descriptor+52)
   assert(total<=20,'draw packet bounded')
   for i=0,total-1 do local at=descriptor+54+i*4
    observed[#observed+1]={weight=r8(at),target=r8(at+1),id=wml.read_u16(at+2)}
   end
   if fail_draw then error('fake draw failure') end
  end
  local ok=pcall(T.hooks[A.draw],c)
  assert(ok~=fail_draw,'draw error propagates')
  for i=0,81 do assert(r8(descriptor+52+i)==before[i],'restore descriptor even on draw errors') end
  assert(a==allocs and b==registers and d==reads,'render hook has no guest allocation or file I/O')
 end
 draw();assert(#observed==1,'before activation native draw untouched')
 patch(J.ADDR.clock,1000)
 local index=0
 for _,clip in ipairs(J.clips) do
  assert(E.request(T.ctx(),clip.id),'menu selection loads real imported data')
  J.release();build();draw()
 assert(#observed==2 and observed[1].id==50,'native blink/lipsync retained')
  assert(observed[2].id==R.banks.pc_body.id and observed[2].target==index and observed[2].weight==255,clip.id..' private target')
  index=index+#clip.keys
 end
 assert(index==42 and allocs==1 and registers==1 and reads==1,'26 selections share one private 42-key body bank')
 assert(E.request(T.ctx(),'Juiced_angry'));J.release();draw()
 patch(J.ADDR.clock,1267);draw()
 assert(#observed==3 and observed[2].weight>=126 and observed[2].weight<=128,'source interpolation')
 assert(observed[2].weight+observed[3].weight>=254,'blend sum within byte rounding')
 draw(20);assert(#observed==20 and observed[19].id==R.banks.pc_body.id and observed[20].id==R.banks.pc_body.id,'reserve imported pose capacity')
 draw(19);assert(#observed==20)
 fail_draw=true;draw();fail_draw=false
 patch(J.ADDR.clock,2000);draw();assert(#observed==2 and observed[2].target==1,'hold final source pose')
 local kept=E.selected
 assert(E.request(T.ctx(),'Juiced_happy',true));draw()
 assert(E.selected==kept and observed[2].target==J.indices[J.names.Juiced_happy.keys[1][2]],'hover previews without overwriting saved choice')
 E.preview=nil;draw()
 assert(observed[2].target==J.indices[J.names.Juiced_angry.keys[1][2]],'leaving hover restores the selected imported face')
 patch(J.ADDR.clock,3000);draw()
 for _,name in ipairs({'heyeb_a','hbear_thin','hmust_a','hsbur_a'}) do
  mesh_name(name);local before=reads
  assert(R.mesh(mesh,p)==name,'worn render identity comes from component +8 and name +0')
  draw();assert(#observed==1 and R.pending[name] and reads==before,'queue worn mesh on render thread')
  J.update(T.ctx(),p);draw()
  assert(#observed==2 and observed[2].id==R.banks[name].id,'piece-specific converted geometry')
  assert(observed[2].id~=R.banks.pc_body.id,'separate facial piece library')
 end
 -- The game names worn pieces 'hbear_thin.cmeshx' (as in test_body_gender); 2.5.7 missed every one.
 for _,name in ipairs({'hbear_thin.cmeshx','hmust_a.cmeshx','heyeb_a.cmeshx','hsbur_a.cmeshx'}) do
  mesh_name(name)
  assert(R.mesh(mesh,p)==name:gsub('%.cmeshx$',''),'in-game .cmeshx facial piece resolves to its bank: '..name)
 end
 mesh_name('shirt');draw();assert(#observed==1,'clothing stays native')
 mesh_name('not_a_converted_piece');w32(mesh+4,text)
 draw();assert(#observed==1,'render +4 cannot spoof a converted mesh name')
 -- A broken customization ring must terminate and preserve native drawing.
 local current_node=r32(record);w32(record,0)
 assert(R.mesh(mesh,p)==nil,'missing customization record keeps native drawing')
 w32(record,current_node);w32(node+16,node+0x100);w32(node+0x100+16,node+0x100)
 assert(R.mesh(mesh+0x500,p)==nil,'non-head cycles terminate')
 w32(node+16,node)
 mesh_name('pc_body');draw(1,p+0x10000);assert(#observed==1,'NPC stays native')
 G.in_cutscene=function() return true end;draw();assert(#observed==1,'cutscene stays native')
 G.in_cutscene=function() return false end;wf(p+G.P.HEALTH,0);draw();assert(#observed==1,'death stays native')
 wf(p+G.P.HEALTH,100);assert(E.request(T.ctx(),'None'));draw();assert(#observed==1 and not J.state,'None removes pose')
 local main=F.page_expressions(T.ctx(),p)
 do local actions={};local headers=0;for _,r in ipairs(main.rows) do if r.kind=="header" then headers=headers+1 else actions[#actions+1]=r end end;assert(headers==3,"three expression groups");main.rows=actions end
 assert(#main.rows==33 and main.rows[1].id=='face_react','Reactive Expressions, None, six native and 25 distinct imported entries (no Blank)')
 local seen={}
 local labels={}
 for _,row in ipairs(main.rows) do
  assert(not row.label:lower():find('juiced',1,true),'no source prefix in expression names')
  assert(not labels[row.label],'all visible names are unique');labels[row.label]=true
 end
 assert(main.rows[3].label=='Angry 1' and main.rows[9].label=='Angry 2','number both angry variants')
 assert(main.rows[7].label=='Sad 1','number first sad variant')
 assert(labels['Sad 2'] and labels['Happy'] and labels['Death B'] and main.rows[6].label=='Joy','number only duplicate names')
 for i=9,33 do local row=main.rows[i];assert(row.kind=='action' and row.face_expression:find('^Juiced_'))
  assert(not seen[row.id]);seen[row.id]=true
 end
 local filename=wml.mod_folder..'/expression.txt';local input=old.open(filename,'rb')
 local prior=input and input:read('*a');if input then input:close() end
 main.rows[9].run(T.ctx())
 local input=assert(old.open(filename,'rb'));local choice=input:read('*a');input:close()
 assert(choice=='Juiced_angry\n' and F.expression=='Juiced_angry','real row persists its id')
 local grouped=F.page_expressions(T.ctx(),p);assert(grouped.rows[grouped.cursor].face_expression=='Juiced_angry','focus individual saved row across section headers')
 if prior then local out=assert(old.open(filename,'wb'));out:write(prior);out:close() else os.remove(filename) end
 local a,b=allocs,registers
 corrupt=true;assert(not R.load(T.ctx(),'heyeb_b'));corrupt=false
 assert(a==allocs and b==registers,'reject corrupt bank before allocation')
 missing=true;assert(not R.load(T.ctx(),'heyeb_b'));missing=false
 assert(a==allocs and b==registers,'missing bank keeps native face')
 local free=r32(R.ADDR.free);w32(R.ADDR.free,0);local d=reads
 assert(not R.load(T.ctx(),'heyeb_b'));assert(reads==d and allocs==a and registers==b,'slot exhaustion does no asset work')
 w32(R.ADDR.free,free);alloc_fail=true
 assert(not R.load(T.ctx(),'heyeb_b'));alloc_fail=false
 assert(registers==b,'allocation failure does not register null')
 local native_body_ptr=0x54000000;patch(R.ADDR.registry+50*24+8,native_body_ptr)
 local old_handle=r32(p+68);patch(p+68,old_handle+1);J.update(T.ctx(),p)
 assert(not R.armed and not J.ready(T.ctx(),p,'Juiced_angry'),'new session invalidates activation')
 assert(r32(R.ADDR.registry+50*24+8)==native_body_ptr,'native library never replaced')
 patch(p+68,old_handle)
 local a=allocs;assert(E.request(T.ctx(),'Juiced_angry'));assert(allocs==a,'reuse private memory')
 local bank=R.banks.pc_body;local memory=bank.memory
 w32(R.ADDR.registry+bank.id*24+8,0)
 assert(E.request(T.ctx(),'Juiced_angry') and bank.memory==memory and allocs==a,'registry reset reloads relative offsets safely')
 E.release();J.disarm();io.open=old.open
 for addr,v in pairs(words) do w32(addr,v) end
 for addr,v in pairs(bytes) do w8(addr,v) end
 for _,address in pairs(R.ADDR) do T.fake[address]=saved[address] end
 T.fake[E.ADDR.incapacitated]=saved[E.ADDR.incapacitated]
 R.banks,R.pending,R.failed,R.armed=old.banks,old.pending,old.failed,old.armed
 E.enabled,E.selected,E.preview,F.expression=old.enabled,old.selected,old.preview,old.expression
 G.screen_up,G.in_cutscene,G.in_front_end=old.screen,old.cut,old.front;wf(p+G.P.HEALTH,old.health)
 -- Blends (2.5.18): a new face fades in over J.BLEND ms while the one it replaces fades out.
 do local JP=require('juiced_player');JP.BLEND=250;JP.state=nil;JP.prev=nil end
 J0.BLEND=real_blend
 print('Private expressions: real body resource +88 and worn component +8/+0 render identity, opaque render objects, 26 menu rows without source prefixes, numbered duplicates including first variants, unchanged loading guards, bounded descriptors and session/registry recovery OK')
end

