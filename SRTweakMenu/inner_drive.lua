local D={chance={Lin=.75,Gat=.8,Dex=.35,Troy=.25,Aisha=.3,Julius=.2}}
-- How fast still counts as clean for the careful ones, and what a powerslide costs with them.
local limit={Julius=20,Troy=18,Dex=22,Aisha=20}
local slideCost={Julius=3,Troy=3,Aisha=2}
-- Whether the car goes sideways on purpose. along and side: its speed along its nose and across it, metres a second.
-- brake: the handbrake is pulled or was a moment ago. That is how the game slides, so a small angle is enough.
function D.sliding(along,side,brake)
 along=math.abs(along)
 if along*along+side*side<36 then return false end
 if brake then return side>=2 and side>=along*.15 end
 return along>=6 and side>=4.5 and side>=along*.38
end
local function reward(r,label,n)
 r.chain=r.window>0 and r.chain+1 or 1
 r.window=4
 r.total=(r.chain>1 and r.total or 0)+n
 r.bonus=label.."  +"..r.total..(r.chain>1 and "  x"..r.chain or "")
 r.flashAge=r.flash>0 and r.flashAge or 0
 r.flash=2
 return n
end
-- A close pass requires two observations of the same vehicle on the same side.
-- Sample one eighth of the table per frame. Never retain object pointers.
function D.pass(t,h,along,side,height)
 local old=t.ahead[h]
 if math.abs(height)>1.6 or math.abs(side)<2.25 or math.abs(side)>3.8 then t.ahead[h]=nil;return end
 if along>2 and along<18 then t.ahead[h]={t.time,side,along}
 elseif along< -2 then
  t.ahead[h]=nil
  if old and t.time>old[1] and t.time-old[1]<1.2 and along> -15 and old[3]-along<85*(t.time-old[1])+2 and math.abs(side-old[2])<1 and t.time>=t.nextAt then
   t.count,t.nextAt=t.count+1,t.time+1.25
  end
 end
end
function D.observe(t,G,car,h,w,dt)
 if not G.OBJECTS or not G.vehicle_alive or not h or not car or not w.control or (w.speed or 0)<18 or w.bump or dt<=0 or dt>.3 then return nil end
 if not t or t.h~=h then t={ahead={},h=h,time=0,nextAt=0,count=0,index=0} end
 if w.impact and w.impact~=t.impact then t.ahead={};t.impact=w.impact;t.nextAt=t.time+.75 end
 local x,y,z=G.vec(car+20)
 local fx,fz=wml.read_f32(car+56),wml.read_f32(car+64)
 if not (math.abs(fx*fx+fz*fz-1)<.15) then return nil end
 if t.x and (x-t.x)^2+(z-t.z)^2>(dt*85+3)^2 then return nil end
 t.x,t.z,t.time=x,z,t.time+dt
 if t.index==0 then for k,v in pairs(t.ahead) do if t.time-v[1]>1.2 then t.ahead[k]=nil end end end
 for i=t.index,t.index+511 do
  local o=wml.read_u32(G.OBJECTS+12+i*16)
  if o~=0 and o~=car and G.pointer_ok(o) and wml.read_u32(o+72)==5 then
   local id=wml.read_u32(o+68)
   if (id & 65535)==i and G.vehicle_alive(o,id) then
    local u,v,b=G.vec(o+20)
    D.pass(t,id,(u-x)*fx+(b-z)*fz,(u-x)*fz-(b-z)*fx,v-y)
   end
  end
 end
 t.index=(t.index+512)%4096
 w.near=t.count
 return t
end
function D.tick(r,w,dt,name,random,v,trained)
 r.flashAge=(r.flashAge or 0)+dt
 r.flash=math.max(0,(r.flash or 0)-dt)
 r.window=math.max(0,(r.window or 0)-dt)
 local near=w.near and r.near and w.near>r.near
 r.near=w.near or r.near
 local hit=w.impact and w.impact~=r.lastHit
 r.lastHit=w.impact or r.lastHit
 if hit or w.bump or w.apart or not w.control then r.window=0
 elseif near and v>=18 and (name=="Lin" or name=="Gat") then return reward(r,"Near miss",2) end
 r.cool=math.max(0,(r.cool or 0)-dt)
 -- A corner is short. What was slid stays for a moment, so two short ones count like one long one.
 if not w.control or hit or w.bump or r.cool>0 then r.sideways=0
 else r.sideways=math.max(0,(r.sideways or 0)+(w.slide and dt or -dt*.25)) end
 if r.sideways>=.4 then
  r.cool,r.sideways=2.5,0
  if slideCost[name] then
   r.streak,r.window,r.flashAge=0,0,0
   r.bonus,r.flash="Powerslide  -"..slideCost[name],1.65
   return -slideCost[name]
  end
  if random and random()<(D.chance[name] or .2) then
   return reward(r,"Powerslide",3)
  end
 end
 local cap=limit[name];if trained then cap=nil end
 if hit or w.bump or not w.control or w.apart or v<(cap and 10 or 18) or cap and (v>cap or w.cops or w.gang) then r.streak=0;return 0 end
 r.streak=(r.streak or 0)+dt
 if r.streak<5-1e-7 then return 0 end
 r.streak=r.streak-5
 if not random or random()>=(D.chance[name] or .2) then return 0 end
 return reward(r,cap and "Clean driving" or "Clean speed",2)
end
return D
