-- Lin works for the Rollerz, so she cannot always talk. What she says when the player calls depends on how far that has come.
-- wr04 and wr05 start at Price's mansion. While one of them can be started she is up there with the two of them: she either
-- tells the player to stop calling, or to come over and listen. Otherwise she is sometimes at work, by day and in the evening.
-- after: seconds from when the player last let her out until she can be anywhere else. stays: how long a call that comes
-- right after another one finds her in the same place.
local M={odds={hush=.4,drop=.4,work=.28},after=600,stays=180}
M.hush={
 wr04={"Are you out of your mind? I'm at the house. Stop calling.","Wrong number. No, we don't want a pizza. Bye.",
  "Not now. Sharp's right on the other side of this door.","Knock it off. Every time this rings, they all look at me."},
 wr05={"Stop. Calling. I'm standing in his driveway.","Hi, Mom. No, Mom. I'll call you later, Mom.",
  "You're gonna get me shot. Text, like a normal person.","Price is asking who that is. You're my cousin. Goodbye, cousin."}}
M.drop={
 wr04={"Good, it's you. Sharp just pulled up to the house. Come and listen to this.","Get up here. Those two are about to talk, and I can get us close.",
  "I was about to call you. His uncle's here, and he's not here for the pool.","I'm at the house. Something's going on. You should hear it for yourself."},
 wr05={"Keep your voice down. They're planning something. Get up to the house.","I'm in the garage up at the house. Come by and hear what they want next.",
  "They've run out of parts, and they've got a new idea. You want to hear it with me?","Come up to the house. Quietly. Price is about to give everybody a job."}}
M.work={
 new={"I can't talk. I'm the new girl, and they're all watching my hands.","Not now. They gave me a transmission to see if I cry.",
  "I'm working. Real work, with people behind me. Later.","Bad time. I'm being tested, and I'm winning. Bye."},
 trusted={"Can't. I've got two cars up and four idiots waiting.","I'm at work. They finally leave me alone in here. Don't ruin it.",
  "Call me tonight. I've got a race car open, and it's mad at me.","I'm up to my elbows in this thing, and I'm not by myself. Later."}}
local function one(s,key,list)
 s.data.rotations=s.data.rotations or {}
 local n=s.data.rotations[key] or require("inner_replay").roll(s,key)
 s.data.rotations[key]=n+1
 return list[1+n%#list]
end
-- text, over (she hangs up), mission (what the player can come and listen to). Nil: she picks up as always.
function M.answer(s,w)
 local past=w.past or {}
 local now=s.data.clock or 0
 local last=s.data.linShift
 if type(last)=="table" then
  if now-last.at<M.stays and not (w.guests and w.guests.Lin) then return one(s,"lin."..last.kind.."."..last.key,M[last.kind][last.key]),true end
  s.data.linShift=nil
  return
 end
 s.data.linShift=nil
 if s.data.linOut and now-s.data.linOut<M.after then return end
 if not past.wr01 or w.guests and w.guests.Lin or s.data.owed and s.data.owed.Lin then return end
 local dice=(s.api and s.api.random or math.random)()
 for _,id in ipairs({"wr04","wr05"}) do
  local f=(w.open or {})[id]
  if f and f.actionable then
   if dice<M.odds.hush then s.data.linShift={at=now,kind="hush",key=id};return one(s,"lin.hush."..id,M.hush[id]),true end
   if dice<M.odds.hush+M.odds.drop then return one(s,"lin.drop."..id,M.drop[id]),false,id end
   return
  end
 end
 if w.hour and w.hour>=9 and w.hour<23 and dice<M.odds.work then
  local kind=past.wr03 and "trusted" or "new"
  s.data.linShift={at=now,kind="work",key=kind}
  return one(s,"lin.work."..kind,M.work[kind]),true
 end
end
return M
