-- Somebody who came along because the player called them. In a fight they say something now and then: when
-- it starts, when the player is hurt, down or running off, when they are hit, when it is over. Left behind
-- they get home by themselves and write. Shot down they go to the hospital (inner_hospital.lua).
-- Somebody who does not trust the player that far yet can owe them one call.
local P=require("inner_progress")
local H={gap=7,again={low=30,down=20,far=30,hit=40},start=4,long=15}
-- left: they lost each other. dropped: the player ran out on them in the middle of a fight.
H.words={
 Julius={
  fight={"Here they come. Stay by me.","They picked the wrong day. Let's go.","Alright, playa. Don't waste no bullets."},
  low={"You're bleedin'. Get behind somethin'.","Fall back, playa. I got this side.","You ain't no good to me dead. Get down."},
  down={"On your feet. Come on.","Get up. Ain't nobody dyin' today.","Up, playa. I got you covered."},
  far={"Where you goin'? Fight's over here.","Don't you leave me with all of 'em.","Hold up. I ain't that fast no more."},
  hit={"I'm hit. Keep shootin'.","That one got me. I'm still standin'."},
  clear={"That's all of 'em. You in one piece?","Good work. Now let's not be here.","It's quiet. I like quiet."},
  left={"I turned around and you was gone. I made it home.","Guess you had somewhere to be. I'm alright."},
  dropped={"You left me in the middle of that. I won't forget it quick.","I came when you called, and you took off on me."},
  owe={"You did right by me. Call me once, and I'll come, no questions.","I owe you one. You get in a jam, you call me."}},
 Lin={
  fight={"Finally. I was getting bored.","Watch my left. I'll watch yours.","Shoot the closest asshole first."},
  low={"You're leaking. Get behind something.","Hey! Quit bleeding and take cover.","Get your ass down before they finish it."},
  down={"Get up. Get up, get up.","Seriously? On your feet.","You can lie down when we win."},
  far={"Where the fuck are you going?","Hey! I'm still over here!","Wait up. I'm not dying for your cardio."},
  hit={"Ow! Shit. I'm fine.","They got me. Now I'm really pissed."},
  clear={"That's everybody. Nice shooting.","Anybody else? No? Good.","Okay. I needed that."},
  left={"So you just left. Okay. I got home fine.","I looked around and you were gone. Smooth."},
  dropped={"You left me there with people shooting at me. Fuck you.","I showed up for you, and you bailed. I'm not laughing."},
  owe={"You helped me out, so I'll do you one. Call me if it gets ugly.","One free call. If somebody's shooting at you, I'll show up."}},
 Gat={
  fight={"Oh, thank God. I was about to start a hobby.","Dibs on the loud one.","Come on, assholes! I've got all day!"},
  low={"You're full of holes! That's my thing!","Get down, man. I'll make 'em look at me.","Don't die on me. I hate driving home alone."},
  down={"Get up, you're missing it!","Walk it off! Shoot it off! Whatever!","Nap later! Shoot now!"},
  far={"Hey! The shooting's over here!","Don't leave, it's just getting good!","You're running the wrong way!"},
  hit={"Ha! That tickled. No, it didn't.","They shot me! These fuckers shot me!"},
  clear={"That's it? Is that everybody? Damn.","I counted more than you. Don't argue.","Let's go find some more."},
  left={"You missed the end. It was beautiful.","You wandered off. I wandered home. We should do it again."},
  dropped={"You ditched me in the middle of a gunfight? That's cold.","I was having a great time till I noticed you fucking left."},
  owe={"That was fun. Call me once, whenever. I'll bring bullets.","I owe you a massacre. Just call."}},
 Dex={
  fight={"Here we go. Pick one and stay on him.","Don't bunch up. Make 'em split.","Okay, this wasn't the plan. We're good."},
  low={"You're hurt. Fall back, I'll cover.","Get out of the open, man!","Back up and breathe. I've got your side."},
  down={"Up, up. They're gonna rush you.","Get up, man. I can't carry you.","On your feet. Stay low this time."},
  far={"Don't split us up, man!","Where are you going? We're stronger over here.","Slow down. I can't cover you from here."},
  hit={"I'm hit. It's not that bad.","I'm hit! Keep moving!"},
  clear={"That's the last one. Check yourself.","We're clear. Let's move before more show up.","Could've been cleaner. I'll take it."},
  left={"We got split up. I found my own way back.","I lost you back there. No harm done."},
  dropped={"You left me hanging back there. I'm trying not to be mad.","I came out for you, man. Then I'm alone with everybody's guns on me."},
  owe={"You took care of something for me. You need me, call. Once.","I pay my debts. One call, and I'm there."}},
 Troy={
  fight={"Oh, great. Here we go.","Heads down. They've seen us.","Of course they've got guns."},
  low={"You're bleeding all over. Get behind something!","Kid, get down before they drop you!","You look like hell. Take cover!"},
  down={"Come on, kid, get up!","Up! Up! I'm not explaining this to Julius!","Don't do this to me. Get up."},
  far={"Hey! Don't leave me here!","Where are you going? Wait!","Slow down, I can't shoot and run!"},
  hit={"I'm hit! Shit, I'm hit!","That hurt. That really hurt."},
  clear={"Is that it? Tell me that's it.","Okay. Okay. I need a cigarette.","We're alive. Good enough for me."},
  left={"I lost you back there. I'm okay, if you're wondering.","We got separated. I walked. It's fine."},
  dropped={"You left me with all of them. What was I supposed to do?","I thought we were looking out for each other. Guess not."},
  owe={"You helped me out, so I'm good for one. Call me if you need a hand.","I owe you. One call, any time. Try to make it a boring one."}},
 Aisha={
  fight={"I did not dress for this!","Fine. Nobody step on my shoes.","They're shooting at me? At me?"},
  low={"You're bleeding! Get behind something!","Honey, you look terrible. Get down!","Don't you dare die on me. I look awful in black."},
  down={"Get up, honey, get up!","This is no time to lie down!","Up! You're embarrassing both of us!"},
  far={"Excuse me? You're leaving me here?","Wait! These are not running shoes!","Get back here! I can't aim and yell!"},
  hit={"Ow! They shot me! With a bullet!","That's blood. That's my blood!"},
  clear={"Are they done? Good. How's my hair?","Well. I'm never wearing this again.","I was kind of good at that, wasn't I?"},
  left={"You disappeared, so I went home. It took forever.","I turned around for one second and you were gone."},
  dropped={"You left me there. Me. With people shooting.","I came out for you, and you ran. I'll remember that."},
  owe={"You were sweet to me. Call me once and I'll come, heels and all.","I owe you a favor. Don't waste it on something ugly."}},
}
local function Ride() return require("inner_rides") end
local function trust() return require("inner_trust") end
function H.line(s,w,name,kind) return Ride().line(s,w,name,"homie."..kind,H.words[name][kind]) end
-- One look at how it goes. e: hot = somebody is after the player, low = nearly dead, down = knocked over,
-- far = metres to them, hit = they are badly hurt themselves. Returns what there is to talk about, if anything.
function H.watch(t,e,dt)
 t.quiet=math.max(0,(t.quiet or 0)-dt)
 t.since=t.since or {}
 t.on=t.on or {}
 for k,v in pairs(t.since) do t.since[k]=v+dt end
 if e.hot then t.hot,t.cold=(t.hot or 0)+dt,0
 elseif t.hot then
  t.cold=(t.cold or 0)+dt
  -- Over: only a real fight is worth a word.
  if t.cold>=3 then
   local real=t.hot>=H.long and t.told
   t.hot,t.cold,t.told,t.on,t.away=nil,nil,nil,{},nil
   if real and t.quiet<=0 then t.quiet=H.gap;return "clear" end
  end
 end
 if not e.hot then return end
 t.away=e.far>35 and (t.away or 0)+dt or 0
 local now={down=e.down,low=e.low,hit=e.hit,far=t.away>=2}
 local say
 for _,k in ipairs({"down","low","far","hit"}) do
  if not now[k] then t.on[k]=nil
  elseif not t.on[k] and t.quiet<=0 and not say then
   t.on[k]=true
   if (t.since[k] or 1e9)>=H.again[k] or k=="low" or k=="far" then say=k end
  end
 end
 if not say and not t.told and t.hot>=H.start and t.quiet<=0 then t.told=true;say="fight" end
 if say then t.quiet=H.gap;t.since[say]=0;t.told=true;return say end
end
-- The player is gone, and they are not. hot: somebody was still shooting at them.
function H.left(s,w,name,hot)
 Ride().mail(s,name,"homie."..name..".left",H.line(s,w,name,hot and "dropped" or "left"))
 if hot then trust().lose(s,name,"bad",{quiet=true}) end
end
-- Shot down while they were along, on foot or on a ride. The player stays where they are.
function H.fell(s,w,name)
 require("inner_hospital").fell(s,w,name,true)
 trust().lose(s,name,"mild",{quiet=true})
end
-- They owe the player one: a call that brings them, whatever they think of the player otherwise.
function H.owe(s,w,name)
 if s:level(name)>=require("inner_circle").call or H.owed(s,name) then return end
 s.data.owed=s.data.owed or {}
 s.data.owed[name]=true
 Ride().mail(s,name,"homie."..name..".owe",H.line(s,w,name,"owe"),40)
end
function H.trained(s,name) return name=="Aisha" and s.data.duo and s.data.duo.ready==true or false end
function H.owed(s,name) return H.trained(s,name) or (s.data.owed or {})[name]==true end
function H.used(s,name) if s.data.owed then s.data.owed[name]=nil end end
return H
