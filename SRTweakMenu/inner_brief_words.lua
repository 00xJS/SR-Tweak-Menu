-- The words of inner_briefs.lua, one entry for every mission and stronghold the player is asked to do.
-- brief: what the one who gives it wants, before it. It says only what they could know at that point: nobody talks
-- about an attack, a trap or a setup that is still to come. nag: it is still open. after: what others say about it
-- (never the one who gave a mission; he has his own words for that). Who holds what, and why, comes from the game's own
-- summaries: MSN_*_STORY in US_Strings.
local W={brief={},nag={},after={}}
local function add(id,brief,nag,...) W.brief[id],W.nag[id],W.after[id]=brief,nag,{...} end
-- ------------------------------------------------------------ the Row
add("tss02",{"The other three are down at our docks, shootin' it out. Come get me.","There's a fight at the docks, and it ain't our fight yet. Pick me up."},
 {"The docks still ain't ours. Come get me and Troy.","They're still at our docks, and I'm still waitin' on a ride."},
 {"Dex","Heard you cleared the docks. So the Row's ours. That's a start.","Docks are ours. Now I can plan something."},
 {"Gat","You took the docks without me? That hurts.","Next time there's a war at the docks, you call me first."})
-- ------------------------------------------------------------ Los Carnales: Dex
add("lc01",{"Come by the church. I want to talk about where the Carnales get their money.","Drugs pay for everything the Carnales do. I've got a way to fix that. Come by.",
  "I've got a plan for the Carnales. I want you to hear it first. Come by the church."},
 {"Every day we wait, the Carnales cook more of that shit. Come by.","The Carnales still get paid every night. That bothers me."},
 {"Julius","Two labs gone in one day. Dex said you'd do. He was right.","Those labs are gone. The Row's gonna breathe a little easier."},
 {"Troy","Two labs? I was still looking for the address of the big one.","I'm working on where the big plant is. You bought me some time."},
 {"Gat","You blew up labs and didn't bring me back a souvenir?","Two labs! I'd have done three. There's only two? I'd have found one."})
add("lc02",{"Troy found the Carnales' plant. We're not going in the front door. Come by.","I don't want their plant yet. I want one of their trucks. Come see me.",
  "Everybody wants to hit that plant. I've got something smarter. Come by."},
 {"That truck won't sit around for us. Come by.","I still need that truck. Troy's ready. Are you?"},
 {"Troy","My hands are still shaking from that truck. You cover a guy pretty good.","I hotwired a truck with people shooting at me. Let's never do that again."},
 {"Julius","Truck's in the garage. Dex is lookin' at it like it's Christmas.","Dex won't tell me what that truck's for. I'll give him a day."},
 {"Gat","There's a truck in the garage, and nobody lets me touch it.","You stole a truck, and Dex won't tell me what for. Is it a surprise? Is it for me?"})
add("lc03",{"You want to know what that truck's for? Come by the church.","Truck's getting fixed. Come by, I'll walk you through it.",
  "Come by. I'll tell you about the truck, and you tell me if I'm crazy."},
 {"The plan's ready. I just need somebody to hear it.","I've had this truck plan in my head for days. Come by."},
 {"Julius","They came into our neighborhood. That ain't happenin' twice.","You held the Row today. I saw it. People saw it."},
 {"Gat","They came to us! It was like room service!","Carnales all over the Row, and I didn't even have to drive. Great day."},
 {"Troy","They came right up our street. I haven't sat down since.","That was close. Too close. I'm glad you were there."})
add("lc04",{"Truck's ready. We're going to deliver it right back to them. Come by.","Time to give the Carnales their truck back. With a few people in it.",
  "The truck, the plant, all of it. This is the one I care about. Come by."},
 {"That truck's out of excuses. So are we.","I can't keep that truck in the garage forever."},
 {"Julius","Their own plant. Drove right in. Dex ain't stopped smilin'.","We got their plant. That's not a corner, playa. That's the whole store."},
 {"Gat","You hid in a truck? And it worked? I owe Dex twenty bucks.","Dex told me about the truck. Smart. I'd have used a rocket."},
 {"Aisha","So you got into that plant in the back of a truck. Romantic.","Dex is so proud of that truck, he told me about it. Dex. Told me something."})
add("lc05",{"Hector Lopez is meeting somebody at the docks. He shouldn't have. Come by.","We found a memo. Hector's going to the docks. Come see me, and bring good eyes.",
  "I know where Hector Lopez is going to stand, and when. Come by."},
 {"Hector's not going to wait for us at those docks forever.","I've got a rifle here with your name on it. Come get it."},
 {"Julius","Hector Lopez. I never liked the man. I ain't gonna dance about it, either.","Hector's gone. His brother ain't gonna take that quiet. Keep your head up."},
 {"Gat","One shot? One? I'd have gone through a whole box.","Hector's dead, and I was where? Right here. Like an asshole."},
 {"Troy","Hector Lopez, from that far away? Remind me to stay on your good side.","It's all anybody talks about. They've got no idea who did it. Good."})
