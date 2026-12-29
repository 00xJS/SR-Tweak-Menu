-- How trust is won and lost.
-- Won: Julius warms up fastest until the second level, and Lin is always a little quicker than the rest.
-- Lost: every letdown weighs something and costs a few points. Points alone never take a level: only when the
-- weight reaches the limit is a level gone, and they say so first when it is half full. Time takes it off again.
local T={limit=8,warn=4,heal=900,fall=10}
-- weight, points, seconds they do not want to talk
T.kinds={mild={1,1,0},bad={2,4,300},severe={4,8,1200}}
T.words={
 Julius={
  warn={"I been lettin' things slide with you. That's over now.","You're makin' it hard to speak up for you lately."},
  drop={"I used to hand you my keys without thinkin'. Now I'm thinkin'.","I ain't leanin' on you like I was. You'll have to earn that back."},
  mad={"I'm not ready to talk. But I heard you ask.","You asked. That counts for somethin'. Give me some time."},
  still={"I told you, give me time.","Don't push it, playa.","Askin' twice don't make it go faster.","Go do somethin' useful. I'll call you.",
   "I heard you the first time. I'm still thinkin'.","You can't talk your way out of this one. Wait."}},
 Lin={
  warn={"You keep pissing me off. I'm keeping count.","I don't give a lot of chances. You're burning through them."},
  drop={"I thought you were different. My mistake.","We're back to strictly business, you and me."},
  mad={"No, we're not good. Ask me again when I've calmed down.","I'm still pissed. At least you asked."},
  still={"What did I just say?","Still pissed. Go away.","You're not making it better.","No. And now it's going to take longer.",
   "I'll tell you when. That's how this works.","Were you hoping I forgot? I didn't."}},
 Gat={
  warn={"You're starting to piss me off, and I'm the fun one.","I've been real patient with you. Nobody ever says that about me."},
  drop={"I don't know, man. I used to like you more.","You and me were tight. Now you're just some guy with a gun."},
  mad={"Fuck off for a while. Then we're good.","I'm mad at you. It's new for both of us. Give me a minute."},
  still={"Nope. Still mad.","I said a while. That wasn't a while.","You're bad at being sorry, you know that?","Every time you ask, I start over from zero.",
   "Go shoot somebody. Worked for me.","I'm not even that mad anymore. I just like this part."}},
 Dex={
  warn={"I keep covering for you. I'm running out of excuses.","That's a few times now you've let me down, man."},
  drop={"I can't plan around you anymore, man. Not the way I did.","I'm moving you down the list. Don't make me cross you off it."},
  mad={"Not right now. I'd say something I can't take back.","I'm still hot about it. Give me some room."},
  still={"Room, man. I asked for room.","Not yet. I'll come around.","I said what I said. Give it a rest.","Don't crowd me on this.",
   "I'm working on it. Quietly. By myself.","You want an answer today, it's no."}},
 Troy={
  warn={"I'm not gonna lie, you've been kind of an asshole lately.","I keep sticking up for you. It's getting old."},
  drop={"I really thought I could count on you. Guess I had that wrong.","I'm gonna be more careful with what I tell you."},
  mad={"Look, I'm still mad. Let me cool off, okay?","I don't wanna fight about it. Just not now."},
  still={"Cooling off. Still.","Come on, man. I said not now.","You're really gonna make me say it again?","I need more than five minutes for this one.",
   "I had half a pack over this already. Later.","I know you're sorry. I'm still mad. Both can be true."}},
 Aisha={
  warn={"I forgive people once. You're way past once.","You're trying my patience, and there wasn't much of it."},
  drop={"I let you get close, and look what I got for it.","You just got moved to the cheap seats."},
  mad={"I'm not speaking to you. This is me not speaking to you.","You hurt my feelings. Yes, I have those. Come back later."},
  still={"Later means later, honey.","I'm still not speaking to you.","You again? I was just starting to enjoy the quiet.","Sorry is a start. It's not the whole song.",
   "I'll get over it. Not on your schedule.","Keep asking. I like hearing you beg."}},
}
-- What the player says to somebody who is mad, by person and level. Another one every time.
T.asks={
 -- He runs this. The player wants back on his good side, and says it with work.
 Julius={
  {"We straight?","That's on me.","I hear you.","I'll fix it.","My mistake.","Give me work."},
  {"Let me make it right.","I messed up. I'll fix it.","Put me to work, Julius.","I heard you the first time.","It won't happen again.","What do you need from me?"},
  {"You were right. Next time I'll do it your way.","Give me a job. I'll show you.","I dropped the ball. I'm picking it up.","I'm still with you, Julius. That hasn't changed.",
   "You don't have to say it. I know.","Tell me how to make it right."},
  {"I let you down. I'm not doing that twice.","You taught me better than that. I know.","Whatever you need, Julius. Say it and it's done.","I owe you better than that. You'll get it.",
   "Be mad. I'll be out there working.","You put me on this block. I haven't forgotten."}},
 -- Nobody gets anywhere with Lin by being sorry. Push back, and be funny about it.
 Lin={
  {"Still pissed?","You done yet?","Seriously?","Get over it.","What now?","How mad?"},
  {"You're still on that?","How long is this one?","You done glaring at me?","Fine. I screwed up. Happy?","Just hit me already.","Want it in writing?"},
  {"You want to yell, yell. I've got a minute.","Okay, I was an idiot. You can stop counting.","I've seen that look before. I lived.","I said it was my fault. I'm not saying it slower.",
   "Is this a today thing or a whole week thing?","You'd have done the same thing. Faster."},
  {"Go ahead, be mad. You're funny when you're mad.","I was wrong, you were right. Frame it.","You're going to forgive me. Let's skip to that part.","You can't stay mad at me. You've tried.",
   "Who else is going to put up with you?","I'd bring flowers, but you'd throw them at me."}},
 Gat={
  {"We cool?","You still mad?","Come on, man.","Wanna hit me?","What'd I do?","You done?"},
  {"You want to shoot something?","Come on, Johnny. We're good.","You mad, or just hungry?","I'll buy the bullets.","Okay, that one was dumb.","You gonna shoot me or not?"},
  {"I screwed up. Let's go break something.","You get one free punch. Not the face.","You've done worse. Before lunch.","Don't get quiet on me. You hate quiet.","That was stupid. Even for me.","I messed up. Next box of shells is on me."},
  {"You're not mad. You're bored. Come on.","I messed up. Quit pouting and grab a gun.","You'd be lost without me, and you know it.","You pick the place, I'll bring the car.","We've been shot at too many times for this.","Hit me, then. Feel better? Let's go."}},
 Dex={
  {"We good?","My fault.","I get it.","You need time?","What'd it cost?","I'll cover it."},
  {"That one was my fault.","What did I mess up?","Tell me what to fix.","Are we good, Dex?","I didn't think it through.","I'll do it right next time."},
  {"I didn't think. You would have.","Tell me what it cost you. I'll cover it.","I should've called first. I know.","You had a plan, and I stepped on it.","I'll stick to the plan next time.","Say what you've got to say. I'm listening."},
  {"You counted on me and I blew it. Count on me again.","I know. You'd have seen it coming.","Go on. You've got a list. Read it to me.","I cost you. I'll earn it back.","You're right, and I hate that you're right.","No excuses, Dex. I'll do better."}},
 Troy={
  {"You good?","My bad.","Smoke?","Hear me out.","Still sore?","Truce?"},
  {"You still mad at me?","I was out of line.","You want to talk about it?","Alright. I had that coming.","I'll back off. Just say so.","Give me another shot."},
  {"I was out of line. You didn't deserve that.","You stuck your neck out for me. I know.","Take your time. I'll be around.","You're allowed to be mad. I'd be mad.","That was a shitty thing to do. I know it.","You want to yell at me or smoke about it?"},
  {"You've covered for me plenty. I should've done the same.","I was an asshole. You can say it.","Have a smoke, cuss me out, and let's move on.","I don't like it when we're not talking.","You looked out for me from day one. I know that.","I messed up, Troy. No jokes."}},
 Aisha={
  {"You mad?","I'm sorry.","Still mad?","Forgive me?","Be nice.","That was rude."},
  {"That was rude of me.","I owe you an apology.","Still not speaking to me?","What's it going to take?","Okay, I deserved that.","Can I start over?"},
  {"I was rude, and you didn't have it coming.","You're talking to me a little bit right now.","I'll listen to the whole speech. Go ahead.","What do I have to bring you? Name it.","I said something stupid. I take it back.","I'm apologizing. That doesn't happen a lot."},
  {"I hurt your feelings. I'm sorry.","You're too good at staying mad. Take a break.","Write a song about it. I'd buy it.","It's too quiet when you're mad at me.","Be as dramatic as you want. I'll wait.","I was wrong. Put that on a shirt."}}}
