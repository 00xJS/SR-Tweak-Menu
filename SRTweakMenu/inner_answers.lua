-- What the passenger asks, answered at the wheel. The input hook only records edges; the choices are
-- built again on the update thread before one of them is taken.
local Choice=require("inner_choice")
local A={box=Choice.new(true)}
function A.pad(buttons,blocked)
 if blocked then A.active=nil end
 return A.box:pad(buttons,blocked)
end
function A.reset() A.active=nil;A.box:hide() end
function A.frame(s,w,ui,measure,key,dt,look,ctx)
 local old=A.active
 A.active=nil
 local R=require("inner_rides")
 local q,left
 if s and s.phase=="driving" and s.rider and not s.out and not s.job and not w.apart and not w.paused and w.control then q,left=R.window(s) end
 -- Three of them out together (inner_outing.lua) ask things, too, in the car and out of it.
 local who,rows=s and s.rider,nil
 if not q and s and s.phase=="idle" and not w.paused and w.control then q,rows,left=require("inner_outing").window(s)
  if not q then q,rows,left=require("inner_late").window(s) end
  if not q and w.free and not w.forced and not w.down then q,rows=require("inner_shore").window(s) end
  who=q and q.who
 end
 if not q or not rows and not R.allowed(s,w,s.rider) then if old then A.box:leave() else A.box:hide() end;return end
 A.box.car=not (q.stone or q.canal)
 if not rows then
  rows={}
  for i,c in ipairs(R.choices(s,w)) do rows[i]={label=c[1],run=c[2]} end
  -- The last one calls the ride off, and that is not an answer.
  rows[#rows]=nil
 end
 if #rows<2 then A.box:hide();return end
 if old~=q then A.box:reset()
 else
  local what,i=A.box:step(#rows,key)
  if ui.sound and what then ui.sound(ctx,what=="move" and "scroll" or "select") end
  if what=="back" and q.canal then rows[2].run();A.box:leave();return end
  if what=="back" and q.stone then
   s.lateAsk=nil
   if s.lateStone then s.lateStone.shut=true end
   A.box:leave();return
  end
  if what=="pick" then A.box:leave(true);rows[i].run();return end
 end
 A.active=q
 local ops=A.box:ops(who,rows,left,dt,look,measure)
 local talk=ui.talk or {}
 for _,op in ipairs(ops) do talk[#talk+1]=op end
 talk.top=ops.box and ops.box.y
 ui.talk=talk
 return true
end
return A
