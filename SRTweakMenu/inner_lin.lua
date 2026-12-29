-- Authored inference from MainCUT. No pre-Saints biography or future events.
local P=require("inner_progress")
local L={seconds=180,pass=70}
local voices={
 hospital={
  {"You out of the hospital? I need to know if I'm hiring.","You walking yet? The car's getting lonely."},
  {"Heard you got wrecked. You or the car?","You alive? One word. You're good at those."},
  {"I called twice. I don't call twice. Are you okay?","Tell me you're home so I can quit chain-smoking."},
  {"You're gonna say you're fine. You're full of shit. Who's with you?","Do not drive yourself home. I'll come get you."}},
 arrest={
  {"You out? No names on the phone. Just yes or no.","They let you go? Huh. That was fast."},
  {"You get your keys back, or just the shoelaces?","How was jail? Did you make friends?"},
  {"I've been sitting here burning through a pack. You good?","I was about to call the cops and be polite. Don't do that to me."},
  {"You need a ride? I'm two blocks from the station. Don't read into it.","Tell me everything. Not on the phone. And not till you shower."}},
 success={
  {"Huh. You can drive. Why didn't you lead with that?","Okay. You can take a corner. That puts you ahead of most of 'em."},
  {"Not bad. Who taught you that? Whoever it was, they're insane.","Nice run. Next time I drive and you hold on."},
  {"I didn't grab the door once. Okay, once.","That last stretch? Do that again. Right now. I'm serious."},
  {"First ride all week where nobody looked down my shirt.","You keep driving like that, I'll start letting you pick the music."}},
 failure={
  {"I asked for a driver. I got somebody's grandmother.","I read the whole owner's manual. Twice. Even the Spanish part."},
  {"There's a pedal on the right. Give it a shot sometime.","We got passed by a guy on a bike. He rang his bell."},
  {"What was that? I've seen you drive better drunk.","You owe me another run, and I'm picking the street."},
  {"That was the slowest I've ever gone in a car. I kinda liked it.","You drove like shit. I'd still take that over another night with those guys."}},
 abandoned={
  {"You didn't show. I found somebody who did.","I stood there like a hooker for twenty minutes. Thanks."},
  {"You've got a phone. I know, because I'm calling it.","You forget where the Ultor Dome is? It's the giant fucking dome."},
  {"I waited longer than I'm gonna admit. What happened?","You always show up. So now I'm wondering who shot you."},
  {"You don't leave me hanging for nothing. So what's wrong?","I got home. Smoked the whole pack. Call me before I buy another one."}}
}
function L.voice(s,key,n)
 local group=voices[key]
 if group then return group[s:level()][1+(n-1)%2] end
end
local function say(s,key,text,who,w)
 local id="lin."..key
 if not who and key~="receipt" and key~="allowance" then
  local V=require("inner_variants")
  local alt=key=="shop" and (s.rim.nitrous and "bottle" or "plain") or key
  text=V.pick(s,id..s:level(),text,V.favor[alt])
  if w and not require("inner_facts").fits(w,"Lin",text) then text=V.favor[alt] end
 end
 s.data.seen[id]=(s.data.seen[id] or 0)+1
 table.insert(s.data.history,{id=id,who=who or "Lin",text=text,attempt=s.token})
 return text
end
-- again: the player did it before and wants to do it once more (inner_ledger.lua).
function L.available(s,w,again)
 return P.allowed(s,w,"Lin") and not require("inner_late").off(s,"Lin") and w.wr01=="complete" and w.access==true and
  w.shopOpen==true and w.rollerzShop==true and (again or s.rim and s.rim.again or not s.data.awards.rim)
end
function L.offer(s,w,again)
 if s.phase~="idle" or s.result or not L.available(s,w,again) then return end
 s:begin("rim_offer")
 s.rim={time=0,wait=0,pace=0,score=0,again=again and s.data.awards.rim or nil}
 if s.rim.again then
  return say(s,"again",s:level()>=3 and "Again? Yes. Find something ugly, and we'll fix it." or "You want another go? Fine. Bring me a car I can work with.")
 end
 return say(s,"offer",s:level()==1 and "So you can get a truck to a garage. Let's see what you do in a real car."
  or "I owe you for that truck, and I hate owing people. Find a car. I'll get it fixed up.")
