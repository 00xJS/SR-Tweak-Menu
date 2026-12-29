-- On the way out of the church. leaving: what they say when the player stops them. work: there is no time, whatever
-- the player asks. free: the player caught them at the right moment. For somebody new, and for a friend.
-- no: what they say to a ride while they have work to do.
-- orders: what they tell a Saint who hangs around: they, the Saint, they. They fit every part of the story.
return {
leaving={
 Julius={
  work={{"I'm on my way out. Somebody's waitin' on me.","Gotta go handle somethin'. Church ain't goin' nowhere.","Not now. I'm late, and I hate late."},
   {"You caught me with my keys in my hand, playa. I gotta handle somethin'.","I'd stay if I could. This one needs me to show my face.","Walk with me to the door. That's all the time I got."}},
  free={{"I was about to head out. You need somethin', now's the time.","You almost missed me. What is it?","I'm done here for today. Make it quick."},
   {"Good timin'. I was gonna go home and look at a wall.","Caught me on the way out. I got a minute for you.","I was leavin', but I ain't in no hurry. What's up?"}}},
 Gat={
  work={{"Can't stop. Somebody owes me, and I'm feeling punctual.","Move it or lose it, I've got a thing.","I'm out. People to see, faces to rearrange."},
   {"Hey! I gotta go handle something. No, you can't watch.","I've got one of those talks where nobody talks. Later!","Shit, bad timing. I promised somebody a really bad day."}},
  free={{"I was leaving because it's boring. Fix that.","You've got about ten seconds before I find my own fun.","I'm heading out. Unless you've got something better."},
   {"Perfect. I was about to go do something stupid by myself.","There you are! I was this close to going home sober.","You caught me. Say something fun and I'm yours."}}},
 Dex={
  work={{"I'm due somewhere, and I told them a time.","Walk and talk. I have to be across town.","I have something to take care of. We'll do this later."},
   {"Bad moment. I've got a meeting, and the other guy's never early for a good reason.","I have to go handle something. Remind me what you wanted, later.","If I don't go now, somebody else makes the decision. You know how that ends."}},
  free={{"I was on my way out. I can spare a little time.","You got lucky, my evening just opened up.","I'm finished here. What do you need?"},
   {"Good, you caught me. My next thing fell through.","I was leaving because the work ran out. That never happens.","Right on time. Five more minutes and you'd be talking to a wall."}}},
 Troy={
  work={{"I gotta run, kid. Something came up.","Can't stay. Somebody needs me to look at something.","Uh, I'm late for a thing. Don't ask."},
   {"Sorry, kid, I have to take care of something. It's nothing. It's fine.","I'd love to stay. I've got a guy who won't wait.","Walk me out if you want. I can't stick around."}},
  free={{"I was just gonna go drive around. What's up?","Heading out. No rush, though.","You caught me sneaking out. What do you need?"},
   {"Hey, kid. I was leaving, but I didn't have anywhere to be.","Good, an excuse not to go home.","You've got good timing. I was out of cigarettes and out of plans."}}},
 Aisha={
  work={{"I have to go before somebody recognizes me. You know how it is.","Not now. I'm leaving, and I'm doing it gracefully.","Somebody's expecting me. Dead people still have appointments."},
   {"I'd stay, baby, but I've got something to take care of.","You have the worst timing, and I still like you. I gotta go.","Blow me a kiss and move. I'm late."}},
  free={{"I was leaving. You may change my mind.","I had my exit all planned. This better be good.","I'm on my way out, but I'm bored, so talk."},
   {"You caught me right before my big exit. Lucky you.","I was about to go home and sing to nobody. Save me.","Good, it's you. I didn't want to leave yet anyway."}}},
 Lin={
  work={{"I'm out. They'll start asking where I am.","Can't. I have to be seen somewhere else.","I'm late. Move."},
   {"I have to get back before somebody misses me. That's a bad day for both of us.","If I'm not under a hood in twenty minutes, I have to explain it.","Not now, stupid. I've got to go be somebody else for a while."}},
  free={{"I was leaving. I have a little time.","You're lucky. Nobody's looking for me yet.","Make it fast. I'm on my way out."},
   {"You caught me. I've got a while before I have to be anybody.","I was gonna go drive too fast by myself. Got a better idea?","Good timing. For once."}}}},
no={
 Julius={{"Can't ride right now. I got somethin' to handle.","Some other time. I gave my word on this."},
  {"I'd ride with you any other day, playa. Not this minute.","Ask me when I get back. I mean that."}},
 Gat={{"Nope. Got a date with a guy's kneecaps.","I said I'm busy. I'm shocked, too."},
  {"Goddamn it, I'd love to. Ask me after.","Don't tempt me. I already said I'd be there."}},
 Dex={{"It doesn't fit my schedule. Ask me again later.","No. I told somebody I'd be on time."},
  {"I would. If I skip this, it costs us both.","Next time, first thing. Today I'm spoken for."}},
 Troy={{"Can't do it, kid. I gotta be somewhere.","Another time. I really do have to go."},
  {"Rain check, kid. I mean it.","I wish. That sounds a lot better than where I'm going."}},
 Aisha={{"In that? Today? No. I have somewhere to be.","I can't. Don't pout."},
  {"Ask me tomorrow and I'll wear something nice.","I want to. That's what makes it sad."}},
 Lin={{"I don't have time for a ride.","No. They'd notice."},
  {"I can't. Ask me again and I might do something dumb.","Later. Keep the engine warm."}}},
orders={
 Julius={
  {"Two of y'all on the front, all night. Nobody sits down.","Yeah, Julius. All night.","And be polite to the old folks. They was here first."},
  {"Anybody comes askin' for me, what do you say?","You ain't here.","Good. Say it like you believe it."},
  {"Who left the side door open?","That was me. Won't happen again.","I know it won't. Go check it now."},
  {"Take a walk round the block. Look folks in the eye and say hello.","Just say hello?","Just say hello. They gotta know we live here."},
  {"I heard you was shakin' folks down on our own street.","It was one time, man.","It was the last time. Take the money back."},
  {"Go home and get some sleep. You ain't no good to me like that.","I'm straight, Julius.","That wasn't a question, son."}},
 Gat={
  {"You ever clean that thing, or is it for decoration?","I cleaned it last week.","Clean it today. I'm not dying because you're lazy."},
  {"If somebody walks in shooting, where are you standing?","By the door?","You're dead. Try again. Behind something this time."},
  {"I need two guys who don't mind bleeding.","How much bleeding?","Good, you asked. You're out. Go find me two dumb ones."},
  {"Who took the last of my shells?","I thought those were for everybody.","They are. They come out of the front, one at a time."},
  {"Next time you hit a corner, hit it. Don't discuss it.","We were making a plan.","The plan is me yelling. Then you run at them."},
  {"Stand up straight. You look like a guy about to get robbed.","By who?","By me. Go bring me a beer."}},
 Dex={
  {"How many cars went past here twice today?","I didn't count.","Count tomorrow. Write down the plates."},
  {"You're on the corner till midnight. If it gets loud, what do you do?","Shoot back?","Call first. Then shoot back."},
  {"Move two people off the front and put them around the back.","Nobody ever comes in the back.","That's why I'd come in the back."},
  {"The count's short again.","By how much?","You tell me. You've got until tonight to remember."},
  {"Don't all eat at the same time. We had nobody outside.","We got hungry, Dex.","Get hungry in shifts."},
  {"I need somebody who can sit in a car and be bored.","I can do that.","Good. Take a pen. Boring is only useful if you write it down."}},
 Troy={
  {"Keep the guns under your shirts when a patrol car goes by.","They scared of us, Troy.","They get overtime for us. Under the shirt."},
  {"Anybody get picked up last night?","Two guys. They're out already.","Tell them to stay home a couple of days, okay?"},
  {"You guys can't drink on the front steps. Come on.","Julius ain't here.","I'm here. Take it around the back."},
  {"Somebody park that thing somewhere it doesn't look stolen.","It is stolen.","Yeah. That's what I'm saying."},
  {"If there's trouble tonight, nobody chases anybody. You hear me?","What if they run?","Then you won. Come home."},
  {"You doing okay? You look beat.","I been up two days.","Go lie down. I'll take your spot for a while."}},
 Aisha={
  {"If you're going to stare, bring me something to drink.","Yes, ma'am. What kind?","Cold. And don't you ma'am me."},
  {"Who's supposed to be on the door?","I am.","Then why am I looking at you in here?"},
  {"You never saw me. Say it.","I never saw nobody.","Sweet. Now go never see me from over there."},
  {"Whoever keeps humming my song keeps humming it wrong.","That was me. Sorry.","Slower on the second part. Go practice outside."},
  {"Turn that down. Some of us are hiding.","My bad.","And next time play something with a tune."}},
 Lin={
  {"Whose car is that with the plugs shot?","Mine. It runs fine.","It runs like it's crying. Bring it round tonight."},
  {"Did anybody follow me in?","Nobody. I watched the whole street.","Watch it again when I leave."},
  {"Don't wave at me out there. Ever.","I was just being friendly.","Be friendly to somebody who isn't lying for a living."},
  {"Who touched my car?","I only looked at it.","Look with your hands in your pockets."},
  {"If I don't show up for two days, tell Julius. Only Julius.","And if you do show up?","Then you didn't say anything, and we stay friends."}}}
}
