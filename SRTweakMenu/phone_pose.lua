-- Prefer the one-shot answer with its phone prop. Older frameworks have only a stationary fallback.
local M={pose="cell stand"}
M.__index=M
function M.new(F,guard) return setmetatable({F=F,guard=guard},M) end
-- on: somebody is being called, or is on the line. foot: on foot and at the controls.
function M:tick(ctx,p,on,foot)
 local F=self.F
 if not on then
  local mine=self.mine
  self.asked,self.mine=nil,nil
  -- Only our own pose is ended. A new one of the player's stays.
  if mine and F.posing==mine and p~=0 then self.guard:run("callpose",F.stop_pose,ctx,p) end
  return
 end
 if self.asked or not foot or p==0 or not F.emote then return end
 self.asked=true
 -- Whatever the player picked from the Emotes menu goes on.
 if F.posing or F.looping or F.repeating then return end
 if F.answer_handset then self.guard:run("callpose",F.answer_handset,ctx,p);return end
 self.guard:run("callpose",F.emote,ctx,p,"pose",M.pose,"")
 self.mine=F.posing or nil
end
return M