add("lc06",{"A guy named Manuel just got to town. He speaks for the Colombians. Come by.","I need a ride to a strip club. It's business. I'm serious.",
  "There's a man I want to talk to, and he picked a strip club. Come drive me."},
 {"Manuel won't be in town forever. I need that ride.","I can't show up to meet the Colombians on a bus."},
 {"Julius","Victor set that up. He wants you for Hector. Don't go nowhere alone.","Dex walked you into that. He knows it. Go easy on him."},
 {"Gat","Dex took you to a strip club and you got shot at? Worst date ever.","Victor was there, and nobody called me? I'd like to meet him."},
 {"Troy","That tip was garbage. I'm going to find out who passed it on.","Dex told me about the club. You two were lucky. Really lucky."})
add("lc07",{"Victor's been too quiet since the club. I want more people at the church.","Victor isn't done with us. I'd feel better with you at the church.",
  "I don't like how quiet Victor is. Come stand next to me for a while."},
 {"Still nothing from Victor. That's worse. Come by.","I keep looking at the door. Come by the church, would you?"},
 {"Julius","They came for the church. The church is still here. They ain't.","That church been through worse than Victor. Not by much."},
 {"Gat","That big fucker Victor would not go down. I loved it.","Took about a thousand bullets, that guy. I'm gonna miss him."},
 {"Troy","Victor's dead. I checked. Then I checked again.","I didn't think that man could die. I'm still not sure."})
add("lc08",{"Julius wants to sit down with the Colombians. He wants you there. Come by.","Manuel's ready to talk for real this time. Come by the church.",
  "We're about to do business with very serious people. Come by. Wear a clean shirt."},
 {"The Colombians don't like waiting. Neither do I.","Julius keeps asking where you are. The Colombians are going to start."},
 {"Troy","My plan, your car bomb. I can't believe that's a sentence I just said.","There's a hole in a police station. Sure. I'm fine with that. I'm totally fine."},
 {"Julius","Deal's done. I shook the man's hand. Now I wanna wash mine.","Angelo came right in the door on us. That boy's got nothin' left but nerve."},
 {"Gat","You blew a hole in a police station? That was on my list! My list!","You got to blow up a cop shop, and I got a phone call about it."})
add("lc09",{"We've got Angelo's address. Come pick me up.","Angelo Lopez has a front door, and I know where it is. Come get me.",
  "Let's go see Angelo at home. You drive. I'll knock."},
 {"Angelo's going to move if we keep sitting here.","That address is only good while he's still living there."},
 {"Julius","He went out a window? Man's got nine lives. He used about eight.","Angelo got away. He ain't got nowhere to get to, though."},
 {"Gat","You let him drive off? Okay, but was it a good chase?","He got you with the drawbridge? I'd have jumped it. Just saying."},
 {"Troy","I've got my guys looking for Angelo. He can't hide for long.","Dex told me about the drawbridge. That must've hurt."})
add("lc10",{"Angelo's running out of places to sleep. Come by. We finish this.","Troy's people are looking for Angelo. Come by, so we can move when he does.",
  "It's almost over with the Carnales. I want you there for the end."},
 {"If Angelo gets out of this city, we start all over.","Angelo's still breathing. That's on both of us."},
 {"Julius","That's the Lopez family. All of 'em. Go get some sleep, you earned it.","No more Carnales. I keep sayin' it out loud."},
 {"Gat","You shot down a plane! A plane! I'm telling everybody!","I've never shot a plane. Don't rub it in."},
 {"Troy","The Carnales are done. I didn't think we'd ever say that.","You got a whole plane. I'm never flying again."})
-- ------------------------------------------------------------ the Vice Kings: Gat, and Julius for what is his
add("vk01",{"Come by. I wanna talk about the Vice Kings. Mostly about killing them.","Julius gave me the Vice Kings. Come by the church. Bring a gun. Bring two.",
  "I've been saving the Vice Kings for you. Come by the church."},
 {"The Vice Kings are still walking around. With their legs and everything.","I've got a whole gang here and nobody to shoot it with. Come on!"},
 {"Julius","Those girls are safe 'cause of you. Johnny won't say it, so I will.","You brought those girls home. That's what this is supposed to be about."},
 {"Dex","You followed a kidnapper across town and he never saw you? I'm impressed.","Good work with those girls. Now the Vice Kings know we're serious."},
 {"Troy","Those girls are home. That's the best news I've had all month.","I heard about the warehouse. You did good, kid. I mean it."})
add("vk02",{"A friend of mine needs out of a record deal. I said you know about explosives.","Somebody I know signed with Kingdom Come. That was dumb. Come help fix it.",
  "I need you for something, and you can't laugh. It's for a friend. Come by."},
 {"My friend's still stuck in that contract. She's pissed. Mostly at me.","Come by already. I've got a car that needs to explode."},
 {"Julius","Whole city's cryin' over that girl. You keep your mouth shut, now.","That was a hell of a thing you two did for her."},
 {"Dex","Every station's playing her songs. You did that. Don't tell anybody you did that.","A dead singer sells more records. The Vice Kings just made money on it. Funny."},
 {"Aisha","They're selling shirts with my face on them. I don't get a dime.","The whole city's crying about me. I should've done this years ago."})