end
local function move(s,phase)
 s.phase=phase
 s.rim.wait=0
end
function L.act(s,w,token,event)
 if not token or token~=s.token or not s.rim or w.paused and w.single==true and w.replay==false then return end
 if not L.available(s,w) then s:stop("story or shop hold");return end
 local r=s.rim
 if event=="later" then s:stop("deferred");return end
 if s.phase=="rim_offer" then
  if event=="ask" and not r.asked then
   r.asked=true
   say(s,"question",require("inner_playa").say("rim_ask",s:level()),"Playa")
   say(s,"connect","One of the Rollerz at Rim Jobs keeps asking me out. He's not smart.")
   say(s,"junkers","He lets me bring in junkers to work on. I'm out of junkers, so you get the spot.")
   return say(s,"price","He knocks thirty percent off. Tell him you're a friend getting into racing.")
  elseif event=="accept" then
   say(s,"yes",require("inner_playa").say("rim_accept",s:level()),"Playa")
   if s.data.awards.dome and w.travel and not s.data.rimPaid then r.chain=true end
   move(s,"rim_find")
   return say(s,"find","My guy at Rim Jobs thinks you're a friend looking to race. Play along.")
  end
 elseif s.phase=="rim_find" and event=="arrive" then
  if not (w.car and w.vehicle and w.seat and w.atShop and w.paintable and w.rims) then return "Find a compatible car with a passenger seat." end
  r.car=w.vehicle
  r.nitrous=w.nitrous==true
  move(s,"rim_shop")
  if r.chain then return say(s,"allowance",r.nitrous and "Three changes. Paint, wheels, a bottle. Your call." or "No bottle for this one. Pick three things for the body.") end
  return say(s,"shop",r.nitrous and "Get the bottle, too. I want to see if you can hang onto it." or "No bottle for that one. So you'll actually have to drive.")
 elseif s.phase=="rim_shop" and event=="checkout" then
  if not w.car or r.car~=w.vehicle or not w.atShop then s:stop("car lost");return end
  if r.chain and w.garageVerified then
   local lines={
    [0]={"All that time and you left it alone?","You went in there to look at the floor?"},
    {"Just paint? You know it still has to move.","I like the color. Don't scratch it getting out."},
    {"Wheels first. You could've done worse.","Nice rims. Stay off the curb."},
    {"Paint and rims. Looks fast, anyway.","That color works with those wheels. I'll give you that."},
    {"Just the bottle. All right, now I'm listening.","Nobody sees that one coming. Smart."},
    {"Fresh paint and a bottle. Don't trade it all for a guardrail.","Kept those wheels? Fine. Just let me see what the bottle does."},
    {"New wheels and a bottle. Guess the paint can wait.","You picked the right two. Now try keeping those tires."},
    {"Paint, wheels, bottle. You know how to use a discount.","You used all three. Good. I hate owing favors."}}
   local pair=lines[r.purchase or 0]
   local i=s:level()>=3 and 2 or 1
   local text=pair[i]
   local items=r.items or {}
   for _,name in ipairs(items) do
    if name~="paint" and name~="rims" and name~="nitrous" then
     local part=name:lower()
     local variants={
      {"Just the %s? You had two more coming.","I see the %s. You liked the rest how it was?"},
      {"Two changes and one was %s?","Those %s look good. I'd have taken the third, too."},
      {"Three changes. I knew you'd go for the %s.","Keep it out of traffic. I like those %s."}}
     text=string.format(variants[#items][i],part)
     break
    end
   end
   if #items>0 and not r.paid then text="That bill didn't clear. Keep your receipt." end
   if r.paid then text=text.." Saved "..require("inner_deal").money(r.paid).."." end
   say(s,"receipt",text)
   s.data.awards.rim=true
   s.data.rimDone=(s.data.rimDone or 0)+1
   s:stop("garage complete")
   return
  end
  if not (w.paintDone and w.rimsDone and (not r.nitrous or w.nitrousDone) and (w.cost==0 or w.garageVerified)) then return "Waiting for customization confirmation." end
  if not (w.actorSlot and w.modelSlot and w.seat and w.partySpace and w.unique and w.path) then s:stop("capacity");return end
  local owned,bad=s:try("reserve",token,"rim")
  if bad then return end
  s.owned=owned
  if not s.owned then s:stop("reservation failed");return end
  move(s,"rim_pickup")
  return say(s,"pickup","Get me at the Ultor Dome. Three minutes. If I yawn, you lose.")
 end
end
function L.step(s,w,token,dt)
 local r=s.rim
 if not r or not token or token~=s.token then return end
 if w.paused then return end
 if not P.allowed(s,w,"Lin") or w.wr01~="complete" or not w.access then s:stop("interrupted");return end
 if not s.owned and not L.available(s,w) then s:stop("shop unavailable");return end
 if not (dt>=0 and dt<=1) then s:stop("clock");return end
 r.wait=r.wait+dt
 if r.wait>(w.travel and s.phase~="rim_drive" and 900 or 300) then s:stop("expired");return end
 if not s.owned then return end
 local valid,bad=s:try("valid",s.owned)
 if bad then return end
 if not w.car or w.vehicle~=r.car or not valid then s:stop("lost ride");return end
 if s.phase=="rim_pickup" then
  if w.atDome and w.driver and w.seated==s.owned then move(s,"rim_drive") end
  return
 end
 if not w.driver or w.seated~=s.owned then s:stop("separated");return end
 local v=w.speed
 if type(v)~="number" or not (v>=0 and v<150) or type(w.control)~="boolean" then s:stop("telemetry");return end
 if s.phase=="rim_drive" then
  dt=math.min(dt,L.seconds-r.time)
  r.time=r.time+dt
  local clean=w.control and v>=10
  local previous=r.pace
  r.pace=clean and r.pace+dt or 0
  local rate=clean and (.42+math.min(12,v-10)*.012+(w.sports and .025 or 0)) or -.32
  local credit=clean and math.max(0,r.pace-math.max(4,previous)) or dt
  if w.impact and w.impact~=r.impact then
   credit=0
   r.impact=w.impact
   r.pace=0
   r.score=r.score-9
  end
  local bonus=require("inner_drive").tick(r,w,dt,"Lin",s.api.random,v)
  r.score=math.max(0,math.min(100,r.score+credit*rate*(rate>0 and 1.22 or 1)+bonus))
  if r.time>=L.seconds-1e-6 then move(s,"rim_drop");say(s,"drop","Pull over where you picked me up. I want to feel my legs again.") end
 elseif s.phase=="rim_drop" and w.atDome and v==0 then
  local good=r.score>=L.pass
  s.data.rimEnding=good and "impressed" or "mocked"
  local first=not r.again
  require("inner_ledger").out(s,"Lin")
  s.data.awards.rim=true
  s.data.rimDone=(s.data.rimDone or 0)+1
  if first then require("inner_gifts").thank(s,w,"Lin") end
  local level=s:level()
  local ending=good and ({"Okay. You can drive. If you could talk, you'd be a whole person.",
   "My guy did good work and you didn't fuck it up. That's a team.",
   "I was grinning back there. You tell Johnny and I'll cut your brakes.",
   "God, I needed that. You're taking me again tomorrow. Shut up, yes you are."})[level]
   or ({"The guy who painted it should've driven.","All that work and we'd have lost to a bus.",
    "I could've painted those rims myself. While we were moving.","Three minutes. I got a gray hair back there. I'm naming it after you."})[level]
  ending=say(s,"ending."..s.data.rimEnding,ending,nil,w)
  s.data.trust=s.data.trust+require("inner_trust").gain("Lin",s.data.trust,not first and 1 or good and 15 or 5)
  if s.api.farewell then s.api.farewell(s.owned) end
  s:stop("favor complete")
  return ending
 end
end
return L