-- Which one it is now. It stays the same until it has been said.
function T.asking(s,name)
 local r=(s.data.anger or {})[name] or {}
 local list=T.asks[name][s:level(name)]
 return list[1+(require("inner_replay").roll(s,"mad.ask."..name)+(r.said or 0))%#list]
end
local function core() return require("inner_circle") end
local function progress() return require("inner_progress") end
local function clock(s) return s.data.clock or 0 end
-- What so many points are worth from this person.
function T.gain(name,have,amount)
 if amount<=0 then return amount end
 if name=="Lin" then return math.floor(amount*1.2+.5) end
 if name=="Julius" and have<core().threshold[1] then return math.floor(amount*1.5+.5) end
 return amount
end
local function row(s,name,make)
 local all=s.data.anger
 if not all then if not make then return end;all={};s.data.anger=all end
 local r=all[name]
 if not r then if not make then return end;r={n=0,at=clock(s)};all[name]=r end
 -- Time takes it off, one at a time.
 local off=math.max(0,(clock(s)-r.at)//T.heal)
 if off>0 then r.n=math.max(0,r.n-off);r.at=r.at+off*T.heal end
 if r.n<T.warn then r.warned=nil end
 return r
end
function T.weight(s,name) local r=row(s,name);return r and r.n or 0 end
-- Seconds until they talk again, or nil.
function T.mad(s,name)
 local r=(s.data.anger or {})[name]
 local left=r and r.mad and r.mad-clock(s) or 0
 return left>0 and left or nil
end
local function say(s,w,name,what)
 local list=T.words[name][what]
 local words=s.words
 if words and words.turn and words.s==s then local t=words:turn("trust."..what.."."..name,name,list);if t then return t end end
 local said=((s.data.anger or {})[name] or {}).said or 0
 return list[1+(require("inner_replay").roll(s,"trust."..what..name)+said)%#list]
end
-- One letdown. o.points: other points than usual. o.calm: they still talk. o.quiet: no warning about it.
-- Returns the points it cost.
function T.lose(s,name,kind,o)
 o=o or {}
 local k,P,line=T.kinds[kind],progress(),core().threshold
 local r=row(s,name,true)
 local level,have=s:level(name),P.pointsFor(s,name)
 local floor=level>=3 and line[2] or level==2 and line[1] or 0
 if r.n==0 then r.at=clock(s) end
 r.n=math.min(T.limit,r.n+k[1])
 local left=math.max(math.min(have,floor),have-(o.points or k[2]))
 P.set(s,name,left)
 local R=require("inner_rides")
 if k[3]>0 and not o.calm then
  r.mad,r.asked=math.max(r.mad or 0,clock(s)+k[3]),nil
  R.later(s,name,k[3])
  s.data.restKind[name]="sour"
 end
 if r.n>=T.limit and level>1 then
  r.n,r.at,r.warned=0,clock(s),nil
  if level==4 then
   if name=="Lin" then s.data.finale=nil else s.data.finales[name]=nil end
  else P.set(s,name,math.min(left,floor-T.fall)) end
  R.mail(s,name,"trust.drop",say(s,nil,name,"drop"))
 elseif r.n>=T.warn and not r.warned then
  r.warned=true
  if not o.quiet then R.mail(s,name,"trust.warn",say(s,nil,name,"warn")) end
 end
 return have-left
end
-- Something that makes up for it.
function T.ease(s,name,n)
 local r=row(s,name)
 if r then r.n=math.max(0,r.n-n) end
end
-- "Are we good?" The first time it helps.
-- quiet: the player only walked up and said nothing.
function T.ask(s,w,name,face,quiet)
 local r=(s.data.anger or {})[name]
 local left=T.mad(s,name)
 if not left then return end
 local R=require("inner_rides")
 s.face=face or nil
 if not quiet then R.write(s,"Playa","mad.ask",T.asking(s,name),name) end
 r.said=(r.said or 0)+1
 local text=R.write(s,name,"mad."..name,say(s,w,name,r.asked and "still" or "mad"))
 s.face=nil
 if not r.asked then r.asked=true;r.mad=clock(s)+math.ceil(left/2) end
 return text
end
-- Face to face: they say it before the player can say anything.
function T.brush(s,w,name) return T.ask(s,w,name,true,true) end
-- All there is to say to somebody who is mad.
function T.rows(s,w,name,face)
 return {{T.asking(s,name),function() return T.ask(s,w,name,face) end}}
end
-- What they have to say when the player walks up anyway.
function T.hello(s,w,name) return T.mad(s,name) and say(s,w,name,"still") or nil end
function T.standing(s,name)
 if T.mad(s,name) then return "Not talking to you" end
 local n=T.weight(s,name)
 return n>=T.warn and "Losing patience" or n>=1 and "A little annoyed" or "Good"
end
return T
