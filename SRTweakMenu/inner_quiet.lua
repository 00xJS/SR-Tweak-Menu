-- What steps aside on the screen while the player talks to somebody of the Inner Circle.
-- Face to face on foot: everything but the talk. A phone call on foot: everything but the map (and the
-- phone). In a car, in a mission or on an outing (a ride, a favor): nothing, that HUD is needed.
-- gameui.lua keeps the answer (UI.hush), tribal_hud.lua leaves the HUD out of the frame.
local Q={}
Q.__index=Q
function Q.new() return setmetatable({},Q) end
-- t: mission, outing, car, call; page (the talk box is up); line (the last answer is still up);
-- at (where the player is) and health.
function Q:want(t)
 if t.mission or t.outing or t.car then self.at=nil;return end
 if t.page then self.at,self.health=t.at,t.health;return "all" end
 -- They are still finishing what they say. Walking off or getting hurt does not wait for that.
 if t.line and self.at then
  local dx,dz=t.at[1]-self.at[1],t.at[3]-self.at[3]
  if dx*dx+dz*dz<16 and t.health>=self.health then return "all" end
 end
 self.at=nil
 if t.call then return "map" end
end
return Q
