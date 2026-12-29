-- Calls into the game's own code that have not been proven in play. A Lua error can be caught.
-- A bad engine call can close the game, and nothing here would hear about it. So the first time
-- each one runs in a session its name is written down first and crossed out afterwards. When the
-- next start finds a name still written there, that one stays off for this build, and whoever
-- asked for it does without: people stand where they are and still talk.
-- The rare ones (M.every) are written down every time. The last steps are kept in the same file,
-- because a session that ends badly takes its own log's last lines with it.
local M={file="inner_guard.txt",keep=20}
M.every={walk=true,put=true,borrow=true,arm=true,disarm=true,car=true,mark=true,route=true,exit=true,fade=true,beacon=true,seat=true,board=true,drive=true,chase=true,van=true,target=true,untarget=true,kill=true,door=true,alarm=true,dialed=true,callbook=true,cheat=true,playlist=true,pausemenu=true,pin=true,strip=true,stroll=true}
-- What each one is to somebody playing.
M.words={kill="somebody was going down for good",door="a store door was opening",alarm="an alarm was going off",board="somebody was getting into a car",drive="somebody was driving off",pilot="the car was keeping to its road",town="the neighborhood was being looked up",radio="the car radio was being read",icon="a pickup icon was being found",unmark="a pickup icon was being removed",
 seated="a passenger was being checked",price="a price was being checked",checkout="a price was being applied",
 route="the route was being drawn",exit="somebody was leaving the car",fade="the screen was fading",dark="the screen was black",walls="the walls for tagging were being marked",
 beacon="a passenger was being marked",walk="somebody was walking",put="somebody was being moved to their place",borrow="somebody was making a move",
 action="somebody was making a move",track="somebody was making a move",pose="somebody was changing their pose",
 turn="somebody was turning around",halt="somebody was stopping",arm="somebody was picking up a gun",
 disarm="somebody was putting a gun away",probe="the room was being measured",car="a car was being parked",mark="a marker was being set",
 callsound="a phone call was ringing",callbook="a number was going into the Phone Book",cheat="a cheat was being switched on",dialed="help was being sent",
 music="the music was being switched",playlist="a playlist was being picked or made",pausemenu="the pause menu was opening for the phone",
 pin="a car was going on the map",strip="somebody was leaving a gun at home",stroll="somebody was walking off",
 gunspot="your weapon was being looked up for the Bullet Time copies",gunecho="your weapon was being drawn in the Bullet Time copies",
 target="a target was being marked",untarget="a target marker was being removed",
 hood="a neighborhood was being looked up",attack="somebody was picking a target",seat="somebody was being put in a car",
 respects="you were paying your respects",callpose="you were picking up the phone",
 chase="a van was starting to follow",van="a van was being placed",stranger="somebody was being placed on a corner"}
function M.tell(key) return "The game closed while "..(M.words[key] or "something new was running")..". That stays off until the next update." end
M.__index=M
local function read(path)
 local f=path and io.open(path,"rb")
 if not f then return end
 local text=f:read("a")
 f:close()
 return text
end
-- build: the mod's version. A new build starts with a clean sheet.
function M.new(path,build,log)
 local self=setmetatable({path=path,build=tostring(build or "?"),log=log or function() end,off={},used={},count={},order={},steps={}},M)
 local text=read(path)
 if text and text:match("^build ([^\r\n]+)")==self.build then
  for key in text:gmatch("\noff (%w+)") do self.off[key]="closed the game before" end
  local last=text:match("\ntrying (%w+)")
  local steps={}
  for line in text:gmatch("\nstep ([^\r\n]+)") do steps[#steps+1]=line end
  if last then
   self.off[last]="closed the game"
   self.notice=M.tell(last)
   self.log("[IC guard] the game closed during '"..last.."' last time: it stays off in this build")
   self:write()
  end
  if #steps>0 then self.log("[IC guard] the last steps of the session before: "..table.concat(steps," | ")) end
 end
 return self
end
function M:write(trying)
 if not self.path or self.broken then return end
 local out={}
 for key,why in pairs(self.off) do if why~="error" then out[#out+1]="off "..key end end
 table.sort(out)
 table.insert(out,1,"build "..self.build)
 for _,line in ipairs(self.steps) do out[#out+1]="step "..line end
 if trying then out[#out+1]="trying "..trying end
 local f=io.open(self.path,"wb")
 local ok=f and f:write(table.concat(out,"\n").."\n")
 if f then ok=f:close() and ok end
 if not ok then self.broken=true;self.log("[IC guard] "..M.file.." cannot be written") end
end
-- What somebody is about to do, in plain words. Written with the next call that is written down.
function M:step(text)
 self.steps[#self.steps+1]=(tostring(text):gsub("[\r\n]"," "))
 if #self.steps>M.keep then table.remove(self.steps,1) end
end
function M:allowed(key) return self.off[key]==nil end
-- fn(...) under the name key. Returns what fn returns, or nothing while that name is off.
function M:run(key,fn,...)
 if self.off[key] then return end
 local first=not self.used[key]
 if first then self.used[key]=true;self.order[#self.order+1]=key end
 local marked=first or M.every[key]
 if marked then self:write(key) end
 local r=table.pack(pcall(fn,...))
 if marked then self:write() end
 self.count[key]=(self.count[key] or 0)+1
 if not r[1] then
  self.off[key]="error"
  self.log("[IC guard] '"..key.."' off for this session: "..tostring(r[2]))
  return
 end
 if first then self.log("[IC guard] "..key.." ran") end
 return table.unpack(r,2,r.n)
end
-- How often each was used, for the log when the church empties.
function M:tally()
 local out={}
 for _,key in ipairs(self.order) do out[#out+1]=key.." "..self.count[key]..(self.off[key] and " (off)" or "") end
 return #out>0 and table.concat(out,", ") or "nothing used"
end
return M
