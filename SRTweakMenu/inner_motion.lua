-- A spring. Something that moves with one can be turned round half way without a jump.
local M={}
-- x, v: where it is and how fast it goes. to: where it is pulled. w: how hard. z: 1 comes to rest without
-- passing it, less than 1 goes a little past and settles. Returns the new x and v.
function M.spring(x,v,to,dt,w,z)
 if not (type(dt)=="number" and dt>0) then return x,v end
 dt=math.min(dt,.05)   -- After a slow frame it goes on from where it was, it does not leap.
 local n=math.ceil(dt*240)
 local h=dt/n
 for _=1,n do
  v=v+(w*w*(to-x)-2*z*w*v)*h
  x=x+v*h
 end
 return x,v
end
-- True when the player has switched the HUD's movement off.
function M.steady()
 local C=package.loaded.hud_settings
 return C~=nil and C.values.motion==false
end
return M
