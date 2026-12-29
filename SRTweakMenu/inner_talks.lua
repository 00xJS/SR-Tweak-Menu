-- What there is to talk about with the six besides missions, favors and their own questions.
-- here: face to face. text: on the phone. The two never share a talk. Nothing here asks the player to come over
-- or to do something right now, and nobody goes into detail on a phone.
-- Trust decides everything: one is a stranger, two works with you, three is a friend, four is family.
-- Row: {key, four openings by the player, four answers, choice, choice, best=, after=, before=}
-- choice = {four player lines, what they say at levels one and two, at three and four}
-- best is the choice they think more of. after and before are missions (inner_world). away: not while one of these is
-- standing where the player can see them. A text has no time of day in it: it can come at noon.
local M={rest=1800,again=14400,since=600,size={here={3,6},text={2,3}}}
M.rows={
Julius={
 here={
  {"plan",{"What's next?","What's the next move?","So where does this go from here?","You always know the next move. What is it?"},
   {"Next, you do what you're told and I see if you do it twice.","We take a block, we hold it, then we take another one. Slow wins this.",
    "I got a whole city to worry about and one of me. That's why I keep you close.","I know how to win this. I ain't sure what we do the day after."},
   {{"Point me at it.","Tell me where to go.","Give me the hard part. I can take it.","Then we figure that out together. After we win."},
    "When it's time. Till then keep your gun clean.","That's what I needed to hear. Ain't many I'd say it in front of."},
   {{"Why slow?","Why not hit all of them?","We could hit them all at once and be done.","We've got the guns. Why not end it this week?"},
    "'Cause dead men don't hold corners.","I seen that tried. We buried a lot of people and lost the block anyway."},best=1,before={"wr09"}},
  {"church",{"Why a church?","Why'd you pick a church?","Of all the places to run this from, why a church?","You could've had any building on the Row. Why this one?"},
   {"It was empty and it's got thick walls. That's all you need to know.","Folks on the Row still look up at it. I want 'em to see who's inside.",
    "Nobody wanted it. City let it rot, same as the rest of us. So I took it.","Man told me a gang don't belong in a church. I said look around. Who else showed up?"},
   {{"Good walls.","It's easy to defend.","Two doors and thick walls. I'd have picked it, too.","You can see the whole block from those steps. You picked it for that."},
    "Now you're thinkin' right.","You notice things. Keep doin' that. It'll keep you breathin'."},
   {{"Place is a dump.","It's falling apart.","It's falling apart, Julius. We could find better.","It's cold and it leaks. We can afford better by now."},
    "So's the Row. You leavin' that, too?","I ain't movin'. We walk out of here, the whole street sees us do it."},best=1},
  {"loyal",{"You trust them?","You trust these guys?","How many of these guys do you really trust?","Which one of them would you turn your back on?"},
   {"I trust what I've seen. I ain't seen much of you.","Most of 'em. A few I keep busy so they don't get ideas.",
    "There's loyal and there's scared. I been tryin' to tell which is which.","I look over every face in here at night and wonder. Yours I skip."},
   {{"You can trust me.","I'm not going anywhere.","You don't have to wonder about me.","Good. I'd have been gone a long time ago."},
    "Everybody says that the first month.","I know it. That's why I'm sayin' this to you."},
   {{"Who's the problem?","Who are you worried about?","Give me a name. I'll keep an eye on him.","If somebody's wrong, tell me who. I'll find out quiet."},
    "That ain't somethin' I hand to a new face.","No name yet. When I got one, it's you I'm callin'."},best=1},
  {"out",{"You ever want out?","You ever think about getting out?","You ever get tired of all this?","If you could put the flag down tomorrow, would you?"},
   {"You askin' for you or for me?","I tried bein' out. It don't take. Trouble still knows where you live.",
    "I wanted it quiet on this street. That's all I ever wanted. Look what it costs.","When the Row's clean, this whole thing oughta stop. Flags and all. Remember I said that."},
   {{"I'm in.","I'm in till it's done.","I'm in till the Row's ours. Ask me again after.","I'll remember. Nobody else is going to like it, though."},
    "Good. Then act like it.","No, they ain't. Keep that between you and me."},
   {{"Just asking.","I was just asking.","I just wondered if you ever slept.","Stop it and do what? These guys don't know anything else."},
    "Don't ask that around the others.","That's what keeps me up. You ain't wrong."},best=1}},
 text={
  {"orders",{"Anything for me?","You need anything from me?","It's quiet. You need me for anything?","It's too quiet. What do you know that I don't?"},
   {"You'll hear from me when there is.","Not on the phone. Keep your eyes open and don't walk alone.",
    "Nothin' yet. That worries me more than somethin' would.","Get some rest while you can. It ain't gonna stay this way."},
   {{"I'm ready.","I'm ready when you are.","I'm ready. Just say when.","I'll rest when you do."},
    "We'll see.","Then neither one of us is restin'. Later, playa."},
   {{"OK.","All right.","All right. I'll keep my phone on.","All right. Call me if that door so much as creaks."},"Good.","You'd be the first one."},best=2},
  {"row",{"How's the Row?","What's the word on the Row?","How are people on the Row doing?","What are you seeing out there on the Row?"},
   {"Row don't know you yet. Change that.","Folks are sayin' hello to us. They wasn't before.",
    "Kids outside after dark. I stood there and watched it a while.","Lady shook my hand today. Didn't say why. I ain't told nobody but you."},
   {{"Good.","That's good, right?","Sounds like it's working.","Then it's working. Somebody had to say it to you."},
    "It's a start. Don't get comfortable.","Maybe. One block at a time."},
   {{"Won't last.","You think it'll last?","The other crews won't leave it alone.","The better it gets, the harder somebody's going to come for it."},
    "Then be there when it don't.","I know. That's why it's you out there."},best=1},
  {"police",{"Cops around?","You seen any cops around?","Have the cops been by the church?","Any idea what the cops are up to? They're too polite."},
   {"Why, what'd you do?","They go by the church real slow. They ain't stoppin'. They're lookin'.",
    "They're waitin' to see who wins. Then they'll come shake his hand.","Somebody downtown's gettin' paid to look the other way. I'd like to know whose money."},
   {{"I'll stay low.","I'll keep my head down.","I'll keep it clean around the church.","I'll keep the loud stuff away from your door."},
    "Do that.","Appreciate it. We don't need the attention."},
   {{"They come in?","What if they come in?","What if they come through that door?","If they ever come through that door, I'm not handing you over."},
    "Then you keep your hands where they can see 'em.","I know you ain't. That's what worries me."},best=1},
  {"tired",{"You good?","You doing all right?","You sounded tired. You all right?","Forget the crew for a minute. How are you?"},
   {"I'm fine. Why you askin'?","I'm tired. That ain't news.",
    "Long day. Had to tell a man his boy ain't comin' home.","I been better. I been worse, too, and had nobody to say it to."},
   {{"Just asking.","Just checking.","Just checking on you. Somebody should.","You've got somebody now. Don't forget it."},
    "Check on yourself.","I hear you. Thanks, son."},
   {{"Get some sleep.","You should sleep.","Go lie down. We can run things without you for a while.","Go to sleep. We'll hold the door."},
    "I'll sleep when I trust who's on the door.","Maybe I will. Don't tell the others."},best=1}}},
Gat={
 here={
  {"guns",{"What do you carry?","What are you carrying?","How many guns have you got on you?","What's that in your pocket?"},
   {"More than you. Don't touch it.","Shotgun, mostly. You know where you stand with a shotgun.",
    "Two on me, one in the car. One I ain't telling you about. Okay, it's in my boot.","If I go down, you get the shotgun. Not Dex. He'd put it in a drawer."},
   {{"Nice.","That's a nice piece.","You treat that thing better than you treat people.","You're not going down. But I'm holding you to that."},
    "It's also loaded, so back up.","Damn right. Till then keep your hands off it."},
   {{"I use a pistol.","I like a pistol.","I'll stick with a pistol. I like to know who I hit.","Pistol. One shot, and I walk away. You should try it."},
    "That's cute.","See, that's why you do the quiet jobs and I do the fun ones."},best=1},
  {"scared",{"You ever scared?","You ever get scared?","Be honest. You ever get scared?","I know you'd never say it. But do you ever get scared?"},
   {"Of what, you?","Before, sometimes. Never during. Don't ask me why.",
    "Gun jammed on me once. Four guys. I threw it at one and took his. Then I was fine.","Not for me. For a couple people. You're one of 'em, so quit doing stupid shit."},
   {{"Me neither.","Same here.","I'm fine till it's over. Then my hands shake.","After, yeah. I sit in the car till my hands stop."},
    "Bullshit. But okay.","Guys who say they don't are lying or dead."},
   {{"You should be.","It might keep you alive.","A little scared would keep you in one piece.","You go through a door like nobody's behind it. One day somebody is."},
    "You been talking to Dex?","Then you shoot him. That's why I bring you, man."},best=1},
  {"julius",{"Why Julius?","Why do you follow Julius?","You don't listen to anybody. Why Julius?","You'd tell God to fuck off. How come you listen to Julius?"},
   {"None of your business yet.","He told me no once and I didn't hit him. That's how I knew.",
    "Everybody else wanted me to shoot people. He wanted to know what for.","He actually gives a shit. It's annoying. I'd step in front of a truck for him."},
   {{"Makes sense.","He's got a way about him.","He did the same with me. He asks, and then he waits.","I was nobody, and he talked to me like I'd already said yes."},
    "Don't get all misty on me.","Yeah. That's how he gets you."},
   {{"He's slow.","He's pretty careful, though.","He takes forever to make a move.","He wants to wait on everything. Doesn't that drive you nuts?"},
    "Say that to his face. I'll watch.","Every goddamn day. He's usually right, and that's worse."},best=1},
  {"fight",{"Best fight?","What's the best fight you ever had?","Tell me about the best fight you ever had.","Come on, best fight you ever had. The real one."},
   {"You weren't there.","Six guys, one stairwell. They had to come at me one at a time. Idiots.",
    "Guy hit me with a bar stool and it broke. The look on his face, man.","One where you came in behind me. I was about to lose that one."},
   {{"Who won?","So who won?","You left out who won.","You were not. You just like company."},
    "I'm standing here, ain't I?","Shut up. Maybe. Stay close anyway."},
   {{"I've had better.","I've had a few like that.","Mine was in a kitchen. Never fight a guy near a stove.","Mine was over a parking spot. I still don't own a car that fits."},
    "Sure you have.","Okay, that one I gotta hear all of sometime."},best=2}},
 text={
  {"bored",{"You there?","What are you up to?","What are you doing? It's too quiet.","It's quiet and I know you hate that. You okay?"},
   {"Who is this?","Nothing. It's killing me.","Loading clips. Ran out of clips. Now I'm just sitting here.","I started a fight with a parking meter. It won. That's how I'm doing."},
   {{"Same.","Same here.","Same. Somebody has to screw up soon.","Same. Give it an hour, somebody'll do something dumb."},
    "Great talk.","God, I hope so."},
   {{"Stay put.","Stay out of trouble.","Don't start anything without me.","Whatever you're thinking about doing, save me some."},
    "You're not my boss.","Fine. I'll save you a couple."},best=2},
  {"kings",{"The Kings?","Hear anything about the Kings?","What are the Kings up to?","You've been thinking about the Kings again. I can tell."},
   {"Yeah. They suck.","They got money and suits. A suit don't stop shit.",
    "Julius says be patient. I tried it. It's not for me.","One day I'm walking in their front door. I want you next to me."},
   {{"I'm in.","Count me in.","When you go, I'm going.","I'll be there. I'm not carrying you out, though."},
    "I didn't ask.","Other way around, pal. But good."},
   {{"Wait for Julius.","Maybe wait for Julius.","Let Julius pick the day.","You go early, you go alone. Wait for the word."},
    "Kiss-ass.","Yeah, yeah. I'm waiting. I hate it."},best=1,before={"vk09"}},
  {"knee",{"How's the knee?","How's that knee doing?","Tell me the truth. How's the knee?","Don't lie to me. How bad is the knee?"},
   {"Attached.","Works fine. Mostly when I kick shit.","It clicks now. I can't sneak up on anybody. I never could.","Hurts like a bitch. Nobody else gets to know that."},
   {{"See a doctor.","Get it looked at.","Get it looked at by somebody sober.","See a real doctor. I mean it."},
    "Thanks, Mom.","Fine. Don't make it a thing."},
   {{"You were joking.","He had a gun, and you joked.","He had a gun on you, and you did jokes.","He had a gun on you, and you told him you couldn't hear him."},
    "It was a good joke.","It was a great joke! Nobody ever gives me credit for that one."},best=2,after={"vk05"}},
  {"good",{"We good?","We good, you and me?","You were quiet earlier. We good?","I got loud with you before. Are we good?"},
   {"I don't know you enough to be mad at you.","Yeah. You do what you say. That's most of it.",
    "If we weren't, you'd know. You'd be ducking.","You gotta ask me that? We're good. We're always good."},
   {{"Good.","Good to know.","Good. I hate ducking.","Good. That's all I wanted."},"Whatever.","Weirdo. Later."},
   {{"Prove it.","So you owe me a beer.","Then next time you're buying.","Then quit borrowing my ammo."},"Don't push it.","That's never gonna happen and you know it."},best=1}}},
Dex={
 here={
  {"wheels",{"Good car?","What do you drive?","If you could keep one car, which one?","Say you get to keep one car for good. What's sitting in your driveway?"},
   {"One nobody remembers.","Whatever starts the first time. I'm not picky.","Something plain with a big motor. Cops look right past it.",
    "Honestly? Something stupid and loud. I'd wash it every Sunday and never take it to work."},
   {{"Smart.","I like that.","I'd ride in that.","You should buy it. You've earned something stupid."},"It's practical.","Don't tempt me, man. I already know the guy selling one."},
   {{"Boring.","My grandma drives that.","You'd get passed by a school bus.","You'd put a cover on it and never drive it."},"Boring gets home.","Yeah, I probably would. That's sad, huh?"},best=1},
  {"map",{"What's on the map?","What are you working on there?","You've been on that map all day. What do you see?","You've got that look. What's wrong with the map?"},
   {"Nothing you need to see yet.","Every corner we hold, and every one we could lose by Friday.",
    "Red's trouble. Blue's money. There's a lot of red, man.","This route right here. I haven't shown anybody. Tell me where it goes wrong."},
   {{"Show me.","Show me where.","Walk me through it. I'm the one who has to drive it.","It goes wrong at the bridge. There's one way off it."},
    "When you've been here longer than a month.","See, that's why I ask you. Everybody else just nods."},
   {{"Looks busy.","That's a lot of lines.","You ever want to just fold it up?","You've been staring at it for a week. It's not going to blink."},
    "It's called planning. Look it up.","I stop looking, somebody gets shot. That's how it feels."},best=1,before={"lc10"}},
  {"loud",{"Johnny bug you?","Does Johnny drive you nuts?","How do you work with Johnny every day?","You plan everything. He plans nothing. How are you two still friends?"},
   {"He gets results. Loud ones.","I make a plan, he kicks the door. It mostly works.","I leave a hole in every plan now. That's where Johnny goes.",
    "He's the first guy I'd call and the last guy I'd tell the details. That's friendship."},
   {{"He's good.","He means well.","He'd take a bullet for you, though.","He listens to you more than you think. I've seen it."},"I know. That's what worries me.","Yeah? Don't tell him I smiled."},
   {{"Leave him.","Leave him home, then.","Next time don't tell him where it is.","One night, give him the wrong address. See how it goes."},"He'd find it.","I tried that. He showed up early."},best=1},
  {"radio",{"What's playing?","You pick the station?","What do you listen to when you're alone?","You ever take a drive just to hear a record?"},
   {"Depends who's asking.","Something without a DJ.","Old soul records. I still got a stack of 'em.","Sometimes I sit in the driveway till the song's over. Don't tell the guys."},
   {{"Good taste.","I get that.","Leave it on next time.","Next time I'll wait till the song ends."},"At least somebody gets it.","That's why I let you drive."},
   {{"Too slow.","Put something faster on.","How do you stay awake?","That explains why you're always the last one out."},"Get your own radio.","You sound just like Johnny."},best=1},
  {"sleep",{"You sleep?","When did you sleep last?","You look like you've been up all night.","You want me to take the next shift so you can sleep?"},
   {"Enough.","Couple hours. Why?","Phone rang at four. Didn't bother lying back down.","I keep thinking if I miss a call, somebody's not coming home."},
   {{"I'll listen.","Give me the phone.","I can cover a few hours.","I'll call you if it can't wait."},"Keep it where you can hear it.","Yeah. I'd appreciate that."},
   {{"Coffee?","You want some coffee?","I'll get us both some coffee.","I'll get coffee. You tell me what happened at four."},"Black. Thanks.","Make it two. I'm gonna be here a while."},best=1},
  {"wrong",{"Plans ever backfire?","Ever had a plan fall apart?","You ever have a plan go really wrong?","What's the one plan you'd take back?"},
   {"Not that you'd hear about.","A couple. I wrote down why.",
    "One. Guy got hurt. I still run that one back in my head.","I put a kid on a door. I picked the door. I don't tell people that one."},
   {{"It happens.","It happens to everybody.","That's on the guy with the gun, not you.","You didn't pull the trigger, Dex. Let some of it go."},
    "It's not supposed to happen to me.","I'm trying, man. Thanks."},
   {{"What'd you learn?","What'd you change?","So what do you do different now?","That's why you check everything three times."},
    "Check the door. Then check it again.","Yeah. Now you know why I'm such a pain in the ass."},best=2}},
 text={
  {"job",{"Got anything?","You got anything coming up?","Heard you're cooking something up. True?","You've gone quiet. That means you've got something."},
   {"If I did, I wouldn't put it in a text.","Working on it. I'll tell you to your face when it's ready.",
    "Got something good. I need a few days to find out what's wrong with it.","Big one. I want you on it. That's all I'm typing."},
   {{"I'll wait.","I can wait.","Take your time. I'd rather it worked.","I'm in. I don't need to hear it first."},
    "You don't have a choice.","That's a dangerous thing to tell me. I like it."},
   {{"Hurry up.","Don't take too long.","Don't sit on it forever.","You'd plan a trip to the mailbox. Just run it."},
    "Hurry is how people get arrested.","Couple more days. Then you can yell at me."},best=1,before={"lc10"}},
  {"up",{"You working?","You ever stop working?","You never take a break. What is it this time?","I know you're still at it. What is it this time?"},
   {"Yes. Obviously.","Somebody has to work around here.","Going over it again. It didn't change.","Every car that slows down out front, I look up. I can't help it."},
   {{"Take a break.","Go get some air.","It'll still be there tomorrow. Go eat something.","Nobody's coming. I'd have heard. Go lie down for an hour."},
    "You texted me.","Okay. If somebody does come, I'm blaming you."},
   {{"Same here.","I can't sit still either.","Same. I keep hearing brakes.","Same. We should both find another line of work."},
    "Then go be busy at somebody else.","I looked into it. We're not qualified."},best=1},
  {"carnales",{"The Carnales?","What's going on with the Carnales?","How worried are you about the Carnales?","What aren't you telling me about the Carnales?"},
   {"They've got more guys than us. That's the short version.","They're organized. That's bad for us. It also means somebody keeps a schedule.",
    "Two brothers and one big son of a bitch. It's the big one I think about.","Every plan I've got ends at the same guy. The big one. I don't have a page for him."},
   {{"So we hit him.","So we go after the big one?","Then we start with the big one.","Leave the big one to me. You plan around the rest."},
    "With what, bad language?","I'm holding you to that. I'd also like you to live."},
   {{"Says who?","Who's telling you this?","Somebody's talking to you. I can tell.","You're too sure about this. Who's feeding you?"},
    "Don't ask me that on a phone.","Somebody careful. Let's keep them that way."},best=1,before={"lc05"}},
  {"phones",{"Phones safe?","These phones safe to talk on?","You think anybody's listening to these phones?","Tell me the truth. Are they on our phones?"},
   {"No. So why are you asking on one?","Nothing's safe. Say less.","I change mine every month. You should, too.","If I ever ask how your mother is, get out of wherever you are."},
   {{"Got it.","Good to know.","I'll change mine this week.","How's my mother. Got it. I won't forget that."},
    "Good. Now stop texting.","Don't joke about it. Okay, it's a little funny."},
   {{"Paranoid.","That's a little paranoid.","You're going to give yourself an ulcer.","You've got a code for everything. Is there one for good news?"},
    "And not in jail. See how that works?","Too late. I'm just trying to keep the rest of you out of jail."},best=1}}},
Troy={
 here={
  {"joined",{"How'd you get in?","How'd you end up in the Saints?","You don't seem like the type. How'd you end up here?","I never asked. How did a guy like you end up in this?"},
   {"Same as you. Why, who's asking?","Stood where I was told and kept my mouth shut. Works pretty good.",
    "I was supposed to do something else. Then I was here. That's the short version.","If I said I got here by accident, would you think less of me?"},
   {{"Just curious.","I was just curious.","No reason. I just like knowing who's next to me.","No. I got here because I was standing on the wrong corner."},
    "Curious gets you looked at around here.","Yeah. I remember. You looked terrible."},
   {{"What else?","What were you going to do?","What was the something else?","So what would you be doing if you'd missed that turn?"},
    "Doesn't matter. I'm here.","Something with a desk. I'd have hated it. I think."},best=1},
  {"cops",{"You know cops?","What do you know about the cops?","How come you never bad-mouth the cops?","Everybody here hates cops. You just get quiet. Why?"},
   {"I know you don't talk about 'em by an open door.","They get sloppy around shift change. That's all I got.",
    "Some of 'em are alright. I wouldn't say that in front of the guys.","There's guys over there with families who think they're doing right. I think about that."},
   {{"They're cops.","A cop's a cop.","They'd still put us both in a cell.","They'd shoot us and sleep fine, Troy."},
    "Sure. Forget I said it.","Some of 'em wouldn't sleep at all."},
   {{"Good tip.","Shift change. Got it.","You notice a lot about them.","How do you always know what they're going to do?"},
    "Just pay attention, that's all.","I been chased a lot. Drop it, okay?"},best=2},
  {"worried",{"What's wrong?","You look worried.","You've had that face on all day. What is it?","You're chewing on something. Talk to me."},
   {"It's my face. Keep moving.","Somebody's gotta be. Everybody else is celebrating.",
    "We keep winning, and the next one's always bigger. You notice that?","I lie awake on how this ends. I got about three versions and I don't like any of 'em."},
   {{"We'll be fine.","We're doing fine.","We're still standing. That counts.","Then we make a fourth one. You and me."},
    "That's what everybody says in the car.","Yeah. I'd like that, kid."},
   {{"What happened?","What are they missing?","You think we can keep winning?","You really think we're both gonna make it?"},
    "Nothing. Just got a bad feeling.","I wanna believe that. I really do."},best=1},
  {"regret",{"Any regrets?","You ever hurt somebody you shouldn't have?","You ever think about somebody you hurt?","Is there one you can't get out of your head?"},
   {"What kind of question is that?","Everybody in here has. They just don't bring it up.",
    "Yeah. I know his name. That's the trouble, knowing the name.","I keep count. I don't know who I'm keeping it for."},
   {{"Forget it.","Sorry I asked.","You don't have to tell me.","You don't owe me the number."},
    "Already did.","I know. That's why I almost told you."},
   {{"Me too.","Yeah. Me too.","Me too. I don't know his name. I tried to find out.","Me too. I quit counting and it didn't help."},
    "Then you know. Let's leave it.","No. It doesn't, does it."},best=2}},
 text={
  {"where",{"Where are you?","Where are you at?","Haven't seen you around. Where are you?","You disappeared again. You all right?"},
   {"Around. Why?","In the car. Keeping an eye on things.","Parked someplace quiet. Ten minutes where nobody needs me.","Down by the water. I come here when I can't think. Keep that to yourself."},
   {{"All good?","Everything all right?","Sounds like you need the ten minutes.","Stay as long as you want. I never asked."},
    "Fine. You?","Thanks. I mean it."},
   {{"On what?","Keeping an eye on who?","You're always watching something.","You ever just look at a street because it's nice?"},
    "Nobody. Forget it.","Used to. I was better at it."},best=1,away={"Troy"}},
  {"home",{"You get home?","You get home okay?","Just making sure you got home.","Tell me you're home and the door's locked."},
   {"Yeah. That's a weird question.","Home. Door's locked. You?","Took the long way. Thought I had somebody behind me. I didn't.","I'm home. Now you. I don't sleep till I hear, alright?"},
   {{"Home.","I'm home.","Home, in one piece.","Home. Everything's locked. You can stop worrying."},"Good.","Alright. Thanks, kid."},
   {{"Still out.","Not yet.","Still out. I've got one more thing to do.","Not yet. Don't worry about me. I mean it."},
    "Then quit texting and watch the road.","I'm gonna worry anyway. Be careful."},best=1,away={"Troy"}},
  {"heat",{"Cops out?","Is it bad out there?","How many cops are out there?","You always know. How's it look out there?"},
   {"Depends what you did.","Couple extra cars out. Drive like a citizen.",
    "Something's up. Lot of cars, nobody talking. I'd stay off the main roads.","Lay low a day or two. Don't ask me how I know. Just do it."},
   {{"Will do.","Okay. Thanks.","Okay. Side streets it is.","I won't ask. Lying low."},"Alright.","Okay. Thank you."},
   {{"Says who?","Who told you that?","How do you always know this stuff?","One day you're going to tell me how you know."},
    "I got eyes. Use yours.","One day. Not in a text."},best=1},
  {"mood",{"How's everybody?","How's the crew?","What's the mood like with the guys?","What do you make of everybody lately?"},
   {"Ask them.","Loud. Loud's fine. It's when they're quiet you worry.",
    "They all talk like it's won already. Makes my neck itch.","They're good people. I forget that. Then I remember, and it's worse."},
   {{"They're all right.","They're good guys.","They'd take a bullet for you. You know that.","They'd take one for you. So would I."},
    "Didn't say they weren't.","Don't say that, kid. Please."},
   {{"You sound off.","You sound tired.","You've been strange lately.","Something's eating you. I'm not blind."},
    "Long week.","It's nothing you can fix. Thanks for looking, though."},best=2}}},
Lin={
 here={
  {"driving",{"Seen me drive?","What do you think of my driving?","Go ahead, tell me what's wrong with my driving.","Be nice. How's my driving?"},
   {"No. I'd like to keep it that way.","You're quick. You're not smooth. Quick guys end up in store windows.",
    "You quit fighting the wheel. I noticed. Don't let it go to your head.","I'd ride with you. I don't ride with people. That's your answer."},
   {{"I'll work on it.","Tell me what to fix.","So teach me sometime. I'm not proud.","Then show me the rest. Some night when we've got the time."},
    "Look farther ahead. That's the whole lesson.","Some night. We'd need an empty road and a car nobody loves."},
   {{"I get there.","I get there, don't I?","I get there first. That's what counts.","Nobody's ever died in my car. That's all I promise."},
    "So does a bus.","Yeah, okay. That one I can't argue with."},best=1},
  {"guys",{"They bother you?","How do you put up with these guys?","How do you put up with this crew all day?","You act like you hate everybody in here. Do you?"},
   {"I don't. I put up with the money.","You beat one of them, loud, in front of everybody. Then they start asking you things.",
    "They're idiots, but they show up. I've worked with the other kind.","I'd miss them. Some of them. Two of them. Don't repeat that."},
   {{"They respect you.","They listen to you.","They'd never say it, but they're scared of you.","They'd swing at anybody who talked about you."},
    "They'd better.","I know. I hate that it works on me."},
   {{"Anybody in particular?","Somebody giving you trouble?","If one of them's out of line, tell me.","Anybody gives you shit, he answers to me, too."},
    "I've got a wrench for that.","Get in line. I'll save you a piece."},best=1},
  {"rollerz",{"The Rollerz?","What do you know about the Rollerz?","What's the deal with the Rollerz?","You keep looking at the Rollerz. What do you see?"},
   {"Kids with loud exhausts. What else do you need?","They think a car makes them fast. Half of what's on there is stickers.",
    "It isn't their money. Somebody older is paying for those toys.","I could stand next to one of those cars and they'd tell me anything. They can't help it."},
   {{"Who's paying?","So who's paying for it?","Somebody older. You got a name?","So whose money is it? You've been thinking about it."},
    "If I knew that, I'd charge you for it.","Not yet. Give me time. People talk around me."},
   {{"I'd race them.","I want to race one.","Put me in a race with one. I want to see his face.","Let's steal one of those toys sometime. You drive it home."},
    "In what? That?","Now you're talking. Not yet, but now you're talking."},best=1,before={"wr02"}},
  {"under",{"How is it over there?","They treating you okay over there?","How's it going with the Rollerz?","How are you really doing over there?"},
   {"Not so loud.","They trust me with the cars. That's all they care about, so that's everything.",
    "I laugh at their jokes all day. My face hurts.","I almost called one of them a friend yesterday. That scared me."},
   {{"Be careful.","Watch yourself.","If it goes wrong, get out. Don't finish anything.","If it goes bad, forget the job. Just run."},
    "Don't tell me how to do this.","Okay. I will. Quit looking at me like that."},
   {{"Learn anything?","They tell you anything yet?","Have they let anything slip?","You've got something. I can see it on you."},
    "When I do, you'll know.","Bits. Names. I'm not handing it over till it's worth something."},best=1,after={"wr02"}},
  {"want",{"Why do this?","What do you want out of this?","What are you doing all this for?","If we win, what do you want out of it?"},
   {"To get paid.","A garage with my name over the door and nobody's guns in it.",
    "I want them to call me because I'm the best. Not because I'm around.","I used to say I wanted out. Now I don't know. That's partly your fault."},
   {{"You'll get it.","You'll get there.","You're already the best they've got.","I'd be your first customer. I'd also be your worst."},
    "I know I will. That wasn't a question.","You'd never pay, and I'd never let you live it down."},
   {{"Why the Saints?","So why join up?","You could do that anywhere. Why here?","You could've left any time. Why didn't you?"},
    "I had a free afternoon.","Somebody here finally asked what I thought. Don't make it a thing."},best=2}},
 text={
  {"busy",{"You busy?","You got a second?","Got a second, or are you under a car?","Tell me you're not busy for once."},
   {"Yes.","Always. Talk fast.","I've got one hand free. That's more than most people get.","For you? Two minutes. Don't waste them."},
   {{"Later, then.","I'll try later.","I'll let you get back to it.","That's all I wanted. Go on."},"Good.","You're strange. Talk later."},
   {{"Just saying hi.","Just checking in.","Nothing big. Wanted to know you're alive.","Nothing. I just like bothering you."},"Hi. Bye.","I know you do. It's fine. Usually."},best=2},
  {"wheels",{"What should I drive?","What kind of car should I get?","Any car in the city. What should I be driving?","You know how I drive. What car would you put me in?"},
   {"Something cheap. You hit things.","Something heavy, with good brakes. I've seen you park.",
    "Something with a stick. An automatic's a couch with headlights.","Something fast, with me looking after it. I'm not saying that twice."},
   {{"Something fast.","I want something fast.","I want something nobody can catch.","I want the one nobody can catch. You'd know which."},
    "Everybody does. Then they meet a wall.","Then quit looking at the paint. Look at what's under it."},
   {{"I like mine.","I like the one I've got.","I'm fine with what I've got. It starts.","I'll keep what I've got. It knows me."},
    "That makes one of us.","Okay. That's the right answer. I hate that it's the right answer."},best=2},
  {"race",{"Who's fast?","Anybody out there worth racing?","Is there anybody left who can beat you?","Who's the one driver you worry about?"},
   {"Not you.","Couple of guys by the airport. They talk more than they drive.","There's one. He never says a word. Those are the ones you watch.","There's one person I'm not sure I'd beat. I'm not saying who. It'd ruin you."},
   {{"Me?","Is it me?","You mean me, right?","It's me. You can say it."},"No.","I'm turning my phone off now."},
   {{"I'd beat him.","I could take him.","I could take him on a good day.","Put him next to me and we'll find out."},"Sure you could.","I'd pay to see it. I might even bet on you."},best=2},
  {"okay",{"You okay?","Everything okay with you?","You went quiet. Everything okay?","I know that tone. What's going on?"},
   {"Why wouldn't I be?","Fine. Long day around loud people.","Ask me when I've been home an hour.","Not really. It's better now that somebody asked."},
   {{"OK.","Okay. I'm around.","Okay. I'm around if you want to yell at somebody.","I'm around. As long as you need, too."},"Great.","I might. Keep it on."},
   {{"What happened?","Did something happen?","What did they do now?","Tell me whose fault it is."},"Nothing. Drop it.","Nobody's. That's the problem. Thanks, though."},best=1}}},
Aisha={
 here={
  {"johnny",{"How's Johnny?","How's Johnny treating you?","How are you and Johnny doing?","You and Johnny. Is it good? Really?"},
   {"That's between me and him.","He's loud, he's late and he checks the locks twice. I'll live.",
    "He won't say he's worried. He just stands closer to the door.","He asked me what we do after all this. Johnny did. I didn't know he thought about after."},
   {{"He cares.","He cares about you.","He talks about you when you're not around. It's all good.","He's better when you're here. We've all seen it."},
    "I know what he does. I was there first.","Don't you dare tell him I smiled."},
   {{"He's crazy.","He's a lot.","He's out of his mind. You know that, right?","You could've picked a dentist."},
    "That's not news.","A dentist wouldn't have come back for me."},best=1,after={"vk02"}},
  {"label",{"Miss singing?","You miss the business?","You miss it? The shows, the records?","You had everything lined up. Do you miss it?"},
   {"I miss the checks.","I miss the stage. The men in suits can drown.",
    "They owned the songs, the name and the hair. I walked out with the voice.","I was going to sign with them again. I had the pen in my hand. That's how close it was."},
   {{"Good you left.","I'm glad you got out.","You got out with the only part that matters.","I'm glad you put the pen down."},
    "So am I. Most days.","Me too. Ask me again when I'm broke."},
   {{"Go back?","Would you go back?","If it was safe, would you go back?","You still want it. It's all over your face."},
    "On my terms. So, no.","Of course I do. I'm dead, not stupid."},best=1,after={"vk02"}},
  {"contract",{"How's the music business?","How's the label treating you?","Is the label still giving you trouble?","You've been fighting with the label again. How bad is it?"},
   {"Loud, late and full of thieves. Next question.","They own the songs, the name and the hair. I get the shoes.",
    "I read the contract again last night. It's worse than I remembered.","They'd rather bury me than let me walk. I used to think that was a figure of speech."},
   {{"So quit.","You could just quit.","So walk out. What can they do?","Then we get you out. I don't know how yet."},
    "With what money? Be serious.","That's the first time anybody's said 'we.' I'll remember it."},
   {{"At least it pays.","The money's good, isn't it?","You've got the car and the money, though.","It's more than anybody on the Row's got. That has to count for something."},
    "It pays them.","It does. Then I see who's holding the checkbook."},best=1,before={"vk02"}},
  {"famous",{"You're famous, right?","What's it like being famous?","You ever get tired of people knowing your face?","Who do you trust when everybody wants something?"},
   {"There's a poster of me across the street. You tell me.","People take your picture while you're eating. That's the whole job.",
    "I miss being rude to people and having nobody write it down.","Nobody on the payroll. That leaves a short list. You're on it, by the way."},
   {{"I won't tell anybody.","I won't write it down.","Be rude to me. I won't write it down.","I'm not on the payroll, so be as rude as you want."},
    "Smart.","Careful. I've been saving some up."},
   {{"Sounds nice.","I could live with that.","I'd take the pictures if I got the car, too.","Sounds better than getting shot at. Slightly."},
    "You'd last a week.","You'd hate it. You like it when nobody saw you come in."},best=1,before={"vk02"}},
  {"why",{"Why come here?","What are you doing at the church?","You could be anywhere. Why come down here?","You keep coming back to the Row. What is it?"},
   {"I know my way around here. I don't need a pass.","Nobody here asks me to sign anything.",
    "Some days I just want to stand somewhere and not be sold.","Up there everybody claps. Down here somebody tells me I look tired. I need that."},
   {{"You're all right here.","You're welcome here.","Door's open. It sticks, but it's open.","You look tired. Go sit down."},
    "I wasn't asking.","See? That. Thank you."},
   {{"It's not safe.","It isn't safe down here.","Somebody's going to follow you down here one day.","The Kings will notice, sooner or later."},
    "Neither is the music business.","Let them follow me. I'm done asking where I can go."},best=1,before={"vk02"}},
  {"safe",{"You feel safe?","You feel safe in here?","Are you sleeping all right? You look jumpy.","When did you last feel safe? The truth."},
   {"I feel cold in here.","It's a room full of guns. I'm still making up my mind.",
    "I sleep facing the door now. I never used to do that.","When you're around, yes. I don't say that to many people with a gun."},
   {{"You're safe.","Nobody's getting in.","They'd have to get through all of us.","They'd have to go through me first. That's a bad day for them."},
    "The last bodyguard said that, too.","I believe you. That's new for me."},
   {{"Get a gun.","You should carry something.","You should learn to shoot. Just in case.","Keep something small in your bag. I'll show you how sometime."},
    "I don't do guns. I do lawyers.","Fine. But it has to be small, and I'm not cleaning it."},best=1},
  {"saints",{"So, the Saints?","What do you make of the Saints?","Are we what you thought we'd be?","You've seen all of us at our worst. What do you think?"},
   {"You track mud in and nobody says hello.","You're kids with guns. A couple of you have manners.",
    "I thought you'd be like the Kings. You argue more. I like that.","I paid people who'd have sold me for lunch. You went to war for me, and I never asked."},
   {{"We're trying.","We do what we can.","We look after our own.","You're one of us. That's how it works."},
    "Try wiping your feet.","I know. I'm still getting used to it."},
   {{"It wasn't free.","It cost us some.","It cost some people a lot.","It cost some people everything. I'd still do it again."},
    "No. I don't suppose it was.","I know what it cost. I remember every name."},best=1,after={"vk02"}}},
 text={
  {"hiding",{"You holding up?","How are you holding up?","How's hiding out going?","How are you doing in there? The real answer."},
   {"I'm supposed to be dead. How are you?","Bored. Nobody warns you about that part.",
    "A car slows down and I stop breathing. Then it's just somebody parking.","Bad day. I wrote it down. Maybe it's a song. Maybe it's just a bad day."},
   {{"Hang in there.","It won't be forever.","It won't be forever. Nothing is around here.","You'll get your life back. I'm working on it."},
    "That's sweet. And useless.","I know you are. Be careful doing it."},
   {{"Need anything?","You need anything?","Is there anything that would help?","What would help? Say it."},
    "A window I can open.","This. Somebody who texts back."},best=2,after={"vk02"}},
  {"studio",{"You recording?","You in the studio?","How's it going in the studio?","Still in that studio? It's been all day."},
   {"Yes. That's why I'm not talking.","Nine hours on one verse. He says it needs more 'feeling.'",
    "They changed my chorus while I was at lunch.","I sang it perfect an hour ago. They keep me here because they can."},
   {{"Do it your way.","Sing it your way.","Put your chorus back in.","Sing it your way once, loud, and walk out."},
    "It's not my name on the building.","I just did. You should have seen their faces."},
   {{"Good luck.","Hang in there.","You're nearly done, though, right?","Get some rest when they let you go."},
    "Luck's got nothing to do with it.","If they let me go. Talk to me till they do."},best=1,before={"vk02"},away={"Aisha"}},
  {"show",{"When's the show?","You playing anywhere soon?","You got any shows coming up?","Tell me you're playing somewhere that isn't full of suits."},
   {"Buy a ticket like everybody else.","In a couple of weeks. They picked the songs, so bring earplugs.",
    "One. Half the front row works for the label. They clap on cue.","One. I want to see one face in the front that isn't paid to be there."},
   {{"I'll be there.","I'll try to make it.","Save me a seat in the middle of them.","Then look for mine. I'll be the one out of tune."},
    "Everybody says that.","If you sing along, I'm having you thrown out. Be there."},
   {{"Not my thing.","I'm not much for crowds.","I'd rather hear it without the suits.","Play it for us one night instead. No suits."},
    "Then don't ask.","That'd be the best crowd I've had in years."},best=1,before={"vk02"}},
  {"song",{"New song?","You working on anything?","You writing anything new?","Tell me you're still writing."},
   {"You'll hear it when you pay for it.","One. It's mean. That's my favorite kind.",
    "It's about somebody who keeps the engine running. I'm not saying who.","I finished one today and I had nobody to tell. So I'm telling you."},
   {{"Good.","I'd like to hear it.","I want to hear it when it's done.","Play it for me before anybody talks you out of it."},
    "Get in line.","You'll be first. That's a promise."},
   {{"About me?","It's not about me, is it?","Tell me I'm not the guy in it.","If I'm in it, change the name."},
    "Honey. No.","If you were, you'd know. And you'd be mad."},best=1},
  {"news",{"See the news?","You see the news?","They're still talking about you on the news. You watch it?","I saw them talking about you again. Did you watch?"},
   {"I try not to watch my own funeral.","They used the bad picture again.",
    "Some expert called me 'the late.' I threw a shoe.","People who never called me back were crying on TV. I sat there in the dark after."},
   {{"Turn it off.","You should turn it off.","Stop watching. That's not about you, it's about them.","They didn't know you. We do. Turn it off."},
    "Don't tell me what to watch.","You're right. I hate that. Thank you."},
   {{"They miss you.","People miss you.","Some of them meant it, though.","Some of them meant it. I heard a kid on the Row singing your song."},
    "Not enough to buy the album.","Did he get the words right? Don't tell me. Tell me."},best=2,after={"vk02"}},
  {"late",{"Johnny there?","Is Johnny with you?","I can't reach Johnny. Is he with you?","Johnny's not picking up. Are you worried?"},
   {"Ask Johnny.","No. He never says where he's going, either.","He went out an hour ago. He said twenty minutes.","No, and I'm not worried. That's a lie. Tell me if you hear from him."},
   {{"He's fine.","He'll be fine.","He's late, that's all. He's always late.","He's fine. If he wasn't, the whole city would've heard it."},
    "Then why isn't he here?","That's true. He does everything loud."},
   {{"I'll find him.","Want me to look for him?","If I see him, I'll send him home.","I'll find him and point him at your door."},
    "He's not a dog.","Thank you. Don't tell him I asked."},best=2,after={"vk02"},away={"Gat"}}}}}
