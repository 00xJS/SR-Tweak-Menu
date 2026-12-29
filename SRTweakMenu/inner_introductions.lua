-- New stories wait for tss_main_story_intro. Existing histories keep their contacts.
local I={}
local order={"Julius","Lin","Troy","Dex","Gat","Aisha"}
local texts={
 Julius={"Julius. I gave the others your number. Save theirs when they call.","This is Julius. The others got your number now. Answer when they call.","Julius here. You're gonna hear from my people. Be good to 'em."},
 Lin={"Lin. If you get a call about the Rollerz, pick up. Don't leave my name on your machine.","It's Lin. Save this under something boring. I work around nosy people.","This is Lin. Text first. If I don't answer, don't try again."},
 Troy={"It's Troy. Save this number. You get in a jam, give me a call.","Hey, it's Troy. Julius said to give you this number. Don't lose it.","Troy here. If something feels off, call me before you do anything stupid."},
 Dex={"Dex. I'm handling the Carnales. If you hear anything, I want to hear it too.","This is Dex. Keep this number. I only call when it matters.","It's Dex. I got the Carnales, and I need people who listen."},
 Gat={"Johnny Gat. Julius says you're in. Guess we'll see.","It's Gat. Julius gave me your number. Try to be interesting.","Johnny Gat. I got the Kings. You're gonna have fun. Maybe."},
 Aisha={"Hey, it's Aisha. Johnny gave me your number. Thank you for bringing my sister home.","It's Aisha. I got your number from Johnny. My sister's safe because of you.","This is Aisha. I don't give this number out. You earned it with my sister."}}
local first={
 Julius={"You made it through the beating. Now I wanna see what you do for the Row.","So you're still here. Good. A lot of 'em don't come back the second day.","Come here, let me look at you. Yeah. You'll do."},
 Lin={"You're the new one? Lin. If you see me with the Rollerz, you don't know me.","I'm Lin. I drive, I fix, and I don't do small talk till I know you.","Lin. Don't touch my car and we'll get along fine."},
 Troy={"Troy. Hell of a way to meet everybody, huh?","I'm Troy. I was there when they put you through it. You did good.","Name's Troy. You need a smoke or a straight answer, I'm usually out back."},
 Dex={"I'm Dex. All that shit you heard outside? In here, we talk business.","Dex. I saw you fight. Now let's see if you can think.","I'm Dex. You're gonna hear me say no a lot. Don't take it personal."},
 Gat={"Johnny Gat. You took a hell of a beating. Still standing, though.","I'm Johnny. You hit pretty good for somebody on the ground.","Gat. You're the one everybody's talking about? Huh. Okay."},
 Aisha={"I'm Aisha. My sister got to come home because of you. I wanted to tell you that myself.","So you're the one. I'm Aisha. Thank you for my sister. I mean it.","I'm Aisha. Johnny talks about you. He doesn't talk about anybody."}}
local function pick(s,list) return list[1+math.floor(math.min(((s.api or {}).random or math.random)(),.999)*#list)] end
I.texts,I.first=texts,first
function I.greet(s,w,name)
 if not w.intro or not w.intro[name] then return end
 local d=s.data
 d.firstVisit=d.firstVisit or {}
 if not d.firstVisit[name] then d.firstVisit[name]=true;return pick(s,first[name]) end
end
function I.tick(s,w,dt)
 local d=s.data
 w.intro=d.intro
 if not w.intro or w.tss02~="complete" or s.phase~="idle" or s.task or s.result or w.paused or w.forced~=false or not w.free or w.replay~=false or not w.single or w.recovering then return end
 d.introWait=math.max(0,(d.introWait or 0)-math.min(dt or 0,1))
 if d.introWait>0 then return end
 for _,name in ipairs(order) do
  if not d.intro[name] and w.known[name] and (name~="Aisha" or w.vk01=="complete" or w.vk02=="complete") then
   d.intro[name]=true
   if require("inner_progress").story(w,name) then
    local id=name=="Julius" and "welcome" or "intro."..name
    d.seen[id]=1
    table.insert(d.history,{who=name,id=id,text=pick(s,texts[name]),channel="sms",read=false})
    d.introWait=14
    return true
   end
   d.intro[name]=nil
   if name=="Julius" then return end
  end
 end
end
return I
