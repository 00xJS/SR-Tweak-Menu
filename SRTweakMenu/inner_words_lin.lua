return {
 asks={
  {key="brake",best=2,quick=true,
   ask={
    {"Something runs out in front of you. What do you do?","Quick. Guy in the road. Brake or steer?"},
    {"Say a truck stops dead in front of you. What do you do first?","Everybody's got a bad habit when they panic. What's yours, brake or wheel?"},
    {"I can tell everything about somebody from this. Car pulls out on you. What do you do?","They all tell me they can drive. So somebody cuts you off at eighty. Brake or steer?"},
    {"Somebody pulls out on you at ninety and I'm sitting right there. Brake or steer?",
     "Grown men lie to my face when I ask this. Something's in the road. What do you do?"}},
   say={
    {"Brake.","Brake. Hard. Every time.","Brake. I know it's wrong. My foot gets there before I do.",
     "Brake. With both feet. I'm brave about everything except that."},
    {"Steer.","Wheel. I look for a gap.","Steer. I look at the gap, not the guy.",
     "Steer. There's always a gap. Sometimes it's a sidewalk."},
    {"Hit it.","Neither. I just hit it.","I hit it. I've tried the other ways and I still hit it.",
     "I hit it. I close my eyes first, so it's not like I enjoy it."}},
   reply={
    {{"So does everybody. That's why I pass everybody.","Great. You'll stop right in front of it and wave."},
     {"At least you know. Most guys swear they don't, and then I smell their brakes.","Look where you want to go, not at what you're scared of. That's free. The next one costs."}},
    {{"Huh. Okay. That's the right answer.","Who told you that? No, don't ruin it."},
     {"That's it. That's the whole thing. I know racers who don't know that.","Say that again, slower. I want to write it down and hit people with it."}},
    {{"Not in my car, you don't.","You're why I can't get insurance."},
     {"That explains your fender. And your other fender.","I'm not mad. I just need you to never, ever borrow my car."}}},
   later={
    "Cab pulled out on me today. I went around. I thought of you, sitting there, stopped.",
    "Squeezed between two buses today. I could hear the paint thinking about it.",
    "There's a bumper in the middle of the road by the bank. I figured you were in the area."}},

  {key="radio",best=1,
   ask={
    {"You drive with music, or what?","What's on the radio when it's just you?"},
    {"What do you drive to? If it's embarrassing, I want it more.","Guy at a light today was crying to a love song. Big guy. What do you play?"},
    {"You can tell if somebody can drive by what's on the radio. So what's on yours?","Nobody picks their own music. They just get stuck with it. What are you stuck with?"},
    {"It's four in the morning, it's just you and the road. What's playing?",
     "If I ever get in your car and it's bad music, I'm getting out moving. What's on?"}},
   say={
    {"Nothing. Just engine.","Nothing. I like hearing the car.","Nothing. The car tells you what's wrong, if you shut up.",
     "Nothing. I drive around all night listening to a fan belt. I'm fun."},
    {"Love songs.","Slow songs. Don't tell Johnny.","Slow songs. The kind where he's sorry. He's never sorry enough.",
     "Slow stuff. A guy begging his wife to come home. I do both parts."},
    {"Whatever's on.","Whatever the last guy had on.","Whatever was on when I stole it. You learn a lot about people.",
     "Whatever the last guy had. One had a tape teaching him to say no."}},
   reply={
    {{"Good. The engine's already talking. People just play over it.","Finally. You know how many knocks I've heard that nobody else did?"},
     {"See, that's why I let you stand near my car.","You hear a whistle at sixty, call me. Don't call a guy. Call me."}},
    {{"You? Huh. I won't tell anybody. I'll tell Johnny.","That's the saddest thing I've heard all day, and I was at work."},
     {"I know that one. She never comes back. I've had it on for a month.","If I hear you singing at a red light, I'm calling the cops."}},
    {{"So you've got no taste and no guilt. Okay.","Somebody out there misses that CD."},
     {"I popped a guy's tape once and it was him practicing asking for a raise.","Never look in the glove box, either. That's how you end up feeling bad."}}},
   later={
    "Drove home with it off, like you do. Heard a bearing going. So thanks. There's my weekend.",
    "One of your slow songs came on. I sat through the whole thing. I'm furious.",
    "Took a guy's car. Same song on both sides of the tape. I get it now."}},

  {key="tenhours",best=3,
   ask={
    {"Ten hours in a car. Which one of us do you take?","Long drive. You have to bring one of the crew. Who?"},
    {"You're stuck in a car all night with one of us. Pick.","Dex says he'd take Julius. He's kissing ass. Who'd you take on a long drive?"},
    {"Full tank, ten hours, one passenger, and you have to listen to them. Who?","Say you've got to drive all night and somebody has to keep you awake. Which one of us?"},
    {"Say you get one day out of this town. One car, two seats. Who's in the other one?",
     "I did ten hours once with a guy who hummed. Never again. Who would you take?"}},
   say={
    {"Johnny.","Johnny. At least I'd stay awake.","Johnny. I'd never be bored and we'd never be invited back.",
     "Johnny. He'd start a fight at every gas station and I'd get snacks."},
    {"Troy.","Troy. He knows every road.","Troy. He'd know every exit and he'd never ask what I'm thinking.",
     "Troy. He packs napkins. I don't know what that says about me."},
    {"You.","You. You'd want to drive anyway.","You. You'd drive, I'd shut up, and we'd be there in six.",
     "You. I'm not spending ten hours with somebody who brakes."}},
   reply={
    {{"He'd need to pee in twenty minutes. He'd lie about it, too.","Bring cash. He's going to break something and smile at you."},
     {"He drums on the dash. The whole way. With a gun. You'd come home deaf.","I'd leave him at a rest stop by noon. I'd go back for him. Eventually."}},
    {{"He'd do the speed limit. You'd die of old age in there.","He'd tell you to put your seat belt on. Then he'd check."},
     {"He carries road flares. I asked for a light once and he had to think about it.","He's good company. He asks a lot of questions, though. You ever notice that?"}},
    {{"Nice try.","You're not touching the radio, and I'm not stopping."},
     {"Right answer. You're still peeing in a cup. I don't pull over.","I'd have said you, too. Shut up. Don't make a thing of it."}}},
   later={
    "I asked Johnny who he'd take. He said you. Then he said the shotgun.",
    "Troy says he'd want to leave by five in the morning. You picked him. Enjoy.",
    "About that ten-hour drive. I get the wheel, I get the music, you get the gas."}},

  {key="leave",best=1,
   ask={
    {"You ever think about just leaving?","Full tank, nobody looking for you. You ever think about going?"},
    {"I filled up this morning and thought, I could just keep going. You ever do that?","If you left tonight, who'd notice first? You ever think about it?"},
    {"You could be three states over by morning and nobody'd stop you. You think about that?","Sat at a green light today till somebody honked. I was thinking about leaving. You ever?"},
    {"If I said let's go, right now, no bag, nobody knows. Would you?",
     "Some nights I drive to the edge of town and sit there with it running. You'd go, right?"}},
   say={
    {"All the time.","Every time I get gas.","All the time. I get as far as picking the music.",
     "In a second. I'd ask what you did around the state line."},
    {"Go where?","And go where? My stuff's here.","And go where? Everyone who'd notice I'm gone is here.",
     "Go where? It took me this long to find people I can stand."},
    {"I'd come back.","I'd get hungry and come back.","I'd come back. I'd say I forgot something.",
     "I'd go. Then I'd start wondering who was feeding Johnny."}},
   reply={
    {{"Yeah. Me too. I get as far as the last light.","So what stops you? No, don't tell me. I've got to go back to work."},
     {"Okay. I'm not saying tonight. I just like knowing.","Good. Keep half a tank in it. I mean it."}},
    {{"Anywhere with a corner worth taking.","That's the problem. Everywhere else is the same gas station."},
     {"Yeah. I hate that you're right about that.","I can't tell if that's sad or if it's the nicest thing you've said."}},
    {{"Then you didn't leave. You ran an errand.","Why the hell would you come back here? Yeah, I probably would too."},
     {"Yeah. I'd make it to breakfast. Then I'd miss yelling at these idiots.","You ruin everything. I was feeling all free and shit."}}},
   later={
    "I've still got a full tank. I'm just telling you.",
    "I thought of a place. It's got hills. I'm not telling you where till you're in the car.",
    "I left town yesterday. For about an hour. Then I got hungry. Shut up."}},

  {key="drivers",best=2,after={"wr02"},
   ask={
    {"Those guys in Chinatown. Could any of them drive?","That race. Was anybody good? Before they blew up."},
    {"Be straight with me. Was anybody in that Chinatown race any good?","They all told me they were the best. So who could drive? In Chinatown."},
    {"I had to stand around listening to those guys brag. That race. Could any of them back it up?","Everybody asks about the explosions. Nobody tells me about the driving. Was anybody good?"},
    {"I knew every car in that race and I never got to see one run. Were any of those guys good?",
     "I can't ask anybody else this. That night in Chinatown. Could any of those assholes drive?"}},
   say={
    {"No.","No. They just had money.","No. Nice cars, though. They drove them like rentals.",
     "No. They had all that car and they were scared of it."},
    {"One of them.","One guy. He took it clean.","One. He braked late and never touched the curb. I felt bad.",
     "One. I looked over and he was smiling. He was having a great race."},
    {"Not for long.","Yeah, up until the last part.","Up until the last stretch, sure. After that I'd say no.",
     "They were great right up to our part. Then it got sloppy."}},
   reply={
    {{"I knew it. All that money and no hands.","Figures. I've seen them park."},
     {"That's what I figured. I just wanted to hear it from somebody who'd know.","Then it's just the cars I'm sad about. I can live with that."}},
    {{"Shit. ...Okay. Thanks.","Yeah. I think I know which one."},
     {"I know who that was. He asked me about tire pressure once. He said please.","Don't tell me what color the car was. I don't want to know."}},
    {{"You're an asshole. I laughed, but you're an asshole.","That's dark. I'm keeping it."},
     {"God. Don't make me laugh. I knew their girlfriends.","I asked for a driving opinion and I got an obituary."}}},
   later={
    "One of them told me he'd have won that race in Chinatown. I said sure. He wasn't even in it.",
    "I thought about that guy again. The one who could drive. Fuck. Anyway.",
    "Somebody asked if I'd seen those guys around. I said not lately. I had to go stand outside."}},

  {key="door",best=1,after={"wr03"},
   ask={
    {"You shot my car. Why?","I told you not to mess up my car. You put two in it. What the hell?"},
    {"Two holes. In my door. I'd like to hear about that.","You had a whole street to shoot at and you picked my door. How come?"},
    {"I sanded that door for two nights. You can still see where. So why my door?","Donnie fell for it. Great. You still didn't have to hit paint. Explain it to me."},
    {"I saw you in the mirror. You shot my car and then you smiled. What was that?",
     "I've forgiven people for less. No, I haven't. Why'd you shoot my door?"}},
   say={
    {"Looked real.","You said make it look good.","You said make it look good. Nobody misses a car that close.",
     "You said make it look good. A clean car would've been suspicious."},
    {"I missed.","I was trying to miss.","I was trying to miss. I'm a lot better when I'm not trying.",
     "I aimed to miss. You drove into it. I've been meaning to say."},
    {"Felt good.","You should've seen your face.","You swore so loud I heard it over the gun. Worth it.",
     "I'd had a long day and you looked so proud of that paint."}},
   reply={
    {{"I said look good. I didn't say look like a crime scene.","Next time act with your own car."},
     {"Fine. It worked. I hate that it worked.","He bought it because of the holes. Don't ever tell anybody I said that."}},
    {{"You missed into it?","That's worse. You get that that's worse?"},
     {"I've seen you shoot. You hit what you want. Try again.","So I'm alive because you're bad at this. Good to know."}},
    {{"I'm going to remember that. I've got a key and you've got a car.","Did you have a nice time? Good. I hope it was worth a door."},
     {"You're an asshole. ...It was a little funny. The second one wasn't.","You owe me a door. I'm picking which car it comes off."}}},
   later={
    "Donnie offered to fix those holes for free. I said no. I'm starting to like them.",
    "I told Johnny you missed. He asked if you needed a hug.",
    "I keyed your car. No, I didn't. Go look anyway."}},

  {key="dude",best=3,after={"wr04"},
   ask={
    {"Do I sound like them yet?","I've been around those guys too long. Is it showing?"},
    {"I caught myself nodding at something Price said. Do I sound like them?","Troy says you hang around people long enough, you turn into them. Am I?"},
    {"I laughed at one of their jokes today and I wasn't acting. Am I starting to sound like them?","I get home and I can't turn it off. The voice, the laugh. You hear it on me?"},
    {"Don't be nice about it. When I walk up, do you see me or do you see one of them?",
     "If I start turning into one of those guys, you'd tell me. So tell me. Am I?"}},
   say={
    {"No.","No. You still hate everybody.","No. None of them could insult me like you do.",
     "It's still you. Nobody over there makes me feel this dumb."},
    {"A little.","Only when you talk about rims.","A little. You leaned on a car and nodded for an hour.",
     "A little. You called my car sick. I looked around for the real you."},
    {"You said dude.","You said dude. Twice.","You said dude on the phone. I checked if it was your number.",
     "You said dude last week. I almost called Julius."}},
   reply={
    {{"Good. Keep checking.","You'd tell me, though. Right? ...Okay."},
     {"Good. That's good. I had a shitty day, that's all.","Thanks. Don't go soft on me. I can't tell who's kidding anymore."}},
    {{"I'm going to go wash my mouth out.","Shit. I heard it, too."},
     {"Okay. Next time I do it, hit me. Not hard. Hard enough.","That's Price. He does that. Goddamn it."}},
    {{"I did not.","Take that back. Take it back right now."},
     {"I have never said that word in my life. ...When?","If I say it again, take my keys. I mean it. I don't deserve them."}}},
   later={
    "Price told me I'm one of the guys. I'm telling you so you can talk me down.",
    "I went a whole day without nodding at anybody's engine. I'm exhausted.",
    "I haven't said it in four days. I'm counting. Don't laugh."}},

  -- sore: the answer that makes them stop talking for a while.
  {key="soft",best=1,sore=3,quick=true,after={"wr02"},before={"wr06"},
   ask={
    {"You ever think I'd sell you out?","Quick. Do you trust me or not?"},
    {"I'm with those guys every day. You ever wonder whose side I'm on?","Don't think. Am I still one of you?"},
    {"Some guy asked if I'd gone over for real. What would you have said?","Fast answer. Would you bet your life I'm still a Saint?"},
    {"I need to hear it from you. Do you think I've switched sides?","No thinking. If somebody said I flipped, would you believe it?"}},
   say={
    {"No.","No. Not for a second.","No. You can't stand anybody enough to join them.","Never. You'd have complained about it to me first."},
    {"I trust you.","I trust you. Drive safe.","I'd bet my life on it. I sort of do, every week.","I let you drive with my eyes closed. That's my answer."},
    {"Maybe.","I've wondered about it.","I've wondered. You do like their cars more than us.","Honestly? If they paid better, I figure you'd be gone."}},
   reply={
    {{"Good. That's all.","Okay. You can go back to being annoying."},{"That's the right answer. I hate how much I needed it.","I would have. Loudly. For an hour."}},
    {{"Don't get mushy.","Okay. Thanks. Forget I asked."},{"You close your eyes? Never mind. Thank you.","Shit. Okay. Don't say things like that while I'm working."}},
    {{"Wow. Okay. Fuck you.","I'm out there alone for you, and that's what I get."},{"I smile at those assholes for you people. Don't talk to me.","From you. I can't believe I got that from you."}}},
   later={
    "Somebody asked about me again and I thought of you saying no. It helped.",
    "You bet your life on me. Don't make it a habit. I'm bad with other people's stuff.",
    "I'm over that thing you said. Mostly. Don't say it again."}}
 },

 quiet={
  {"Great talk.","Hello? I asked you something. Okay.","Fine. Don't tell me."},
  {"Nothing? Really?","I'm going to make something up and tell people you said it.","That's okay. I didn't want to know. I did, but it's okay."},
  {"You do this on purpose so I'll keep talking. It works, too. Asshole.","That bad, huh?","Say \"pass\" like a normal person."},
  {"I'm counting that as a yes. Whatever that does.","You're the only person I know who can make nothing sound rude.","Fine. I'm asking again when you're tired."}},

 hi={
  {"What.","Stand upwind or don't stand here.","If this is about a car, talk. If it isn't, keep walking."},
  {"Oh. It's you. Fine.","I'm on a break. Make it good.","You walk like you're about to steal something."},
  {"Hey, you eat yet? I was gonna grab something.","Took you long enough. I'm on my third one.","Don't get close. I smell like a gearbox."},
  {"Hey. Come sit with me a minute. It's been a long day.","Good, you're here. I was about to be nice to somebody.","There you are. Next time you're out that late, call me."}},

 again={
  {"What now?","You just left."},
  {"Did you forget how leaving works?","Okay. What'd you forget?"},
  {"Back already? I didn't even get to talk about you.","You all right? You looked like you wanted to say something."},
  {"Stand here if you want. You don't need a reason.","It's been a minute and a half. You missed me that bad?"}},

 bye={
  {"Yeah, bye.","Good. Go."},
  {"Go. Before somebody thinks we're friends.","Later. Check your oil."},
  {"Drive like I'm watching.","Text me if you see anything fast."},
  {"Get out of here, you're ruining my bad mood.","Go on. And use second gear. It's not decorative."}},

 cutin={
  {"Do you mind?","We're talking. That's what this is."},
  {"Good timing. Tell this idiot I'm right.","Hang on. No, stay. I just have to finish insulting somebody."}},

 notice={
  hurt={
   {"You're leaking.","Is that yours? Keep it off my boots."},
   {"Jesus. Sit down. Who did that? What do they drive?","You look like you went through a windshield. Did you? Don't lie to me."}},
  armed={
   {"Put that away. I've had enough guys waving things at me today.","Who's that for? If it's me, get in line."},
   {"Is somebody here, or are you just being dramatic?","Shoot somebody or put it down. I'm trying to have a smoke."}},
  late={
   {"It's the middle of the night. What's wrong with you?","Nobody out at this hour is doing anything smart. Hi."},
   {"You should be asleep. So should I. So shut up.","The roads are finally empty and you're standing here. Why?"}},
  early={
   {"Is it morning? Fuck.","Don't talk to me yet."},
   {"I haven't been to bed, so for me you're late.","You look terrible. Good morning."}}},

 alone={
  "Last one. I swear to God, this is the last one.",
  "Third and fourth are too close. That's what it is. Third and fourth.",
  "\"Sweet ride, Lin.\" Yeah. Thanks. Drop dead.",
  "If it's not the plugs, it's the wire. If it's not the wire, I'm burning it.",
  "Left it in neutral. No, I didn't. ...Did I?",
  "It's running rich. Of course it's running rich. I touched it last.",
  "Eleven bucks for a gasket. Eleven.",
  "Smile, Lin. You'd be so pretty if you smiled. Fuck."},

 ride={
  ask={"Want to ride?","Feel like going for a drive?","Come for a drive. You pick the road.","Come on. You can complain about my shifting."},
  yes={
   {"Sure. Impress me. I doubt it.","Okay. Keys. Let's go."},
   {"Thank God. Yes. Go.","You're driving? This should be funny."},
   {"Yes. I've been standing still for an hour and I'm starting to itch.","Fast car or your car?"},
   {"I was already walking to the car, stupid.","Yes. If you say \"buckle up\" like Troy, I'm taking a cab."}},
  text={
   {"Ultor Dome. The parking lot. Don't make me wait.","I'm at the Ultor Dome. You've got ten minutes."},
   {"Ultor Dome. I'm the one leaning on something expensive.","Come get me at the Ultor Dome before one of these guys asks for my number."},
   {"Ultor Dome. I'll be the one not smiling.","Ultor Dome. Come get me before this asshole asks for my number again."},
   {"Ultor Dome. Run a light if you have to. I need out of here.","I'm at the Ultor Dome and I'm bored and I've got opinions. Hurry up."}},
  no={
   {"No. Busy.","Not now. I've got a thing."},
   {"Can't. I'm stuck here being charming.","Ask me later. I'm in the middle of a cigarette."},
   {"I can't, and I hate it. Go do something stupid for me.","Not now. Somebody has to stay here and hate everybody."},
   {"I'd kill to. I've got a list. Later.","No. And if you take somebody else, I'll smell it on the seat."}},
  details={
   {"Fast. Don't hit anything. That's it.","Quick and clean. You know those words?"},
   {"Keep it moving. If I can read the signs, you're too slow.","I want corners. And I want both fenders when we're done."},
   {"Get it sideways, then get it back. The second part's where people hit buildings.","Fast, no dents, no stopping to think. I've been thinking all day."},
   {"Scare me. Don't scratch it. I know that's hard. That's why I'm asking you.","I want to go so fast I forget what I told everybody today."}},
  start={
   {"Don't touch the seat. Just go.","What are you waiting for? Go."},
   {"Who taught you to use a clutch? Nobody? Thought so.","Listen to that idle. Who hurt this car?"},
   {"Nobody talk to me till third gear.","If you stall it, I'm telling everybody. I'll make calls."},
   {"God, yes. Go. Go before I have to be polite again.","Same rules. You drive, I bitch, nobody gets out till I feel better."}},
  chat={
   {"You're in the wrong gear.","Everybody in this city drives like they're asking permission.","If you see a blue car with a wing, don't wave.",
    "I've been in worse cars. Not many.","Nobody signals in this town. I respect it."},
   {"Hear that? Second gear. It's begging you.","Guys pull up next to me and think we're racing. We're always racing.","I can change oil in a dress. I've had to.",
    "Dex asked what a car like mine costs. I said \"everything.\" He wrote it down.",
    "Half my tools came from guys who said I couldn't lift them."},
   {"I smile for six hours a day. My face hurts. I'm not doing it now.",
    "Johnny taught me to throw a punch. I taught him what a clutch is. I got robbed.",
    "One of those guys irons his racing gloves. I have to look at that every day.",
    "I'm fine in a car. It's when I get out that people talk to me.",
    "You've gotten better. I'm not saying good. I'm saying I quit stomping the floor."},
   {"Nobody's asked if I'm okay in a week. Don't you start.","I could do this till the tank's empty. Then I'd make you push.",
    "If you were a car, you'd be ugly and you'd start every time.",
    "I tell so many lies in a day I have to write down who I like.",
    "Know what I like about you? You never once told me to smile."}},
  hit={
   {"That's coming out of you.","What did it ever do to you?","Nice. There's another wall up here if you missed any."},
   {"That was the suspension. You hear it now?","No. No, no, no. You had the whole road.","You can drive or you can do that. Pick."}},
  slow={
   {"Are we broken down, or is this you?","That pedal goes further. Trust me.","I didn't put on boots for this."},
   {"If I wanted to sit still, I'd go back to work.","You're doing this to hurt me.","Somebody's going to put a ticket on us."}},
  fast={
   {"There it is. Don't lift.","Okay. Now we're talking.","Huh. You do know where third is."},
   {"Yes! Keep your foot in it!","Don't you dare slow down. I just stopped being mad.","Listen to that. Shut up and listen to that."}},
  slide={
   {"Where'd you learn that?","Okay, that was clean. I'm annoyed.","Do it again. That could've been luck."},
   {"That's better than anybody I've dated.","You feel it let go? That's it. That's the whole point.","You held it. You actually held it. Look at you, you ugly genius."}},
  cops={
   {"Cops. Great. You'd better be as fast as you think you are.","Kill the lights and take the next alley."},
   {"Those things weigh two tons and they can't turn. So turn.","If I get arrested with you, I lose two jobs."}},
  gang={
   {"Don't let them see my face. Drive.","Somebody's on us. Stop looking at them and go."},
   {"If those are mine, I've never met you.","They can shoot. They can't drive. So make it about driving."}},
  good={
   {"Okay. You can come back.","Not one scratch. Write down the date.","You're not terrible. Somebody should've warned me."},
   {"My hands are shaking. Good shaking. Shut up.","I didn't correct you for five whole minutes. You notice that?","I almost asked you to go around again. Almost."},
   {"That's the best I've felt since I took this stupid job.","I forgot to smoke. The whole ride. What did you do to me?",
    "You took that last one better than I would've. If you repeat that, I'll deny it."},
   {"I hate you. That was perfect. We're doing it again.","I have to go be somebody else now. So thanks for that. I mean it.",
    "You finally drive like you listened to me. It only took forever, you moron."}},
  bad={
   {"I'm going to go lie down in the road. It'll be safer.","That car deserved better. So did I."},
   {"I've had root canals with better lines.","You're buying me a drink, and I'm not telling you what I thought."}},
  hospital={
   {"They said you'd be fine. I said that's a matter of opinion.","Nobody'll tell me how you are, so I'm asking. Don't make it weird."},
   {"I rode in the ambulance with you. He took every corner like shit. I told him.","You scared me. There. Now get up so I can hit you."}},
  arrest={
   {"You get arrested, I walk home in these boots. Think about that.","You didn't say my name in there, right? Tell me you didn't."},
   {"I told the cop you stole the car with me in it. Sorry. It worked.","How's your cellmate? Is he nice? Are you seeing him again?"}},
  abandoned={
   {"I got a ride home from a guy who talks about his ex. That's on you.","I had my good boots on. You know what? Forget it."},
   {"You left me standing there with my own thoughts. Never do that again.","I was mad for an hour. Now I'm just checking you're not in a ditch. Are you?"}}}
}