-- Nothing left to say today. By trust, two each.
M.busy={
 Julius={{"That's all I got. Go make yourself useful.","We're done talkin'. Row ain't gonna watch itself."},
  {"I got a call to make. Go see what's happenin' on them corners.","That's enough standin' around. Go earn somethin'."},
  {"I talked more today than I did all week. Go on, get some air.","Somebody's waitin' on me. Come back later."},
  {"You heard everything I know. Go live a little. I'll be here.","Get outta here, son. You're makin' me talk like an old man."}},
 Gat={{"Are we done? We're done.","Go find somebody who likes talking."},
  {"I'm out of words. Go hit something.","That's it. I'm bored now. Go start some shit."},
  {"I got nothing left, man. Go rob a place and come back with a story.","Keep me standing here and I'm gonna shoot a pew."},
  {"I love you, man. Shut the fuck up for an hour.","Go do something stupid so we got something new to talk about."}},
 Dex={{"Meeting's over. That was the meeting.","I've got work. You should look into it."},
  {"I gotta get back to this. Go make us some money.","That's all I have, and I only meant to give you half."},
  {"I can't think and talk. Go be useful for a while.","Okay, you've had my whole day. Go check on a corner."},
  {"You know everything I know now. That's a security problem. Go away.","Get out of here, man. One of us has to look busy."}},
 Troy={{"That's it. I got somewhere to be.","Alright, that's enough questions for one day."},
  {"I gotta step out for a smoke. Stay out of trouble.","I'm talked out, man. Go get some air."},
  {"Go on, kid. Do something normal for an hour.","I got a call to make. Alone. I'll find you later."},
  {"I'd stand here all night, but somebody's gotta worry about the rest of 'em.","Go get some rest, kid. I'll still be standing here. Probably."}},
 Lin={{"Are you still here?","I'm working. You're not. Fix that."},
  {"That's all you get. Go drive something.","I've got things to do that don't talk back."},
  {"I'm out. Go race somebody so I can make fun of it.","If you're bored, go wash your car. It's sad."},
  {"Go away. I mean that nicely. Come back later.","You're running through all my good stories. Go make a new one."}},
 Aisha={{"I'm done talking. You can go.","That's all the conversation you get for free."},
  {"I need to save my voice. Go save the city or something.","Go on. Do whatever it is you people do all day."},
  {"I need to lie down before I say something nice. Go on.","You've had all my gossip. Go get me some more."},
  {"Go on, go get shot at. Then come back and tell me about it.","I love the company, but I've got half a verse and it's leaving me."}}}