add("vk03a",{"There's a cathouse in Prawn Court paying the Vice Kings' bills. Let's close it.","You know Prawn Court? The Vice Kings have a brothel there. Not for long.",
  "Madame Tanya runs a brothel for the Vice Kings. I'd like to leave a review."},
 {"That brothel's still open. Business is good. That pisses me off.","Tanya's still counting money in Prawn Court. Come on."},
 {"Julius","That house in Prawn Court's closed. Good. Shoulda never been open.","Tanya wasn't there. Don't let it eat you. She'll turn up."},
 {"Dex","That brothel was real money for the Vice Kings. They'll feel that.","You closed the place, and Tanya got away. Half a win's still a win."},
 {"Troy","I'll ask around about Tanya. Somebody's hiding her.","So Tanya wasn't home. I'll see what I can find out."})
add("vk04a",{"Troy found Tanya! She's hiding out in the old police station. Come by.","I know where Tanya is. We go in, we say hi, we leave. Come by the church.",
  "I finally get to meet Tanya. Come by. Wear something you don't like."},
 {"Tanya's right there! She's right there! Come on!","How long do you think she's going to sit in that police station?"},
 {"Julius","They got him. I know. Sit tight. I'm workin' on it.","You got out. That's one. I'm gonna get the other one."},
 {"Troy","I told him where she was. That was me. I can't stop thinking about it.","We're going to get him back. Right? Tell me we're going to get him back."},
 {"Dex","It was a setup, and I didn't see it. I'm sick about it.","I keep going over it. Where we went in, who knew. I missed something."},
 {"Aisha","Tell me you've heard something. Anything. Lie to me if you have to.","He's too stubborn to die. I'm going to keep saying that."})
add("vk05",{"I know how we get our boy back. Come see me.","Tanya's got a limo and a driver. She's about to get a new driver. Come by.",
  "I ain't slept. But I got a plan. Come by the church."},
 {"Every day we wait, they're workin' on him. Come see me.","He ain't got time for you to think about it."},
 {"Gat","You showed up in a limo. A fucking limo. I love you, man.","I'm back! I limp now. It makes me look mysterious."},
 {"Dex","He's home. I'm buying. Don't tell anybody I said that.","A limo driver. Julius thought of that? I'm a little jealous."},
 {"Troy","My guys shot at you. They didn't know. God, I'm sorry.","He's back. I finally ate something."},
 {"Aisha","You brought him back. I don't have a joke for that. Thank you.","He's home, and he's already complaining. It's the best thing I ever heard."})
add("vk06a",{"Dex has a plan to get the cops off us. You're gonna hate the outfit.","We're gonna wreck the city, and the Vice Kings are gonna get blamed. Come by.",
  "You get to break everything, and somebody else gets in trouble. Come by."},
 {"There's a Vice Kings outfit here in your size. Don't make me wear it.","Cops are still all over us. Go be a Vice King for a day."},
 {"Dex","That worked. The cops are looking at the Vice Kings now. You're welcome.","How was it, wearing their colors? Burn the clothes."},
 {"Julius","You tore up half the city in a Vice King's shirt. Dex is too smart.","You see the news? The Kings tore up the city today. That's what they're sayin'."},
 {"Troy","Everybody's mad at the Vice Kings today. That's a nice change.","You did all that dressed as a Vice King? Nobody shot you? Our guys, I mean."})
add("vk06b",{"The Vice Kings are paying off the cops. In cash. Come by, I've got ideas.","Cops and Vice Kings, same place, same time. It's like my birthday.",
  "I want to blow up that studio again. It was so good the first time. Come by."},
 {"They're still handing that money over like nobody's watching. I'm watching.","Cops get paid, we get arrested. Fix that with me. Come by."},
 {"Julius","Crooked cops and crooked Kings, all in one day. I ain't mad at that.","Now people are gonna ask who those cops work for. About time."},
 {"Dex","Now the cops have to pick a side. That's all I wanted.","You bombed the same studio twice. Somebody's insurance is through the roof."},
 {"Troy","You went after cops. Be careful with that. They remember.","Next time, wait till the cops leave. Please. For me."})
add("vk07",{"The Kings are turnin' on each other. I need you for somethin'. Come see me.","Somethin's goin' on with the Vice Kings, and it's old business. Come by.",
  "I need you to bring somebody back, and nobody's gonna like who it is."},
 {"This ain't one we can sit on. Come see me.","The man ain't got long, playa. Get over here."},
 {"Gat","You saved Benjamin King? On purpose?","I had a bullet with King's name on it. Now what do I do with it?"},
 {"Dex","King owes us his life. That's worth more than his head.","I'd have let him sweat another hour. But okay."},
 {"Troy","King's on our side now? I need to sit down.","So we just rescued Benjamin King. I'm going to need a minute with that."})
add("vk08",{"King wants to go for a ride. You're driving. I can't believe I'm saying this.","King's got a way to hurt the Vice Kings. I hate that it's good. Come by.",
  "King knows where they all hide. Let's go wake them up. Come by."},
 {"King's still here. He's touching my stuff. Come get him.","Get King out of here before I shoot him. I'm not kidding. Come by."},
 {"Julius","Ben ain't gonna say thank you. So I'll say it.","You drove him all over town. I know that wasn't easy. For him, neither."},
 {"Dex","You led them right into the cops. That's the kind of thing I'd do.","The police did our work for us. I could get used to that."},
 {"Troy","You drove King around? Did he tip?","That's a lot of Vice Kings off the street in one day."})
