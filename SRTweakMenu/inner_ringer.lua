-- What the phone sounds like: its keys, and when it calls for attention.
-- It vibrates: one long buzz for a new text, a shorter dull one for texts that still wait, two short for a notice.
local Audio=require("car_audio")
-- each: our file (build_phone_sfx.py), how loud, the game's own sound when ours can't play
-- The keys are a phone's: 8 dB or more under the menu sounds they come from, as the ear hears it.
local M={sounds={
 scroll={"phone_scroll.wav",.075,"scroll"},back={"phone_back.wav",.063,"back"},select={"phone_select.wav",.105,"select"},
 send={"phone_send.wav",.15,"okay"},open={"phone_select.wav",.105,"popup"},close={"phone_back.wav",.063,"pop_down"},
 message={"phone_message.wav",.6,"popup"},waiting={"phone_waiting.wav",.5,"popup"},notice={"phone_notice.wav",.5,"popup"}},
 -- Seconds of free roam before each reminder. Then it lets it be, until another text comes.
 waits={120,300,300}}
local R={}
R.__index=R
function M.new() return setmetatable({},R) end
-- stock(name) plays one of the game's own.
function M.play(name,stock)
 local s=M.sounds[name]
 if not s then return end
 if not Audio.phone(s[1],s[2]) and stock then stock(s[3]) end
end
local function text(m)
 return m.who~="Playa" and m.text and not m.archived and (not m.channel or m.channel=="sms")
end
-- Once a frame while the player is free. s: the session. card: the message that is due, if any.
-- open: the phone is out. shut: it can't be taken out now (a job, a ride), so only what was really texted counts
-- as a text, the rest is said. A name instead: only that one is there to say it. Returns the sound to play, or nil. self.texted: the message is a text. It is read on
-- the phone and needs no box on the screen.
-- talk: somebody is saying something next to the player. A reminder can wait for that.
function R:tick(s,card,open,dt,shut,talk,w)
 local h=s.data.history
 if self.s~=s then self.s,self.seen,self.card,self.wait,self.told,self.rang=s,#h,nil,0,0,{} end
 if open and not self.open then self.seen=#h end   -- What is there already is being looked at.
 self.open=open
 local rings
 if not card then self.texted=nil end
 if card and card~=self.card then
  self.texted=nil
  if card.ours then rings="notice"
  else
   for i=#h,math.max(1,#h-79),-1 do
    if h[i].who==card.who and h[i].text==card.text then
     if w and not h[i].read and text(h[i]) and require("inner_street").near(w,card.who) then
      h[i].read,h[i].channel=true,"in person"
     end
     self.texted=text(h[i]) and (not shut or type(shut)=="string" and shut~=card.who or h[i].channel=="sms") or nil
     self.channel=h[i].channel
     if self.texted and not h[i].read and not self.rang[h[i]] then self.rang[h[i]]=true;rings="message" end
     break
    end
   end
  end
 end
 self.card=card
 -- With the phone out no card shows, so a new text is heard as it comes.
 if open then
  if w then require("inner_street").route(s,w,math.max(self.seen,#h-80)+1) end
  for i=math.max(self.seen,#h-80)+1,#h do
   if text(h[i]) and not h[i].read then self.rang[h[i]]=true;rings="message" end
  end
  self.wait,self.told=0,0
 end
 self.seen=#h
 if rings=="message" then self.wait,self.told=0,0 end
 if rings or open or card or talk then return rings end
 -- Only what rang and was left. An answer read in the pause menu is never marked read, and nobody waits for it.
 local waiting=false
 for m in pairs(self.rang) do if m.read then self.rang[m]=nil else waiting=true end end
 if not waiting then self.wait,self.told=0,0;return end
 local due=M.waits[self.told+1]
 if not due then return end
 self.wait=self.wait+dt
 if self.wait>=due then self.wait,self.told=0,self.told+1;return "waiting" end
end
-- The texts that rang and are still unread: how many.
function R:unread()
 local n=0
 local h=self.s and self.s.data.history or {}
 for i=#h,math.max(1,#h-79),-1 do
  local m=h[i]
  if self.rang[m] and not m.read then n=n+1 end
 end
 return n
end
return M
