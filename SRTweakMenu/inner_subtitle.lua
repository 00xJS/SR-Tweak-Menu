-- What somebody says out loud comes in quickly and goes softly instead of being gone from one frame to the next.
-- Whoever draws it asks once a frame and gets back who says what, and how solid it is (0 to 1).
local M={rise=.12,fall=.5}
M.__index=M
function M.new() return setmetatable({},M) end
function M:tick(who,text,dt)
 -- Without a clock there is nothing to fade by.
 if not dt then self.who,self.text,self.alpha=text and who,text,text and 1;return self.who,self.text,self.alpha end
 dt=math.max(0,math.min(.25,dt))
 if text then
  -- The next line does not wait until the old one is gone. The same one again just comes back.
  if text~=self.text or who~=self.who then self.who,self.text,self.alpha=who,text,0 end
  self.alpha=math.min(1,(self.alpha or 0)+dt/M.rise)
 elseif self.text then
  self.alpha=self.alpha-dt/M.fall
  if self.alpha<=0 then self:clear() end
 end
 return self.who,self.text,self.alpha
end
function M:clear() self.who,self.text,self.alpha=nil,nil,nil end
return M
