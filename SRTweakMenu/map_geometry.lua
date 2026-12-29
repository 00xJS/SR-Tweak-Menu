local C=require('hud_settings')
local Q={}
function Q.clamp(v,a,b) return math.max(a,math.min(b,v)) end
function Q.map()
 local c=C.values;local k=(((C.preview or c.design)==5 and c.g6_gps or c.map_scale) or 100)/100
 local w,h=260*k,158*k
 return {x=Q.clamp(c.map_x or 44,24,650-w),y=Q.clamp(c.map_y or 486,330,704-h-52*k),w=w,h=h,k=k}
end
-- Indoors and on multiplayer maps the game draws 4 HUD units to the metre, for its own
-- circle 144 across. How much closer this map goes: as much wider as it is than that
-- circle, or until the plan's long side spans it, whichever is more; never further out than
-- the game's own, never more than 2.5 times, then the Interior map zoom slider.
function Q.indoor_zoom(map_w,plan_w,plan_h,gain)
 local long=math.max(math.abs(plan_w or 0),math.abs(plan_h or 0))
 local fit=long>0 and map_w/(long*4) or 0
 return Q.clamp(math.max(map_w/144,fit),1,2.5)*(gain or 1)
end
function Q.cash()
 local c=C.values
 return c.map_cash_x or 1236,c.map_cash_y or 26,(c.map_cash_scale or 100)/100
end
function Q.status()
 local c=C.values
 return 38+Q.clamp(c.g6_bars_dx or 0,-100,100)*.20,608+Q.clamp(c.g6_bars_dy or 0,-12,20)
end
function Q.homie(index,count)
 local c=C.values;local m=Q.map();local mode=c.map_homies or 1
 local gain=(c.map_homies_scale or 100)/100;local ox,oy=c.map_homies_x or 0,c.map_homies_y or 0
 local col,row=index%3,math.floor(index/3);local lines=math.ceil(count/3)
 local step=42*gain;local z=.58*gain
 if (C.preview or c.design)==5 and c.g6_view==2 then
  local x,y=Q.status()
  local width=Q.status_width or 236*(c.g6_bar_size or 100)/100
  step=math.min(step,math.max(width,300)/math.max(1,count))
  z=math.min(z,step/70)
  local start=Q.clamp(x+width/2-(count-1)*step/2+ox,12+32*z,650-(count-1)*step-32*z)
  return start+index*step,y+(Q.status_half or 26)+14+32*z,z
 end
 if mode==3 and (C.preview or c.design)==5 then
  local cx=m.x+(m.w+10*m.k)/2+ox
  local cy=math.min(698,m.y+m.h+20*m.k+23+oy)
  step=math.min(step,(m.w+30*m.k)/math.max(count,1))
  z=math.min(z,step/70,(cy-m.y-m.h-20*m.k-2)/32,(716-cy)/32)
  if z>.2 then return cx+(index-(count-1)/2)*step,cy,z end
  mode=2; z=.58*gain
 end
 if mode==3 then
  step=math.min(40*gain,m.w/math.max(1,count));z=math.min(.58*gain,step/64*.86)
  local span=(count-1)*step;local x=Q.clamp(m.x+m.w/2-span/2+ox,24+32*z,650-span-32*z)
  local y=Q.clamp(m.y+m.h+33*m.k+oy,m.y+m.h+20*m.k+32*z,700-32*z)
  return x+index*step,y,z
 elseif mode==2 then
  local x=Q.clamp(m.x+m.w+(c.map_respect_gap or 24)*m.k+34+ox,m.x+m.w+48,800-step*2-32*z)
  local y=Q.clamp(m.y+22+oy,40+32*z,700-(lines-1)*step-32*z)
  return x+col*step,y+row*step,z
 end
 local x=Q.clamp(1212+ox,900+2*step,1240-32*z)
 local y=Q.clamp(660-(lines-1)*step+oy,380+32*z,700-(lines-1)*step-32*z)
 return x-col*step,y+row*step,z
end
return Q
