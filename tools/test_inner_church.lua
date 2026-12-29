package.path="SRTweakMenu/?.lua;"..package.path
local C,P,H=require("inner_circle"),require("inner_progress"),require("inner_church")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",vk02="unstarted",churchSafe=true,absent={}}
for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
local function fresh()
 local s=C.new("s","save",{storySeed=12345})
 s:sync(w)
 return s
end
local s=fresh()
local counts,sizes,talks={},{},0
local Rooms=require("inner_rooms")
-- Two to four people a visit, never the same one twice, and the same visit gives the same people.
for i=0,999 do
 local a,b=H.roster(s,w,i*90),H.roster(s,w,i*90+89)
 assert(#a>=2 and #a<=4 and #a==#b,#a)
 sizes[#a]=(sizes[#a] or 0)+1
 local seen={}
 for j,v in ipairs(a) do
  assert(v.name==b[j].name and v.at==b[j].at and not seen[v.name])
  seen[v.name]=v
  counts[v.name]=(counts[v.name] or 0)+1
  assert(v.at and Rooms.stations[v.at] or v.spot and #v.spot==3)
  assert(type(v.place)=="string")
  if v.at and v.name=="Lin" and not v.scene then assert(not Rooms.stations[v.at].out,"Lin is inside") end
 end
 for _,v in ipairs(a) do
  if v.scene then
   talks=talks+1
   local c=Rooms.scenes[v.scene]
   assert(seen[v.with] and seen[v.with].scene==v.scene and c[v.side]==v.name)
   if c.night then local hour=i*90//60%24;assert(hour>=22 or hour<5,hour) end
  end
 end
end
assert(sizes[2] and sizes[3] and sizes[4],"groups of two, three and four")
assert(talks>1000 and talks<1700,"most visits start with two of them talking: "..talks)
-- Lin comes at dawn or at dusk. By day hardly ever, and at night now and then.
do
 local n,all={day=0,edge=0,night=0},{day=0,edge=0,night=0}
 for i=0,3999 do
  local hour=i*90//60%24
  local part=(hour>=5 and hour<8 or hour>=18 and hour<21) and "edge" or hour>=8 and hour<18 and "day" or "night"
  all[part]=all[part]+1
  for _,v in ipairs(H.roster(s,w,i*90)) do if v.name=="Lin" then n[part]=n[part]+1 end end
 end
 local edge,day,night=n.edge/all.edge,n.day/all.day,n.night/all.night
 assert(edge>.5 and day<.12 and day>0 and night<edge*.6,string.format("%.2f %.2f %.2f",edge,day,night))
end
-- Whoever was here last time comes back less often.
do
 local with,without=0,0
 for i=0,999 do
  for _,v in ipairs(H.roster(s,w,i*90)) do if v.name=="Julius" then without=without+1 end end
  for _,v in ipairs(H.roster(s,w,i*90,{Julius=true})) do if v.name=="Julius" then with=with+1 end end
 end
 assert(with<without*.75,with.." of "..without)
 local more=0
 for i=0,999 do for _,v in ipairs(H.roster(s,w,i*90,nil,{waiting={Aisha=true}})) do if v.name=="Aisha" then more=more+1 end end end
 assert(more>counts.Aisha,"somebody with a favor to ask turns up more")
 for i=0,99 do assert(#H.roster(s,w,i*90,nil,{most=1})==1) end
end
for _,n in ipairs(P.names) do
 assert(counts[n] and counts[n]>0)
end
assert(counts.Lin<counts.Julius)
for _,state in ipairs({"unknown","active"}) do
 w.vk02=state
 for i=1,200 do
  for _,v in ipairs(H.roster(s,w,i*90)) do assert(v.name~="Aisha") end
 end
end
w.vk02="complete"
do local n=0;for i=1,200 do for _,v in ipairs(H.roster(s,w,i*90)) do if v.name=="Aisha" then n=n+1 end end end;assert(n>20,n) end
w.wr06="active";w.troy="remote";w.absent.Gat=false;w.aishaPrivate=false
for i=1,100 do for _,v in ipairs(H.roster(s,w,i*90)) do assert(v.name=="Dex" or v.name=="Julius") end end
w.paused=true
assert(#H.roster(s,w,90)==0)
w.paused=false
local valid=true
local p=H.page(s,w,function() return valid end)
for i=1,100 do if p.rows[1].open then break end;p.rows[#p.rows].run() end
local sub=p.rows[1].open()
assert(#sub.rows>=3 and #sub.rows<=6)
assert(sub.rows[1].run())
valid=false
assert(sub.rows[1].run()=="Expired choice" and s.phase=="idle")
print("IC 1000 church windows, and expired visits passed")
