return {
 asks={
  {key="fifty", best=1,
   ask={
    {"You come back to your car and there's fifty grand on the seat. What do you do?",
     "Somebody hands you fifty grand in a bag and walks off. What do you do?"},
    {"Fifty grand, cash, nobody else in the room. What's your first move?",
     "You pop a trunk and it's full of money. Fifty, easy. First thing you do?"},
    {"I drop fifty grand in your lap and I won't say where it's from. Now what?",
     "Fifty grand shows up at your place with no note. What happens to it?"},
    {"I been asking around. Fifty grand, no strings. What do you do? You're the one I wanna hear.",
     "Last guy I asked said he'd buy a boat and sink it for the insurance. You got fifty grand. Go."}},
   say={
    {"What's the catch?","Look around for the guy watching.",
     "Nobody gives away fifty grand. I'd want to know who's pissed off.",
     "There's always strings. I'd go find out who's holding the other end."},
    {"Spend it.","Spend it before somebody asks.",
     "It's gone by Friday and I'm not taking questions.",
     "Spend it fast. People like us don't get to do it slow."},
    {"Split it.","Cut everybody in.",
     "Everybody gets a cut. Otherwise I gotta watch my back over it.",
     "Split it. I've seen what one guy with a bag looks like by Monday."}},
   reply={
    {{"Good. Everybody else started with what color car.","That right there just bought you another five years."},
     {"That's how I'd do it. It's a shitty way to live, but you do get to live.",
      "And when you find out who, you call me before you spend a dime."}},
    {{"On what? Don't tell me. It's got rims on it.","And when somebody comes back for it? That was the whole question, man."},
     {"I'd argue, but I know a lot of guys who saved up and never got to spend it.",
      "By Friday you'd have a car, a watch and four new cousins. I've seen it."}},
    {{"With this crew? That's four hundred bucks each and a fistfight.","Huh. You either mean that or you're good. I'll let you know which."},
     {"I thought you were being nice for a second. That's just smart. I like smart.",
      "You split it, I count it. That's a whole company right there."}}},
   later={
    "Guy offered me a car for nothing. I asked what's the catch. He got mad. So there was one.",
    "You'd be out of that fifty by now. I did the math.",
    "I ran your split. It works out even if Johnny counts as two people."}},

  {key="partner", best=2,
   ask={
    {"You get one person on a job. One. Who are you taking?","There's one seat left in the car. Who gets it?"},
    {"Somebody's gotta watch your back and you only get to pick once. Who?","If you could only bring one of us with you, who's coming?"},
    {"I got a job that takes two. You're one of 'em. Who's the other?","One person watches your back for a whole night. Who do you want?"},
    {"If I could only send you out with one of us, who do you want? Don't be polite.",
     "Everybody's got one name they'd pick if it was life or death. What's yours?"}},
   say={
    {"Johnny.","Johnny. He won't ask why.",
     "Johnny. If it goes wrong he'll be happy about it.",
     "Johnny. I never once had to look back and check."},
    {"What's the job?","Depends what we're doing.",
     "Tell me the job first. I'm not bringing Johnny to a bank.",
     "Depends. Shooting, it's Johnny. Talking, you. Quiet, I go alone."},
    {"You, I guess.","You. Somebody's gotta think.",
     "You. You're the only one who knows where the exits are.",
     "You. You'd have us home by ten and nobody'd know we left."}},
   reply={
    {{"Everybody says Johnny. Then they find out what Johnny thinks a plan is.","Sure. If you don't need the building after."},
     {"Same. Don't tell him. He'll want it in writing.",
      "I bitch about him all day, and if I'm in a corner, that's who I want."}},
    {{"Thank you. Five guys, and you're the first one who didn't just say Johnny.","Right. The job picks the guy. Nobody in this crew believes me."},
     {"I been saying that for years and nobody writes it down.",
      "That's how I'd have laid it out. I got nothing to add. That never happens."}},
    {{"Me? I'm flattered. I'm also a lousy shot. Think it over.","I'm the one who stays with the car, man. But go on."},
     {"That's the nicest thing anybody's said to me. I'm still not going in first.",
      "Then we need a better job. And I need a vest."}}},
   later={
    "Told Johnny you picked him. He said 'no shit' and kept eating.",
    "Asked two more guys who they'd bring. Nobody asked what the job was. Nobody.",
    "Bought a vest. You said you'd pick me, so I'm taking it seriously."}},

  {key="hood", best=3,
   ask={
    {"You get one piece of this city for yourself. Which piece?","If one neighborhood was yours, just yours, which one you want?"},
    {"Say they cut up the city and you get first pick. What are you taking?","Which part of town would you put your own name on?"},
    {"I stare at that map all day. Put your finger on one spot and it's yours. Where?",
     "Forget the crew. If you could buy one part of this city, what are you buying?"},
    {"If you never had to fight for another corner, where would you end up?",
     "When it's all done, which part of town do I come find you in?"}},
   say={
    {"Downtown.","Downtown. The tall part.",
     "Downtown. I want to look down at people for once.",
     "Downtown, high up. I want a window nobody's ever shot out."},
    {"The Row.","I'm good with the Row.",
     "The Row. Somebody ought to want it.",
     "The Row. I got my ass kicked here. That's as close as I get to roots."},
    {"The docks.","The docks. Everything comes through there.",
     "The docks. Own the door and you don't need the house.",
     "The docks. Boring as hell, and nothing gets in without asking me."}},
   reply={
    {{"Everybody wants Downtown. That's why everybody there's got a lawyer.","There's a camera on every corner down there. And the coffee's four bucks."},
     {"I look up at those windows too. I know which floor I want.",
      "You're gonna need a suit. So am I. I already priced it."}},
    {{"We already got that one. Ask for something.","That's sweet. It's also the cheapest thing on the map."},
     {"I love it too, man. I just don't wanna die on it.",
      "You mean that. Shit. Now I feel bad about my answer."}},
    {{"...Who told you to say that?","Huh. I had to explain that one to Johnny with a drawing."},
     {"I had that circled before you got here. Same spot, same reason.",
      "I was hoping you'd be wrong so I could be smart about it. Damn."}}},
   later={
    "Called about an office Downtown. They wanted references. From who?",
    "Walked the Row last night, trying to see what you see. Stepped in some of it.",
    "Sat by the docks this morning and counted trucks. You picked right, man."}},

  {key="nerves", best=1, after={"lc09"},
   ask={
    {"On the way to Angelo's I said I was nervous. You didn't say shit. Were you?","You weren't scared going in that mansion? Not even a little?"},
    {"I sweat right through my shirt at Angelo's. What about you?","You walked in Angelo's house like it was a grocery store. You ever get scared?"},
    {"Truth. Outside Angelo's place, what was going on in your head?",
     "You got even quieter than usual on the way to Angelo's. What was that?"},
    {"When we went in after Angelo, were you as calm as you looked?",
     "You let me talk the whole way to Angelo's and never said a thing. What was going on with you?"}},
   say={
    {"Yeah. Little bit.","Yeah. I just don't say it.",
     "I was scared. You were talking enough for both of us.",
     "I was terrified. You looked at me like I wasn't, so I wasn't."},
    {"Nope.","I don't get like that.",
     "Nothing. It gets real quiet in there. I kind of like it.",
     "Getting shot at's easy. Somebody asks how I'm doing, I freeze up."},
    {"Not till after.","It hits me later, driving home.",
     "I was fine. Then I got home and couldn't get my hands to quit.",
     "It got me the next morning. I couldn't hold a cup."}},
   reply={
    {{"Good. I don't ride with people who aren't.","You could've said so in the car, man. I felt like an idiot."},
     {"So we both walked in there lying to each other. And it worked.",
      "Johnny calls me an old woman for less than that. Thanks for saying it."}},
    {{"Then somebody has to stand behind you and be scared. I'll do it.","Everybody does. You just haven't been in the right room yet."},
     {"I can't tell if I'm jealous or if I should call somebody.",
      "That's why you go in the door and I draw the door."}},
    {{"After's when I'm good. I ate two dinners.","That's the smart time to do it. Just pull over first."},
     {"Next time that happens, call me. I'm up. I'm always up.",
      "That's normal. I looked it up once. Keep that to yourself."}}},
   later={
    "I slept better after you said you were scared too. That's all I'm saying.",
    "You still not scared of anything? I got a list if you need ideas.",
    "You sleeping alright? You said it hits you after. I'm just checking."}},

  {key="checked", best=2, after={"lc07"}, before={"tss03"},
   ask={
    {"You were there when Julius got on me about the Colombians. Was he right?","Julius says I went around him. You drove me there. What do you say?"},
    {"'Don't think you're bigger than you are.' You heard him. That sound fair to you?",
     "Julius chewed me out in front of you and Troy. What'd you make of that?"},
    {"I can't let that thing with Julius go. The Colombians. Was I out of line?",
     "Everybody looked at the floor when Julius checked me. What were you thinking?"},
    {"Nobody else will say it to me straight. Was Julius right to shut me down like that?",
     "I'm not mad at Julius. I just wanna know what you saw when he put me in my place."}},
   say={
    {"He was right.","He had a point.",
     "You should've called him. You'd have chewed me out for that.",
     "You went around him. If I did that to you, we'd be done."},
    {"Could've been private.","He should've pulled you aside.",
     "He wasn't wrong. He just didn't need an audience.",
     "I saw two smart guys having a dumb fight in front of the help."},
    {"You did fine.","You were just doing your job.",
     "You saw an opening and took it. That's what he pays you for.",
     "You were trying to win. He can be mad and you can still be right."}},
   reply={
    {{"...Alright. I asked. That's on me.","Damn. You could've at least acted like you were thinking about it."},
     {"I hate that. That's exactly what I'd do.",
      "See, that's why I ask you. Everybody else goes 'nah, you're good, Dex.'"}},
    {{"That's all I'm saying. He's got a room. It's got a door on it.","Right? I'd take it from him all day. Not with Troy standing there."},
     {"Yeah. That one I can live with. I been carrying the other version around.",
      "I wish you'd said that in the room. No, I don't. But damn."}},
    {{"Don't just tell me what I wanna hear. ...But go on.","That's what I said. To the mirror. About nine times."},
     {"I like that. I don't know if it's true, but I like it.",
      "Next time I'll call him first. I'll still be right, just slower."}}},
   later={
    "I called Julius before I did something today. He asked if I was sick.",
    "Talked to Julius with the door shut. It went fine. That's all it needed.",
    "I went over it one more time. You were right that I was right. I'm done now."}},

  {key="shoes", best=1, after={"lc10"},
   ask={
    {"Angelo's girl and those shoes. How'd you know they were last year's?","We blow up a plane and you start in on a girl's shoes. Where'd that come from?"},
    {"You looked at those shoes for one second. How'd you know what season they were?","'Last year's fall collection.' That came outta you. How?"},
    {"I'm looking for guns and money, and you're looking at shoes. Explain that to me.",
     "You hardly talk, and then you call a woman out on her shoes. How'd you know?"},
    {"Of all the things to catch. How the hell did you catch that girl's shoes?",
     "I still tell people about you and those shoes. Nobody believes me. How'd you know?"}},
   say={
    {"Saw her feet.","She was wearing the new ones.",
     "She had the new ones on. You don't pack those, you wear them.",
     "This year's were on her feet. You run for a plane in the good ones."},
    {"I guessed.","I made it up.",
     "I had no idea. I just wanted to see what her face did.",
     "I didn't know shit. She did. I just said it like I was sure."},
    {"I like shoes.","I own a pair.",
     "I know shoes. It never came up before.",
     "I look in windows. We're not always there to rob the place."}},
   reply={
    {{"I was looking for guns. I never looked at her feet. Damn.","So the good pair was standing right in front of me. I hate that."},
     {"I was up to my elbows in it and you solved it standing there.",
      "That's my job. You did my job, in about a second, with a plane on fire."}},
    {{"You guessed? Manuel asked us real nice to leave that girl alone.","And it worked. That shouldn't work. I need to sit down."},
     {"So that's why you're so quiet. You're not shy. You're watching.",
      "You ever do that to me? ...Don't answer that."}},
    {{"Everybody likes shoes. Nobody knows what season they're from.","Okay. Next time we rob a shoe store, you're in charge."},
     {"What else do you know that never came up? I'm serious. I need a list.",
      "I been planning around somebody who just shoots. I gotta redo everything."}}},
   later={
    "I look at everybody's feet now. I walked into a door.",
    "Tried acting like I knew something I didn't. The guy knew. It got ugly.",
    "Passed a shoe store and thought of you. Then I thought about the register."}},

  {key="want", best=3,
   ask={
    {"What do you want out of this? And don't say respect. Everybody says respect.","You get shot at for us all day. What's in it for you?"},
    {"Everybody in this crew wants something. What do you want?","Say it all works out. What do you walk away with?"},
    {"I got a number in my head. I hit it, I'm done. What are you waiting on?","Nobody does this for free. What are you really after?"},
    {"You never told me what you want. I noticed. What is it?",
     "If somebody asked you tomorrow, anything you want, what do you say?"}},
   say={
    {"Just this.","I already got it, pretty much.",
     "This is it. Somewhere to be and people who notice if I'm late.",
     "I walked into a church alone and now people save me a seat. I'm good."},
    {"Still deciding.","I'll tell you when I know.",
     "I don't know. I keep thinking it'll come to me in the car.",
     "I'll be honest, I thought you'd have that written down for me."},
    {"Enough to quit.","Enough money to stop doing this.",
     "Enough that I never have to count it. Then I'm gone.",
     "A house with a door nobody kicks in. That's it. That's the list."}},
   reply={
    {{"Nobody's happy here, man. People are just busy.","That worries me more than if you'd said money."},
     {"I do notice when you're late. I notice to the minute.",
      "Don't say shit like that to me. I gotta go be an asshole all day."}},
    {{"Decide faster. People who don't know what they want get told.","That's fair. Most people just say 'a car.'"},
     {"I could make you a list. I'm serious. Give me a night and some coffee.",
      "I can plan damn near anything, but I can't plan that. You gotta pick it."}},
    {{"See, that's an answer. Everybody else gives me a speech.","How much is enough? Get a number. People with no number never quit."},
     {"We can do that. I'm not being nice, I ran it. We can do that.",
      "You'd think that'd be easy. All the money that goes through here and nobody ever gets out."}}},
   later={
    "You said you're good right where you are. I been chewing on that. Must be nice.",
    "You figure out what you want yet? No rush. I just can't stand a blank.",
    "You got a number yet? I came up with one for you. It's high."}},

  -- sore: the answer that makes them stop talking for a while.
  {key="weight",best=1,sore=3,quick=true,after={"tss02"},
   ask={
    {"You think I just sit behind a desk?","Quick. Am I pulling my weight here?"},
    {"Word is I plan it and you guys bleed for it. That what you think?","Don't think. You'd miss me if I wasn't here?"},
    {"Somebody said I send people out and stay clean. You see it that way?","Fast answer. If I quit tomorrow, does anybody notice?"},
    {"I only care what you say on this one. Am I hiding behind that desk?","Don't be polite and don't stall. Am I a coward?"}},
   say={
    {"No.","No. Your plans keep us alive.","No. I'm still breathing because you counted the doors.","No. I walk in because you already know how I walk out."},
    {"You could drive.","Come along once in a while.","You could come along sometimes. You'd hate it, but come.","You're not a coward. You could still take a turn in the front."},
    {"Yeah.","Yeah. It's a nice desk.","Yeah. We get shot at and you get a chair.","You draw arrows on a map and we're the ones who get buried."}},
   reply={
    {{"Alright. Thank you. That's all.","Good. I count twice, you know."},{"That's exactly the job. Nobody ever says it like that.","I'm gonna write that down. No, I'm just gonna remember it."}},
    {{"I'd slow you down. But I hear you.","Aight. Fair. I'll think about it."},{"Yeah. That one's fair. I hate it, but it's fair.","Next one, I'm in the car. Don't tell Julius it was your idea."}},
    {{"Good to know. Find your own way out next time.","Wow. Okay, man."},{"I know every one of their names. Get away from me with that.","I don't sleep over those arrows. We're done talking."}}},
   later={
    "I counted the doors three times today. That's on you.",
    "I rode along on one. I sweat through the seat. You happy?",
    "I'm not mad about the desk thing anymore. I'm just not over it."}}
 },

 quiet={
  {"That one wasn't rhetorical, man.","Interesting. I'm gonna remember that.","Aight. I'll ask around."},
  {"I ask Troy something, I get four questions back. I'll take this.","I'll find out. I just wanted to hear it from you.",
   "Usually I shut up and the other guy starts talking. This isn't working."},
  {"Great. Now I'm gonna be up all night with that.","You ducked that. I'm writing down that you ducked it.",
   "I'll get it out of you. I'm patient and I'm annoying."},
  {"That's fine. You're still the only one who lets me finish a sentence.",
   "You got three kinds of quiet. That's the one where you know and won't say.","I'm not gonna push. I push everybody else."}},

 hi={
  {"Who'd you come with?","If Johnny sent you, the answer's no.","Hang on, I'm counting. ...Aight. What?"},
  {"I heard you coming this time.","What'd you do, and what's it gonna cost?","I hate people walking up on me. It's not you, it's everybody."},
  {"Thank God. Johnny's been helping.","I heard steps and I didn't reach for anything. That's new.",
   "You quit sneaking up on me. I appreciate that."},
  {"Is it bad? ...Okay. Hey.","I'm busy. Not for you. Sit.","There you are. I been right all day and nobody saw it."}},

 again={
  {"What? What happened?","I had you gone by now."},
  {"You got that 'one more thing' look, man.","No better offers, huh?"},
  {"What'd they say about me?","I think better when you're around. You don't say shit."},
  {"I had you coming back. I didn't have you this early.","Nothing's happened. You'd be the first one I call."}},

 bye={
  {"Cool. I got your number.","Aight. You didn't see any of this."},
  {"If Johnny asks, I'm not here.","Don't run anywhere. People remember running."},
  {"Be boring out there. For me.","Take two turns you don't need. Then go home."},
  {"You don't gotta call. I know you'll get there.","Everything I got for next week has you in it. So come back."}},

 cutin={
  {"How long you been standing there?","One second. This part's got numbers in it."},
  {"This one's fine. Keep talking.","Don't go anywhere. I'm about to be right."}},

 notice={
  hurt={
   {"Did anybody see you come in like that?","How many were there? How many are left?"},
   {"Who else knew where you were gonna be? Think.","I'm no good with blood. Sit. Tell me what to hold."}},
  armed={
   {"I'd really appreciate it if you put that away.","Is that for one of us? I'd like a head start."},
   {"Something's coming and I don't know about it? Talk.","Everybody in here just got real polite. Put it away."}},
  late={
   {"This late, it's either money or bad news.","I work this late 'cause nobody bothers me. ...Hey."},
   {"Everybody's asleep. This is the best this place ever runs.","I can't sleep on half a plan. What's got you up?"}},
  early={
   {"Who needs bail? It's too early for anything else.","I'm first in every morning. You're not taking that from me."},
   {"Talk quiet. I got an hour before Johnny wakes up.","There's coffee. You don't gotta say anything till it kicks in."}}},

 alone={
  "Where do I put Johnny? Where the fuck do I put Johnny?",
  "If I was a cop, where would I park?",
  "That's a good plan. That's a good fucking plan. Nobody's gonna do it.",
  "What's that say? I wrote it. What the hell does that say?",
  "Who moved this pin? Somebody moved this pin.",
  "Sixty short. Every week it's sixty.",
  "That's too easy. Why's that so easy?",
  "One of these days I'm gonna have a desk with a drawer that opens."},

 ride={
  ask={"Want a lift?","You need a ride somewhere?","Take a break, Dex. I'll drive.","Let's go, Dex. The map'll still be here."},
  yes={
   {"Just us? Aight.","Sure. Where's it parked? Which way's it facing?"},
   {"Yeah. I been adding up the same page for two hours.","Give me a minute. I gotta put some things where people can't see 'em."},
   {"Yeah. Half of that map's three months old anyway.","Let's do it, dawg. I think better when something's moving."},
   {"I already got my jacket. You been playing with your keys since you walked in.",
    "If I leave, nobody in here can find shit. Good. Let's go."}},
  text={
   {"Outside the church. I'll see you before you see me.","Aight. Outside the church. What are you driving?"},
   {"Outside the church. Go around the block once, then pull up.","I'll be outside the church. If somebody's behind you, keep going."},
   {"In front of the church. I know what street you're coming down.","Outside the church. Don't get out, don't wave, just slow down."},
   {"Outside the church. I told 'em it's a meeting. So it's a meeting.",
    "I'm outside the church. I got you nine minutes out. Don't speed to beat it."}},
  no={
   {"Not now. Somebody's lying to me and I'm this close.","Can't. I'm waiting on two guys and only one of 'em called."},
   {"I walk out of here, somebody's gonna touch the map.","Later, dawg. I'm three phone calls behind."},
   {"Not yet. Somebody's gotta be here when this goes wrong.","I want to. I got one thing left to fix. It's been one thing all day."},
   {"I got a guy coming who needs to see me behind this desk. Ask me again after.",
    "Can't right now. You see anything good out there, don't rob it without me."}},
  details={
   {"Steady. Nobody looks at steady.","No cops and don't hit anything. You do that, we're good."},
   {"Drive it like you're still making payments on it.","Windows up and go with traffic. I just wanna see who's out there."},
   {"The speed limit. Go ahead and laugh. You asked.","I'm looking at them. They're not looking at us. That's the whole drive."},
   {"Slow enough I can see who's out. Fast enough they don't get a good look at us.","You know how I like it. No noise, no dents, and we were never there."}},
  start={
   {"Windows up.","You check your taillights? Cops love a taillight."},
   {"Is this thing hot? ...How hot?","Pull out slow. We didn't do anything yet."},
   {"I don't know whose car this is and I'm not asking. That's how much I trust you.","Go. Nobody's looking. I checked both sides."},
   {"You take the mirrors. I'm off.","I didn't check under the car. First time in about four years."}},
  chat={
   {"Leave room in front. If this goes bad, that's your exit.","Everything in this city's got a bridge in front of it. I hate bridges.",
    "Anybody asks, you're giving me a ride home. That's all this is.","Radio's fine. Just keep it where I can hear a siren.",
    "You watch the road. I got everything else."},
   {"You wanna know who's in town, ask the guy at the gas station. Everybody needs gas.",
    "I got eleven guys watching corners and two guys watching the eleven.",
    "Everybody looks at the driver. Nobody remembers who was in the other seat.",
    "I know what every store on the Row makes on a Friday. They'd be embarrassed.",
    "There's a rug place Downtown been going out of business for twelve years. I wanna meet that guy."},
   {"It's never the plan that gets you caught. It's somebody's cousin.",
    "I don't like gunfights. They're sloppy. And I'm scared. But mostly they're sloppy.",
    "I quit double-checking you a while back. I didn't announce it.",
    "I can't look at a nice house. I just see the alarm.",
    "You ever see a rich guy in a hurry? Me neither. They got people for that."},
   {"You notice I haven't looked behind us once? ...Okay, once.",
    "One day I'm gonna be in a suit in some meeting, bored out of my mind. I can't wait.",
    "When I was a kid I counted the bus stops till the houses got nice. Twenty-two.",
    "People think I'm calm. I'm counting. That's all that is.",
    "I never sleep the night after a job. That's when I find everything I missed."}},
  hit={
   {"Now that's got our paint on it.","Somebody's gonna remember that.","You see that before you hit it? I'm just asking."},
   {"I had one rule. I had like six, but that was the big one.","That's paint, glass and a description. Keep moving.",
    "Johnny'd be real proud of you right now. Think about that."}},
  slow={
   {"If we're waiting on somebody, you should've told me.","Two people sitting in a car. You know what that looks like?","Somebody's gonna write down our plate."},
   {"We look like we're casing the place. I haven't even picked a place.","I already counted everybody out here. Let's go.",
    "Come on, man. I don't like sitting. Shit finds you when you sit."}},
  fast={
   {"Is somebody chasing us? No? Then slow the fuck down.","You're making people curious, man. Quit it.","Nobody goes this fast for no reason. Cops know that, too."},
   {"You're driving like we robbed something. Did we rob something?","I came out here to look at the city. It's a blur.",
    "Slow it down, dawg. I got plans that need me alive."}},
  slide={
   {"Tell me you didn't mean to do that.","You used the whole road. Both sides.","Now there's tire marks leading right to us."},
   {"We're sideways. Why are we sideways?","That was pretty. Don't ever do it with me in here.",
    "That was about forty bucks' worth of tire, man."}},
  cops={
   {"Fuck. See, this? This is what I didn't want.","Don't go straight. They got radios. Turn."},
   {"Get two corners between us and them. Then we're just another car.","If they get us, we never met. I know we're in the same car. We never met."}},
  gang={
   {"That's not a cop. Cops don't hang out the window.","They know the car. Lose them or lose the car."},
   {"Somebody told these muthafuckas where we'd be. I'll think about that later. Drive.","You drive, I'll get down. We both know who's good at what."}},
  good={
   {"Nobody looked at us once. That was nice.","No dents, nobody behind us. Aight.","That was boring as hell. Thank you."},
   {"I got more out of that window than I got all week.","I never grabbed the door. I noticed that.",
    "That was so quiet I started looking for what's wrong with it."},
   {"We were never out there. That's the best thing I can say about a drive.","I got five things I gotta go write down. Thank you.",
    "You drive me around and you don't want anything. I keep waiting for it."},
   {"I never told you where to turn. Not one time. I'm still thinking about that.",
    "I had a whole list of shit to say about your driving. I never got to use it.",
    "Let's do that again. I'm not writing it down. I'll just remember."}},
  bad={
   {"Cool. So the whole city's seen us together now.","Get rid of that car. Not tomorrow. Now."},
   {"I've been in police chases that were calmer than that, man.","Give me a while. I'm gonna go sit in a room that doesn't move."}},
  hospital={
   {"You up yet? Don't sign anything.","What name did they put on your chart? Don't text it."},
   {"Nurse asked who to call for you. I went through your phone. It's just us, man.",
    "I saw it coming and I still couldn't do shit about it. I hate that. You okay?"}},
  arrest={
   {"Cop asked me your name. I said I don't have one for you. I wasn't even lying.",
    "I walked off like I didn't know you. Nothing personal. You'd do the same."},
   {"I called a lawyer. He talks enough for both of you.","I keep going over it. There was a left we should've took. That's on me."}},
  abandoned={
   {"I stood out there ten minutes. That's nine more than I give people.","You got a reason? I already thought of all the bad ones."},
   {"Anybody else does that, I got a theory. I don't want a theory about you. Call me.","I told everybody you had a reason. So get a reason."}}}
}