-- A text to somebody who was just talking to the player. Levels one and two, then three and four.
M.just={
 Julius={{"We just talked. Nothin's changed since.","You was just standin' here. What'd you forget?"},{"You just left. You miss me already?","We just talked, playa. Go on and enjoy your day."}},
 Gat={{"Dude. You were just here.","We just did this."},{"Can't get enough of me, huh?","You just left, you needy bastard."}},
 Dex={{"I just saw you. Nothing happened since.","You were just here. Was I not clear?"},{"You just walked out the door. What, you lonely?","We covered this in person. Go."}},
 Troy={{"Didn't I just see you?","We just talked, man. Everything okay?"},{"You just left. Forget something, kid?","I just got rid of you. Kidding. Talk later."}},
 Lin={{"You were just here. No.","I said it all to your face."},{"Missed me already? That's embarrassing for you.","You just left. My smoke isn't even out."}},
 Aisha={{"I just spent all that time looking at you. Later.","We just did this. With faces."},{"You can't get enough of me. Nobody can.","You just left. I haven't even had time to talk about you."}}}
-- What the player says for those two.
M.ask={more={"That all?","Anything else?","You got anything else for me?","What else? Come on, keep talking."},
 minute={"You there?","You busy?","Got a minute?","You free to talk?"}}
