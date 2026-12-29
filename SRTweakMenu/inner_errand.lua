-- Return together, using the church and store positions already read by the field adapter.
local E={}
function E.start(l,ctx,s,g,leader,way,shop)
 local V=l.hall.V
 local team={}
 local function add(h)
  local saved=h.spot
  local route={}
  for _,pt in ipairs(way) do route[#route+1]={pt[1]+#team*.85,pt[2],pt[3]} end
  if shop.inside and shop.inside[1] and shop.inside[1][1] and #team==0 then
   local inside=shop.inside[1]
   if (inside[1]-shop.at[1])^2+(inside[3]-shop.at[3])^2<100 then route[#route+1]=inside;route[#route+1]=shop.at end
  end
  for i=#way-1,1,-1 do route[#route+1]=route[i] end
  route[#route+1]={saved.x,saved.y,saved.z}
  team[#team+1]={id=h.id,name=h.name,saved=saved}
  V:depart(ctx,h,route,"free")
  h.out.trip=team;h.out.jog=l.random()<.25
  l.names[h.name]="free"
 end
 add(leader)
 for _,row in ipairs(g.list) do
  local h=row.id and V:get(row.id)
  if h and h.o and h~=leader and row.name~=g.host and h.mode=="stay" and not h.partner and not h.home and not h.out and not h.summoned and
     (h.name~="Aisha" or leader.name=="Gat") and #team<3 and (leader.name=="Gat" and h.name=="Aisha" or l.random()<.55) then add(h) end
 end
 l.on={trip=team,shop=shop,time=0}
 require("inner_extras").begin(l,ctx,l.on,leader)
end
function E.tick(l,ctx,s,w,dt,o)
 local d,V=l.on,l.hall.V
 if not o.free or o.open or o.talkTo then return end
 d.time=d.time+dt
 local done,abort=true,d.time>190 or s.task or s.rider
 for _,member in ipairs(d.trip) do
  local h=V:get(member.id)
  if not h or not h.o or not h.out or h.out.trip~=d.trip or h.failed>=3 or h.summoned then abort=true
  elseif h.mode~="gone" then done=false end
 end
 if done or abort then
  for _,member in ipairs(d.trip) do
   local h=V:get(member.id)
   l.names[member.name]=nil
   if h and h.out and h.out.trip==d.trip then
    h.out,h.departed=nil,nil
    if h.mode=="listen" or h.mode=="lost" then h.spot=member.saved
    elseif h.o then h.failed=0;V:go(ctx,h,member.saved) end
   end
  end
  return l:over()
 end
 require("inner_extras").step(l,ctx,d,dt)
 if d.shop and not d.opened then
  local tasks=l.field.tasks
  for _,member in ipairs(d.trip) do
   local h=V:get(member.id)
   local x,y,z=l.G.vec(h.o+20)
   local a=d.shop.at
   if (x-a[1])^2+(z-a[3])^2<12 and math.abs(y-a[2])<2.5 then
    local rec=tasks:record(d.shop.shop)
    if rec and wml.read_u8(rec+201)&20==16 then tasks:doors(ctx,rec,d) end
    break
   end
  end
 end
end
return E