add("vk09",{"Tanya's running the Vice Kings now. From the top floor. Let's go visit.","This is it. Tanya. The penthouse. Come by the church.",
  "You, me and King in an elevator. What could go wrong? Come by."},
 {"Tanya's still up there looking down at us. I can feel it.","My leg hurts every time that woman breathes. Come on."},
 {"Julius","Vice Kings are done. I remember before 'em. Now I get to see after.","King's leavin' town. That's as good as it was ever gonna end."},
 {"Dex","The penthouse is yours? I'm coming over. I'm not asking.","That's the Vice Kings. I crossed the whole page out."},
 {"Troy","You got a penthouse out of it? I got a parking ticket.","The Vice Kings are gone. I keep waiting for the catch."},
 {"Aisha","They owned my name for years. Now there's nobody left to own it.","No more Kingdom Come. I'd sing about it, but, you know. Dead."})
-- ------------------------------------------------------------ the Westside Rollerz: Lin
add("wr01",{"The Rollerz have a truck full of nice cars coming in. I want it. Come find me.","I hear the Rollerz are getting a delivery. I'd hate for it to get there.",
  "Want to steal a truck full of cars? Of course you do. Come see me."},
 {"That truck's still rolling around with my cars on it.","A truck full of cars, and you're busy? With what?"},
 {"Gat","I heard we're giving the cars back. What the fuck kind of robbery is that?","You jacked a whole truck? Dex is gonna be so jealous."},
 {"Dex","A truckload of cars, and you got it home in one piece. Respect.","Whatever Samson's doing to those cars, I want no part of it."},
 {"Julius","Lin don't miss much. And you got the truck home. Good.","Heard about the truck. That's how you start with the Rollerz. Quiet."})
add("wr02",{"Those cars are ready. They've got a surprise in them. Come see me.","There's a race. You don't have to win. You just have to make them drive hard.",
  "Samson put something in those cars. I can't wait. Come see me."},
 {"I've got a race full of assholes, and nobody to beat them. Come on.","I've got cars out there ready to pop, and you're doing what?"},
 {"Troy","I talked trash to a guy until his car blew up. What is my life?","That was the loudest race I ever saw. My ears are still ringing."},
 {"Gat","They blew up themselves? That's the best thing I ever heard.","Exploding race cars. And I was here. Why was I here?"},
 {"Julius","I heard about that race. Lin's got a mean streak. I like it.","The Rollerz blew up in their own cars. Damn."})
add("wr03",{"I need you to scare a guy for me. Scare. Don't kill him. Come see me.","There's a chop shop I want wrecked and a mechanic I want breathing.",
  "You get to be the bad guy. I get to be the hero. Come see me."},
 {"My mechanic's still not scared of anything. Come fix that.","Things are going too slow with the Rollerz. Come speed them up."},
 {"Dex","Lin's in deep with them now. That's good work. It's dangerous work, too.","You missed the guy on purpose? That's harder than it sounds."},
 {"Gat","You had him right there, and you didn't shoot? Is that allowed?","A whole chop shop, and there's one guy you can't shoot. I'd have fucked that up."},
 {"Troy","Lin's with those people every day now. That scares me.","You two put on a show, huh? I hope he bought it."})
add("wr04",{"Sharp and his nephew are meeting. I want to know what about. Come see me.","The Rollerz are running low on parts. They've got a plan. I want to hear it.",
  "Want to listen in on some rich assholes? Come see me."},
 {"They're still planning something, and I still don't know what.","I can't get close enough to hear them. You can. Come on."},
 {"Dex","You kept those trucks rolling. The Rollerz are going to run dry.","No parts, no cars. No cars, no Rollerz. I like that math."},
 {"Gat","So you protected trucks. From people who steal trucks. Did I get that right?","You were on the side of the trucks? I don't know you anymore."},
 {"Julius","They're comin' after us by name now. Means we're doin' it right.","The Rollerz got money. What they ain't got is parts. Good."})
add("wr05",{"No parts, so now they're stealing whole cars. In the suburbs. Come see me.","The Rollerz are boosting cars to strip them. I can't watch. Come stop it.",
  "They're cutting up good cars for parts. That's not a crime, that's a sin. Come see me."},
 {"They stripped another one. I want to throw up. Come on.","Every hour you wait, they cut up something pretty."},
 {"Julius","Lin says we're the Rollerz' biggest problem now. Good. Stay that way.","You ran 'em off again? They're gonna start takin' it personal."},
 {"Dex","The Rollerz know who we are now. That cuts both ways.","They had a schedule, and you broke it. I almost feel bad. Almost."},
 {"Gat","You went to the suburbs? Did anybody offer you lemonade?","You saved a bunch of cars. From car thieves. You feeling okay?"})
-- ------------------------------------------------------------ strongholds: Julius
add("saintsrow_stronghold",{"Troy says Carnales are hidin' in a liquor store in Athos Bay. Go see.","There's Carnales in an old storefront, right here on the Row. Put 'em out."},
 {"The Carnales are still sittin' in that store in Athos Bay like they pay rent.","Athos Bay ain't ours till that storefront is."},
 {"Troy","I told you about that liquor store. That counts as helping, right?","Athos Bay's ours? Good. That place gave me a bad feeling."},
 {"Julius","Athos Bay's ours. I can walk down there now.","No more Carnales on the Row. Say that out loud. Sounds good."})
