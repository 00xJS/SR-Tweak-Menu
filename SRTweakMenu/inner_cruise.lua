-- Small talk on a ride (2.6.180): what fills the time between the things that happen. Words: inner_cruise_words.lua.
local P=require("inner_progress")
local F=require("inner_facts")
local Town=require("inner_town")
local Words=require("inner_cruise_words")
-- first, second: seconds into the ride before they start a story, without and with a question before it.
-- later: seconds until they come back to it.
-- pause: seconds of quiet before one.
local C={first=45,second=80,later=22,pause=7}
local function gates(w,r)
 local past=w.past or {}
 for _,id in ipairs(r.after or {}) do if not past[id] then return false end end
 return true
end
local function files(name) return require("inner_words_"..name:lower()).ride end
-- One more line, not said yet on this ride, and all of them before one comes again.
function C.chat(s,w,name)
 local level=s:level(name)
 local tier=level>=3 and 2 or 1
 local pool={}
 for _,v in ipairs(Words[name].chat[tier]) do
  if type(v)=="string" then pool[#pool+1]=v elseif gates(w,v) then pool[#pool+1]=v[1] end
 end
 if tier==1 then for _,text in ipairs(require("inner_cruise_more")[name].chat) do pool[#pool+1]=text end end
 for _,text in ipairs(files(name).chat[level]) do pool[#pool+1]=text end
 return require("inner_rides").line(s,w,name,"cruise"..tier,pool)
end
-- They were just somewhere together.
function C.been(s,kind) if s.lines then s.lines.visit={kind=kind,n=0} end end
-- The end of the story they started, or nil. home: on the way back, where the ride's own time stands still.
function C.ending(s,w,name,home)
 local y=s.lines.back
 if not y or not home and s.elapsed<y.at then return end
 s.lines.back=nil
 if F.fits(w,name,y.text) then s.heard[y.text]=true;return y.text end
end
-- What this moment is good for: where they were, what they started, where they are, and otherwise anything.
function C.beat(s,w,name)
 local L=s.lines
 local v=L.visit
 if v then
  v.n=v.n+1
  local text=(Words[name].after[v.kind] or {})[v.n]
  if not text or v.n>=2 then L.visit=nil end
  if text and F.fits(w,name,text) and not s.heard[text] then s.heard[text]=true;return text end
 end
 return C.ending(s,w,name) or Town.ready(s,L) and Town.line(s,w,name,L) or C.chat(s,w,name)
end
-- A story that was not told yet and fits the time.
function C.yarn(s,w,name)
 s.data.yarns=s.data.yarns or {}
 local level=s:level(name)
 for _,y in ipairs(Words[name].yarns) do
  if not s.data.yarns[name.."."..y[1]] and level>=y.from and gates(w,y) then
   local ok=F.fits(w,name,y[2]) and F.fits(w,name,y[5])
   for i=3,4 do ok=ok and F.fits(w,"Playa",y[i][level>=3 and 2 or 1]) and F.fits(w,name,y[i][3]) end
   if ok then return y end
  end
 end
end
-- They start one. True when they did.
function C.start(s,w,name)
 local L,q=s.lines,s.rideQ
 if L.yarn or q and not q.done or s.wish or s.elapsed<math.max(q and C.second or C.first,(s.lineUntil or 0)+C.pause) then return end
 local y=C.yarn(s,w,name)
 L.yarn=true
 if not y then return end
 s.data.yarns[name.."."..y[1]]=1
 local k=s:level(name)>=3 and 2 or 1
 s.rideQ={yarn=y,text=y[2],at=s.elapsed,say={y[3][k],y[4][k]}}
 L.next=s.elapsed+18
 require("inner_rides").speak(s,y[2])
 return true
end
-- i: what the player said, 1 or 2. nil: nothing, and they let it go.
function C.answer(s,w,i)
 local q,name=s.rideQ,s.rider
 q.done=true
 s.choice=i and "talk" or "quiet"
 if not i then return end
 local y=q.yarn
 local h=s.data.history
 local id="yarn."..name.."."..y[1].."."..i
 h[#h+1]={who="Playa",id=id,text=q.say[i],channel="in the car",contact=name,attempt=s.token}
 h[#h+1]={who=name,id=id..".reply",text=y[2+i][3],channel="in the car",attempt=s.token}
 s.score=math.min(100,s.score+(i==y.best and 6 or 2))
 if i==y.best then
  P.award(s,name,"yarn."..name.."."..y[1],1)
  s.lines.back={text=y[5],at=s.elapsed+C.later}
 end
 require("inner_rides").speak(s,y[2+i][3])
 return y[2+i][3]
end
return C
