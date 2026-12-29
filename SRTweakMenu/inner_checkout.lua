-- Arena Rim Jobs during the one post-ride visit. Only replace the shop's discount
-- while the stock quote, confirmation or purchase is on the stack. Never edit part
-- records, currency, repair prices or the store's saved discount.
local C={}
local SCREEN,RATE=0x83A0A7F0,0x8370E734
local discount=require("inner_deal").percent/100
local kinds=require("vehicle_cust").slot_types
local function selected(G,car,mode)
 local read,ok=wml.read_u32,G.pointer_ok
 local state=read(car+G.CUST_STATE)
 local cust=ok(state) and read(state+8)
 if not cust or not ok(cust) then return end
 local n,slots,types=read(cust),read(cust+4),read(G.SLOT_TYPES)
 if n<1 or n>64 or not ok(slots) or not ok(types) then return end
 local part,cost
 if mode==1 then
  local i,j=read(SCREEN+152),read(SCREEN+300)
  if i>=32 or j>=32 then return end
  part=read(SCREEN+164+4*j)
  if not ok(part) or wml.read_u8(part+48)~=0 then return end
  local slot=read(SCREEN+24+4*i)
  if slot~=slots+read(part+44)*16 or slot>=slots+16*n or j>=read(slot+8) or
    read(slot+12)+52*j~=part then return end
  cost=read(part+8)
 elseif mode==3 then
  -- The paint picker uses the part at screen->current+12 (8230E458).
  local owner=read(SCREEN+292)
  local i,j=read(SCREEN+436),read(SCREEN+1296)
  if not ok(owner) or i>=33 or j>=read(SCREEN+1292) or j>=256 then return end
  local group=read(SCREEN+304+4*i)
  local prices=ok(group) and read(group+28)
  if not prices or not ok(prices) then return end
  part,cost=read(owner+12),read(prices+4*j)
  if not ok(part) then return end
 else return end
 local idx=read(part+44)
 if idx>=n or cost<=0 or cost>20000 then return end
 local slot=slots+16*idx
 local base,count=read(slot+12),read(slot+8)
 if not ok(base) or part<base or (part-base)%52~=0 or (part-base)//52>=count then return end
 local offset=read(slot)-types
 if offset<0 or offset%16~=0 then return end
 local kind=offset//16
 local info=kinds[kind+1]
 if not info then return end
 if kind~=1 and kind~=46 and kind~=9 and info[2]~="body mod" and info[2]~="wheels" and info[2]~="color" then return end
 local key=kind==46 and "paint" or kind==1 and "rims" or kind==9 and "nitrous" or "slot"..idx
 return key,cost
end

local function quote(G,field,session,ctx,op)
 if not field.inside or (ctx:r(3)&0xffffffff)~=SCREEN then return end
 local s=session()
 local r=s and s.rim
 if not r or not r.chain or s.phase~="rim_shop" or (s.data.rimPaid and not r.counter) then return end
 local p=G.player()
 if not p or p==0 then return end
 local car,h=G.vehicle_object(p)
 if not car or h~=r.car or wml.read_u32(SCREEN+12)~=h then return end
 local mode=wml.read_u32(SCREEN+20)
 if (op=="part" and mode~=1) or (op=="color" and mode~=3) then return end
 local store=wml.read_u32(SCREEN+8)
 if not G.pointer_ok(store) then return end
 local key,price=selected(G,car,mode)
 if not key then return end
 local c=r.counter
 if c and (c.used[key] or c.count>=3 or c.store~=store) then return end
 local old=wml.read_f32(RATE)
 if not (old>=0 and old<1) then return end
 -- The vanilla paint commit multiplies twice, the quote only once.
 local effective=mode==3 and 1-(1-old)^2 or old
 if effective>=discount then return end
 local rate=op=="buy" and mode==3 and 1-math.sqrt(1-discount) or discount
 return {s=s,r=r,p=p,key=key,price=price,store=store,old=old,rate=rate,cash=wml.read_u32(p+G.P.CASH)}
end

function C.install(G,field,session)
 local enabled,busy=false,false
 local function intercept(op,ctx)
  if not enabled or busy or not field.inside then return ctx:call_original() end
  local guard=field.guard
  local q=guard:run("price",quote,G,field,session,ctx,op)
  if not q then return ctx:call_original() end
  busy=true
  local called,result=false,nil
  guard:run("checkout",function()
   wml.write_f32(RATE,q.rate)
   called=true
   result=ctx:call_original()
  end)
  -- Restore even after an exception. A different value belongs to somebody else.
  local ok,err=pcall(function()
   if math.abs(wml.read_f32(RATE)-q.rate)<.0000001 then wml.write_f32(RATE,q.old) end
   if op~="buy" or not called or session()~=q.s or q.s.rim~=q.r or G.player()~=q.p then return end
   local debit=q.cash-wml.read_u32(q.p+G.P.CASH)
   if debit<=0 then return end
   local c=q.r.counter or {used={},saved=0,count=0,store=q.store}
   q.r.counter,q.s.data.rimPaid=c,true
   c.used[q.key]=true
   c.count=c.count+1
   c.saved=c.saved+math.max(0,q.price*100-debit)
   field.log("[IC garage] counter "..q.key.." debit="..debit.." #"..c.count)
  end)
  busy=false
  if not ok or not guard:allowed("checkout") then
   enabled=false
   field.log("[IC garage] counter stopped "..tostring(err or "hook error"))
  end
  if not called then return ctx:call_original() end
  return result
 end
 local ready=true
 for _,pair in ipairs({{0x8230ECF0,"buy"},{0x8230E148,"ask"},{0x8230F088,"part"},{0x8230F1A0,"color"}}) do
  local op=pair[2]
  if not G.hook(pair[1],function(ctx) return intercept(op,ctx) end) then ready=false;break end
 end
 enabled=ready
 field.log("[IC garage] "..(ready and "counter hooks ready" or "receipt fallback"))
 return ready
end
return C
