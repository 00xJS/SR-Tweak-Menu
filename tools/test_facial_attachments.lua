return function(T)
 local A,E,G=require('facial_attachments'),require('facial_expressions'),require('game')
 local r32,w32,w8,wf=wml.read_u32,wml.write_u32,wml.write_u8,wml.write_f32
 local p=T.player
 local old={active=E.active,player_for=T.fake[A.player_for],find=T.fake[A.find_target],
  custom=r32(p+G.CUSTOM),owner=r32(p+G.ANIM_OWNER)}
 local base=0x5E780000
 local record,node,c,name,mesh,owner,anim,data,descriptor=base,base+0x100,base+0x200,
  base+0x300,base+0x400,base+0x500,base+0x1000,base+0x4000,base+0x5000
 local id=251;local old_library=r32(A.library+id*24+8)
 w32(p+G.CUSTOM,record);w32(record,node);w32(node+12,c);w32(node+16,node)
 w32(c,name);w32(c+8,mesh);w32(c+44,id);w32(c+48,0xFFFFFFFF);w32(A.library+id*24+8,data)
 w32(data+24,0);w32(data+8,210);w32(data+28,data+0x100)
 w32(p+G.ANIM_OWNER,owner);w32(owner+3592,1234)
 w32(anim+7160,0x82432C70);w32(anim+7164,p);w8(anim+7253,3)
 for i,v in ipairs({{1001,0.75},{2001,0.5},{9999,1}}) do
  local at=anim+6912+(i-1)*12;w32(at,0);w32(at+4,v[1]);wf(at+8,v[2])
 end
 T.fake[A.player_for]=function(ctx) assert(ctx:r(3)==1234);ctx:set_r(3,anim) end
 T.fake[A.find_target]=function(ctx)
  assert(ctx:r(3)==data,'targets resolved in the worn component library')
  ctx:set_r(3,ctx:r(4)==1001 and 54 or ctx:r(4)==2001 and 55 or 0xFFFFFFFF)
 end
 E.active=function(_,actor) return actor==p and 0 or nil end
 local function put_name(s)
  for i=0,63 do w8(name+i,i<#s and s:byte(i+1) or 0) end
 end
 local expected=false;local invoked=0
 local function draw(actor,fail)
  local ctx=T.ctx();ctx.regs[3]=mesh;ctx.regs[4]=actor;ctx.regs[5]=descriptor
  for i=0,81 do w8(descriptor+52+i,(i*17+3)%256) end
  ctx.call_original=function()
   invoked=invoked+1
   if expected then
    assert(wml.read_u16(descriptor+52)==2,'two valid morph commands copied')
    assert(wml.read_u8(descriptor+54)==191 and wml.read_u8(descriptor+55)==54)
    assert(wml.read_u16(descriptor+56)==id)
    assert(wml.read_u8(descriptor+58)==127 and wml.read_u8(descriptor+59)==55)
    assert(wml.read_u16(descriptor+60)==id,'both commands use the component library')
   else assert(wml.read_u8(descriptor+52)==3,'fallback descriptor remains untouched') end
   if fail then error('fake renderer failure') end
  end
  local ok=pcall(T.hooks[A.draw],ctx)
  assert(ok~=not not fail,'renderer error propagates')
  for i=0,81 do assert(wml.read_u8(descriptor+52+i)==(i*17+3)%256,'descriptor restored') end
 end
 expected=true
 for _,s in ipairs({'hEyeb_A','hBear_thin','hMust_b','hSBur_c'}) do put_name(s);draw(p) end
 draw(p,true)
 expected=false;draw(p+0x10000)
 put_name('shirt');draw(p)
 put_name('hEyeb_A');w32(c+44,0xFFFFFFFF);draw(p);w32(c+44,id)
 w32(anim+7164,p+0x10000);draw(p);w32(anim+7164,p)
 w8(anim+7253,21);draw(p);w8(anim+7253,3)
 w32(A.library+id*24+8,0);draw(p);w32(A.library+id*24+8,data)
 E.active=function() return nil end;draw(p)
 assert(invoked==12,'each draw invokes the original exactly once')
 -- Native emotions on a worn piece through its private library (2.5.10): the face's
 -- stream {hash, weight} maps to the piece's own native targets after the 42 imported keys.
 local R=require('juiced_runtime');local real_mesh,real_for=R.mesh,R.for_mesh
 R.mesh=function() return 'hbear_thin' end
 R.for_mesh=function(n) assert(n=='hbear_thin');return {id=200,native={[1001]=44,[2001]=50}} end
 local out=A.private_native(T.ctx(),p,mesh)
 assert(out and #out==2 and out[1].id==200 and out[1].target==44 and out[1].weight==191 and out[2].target==50,'native stream drives the private piece library')
 R.mesh=function() return 'pc_body' end;assert(A.private_native(T.ctx(),p,mesh)==nil,'the body keeps the game library')
 R.mesh,R.for_mesh=real_mesh,real_for
 E.active=old.active;T.fake[A.player_for]=old.player_for;T.fake[A.find_target]=old.find
 w32(p+G.CUSTOM,old.custom);w32(p+G.ANIM_OWNER,old.owner)
 w32(A.library+id*24+8,old_library)
 print('Facial attachments: resident render library at +44, released customization library at +48, live face weights, component morph library, eyebrows/beards/mustaches/sideburns, local actor guard, fallback and error restoration OK')
end
