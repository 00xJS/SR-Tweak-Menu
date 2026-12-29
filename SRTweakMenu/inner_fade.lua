-- The game's own black screen, timed from here. No script thread: thread_new works only from a script
-- that is itself a thread. Asked for from the state G.script uses, it closed the game (2026-12-23).
-- Whoever starts it can forget about it: the picture always comes back.
local F={}
F.__index=F
local AMOUNT=0x8370D1A4 -- 0 clear, 1 black
function F.new(G,guard) return setmetatable({G=G,guard=guard},F) end
-- o: out and back in seconds, hold = seconds of full black, code = a script line to run in the dark,
-- run = the same as a function, with that moment's context.
function F:start(ctx,o)
 if self.on or wml.read_f32(AMOUNT)~=0 then return false end
 local out=o.out or .5
 if self.guard:run("fade",function()
  return self.G.script(ctx,string.format("fade_out_do(%s, 0, 0, 0)",out),true)~=false
 end)~=true then return false end
 self.on={time=0,out=out,back=o.back or .5,hold=o.hold or .5,code=o.code,run=o.run}
 return true
end
function F:tick(ctx,dt)
 local f=self.on
 if not f then return end
 f.time=f.time+dt
 if not f.black and wml.read_f32(AMOUNT)>=1 then
  f.black=f.time
  if f.run then self.guard:run("dark",function() f.run(ctx);return true end) end
  if f.code then self.guard:run("fade",function() return self.G.script(ctx,f.code,true) end) end
 end
 if f.black and f.time-f.black>=f.hold or f.time>f.out+f.hold+1.5 then self:finish(ctx) end
end
-- Straight back to the picture. Not through the guard: this has to run even if that is off by now.
function F:finish(ctx)
 local f=self.on
 if not f then return end
 self.on=nil
 pcall(self.G.script,ctx,string.format("fade_in(%s)",f.back),true)
end
return F
