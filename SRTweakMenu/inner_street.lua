local M={}
local street={
 Julius={"Walk with me a minute, playa.","Keep an eye on that corner while we talk.","I got a minute, playa. What's on your mind?"},
 Gat={"Walk and talk. My legs still work.","You following me or we going somewhere?","You wanna walk, or you just gonna stare at my ass?"},
 Troy={"Give me a minute. I was headed up the street.","You headed my way?","Hey, man. I could use the company."},
 Dex={"Hold up. Let that car pass first.","I was just getting some air. What's up?","Got a minute before I cross. What's up?"},
 Aisha={"Come on, baby. Keep up.","Let's get out of the street first.","Talk low. Folks got ears out here."},
 Lin={"Watch the curb. People take that turn wide.","You walking too? Damn, we're slipping.","Keep up. I wanna see what's under that hood."}}
local close={
 Julius={"Use your voice, playa.","Look up when you talk to me.","You got something to say?","I can hear you fine.","You saving your breath?","You pay by the word in person too?","Come on, I got time.","Don't be shy with me.","You know you can tell me anything.","All this time and I still gotta read your mind?","Put that away. I wanna hear you say it.","You know, I used to think you couldn't talk."},
 Lin={"I'm right here.","You shy or what?","Eyes up, rookie.","I heard the keys click.","What, my face scare you?","I'm closer than the phone.","You can talk to me, you know.","Look up. Hi.","I like hearing your voice better.","You know how much I hate typing on this thing.","You know I can read over your shoulder, right?","Come here, dummy. Tell me."},
 Gat={"Dude. Right here.","You fucking serious?","Turn around, genius.","You break your jaw?","Just spit it out.","You gonna call me to tell me you sent that?","I can see what you're typing.","You shy now?","I swear I heard you talk once.","You want me to pass you a note back?","Blink twice if you're buying lunch.","Man, I love you, but that's fucking lazy."},
 Dex={"Look up.","I can hear you.","Say it. Save the minutes.","You writing receipts now?","That's a long way to send it.","You want that in writing?","Man, I can see your screen.","You pay by the letter. I'm three feet away.","Come on, I'm listening.","Should I have my people call yours?","You want me to sign for that?","All right. Put it down. What's really up?"},
 Aisha={"Baby, I'm right here.","Look at me a second.","You lose your voice?","I don't bite.","Too shy to say it?","Don't make me find my purse.","Come here. Say it in my ear.","You know I like your voice.","I can hear you just fine, honey.","Let me guess. A love letter?","You want me to sing it back?","All that typing and you could've just whispered."},
 Troy={"Hey. Over here.","You need something? Just ask.","I'm two steps away.","Bad time to get shy.","You can tell me, man.","I left my phone in my coat.","I'm listening. Take your time.","You know I hate those little keys.","Hey, save a couple cents.","You want me to text back or can I just nod?","You could've just nudged me.","Come on. Since when do we need a phone?"}}
function M.near(w,name)
 return w and w.close and (w.close[name] or 99)<=3.65 and not (w.blockedTalk or {})[name]
