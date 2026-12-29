-- When an objective is on the screen: it comes as it changes, stays long enough to be read and goes, the way the
-- story missions and the activities tell theirs. The next one brings it back. inner_screen.lua draws it.
-- (2.6.183: it used to stay until there was something else to do, for minutes.)
-- back: the same words again this soon are not told twice (in and out of a car).
local M={stay=7,back=20,rise=.2,fall=.7}
M.__index=M
function M.new() return setmetatable({clock=0,told={}},M) end
-- text: what there is to do now, nil when nothing is on. key: the word that matters. taken: the game
-- is showing one of its own in that place. once: told a single time an outing. Returns {text,key,alpha} while there is something to draw.
function M:tick(text,key,dt,taken,once)
 if not text then self.card,self.want,self.told=nil,nil,{};return end
 self.clock=self.clock+dt
 if text~=self.want then
  self.want=text
  local at=self.told[text]
  self.card=not (at and (once or self.clock-at<M.back)) and {text=text,key=key,time=0} or nil
 end
 self.told[text]=self.clock
 local c=self.card
 if not c or taken then return end
 c.time=c.time+dt
 if c.time>=M.stay then self.card=nil;return end
 c.alpha=math.min(1,c.time/M.rise,(M.stay-c.time)/M.fall)
 return c
end
return M
