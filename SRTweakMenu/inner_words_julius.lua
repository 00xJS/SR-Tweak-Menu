return {
 asks={
  {key="name",best=2,
   ask={
    {"What do they call you?","You got a name, or what?"},
    {"Boys out front keep askin' who you are. What do I tell 'em?","I just been sayin' playa. You got a real name?"},
    {"All this time I been callin' you playa 'cause I don't know your name. What is it?","Went to write your name down today and I ain't had one to write. What is it?"},
    {"You get locked up, who do I ask for at the desk? I can't bail out 'playa.'",
     "I'd trust you with anything I got, and I don't know your damn name. What is it?"}},
   say={
    {"Playa's fine.","Playa works. I'm used to it.","Playa's fine. I've been called worse by people I was helping.",
     "Playa. Say it and I'll turn around. That's all a name does."},
    {"You never asked.","Took you long enough to ask.","You never asked. I was wondering how long you'd go.",
     "You never asked. I've been waiting since the graveyard."},
    {"Does it matter?","Nothing good. Leave it alone.","I'd rather not. You'd only use it when you're mad.",
     "Cops ask me that every week. They don't get it either."}},
   reply={
    {{"Aight. Playa it is.","Good. I was gonna keep sayin' it anyhow."},
     {"I used to call everybody that. Now I say it and they all look for you.","That'll do. You don't tell nobody nothin', why start with that."}},
    {{"I'm askin' now.","I figured if it mattered you'd say so."},
     {"You're right. That's on me. I oughta know who I'm sendin' out there.","Troy keeps askin' me, too. I told him go ask you. He won't."}},
    {{"Suit yourself.","I know too many names as it is."},
     {"Keep it, then. Everybody oughta have one thing they don't hand over.","Aight. But when you do tell it, I'm first. Not Johnny."}}},
   later={
    "Some kid outside told me his name's playa. I told him it's taken.",
    "So what's your name? ...Yeah. I figured I'd sneak up on you with it.",
    "Still got a blank where your name goes. It can stay blank."}},

  {key="sleep",best=2,
   ask={
    {"How you sleepin', playa?","You look like hell. You sleep at all?"},
    {"I seen you noddin' off standin' up. You sleepin' at night?","You been out there every night this week. You gettin' any rest?"},
    {"After a run like you been on, most folks don't sleep right. How 'bout you?","First year I did this I slept in a chair, facin' the door. How you sleepin'?"},
    {"Don't tell me fine. How you sleepin'? I been doin' this too long to hear fine.",
     "I got faces I see when I shut my eyes. You got any yet? How you sleepin'?"}},
   say={
    {"Slept fine.","Out like a light. No dreams.","Fine. I lie down and it's morning. I know how that sounds.",
     "Fine. I thought it'd bother me. It doesn't, so now that bothers me."},
    {"Not much.","Couple hours. It adds up.","Couple hours at a time. I hear every car that slows down.",
     "Bad. A car slows down outside and I'm on the floor before I'm awake."},
    {"Who sleeps?","When you people quit calling.","I'd sleep fine if somebody took Johnny's phone away.",
     "I'd sleep great. Johnny called at four to ask if I was asleep."}},
   reply={
    {{"Then it's just your face. Aight.","Good. Somebody around here should."},
     {"I was like that. It showed up later. When it does, come find me.","Good. I mean that. I wouldn't wish the other thing on nobody."}},
    {{"Eat somethin'. Then lay down. In that order.","Move your bed off the street side. Everybody on the Row knows that one."},
     {"It don't go away. You just get to where you know whose car it is.","Stay at the church tonight. Somebody's always up. That's the only thing helps."}},
    {{"I know that's right.","Lay down anyhow. Just shut your eyes. It counts."},
     {"He called me first. I told him you was up.","Turn the phone off, then. ...No. Don't turn it off."}}},
   later={
    "I tried sleepin' your way. Laid there all night wonderin' how you do it.",
    "You look better. You get some sleep, or you just wash your face?",
    "I was gonna call you at six. I waited till seven. You're welcome."}},

  {key="kept",best=1,after={"tss01"},
   ask={
    {"That first day, in the graveyard. Why'd you keep gettin' up?","Whole crew was on you that first day. Why'd you keep swingin'?"},
    {"Most folks see Johnny comin' and lay down. You ain't lay down. How come?","Half them boys was too tired to hit you no more. Why ain't you quit?"},
    {"Graveyard full of people whippin' your ass, and you're still swingin'. What was that?","I've seen big dudes fold in that graveyard after one punch. What kept you goin'?"},
    {"I still think about that first day. You was done, and you kept comin'. What for?",
     "I never told you this. In that graveyard, I was hopin' you'd stay down. Why ain't you?"}},
   say={
    {"Nobody said stop.","Nobody rang a bell or anything.","Nobody told me how you quit. How do you quit?",
     "I kept waiting for somebody to explain how you quit. I still am."},
    {"I was mad.","Somebody kicked me. I got mad.","I got mad around the third kick. It's a blur after that.",
     "I got mad. You people saved my life and then kicked me in the ribs."},
    {"Johnny was next.","I hadn't gotten to Johnny yet.","I wanted to hit Johnny once, just to see what he'd do.",
     "I'd already decided to hit Johnny. The rest of you were in the way."}},
   reply={
    {{"Nobody's gonna, neither.","Most folks figure it out on their own."},
     {"You don't. I looked into it.","I was about to call it. Then I wanted to see what you'd do."}},
    {{"Good. Mad lasts longer than brave.","That'll do it."},
     {"Yeah. I ain't proud of how we say hello.","I told 'em no kickin'. Nobody listens to me."}},
    {{"You and everybody else.","That's why he quit callin' you 'this guy.'"},
     {"He told me you ain't smart but you got guts. I said we'll take it.","And he hit you back. And now y'all get along. I don't understand that boy."}}},
   later={
    "Grass still ain't come back where you was standin' that day. I kinda like it.",
    "I asked who kicked you that day. Everybody pointed at somebody else.",
    "Johnny wants a rematch. I told him I just got the place cleaned up."}},

  {key="want",best=2,
   ask={
    {"What you want outta this?","Everybody here's after somethin'. What about you?"},
    {"I know what Dex wants. He tells me every day. What do you want?","You ain't never asked me for nothin'. What is it you want?"},
    {"Say it all works out for us. What do you want then?","Johnny wants a fight. Dex wants a bank. I still can't figure out what you want."},
    {"If I could hand you one thing for all this, what would it be? And don't say a car.",
     "You done everything I asked, and I ain't never asked you nothin'. What do you want?"}},
   say={
    {"Money.","Money. More than this.","Money. Enough that I can be stupid with it.",
     "Money. I want to find out if I'm an asshole or just broke."},
    {"Some quiet.","One day nobody shoots at me.","A whole day where nobody shoots at me. I'd probably get bored.",
     "One night where I don't have to sit facing the door."},
    {"This is good.","I've got it. This is fine.","This, I guess. People know my car. Nobody asks me to leave.",
     "I already got it. I walk in that church and nobody stops talking."}},
   reply={
    {{"Least you ain't lyin' about it.","Get in line. Dex is at the front."},
     {"I ain't never had enough to find out. Let me know how it goes.","I've seen people get it. They buy a big house and stay up listenin' to it."}},
    {{"You picked a hell of a place to look for it.","Me too. Don't tell the crew."},
     {"That's all I want. Everything else I say is just to get us there.","We get that, you and me are gonna sit out front and not say a damn thing."}},
    {{"This? There's a hole in the roof.","Then you're cheap. I like that."},
     {"They used to. I told 'em quit it.","Then somebody in this mess got what they came for. That helps."}}},
   later={
    "Found a twenty in my coat. Thought of you. I kept it.",
    "It was quiet this mornin'. One whole hour. I thought about what you said.",
    "Roof's leakin' again. You still happy with this?"}},

  {key="docks",best=1,after={"tss02"},
   ask={
    {"Ride to the docks, you ain't say a word. What was you thinkin'?","What was in your head, goin' down to them docks?"},
    {"Troy talked the whole way to them docks. You ain't say shit. What was on your mind?","I was watchin' you on the way to them docks. What was you thinkin' about?"},
    {"I can read most folks. Ride to the docks, I looked at you and got nothin'. What was it?","Three crews waitin' on us at them docks, and you drove like it's Sunday. Thinkin' what?"},
    {"I been meanin' to ask since the docks. You had a look on you. What was in your head?",
     "Ain't nobody ever been that quiet on me, goin' in. At them docks. What was you thinkin'?"}},
   say={
    {"That we'd die.","How much it would hurt.","That we were going to die, and you two looked so calm.",
     "That I barely knew you two and neither one of you was sweating."},
    {"Nothing.","Nothing. It goes quiet in there.","Nothing. It gets quiet right before. I kind of like it.",
     "Nothing. It's the only time my head shuts up. I should look into that."},
    {"Where to park.","There's no parking down there.","Where I was going to park. I hate walking back to a car.",
     "Parking. Three gangs down there and every one of them drove."}},
   reply={
    {{"So was I.","You drove like you wasn't. Keep doin' that."},
     {"That wasn't calm, playa. That was old.","I was countin' my bullets. I had eleven. I ain't wanna bring it up."}},
    {{"Lucky. Mine don't never shut up.","Good. Thinkin' gets you shot."},
     {"I know that quiet. Don't go lookin' for it.","I used to get that. Then I got people to worry about."}},
    {{"You left it in the road with the door open.","That's what I get for askin'."},
     {"And you blocked in a dead man. I ain't say nothin'.","I saw you check your mirrors. That's when I told Troy we'd be fine."}}},
   later={
    "Troy says he was scared at the docks, too. He says it like it's news.",
    "You still got that quiet in there? Lend me some. Dex is comin' over.",
    "Drove by them docks. There's plenty of parkin' now."}},

  {key="limo",best=3,after={"vk05"},
   ask={
    {"All that time drivin' Tanya around. What'd she talk about?","You was in that limo with Tanya all day. She say anything?"},
    {"Nobody ever asked you what Tanya said in that limo. I'm askin'.","That woman never shut up in her life. What'd Tanya say in the car?"},
    {"I sent you 'cause folks forget you're in the room. So what'd Tanya say in that limo?","You was the help for a day. What's Tanya talk about when it's just the help?"},
    {"I think about you up front with your mouth shut and Tanya goin' on. About what?",
     "I ain't asked 'cause I figured you'd say if it was bad. What'd Tanya say in that limo?"}},
   say={
    {"Shoes.","Some woman's shoes. The whole way.","Somebody's heels. She was madder about them than about Prawn Court.",
     "Some woman wore last season's heels. I'm not saying she was wrong."},
    {"Leaving town.","She wanted out. She said so.","She wanted to chuck it all and leave town. She sounded tired.",
     "She wanted to drop everything and go. For a block there I liked her."},
    {"Johnny being dead.","She was rooting against Johnny.","She hoped Johnny was dead before we got there. I sped up.",
     "She wanted Johnny dead before she got home. I made every light."}},
   reply={
    {{"Shoes. Johnny's tied to a chair and she's on shoes.","I don't know what I expected."},
     {"Nobody thinks the driver's got ears. That was the whole plan.","And you sat there and took it. That's why I ain't send Dex."}},
    {{"She shoulda went.","Everybody wants to leave. Then they go home."},
     {"I'd have let her. I just wanted my boy back.","Don't feel sorry for her. Aight, a little. Now quit."}},
    {{"And you kept your hands on the wheel. That's hard to do.","Said it like it was groceries, I bet."},
     {"If I'd heard that, I'd have put her out at sixty and lost him.","Don't never tell him that. ...Nah, tell him. He'd love it."}}},
   later={
    "I been lookin' at people's shoes all week. I blame you.",
    "I keep thinkin' about Tanya wantin' to leave. Don't tell Johnny.",
    "Told Johnny what Tanya said in that limo. He laughed till he had to sit down."}},

  {key="move",best=1,after={"lc07"},
   ask={
    {"They know where we stay now. You think we oughta move?","Front door's full of holes. We fix it or find a new place?"},
    {"Dex wants us out of the church. What do you say?","Next ones that come for us know right where to come. We stay or go?"},
    {"Smart thing is to leave the church. I ain't sure I wanna be smart. What about you?","If it was up to you, we keep the church or walk away from it?"},
    {"I can't tell if I'm holdin' the church or hidin' in it. You tell me. We stay or go?",
     "They got in once. I lay there figurin' how they'd do it again. We keep the church or leave it?"}},
   say={
    {"We stay.","We stay. It's our church.","We stay. I'm not losing a church to a dead guy.",
     "We stay. I bled on that floor. I figure that's rent."},
    {"Time to go.","Someplace with fewer windows.","We go. It's a building. I can hate the next one, too.",
     "We go. I like you more than I like the windows."},
    {"Bigger door.","Stay. Get a real door.","We stay, and we buy a door that wasn't made for Sunday.",
     "We stay, but somebody puts a lock on it that isn't a chair."}},
   reply={
    {{"That's what I told Dex.","Good. I ain't packin'."},
     {"Yeah. I just wanted to hear somebody else say it.","Good. I'd already put the door back up."}},
    {{"And go where? Everyplace else got neighbors.","I'll think on it. No, I won't."},
     {"You might be right. I'd look back at it every damn day.","It comes to that, you carry the candles. I ain't leavin' them."}},
    {{"Doors cost money. Bullets just come to you.","Talk to Dex. He's got a catalog."},
     {"I priced one. Fella asked what church needs a steel door. I said all of 'em.","You and me, then. Don't tell the others. They'll wanna help."}}},
   later={
    "Dex left me a map of places we could move. It's under the short table leg.",
    "Went and looked at another place. Nice. Dry. I hated it.",
    "New door's up. Johnny kicked it to see. Door's fine."}},

  -- sore: the answer that makes them stop talking for a while.
  {key="carryon",best=1,sore=3,quick=true,after={"tss01"},before={"tss03"},
   ask={
    {"If I went down, would you keep this goin'?","Somethin' happens to me, you stay or you go?"},
    {"Say they get me. You keep this goin', or you walk?","If I ain't here no more, what happens to the Row? Quick."},
    {"Don't think about it. They put me in the ground. What do you do?","I'm gone tomorrow. You holdin' the Row or not?"},
    {"I need to know this one. I'm dead, it's on you. What do you do?","Straight answer, no thinkin'. If I'm gone, does this die with me?"}},
   say={
    {"Keep going.","We'd keep the Row going.","I'd keep it going. Badly at first, but I'd keep it going.","I'd hold it. I'd ask what you'd do, and then I'd do it louder."},
    {"You're not dying.","Nobody's putting you in the ground.","That's not happening. I'm standing next to you for a reason.","You're not going anywhere. I'd have to do the speeches myself."},
    {"I'd be gone.","Not my problem at that point.","I'd find another crew. This is a job, isn't it?","I'd clean out the collection box and be gone before the funeral."}},
   reply={
    {{"Aight. That's all I wanted.","Good. Somebody's got to."},{"That's what I needed to hear. I'll sleep on that.","Louder. Yeah. You would."}},
    {{"Everybody says that. Then there's a funeral.","You can't know that. But aight."},{"Speeches ain't hard. You just stop before they do.","I like you standin' there. I ain't gonna lie."}},
    {{"A job. Aight. Now I know.","Then I been wastin' my breath on you."},{"I buried people for this. Don't talk to me for a while.","That ain't funny. I asked you a real question."}}},
   later={
    "I thought about you holdin' the Row. It let me eat my dinner.",
    "You said I ain't dyin'. I looked both ways crossin' the street anyhow.",
    "I ain't forgot what you said about leavin'. I'm just done bein' mad about it."}}
 },

 quiet={
  {"Aight. Another time.","You ain't gotta answer. I just like to ask.","Mm. That's about what I figured."},
  {"I'll take that as none of my business.","Most folks would've lied just to fill that up.","That's fine. I got all night."},
  {"You do that on purpose. I know you do.","One of these days you're gonna answer me and I'm gonna fall down.","Keep it, then. I'll ask when you've had a drink."},
  {"I know you heard me. Aight.","That's an answer. I can work with that.","You ain't gotta dress it up for me. You ain't gotta say it, neither."}},

 hi={
  {"Somethin' on your mind?","Anybody follow you? Good.","Keep it short, playa. It's been a long one."},
  {"What'd you break?","Sit or don't. Just quit hoverin'.","I heard you on the walk. You drag that left foot."},
  {"I was about to call you. You just saved me the minutes.","You eat today?","That look mean bad news, or is that just how you walk in?"},
  {"Sit down. I ain't had a straight conversation all day.","I knew that was you. Everybody else says hello first.","Good. You're in one piece. I can quit listenin' to sirens."}},

 again={
  {"What else?","That was quick."},
  {"We just did this.","You lonely, or you got a question?"},
  {"You took ten steps and came right back. Go on, say it.","Ain't nothin' changed since you left. I looked."},
  {"Get a chair, then. Quit pretendin' you was leavin'.","You could just stay. It's allowed."}},

 bye={
  {"Aight, playa.","Go on, then."},
  {"Keep your phone on.","Keep your eyes open out there."},
  {"Take the lit streets home.","Call when you get where you're goin'. I don't care what time."},
  {"Go on. I'll be up.","Come back the way you left. All of it."}},

 cutin={
  {"Hold up, playa. Grown folks talkin'.","Give us a minute."},
  {"Stay. You oughta hear this anyway.","Go ahead, playa. This can wait."}},

 notice={
  hurt={
   {"You're bleedin' on my floor. Sit down.","That yours, or did you get it off somebody?"},
   {"Sit down. Then tell me who.","You drove here like that? Sit. Don't argue with me."}},
  armed={
   {"Put that up. This is still a church.","Who you plannin' on shootin' in here?"},
   {"If there's trouble, say so. If there ain't, put that thing down.","I see you with that out, I start lookin' behind you."}},
  late={
   {"It's past midnight. Go home or sit down.","Nothin' good walks in this late. What is it?"},
   {"Couldn't sleep, or couldn't go home?","Everybody's out cold. Sit with me a while."}},
  early={
   {"You up early, or you up late?","Keep it down. They're sleepin' off last night."},
   {"Sun ain't even up good. What's wrong?","This is my hour. You can have some of it."}}},

 alone={
  "Come on, light. Come on, you stubborn son of a bitch.",
  "I had them keys in my hand. I had 'em in my hand.",
  "Lord, I ain't askin' for much. Just a week.",
  "All these boys, and not one of 'em can shut a window.",
  "Leave that candle burnin'. Somebody lit it for a reason.",
  "Nah. Johnny wouldn't do that. ...Yeah, he would.",
  "Gonna rain. My knee don't lie.",
  "That's two more names. Shit."},

 ride={
  ask={"Need a ride?","You need a ride, Julius?","You headed somewhere? I'll drive.","Come on, Julius. I'll drive, you talk."},
  yes={
   {"Aight. Nice and easy.","Long as you stop for red lights."},
   {"Yeah. I could use some air.","Fine. But I ain't bracin' myself the whole way."},
   {"Let's go 'fore somebody needs me.","I was hopin' somebody'd ask. They all think I like bein' indoors."},
   {"Get me out of here before Dex shows up with a question.","Anywhere. I don't care. Just don't tell 'em where I went."}},
  text={
   {"Aight. I'll be outside the church.","Come by. I'm out in front of the church."},
   {"Pull up outside the church. Don't honk.","Outside the church. If I'm on the phone, wait."},
   {"I'm walkin' out now. Outside the church. If Dex asks, you ain't seen me.","Give me five minutes to get outside the church without nobody followin' me."},
   {"I been outside the church since you said it. Come on.","Outside the church. Bring two coffees and no problems."}},
  no={
   {"Not today.","Can't. Some other time."},
   {"Nah. I got people waitin' on me.","Not this minute. Ask me tomorrow."},
   {"I can't. I got three people comin' by to lie to me.","I would. There's too much sittin' on my table right now."},
   {"I want to. I can't. Go drive it for me and tell me what you saw.","You're gonna spoil me. Not now. But ask me again."}},
  details={
   {"Slow. Stay off the sidewalk.","Smooth. No racin', no police."},
   {"Just around the Row. I wanna see who's got their lights on.","Easy. You hit somethin', I'm walkin'."},
   {"Drive like you live here. No tires, no sirens.","Steady. I'm lookin' at porches. Can't do that at eighty."},
   {"Take every street on the Row and don't rush none of 'em. I'll tell you who lives where.",
    "Keep it smooth and keep the law out of it. I wanna forget what I do for an hour."}},
  start={
   {"Check your mirror.","Aight. Easy on the gas."},
   {"You drive this every day? ...Never mind. Go.","Buckle up. I ain't explainin' you to a paramedic."},
   {"This one stolen? Don't tell me.","Turn that down some. There. Now I can hear the street."},
   {"Let's go see if it's all still there.","Nobody asked me where I was goin'. That ain't happened in a year."}},
  chat={
   {"You drive better than I figured.","I don't get out enough to know what's changed.","Don't stare at folks. They'll stare back.",
    "Used to be you could leave a car runnin' out here.","It's quiet. I like it and I don't."},
   {"You can tell how a block's doin' by who's sittin' outside.","My mama knew everybody on the Row by their front door.",
    "Troy'd have told you to signal back there. I'm just gonna look at you.",
    "Half the streetlights on the Row been out two years. I call. They say they're comin'.",
    "Dex got an opinion on every street in this city. I just like lookin' at 'em."},
   {"They took the benches out so nobody'd sit. Now folks stand. What'd that fix?",
    "Johnny drives through here like it owes him money.",
    "I know what folks say when I walk by. I'd say it, too.",
    "Kid on the Row gave me the finger last week. Good. Means he ain't scared.",
    "I sit inside too long, I start thinkin' it's worse than it is. Then I see it. It's just houses."},
   {"I say I'm doin' this for the Row. Some nights I gotta go look at it to believe me.",
    "I don't talk this much. You notice that? It's 'cause you don't.",
    "If I ever start talkin' about this place like it's mine, say somethin'.",
    "I used to think you fix a street and it stays fixed. It's more like shavin'.",
    "I worry about you. I ain't gonna make a thing of it. Watch the road."}},
  hit={
   {"You plannin' on hittin' all of 'em?","My neck, playa.","I said easy. That wasn't easy."},
   {"I'm too old to be wearin' a dashboard.","You do that when you're by yourself, too, or is this for me?","Slow down. No. Slower than that."}},
  slow={
   {"We parked?","I ain't say stop.","Folks are startin' to look. Roll."},
   {"You thinkin', or you stuck?","I could've walked it by now. On these knees.","Sit still this long around here, somebody calls it in."}},
  fast={
   {"What's the hurry?","Slow down. People live here.","I ain't late for nothin'. Ease up."},
   {"I can't see nobody's face at this speed.","See me holdin' this door? That's a hint.","People gotta cross this street. Bring it down."}},
  slide={
   {"The hell was that?","Keep it on four wheels.","Who you showin' off for? It's just me."},
   {"Folks two streets over heard that.","I felt that in my teeth.","One more of them and I'm drivin'."}},
  cops={
   {"Lose 'em. And don't hit nobody doin' it.","I ain't goin' to jail over your drivin'."},
   {"I wanted one thing today. One. And it wasn't this.","Stay calm. Turn where they don't expect. I got nothin' on me but keys."}},
  gang={
   {"We got company. Don't lead 'em home.","Don't stop. They want you to stop."},
   {"Take 'em away from the houses. Then do what you do.","They picked a hell of a day. Keep it straight, I'll count 'em."}},
  good={
   {"That was aight.","You can drive. Good to know.","Nobody's dead. I'll take it."},
   {"I needed that. Keep it to yourself.","Smooth. I forgot I was in the car with you.","You listen. Most of 'em don't."},
   {"I thought of about nine people I owe a visit. That's your fault.","First time all week my shoulders came down.",
    "That's the longest I ever went without somebody askin' me what's next."},
   {"I'd have stayed out all night. Thank you. I mean that.","You drove like you gave a damn who was on the sidewalk. I saw that.",
    "I forget why I'm doin' this. Then I go look at it. Let's do that again."}},
  bad={
   {"Next time I'll catch the bus.","Give me a minute. My stomach's still back there."},
   {"I asked for a look at the neighborhood. I got a look at the floor.","You're good at a lotta things. That wasn't one of 'em."}},
  hospital={
   {"They tell me you'll live. Next time I drive.","You awake? I got home fine. Don't worry about me."},
   {"I sat with you till they ran me out. You talk in your sleep. First I ever heard you talk.","Don't apologize. Just get up. I'm pickin' the car next time."}},
  arrest={
   {"I told 'em I was hitchhikin'. You out yet?","You went so I ain't have to. I saw that."},
   {"They let me walk. They wanted you. I know you ain't say nothin'. I ain't even askin'.","I called over there to ask was you eatin'. Fella hung up on me."}},
  abandoned={
   {"I stood there like I was waitin' on a bus.","You got somewhere better to be, say so next time."},
   {"You don't leave people standin'. So I figure somethin' happened. Call me.","I walked. It's aight. Folks talk to you when you're walkin'. Call me."}}}
}