add("barrio_stronghold",{"Carnales got a lab hid in the power plant at Cecil Park. Go shut it off.","There's another lab. Cecil Park, in the power plant. Break all of it."},
 {"That lab in Cecil Park's still runnin'.","That power plant in Cecil Park's still cookin', and it ain't electricity."},
 {"Dex","A lab in a power plant. That's actually smart. Was smart.","Cecil Park's clean. That's one more thing the Carnales can't pay for."},
 {"Julius","No more lab in Cecil Park. Folks can have their lights back.","Cecil Park. All of it broke? Good. That's what I like to hear."})
add("docks_sh_peninsula",{"The Carnales got a big shipment in at the Stoughton shipyard. Go get it wet.","Go down to Stoughton. What the Carnales got on that dock goes in the water."},
 {"That shipment's still sittin' at the Stoughton shipyard, dry as a bone.","Stoughton shipyard. Water's right there. What you waitin' on?"},
 {"Gat","You pushed it all in the water with a bulldozer? Why don't I have a bulldozer?","Millions of dollars in the water, and you didn't even bring back a wet dollar?"},
 {"Dex","That was a lot of money. I know it had to go. I just need a minute.","The Carnales paid for all of that up front. Think about that. I am."},
 {"Julius","All that poison in the water. Better there than on the Row.","I'd have paid to see that bulldozer. Good work."})
add("docks_stronghold_ware",{"Angelo hired some killers. Troy says they're meetin' in a warehouse in Charlestown.","Get to that warehouse in Charlestown before Angelo does. You know what to do."},
 {"Angelo's hired guns are still over in Charlestown. They might come to you.","That warehouse in Charlestown. Soon, playa."},
 {"Troy","So the tip was good? Good. I was nervous about that one.","You got all of them before Angelo even showed up? Wow. Okay."},
 {"Dex","Angelo paid for killers and got nothing. Somebody owes him a refund.","Angelo's out of friends, and now he's out of people he can rent."},
 {"Julius","Angelo's all by himself now.","Those were professionals, and you walked in there anyway. Aight, then."})
add("factory_sh_oil",{"Go put our name on that refinery in Black Bottom. All over it.","That refinery in Black Bottom's lookin' plain. Bring paint."},
 {"That refinery in Black Bottom still ain't got our name on it.","Black Bottom. The refinery. I can wait on paint to dry, but you gotta start."},
 {"Dex","The refinery, in our colors. The Carnales have to look at that every day.","That's the best advertising we ever had, and all it cost was paint."},
 {"Gat","You painted a refinery. I'd have blown it up, but paint's cute, too.","A whole refinery full of gas, and you brought a spray can?"},
 {"Julius","Biggest sign we ever had.","They used to be proud of that place. Now it got our name on it."})
add("factory_sh_steel",{"The Carnales are makin' guns in the old steel mill on Fox Drive. Shut 'em down.","There's a weapons plant on Fox Drive. I don't want it there tomorrow."},
 {"They're still makin' guns on Fox Drive. Guess who for.","That mill on Fox Drive's still up. I can't sleep with that thing standin'."},
 {"Gat","You blew up a gun factory? I'm proud of you, and I'm so sad.","All those guns. All those poor little guns."},
 {"Dex","No more guns from Fox Drive. That saved lives. Ours, mostly.","They put money into that mill. I hope they kept the receipts."},
 {"Julius","Fox Drive's done. That's a lot of bullets nobody's gonna catch.","Heard the mill went up. Good. All of it?"})
add("downtown_sh_parking",{"The Kings fixed a hockey game, and I had money on it. Their bookies are at Filmore.","The Kings' bookies are meetin' in the Filmore parkin' garage. Start with the cars."},
 {"I still ain't over that hockey game. Go see them bookies at Filmore.","Those bookies are still parkin' their nice cars at Filmore."},
 {"Gat","Julius bets on hockey? Julius?","You wrecked every car in the place? That's a good night out."},
 {"Dex","You left the bookies walking. That's cold. I like it.","The game was rigged, so you rigged the parking garage. Fair's fair."},
 {"Julius","No one fucks with my hockey.","I feel better about that game now. A little."})
add("projects_police",{"They got one of ours in the basement of that old police station. Go get him.","I hate to send you back to that police station. One of ours is down there."},
 {"Our boy's still in the basement of that old police station. Don't make him wait.","I said we don't leave nobody. He's still under that police station."},
 {"Troy","You went back in there? After last time? You're braver than me.","He's out? He's alive? Okay. Good. I needed that today."},
 {"Dex","You brought him back. People heard about that. It matters.","Nobody else would've gone back into that building. I wouldn't."},
 {"Julius","He's home. He won't talk about it, and I ain't gonna ask.","You brought him home. I don't forget things like that."})
add("projects_sh_loft",{"The Vice Kings are meetin' in a loft in Sunnyvale. They wanna sell drugs now. No.","There's a loft in Sunnyvale full of Vice Kings with big ideas. Go end the meetin'."},
 {"They're still talkin' in that Sunnyvale loft. Talk turns into business.","Sunnyvale's got enough problems without them dealin' in it. Go on."},
 {"Gat","You found a sniper rifle in there? Finders keepers.","Did they at least finish the meeting? No? Good."},
 {"Dex","Vice Kings selling drugs would've been a whole new headache. Thanks.","They never even got to their second meeting. That's good timing."},
 {"Julius","Ain't no Vice Kings sellin' nothin' in Sunnyvale. Good.","That's Sunnyvale took care of. That one meant somethin' to me."})