M.nothing="Nothing for now. Check back later."

local function add(name,id,q,a,y,y1,y2,n,n1,n2,best)
 table.insert(M.rows[name].here,{id,q,a,{y,y1,y2},{n,n1,n2},best=best,after=name=='Dex' and {id=='print' and 'lc01' or 'lc02'} or nil,before=id=='leadership' and {'tss03'} or nil})
end
add("Dex","print",
 {"You read that?","What paper you read?","You ever read anything besides the business page?","I bet you read the business page before you check who got shot."},
 {"I read the classifieds.","I check what buildings are for sale.","See three places on one block for sale, I wanna know why.","My uncle sold his place for peanuts. Two weeks later they announced a new stadium."},
 {"Which block?","Anything worth buying?","You thinking about buying a place?","Next time you find a good corner, save me a piece."},
 "When I know for sure, you'll know.","Hell, I was counting on you to go halves.",
 {"Got comics?","I'll take the sports page.","Man, I just check the scores.","Let me know when they start printing the numbers we need."},
 "You'd be surprised what people put in there.","You laugh. I found the guy that towed your car in there.",1)
add("Dex","tailor",
 {"Nice shirt.","Who does your shirts?","How do you keep those collars so damn straight?","I come back covered in shit and you still look ready for dinner."},
 {"Thank you.","I press 'em myself.","Little starch. And take the damn thing off before you get under a car.","I used to iron my shirts under a mattress. Don't tell me you ain't got time."},
 {"Show me.","Do mine next?","I'll bring you a stack tomorrow.","I got about ten at home. What's your rate?"},
 "You got hands.","Double whatever you paid for that shirt.",
 {"Too much work.","Mine's fine like this.","I give it ten minutes before somebody bleeds on it.","You know what, I'm starting to like the wrinkles."},
 "I can tell.","Well, at least you got the whole outfit to match.",2)
