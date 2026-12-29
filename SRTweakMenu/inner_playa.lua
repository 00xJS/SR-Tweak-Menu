-- What the player says. Levels one to four: almost nothing, a few words, a sentence, open.
-- Row: topic key={question, first choice, second choice}. Each choice means the same at every level.
-- false marks a level where the talk cannot happen.
local Y={lines={
 Julius={
  favor={{false,"You need anything done?","You need anything done, or can I sit down?","I've got time. Is there anything you need done?"},
   {false,"I'll do it.","Yeah, I'll do it.","I got you. I was going out anyway."},
   {false,"Not right now.","Not right now. Maybe later.","I can't right now. Ask me again later."}},
  finale={{false,false,"You ever think about slowing down?",false},
   {false,false,"Yeah. I'll watch the door.",false},
   {false,false,"Ask me later.",false}},
  lin={{"About Lin.","About Lin.","I keep thinking about Lin.","I can't quit thinking about Lin. I figured you'd understand."},
   {"Not your fault.","It wasn't your fault.","It wasn't your fault. She knew what she was doing.","It's not on you. She'd have gone in whether you asked her or not."},
   {"Best driver.","Best driver I ever saw.","She was the best driver I ever rode with.","Best damn driver I ever saw. I keep listening for that engine."}},
 },
 Lin={
  favor={{false,"You need anything?","You need anything done?","You need anything done? I've got the car running."},
   {false,"I'll do it.","Sure, I'll do it.","Yeah, I'll do it. You'd talk me into it anyway."},
   {false,"Not right now.","Not right now. I'm in the middle of something.","I can't right now. Give me a while, okay?"}},
  finale={{false,false,"You ever let anybody drive your car?",false},
   {false,false,"Hand it over.",false},
   {false,false,"Not yet.",false}},
  lin={{false,false,false,false},
   {false,false,false,false},
   {false,false,false,false}},
 },
 Gat={
  favor={{false,"Need anything?","You need anything broken?","What do you need wrecked? I've got time."},
   {false,"I'll do it.","I'll do it. Listen for it.","I'll do it. I was in the mood to break something anyway."},
   {false,"Not right now.","Not right now. Maybe later.","Not right now. I'm still sore from the last one."}},
  finale={{false,false,"Who do you call when it all goes bad?",false},
   {false,false,"Any time. Any night.",false},
   {false,false,"Let me think about it.",false}},
  lin={{"About Lin.","You okay? About Lin.","I want to talk about her. You don't have to.","I keep looking for her car. I figured you might be doing the same."},
   {"She knew.","She knew you cared.","She knew you cared. You weren't exactly subtle.","She knew you cared. You bugged her every single day."},
   {"Tell me something.","Tell me something about her.","Tell me something about her. Something good.","Tell me something about her I don't know. I've got all night."}},
 },
 Dex={
  lin={{"About her.","You hear about Lin?","You heard what happened to Lin, right?","I keep thinking about Lin. I figured you probably were too."},
   {"Not on you.","That ain't on you, Dex.","You couldn't have seen it coming. Nobody did.","You can't plan for everything, man. That one ain't yours to carry."},
   {"I'll call.","I'll call you first. Always.","I'll call before I walk into anything. Deal?","I'll check in every time, alright? You'll get sick of me."}},
  finale={{false,false,"You ever show anybody the whole plan?",false},
   {false,false,"Yeah. Let me see the whole thing.",false},
   {false,false,"Not today, man.",false}},
  favor={{false,"Need anything picked up?","You got something you need picked up?","You've got that tone. What do you need me to get?"},
   {false,"Yeah, I got it.","Sure, I'll handle it.","Alright, I'm on it. You're buying lunch after, though."},
   {false,"Not right now.","I can't do it right now. Ask me later.","Not right now, man. I've got a few things to handle first."}},
 },
 Troy={
  lin={{"About her.","You hear about Lin?","You heard about Lin, right? You always hear first.","It's about Lin. I didn't really know who else to call."},
   {"You okay?","You holding up all right?","You don't look so good. You all right?","You smoke more when it's bad. You all right?"},
   {"Tell me something.","What do you remember about her?","Tell me something about her. Anything.","Tell me a good one about her. One she'd hate us telling."}},
  finale={{false,false,"Is there something you want to tell me?",false},
   {false,false,"That's enough for me.",false},
   {false,false,"What aren't you telling me, Troy?",false}},
  favor={{false,"Need something handled?","You got something you want me to handle?","You look like you want to ask me something. What do you need?"},
   {false,"Yeah, I got it.","Alright, I'll do it.","Fine, I'll do it. But you owe me one, Troy."},
   {false,"Not right now.","Not right now, man.","Not today, Troy. I'm still sore from the last thing."}},
 },
 Aisha={
  favor={{false,"Need me to bring anything?","Can I bring you anything?","Can I bring you anything? I'm out here anyway."},
   {false,"I'll do it.","I'll do it. I'll keep my eyes open.","I'll do it. I'm all over this city anyway."},
   {false,"Not right now.","Not right now. Maybe later.","Not right now. I've got my hands full. Ask me later."}},
  finale={{false,false,"Who gets to hear the new songs?",false},
   {false,false,"I'd be honored.",false},
   {false,false,"Save it for me.",false}},
  lin={{"About Lin.","You heard? About Lin.","I don't know who else to talk to about her.","I didn't know who to call about her. You were the first I thought of."},
   {"How's Johnny?","How's Johnny holding up?","How's Johnny doing? He won't tell me.","How's Johnny really doing? He told me he's fine, so I know he isn't."},
   {"Sing for her.","Sing something for her.","Would you sing something for her?","Would you sing something for her? I'd like to hear it."}},
 },
}}
-- Short replies outside the topics, levels one to four.
Y.small={
 ["which"]={"Which one?","Which one?","Which one? I've had a few.","Which one? I've had a few this month."},
 ["wreck"]={"Wrecked it.","Wrecked it. Don't ask.","Wrecked it. Long story.","Wrecked it. It wasn't my fault. Mostly."},
 ["ride"]={"Need a ride?","Why, you need a ride?","You need a ride, or do you just want one?","If you want a ride, just say so. I'm not busy."},
 ["details"]={"Doing what?","What do you have in mind?","Depends. What did you have in mind?","Tell me what we're doing first. I know you."},
 ["accept"]={"I'll be there.","On my way. Don't move.","I'm on my way. Don't go anywhere.","I'm on my way. Don't leave without me."},
 -- The same yes to somebody standing right there.
 ["accept_here"]={"Come on.","Alright, come on. I'll drive.","Come on, I'll drive.","Come on. You pick the station, I'll drive."},
 -- They feel like something on the way (inner_wish.lua).
 ["wish_yes"]={"Alright.","Sure. Let's go.","Yeah, let's do it.","Yeah, let's do it. I could use that, too."},
 ["wish_no"]={"Not now.","Not today.","Not today. Maybe next time.","Not today, I'm beat. Next time, for real."},
 -- Lin's two car jobs (inner_theft.lua).
 ["theft_ask"]={"You wanted me?","You said you had something?","You said there's a job. What is it?","You said there's a job, and I came running. What are we stealing?"},
 ["theft_yes"]={"I'll get it.","Alright. I'll go get it.","Alright. I'll bring it in one piece.","Consider it yours. I'll have it there before your coffee gets cold."},
 ["theft_no"]={"I can't.","I can't do that now.","I can't do that right now. Hold on to it.","I can't right now, and I hate telling you no. Hold on to it for me."},
 ["theft_off"]={"Forget the car.","I'm not getting that car.","I have to let that car go. Sorry.","I have to let that car go. Sorry. I know you had your heart set on it."},
 ["theft_again"]={"Need another car?","You need any more cars?","You need another car? I'd do that again.","You need another car? I had fun with that, and I don't say that a lot."},
 -- Asked on the phone to come along: a friend, and somebody who owes the player one.
 ["call_come"]={"Come out.","You want to roll with me?","You want to come roll with me?","Come roll with me. I've got the car."},
 ["rim_ask"]={"Rim Jobs?","What's this about Rim Jobs?","You said there was a guy at Rim Jobs.","You said there was a guy at Rim Jobs. What did he do to you?"},
 ["call_backup"]={"Need backup.","I need you out here.","I could use you out here.","I need you out here. Bring a gun."},
 ["call_owed"]={"You owe me.","You said you owe me one.","You owe me one. I need it now.","You owe me one. I'm calling it in."},
 ["fetch"]={"On my way.","Sit tight. I'm coming.","Sit tight. I'm coming to get you.","I'm coming to get you. Try to stay out of trouble till then."},
 ["nofetch"]={"I can't.","Can't. Get a cab.","I can't right now. Can you get a cab?","I can't get there right now. I'm sorry. I'll make it up to you."},
 ["later"]={"Another time.","Not now. Another time.","Not right now. Ask me later.","Not right now, but I'm good for it. Ask me again."},
 -- Bailing out: by phone, and in the car. And somebody is waiting while they stand in front of another one.
 ["calloff"]={"Can't make it.","Something came up. Another time.","Something came up. I'll make it up to you.","I've got to bail on this one. I owe you."},
 ["letout"]={"I'm stopping here.","Hop out here. Sorry.","I've got to let you out here. Sorry.","I've got to let you out here. I owe you one."},
 ["scrap"]={"Forget it.","Forget it. Let's go.","This isn't working. Let's go.","This isn't working. Let's go before it gets worse."},
 ["busy"]={"Later.","I'll be back.","Somebody's waiting on me. I'll be back.","Somebody's waiting on me. I'll come find you after."},
 -- Asking what there is to do in the city.
 -- Work for the crew (inner_tasks.lua): asked for, cut in on, and called off.
 ["task_ask"]={"Need a hand?","You got something for me?","You got something for me and the crew?","Got something for me? I'll bring the crew if you want it loud."},
 ["task_cut"]={"I'll do it.","Hold on. I'll take that.","Hold on, let me handle that one.","Hold on, let me handle that one. They can ride with me."},
 ["task_off"]={"That's off.","I can't do that job.","I'm not gonna get that job done.","I'm not gonna get that job done. Better you hear it from me."},
 -- Three of them out together (inner_outing.lua).
 ["out_ask"]={"Any plans?","You doing anything tonight?","You doing anything? I've got a car.","You doing anything? I've got a car and nowhere to be."},
 ["out_yes"]={"I'm in.","Sure. I'll drive.","I'm in. I'll get the car.","I'm in. You never have to ask me twice."},
 ["out_no"]={"Not now.","Not right now. Sorry.","I can't right now. Another time.","I can't right now. Hold that thought, I mean it."},
 ["out_off"]={"I'm out.","I have to bail.","I have to cut this short. Sorry.","I have to cut this short. I'm sorry, I'll make it up to you."},
 ["next_ask"]={"What's next?","What are we doing next?","Where do you need me next?","Where do you need me? I'm ready."},
 -- Work is a talk of its own (inner_contacts.lua): into it, out of it, and what the job is.
 ["work_talk"]={"Any work?","Let's talk about work.","I came to work. What have you got?","I came to work. What have you got for me?"},
 ["work_back"]={"Something else.","Let's talk about something else.","Enough about work.","Enough about work. How are you holding up?"},
 ["job_more"]={"Meaning what?","What is it, exactly?","What do I have to do?","What do I have to do? All of it."},
 ["work_ask"]={"Got any work?","Anybody paying out there?","You know anybody who's paying right now?","I could use some money. You know anybody who's paying right now?"},
 ["work_yes"]={"I'm on it.","I'll go check it out.","I'll go take a look at it.","I'll go take a look. I'll let you know."},
 ["work_else"]={"What else?","Got anything else?","What else have you got?","That's one. What else have you got?"},
 ["work_drop"]={"Never mind.","I'll pass on that one.","I'm gonna pass on that one.","I'm gonna pass on that one. I don't like the sound of it."},
 -- Somebody is mad and does not want to talk (inner_trust.lua).
 ["mad_ask"]={"We good?","Are we good?","Are we good? I know I messed up.","Are we good? I messed up, and I don't want to leave it like that."},
 ["quiet"]={"...","...","...","..."},
 ["talk"]={"Where to?","So where are we going?","Where are we headed?","Where are we headed? I'm in no hurry, so make it good."},
 ["reassure"]={"I'm fine.","I'm all right. Mostly.","I'm all right. I've had worse.","I'm all right. I've had worse, and you've seen most of it."},
 ["rim_ask"]={"Free?","Free? What's the catch?","Free? Nobody does anything for free.","Free? Nobody in this town does anything for free. What's the catch?"},
 ["rim_accept"]={"Where?","I'll find a car.","I'll bring something worth fixing.","I'll bring him something nice. Tell him to be ready."},
 ["AISHA_DFM.wma.1"]={"Loved it.","Loved it. Don't tell anybody.","Loved it. I played it twice.","I loved it. I sat in the car till it was over."},
 ["AISHA_DFM.wma.2"]={"Bit much.","It's a little much.","It's a little much for me.","Honestly? It's a little much for me. You sound great, though."},
 ["aisha_bouncelikemycheck.wma.1"]={"Hits hard.","Hits hard. Lost a mirror.","Hits hard. My mirrors shake.","It hits hard. My mirrors shake the whole way through."},
 ["aisha_bouncelikemycheck.wma.2"]={"Too loud.","Too much bass for me.","Too much bass. I couldn't hear a thing.","It's too much bass for me. I couldn't hear anything after."},
 ["aisha_leavetheho.wma.1"]={"He deserved it.","He had that coming.","He had it coming.","He had it coming. I'd have been a lot less nice."},
 ["aisha_leavetheho.wma.2"]={"A little.","A little mean. I liked it.","A little mean. I still liked it.","A little mean, yeah. I felt bad for him. I still liked it."},
 ["song_later"]={"Not yet.","Haven't played it yet.","I haven't played it yet.","I haven't played it yet. I'll tell you as soon as I do."},
}
-- The same thing, said to one of them in particular: nobody talks to Julius the way they talk to Gat (2.6.183).
Y.own={
 Julius={
  job_more={"What's the job?","What do you need done?","What am I walking into?","Talk to me, Julius. What's the play?"},
  details={"What for?","Where are we going?","Where are we headed, Julius?","Sure. Where are we headed, boss man?"},
  call_come={"Come out, Julius.","You got time to ride?","Come roll with me, Julius.","Come roll with me. Do you some good."}},
 Gat={
  job_more={"Doing what?","What are we breaking?","What are we breaking, and who's mad about it?","Skip to the good part. Who are we hitting?"},
  details={"What for?","Who's getting shot?","Do I need a gun for this?","Do I need one gun for this, or all of them?"},
  call_come={"You up?","You want to roll?","Come roll with me, Johnny.","Get out here. Bring something loud."}},
 Dex={
  job_more={"What's the plan?","What's the plan, Dex?","Walk me through it. Short version.","Give me the short version. I know there's a long one."},
  details={"What for?","You got a plan?","You got a plan, or just a ride?","You've always got a plan. What is it?"},
  call_come={"You free?","You free to roll?","Take a break. Come roll with me.","Put the map down. Come roll with me."}},
 Troy={
  job_more={"Such as?","What kind of thing?","What is it, Troy? Straight up.","Just tell me, Troy. I won't say no."},
  details={"What's up?","What's going on?","Everything alright? What's going on?","You okay, Troy? What do you need?"},
  call_come={"You busy?","You want to ride along?","Come ride with me, Troy.","Come ride with me. You can smoke in the car."}},
 Aisha={
  job_more={"What is it?","What do you need?","What do you need me to do?","Tell me what you need, and it's yours."},
  details={"To do what?","What did you have in mind?","Are we hiding, or going out?","Are we hiding tonight, or going out?"},
  call_come={"Want company?","Want to get out tonight?","Let me take you out for a while.","Come ride with me. Nobody'll see you."}},
 Lin={
  job_more={"My part?","So what do I do?","What's my part in this?","What's my part, and how much trouble is it?"},
  details={"To do what?","What are we doing?","Is this a drive or a job?","Is this a drive, or am I stealing something?"},
  call_come={"You working?","Want to go for a drive?","Come out for a drive with me.","Come out. I need somebody to yell at my driving."}},
}
function Y.say(key,level,name) return ((Y.own[name] or {})[key] or Y.small[key])[level or 1] end
function Y.voice(name,t,level)
 local row=(Y.lines[name] or {})[t[1]]
 if not row then return t end
 local out={}
 for k,v in pairs(t) do out[k]=v end
 out[2]=row[1][level] or t[2]
 for i=1,2 do
  local c={}
  for k,v in pairs(t[4+i]) do c[k]=v end
  c[1]=row[1+i][level] or c[1]
  out[4+i]=c
 end
 return out
end
return Y