add("redlight_sh_rooftop",{"The Vice Kings are throwin' a party on a roof in Prawn Court. We ain't invited. Go.","There's a party on a rooftop in Prawn Court. Turn the music off for me."},
 {"They're still partyin' on that roof in Prawn Court.","That roof in Prawn Court's still theirs. I can't have that."},
 {"Gat","A roof party with a rocket launcher? And you went alone?","So you went to a party without me. I'm fine. I'm not mad. I'm fine."},
 {"Troy","Rockets. On a roof. In the middle of the city. Sure. Why not.","I heard about the roof. Did everybody on the street get out okay?"},
 {"Aisha","I used to sing at parties like that. Mine ended better. Not always.","You broke up a Vice Kings party? They always had terrible music, anyway."})
add("vksuburb_sh_grocery",{"Vice Kings in and out of a grocery store in Huntersfield all night. Go look.","Nobody needs that much milk. Check out that grocery store in Huntersfield."},
 {"You been to that grocery store in Huntersfield yet?","The Kings are still shoppin' in Huntersfield in the middle of the night."},
 {"Gat","Guns in the grocery store? What aisle?","I'm gonna start doing my own shopping."},
 {"Dex","They kept their guns in a grocery store. That's almost clever.","Nobody looks twice at a grocery store. I'm writing that one down."},
 {"Julius","Guns behind the groceries. I knew it wasn't no milk.","Huntersfield can buy its bread in peace now."})
add("wrsuburb_stronghold_price",{"Price loves that car of his. It's at his uncle's mansion. Go get it.","Price's car is up at his uncle's mansion. I just want him not to have it."},
 {"That boy Price still got his car, up at that mansion.","I keep thinkin' about Price drivin' around. Go up to the mansion and get that car."},
 {"Gat","You took his car? That's the meanest thing you ever did. I'm proud.","Tell me you scratched it. Tell me you scratched it on purpose."},
 {"Dex","That won't make it even. Felt good, though, right?","Right out of the driveway? He's got to be losing his mind."},
 {"Julius","Let him walk.","Good. Now he knows what it's like, losin' somethin'."})
add("wrsuburb_stronghold_apart",{"Sharp bought himself a jury before he died. They're at Tidal Spring. Dismiss 'em.","Some Rollerz are about to walk free. Their jury's at Tidal Spring. Go see 'em."},
 {"That jury at Tidal Spring's still eatin' good on Sharp's money.","Court don't wait. Tidal Spring apartments. Go on."},
 {"Troy","The whole jury? All of them? I don't want to know. I mean it.","I'm going to pretend I never heard about Tidal Spring."},
 {"Dex","That trial's not happening now. That's one way to practice law.","Sharp paid for that whole jury. Money doesn't buy what it used to."},
 {"Gat","So that's how you get out of jury duty.","I'd make a great juror. Guilty. Guilty. Guilty. Lunch."})
add("racetrack_stronghold_store",{"Lin found out where the Rollerz keep their best cars. Pleasant View. Go see 'em.","The Rollerz keep their best cars in storage in Pleasant View. Go smash 'em."},
 {"Those cars are still sittin' in Pleasant View, all shiny.","Pleasant View. Rollerz' cars. All you gotta do is break 'em."},
 {"Lin","You wrecked all of them? Every one? I need a second. They were gorgeous.","I told you where they were, and you did it. I'm proud, and I'm in mourning."},
 {"Gat","A whole garage full of cars that can't fight back. I'm so jealous.","You smashed race cars, and it wasn't even my birthday?"},
 {"Julius","That's a lot of money in broken glass. Good work.","The Rollerz are gonna be takin' the bus."})
add("truckyard_stronghold",{"The Rollerz are hangin' around the truck yard in Copperton. Go find out why.","Somethin's goin' on at the Copperton truck yard. Take a look. Be careful."},
 {"You look at that truck yard in Copperton yet?","Still Rollerz at Copperton. Still don't know why."},
 {"Julius","I sent you in there blind. That's on me. Glad you're breathin'.","It was a trap, and you still took the yard. I'm gonna remember that."},
 {"Troy","It was a trap? And you just shot your way out? Okay.","Next time Julius says take a look, take five guys with you."},
 {"Dex","They were waiting for you. I'd think about that for a while.","A trap only works if you're scared of it, I guess."})
-- ------------------------------------------------------------ after the last one
W.after.wr09={
 {"Julius","It's over with the Rollerz. She'd have had somethin' smart to say.","Price is gone. I thought I'd feel different."},
 {"Gat","Price is dead. It doesn't help as much as I wanted.","That was for her. All of it. I hope he knew that."},
 {"Dex","That's the Rollerz. I had this day all planned out. She was in the plan.","Price is done. Take a night off. I'm going to."},
 {"Troy","You got Price. She'd have asked what kind of truck it was.","It's finished. I don't know what to do with my hands."}}
