-- Why somebody can't, in their own words. Each kind is there for somebody they hardly know and for a friend.
-- here: they are at the church, go and see them. away: not now. full: the player has a full crew already.
-- After an outing they want a break, and it depends on what is left to do in the city: work (missions), hoods (only
-- strongholds), rest (nothing left). letout: put out of the car early. scrap: a job given up halfway. busy: the player stands in front of them with somebody else waiting.
local M={}
M.lines={
 Julius={
  here={{"I'm at the church. Where else would I be?","Church. Walk in like everybody else.","I'm right here at the church. You got legs."},
   {"At the church, same as always. Come on by.","I'm home. Well, church. Same thing by now.","Come by the church. I could use the company."}},
  away={{"Can't get loose right now.","Not this minute. I'm in the middle of somethin'.","I'm tied up. Try me again."},
   {"I would if I could. Give me a while.","Not right now. And you know I don't say that to get out of nothin'.","I got my hands full. Ask me again later."}},
  full={{"You already got a full ride. Where am I gon' sit?","Drop some of them off first.","That's enough people for one car."},
   {"Count your heads. You ain't got a seat for me.","I'm too old to sit on somebody's lap. Make some room.","You rollin' deep already. Call me when it's just you."}},
  work={{"We just got back. Folks out there still wearin' the wrong colors. Go handle that.","You forget we got a city to take back? Put some work in, then call me.",
    "Ridin' around don't move nobody off a corner. Go see what needs doin'."},
   {"I like ridin' with you. I'd like it more with this city cleaned up. Get back to work.","We just did this. Somebody's got somethin' real for you to do. Go see 'em.",
    "You know what I'm gon' say. There's work left. Go do it, and I'll ride all night."}},
  hoods={{"Their bosses are gone, but they still sittin' on strongholds. Go clear one.","The big names are down. Their strongholds ain't. Start there.",
    "You still got strongholds to hit. Then we'll talk about ridin'."},
   {"You ran their bosses out. Now run 'em out of them strongholds, too.","Somebody's still flyin' the wrong flag in a stronghold out there. We'll ride after.",
    "I ain't tellin' you how to do it no more. I'm just tellin' you there's strongholds left."}},
  rest={{"We was just out. Let me sit a while.","Give an old man a minute to get his knees back.","Later. I just got comfortable."},
   {"You gon' wear me out. Give it a while.","I enjoyed that last one. Let me enjoy it some more.","Not yet. I got to act like I run somethin' around here."}},
  letout={{"Here? Alright. I know my way home.","This'll do. I been walkin' these streets longer than you been drivin' 'em.","Alright, then. Go handle your business."},
   {"You puttin' me out? Alright. I'll remember that one.","Go on. I'll walk. Folks like it when I walk.","Right here's fine. We'll finish this ride another day."}},
  scrap={{"Then we're done. Don't start what you can't finish.","Alright. We'll do it when you're ready to do it right.","Call it, then. Ain't no shame in walkin' away early."},
   {"Your call, playa. I'd rather lose the job than lose you.","Alright, leave it. It'll be here tomorrow.","Smart to know when. Let's go."}},
  busy={{"You got somebody waitin' on you. Don't stand here with me.","Finish what you started. I'll be here.","One thing at a time."},
   {"Go on, don't keep 'em waitin'. I'll hold the place down.","You got people out there countin' on you. Go.","Handle that first. I ain't goin' nowhere."}}},
 Gat={
  here={{"I'm at the church. Come get me, I'm bored.","Church. Look for the guy with all the guns.","I'm at the church. Not praying."},
   {"At the church, polishing stuff that kills people. Come by.","Church. Get over here before I start redecorating.","Same place as always. The church. Bring food or don't bother. Okay, bother."}},
  away={{"Can't right now. Don't ask. No, ask later.","Nope. Busy. Try me again.","Not now. I'm in the middle of something loud."},
   {"I'd drop everything for you, but I just picked it up.","Not right now, man. It's killing me too.","Give me a while. I'm worth the wait. Ask anybody."}},
  full={{"You got a full car. What am I gonna do, hold on to the roof?","Lose somebody and I'm in.","No seat, no Gat."},
   {"You filled the car without me? That hurts.","Kick one of 'em out. Slow down first. Or don't.","I ain't riding in the trunk. I've seen what goes in there."}},
  work={{"We just did that. Ain't there some asshole out there who needs shooting? Go shoot him.","Go do something. We've still got a war on, you know.",
    "There's guys out there in the wrong shirt right now. Go talk to 'em about it."},
   {"There's a gang war on, and you wanna go cruising again? I love you. Go to work.","Next time you call me, have somebody for us to shoot at.",
    "Go knock somebody's teeth out first. Then we ride to celebrate."}},
  hoods={{"There's strongholds left. I can smell 'em from here.","Go hit a stronghold. That's better than a drive.","Some of those pricks are still holed up out there. Go knock."},
   {"You know there's strongholds left, right? Full of people? Who can be shot?","I'd trade ten rides for one good stronghold. Go get one.",
    "Their bosses are gone and they're still sitting in there. That's sad. Go help 'em."}},
  rest={{"We just went. Let my ears stop ringing.","Later. I pulled something laughing.","Not yet. I'm on a break from you."},
   {"Again? I created a monster. Give me a while.","Later, man. I gotta let the good one sink in.","You can't have me every hour. People would talk."}},
  letout={{"Here? There's nothing here. Whatever, I'll find something.","You're kicking me out? Fine. Slow down first.","Sure, right here. I'll walk it off."},
   {"You're dumping me on the curb? I've had breakups go nicer.","Fine. Somebody around here's gonna have a real bad night now.","Alright, alright. You owe me the other half of this ride."}},
  scrap={{"What? We were just getting to the good part.","You're calling it? I still got bullets.","Fine. Boring, but fine."},
   {"Aw, come on. Ten more minutes. No? Shit.","I'm gonna pretend you didn't say that. Okay, I heard it. Fine.","You're lucky I like you. We're going back for this one."}},
  busy={{"You got somebody waiting. What are you doing in front of me?","Finish that one first. I don't share.","One of us at a time. I know, it's hard to pick."},
   {"Don't keep 'em waiting, or I'll have to hear about it.","Go do your thing. Come back with a story.","You're on somebody else's clock. Get out of here."}}},
 Dex={
  here={{"I'm at the church. Come by if it's important.","Church. I'm working, but I'm there.","I'm at the church. You don't need to call ahead."},
   {"I'm at the church, man. Come by, I could use a break.","Where I always am. The church. Somebody has to be.","Church. Walk in, and act like you've got bad news so I can leave."}},
  away={{"Can't get away right now.","This is a bad time. Try me in a while.","Not now. I'm in the middle of three things."},
   {"I can't swing it right now. I'd tell you if I could.","Bad timing, man. Ask me again later.","Not now. If I drop this, I'm the one who picks it up."}},
  full={{"You're already full. I counted.","There's no seat for me. Do the math.","Free up a spot, then ask me."},
   {"You've got a full car, man. That's a lot of people to get noticed with.","No room. And I'm not sitting in the middle.","Drop one of them off and I'm there."}},
  work={{"We just did that. There's work on the table. Take some.","There's a job waiting on you. That comes first.","Get something done first. Then we can drive around."},
   {"I'd love to, but we've still got a city to take, and I've got a list. You're on it.","One more job first. That's always the deal.",
    "You and I both know there's something you should be doing. Go do it."}},
  hoods={{"There are strongholds left. That's where I'd be, if I were you.","We've got the streets. We don't have all the strongholds. Fix that.","Take one more stronghold off them. Then call me."},
   {"Every stronghold they keep is a place they can come back from. Go close one.","Strongholds first, man. Loose ends make me itch.","You did the hard part. Don't leave strongholds sitting there."}},
  rest={{"I just got back. Give me some time.","Too soon. I've got to catch up on what I missed.","Later. I was out all that time and the work didn't stop."},
   {"Give me a while, man. I'm still catching up from the last one.","Soon. I've got to look busy for a bit first.","If I go again now, nothing gets done. Later."}},
  letout={{"Here's fine. I'll make a call.","Alright. Next time tell me before I clear my night.","Okay. Watch who's behind you when you pull off."},
   {"Here? I had this whole thing timed, man. Alright.","It's cool. I've got a guy ten minutes from anywhere.","Go ahead. I'll take a different way back anyway."}},
  scrap={{"Then we stop now, before it costs us. Good.","Alright. I'll see what I can still use.","Fine. A bad plan's cheaper when you quit early."},
   {"No, you're right. If it feels off, it's off.","Alright, man. I'll rework it. I was going to anyway.","Call it. I'd rather be broke than on the news."}},
  busy={{"You've got somebody waiting. Finish that.","One thing at a time. That's how people stay alive.","You're in the middle of something. I can tell."},
   {"Go handle that, man. We'll talk after.","Don't leave somebody hanging to come talk to me.","You're double-booked. I know the look."}}},
 Troy={
  here={{"I'm at the church. You know, around.","Church. Come by if you want.","At the church, trying to quit smoking. Not today, but trying."},
   {"I'm at the church, kid. Come on by.","Church. I'm not going anywhere. That's the plan, anyway.","At the church. Come keep me company."}},
  away={{"I can't right now, man. Sorry.","Not a great time. Can we do it later?","I can't get out of this one. Try me later."},
   {"Can't, kid. I'd rather, believe me.","Not right now. It's a whole thing. Later, okay?","Bad time. I'll make it up to you."}},
  full={{"You're kind of full already, aren't you?","Where would I sit?","There's no room. It's fine. I'm used to it."},
   {"Kid, you've got a full car. I'll sit this one out.","Drop somebody off and I'm yours.","That's too many people and one ashtray."}},
  work={{"We just got back. Don't you have something to do for Julius?","Shouldn't you be, you know, working? They'll ask me where you were.","There's still a lot left to do out there. You should probably do it."},
   {"Kid, there's still a war going on. Go take care of that first.","I'd go again, but somebody's gonna ask why nothing's getting done.","Get a job out of the way first. Then I won't feel so bad about it."}},
  hoods={{"There's still strongholds out there. Somebody should, uh. You should.","Weren't there some strongholds left?","Take care of a stronghold first, maybe?"},
   {"The strongholds are still there, kid. They make me nervous. More nervous.","Clean out one more stronghold and I'll ride as long as you want.","You got this far. Don't stop with strongholds left."}},
  rest={{"We just did. Let me have a smoke first.","Maybe later. My legs are still shaking. In a good way.","Not so soon, okay?"},
   {"Give me a while, kid. I'm not twenty.","Let me get one cigarette down. Or four.","Later. If I have too much fun, I get suspicious."}},
  letout={{"Oh. Here? Sure, okay.","That's fine. I could use the walk. And a smoke.","No problem, man. I'll get back."},
   {"You're leaving me here, kid? Okay. If I'm dead tomorrow, you know why.","It's fine. I've been dropped off in worse places.","Go on, kid. I'll grab a cab and complain to the driver."}},
  scrap={{"Yeah? Okay. I'm not gonna argue.","Good. I mean, too bad. Let's go.","Okay. Nobody got hurt, so that's a win."},
   {"You sure? Because I was sure ten minutes ago.","Kid, that's the smartest thing anybody's said all day.","Fine by me. My heart's going like a drum solo."}},
  busy={{"Isn't somebody waiting for you?","You should probably finish that first.","Go ahead. I'm just standing here."},
   {"Go on, kid. Don't keep people waiting because of me.","You've got something going on already. I'll be around.","One crisis at a time. Trust me."}}},
 Aisha={
  here={{"I'm at the church, being dead. Come in.","At the church. Come in, and wipe your feet.","You know where they keep me. The church."},
   {"At the church, and I'm bored. Come be quiet at me.","Church. Dead women don't get out much.","Where do you think? Church. Come by."}},
  away={{"Not now. I'm not dressed for it.","I can't. Ask me later.","It's not a good time to be seen."},
   {"I want to. I can't. Ask me again in a while.","Not right now, and I hate saying it.","Later. I promise I'll still look good."}},
  full={{"That car is full. I don't squeeze.","You've got a crowd. I need room.","I don't share a back seat."},
   {"You've already got a full house. I like a smaller room.","Make space for me and I'll come.","No seat for me? After everything?"}},
  work={{"We just went. Don't you have a war to win?","Go be useful first. Then be fun.","Shouldn't you be out scaring somebody?"},
   {"As much as I like you, there's still a gang war out there. Go end it.","Go work. I like you better when you've earned it.","Do something brave first. Then come tell me about it."}},
  hoods={{"I hear there are strongholds left. Go do something about that.","There's still somebody sitting in a stronghold. That's rude.","Strongholds first. Me second. Just this once."},
   {"Clear out what's left of those strongholds. I'd like to sleep at night.","You finish songs, don't you? Then finish the strongholds.","A few strongholds left, and you want to go for a drive. I'm flattered. Go."}},
  rest={{"I was just out. Let people miss me.","Not yet. I need my beauty rest. It's a joke. Laugh.","Too soon. I don't do encores on demand."},
   {"Give it a little while. I want to look forward to it.","Soon. I just got my hair back where it goes.","You're going to spoil me. Later."}},
  letout={{"Here? In these shoes?","Fine. Nobody look at me.","All right. I'll find my own way. I always do."},
   {"You're leaving a dead woman on a street corner? Classy.","Go. I'll put my hood up and hate you quietly.","You owe me a ride and an apology. In that order."}},
  scrap={{"You could have said that before I got nervous.","Fine. I'll find somebody with more nerve.","All right. Pretend I never asked."},
   {"Okay. I'm annoyed, but I'm alive. Well, you know.","No, it's fine. I'll sigh about it later.","Good. I had a bad feeling. I just wanted you to say it first."}},
  busy={{"Somebody's waiting on you. I don't share attention.","You're in the middle of something. I can wait. Barely.","Finish with them first."},
   {"Go on. Don't keep people waiting for me. Well, not today.","You've got a date already. Go, I'm not jealous.","Come back when I'm the only thing on your schedule."}}},
 Lin={
  here={{"I'm at the church. Behind it. I don't do the inside.","Out back at the church. Don't honk.","Church, around the back."},
   {"Behind the church. Come on already.","Out back at the church. Hurry up, I'm bored.","Where I always am when I'm not lying to people. Behind the church."}},
  away={{"Not now. I'm being somebody else.","Can't get away. Stop asking for a while.","No. Bad time."},
   {"Can't. I'm smiling at an idiot right now. Later.","Not now. I'd come if I could, so don't get all sad.","Really bad time. Later."}},
  full={{"Your car's full. I'm not sitting on anybody.","Too many people. No.","What am I supposed to do, run next to it?"},
   {"You've got a full car, and nobody in it can drive like me. Fix that.","Throw somebody out and I'm in.","I don't do back seats. Call me when there's a front one."}},
  work={{"We just went. Don't you have a job to do?","I'm out here risking my neck. You could at least do your part.","There's plenty left to do. Go do some of it."},
   {"I'm undercover so we can win this, right? So go win some.","Go do some work. I'll still be faster than you when you're back.","I'd go again. But then who's going to fix this city, me? Alone?"}},
  hoods={{"There's strongholds left. Go make some noise.","I can't hit a stronghold for you. I've got a cover to keep. Go.","Do a stronghold. Then we'll talk."},
   {"You've got strongholds left and you want to cruise? You're worse than me.","Go clean out a stronghold. I'll pretend I didn't hear it.","One more stronghold. Then you can have me and the car."}},
  rest={{"We just did that. Get your own hobby.","Give it a rest. The car needs one, too.","Later. I've got things to take apart."},
   {"Let me miss it first.","Later. If I go again now, I won't go back to work. Ever.","Soon. Don't give my seat away."}},
  letout={{"Here? Fine. Don't scratch it on your way.","Whatever. I'll get home faster than you.","You're stopping? Okay. Your loss."},
   {"You're putting me out? You couldn't even say it at a red light?","Fine. I'll steal something nicer.","Okay. I'm keeping count, and this one counts."}},
  scrap={{"Seriously? We were almost done.","Fine. I'll do it myself.","Quitting. Okay. Noted."},
   {"You're quitting? You? Are you sick?","All right, leave it. But I'm bringing it up every time I see you.","Fine. I hate it, but you don't scare easy, so fine."}},
  busy={{"Don't you have somebody waiting?","Finish that first. I'm not your waiting room.","You're busy. I can tell. Go."},
   {"Somebody's waiting on you, genius. Go.","Go finish that. I'll be here, judging you.","Quit stalling. Go."}}}
}
-- What a break is about: what the city still needs.
function M.left(w)
 local l=w.left
 if not l then return "rest" end
 return (l.missions or 0)>0 and "work" or (l.hoods or 0)>0 and "hoods" or "rest"
end
-- One line of a kind, not one they used lately. more: lines of the same meaning from somewhere else.
function M.line(s,w,name,kind,more)
 local W=s.words
 local t=s:level(name)>=3 and 2 or 1
 local pool={}
 for _,text in ipairs(M.lines[name][kind][t]) do pool[#pool+1]=text end
 for _,text in ipairs(more or {}) do pool[#pool+1]=text end
 if not W then return pool[1] end
 W:now(s,w)
 return W:turn("status."..kind.."."..name..t,name,pool) or pool[1]
end
return M
