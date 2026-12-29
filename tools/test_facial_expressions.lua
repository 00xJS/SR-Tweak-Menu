return function(T)
 local E,G,F=require('facial_expressions'),require('game'),require('features')
 local r32,w32,wf=wml.read_u32,wml.write_u32,wml.write_f32
 local p=T.player
 local old={enabled=E.enabled,lookup=T.fake[E.ADDR.lookup],incap=T.fake[E.ADDR.incapacitated],
  health=wml.read_f32(p+G.P.HEALTH),front=G.in_front_end,cut=G.in_cutscene,screen=G.screen_up,
  count=r32(E.ADDR.count),selected=E.selected,preview=E.preview,expression=F.expression}
 local words={}
 local function patch(a,n) words[a]=r32(a);w32(a,n) end
 local names={'Angry','Disgust','Fear','Joy','Sad','Surprise','None'}
 local function text(a) local s={};for i=0,40 do local b=wml.read_u8(a+i);if b==0 then break end;s[#s+1]=string.char(b) end;return table.concat(s) end
 for i,n in ipairs(names) do
  local at=E.ADDR.table+(i-1)*28
  patch(at,100+i);patch(at+4,1000+i);patch(at+12,2000+i)
 end
 w32(E.ADDR.count,#names);E.cache={};E.enabled=function() return true end
 G.in_front_end=function() return false end;G.in_cutscene=function() return false end;G.screen_up=function() return false end
 wf(p+G.P.HEALTH,100)
 T.fake[E.ADDR.lookup]=function(c)
  local n=text(c:r(3));local id=0xFFFFFFFF
  for i,v in ipairs(names) do if n==v then id=i-1 end end;c:set_r(3,id)
 end
 local down=false;T.fake[E.ADDR.incapacitated]=function(c) c:set_r(3,down and 1 or 0) end
 for _,off in ipairs({3564,3568,3584}) do patch(p+off,0xFFFFFFFF) end
 local function getter(actor)
  local c=T.ctx();c.regs[3]=actor;c.call_original=function() c:set_r(3,0xFFFFFFFF) end
  T.hooks[E.ADDR.get](c);return c:r(3)
 end
 local count,list=0x5E750000,0x5E751000
 local function build()
  local c=T.ctx();c.regs[3]=p;c.regs[4]=count;c.regs[5]=list;wml.write_u8(count,0)
  c.call_original=function()
   local id=getter(p)
   if id~=(0xFFFFFFFF) then
    assert(r32(p+3564)<#names and r32(p+3568)<#names,'native transition never indexes previous emotion -1')
    for j,off in ipairs({4,12}) do
     w32(list+(j-1)*12,0);w32(list+(j-1)*12+4,r32(E.ADDR.table+id*28+off));wf(list+(j-1)*12+8,1)
    end
    wml.write_u8(count,2)
   end
  end
  T.hooks[E.ADDR.build](c);return wml.read_u8(count)
 end
 for i,n in ipairs(names) do if n~='None' then
  E.release();assert(E.request(T.ctx(),n));assert(getter(p)==i-1,'actual player getter returns '..n)
  assert(getter(p+0x10000)==0xFFFFFFFF,'NPC getter stays native')
  assert(build()==2 and r32(list+4)==1000+i and r32(list+16)==2000+i,'native face builder receives eye/mouth morph checksums')
 end end
 assert(E.request(T.ctx(),'None'));assert(build()==0 and getter(p)==0xFFFFFFFF,'None removes face contribution')
 for _,off in ipairs({3564,3568,3584}) do assert(r32(p+off)==0xFFFFFFFF,'None restores native player emotion cache') end
 E.request(T.ctx(),'Angry');E.request(T.ctx(),'Joy',true)
 assert(getter(p)==3 and E.selected=='Angry','hover is separate from saved expression')
 E.preview=nil;assert(getter(p)==0,'leaving preview restores saved selection')
 down=true;assert(getter(p)==0xFFFFFFFF,'incapacitated player remains native');down=false
 G.in_cutscene=function() return true end;assert(getter(p)==0xFFFFFFFF,'cutscene face animation remains native')
 G.in_cutscene=function() return false end;wf(p+G.P.HEALTH,0);assert(getter(p)==0xFFFFFFFF,'dead face remains native')
 wf(p+G.P.HEALTH,100);assert(getter(p)==0,'selection reapplies after recovery')
 E.release();w32(E.ADDR.count,0);E.cache={}
 assert(not E.request(T.ctx(),'Joy'),'missing facial data reports failure rather than claiming success')
 E.selected=nil;E.preview=nil
 for a,n in pairs(words) do w32(a,n) end
 E.enabled=old.enabled;T.fake[E.ADDR.lookup]=old.lookup;T.fake[E.ADDR.incapacitated]=old.incap
 G.in_front_end,G.in_cutscene,G.screen_up=old.front,old.cut,old.screen
 wf(p+G.P.HEALTH,old.health);w32(E.ADDR.count,old.count)
 E.selected,E.preview,F.expression=old.selected,old.preview,old.expression;E.cache={}
 print('Facial expressions: local player render gate, six native indices, face/mouth contributions, initialized transition, None restore, hover isolation and cutscene/death guards OK')
end