-- ------------------------------------------------------------ the rest
-- short: there is something, but the player's name is not big enough yet. quiet: nothing right now. through: their gang
-- is finished.
W.short={
 Julius={"I got somethin' for you, but folks gotta know your name first. Go make some noise.","You ain't ready for the next one. Get your name up, then come see me."},
 Dex={"I've got something, but nobody out there knows you yet. Fix that first.","Get your name out there a little more. Then I can use you for this."},
 Gat={"I've got a good one, but nobody's scared of you yet. Go scare somebody.","Go do something loud first. I need people to know who you are."},
 Lin={"I've got something, but nobody knows who you are yet. Go do something stupid.","Get your name around first. I can't use a nobody."}}
W.quiet={
 Julius={"Ain't nothin' from me right now. Rest your feet.","Nothin' yet. When there is, you'll be the first to know."},
 Dex={"I'm still putting it together. I'll call you.","Nothing yet. I don't move till I know it works."},
 Gat={"Nothing yet! It's killing me!","I'm waiting, too. I hate waiting. I'm so bad at it."},
 Lin={"Nothing right now. I'm still listening.","Give me some time. You can't rush these assholes."}}
W.through={
 Julius={"We did it, playa. All three of 'em. Go live a little.","Ain't no next. Just the city, and us in it."},
 Dex={"The Carnales are finished. I've got nothing on my list. It's strange.","That was the last of the Carnales. Ask me about something else."},
 Gat={"There's no Vice Kings left. I looked. I looked really hard.","We ran out of Vice Kings. Worst part of the job."}}
W.point={
 Julius={
  Dex={"Dex got somethin' on the Carnales. Go see him.","Dex is waitin' on you. It's about the Carnales."},
  Gat={"Johnny's itchin' to go after the Kings. Go see him.","Johnny got plans for the Vice Kings. Hurry, before he starts without you."},
  Lin={"Lin got somethin' on the Rollerz. Go hear her out.","Go see Lin about the Rollerz. And listen to her, she's right."}},
 Troy={
  Dex={"Dex was asking for you. Something about the Carnales.","Go see Dex. He's got something, and he won't tell me what."},
  Gat={"Johnny's asking for you. He sounded happy. That worries me.","Go talk to Johnny. The Vice Kings are all he talks about."},
  Lin={"Lin's got something on the Rollerz. She won't tell me what.","Talk to Lin. She's waiting on you, and she hates waiting."},
  Julius={"Talk to Julius. He's got a place he wants you to look at.","Julius has something for you. Go see him."}}}
-- Asked what it is, exactly. Only what they know before it happens.
W.more={
 tss02="It's right by our own water. Whoever's still standin' down there when we show up, we put 'em out.",
 lc01="They cook it in labs. Take out the labs, and nobody gets paid. That's the whole idea.",
 lc02="We need one of the trucks that goes in and out of there. In one piece. Troy can start anything.",
 lc03="It's about what you can fit inside a truck that nobody looks inside. I'll show you.",
 lc04="They open the gate for their own truck. We're in the back of it. You see why I like it?",
 lc05="He thinks he's meeting a friend. You'll be up high with a rifle. One clean shot is all I want.",
 lc06="The Colombians grow it, the Carnales sell it. I want Manuel to think about who else could.",
 lc07="Nothing's happened. That's the problem. Victor isn't a guy who lets things go.",
 lc08="Without the Colombians, the Carnales have nothing to sell. So we're going to be polite.",
 lc09="Angelo's the one holding them together. Without him they fold. So we go knock.",
 lc10="He's broke, he's alone, and he's scared. That's when people run. I don't want him to get far.",
 vk01="They grab girls off the street and put them to work. We get the girls, and we hit the guys.",
 vk02="She sings. They own the songs, the name, everything. She wants out. Asking nicely didn't work.",
 vk03a="We walk in, the party's over, Tanya's out of a job. That's the plan. I wrote it down and everything.",
 vk04a="There's two of us and one of her. I counted it twice. What's she going to do, yell at us?",
 vk05="They got him, and Tanya knows where. So you're gonna be the one drivin' her.",
 vk06a="You dress up like them, you wreck stuff, everybody calls the cops on them. It's beautiful.",
 vk06b="A cop shows up, a Vice King hands him a bag. I want to walk in on that with something loud.",
 vk07="The man at the top's about to get stabbed in the back by his own. I knew him once. Go get him.",
 vk08="He built all of it, so he knows where all of it is. You drive, he points, stuff blows up.",
 vk09="She goes out the window or down the stairs. I don't care which. I limp because of her.",
 wr01="It's a big rig with a lot of cars on the back. You can hurt the driver. Don't hurt the cars.",
 wr02="Push the engine hard enough and it goes boom. So talk some shit, and make them push.",
 wr03="I need that guy to trust me. You go in and be an asshole, and I show up and save him.",
 wr04="Sharp's got the money. His nephew just spends it. When those two sit down, something's up.",
 wr05="They grab it off the driveway, and an hour later it's in pieces. Get there before the pieces.",
 saintsrow_stronghold="They moved in while nobody was lookin'. Go in, put 'em all out, and the block's ours.",
 barrio_stronghold="It ain't as big as the plant, but somebody's watchin' it. Break the gear. Don't breathe too deep.",
 docks_sh_peninsula="It's sittin' right by the edge. You don't gotta carry nothin'. Just push.",
 docks_stronghold_ware="If they sit down with Angelo, they'll be comin' here next. So they don't sit down.",
 factory_sh_oil="The Carnales think that's theirs 'cause nobody ever told 'em different. Write it big.",
 factory_sh_steel="Every gun they point at us comes out that mill. No mill, and they're pointin' fingers.",
 downtown_sh_parking="You wreck the cars, the bookies come runnin'. Then you have your talk.",
 projects_police="He's one of the young ones. Get in, get him up them stairs, and get out.",
 projects_sh_loft="Drugs already ate half this city. I ain't lettin' a second crew set the table.",
 redlight_sh_rooftop="Take the stairs up. Everybody up there's armed, and half of 'em's drunk. Use that.",
 vksuburb_sh_grocery="I don't know what's in the back. Groceries don't need men at the door, though.",
 wrsuburb_stronghold_price="It's parked up at that mansion with Rollerz all around it. Get in, start it, don't stop.",
 wrsuburb_stronghold_apart="Twelve of 'em, all paid for. They vote, and killers walk. Don't let it get to a vote.",
 racetrack_stronghold_store="They only bring 'em out to show off. Break 'em while they're all in one place.",
 truckyard_stronghold="That's all I got. Somebody saw 'em, and nobody saw what for. Keep your back to somethin'."}
