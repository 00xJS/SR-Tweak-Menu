-- The notification for texts that wait: it pops up at the lower right of the screen, blinking, stands still for a
-- moment and goes. In the frame of the game's own pop-ups. It never moves the HUD: it stands above it.
local Motion=require("inner_motion")
-- w: the narrowest and the widest it gets. blink: how long all of it blinks, from the moment it pops up.
-- stay: all the time it has, so what is left after that is a moment to read it.
local M={w={130,240},h=44,right=1236,bottom=676,blink=2,stay=5}
local A={}
A.__index=A
local GOLD={255,196,64}
function M.new() return setmetatable({x=0,v=0},A) end
-- count: how many wait. From whom is on the phone.
function M.words(count) return count==1 and "NEW MESSAGE" or count.." UNREAD MESSAGES" end
function A:show(count)
 if count<1 then return end
 self.title=M.words(count)
 self.left,self.age=M.stay,0
end
function A:hide() self.left=nil end
function A:clear() self.left,self.title,self.y,self.vy=nil,nil,nil,nil;self.x,self.v=0,0 end
function A:up() return self.title~=nil end
-- place(w,h,right,bottom): the top edge it should have now. measure(font,text): width at the font's size.
-- framed: the game's pop-up frame is loaded. Returns the pieces to draw while there is something to see.
function A:frame(dt,place,measure,framed)
 if not self.title then return end
 if self.left then
  self.left,self.age=self.left-dt,self.age+dt
  if self.left<=0 then self.left=nil end
 end
 if Motion.steady() then self.x,self.v=self.left and 1 or 0,0
 elseif self.left then self.x,self.v=Motion.spring(self.x,self.v,1,dt,24,.6)
 else self.x,self.v=Motion.spring(self.x,self.v,-.5,dt,12,1) end
 if not self.left and self.x<=0 then self:clear();return end
 -- When the HUD changes under it, it glides to its new place.
 self:measure(measure)
 local want=place(self.w,self.h,M.right,M.bottom)
 if not self.y or Motion.steady() then self.y,self.vy=want,0
 else self.y,self.vy=Motion.spring(self.y,self.vy,want,dt,14,1) end
 return self:draw(measure,framed)
end
local TITLE,PAD=.58,22
-- As wide as its words need.
function A:measure(measure)
 self.w=math.max(M.w[1],math.min(M.w[2],2*math.ceil(measure("giant",self.title)*TITLE/2+PAD)))
 self.h=M.h
end
-- Like a car's blinker: on, off, on, twice a second. Each change is quick but not hard.
local function blinker(age)
 local p=age%.5
 local k=p<.25 and 1-(p-.18)/.07 or (p-.43)/.07
 k=math.max(0,math.min(1,k))
 return .06+.94*k*k*(3-2*k)
end
-- To the nearest even unit: a whole pixel at 720p, 1080p and 1440p, so the pieces of the frame stay closed.
local function even(v) return 2*math.floor(v/2+.5) end
function A:draw(measure,framed)
 -- Only the frame opens and closes. The words keep their size and place: resized letters shift against each other.
 local W,H,top=self.w,self.h,even(self.y)
 local shut=1-math.max(0,self.x)
 local dx,dy=even(14*shut),even(8*shut)
 local w,h=W-2*dx,H-2*dy
 local x,y=M.right-W+dx,top+dy
 local ops={}
 local function art(name,a,b,c,d,colour,flip)
  local op={image=name,x=x+a,y=y+b,w=c,h=d,colour=colour or {128,128,128,255},flip_v=flip}
  ops[#ops+1]=op
  return op
 end
 if framed then
  local k=math.min(22,2*math.floor(h/4))
  local solid={128,128,128,235}
  for _,p in ipairs({{"tl",0,0,k,k},{"t",k,0,w-2*k,k},{"tr",w-k,0,k,k},{"l",0,k,k,h-2*k},{"c",k,k,w-2*k,h-2*k},{"r",w-k,k,k,h-2*k},
   {"bl",0,h-k,k,k},{"b",k,h-k,w-2*k,k},{"br",w-k,h-k,k,k}}) do
   if p[4]>0 and p[5]>0 then art("ui_dialog_box_"..p[1],p[2],p[3],p[4],p[5],solid) end
  end
 else
  art("ui_menu_box_base_c",0,0,w,h,{128,128,128,215})
  art("ui_menu_box_edge",0,0,w,3)
  art("ui_menu_box_edge",0,h-3,w,3,nil,true)
 end
 ops[1].box=true
 local wide=measure("giant",self.title)
 local size=math.min(TITLE,(W-2*PAD+2)/math.max(1,wide))
 ops[#ops+1]={text=self.title,font="giant",size=size,x=even(M.right-W/2-wide*size/2),y=top+H/2-12,colour={GOLD[1],GOLD[2],GOLD[3],255}}
 -- The box and its words blink together.
 local glow=math.max(0,math.min(1,self.x*2))
 if self.left and self.age<M.blink and not Motion.steady() then glow=glow*blinker(self.age) end
 for _,op in ipairs(ops) do
  local c=op.colour
  op.colour={c[1],c[2],c[3],math.floor(c[4]*glow+.5)}
 end
 return ops
end
return M
