local D={}
local function guest(l,r)
 local h=l.hall.V:get(r.id)
 local a=l.field.crew:get(r.id)
 if h and h.o and a and a.phase=="placed" and l.field.crew:object(r.id)==h.o then return h,a end
end
function D.plan(l,ctx,g,d,car,door)
 if d.kind~="free" or l.random()>.55 then return end
 local capacity=({Lin=2,Troy=2,Aisha=2})[d.name] or 1
 d.friends={}
 for _,row in ipairs(g.list) do
  if row.id and row.id~=d.id and row.name~=g.host and (row.name~="Aisha" or d.name=="Gat") and #d.friends<capacity then
   local h=guest(l,row)
   if h and h.mode=="stay" and not h.partner and not h.home and not h.out and not h.summoned then
    local seat=#d.friends+1
    local x,y,z=l.G.vec(car+20)
    local at=seat==1 and {2*x-door[1],y,2*z-door[3]} or {door[1]-wml.read_f32(car+56)*1.4,y,door[3]-wml.read_f32(car+64)*1.4}
    local r={id=row.id,name=row.name,spot=h.spot,seat=seat}
    d.friends[seat]=r
    l.names[row.name]="free"
    l.hall.V:depart(ctx,h,{at},"free")
    h.out.passenger=r
   end
  end
 end
 for _,r in ipairs(d.friends) do if d.name=="Lin" and r.name=="Gat" then d.chat,d.johnny=0,r end end
end
function D.finish(l,ctx,d,car)
 for _,r in ipairs(d.friends or {}) do
  local h,a=guest(l,r)
  l.names[r.name]=nil
  if h and h.out and h.out.passenger==r then
   h.out,h.departed=nil,nil
   if car and l.wheel:inside(h.o,car) then
    a.drives=d.car
    l.hall:take(r.id);a.out=true;l.field.crew:release(r.id)
   elseif h.mode=="listen" or h.mode=="lost" then h.spot=r.spot
   else l.hall.V:go(ctx,h,r.spot) end
  end
 end
 d.friends,d.chat=nil,nil
end
function D.ready(l,ctx,d,car,dt,driver)
 if not d.friends then return true end
 if driver.mode=="listen" then return false end
 local waiting=false
 for _,r in ipairs(d.friends) do
  local h=guest(l,r)
  if h and h.out and h.out.passenger==r and not l.wheel:inside(h.o,car) then
   if h.mode=="listen" then return false end
   if not r.ordered and h.mode=="gone" then
    r.ordered=true
    if not l.wheel:enter(ctx,h.o,car,r.seat) then r.failed=true end
   end
   if not r.failed then waiting=true end
  end
 end
 if d.chat and (driver.d or 99)<10 and not l.field.word then
  local h=guest(l,d.johnny)
  if h and (h.d or 99)<10 then
   local lines={{"Lin","Don't touch that seat."},{"Gat","My knees are up by my ears."},{"Lin","Last time you broke the lever."},{"Gat","I fixed it, didn't I?"}}
   local q=lines[d.chat+1]
   if q then l.field.api.say(q[1],q[2]);d.chat=d.chat+1 end
  end
 end
 if driver.mode~="gone" then return false end
 d.waiting=(d.waiting or 0)+dt
 return not waiting or d.waiting>=14
end
return D