add("Troy","cig",
 {"Last one?","You ever try quitting?","How long you ever go without a smoke?","Bet you can't make it through one whole day without lighting up."},
 {"I got another pack.","Once. I was a real prick.","Four days. Guy at the store gave me a pack for free on the fifth.","I quit for a girl once. Went to kiss her and I could taste a cigarette."},
 {"And?","What happened then?","Tell me you didn't buy another pack.","So what happened? You two split the last one?"},
 "I bummed one.","We sat on the curb and smoked till the sun came up.",
 {"Figures.","That explains it.","I wouldn't have lasted that long.","You know you're supposed to quit buying 'em too, right?"},
 "Everybody's a comedian.","Yeah, well, I said I quit. Never said I was good at it.",1)
add("Troy","jukebox",
 {"You sing?","You do karaoke?","Anybody ever get you up there to sing?","What would it take to get you up there on karaoke night?"},
 {"No chance.","After a couple beers, maybe.","Last time I did, some guy put five bucks in my beer.","I know one song all the way through. Problem is, it's a duet."},
 {"I'll go.","I'll sing with you.","I'll take the high part. You start.","You get us a table and I'll take the high notes."},
 "You? That I'd pay to see.","Deal. Just don't leave me hanging when they call our names.",
 {"Never mind.","I'll stick to pool.","I'll be outside when that happens.","On second thought, I'll watch from somewhere safe."},
 "Smart move.","Get in line. Last time even the bartender went outside.",1)
