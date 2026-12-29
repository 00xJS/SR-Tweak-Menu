local L=require("inner_lin")
local say=require("inner_playa").say
local M={}
function M.rows(s,w,command,rows)
 local token=s.token
 local function act(event) return L.act(s,w,token,event) end
 local function step(dt) return L.step(s,w,token,dt) end
 local r=s.rim
 rows[1].label=string.format("Lin | %ds | %d%%",math.ceil(L.seconds-r.time),math.floor(r.score))
 if s.phase=="rim_offer" then
  if not r.asked then command(say("rim_ask",s:level()),function() act("ask") end) end
  command(say("rim_accept",s:level()),function() act("accept") end)
  command("Later",function() act("later") end)
 elseif s.phase=="rim_find" then
  for _,car in ipairs({"Compact","Sports Car"}) do
   command("Simulate Bringing "..car,function()
    w.vehicle,w.sports,w.nitrous=car,car=="Sports Car",car=="Sports Car"
    w.atShop,w.paintable,w.rims=true,true,true
    w.atDome,w.seated=false,nil
    w.paintDone,w.rimsDone,w.nitrousDone=false,false,false
    act("arrive")
   end)
  end
 elseif s.phase=="rim_shop" then
  for _,color in ipairs({"Purple","Black","Silver"}) do
   command(color.." Paint (Demo)",function() w.paintDone=color end)
  end
  for _,style in ipairs({"Chrome","Black"}) do
   command(style.." Rims (Demo)",function() w.rimsDone=style end)
  end
  if r.nitrous then command("Nitrous (Demo)",function() w.nitrousDone=true end) end
  if w.paintDone and w.rimsDone and (not r.nitrous or w.nitrousDone) then
   command("Confirm Changes",function() w.cost=0;act("checkout") end)
  end
 elseif s.phase=="rim_pickup" then
  command("Simulate Ultor Dome Pickup",function()
   w.atShop,w.atDome,w.driver,w.seated=false,true,true,s.owned
   step(0)
  end)
 elseif s.phase=="rim_drive" then
  for _,speed in ipairs({18,11,3,0}) do
   command(string.format("30s at %d mph",math.floor(speed*2.237)),function()
    w.speed,w.atDome=speed,false
    for i=1,30 do step(1) end
   end)
  end
  for _,event in ipairs({"hospital","arrest"}) do
   command("Simulate "..event,function() s:signal(token,event);s:step(w,0,token) end)
  end
 elseif s.phase=="rim_drop" then
  command("Park by the Ultor Dome",function() w.speed,w.atDome=0,true;step(0) end)
 end
end
return M
