-- Somebody of ours at the wheel. The calls are the ones the stock mission scripts end in: vehicle_enter (walk up, open the
-- door, sit down), vehicle_pathfind_to (along the streets to one or more points) and vehicle_speed_override.
local W={}
W.__index=W
local ENTER,DRIVE,IDLE=0x820F2420,0x82591A10,0x825A5790
W.engine,W.mph=65536-15160,.4464286      -- where a car keeps its driving, and metres a second for each mile an hour
local r32=function(a) return wml.read_u32(a) end
function W.new(G,guard) return setmetatable({G=G,guard=guard},W) end
-- seat 0 is the driver's. True when the order was taken.
function W:enter(ctx,o,car,seat)
 local G=self.G
 return self.guard:run("board",function() return G.call(ctx,ENTER,{o,r32(car+68),1,seat or 0,1})&255==1 end)==true
end
function W:inside(o,car) return r32(o+self.G.P.VEHICLE)==r32(car+68) end
-- points: {x,y,z} each, at most eight. stop: stands still at the last one. The way starts where the car is.
function W:go(ctx,car,points,stop)
 local G=self.G
 local list={G.vec(car+20)}
 for i=1,math.min(8,#points) do for k=1,3 do list[#list+1]=points[i][k] end end
 return self.guard:run("drive",function()
  return G.call(ctx,DRIVE,{car,G.floats(ctx,list,0),#list//3,stop and 1 or 0,0,0})&255==1
 end)==true
end
-- No faster than this, in miles an hour.
function W:limit(car,mph)
 local e=car+W.engine
 wml.write_u8(e+85,wml.read_u8(e+85)|16)
 wml.write_f32(e+144,math.min(44.704,mph*W.mph))
end
function W:free(car) local e=car+W.engine;wml.write_u8(e+85,wml.read_u8(e+85)&~16) end
function W:idle(ctx,car)
 if r32(car+W.engine)==1 then return end
 self.guard:run("drive",function() self.G.call(ctx,IDLE,{car+W.engine}) return true end)
end
return W