-- The player says yes to it. The way there is on the map by then.
-- church: it starts there. here: the same, and the two are standing in it. pick: they ride along from the start.
-- meet: it starts somewhere else and somebody is there. solo: the player does it alone.
W.go={
 Dex={church={"Good. I'll have everything laid out.","See you soon. Take your time, just not all of it."},
  here={"Good. Let me show you what I've got.","Alright. Walk with me."},
  pick={"I'm ready when you are. Watch your mirrors.","Good. I'll tell you the rest in the car."},
  meet={"Good. You know the way?","Check your map. Don't be the last one there."}},
 Gat={church={"Finally. I've been ready since breakfast.","Yes! Hurry up. I'm already loaded."},
  here={"Yes! Let's go before somebody makes a plan.","That's it? No questions? I love you."},
  meet={"Hell yeah! Drive like you stole it. Did you steal it?","I'm gonna beat you there. I already left."},
  solo={"Go on. Break something nice for me.","Go. Have fun. Tell me everything."}},
 Julius={church={"Good. I'll be lookin' for you, playa.","I'll be here. Don't stop nowhere."},
  here={"Aight. Let's get to it.","I knew you'd say that. Come on."},
  pick={"We'll be out front. Don't make us wait.","Good. Pull right up. We're ready to move."},
  solo={"That's what I wanna hear. You know where to go.","Do it right, and come back breathin'."}},
 Lin={meet={"Good. You got GPS, so don't tell me you got lost.","Then what are you still talking to me for?"}},
 vk08={"Good. Get him out of my sight.","Thank God. He's all yours."}}
-- Where the game starts them (mission_start.cts) and who gets in with the player (party_add in their scripts).
-- A mission that is not here starts at the church, a stronghold is done alone.
W.start={tss02="pick",lc02="meet",lc04="meet",lc05="meet",lc06="pick",lc09="pick",vk03a="solo",vk06a="meet",vk06b="meet",
 wr01="meet",wr02="meet",wr03="meet",wr04="meet",wr05="meet"}
-- What the player says to it, levels one to four, two for each.
W.yes={
 church={{"I'll be there.","On my way."},{"I'll see you soon.","I'm headed to the church."},{"I'll be at the church.","See you at the church."},
  {"I'll be at the church. Give me a minute.","See you at the church. Don't start without me."}},
 here={{"I'm ready.","Let's go."},{"I'm ready. Let's go.","Alright, I'm in."},{"I'm right here. Let's do it.","I'm in. Say when."},
  {"You know I'm in. Let's go.","I'm with you. Let's get it done."}},
 pick={{"I'll drive.","Be ready."},{"I'll drive. Be ready.","I'll pick you up."},{"I'll pull up out front. Be ready.","I'll pick you up. We'll take my car."},
  {"I'll pull up out front. Try to look casual.","You're riding with me. I'll be out front."}},
 meet={{"Meet you there.","I'll find it."},{"I'll meet you there.","Alright. See you there."},{"I'll meet you there. Give me a minute.","See you there. Don't start early."},
  {"I'll see you there. Leave some for me.","I'm already moving. See you there."}},
 solo={{"I'm on it.","I got it."},{"I'll handle it.","Consider it done."},{"I'll take care of it.","I'll go handle it now."},
  {"I'll take care of it. You'll hear about it.","I've got this one. I'll call you after."}},
 vk08={{"I'll get him.","I'll drive him."},{"I'll come get him.","Alright. I'll drive him."},{"I'll come get him. Don't shoot him.","I'll drive him. You two play nice."},
  {"I'll come get him. Try not to kill him first.","I'm coming. Keep him breathing till I'm there."}}}
-- They sent for the player, and here the player is.
W.here={
 Julius={"There you are. Come here a second. We got work.","You made it. Good. Listen up."},
 Dex={"Good, you came. Let me run this by you.","You got my text. Good. I want to move on this."},
 Gat={"There you are! Okay. So I've got an idea.","You came! I've been telling the wall about this."},
 Lin={"Took you long enough. I've got something for you.","You showed up. Good. I'm only saying this once."}}
return W
