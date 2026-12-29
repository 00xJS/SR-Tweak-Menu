-- Whoever asked the player to come to the church is there when the player arrives, however that was: by car, on foot or
-- by a teleport (2.6.183). Three things ask: Gat behind the church (inner_late.lua), Lin's car jobs (inner_theft.lua),
-- and a text about the next mission (inner_briefs.lua, inner_reminders.lua). The last one is kept here.
-- s.data.summon: name, id (the mission or stronghold), at (the clock), met (they have said hello about it).
local M={lives=2400}
local function clock(s) return s.data.clock or 0 end
-- Does this text ask the player to come over?
function M.invites(text)
 text=text and text:lower() or ""
 return (text:find("come by",1,true) or text:find("come see me",1,true) or text:find("come find me",1,true) or text:find("at the church",1,true) or text:find("get over here",1,true))~=nil
end
function M.sent(s,name,id,text) if M.invites(text) then s.data.summon={name=name,id=id,at=clock(s)} end end
-- The text about a mission that still stands: who, and which one.
function M.asked(s,w)
 local a=s.data.summon
 if not a or not w then return end
 if clock(s)-a.at>M.lives or w.finished and w.finished[a.id] then s.data.summon=nil;return end
 local f=w.open and w.open[a.id]
 if not f or not f.actionable or not require("inner_progress").present(s,w,a.name) then return end
 return a.name,a.id
end
-- Said yes, or no, or it is under way.
function M.answered(s,id) if s.data.summon and s.data.summon.id==id then s.data.summon=nil end end
-- Face to face for the first time since the text: that is what it is about. Returns true once.
function M.greet(s,w,name)
 local who,id=M.asked(s,w)
 if who~=name or s.data.summon.met then return end
 s.data.summon.met=true
 s.briefAsk={name=name,id=id}
 return true
end
-- Who has to be at the church now.
function M.of(s,w)
 return require("inner_late").host(s,w) or require("inner_theft").host(s) or (M.asked(s,w))
end
return M