end
function M.turn(s,id,list)
 local r=s.data.rotations or {};s.data.rotations=r
 local k="street."..id
 r[k]=(r[k] or math.random(#list))+1
 return list[1+r[k]%#list]
end
function M.shy(s,name)
 local t=close[name];if not t then return end
 local j=(s:level(name)-1)*3
 return M.turn(s,name..j,{t[j+1],t[j+2],t[j+3]})
end
function M.outside(h)
 if street[h.name] then h.side=(h.side or math.random(3))%3+1;return street[h.name][h.side] end
end
function M.route(s,w,first)
 for i=first,#s.data.history do
  local m=s.data.history[i]
  if not m.archived and not m.read and (not m.channel or m.channel=="sms") and M.near(w,m.who) then
   m.channel,m.read,m.spokenNow="in person",true,true
  end
 end
end
function M.price(s,w)
 local d=s.data
 if not ((w.past or {}).wr09 or (w.finished or {}).wr09) then return end
 if not d.priceAt then d.priceAt=d.clock or 0 end
 if not w.paused and not w.recovering and not s.task and not d.priceNote and (d.clock or 0)-d.priceAt>=1800 and s.phase=="idle" and w.free and not w.forced and not s.result and not w.phone and require("inner_progress").allowed(s,w,"Gat") then
  local lines={"Lin would've kicked my ass for sitting around this long. You doing anything?","I went out for a drive. Kept hearing her tell me to shift. First time I laughed in a while.","I miss her. Know what she'd say if she saw me like this? Get in the fucking car, Johnny."}
  local text=M.turn(s,"price",lines)
  d.priceNote=true
  table.insert(d.history,{who="Gat",id="price.gat",text=text,channel="sms"})
 end
end
local wheels={
 Lin={
 {"Find a car. Then call me.","You came to pick me up on foot?","Come back with four wheels.","Make sure it starts before you wave me over.","I'm not pushing. Check the gas."},
 {"See that lot up the street? Start there.","Bring a stick if you know how to use one.","No vans. I wanna feel the road.","Listen to the motor before you take it.","Leave the one with the flat where it is."},
 {"Get us something quick. I got a shortcut to show you.","Find us a car. I'll keep an eye out.","You pick. I won't say a word till we hit second.","If you find a Voxel, I get a turn.","Don't go getting shot over a set of wheels, okay?"},
 {"Come get me in something ugly. Let's embarrass somebody.","You get the car. I'll bring that tape you like.","Go ahead. I can wait. Just come back in one piece.","Find something with a good heater. You always leave my window down.","You know what I like. Surprise me anyway."}},
 Gat={
 {"Steal one.","You expect me to carry you?","What happened to the car?","We ain't taking the bus.","Get a set of wheels. I'll be here."},
 {"Get something fast. In case we gotta leave in a hurry.","Try the next block. People leave the keys in 'em.","Anything but a fucking minivan.","Bring one with a trunk. Just in case.","You want me to stick my thumb out?"},
 {"Grab whatever. I wanna see you parallel park that shit.","Find a convertible. I got nice hair today.","Make it a two-door. I'm not sitting in back again.","Get a car. I'll get us something to eat.","Pick one without a guy asleep in it this time."},
 {"Take your time. I just lit one.","If you bring a hearse I'm driving. Always wanted to do that.","You find a ride, I got gas money. Probably.","Bring the loudest thing on the block. Fuck the neighbors.","Go on. I'll tell everybody you parked around the corner."}},
 Dex={
 {"Find a sedan.","Pick something common.","Check the plates first.","Get a car with a full tank.","We're not doing this on foot."},
 {"Stay away from anything with a busted light.","Gray's good. Nobody remembers gray.","You see two of the same car, take the cleaner one.","Find us a four-door. I need room.","Get one that doesn't pull to the left."},
 {"Grab a cab. Hell, we might even make money.","You get us a ride. I'll see who's still around.","Take your pick. Just tell me the color before you pull up.","Check the back seat. I hate surprises.","Go get a car. I'll work out how to get us there."},
 {"I know you want the red one. At least lose the plates.","I'm gonna start keeping a spare set of keys just for you.","Bring something decent. I'll spring for a wash.","I'll give you five bucks if you get here without a siren.","Get the car. If anybody asks, we walked."}},
 Troy={
 {"I'll wait here. Go find one.","Try the next block.","Get something quiet.","A sedan'll do.","I'd rather drive than walk."},
 {"See if you can get one with a radio.","Take a minute and check the tires.","Find one with a window that rolls down.","Don't pull up with cops behind you.","Go get us a car. I'm gonna grab a pack."},
 {"Get a car. I'll save you a smoke.","I'll watch the corner. You find us a ride.","Call when you pull up. I'll come out.","I got time. Don't grab the first thing you see.","Get us something with a cup holder. This coffee's hot."},
 {"I could use a walk. Just not that long a walk.","You know what, find a car and we'll take the long way.","Bring something comfortable. I got a feeling we'll be out awhile.","Go easy out there. I'm not going anywhere.","I'll buy gas if you promise to let me pick the station."}},
 Julius={
 {"Go get us a ride, playa.","Bring a car around.","Leave the neighbors' cars alone.","Find us some wheels.","We got a long way to walk. Go get a car."},
 {"Get something that'll make the trip.","You know where to find one. Go on.","Bring it around front when you're ready.","Don't bring trouble back here with that car.","Go find a car. I got a call to make."},
 {"You handle the ride. I'll take care of the rest.","Find us something with room to stretch out.","Take your time, playa. We got a minute.","I'll put some gas in it. You just get it here.","Go on ahead. Give me a shout when you're outside."},
 {"Get something nice for a change. We earned it.","I trust your taste in cars. Your taste in music's another story.","You drive. I wanna see how the Row looks from the other side.","Get a car and save me the front seat, will you?","Go find a ride. I got a story for you on the way."}},
 Aisha={
 {"Baby, I wore heels.","You want me to walk all that way?","Get a car first, honey.","I'll wait till you pull up.","Find a ride. I'm staying put."},
 {"Get one with air. I just did my hair.","Tell me you at least know where to get a car.","Find something I can get into without climbing.","Bring a car with tinted windows.","I'll get my bag. You get the car."},
 {"You find the car, I'll find us a tape.","No leather seats in this heat, baby. Please.","Get a car and give me two minutes with a mirror.","Find something with a little bass in it.","Let me know when you're outside. I'll be ready."},
 {"I'll forgive you if there's a cold drink in the car.","Go find a ride. I might even let you sing this time.","You bring a convertible and I'm stealing your hat.","Get us a car. I've got something I want you to hear.","I'm telling everybody you sent a limo. Don't make me a liar."}}}
function M.wheels(s,name)
 local l=s:level(name)
 return M.turn(s,"wheels"..name..l,wheels[name][l])
end
return M
