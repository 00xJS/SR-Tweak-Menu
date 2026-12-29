-- Read the same fitted slot index and 52-byte option table as features.lua.
-- Only sample on arrival, cash changes and checkout. No retained engine pointers.
local M={}
function M.read(G,read,car)
 local ok=G.pointer_ok
 if not car or not ok(car) then return end
 local state=read(car+G.CUST_STATE)
 local cust=ok(state) and read(state+8)
 if not cust or not ok(cust) then return end
 local n,slots,types=read(cust),read(cust+4),read(G.SLOT_TYPES)
 if n<1 or n>64 or not ok(slots) or not ok(types) then return end
 local head=read(state)
 local node,seen,other=head,{},{}
 local result={uncovered={},cosmetics={},paint="",rims=-1,nitrous=-1}
 for _=1,64 do
  if not ok(node) then return end
  local part=read(node)
  if not ok(part) then return end
  local idx=read(part+44)
  if idx>=n or seen[idx] then return end
  seen[idx]=true
  local slot=slots+idx*16
  local kind,count,base=read(slot)-types,read(slot+8),read(slot+12)
  if kind<0 or kind%16~=0 or not ok(base) or part<base or (part-base)%52~=0 then return end
  local option=(part-base)//52
  if option>=count then return end
  local start=read(node+4)
  local c,paint=start,{}
  if c~=0 then
   for j=1,8 do
    if not ok(c) then return end
    paint[j]=read(c+4)
    c=read(c+8)
    if c==start or c==0 then break end
    if j==8 then return end
   end
  end
  local colours=table.concat(paint,",")
  kind=kind//16
  local slotName=require("vehicle_cust").slot_types[kind+1]
  if slotName and (slotName[2]=="body mod" or slotName[2]=="color" or slotName[2]=="wheels") and kind~=46 and kind~=1 then
   result.cosmetics["slot"..idx]={value=option..":"..colours,label=slotName[1]}
  end
  if not result.cosmetics["slot"..idx] and kind~=46 and kind~=1 and kind~=9 then
   result.uncovered[#result.uncovered+1]=idx.."="..option..":"..colours
  end
  if kind==46 then result.paint=colours
  elseif kind==1 then result.rims=option
  elseif kind==9 then
   if count~=2 then return end
   result.nitrous=option
  else other[#other+1]=idx.."="..option..":"..colours end
  node=read(node+8)
  if node==head or node==0 then
   table.sort(result.uncovered);result.uncovered=table.concat(result.uncovered,";")
   table.sort(other)
   result.other=table.concat(other,";")
   return result
  end
 end
end
function M.purchase(a,b)
 if not a or not b or a.uncovered~=b.uncovered then return end
 local result={}
 local count=0
 for k,v in pairs(b.cosmetics) do
  if not a.cosmetics[k] then return end
  if a.cosmetics[k].value~=v.value then count=count+1;result[k]=v.label end
 end
 for k in pairs(a.cosmetics) do if not b.cosmetics[k] then return end end
 for _,k in ipairs({"paint","rims","nitrous"}) do
  if a[k]~=b[k] then count=count+1;result[k]=k end
 end
 if count==1 and (a.other==b.other or not (result.paint or result.rims or result.nitrous)) then return result end
end
function M.value(f,k) return f.cosmetics[k] and f.cosmetics[k].value or f[k] end
-- One purchase never touches another part as well. whole: a visit, where it may.
function M.changes(a,b,whole)
 if not a or not b or not whole and a.other~=b.other then return end
 local changes={}
 if b.paint~="" and a.paint~=b.paint then changes.paint=true end
 if b.rims>=0 and a.rims~=b.rims then changes.rims=true end
 if b.nitrous==0 and a.nitrous~=0 then changes.nitrous=true end
 return next(changes) and changes
end
return M
