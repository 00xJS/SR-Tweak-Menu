local V={}
-- Separate from gameplay RNG. One-time events keep their existing gates.
function V.pick(s,key,a,b)
 assert(type(a)=="string" and type(b)=="string" and a~=b,key)
 local d=s.data
 d.rotations=d.rotations or {}
 local n=d.rotations[key]
 if not n then
  n=d.storySeed and require("inner_replay").roll(s,key) or s.api.dialogueSeed or 0
 end
 d.rotations[key]=n+1
 return n%2==0 and a or b
end
V.tips={
 {"Some girls on the Row wanna walk and a pimp says no. Go change his mind.","Go get them girls off the Row. Drop a few pimps while you're out there.","Got some girls on the Row need a ride and a pimp needs a beatin'. You're up.","Go get them girls off the corner for me. What happens to the pimp's your business."},
 {"There's a race out in Ashland. Try not to embarrass me.","You think you're fast? Go tell the Ashland crowd. They could use a laugh.","Take that car out to the Ashland races. Take their money, too.","Go race in Ashland. Call me after. I want to hear who cried."},
 {"Chinatown chop shop's got a list. Don't bring 'em junk.","See what's on that chop shop list in Chinatown. It won't be a minivan.","That Chinatown list's got good stuff on it. I'd steal half of it for fun.","Short on cash? Hit that chop shop in Chinatown. Tell 'em I said to pay you right."},
 {"You smash shit, they pay you. Read that again.","There's a guy paying for wrecked storefronts and nobody fuckin' told me?","Go break that guy's stuff for money. If anything explodes, count it for me.","You're getting paid to break shit without me? That hurts, man. Break something big."},
 {"There's a scam Downtown. You get run over, they cut you a check.","Go get hit by a truck Downtown. I mean that as career advice.","You go over a windshield Downtown, I wanna know the hang time.","Do that insurance thing Downtown. If you die, can I have your car?"},
 {"There's money by the airport if you can drive and keep quiet. You qualify.","The airport needs drivers. Side streets, no cameras, eyes off the mirror.","Take one of them driving jobs at the airport. Whatever you hear, keep driving.","Driving job by the airport. Easy cash. Put a towel down first. Trust me on that."},
 {"Somebody in Chinatown's got names and money. Watch who's watching.","Chinatown's got contract work. They want it done a certain way, so read it.","I hate that Chinatown list. If it's gotta be somebody, make it somebody careful.","You do a Chinatown job, dump the gun and go home. You didn't hear that from me."},
 {"Some guy in Chinatown pays you to get run over. What's wrong with people?","You wanna be in front of a car for once? Chinatown's paying.","Chinatown insurance job. Roll when you hit. I saw it in a movie.","I'm not watching you do that Chinatown job. Call me when it's over."}}
V.cd={
 [0]="You see a CD on the ground in Stilwater, you grab it. Somebody worked hard on that.",
 [1]="One down. Bring me nine more and it gets interesting.",
 [10]="That's ten. There's a song of mine on your player now. Go listen.",
 [20]="Twenty CDs. Tell me nobody threw out one of mine.",
 [30]="Thirty. You've got half this city's bad taste in your car.",
 [40]="Forty? Where are you keeping them? Do you own a shelf?",
 [50]="Fifty. You're so close it'd be embarrassing to stop now.",
 [60]="That's every last one. I know people with record deals who quit sooner."}
V.music={
 ["AISHA_DFM.wma"]={"You found my record. Is that hook stuck in your head yet?","Good. Now it's in your head and you're stuck with me.","Too much is the whole reason it sells."},
 ["aisha_bouncelikemycheck.wma"]={"You played Bounce Like My Checks yet? Did it rattle anything loose?","Good. I want old ladies clutching their purses at red lights.","I'll turn it down when I'm dead."},
 ["aisha_leavetheho.wma"]={"You heard Leave The Ho. Tell me the truth. Was I mean?","And I was being nice about it.","Only a little? I must be going soft."}}
V.nag={
 Julius={"I gave you somethin' to do.","Fuck you waitin' on?","A week. God built the whole damn world in less."},
 Lin={"You dead or just lazy?","Get off your ass. I'm running out of cigarettes here.","A week. I could've walked there and back. In heels."},
 Gat={"We doing this or what?","I could've done this drunk by now.","A week. I've shot guys for less."},
 Troy={"Come on, man. You around or not?","I know you got a phone.","A week, kid. People are asking me."},
 Dex={"You get lost?","I got a schedule, man.","Seven days, dawg. I got older."},
 Aisha={"Are you coming or am I doing my nails?","I've been ready for an hour. I look amazing. Where are you?","A week. I've had better service at Freckle Bitch's."}}
V.favor={
 welcome="You're in, playa. Keep this number. Crew don't know you yet. Fix that and they'll ride for you.",
 again="Rim Jobs again? My guy's going to think I like him.",
 invite="That thing of yours still run?",callback="You got wheels again, or are you taking the bus?",
 which="The one you say is fast. Prove it. Pick me up at the Ultor Dome.",
 wreck="Already? Jesus. Call me when you steal another one.",ride="Yeah. And if you take it slow, I'm jumping out.",
 details="Pick me up at the Ultor Dome. I want to see if you know what a corner is.",quiet="Good. I'd rather hear the engine anyway.",
 trust="Anywhere but the freeway. Show me one of those alleys.",talk="Next left. Don't slow down, don't be a baby.",
 reassure="Good. I already told people you were dead, so this is awkward.",later="Whatever. You know my number.",
 joined="I'm here. Who are we pissing off?",missed="Can't. I've got idiots standing right next to me.",
 offer="Truck's in. So you can drive something big. Now drive something good.",
 connect="There's a Roller at Rim Jobs who keeps staring at my tits. He does good work.",
 junkers="I bring him beaters to fix up. I'm out of beaters, so you're up.",
 price="Thirty percent off. You're a friend of mine trying to get into racing.",
 find="Rim Jobs. You're my friend looking to race. That's all he needs to know.",
 bottle="Get the nitrous, too. I want to find out if you scream.",
 plain="No nitrous in that one. You'll have to use talent. Good luck.",
 pickup="Meet me at the Ultor Dome. Three minutes. Impress me.",
 drop="Back where we started. Let me out, I need a smoke.",
 ["ending.impressed"]="Okay, that was good driving. Don't smile. It's creepy.",
 ["ending.mocked"]="I finished a whole cigarette at one stop sign. One.",
 done="Truck made it. I've got something for you. No, not that."}
return V
