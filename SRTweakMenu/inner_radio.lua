-- What is playing in the car (2.6.180). w.radio comes from inner_radio_field.lua and says what the game says:
-- {kind="radio",station,song} or {kind="off"} or {kind="tape",file,song,music,start} for the player's own Audio Player.
-- nil: nobody knows, so nobody says anything about it. The words are in inner_radio_words.lua.
local Words=require("inner_radio_words")
-- Seconds. ask: not before this. patience: how long they wait for their station. station, song, tape, off: how long
-- something is on before it gets a word. skip: a song that was left sooner was skipped. fresh: how long an event is news.
-- most: how many words about music one ride gets, without the ones the player caused just now.
local M={ask=10,patience=45,settle=2,station=6,song=5,tape=10,off=20,skip=12,back=25,fresh=12,most=4,glad=3}
local own={check=true,ho=true,dfm=true}
local function skipLine(w)
 if w.vk02=="complete" then
  return {"What, you sick of my voice too?","Thank you. That's the fourth time today.","Go on, skip it. I still get paid. Supposedly."}
 end
 return {"I was singing along. You could've waited.","Oh. You don't like that one? Forget it.","You let that last guy finish his whole damn song."}
end
local function roll(s) return (s.api.random or math.random)() end
local function songWords(name,key,w)
 local t=key and Words.song[name][key]
 return t and (t.before and (w.vk02=="complete" and t.after or t.before) or t) or nil
end
-- Follows what is on. Every step of the ride, also while somebody talks.
function M.sense(s,w,dt)
 local L=s.lines
 if not L then return end
 local T=L.radio
 if not T then T={time=0,told={},chance={},skips=0,count=0};L.radio=T end
 T.time=T.time+dt
 local r=w.radio
 if not r or w.apart then T.on,T.own,T.cut=nil,nil,nil;return end
 if T.own and r.song~=T.own and T.time-T.ownAt<M.skip and s.rider=="Aisha" then T.cut=T.time end
 if T.own~=r.song then T.own,T.ownAt=own[r.song] and r.song or nil,T.time end
 local on=r.kind=="radio" and r.station or r.kind
 if on~=T.on then T.on,T.since,T.song,T.prior,T.skips,T.event=on,T.time,nil,nil,0,nil end
 local song=r.song
 if on=="tape" then song=r.file end
 if song==T.song and r.start==T.start then return end
 if on=="tape" and T.song then
  local played=T.time-T.songAt
  if played>=M.skip then T.skips=0 end
  local event
  if song==T.song then event="again"
  elseif song==T.prior and played<M.back then event="back"
  elseif played<M.skip then T.skips=T.skips+1;event=T.skips>=2 and "skip" or nil end
  if event then T.event,T.eventAt=event,T.time end
  T.prior=T.song
 end
 T.song,T.start,T.songAt=song,r.start,T.time
end
-- Says one thing about it. beat: it is time for small talk anyway. Without it only what cannot wait. True when something was said.
function M.say(s,w,beat)
 local T=s.lines and s.lines.radio
 if not T or not T.on or w.apart then return false end
 local R=require("inner_rides")
 local name,now,on=s.rider,T.time,T.on
 local mine=Words.own[name]
 local function tell(key,list)
  if T.told[key] or not list then return false end
  T.told[key]=true
  local text=R.line(s,w,name,"radio."..key,list)
  if not text then return false end
  R.speak(s,text)
  return true
 end
 -- The same chance for one thing all the way, not a new one every second.
 local function maybe(key,chance)
  if T.chance[key]==nil then T.chance[key]=roll(s)<chance end
  return T.chance[key]
 end
 if T.cut then
  local fresh=now-T.cut<=M.fresh
  T.cut=nil
  if fresh and name=="Aisha" then
   if w.vk02~="complete" then T.silentUntil=now+25 end
   return tell("cut",skipLine(w))
  end
 end
 if T.silentUntil and now<T.silentUntil then return false end
 -- They asked for their station.
 if T.asked and (not T.settled or T.settled=="no" and on==mine) then
  -- Better late than never.
  if on==mine then
   if now-T.since<M.settle then return false end
   T.settled="yes"
   if s.phase=="driving" then s.score=math.min(100,s.score+M.glad) end
   return tell("done",Words.done[name])
  elseif on=="tape" then T.settled="tape"
  elseif now-T.asked>=M.patience then T.settled="no";return tell("no",Words.no[name]) end
 elseif T.settled=="yes" and on~=mine and now-T.since>=M.settle and tell("away",Words.away[name]) then return true end
 local key=w.radio and w.radio.song
 local list=T.song and now-T.songAt>=M.song and songWords(name,key,w) or nil
 -- She does not wait for a good moment to talk about herself.
 if list and (name=="Aisha" or name=="Gat") and own[key] and tell("song."..key,list) then return true end
 if on=="tape" then
  if T.event and now-T.eventAt<=M.fresh then
   local event=T.event
   T.event=nil
   if tell(event,Words.tape[name][event]) then return true end
  end
  if now-T.since>=M.tape/2 and now>=M.tape and tell("first",Words.tape[name].first) then return true end
 end
 if not beat then return false end
 -- Every other time it is about something else.
 if T.rest or T.count>=M.most then T.rest=nil;return false end
 local function word(id,words)
  if not tell(id,words) then return false end
  T.count,T.rest=T.count+1,true
  return true
 end
 if list and maybe("song."..key,.6) and word("song."..key,list) then return true end
 if on=="tape" then
  local kind=w.radio.music
  return kind~=nil and now-T.songAt>=M.song and maybe("music."..kind,.7) and word("music."..kind,Words.tape[name][kind])
 end
 if on~=mine and on~="police" and not T.asked and not s.wish and s.phase=="driving" and now>=M.ask and maybe("ask",.6) then
  if word("ask",Words.ask[name]) then T.asked=now;return true end
 end
 if on=="off" then return now-T.since>=M.off and maybe("off",.5) and word("off",Words.off[name]) end
 return on~=mine and now-T.since>=M.station and word("on."..on,Words.on[name][on])
end
-- A seated follower can comment without creating a ride or changing satisfaction.
function M.passenger(t,s,w,name,car,r,dt,quiet)
 if not r or not Words.on[name] then return nil end
 if not t or t.name~=name or t.car~=car then t={name=name,car=car,age=0,rest=0} end
 t.rest=math.max(0,t.rest-dt)
 local id=r.song or r.file or r.station or r.kind
 if not id then return nil end
 if id~=t.id then
  local cut=name=="Aisha" and own[t.song] and t.age>=.5 and t.age<M.skip
  t.id,t.age,t.song,t.spoke=id,0,r.song,nil
  if cut and quiet then
   t.rest=w.vk02=="complete" and 6 or 25
   return t,require("inner_rides").line(s,w,name,"passenger.skip",skipLine(w))
  end
 end
 t.age=t.age+dt
 if not quiet or t.spoke or t.rest>0 then return t end
 local special=own[r.song] and (name=="Gat" or name=="Aisha")
 if t.age<(special and 4 or 13) then return t end
 t.spoke=true
 local list=songWords(name,r.song,w) or (r.kind=="tape" and Words.tape[name].first or Words.on[name][r.station])
 if list and (special or roll(s)<.45) then
  t.rest=special and 6 or 45
  return t,require("inner_rides").line(s,w,name,"passenger."..(r.song or r.station or r.kind or "music"),list)
 end
 return t
end
return M