add("Aisha","demo",
 {"First recording?","Remember your first tape?","You still have the first thing you recorded?","I'd pay good money to hear what you sounded like starting out."},
 {"On a little tape recorder.","My sister taped me off the porch.","Somewhere. You can hear the ice cream truck louder than me.","My sister still has it. Halfway through I stop singing to holler for a dollar."},
 {"Play it.","Can I hear it?","Bet it still sounds good.","I'll trade you a dollar for a listen. Ice cream's on me."},
 "Oh, absolutely not.","You better bring enough for my sister. She owns the masters.",
 {"Keep it.","Hide that tape.","Don't let anybody get hold of that.","Better buy that back before she figures out what it's worth."},
 "Way ahead of you, baby.","I tried. She keeps raising the price.",1)
add("Aisha","ears",
 {"Crowds loud?","Can you hear the crowd?","Can you make out what people yell from the floor?","You ever hear one person over a whole room full of people?"},
 {"Louder than the band.","I hear a lot more than folks think.","Always the one singing the wrong words like she wrote 'em.","One girl yelled my name so loud her voice cracked. I cracked up and missed my cue."},
 {"Then what?","You sing it again?","Did you give her the mic?","Tell me you let her finish the song for you."},
 "We went back a few bars.","She knew every word. Even the part they cut off the single.",
 {"Damn.","I'd lose it.","I'd have to start over.","I'd have been laughing through the whole next song."},
 "That's why they pay me, honey.","I was. Had to turn around and pretend I was talking to the drummer.",1)


