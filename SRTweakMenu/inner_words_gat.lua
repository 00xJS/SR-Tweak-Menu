return {
 asks={
  {key="stay", best=3, after={"tss01"},
   ask={
    {"A bunch of guys jumped you in a graveyard and you came back to work for 'em. Why?",
     "Half the guys we canonize don't show up the next day. You did. How come?"},
    {"I had twenty bucks says we'd never see you again after that graveyard. Why'd you come back?",
     "You could've walked out of that graveyard and kept walking. What'd you stay for?"},
    {"We jump you, you dust off your pants, you ask what's next. I never figured that out. Why?",
     "You could be selling couches right now, with all your teeth. Why'd you stick around?"},
    {"I never asked you this. After we jumped you, what the fuck made you stay?",
     "I got a guess, but I wanna hear it. Why'd you stay with us? Don't make it pretty."}},
   say={
    {"Nowhere to be.","I had nowhere better to be.","I had nowhere better to be. Look around. That should worry you.",
     "I had no place to be and you had a roof. Most of a roof."},
    {"I owed Julius.","I owed Julius. Troy, too.","Julius and Troy saved my ass. I figured I owed them a week.",
     "I owed Julius one. I said I'd stay a week. I'm bad at counting."},
    {"To hit back.","I still wanted to hit you.","I wanted to hit you, and you looked busy that day.",
     "I stayed so I could hit you. Then you turned out okay. I'm still mad."}},
   reply={
    {{"Nobody here did. That's how you end up in a church with me.","So you were bored. Shit, me too."},
     {"Good. Guys with someplace to be always leave when it gets loud.","That's the best reason I ever heard. Dex gave me a fuckin' speech."}},
    {{"Yeah, you and everybody else on this block.","He ever bring it up? No. That's how he gets you."},
     {"That's how it goes with Julius. One favor and you're digging holes at night.","You're paid up. You been paid up. You just like it here."}},
    {{"Any time. I ain't hard to find.","Take a number. There's a guy with a pipe ahead of you."},
     {"That's the most honest thing anybody ever said to me sober.","You still want it? I'll take my glasses off and everything."}}},
   later={
    "You got someplace to be yet? No? Good. Me neither.",
    "You still think you owe somebody? Buy me a beer. We'll call it even.",
    "I been keeping my left up around you all week. I didn't forget."}},

  {key="docks", best=1, after={"tss02"},
   ask={
    {"Julius took you to the docks and left me at the church. You need me down there or what?",
     "How'd it go at the docks without me? And don't say fine."},
    {"I cleaned a clean gun for two hours while you guys did the docks. What'd I miss?",
     "I could hear the docks from the church. With the door shut. So how was it?"},
    {"I'm still pissed about the docks. Just tell me. Would it have gone better with me there?",
     "Everybody talks about the docks like it was a fuckin' party. What was it like?"},
    {"All that shooting at the docks and I'm home like somebody's grandma. You miss me?",
     "If I'm at the docks that day, does it go better, or just louder? Be honest."}},
   say={
    {"Could've used you.","We could've used you down there.","We could've used you. Troy asked where you were. Twice.",
     "We could've used you. Troy kept asking Julius why I wasn't you."},
    {"We were fine.","We did fine without you.","We were fine. It was almost quiet. People finished their sentences.",
     "We were fine. Nobody set anything on fire that wasn't already on fire."},
    {"You missed out.","You would've loved it down there.","You'd have cried. Three gangs, one parking lot, no waiting.",
     "You'd have loved it. They were shooting each other when we pulled up."}},
   reply={
    {{"Say it louder. I want everybody to hear that.","See? I said that. I said that before you even left."},
     {"Troy said that? Huh. Okay. He can stay.","Next time don't clear it with anybody. Call me. I'm already in the car."}},
    {{"Fine. You were fine. Go be fine someplace else.","You came back. That ain't the same as fine."},
     {"Bullshit. You looked over your shoulder for me. Once. I'll take once.","That sounds fuckin' awful. I'm glad I stayed home."}},
    {{"I know! You think I don't know that?","Stop. You're making it worse."},
     {"All of 'em in one place. I'd have thanked 'em for coming.","I'm gonna be eighty years old and still pissed about this."}}},
   later={
    "I told Dex you needed me at the docks. He's sick of hearing it.",
    "Somebody asked me about the docks. I said they did fine without me. Asshole.",
    "Went down to the docks. Stood there. Nobody. You were right, I'd have loved it."}},

  {key="carry", best=2, quick=true,
   ask={
    {"You only get one thing to bring to a fight. What is it?",
     "What do you grab first when shit goes bad?"},
    {"Twenty guys, just you, one thing in your hand. What is it?",
     "You're going someplace ugly and you get to carry one thing. What do you take?"},
    {"Some nights I stand in front of my guns for an hour. What do you take, if it's one thing?",
     "It's stopping power or having a good time. I can never fuckin' decide. What do you bring?"},
    {"I'm packing for both of us. You get one thing. What do you want?",
     "One day they're gonna send enough guys for both of us. What do you want in your hand?"}},
   say={
    {"A shotgun.","Shotgun. I don't aim that good.","A shotgun. I like it when people decide to leave by themselves.",
     "A shotgun. You rack it one time and everybody's got other plans."},
    {"A bat.","A bat. It never jams.","A bat. It never runs out and the neighbors don't call anybody.",
     "A bat. You find out real fast who actually wanted to be there."},
    {"Car keys.","My car keys. I'm not stupid.","Car keys. You start the fight, I'll keep it running out front.",
     "The car keys. Somebody has to drive you to the hospital, Johnny."}},
   reply={
    {{"Loud and simple. I ain't mad at it.","Good. Stand next to me with that. Not behind me."},
     {"See, I hate it when they leave. I came all the way down there.","Biggest gun in the room and you want everybody to go home. You worry me."}},
    {{"Wood or metal? Don't tell me. Wood.","You gotta look a guy in the eye with a bat. I like that about you."},
     {"That's the right answer. I been asking people for years and nobody ever gets it.","Nobody bluffs a bat. I seen guys bluff a gun all day."}},
    {{"That's leaving. I asked about fighting.","Fine. Keep it running. I'll be out when I'm out."},
     {"You'd hit six guys on the way to get me. Don't act all responsible.","Alright, but you gotta come in and get me. I never leave on my own."}}},
   later={
    "Found you a box of shells. I put your name on it so Dex don't count 'em.",
    "Got a new bat. Don't touch it. I wanna break it in on somebody special.",
    "Walked out of a fight last night and had no ride. Thought about you and your fuckin' keys."}},

  {key="sleep", best=1,
   ask={
    {"You ever feel bad about any of 'em? The guys you dropped?",
     "You lose any sleep over this shit?"},
    {"Some guys puke after. Some guys get hungry. You feel anything?",
     "You ever lie there at night and see some guy you shot?"},
    {"You ever see their faces at night? I tried once. I got nothing.",
     "Somebody told me this shit's supposed to bother you. Does it bother you?"},
    {"You can tell me. All the guys we put down. Any of 'em stick with you?",
     "I slept nine hours after the last one. That's fucked up, right? You lose any sleep?"}},
   say={
    {"Not really.","No. They were shooting at me.","No. They had all day to not shoot at me.",
     "No. Everybody I ever shot was in the middle of shooting me."},
    {"Sometimes.","Sometimes. The ones who looked surprised.","Some nights. It's never the ones I'd expect, either.",
     "Some nights. Never the big fights. It's always a guy who looked lost."},
    {"I stay busy.","I try not to sit still.","I don't stop long enough to find out. You've seen me drive.",
     "I keep moving. It hasn't caught up with me yet, and I run lights."}},
   reply={
    {{"Okay, good. So it ain't just me.","Huh. Everybody else acts all sad about it first."},
     {"Exactly. Guy points a gun at me, he already did half the work.","Good. Then we don't gotta go sit in a circle and talk about it."}},
    {{"Good. Just don't let it slow your hand down.","You should talk to Troy. He looks like that every day."},
     {"Hang on to that. I mean it. I think I dropped mine someplace.","Next time one of 'em wakes you up, call me. I'll come over and shoot him again."}},
    {{"That's what I do. I just like it more than you.","Good. I'll find you something to do."},
     {"When it catches up, make sure I'm in the car.","If it ever gets you, send it to my place. I wanna see what it looks like."}}},
   later={
    "I thought about what you said, about not feeling bad. Then I had lunch.",
    "You sleeping? I ain't worried. You just look like shit.",
    "You still running around so you don't gotta think? Good. Don't stop on my account."}},

  {key="behind", best=2, after={"vk05"},
   ask={
    {"That police station. Next time only one of us gets out, who stays?",
     "Next time there's one window and two of us, who stays in the room?"},
    {"I yelled go and you went. That's one for me. Who stays next time?",
     "Say we walk into another Tony. Somebody's gotta keep him busy. Who?"},
    {"I'd do that station again tomorrow. I just wanna know who stays next time.",
     "I can't run for shit on this leg. So who stays behind if it happens again?"},
    {"We're gonna end up in another room like that one. You know it. So who stays?",
     "Dex wants a rule for who gets left when it goes bad. I said I'd ask you."}},
   say={
    {"I'll stay.","I will. You did last time.","I will. You had your turn, and you walk funny now.",
     "I stay. You've had your turn getting shot in the leg. Share a little."},
    {"Nobody stays.","Nobody. We both walk out.","Nobody. I came and got you once. I'm not making it a habit.",
     "Nobody stays. I had to take Tanya shopping to get you back last time."},
    {"You.","You. You're better at it.","You. You had more fun than me, and you were bleeding.",
     "You. You insulted a guy holding a shotgun. I can't top that."}},
   reply={
    {{"No you won't. I say run, you run.","Nah. One of us is already fucked up. Keep it on one guy."},
     {"You try it, I'll shoot you in the ass so you gotta leave.","Don't you ever. You know how many people I'd have to kill? I'd be tired."}},
    {{"I like it. Somebody always stays, though.","Good. Then find me a place with two windows."},
     {"You drove that bitch all over town and never shot her. That's love, man.","Alright. We both walk. I'm going last, and that ain't up for a vote."}},
    {{"Goddamn right. I stabbed him in the foot. Did you see that?","Yeah. I figured. Just leave the window open."},
     {"I got four good ones in before he shot me. Four.","I had more. He shot me before I got to his mother."}}},
   later={
    "I thought about you staying next time. No. Final answer. Fuck you.",
    "Looked at a place today. Two windows. One each. See? I listen.",
    "I been working on what I say to the next guy with a shotgun. It's real good."}},

  {key="yellow", best=3, after={"vk06a"},
   ask={
    {"That day in yellow. What'd you like best?",
     "We wrecked half of downtown dressed like Kings. What was the best part?"},
    {"Dex said no murdering and it was still a great day. What was your favorite part?",
     "I burned that yellow shirt, but I kinda miss the day. What was the best of it?"},
    {"That news van got everything and I can't find one fuckin' tape. What was your favorite?",
     "Ugliest shirt I ever wore, best day I had all year. What was it for you?"},
    {"When I'm old I'm gonna bore people with the yellow day. What part do I gotta get right?",
     "I try to pick one thing from the yellow day and I can't do it. You pick."}},
   say={
    {"The bowling pins.","Driving through those giant bowling pins.","The bowling pins. Somebody called that art, so I drove through it.",
     "The giant pins. I'd never gone bowling with a whole car before."},
    {"The statue.","Taking the bulldozer to that statue.","The statue. He went over so slow. He looked so disappointed.",
     "The statue. It was a nice bulldozer. I thought about keeping it."},
    {"You yelling.","You almost yelling our name.","You yelling 'the Saints' and then fixing it. On camera.",
     "You forgetting who we were. You said '3rd Street Vice Kings,' man."}},
   reply={
    {{"I been wanting to do that since they put 'em up.","Somebody got paid to make those. You believe that shit?"},
     {"Guy on the news called it a tragedy. Did he look at it before?","We should get team shirts. Not yellow."}},
    {{"He gave the city a statue of himself. Who does that?","I'd do that again right now. I'd do it on foot."},
     {"He had it coming. Nobody stands like that.","I asked Dex if we could keep the bulldozer. He left the room."}},
    {{"I fixed it. Nobody heard shit.","You try screaming for the other team. It don't come out right."},
     {"I was in the moment! Who reads the fuckin' shirt?","You tell Dex that and I'll bury you in yellow."}}},
   later={
    "They put the pins back up. Shinier. I think they want us to come back.",
    "Went by where that statue was. There's just feet.",
    "Answered the phone and almost said 'Vice Kings.' That's your fault."}},

  {key="nice", best=3, after={"vk02","vk06b"},
   ask={
    {"Eesh says I never do anything nice for her. What would you do?",
     "I gotta do something nice for Eesh. What do people do?"},
    {"I asked you about Eesh in the car and you sat there like a mailbox. So? What do I do?",
     "Eesh says the firing range wasn't nice. It was nice. What the fuck does she want?"},
    {"I already got Eesh a gun. I'm out of ideas. What do I do?",
     "How do you do something nice for a girl who's supposed to be dead?"},
    {"Don't laugh. I wanna do something right for Eesh. One thing. What is it?",
     "If somebody was bothering Eesh I'd know what to do. She's just down. What do I do?"}},
   say={
    {"Flowers.","Flowers. The kind you pay for.","Flowers. From a store. Take the price tag off first.",
     "Buy her flowers. With money. Hand them over and don't say anything."},
    {"Take her out.","Dinner. Not Freckle Bitch's.","Dinner, someplace with a tablecloth. A bib doesn't count.",
     "Take her to dinner. If it comes in a bag, you did it wrong."},
    {"Ask her.","Ask her, then listen.","She already said. Dinner and flowers. You told me that yourself.",
     "She told you what she wants, Johnny. You repeated it to me. In a car."}},
   reply={
    {{"You ever see me in a flower shop? They'd hit the alarm.","What's she gonna do with flowers? No, I'm asking."},
     {"What do they run, like four bucks? I got four bucks.","And then I just stand there? What do I do with my hands?"}},
    {{"She's supposed to be dead, man. What do I do, get a table for one?","I took her out. Twice. With fries."},
     {"Those places got a guy who watches you eat. I'd end up shooting him.","I own one tie. I choked a guy with it. I could wash it."}},
    {{"I asked. She said if I gotta ask, forget it.","That's a trap. I walked into one already this year."},
     {"Shit. She did say that. Word for word.","You were listening? You didn't even fuckin' blink."}}},
   later={
    "Bought Eesh flowers. Guy at the counter says, who died? I said nobody yet.",
    "Took Eesh someplace with a tablecloth. Big hat, back table. I only threatened one guy.",
    "Tried listening to Eesh. Took two hours. Turns out I'm an asshole."}},

  -- sore: the answer that makes them stop talking for a while.
  {key="justgun",best=1,sore=3,quick=true,after={"tss02"},
   ask={
    {"You think I'm just some guy with a gun?","Quick. Am I good for anything besides shooting?"},
    {"Somebody said I'm only here for the bodies. That what you think?","Don't think about it. You'd still hang out if I didn't have a gun?"},
    {"Guy called me a mad dog. I hit him, so whatever. Is he right?","If I couldn't shoot no more, would you guys keep me around? Fast."},
    {"I'm only asking you, and I'm only asking once. Am I just the guy who shoots people?","Say I lose both hands. You still coming by, or what?"}},
   say={
    {"No way.","No. You're funny, too.","No. You're the first one through every door for us.","No. You show up. The gun's just what you're holding when you do."},
    {"You cook?","Can you do anything else?","I don't know. Can you cook? We could use a cook.","You'd find a way to do it with your feet. I'd come and watch."},
    {"Pretty much.","That's kind of the idea.","Pretty much. That's what we keep you around for.","You're a gun with glasses on. I thought you knew that."}},
   reply={
    {{"Alright. Good. Shut up now.","Yeah? Okay. Cool."},{"Fuck, man. Don't say shit like that when I'm sober.","I do show up. Goddamn right I do."}},
    {{"I can make eggs. They're not good eggs.","Ha! I'd poison everybody."},{"With my feet! I'm gonna think about that all day.","You'd sell tickets. I know you would."}},
    {{"Wow. Fuck you too.","Yeah. Okay. I heard you."},{"I took bullets for you, asshole. Leave me alone.","I ask one real thing all year. One. We're done."}}},
   later={
    "I told a guy I'm funny, too. I had to hit him, but I told him.",
    "I tried opening a door with my foot. I'm getting there.",
    "I was gonna stay mad about that thing you said. I got bored."}}
 },

 quiet={
  {"Most people answer me.","You got a pulse? Just checking.","Fine. Keep it."},
  {"See, now I gotta guess, and I guess mean.","You do that on purpose. I know you do that on purpose.","I'd slap it out of somebody else. You get a pass."},
  {"I've had guys tied to a chair tell me more than that.","If they ever pick you up, the cops are gonna quit.","Keep it, then. I'll ask you when you're drunk."},
  {"You don't gotta say it. I know. Asshole.","I tell you everything and you give me nothing. Unbelievable.","Alright. Nobody heard me ask."}},

 hi={
  {"Don't lean on anything. It's all loaded.","You wanna borrow something, you tell me who it's for.","I know you. You're the quiet one. What?"},
  {"There you are. No blood on you. Slow day?","I was about to go do something stupid. You're just in time.","What'd you break today?"},
  {"Finally. Somebody I don't gotta explain shit to.","You walk heavy. I knew it was you before I looked.","Everybody's real calm today. It's creeping me the fuck out."},
  {"I heard tires and somebody screaming. I thought, good, you're here.","There's my favorite asshole.","Come here. I got a bad idea and I need somebody to like it."}},

 again={
  {"You again. You buying something or what?","The hell did I forget?"},
  {"Back already? Nobody else'll talk to you, huh?","What'd you forget? If it's a gun, it's mine now."},
  {"You keep coming back like I'm gonna say something smart.","Round two. Who are we mad at?"},
  {"You can just stay, you know. I ain't chargin' you rent.","What, you get ten feet away and miss me?"}},

 bye={
  {"Yeah, okay. Go do whatever the fuck it is you do.","Walk loud when you come back. I shoot at quiet."},
  {"If you find somebody who needs it, hit him once for me.","Go on. If I hear sirens I'll figure it's you."},
  {"If it gets good out there, call me. I'll leave in the middle of a sentence.","Watch your left. You always forget your left."},
  {"Don't get killed without me. That's just rude.","Where you going? I was just getting to the part with the knife."}},

 cutin={
  {"Hang on. The new one's standing there breathing.","We were talking about you. Nah. We weren't."},
  {"Good, you're here. Tell 'em I'm right.","Whatever I just said, this one'll back me up."}},

 notice={
  hurt={{"You're leaking on my floor.","What's the other guy look like? Lie if you gotta."},
   {"Who did it? I just want a name. I'll go for a walk.","Sit down before you fall down. Then tell me where he lives."}},
  armed={{"You gonna use that, or you just showing me?","Finger off the trigger. This roof leaks enough."},
   {"Don't tease me. Are we going someplace or not?","Nice. Wrong room to win with that, but nice."}},
  late={{"It's after midnight. Go home, or go hit somebody. Pick one.","Everybody still up at this hour is drunk or working. Which one are you?"},
   {"I love this hour. It's just us and the guys who deserve it.","Middle of the night and you came to look at my guns. I get it."}},
  early={{"The sun's barely up. What the fuck is wrong with you?","I ain't up early. I'm up late."},
   {"This is when you hit a place. Everybody's in their underwear. Think about it.","You sleep? I didn't sleep. Let's go wake somebody up."}}},

 alone={
  "If he comes in low, I go... no. No, I just shoot him.",
  "Too heavy. Too loud. No, that's perfect.",
  "Who put the shotgun back wet?",
  "That ain't rust. Huh. Who was that?",
  "Eleven, twelve... where the fuck's thirteen?",
  "Still pulls left. I'll let Dex borrow it.",
  "Good rug. I gotta quit wiping knives on it.",
  "Little more tape. I ain't losing another one over a wet grip."},

 ride={
  ask={"Need a lift?","Want to go for a ride?","Let's go. You and me.","Let's go cause some trouble."},
  yes={
   {"Yeah, alright. Don't be boring.","Sure. You crash, I'm grading it."},
   {"About time. I been looking at the same wall for two hours.","Let's go. I'm bringing the bat. I ain't saying why."},
   {"Fuck yes. Whose car are we wrecking?","I was about to go walk someplace, like an animal. Let's go."},
   {"I'm already up. Look how fast I got up.","You, me, and whoever's dumb enough to be in the road. Let's go."}},
  text={
   {"Outside the church. Five minutes, then I find something else to do.","I'll be out in front of the church. Slow down and I'll jump in."},
   {"Church. Out front. I'm the one holding a bat.","Pull up outside the church. If I ain't there I'm hitting somebody. Wait."},
   {"Outside the church. Bring a car you don't like.","I'm outside the church already. What, did you stop for a light?"},
   {"Church. Front steps. Hurry up, I'm starting to look like I go here.","Outside the church. I told everybody I'd be right back. That was a lie."}},
  no={
   {"Not now. I got a gun in nine pieces and I only found eight.","Can't. Ask somebody with nothing to do."},
   {"What? Shit, ask me when I can hear again.","Later. I gotta go see a guy. He don't know it yet."},
   {"Give it a while. I'm still picking glass out from last time.","I'd go, but I told Dex I'd be here. I told him twice, so now I gotta."},
   {"If I go now I ain't coming back till Thursday. Ask me later.","Not now. And you know what it costs me to say that."}},
  details={
   {"Fast. Hit some shit. That's the whole list.","Just don't stop. I fuckin' hate stopping."},
   {"If I can read the street signs, you're going too slow.","Go fast, go sideways, and if there's something in the way, good."},
   {"I want noise. I want sparks. I don't wanna sit at one fuckin' light.","Scare me. It's been a long time. Go fast, go sideways, hit things."},
   {"You know what I like. Fast, loud, and we bring back less car than we took.","Every corner sideways, every trash can's fair game, and you never touch park."}},
  start={
   {"Whose car is this? Don't tell me. Go.","Alright. Show me something."},
   {"Seat belt? No. Go. What are you looking at?","Okay. First asshole who cuts us off is mine."},
   {"Nice car. It's a shame what's about to happen.","Nobody knows where we are. I love this already."},
   {"Anybody asks, we were at church. We were, too.","Floor it before somebody comes out and gives me something to do."}},
  chat={
   {"I rode with Julius once. He stopped for a yellow. A yellow.",
    "If some asshole looks at us wrong, tell me. I'll handle it.",
    "You check your mirrors. Good. Somebody's usually there.",
    "I got shot on like four corners in this town. I should move.",
    "You don't talk. I figured you were scared of me. You scared of me?"},
   {"I look at roofs a lot. From the right one you could hold off a whole street.",
    "People ask me how many guys. I don't count. Counting's for weirdos.",
    "Troy puts his seat belt on in a parked car. I seen him do it.",
    "They put a bank on every corner in this town. It's like they're teasing us.",
    "I like a long street. You can see a guy change his mind."},
   {"Dex drew me a map once. I wrapped a gun in it.",
    "People cross the street when they see me. I wave. That makes it worse.",
    "I tried being careful for a week. Got shot anyway. So fuck that.",
    "You ever notice nobody honks at us twice?",
    "My whole life people told me to calm the fuck down. None of 'em are in this car."},
   {"Somebody's gonna write a book about us someday and fuck it up. They'll make me nice.",
    "This is nice. Nobody's telling us to slow down. Dex would've thrown up by now.",
    "I know every fence in the Row. I went over most of 'em bleeding.",
    "I trust like three people. You're one. Don't ask about the other two.",
    "Shooting's easy. It's the driving home after. I like having somebody in the car for that."}},
  hit={
   {"That thing had it coming.","Now we're driving.","Ha! I felt that in my teeth."},
   {"Do it again. I wasn't looking.","We don't need that part. Keep going.","If they wanted to keep it, they wouldn't have put it by a road."}},
  slow={
   {"I can walk this fast. I can walk this fast shot.","What are we doing? Are we parking?","Did you fall asleep? Blink or something."},
   {"If some old lady passes us, I'm getting out.","If we sit here one more minute I'm gonna rob something.","I can hear my own watch. You know how fucked up that is?"}},
  fast={
   {"There you go. There you fuckin' go.","Don't brake. Whatever you see, don't brake.","Okay. Okay! So you can drive."},
   {"That light was red, right? That was beautiful.","I can't even tell what we're passing! I love it!","If we hit anything at this speed, nobody's gonna know which one was me."}},
  slide={
   {"Whoo! Who taught you that?","My side went first. I saw the whole sidewalk.","Wider. Next one, go wider."},
   {"Sideways! That's how you go to the store!","I was looking out my window and saw where we were going!","I think I just found God. He said go faster."}},
  cops={
   {"That's all they sent? After everything we did?","Don't you pull over. I ain't dressed for court."},
   {"Get closer. I wanna see if I know this guy.","They got lights and a radio. We got you. That ain't even fair."}},
  gang={
   {"Friends of yours? No? Good.","Somebody back there wants to die. Hold it steady."},
   {"Let 'em catch up. Come on. I never ask you for anything.","Look at 'em, all nice and close together. They did the hard part for us."}},
  good={
   {"Not bad. I'd get in again.","My neck hurts. Good job.","I didn't get bored once. That don't happen."},
   {"I didn't wanna shoot anybody that whole time. It was weird. I liked it.","I can't feel my legs. That's a compliment.","That's more fun than I had all week, and I hit a guy with a chair."},
   {"That's what I needed. I was about to go yell at somebody for no reason.","I'm gonna tell everybody about that and make it sound worse.","Same time tomorrow. Get a different car. This one's scared of us."},
   {"You drive like somebody who ain't paying for it. I'm so fuckin' proud.","Let's never learn how to do that right.","I'm gonna walk in there and act like that was nothing. Look at my hands, though."}},
  bad={
   {"I've had better rides in an ambulance.","Well, that sucked. Wake me up next time we get someplace."},
   {"You drove like you had groceries. Are you okay?","I ain't mad. I just thought I was getting in the car with somebody else."}},
  hospital={
   {"They let you out yet? I still got you on my shirt.","Some drive. You got the bed, I got the bill. I ain't paying it."},
   {"I carried you half a block. You're heavy. Don't do that shit again.","You up? I been sitting in this parking lot with the engine on."}},
  arrest={
   {"I got out the other side. You gotta learn to get out the other side.","You didn't give 'em my name? Good. Then we're good."},
   {"They took you and left me standing there. I never been so fuckin' insulted.","I threw a brick at the car they took you in. It ain't bail, but still."}},
  abandoned={
   {"I waited. I don't wait. Think about that.","I'm standing out here like an asshole. Don't ever do that again."},
   {"I had to take the bus. With people. You owe me.","Either you're dead or you forgot me. Pick the right one."}}}
}
