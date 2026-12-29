local R={}
-- Stable per story seed and event. No gameplay random draws.
function R.roll(s,key)
 local n=s.data.storySeed or 0
 for i=1,#key do n=(n*131+key:byte(i))%2147483647 end
 -- Stirred well: without this, names that differ only in their last letters all got the same number.
 n=((n~(n>>15))*0x2C1B3C6D)&0xFFFFFFFF
 n=((n~(n>>12))*0x297A2D39)&0xFFFFFFFF
 return (n~(n>>15))%100
end
-- Original, optional end-of-assignment exchanges. Never send from a missing contact.
local parting={
 Julius={
 {"Job's done. I still don't know what the hell to make of you.","We're square. You want more work, you know where the church is."},
 {"You do what you say you're gonna do. That's rarer than you think.","That's handled. Stick around, I'll find you some more trouble."},
 {"Go get some sleep. You look like shit and I need you tomorrow.","Sit down a minute. Game's on, and nobody else here knows what icin' is."},
 {"I'd tell you to be careful, but then who'd do all this shit?","Somethin' happens to you, I gotta break in a new one. Keep that in mind."}},
 Lin={
 {"We're done. Leave the keys.","Job's over. You don't have to stand there."},
 {"You didn't suck. I'll call you.","Keep that car running. I'll find something else to do with it."},
 {"You want to do a lap? No clock, no cops. Probably no cops.","Stay a minute. I've got half a smoke left."},
 {"Go home. I'm right behind you. It's not sweet, it's on my way.","Next time I call, nobody's working. You, me, fast car, bad food."}},
 Gat={
 {"We're done here. Don't get killed on the way home.","Good. Now go bother somebody else."},
 {"You did all right. I've worked with worse. They're dead.","I'll call you next time I need somebody who can aim."},
 {"I'm getting a burger. You're driving.","Stick around. I got beer and half a plan."},
 {"You can call when nobody needs killing, too. Give me a minute, I'll find somebody.","Anybody fucks with you, I'm your first call. Before the ambulance."}},
 Dex={
 {"That's everything. Pleasure not talking to you.","We're square. Try not to get arrested on the way out."},
 {"You do good work and you don't run your mouth. That's rare around here.","I'm keeping your number. That's a compliment."},
 {"Next one, I want you in the room when I plan it. Bring food.","Stick around. I need somebody to agree with me."},
 {"I quit making backup plans for you. That's as close as I get to a hug.","When I'm running this place you get an office. A small one. With a window."}},
 Troy={
 {"Alright, that's it. Drive careful. Please.","We're done here. Go straight home."},
 {"You did good, kid. Mostly.","Get outta here. And use a turn signal once in a while."},
 {"I'm going for a fun bag. You coming or you gonna stand there?","Stick around till I finish this smoke. No rush."},
 {"You're alright, you know that? That's gonna be a problem for me someday.","Go on, get outta here. I'm gonna sit a while. You did good."}},
 Aisha={
 {"Thanks. I'd tip you, but no.","We're good. Don't slam the door."},
 {"You did all right. Don't let it go to your head.","That went better than it usually does with you people."},
 {"Stay a minute. I want an opinion from somebody who isn't Johnny.","Sit down. You just got here. I'm not done complaining."},
 {"You ever need a couch, mine's yours. Take your shoes off first.","I don't say this a lot. I like having you around. Fine. I said it."}}
}
function R.close(s,w,session,name,confirmed)
 local P=require("inner_progress")
 if session~=s.id or confirmed~=true or s.phase~="idle" or s.result or
    not parting[name] or w.control~=true or w.recovering or not P.allowed(s,w,name) then return end
 local d=s.data
 d.parting=d.parting or {}
 if d.parting[name] then return end
 local level=s:level(name)
 local id="parting."..name
 local pair=parting[name][level]
 if name=="Aisha" and level==3 and not P.gatFree(w) then
  pair={"Stay a minute. I need an honest opinion on this last verse.",pair[2]}
 end
 local text=require("inner_facts").pick(s,w,name,id,pair)
 if not text then return end
 d.parting[name]={level=level,text=text}
 table.insert(d.history,{who=name,id=id,text=text})
 return text
end
return R