add("Dex","ledger",
 {"We broke?","How we doing on money?","How much do we actually keep after everybody gets paid?","You always know what comes in. How much do we get to keep?"},
 {"You get paid, don't you?","Depends who's asking and what they're selling.","Less than you think. Half the guys forget bail comes out of somebody's pocket.","We had a good month. Then I bought six windshields and paid a lawyer to answer his phone."},
 {"Need help?","Let me collect.","You want a hand keeping track?","Give me the names. I'll make sure they pay their share."},
 "Bring me receipts. That'd be a start.","I'll give you the list. Read it before you start swinging.",
 {"That's it?","Where's my cut?","Maybe we ought to find another lawyer.","I'll start ducking sooner. Save you a windshield or two."},
 "You want a raise, earn it.","You laugh, but glass costs more than the damn radio.",1)
add("Dex","leadership",
 {"You in charge?","You ever want Julius' job?","You ever think about running the Saints yourself?","If Julius handed you the Saints tomorrow, would you take 'em?"},
 {"You see me giving speeches?","I like being the guy he asks first.","Yeah. And then I see how many people wait outside his door every morning.","Some days. Then I wonder if I'd know who was still telling me the truth."},
 {"I'd listen.","You'd be good at it.","You know I'd tell you straight.","You wouldn't have to wonder about me. I'd tell you."},
 "Remember you said that.","I know. That's why I asked you.",
 {"Bad idea.","Keep your day job.","You'd miss getting your hands dirty.","You'd last a week before you started sneaking out on jobs."},
 "Relax. Nobody's packing his things.","I'd take you with me. Let somebody else answer the phone.",1)

