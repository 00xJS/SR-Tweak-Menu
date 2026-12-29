-- In-person observations. Two alternatives per trust level, low to high.
local bank={
 Julius={
 hair={
 {"Haircut. Good. Now I can see who I'm yellin' at.","Somebody cleaned you up."},
 {"Damn, son. Who'd you rob for that cut?","That's sharp. Barber owe you money?"},
 {"You'll sit still for a haircut but not for a meetin'. I see how it is.","Give me that barber's name. Mine's half blind."},
 {"Look at you. I damn near forgot what you do for a livin'.","I'd know that head anywhere. Now I gotta learn it all over again."}},
 clothes={
 {"New clothes. You stealin' from anybody I know?","Better. You was embarrassin' me."},
 {"Look at you. Who died?","Careful. Dress like that, folks'll think you got sense."},
 {"First night I met you, you was flat on the sidewalk. Look at you now.","You're makin' the rest of these fools look homeless."},
 {"You're gonna make me put on a tie, and I'm gonna hate you for it.","Now that's how you walk in a room. Go out and do it again, I wasn't ready."}},
 stale={
 {"Them clothes gonna walk out of here without you.","Church got a donation box, playa. Use it."},
 {"That shirt's been here longer than the pews.","Lord rested on the seventh day. When do them pants get theirs?"},
 {"I'm openin' a window. It ain't about the weather.","I know a lady with a laundromat. She don't ask about blood."},
 {"I'd take a bullet for you, but I ain't standin' downwind of you. Go change.","There's a clean shirt in the back. That's an order, not a present."}},
 colors={
 {"You get dressed durin' a blackout?","Pick a flag, playa. One."},
 {"You look like all four gangs had a meetin' on you.","I said represent. I ain't say represent everybody."},
 {"Which gang is that? I wanna know who to apologize to.","Every time I look there's another color. Quit movin'."},
 {"That outfit's been in a car wreck. And I say that with respect.","I'm gonna tell people you're undercover. That's how much I like you."}}
 },
 Lin={
 hair={
 {"You got a haircut. Somebody call the papers.","New hair. Same face. Oh well."},
 {"You tell him what you wanted, or just point at a magazine?","That's not terrible. Relax, I said not terrible."},
 {"I was looking for the old haircut. I almost ran you over.","Okay, that's a good cut. Sleep on it wrong and I'm taking that back."},
 {"I had three jokes ready and it looks good. Fuck you.","I'd ask who cut it, but then I'd have to let him touch mine."}},
 clothes={
 {"You working today or just posing?","New clothes. Great. You still can't sit on my hood."},
 {"That's nice. Don't go near the oil pan.","You got a date, or did you finally find a laundromat?"},
 {"I was gonna make you help with the brakes. Now I feel bad. Almost.","Who are you trying to impress? It's working. Who is it?"},
 {"Turn around. Yeah. Okay. I'd be seen with you.","You look like that and I'm covered in grease. We look like a kidnapping."}},
 stale={
 {"You know those come off, right?","I've changed my oil twice since you changed that shirt."},
 {"You're sitting on a towel. That's not a joke.","That shirt's got more miles on it than my car."},
 {"Roll the window down. No, all the way.","You and that shirt should just get married."},
 {"I've slept under vans that smelled better. Go home.","Give me the shirt. I'm not washing it, I'm using it on the engine."}},
 colors={
 {"What'd you do, roll through a paint shop?","Are you blind or just brave?"},
 {"You match three different cars in this lot. None of 'em run.","Did Johnny dress you? Tell me the truth."},
 {"You look like somebody parted out six cars to make one.","Let me guess. You couldn't pick, so you bought the whole wall."},
 {"You looked in a mirror and said yes to that. I respect the hell out of it.","I'm taking a picture. Next time you bitch about my paint, it comes out."}}
 },
 Gat={
 hair={
 {"What the fuck happened to your head?","Nice hair. They catch the guy who did it?"},
 {"Almost swung on you. Nice hair, asshole.","Not bad. Barber only fucked up one side."},
 {"Now Eesh is gonna ask why I don't get mine done there. Thanks a lot.","That's a good cut. Learn to duck. Don't waste it."},
 {"I tried to think of something mean. I got nothing. Looks good.","That's open casket hair. Best compliment I got."}},
 clothes={
 {"Nice outfit. Whose funeral?","New clothes? What'd you do, kill a tailor?"},
 {"You're too clean. Stand by me, we'll fix that.","You look like you're about to sell me a timeshare."},
 {"Give me some warning. I'd have worn the shirt without the bullet holes.","That's sharp. You die in that, I call dibs."},
 {"You look good. Anybody asks, I dressed you.","I'd hug you, but this ain't my blood and you just got dressed."}},
 stale={
 {"Change your fuckin' clothes.","Did somebody die in that? Was it you?"},
 {"I've buried guys who smelled better.","That shirt's got more blood in it than you do."},
 {"We robbing a clothing store tonight or what? I'm doing this for me.","I could find you in the dark by smell. That ain't a compliment."},
 {"I love you, man. Ride in the back. Window down. Maybe the trunk.","I got a clean shirt and a lighter. You know what goes where."}},
 colors={
 {"Did you get dressed during a drive-by?","You rob a clown?"},
 {"Jesus. These glasses ain't strong enough for that.","What crew is that, the fuckin' circus?"},
 {"I hate planning. You could've used a plan this morning.","Somebody shoots you in that, a jury's gonna let 'em go."},
 {"Anybody laughs, I'll break their jaw. I get to laugh, though.","You look like a pinata. I just wanna hit you and see if candy comes out."}}
 },
 Dex={
 hair={
 {"New cut. I'll update the file.","They charge you for that?"},
 {"Great. I just gave somebody your description.","Fresh cut. Somebody die or somebody getting paid?"},
 {"That's a management haircut. Look at you.","Did you pay a professional or did you let Johnny do it?"},
 {"You look like you could get a loan. I'm serious, we should try it.","Damn. Now I gotta go get mine done. You see what you do?"}},
 clothes={
 {"New threads. That your whole cut from the last job?","Good. You look less wanted."},
 {"Where'd you get that? And did you pay for it?","I could take you to a meeting in that. Just stand there and look expensive."},
 {"That outfit's worth more than your car. Priorities, man.","You're making my jersey look bad. Go stand over there."},
 {"Look at us. Two good-looking criminals with no retirement plan.","I'd ask what you spent, but I just ate."}},
 stale={
 {"You own another shirt, or is that the budget?","You wore that yesterday. And the day before that."},
 {"Every cop in town can draw that shirt from memory.","There's a laundromat right up the street. It's not even locked."},
 {"That shirt walked in about a minute before you did.","I'll pay for the wash. I'm writing it off as pest control."},
 {"You're not getting in my car in that. We're tight, but those seats are leather.","I'm telling you as a friend. That shirt is evidence."}},
 colors={
 {"I got a headache just looking at you.","You lose a fight with a closet?"},
 {"A sniper wouldn't even need the scope.","You know those colors are fighting, right?"},
 {"And I'm supposed to sneak you in somewhere wearing that?","I've seen parade floats with more restraint."},
 {"You did that on purpose. You did that to hurt me.","We get pulled over, I'm telling 'em you're a birthday clown."}}
 },
 Troy={
 hair={
 {"You get a haircut or am I tired?","Huh. Different head."},
 {"They do beards over there? Asking for me.","I walked right past you. That's probably good for you."},
 {"That's a nice cut. You got court?","Looking good. I cut mine over the sink, so what do I know."},
 {"That's how you look on your license. I'd guess. I never saw it.","Makes you look honest. That'll come in handy."}},
 clothes={
 {"You buy that or just walk out with it?","New clothes. You keep the receipt? Kidding. Sort of."},
 {"That's nice. Try not to bleed on it till tomorrow.","Where's that from? I been wearing this since winter."},
 {"You look good. Now I look like your parole officer.","Somebody's got money. I'm not asking where from."},
 {"Good for you, man. Wear it somewhere before somebody shoots it.","I should get some clothes. I got one suit and I hate where I wear it."}},
 stale={
 {"You been home at all?","Same shirt, huh? Me too. I'm not judging."},
 {"I know that stain. Me and that stain go back.","There's coin laundry on the corner. I'll give you the quarters."},
 {"I can smell the last three jobs on you, kid.","I smoke two packs and I can still smell that. Think about it."},
 {"Take my jacket. Zip it. All the way. Thank you.","You look worse than me, and I slept in my car. Go shower."}},
 colors={
 {"That's a lot, man.","You get dressed by yourself?"},
 {"Guy almost drove off the road looking at you. I'm not even mad at him.","If traffic stops, it's 'cause of you. For once it's not a body."},
 {"I'd pick you out of a lineup first. I'd pick you before they turned the lights on.","You look like Freckle Bitch's threw up on you. And I love that place."},
 {"I had a real bad day. Then you walked in wearing that. Thanks, man.","I'm walking ten feet behind you. It's a safety thing."}}
 },
 Aisha={
 hair={
 {"New hair. Turn. Okay.","You did something. I'm deciding."},
 {"Okay, who's your stylist, and why were you hiding them?","Much better. I didn't want to say anything before."},
 {"Write down that barber's name. I've got a man at home who needs help.","I'd pay for that hair. I've paid for worse."},
 {"Look at you. I'd be jealous if I weren't me.","That's good hair. If Johnny says one word, I'll handle him."}},
 clothes={
 {"That's new. I approve.","Look who found a mirror."},
 {"Where'd you get that? And do they have it in my size?","You look good. Good enough for Mikano's. Somebody should take me."},
 {"Dress like somebody's watching. Somebody usually is.","I knew there was somebody good-looking under all that gunpowder."},
 {"Walk in next to me like that and I'll let you have some of the attention.","That's gorgeous. Who are you trying to impress, and do I get a vote?"}},
 stale={
 {"That again?","Honey, no. Not a third day."},
 {"That outfit's been through more than I have.","I don't want to be rude. I'm going to be, though. Laundry."},
 {"I've got a box of matches and you've got five minutes.","I've seen that shirt more than I've seen my own sister."},
 {"I say this with love. You stink.","Give me your size. I'll send somebody shopping. You go find a shower."}},
 colors={
 {"Oh God. Who hurt you?","That's every color. That's all of them."},
 {"You were supposed to pick one loud thing. You picked the whole band.","I've seen stage lights with more restraint."},
 {"Come here. I'm taking one of those off you, and you're going to thank me.","Johnny dressed you. Don't lie to me. I know his work."},
 {"No. Go back outside and come in as somebody else.","I can fix this. I've fixed worse. I date Johnny."}}
 }
}

for name,events in pairs(require("inner_extra").looks) do for k,v in pairs(events) do bank[name][k]=v end end
return bank
