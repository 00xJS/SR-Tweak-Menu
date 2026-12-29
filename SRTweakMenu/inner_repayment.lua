local D=require("inner_deal")
local C=require("inner_crib")
local P=require("inner_progress")
local M={stash=0x8370D828,trust=3}
local function dollars()
 local v=wml.read_f32(M.stash)
 if not (v and v>=0 and v<=20000000) then return end
 return math.floor(v*100+.5)
end
function M.reset(field)
 field.repay,field.cut,field.payReady=nil,nil,nil
end
local function owes(s)
 local n=s.data.linDebt
 return type(n)=="number" and math.type(n)=="integer" and n>0 and n<=D.floor
end
function M.rows(field,s,w,visitor)
 local list={}
 if not owes(s) then return list end
 local function row(label,action)
  list[#list+1]={label,function()
   if s.phase~="idle" or not owes(s) or not P.allowed(s,w,"Lin") then return "Unavailable" end
   return action()
  end}
 end
 if visitor then
  local id=field.talkTo
  row("Hand Lin Up to "..D.money(s.data.linDebt),function()
   if not id or id~=field.talkTo then return "Visit ended" end
   field.repay={session=s,id=id}
   return "Offering cash on hand"
  end)
 else
  for _,a in ipairs(field.crew.list) do
   if a.name=="Lin" and a.phase=="with" then
    local id=a.id
    row("Hand Lin Up to "..D.money(s.data.linDebt),function()
     field.repay={session=s,id=id}
     return "Stay near Lin on foot"
    end)
   end
  end
 end
 if field.cut then
  row("Cancel Neighborhood Payment",function() field.cut=nil;return "Payment cancelled" end)
 else
  row("Use Next Hood Payout (Up to "..D.money(s.data.linDebt)..")",function()
   if field.cut then return "Already arranged" end
   field.cut={session=s,base=dollars()}
   return "One payout only. Cancel here anytime."
  end)
 end
 return list
end
local function note(s,id,text)
 table.insert(s.data.history,{id=id,who="Lin",text=text})
end
local function nearby(field,p,id)
 local a=field.crew:get(id)
 if not a or a.name~="Lin" or not (a.phase=="placed" and a.kind=="guest" or a.phase=="with") then return false end
 local o=field.crew:object(id)
 if not o or wml.read_f32(o+field.G.P.HEALTH)<=0 then return false end
 local h=wml.read_u32(o+field.G.P.VEHICLE)
 return (h==0 or h==0xffffffff or wml.read_u8(o+field.G.P.VEHICLE_BYTE)&16~=0)
  and not field.G.vehicle_object(p) and require("inner_crew").distance(field.G,p,o)<3
end
function M.step(field,s,w)
 local req,cut=field.repay,field.cut
 if not req and not cut then return end
 if not field.payReady or s.phase=="mission" or s.result or w.recovering or not owes(s)
  or not P.allowed(s,w,"Lin") or req and req.session~=s or cut and cut.session~=s then
  M.reset(field);return
 end
 if s.phase~="idle" then
  field.repay=nil
  if cut then cut.base=dollars() end
  return
 end
 local G=field.G
 local p=G.player()
 if p==0 or wml.read_u32(p+G.P.RESPECT)>=0x80000000 then M.reset(field);return end
 field.repay=nil
 local cash,home,homes
 if req then
  if not nearby(field,p,req.id) then return end
  cash=wml.read_u32(p+G.P.CASH)
  if cash==0 then note(s,"lin.wait","Keep it. Come see me when you've got it.");return end
 else
  local now=dollars()
  local before=cut.base
  cut.base=now
  if not now or not before or now<=before then return end
  cash=now-before
  homes=C.homes(field.world)
  if homes then
   home=homes.king and "king" or homes.lopez and "lopez" or not homes.price and homes.loft and "loft" or nil
  end
 end
 local d=s.data
 local amount=math.min(d.linDebt,cash)
 if amount<=0 or cash>0x7fffffff then return end
 local value=not req and dollars()
 if not req and value~=cut.base then return end
 if not req then
  local remainder=(value-amount)/100
  local rounded=string.unpack("f",string.pack("f",remainder))
  if math.floor(rounded*100+.5)~=value-amount then return end
 end
 local full=wml.read_u32(p+G.P.RESPECT_BAR)
 local respect=wml.read_u32(p+G.P.RESPECT)
 if req then wml.write_u32(p+G.P.CASH,cash-amount)
 else wml.write_f32(M.stash,(value-amount)/100) end
 field.cut=nil
 D.pay(d,amount)
 local reward=0
 if d.linDebt==0 and not d.awards.linRepaid then
  d.awards.linRepaid=true
  d.trust=d.trust+M.trust
  if full>0 and full<=0x7fffffff//99 and respect<99*full then
   reward=math.min(99*full-respect,math.max(1,full//10))
   wml.write_u32(p+G.P.RESPECT,respect+reward)
  end
 end
 local amountText=D.money(amount)
 local text
 if req then
  text=s:level()<3 and "Counted it. "..amountText..". " or "You remembered. "..amountText..". "
 else
  text=s:level()<3 and "Stopped by. Took my "..amountText..". " or "Swung by your place. Got my "..amountText..". "
 end
 note(s,"lin.paid",text..(d.linDebt==0 and "We're square." or D.money(d.linDebt).." left. No rush."))
 if home then
  local line=C.comment(s,w,{confirmed=true,session=s.id,who="Lin",item="cash",direction="pickup",home=home},homes,s.api.random)
  if line then note(s,"lin.crib",line:match("^.-%. (.+)$") or line) end
 end
 field.log(string.format("[IC] Lin %s cents=%d balance=%d respect=%d",req and "cash" or "income",amount,d.linDebt,reward))
end
return M