add("Aisha","sleeve",
 {"Your album cover?","Who picks your clothes?","Who picked that suit on the album cover?","That big silver suit on the cover. Whose idea was that?"},
 {"The suit? Mine.","Me. They wanted a little red dress.","I picked the suit. You should've seen their faces when I came out.","Six hours in heels. I put my sneakers on and that's the shot they used."},
 {"Looks good.","I like the suit.","I knew that was you.","I bought that one. You looked like you were having fun."},
 "Thank you. Tell my sister.","I was. My sister was behind the camera doing my whole routine.",
 {"Too big.","Could fit two people.","How'd you dance in that thing?","I thought you were hiding your whole band in there."},
 "Good. I had room to breathe.","Just the drummer. He likes to travel cheap.",1)
add("Aisha","fame",
 {"Being famous?","What's fame like?","What's the strangest thing about being famous?","You ever wish you could trade places with somebody in the crowd?"},
 {"You want a turn?","You'd hate it. They'd make you talk.","You'd have a hit record and still be standing in line at the bank.","First time somebody sells a picture of you eating, you'd want out."},
 {"I'd manage.","I'd take the money.","I'd get somebody to talk for me.","I'd make you do the interviews. You know what I'm thinking."},
 "They'd get a whole album out of that shrug.","Oh, I know. That's why you don't want me doing those interviews.",
 {"Keep it.","You can have it.","I like eating in peace.","I'd miss being able to go out for a burger with you."},
 "That's what I thought.","You know what I miss? Sitting by the window.",2)
add("Aisha","airplay",
 {"Your own songs?","Still listen to your songs?","You still listen when they play you on the radio?","You turn it down when Johnny's here. What about when you're alone?"},
 {"Depends on the song.","If they play the whole thing. That DJ talks over my verse.","Sometimes I wait for the dedications. I wanna know who they're playing it for.","Sometimes I leave the radio on just to hear 'em say my name."},
 {"Turn it up.","I'll leave it on.","Next time we'll listen to the whole thing.","Next time we're out, I'll call in and ask for one."},
 "Only if you let me sing.","Use a different phone. They know this number.",
 {"Skip it?","Want me to change it?","I'll let you pick what we listen to.","We could put a tape on. Just us, no DJ."},
 "Let me hear the first few bars.","Yeah. I could go for a ride.",1)
local studio=M.rows.Aisha.here
studio[#studio-2].after={"vk01"}
studio[#studio-1].after={"vk03a"}
studio[#studio].after={"vk02","vk01"}
local index={}
for name,places in pairs(M.rows) do index[name]={} for place,list in pairs(places) do for _,r in ipairs(list) do
 assert(not index[name][r[1]]);index[name][r[1]]=r;r.place=place
end end end
function M.is(i) return type(i)=="string" and i:sub(1,5)=="talk." end
local function find(name,i) return index[name] and index[name][i:sub(6)] end
local function clock(s) return s.data.clock or 0 end
local function roll(s,key) return require("inner_replay").roll(s,key) end
-- Once at each level of trust, and once more after hours of play.
function M.ready(s,w,name,i,visit)
 local r=find(name,i)
 if w.rooms and visit and name=="Dex" and (i=="talk.map" or i=="talk.wrong") and w.rooms.Dex~="planning" then return false end
 if not r or r.place~=(visit and "here" or "text") then return false end
 for _,id in ipairs(r.after or {}) do if not (w.past or {})[id] then return false end end
 for _,id in ipairs(r.before or {}) do if (w.past or {})[id] or w[id] and w[id]~="unstarted" then return false end end
 for _,n in ipairs(r.away or {}) do if w.guests and w.guests[n] then return false end end
 local t=(s.data.talked or {})[name.."."..r[1]]
 return not t or s:level(name)>t.level and clock(s)-t.at>=600 or clock(s)-t.at>=M.again
end
-- The layout the rest of the conversations have (inner_progress).
function M.topic(s,name,i)
 local r,l=find(name,i),s:level(name)
 if not r then return end
 local h=l<3 and 2 or 3
 local a,b,said=r[4],r[5],r[3][l]
 return {i,r[2][l],said,said,{a[1][l],a[h],a[h]},{b[1][l],b[h],b[h]},said,{a[h],b[h]},r[2][l],said,said}
end
-- What an answer is worth, once for every level.
function M.points(name,i,choice)
 return find(name,i).best==choice and 3 or 1
end
-- The level is the one the talk was had at: an answer that earns the next level opens the talk again.
function M.answered(s,name,i,level)
 s.data.talked=s.data.talked or {}
 s.data.talked[name.."."..i:sub(6)]={level=level or s:level(name),at=clock(s)}
end
-- Told apart from the talks themselves: who was seen in person a moment ago.
function M.met(s,name) s.data.met=s.data.met or {};s.data.met[name]=clock(s) end
function M.recent(s,name) local at=(s.data.met or {})[name];return at~=nil and clock(s)-at<M.since end
-- What there is to say now. Dealt for half an hour of play at a time, a few of them, and what has been said is gone.
-- ok(i): whether it can be said at the moment. question: whether they have something to ask.
function M.hand(s,w,name,visit,ok,question)
 s.data.deals=s.data.deals or {}
 local place=visit and "here" or "text"
 local key=name.."/"..place
 local h=s.data.deals[key]
 if not h or clock(s)-h.at>=M.rest or clock(s)<h.at then
  if not visit and M.recent(s,name) then return {} end
  local n=(h and h.n or 0)+1
  local size=M.size[place]
  local most=size[1]+roll(s,key.."/size/"..n)%(size[2]-size[1]+1)
  local list={}
  local P=require("inner_progress")
  -- What happened comes up face to face. By text only with somebody who cannot be met.
  if visit or not P.present(s,w,name) then
   local story=require("inner_stories").next(s,w,name)
   if story and ok(story) then list[#list+1]=story end
   if ok("roots") then list[#list+1]="roots" end
  end
  if question then table.insert(list,1,"ask") end
  local all={}
  for _,r in ipairs(M.rows[name][place]) do
   local i="talk."..r[1]
   if M.ready(s,w,name,i,visit) and ok(i) then all[#all+1]={i,roll(s,key.."/"..n.."/"..r[1]),#all} end
  end
  table.sort(all,function(a,b) if a[2]~=b[2] then return a[2]<b[2] end return a[3]<b[3] end)
  for _,v in ipairs(all) do if #list<most then list[#list+1]=v[1] end end
  h={at=clock(s),n=n,list=list}
  s.data.deals[key]=h
 end
 local out={}
 for _,i in ipairs(h.list) do
  if i=="ask" then if question then out[#out+1]=i end elseif ok(i) then out[#out+1]=i end
 end
 return out
end
-- One of the list, never the same twice in a row.
local function next_(s,id,list)
 s.data.rotations=s.data.rotations or {}
 local n=s.data.rotations[id] or roll(s,id)
 s.data.rotations[id]=n+1
 return list[1+n%#list]
end
function M.busyLine(s,name) local l=s:level(name);return next_(s,"busy."..name..l,M.busy[name][l]) end
-- The player writes to somebody they just talked to: once, they get told so.
function M.joke(s,name)
 return M.recent(s,name) and (s.data.joked or {})[name]~=s.data.met[name]
end
function M.answerJoke(s,name)
 if not M.joke(s,name) then return end
 s.data.joked=s.data.joked or {}
 s.data.joked[name]=s.data.met[name]
 local level=s:level(name)
 local h=level>2 and 2 or 1
 local text=next_(s,"just."..name..h,M.just[name][h])
 local d=s.data.history
 d[#d+1]={who="Playa",id="just.ask",text=M.ask.minute[level],channel="sms",contact=name}
 d[#d+1]={who=name,id="just."..name,text=text,channel="sms"}
 return text
end
return M
