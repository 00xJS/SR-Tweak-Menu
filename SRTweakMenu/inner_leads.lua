-- Who knows about which activity, and how they put it. Each of them knows the streets of the gang they work on:
-- Dex the Carnales, Gat the Vice Kings, Lin and Troy the Rollerz. Julius knows about everything.
-- Row: the game's own name for the activity, its kind, and where its marker stands (its scene in the stock files).
local L={}
L.list={
 {"tss_pimp01","snatch","on the Row"},{"demo_derby","derby","at the Ultor Dome"},
 {"lc_chop01","chop","by the docks"},{"lc_drug01","drug","by the factories"},{"lc_escort01","escort","at the airport"},
 {"lc_fraud01","fraud","in the Barrio"},{"lc_hijack01","hijack","at the airport"},{"lc_hitman01","hit","at the airport"},
 {"lc_pimp01","snatch","in the Barrio"},{"lc_racing01","race","at the airport"},{"lc_vandal01","mayhem","by the train yard"},
 {"vk_chop01","chop","Downtown"},{"vk_drug01","drug","by the museum"},{"vk_escort01","escort","in the Red Light"},
 {"vk_fraud01","fraud","Downtown"},{"vk_hijack01","hijack","in the High End"},{"vk_hitman01","hit","in Sunnyvale"},
 {"vk_pimp01","snatch","in the Red Light"},{"vk_racing01","race","Downtown"},{"vk_vandal01","mayhem","in the High End"},
 {"wr_chop01","chop","in Chinatown"},{"wr_drug01","drug","in the suburbs"},{"wr_escort01","escort","in the suburbs"},
 {"wr_fraud01","fraud","in Chinatown"},{"wr_hijack01","hijack","by the truck yard"},{"wr_hitman01","hit","in Chinatown"},
 {"wr_pimp01","snatch","by the trailer park"},{"wr_racing01","race","in Ashland"},{"wr_vandal01","mayhem","in the suburbs"}
}
L.turf={Dex="lc_",Gat="vk_",Lin="wr_",Troy="wr_",Julius=""}
-- The game's own counter for each kind (its list of statistics).
L.stat={derby=50,escort=51,fraud=52,hijack=53,hit=54,snatch=55,race=56,drug=57,mayhem=58,chop=59}
function L.knows(name,id) local t=L.turf[name];return t~=nil and id:sub(1,#t)==t end
-- %s: where. go: the player takes it. none: nothing right now. done: it is behind them.
L.words={
 Julius={
  snatch={"There's girls workin' %s who want out, and a pimp who says no. Go change his mind.","Some pimp %s is holdin' on to girls that ain't his to hold. Go get 'em."},
  derby={"They crash cars for money %s. Seems a waste to me, but you might like it.","There's a derby %s. Last one rollin' gets paid."},
  chop={"Chop shop %s got a list. They pay if the car's right.","Man runs a chop shop %s. Bring him what's on his list."},
  drug={"There's a dealer %s needs somebody watchin' his back. I don't love it. It's work.","Somebody %s is movin' product and he's scared. He pays for company."},
  escort={"They need a driver %s. Quiet one. Keep the news off 'em.","There's drivin' work %s. Don't look in the mirror and don't tell me about it."},
  fraud={"Folks %s get paid to fall in front of cars. This city, I swear.","There's an insurance man %s. You get hit, you get a check."},
  hijack={"There's freight movin' %s that ain't ours yet.","Somebody %s wants a truck took off the road. That's you, if you want it."},
  hit={"There's a man %s with a list of names. Every name on it earned it, he says.","Somebody %s is payin' for people to disappear. Be careful who you do that for."},
  race={"They race %s. Used to do that myself. Won some, too.","There's a race %s. Go remind 'em who drives in this city."},
  mayhem={"Somebody %s pays to have things broke. Just things, you hear me?","There's money %s for tearin' the place up. Stay off the porches."},
  go={"Check your map. Watch yourself.","Good. You know the spot?","Alright. Go see 'em, tell 'em I sent you."},
  none={"Nothin' right now. That's a good thing.","It's quiet. Let it be quiet."},
  done={{"Heard you handled that. Good.","Word got back to me. You did right.","That's how you get your name around."},
   {"I heard. You don't need me pointin' you at things no more, but I like doin' it.","They're talkin' about you out there. The good kind.","That's one more corner that knows your face."}}},
 Lin={
  snatch={"There are girls working %s for an idiot. Go take them off his hands.","Some asshole %s thinks he owns people. Go correct him."},
  chop={"There's a chop shop %s. They've got a list. You can read, right?","The chop shop %s pays for the right car. So, not yours."},
  drug={"A dealer %s needs a babysitter. Try to stay awake.","Somebody %s is moving product and keeps getting shot at. Ride with him."},
  escort={"They need a driver %s. Lose the vans, get paid.","There's escort work %s. Easy money if you know where the brake is."},
  fraud={"There's a guy %s who pays you to get run over. I know. I thought of you.","Insurance scam %s. Find a car that can't stop. They're everywhere."},
  hijack={"There's a load moving %s. Take it while it's still moving.","Somebody %s wants a car stolen with a guy still in it. Fun."},
  hit={"There's a hit list %s. Some of my new friends are on it. I won't miss them.","A guy %s pays for bodies. In and out. Don't stand around."},
  race={"They race %s. Beat them and maybe I'll learn your name.","There's a race %s. It's full of assholes with wings on their cars. Go ruin it."},
  mayhem={"Somebody %s pays you to wreck the place. You'd do it anyway.","You want to break things for money? There's a guy %s."},
  go={"Punch it into your GPS. Don't embarrass me.","You got directions. Go.","Fine. Follow the map, and shift when it screams."},
  none={"No. Go wash your car.","Nothing. I'm as bored as you are."},
  done={{"You did it. Huh. Okay.","I heard. You didn't suck.","So you can finish something."},
   {"Heard about it. I'd have been faster, but not by a lot.","Not bad. Don't let it go to your head, there's enough in there.","I told a guy you'd do it. He owes me twenty."}}},
 Gat={
  snatch={"Pimp %s needs his ass kicked and his girls gone. That's a good morning.","There's a bunch of pimps %s. Go take their girls and their teeth."},
  chop={"Chop shop %s wants cars. They want 'em whole, which, fuck that, but they pay.","There's a guy %s who'll buy any car on his list. No questions. I asked."},
  drug={"Dealer %s needs a guy to shoot out the window. You're a guy. You got a window.","Somebody %s keeps getting robbed on his route. Go rob 'em back."},
  escort={"They need a driver %s. It's all about losing the news vans. Hit one for me.","Driving job %s. I got fired from that. Long story. Short ride."},
  fraud={"You can get paid to get hit by a car %s. I ain't joking.","Insurance fraud, %s. Jump in front of a bus. You'll be great."},
  hijack={"There's a truck %s with somebody else's shit in it. Go fix that.","Somebody %s needs a truck jacked. You do the driving part, or the other part, or both."},
  hit={"Guy %s has a list. You shoot the list. Best job in the city.","There's contract work %s. Get in close. It's friendlier."},
  race={"There's a race %s. They got rules. I got thrown out.","They're racing %s. If you can't win, wreck the guy who is."},
  mayhem={"Somebody %s is paying cash to wreck shit. Cash. I thought I dreamed it.","There's a guy %s who pays you to break shit. I've been doing it for free like an idiot."},
  go={"Go make some noise.","Alright! Tell me what broke.","If it gets good and you didn't call me, I'm gonna be hurt."},
  none={"I got nothing. I'm dying here.","Nobody's paying for anything today. Fuckin' peace."},
  done={{"Heard you did it. Anybody bleed?","Nice. I knew you had some asshole in you.","See? Work can be fun."},
   {"I heard! I told two people. They acted scared. It was great.","That's my friend, I said. That one right there.","Okay, next time I'm coming. I'm not asking."}}},
 Dex={
  snatch={"There's a crew running girls %s. Taking 'em hurts somebody's money. I like that.","Pimps %s pay up to the Carnales. Take their girls, cut the check."},
  chop={"There's a chop shop %s, and he pays full price if you follow the list.","Guy %s has a shopping list. Bring it clean and he pays the same day."},
  drug={"Somebody's moving product %s and needs cover. Learn his route while you're there.","There's a dealer %s who can't keep a bodyguard alive. Be the first."},
  escort={"They need drivers %s. Keep the news vans off your ass and you get paid.","You know how to lose a tail? They pay for that %s."},
  fraud={"There's an insurance guy %s. It's dumb, but the checks clear.","People %s are jumping in traffic for money. The math works, if you bounce."},
  hijack={"There's a shipment that goes %s. Somebody'll pay if it goes missing.","Trucks run in and out %s all day. Somebody wants one of them."},
  hit={"There's contract work %s. Read the whole page before you pull anything.","Man %s has names and money. Plan your way out first."},
  race={"There's a race %s. Half the Carnales' drivers show up. Take notes, then take the money.","They race %s. It's a good way to see who's got a fast car."},
  mayhem={"Somebody %s pays for broken property. It's all insured. Everybody wins.","There's a guy %s who wants the place torn up on a clock. Start with the fences, they're quick."},
  go={"Know your way out before you go in.","You got that? Call me if it smells wrong.","Alright, look at your map. Don't use your own car."},
  none={"Nothing I'd send you to.","It's all quiet. I don't trust it, but it's quiet."},
  done={{"I heard it went clean. Good.","That worked out. I'll remember it.","Good work. Lay low for an hour."},
   {"Clean work, man. That's why I ask you.","Heard about it. You made that look like I planned it.","That's money I don't have to chase. Appreciate it."}}},
 Troy={
  snatch={"There's some girls %s who'd like to leave, and nobody's letting 'em. That's not right.","Somebody ought to get those girls away from the pimps %s. I mean you."},
  chop={"There's a chop shop %s. I didn't say that. He's got a list.","Guy %s buys stolen cars. Allegedly. Every day. Till six."},
  drug={"There's a dealer %s who wants protection. I'd wear a vest.","Somebody %s needs a guy riding shotgun. An actual shotgun, probably."},
  escort={"They need a driver %s. Watch out for the news vans. I can't be on the news.","There's a driving job %s. Just, you know, look at the road."},
  fraud={"People %s are getting hit by cars. On purpose. For money.","There's an insurance scam %s. You jump in traffic. It's stupid. It pays."},
  hijack={"There's a truck job %s. The driver doesn't get a say in it, so be nice.","Somebody %s wants a load taken. Try not to shoot the guy who's just at work."},
  hit={"There's a hit list %s. I'm not saying do it. I'm saying it pays.","Guy %s is paying for bodies. Leave the rest of the street out of it."},
  race={"They race %s at all hours. Cops hate it. I hear.","There's a street race %s. Wear the seat belt, man. Nobody does."},
  mayhem={"There's a guy %s who pays you to wreck stuff. Do the empty stuff, okay?","Somebody %s wants the place smashed up. I counted the hydrants. There's a lot."},
  go={"Okay, check your map. Be careful.","You got that? You didn't get it from me.","Check your map. Call me after, so I know you're alive."},
  none={"Nothing I know about. Which is weird, 'cause I know stuff.","It's quiet out there, man. Enjoy it."},
  done={{"Heard you did it. You okay?","So that went fine? Good. Good.","I heard. Nobody got your plates, right?"},
   {"You did it, kid. I only worried most of the time.","Heard it went okay. I had two cigarettes about it.","Nice work, kid. Now go home the long way."}}}
}
-- Asked what it is, exactly.
L.more={
 Julius={
  snatch="You get 'em in your car, you keep the pimp off, and you drive 'em where he can't follow.",
  derby="Last car movin' wins. Don't matter how ugly it is when you're done.",
  chop="He names a car, you find one and bring it in. He pays less if you bend it.",
  drug="You ride with him and shoot back while he makes his stops. That's all of it.",
  escort="Fella in the back wants his privacy. News van gets close, you lose it.",
  fraud="You step in the road and let somebody hit you. Harder you fall, more it pays.",
  hijack="You take the truck and bring it where they say, before somebody takes it back.",
  hit="You get a name and a place they like to be. Some of 'em gotta go a certain way.",
  race="Drive through every marker and get there first. Ain't no trick to it.",
  mayhem="There's a clock on it. Break enough before it runs out, and you get paid."},
 Lin={
  snatch="You pick them up, somebody shoots at you, you drive. You do that every day for free.",
  chop="He gives you a list. You bring the car, and you don't scratch it. That's where I'd worry.",
  drug="He drives, you shoot. He makes a few stops. Everybody wants what's in the trunk.",
  escort="There's a guy in the back seat who can't be on TV. Vans show up, you outrun them.",
  fraud="You throw yourself at cars till the money's good. Try to look surprised.",
  hijack="You take it with the driver still in it, and you deliver it before his friends catch up.",
  hit="You get a name, and where they hang out. Then they don't hang out.",
  race="Hit the checkpoints, finish first. If you're second, don't call me.",
  mayhem="You get a few minutes and a whole street. More expensive stuff, more money."},
 Gat={
  snatch="Punch a pimp, load up the car, drive like hell. It's basically a field trip.",
  chop="He wants one kind of car. You steal it, you don't wreck it. I know. That part sucks.",
  drug="You hang out the window with a gun, and the guy drives you around. I'd pay them for that.",
  escort="Somebody's in the back doing something. Vans want to film it. You drive away from the vans.",
  fraud="You get hit, you fly, somebody fills out a form. I don't do forms. That's why it's you.",
  hijack="You point a gun at a truck till it's your truck. Then you take it for a drive.",
  hit="They tell you who. Sometimes they tell you with what. I love it when they're picky.",
  race="First one there wins. Nobody ever said the car has to have all its doors.",
  mayhem="You smash shit till the clock stops. Mailboxes, windows, whatever's looking at you."},
 Dex={
  snatch="Get the girls in the car, lose the pimp, drop them off. Park facing out.",
  chop="One car at a time, the exact model. Damage comes out of your cut.",
  drug="He's got stops to make, and there's people who want to stop him. You're on the gun.",
  escort="The client's in the back. If a van films you long enough, it's over. Use the side streets.",
  fraud="There's a number you have to reach before the clock runs out. Traffic does the rest.",
  hijack="Take the truck, then make the drop. The drop's the hard part. That's when they show up.",
  hit="Each name comes with a spot. Wait there, do it once, walk away. Don't run.",
  race="It's checkpoints. Learn the route on a slow day, and it's free money.",
  mayhem="It pays by damage, and there's a clock. Pick a street with a lot of glass."},
 Troy={
  snatch="You get them out, you get them in the car, you drive. The pimp's not going to like it.",
  chop="He wants a certain car, in one piece. I don't know whose. I really don't want to.",
  drug="The guy makes his rounds, and you make sure he gets home. People are gonna shoot.",
  escort="It's driving. You got a couple in the back and a news van behind you. Don't let it get close.",
  fraud="You get hit on purpose, somebody signs something, you get cash. Cover your neck.",
  hijack="You take the truck and run it where they want it. Cops notice a stolen truck pretty quick.",
  hit="They give you a name and where to look. I don't want to know the names, okay?",
  race="Checkpoints, first place, cash. Somebody always ends up in a store window. Don't be him.",
  mayhem="You've got a few minutes to break as much as you can. Things. Not people. Please."}}
-- Asked for something else once too often. Serious, plain, and joking.
L.enough={
 Julius={"That's all I got, playa. You want it or not?","I ain't readin' you the whole list. Take it or leave it.","This ain't a restaurant. That's the job.",
  "I gave you four. Pick one, or go get some rest.","You're pickier than my mother at a fish market. Yes or no?","Somebody's gotta do it. If it ain't you, say so."},
 Lin={"That's it. Take it or don't.","I'm out of ideas, and you're out of patience. Yes or no?","Do I look like the classifieds? That one, or nothing.",
  "I've got a car waiting. You want the job or not?","You turned down everything I had. This is the last one.","Keep shopping like this and I'll start charging you."},
 Gat={"Holy shit, pick one. That one. Go.","That's all of 'em. You want it, or you want a hug?","No more. That one, or you can come watch me be bored.",
  "What are you, on a diet? Take the fucking job.","I'm done. I don't even know this many people.","Last one. Say no again and I'm telling everybody you're scared."},
 Dex={"That's everything I've got. In or out?","I don't have a fifth one, man. It's that or nothing.","You're not gonna find a better one by asking me again.",
  "I spent all week lining these up. Choose.","At some point you just have to go to work. Is it a yes?","Take that one. If it's bad, you can say you told me so."},
 Troy={"That's all I know about. Yes or no?","Come on. I'm not a job agency.","I'd tell you if there was more. There isn't. You want it?",
  "Look, I stuck my neck out for these. Take one or let it go.","You ask a lot of questions for somebody who doesn't want work.","That's the last one. My other friends just say yes, you know."}}
return L
