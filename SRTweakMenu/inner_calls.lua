-- What each contact says when they turn up after a call, or cannot. Two lines a level here, two more in inner_calls_more.lua.
-- coming: what they write before they set out. Only somebody who trusts the player comes (level 3, 4).
-- Nobody gives a story reason: a missed call is only ever a bad moment.
local W={
 Lin={
  coming={[3]={"Stay there. I'm taking the fast way.","On my way. Don't start without me."},
   [4]={"I was already in the car. Don't ask why. Be there soon.","Be there in a minute. If anybody's bothering you, get the plate."}}},
 Julius={
  coming={[3]={"Sit tight. I'll be there soon.","Give me a few minutes. I'm walkin' to the car."},
   [4]={"Already got my keys. Be there soon.","Stay put. I'm comin', and I ain't stoppin' for nothin'."}},
  joined={{"Aight, I'm here. What you got?","You called. I came. Don't make it a habit."},
   {"Been a minute since I was out here. Which way?","I put my good shoes on for this. Talk to me."},
   {"I was just sittin' there gettin' old. Let's go.","You call, I walk. That's how this works now."},
   {"I'd have come if you just coughed. What's the word?","Ain't been on a corner with somebody I trust in years. Lead on."}},
  missed={{"Not now, playa.","I got people in here. Later."},
   {"I'm in the middle of somethin'. Try me later.","Can't do it right now. Keep your head down."},
   {"Any other time. Not this minute.","I got my hands full over here. You'll manage."},
   {"You know I'd come. I can't right now.","Not this minute. Call me back, I mean it."}}},
 Gat={
  coming={[3]={"Be there soon. Don't kill everybody.","On my way. Stall 'em."},
   [4]={"I'm running to the car. I'm actually running.","Be there soon. Save me the big one."}},
  joined={{"Who are we shooting?","I'm here. This better be good."},
   {"I ran two lights getting here. Tell me it's worth it.","I brought extra. Extra everything."},
   {"You waited till I got here? Shit, I appreciate that.","Point me at somebody. Anybody."},
   {"I was in the shower. I left the water on. Let's fucking go.","You call, I load. We should put that on a shirt."}},
  missed={{"Busy. Shoot 'em yourself.","Can't. Got my own shit going."},
   {"Bad time, man. I'm reloading.","I'd love to. I can't. This sucks."},
   {"Save me one. I can't get there.","Goddamn it, not now. You always call when I'm stuck."},
   {"I want to come so bad. I can't. Kill one for me.","If you die before I call you back I'm gonna be pissed."}}},
 Dex={
  coming={[3]={"I'm moving. Give me a few minutes.","Be there soon. Keep your back to a wall."},
   [4]={"Already on the road. I had a feeling.","On my way, dawg. I know a shortcut nobody likes."}},
  joined={{"I'm here. What's the plan? There's a plan, right?","Okay. Who's paying for this?"},
   {"How many of 'em, and which way are we getting out?","Fill me in while we walk."},
   {"You didn't even say what it was. I came anyway. I'm slipping.","I brought a map and a gun. Pick one."},
   {"I dropped a guy mid-sentence for this. Good call. He was boring.","Whatever it is, I already figured we'd win. Let's go."}},
  missed={{"I'm working. Try later.","Can't. Got something moving."},
   {"Not now, man. I'm on the other line with money.","Bad timing. I've got a truck and no driver."},
   {"I can't get loose. Do the smart thing till I call you.","Give me an hour. Don't start anything big."},
   {"You know I'd drop it if I could. I can't.","Not this time. Next one's on me."}}},
 Troy={
  coming={[3]={"Okay. I'm coming. Try not to get shot before I park.","Be there soon. Stay off the street."},
   [4]={"I'm on my way, kid. Hang in there.","Be there soon. I'm not even finishing my cigarette."}},
  joined={{"Alright, I'm here. Try not to make me regret it.","You called, so I'm guessing it's bad."},
   {"Take the side street. I'll watch our backs.","Okay. Anybody get a good look at you yet?"},
   {"I was gonna say no. I had my keys in my hand already.","I'm here. Let's do this and all go home."},
   {"You sounded okay on the phone. I came anyway.","Somebody has to watch your back. It's me. God help us."}},
  missed={{"Can't right now, man. Sorry.","Not a good time. Be careful."},
   {"I'm tied up. Stay off the main streets.","I can't get away. Don't do anything stupid."},
   {"I want to. I can't. Keep your head down for me.","Bad time. Call me after so I know you're okay."},
   {"I'd be there if I could. You know that, right?","I can't, kid. I'm sorry. Call me when it's over."}}},
 Aisha={
  coming={[3]={"Give me a few minutes. I need the other shoes.","I'm coming. Nobody saw me leave."},
   [4]={"I'm on my way, baby. Hold on.","Be there soon. I'm bringing the big purse. You know what's in it."}},
  joined={{"I'm here. If I get blood on this, you're paying.","You're lucky I was dressed."},
   {"I told Johnny I was getting milk. Where are we going?","This is the most fun I've had all week, and it hasn't started."},
   {"I was singing to a wall. You saved me. What are we doing?","Hand me something with a trigger and don't tell anybody."},
   {"You called, I grabbed my shoes. One of each. Don't look.","I'd cancel a show for you. If I still had shows."}},
  missed={{"I can't. Look at my hair.","Not now, honey."},
   {"I'm in the tub. No. I'm not getting out.","I'm in the booth, baby. Give me one more take."},
   {"I want to come and I can't. I hate that.","Not tonight. Be careful. That's an order."},
   {"You know I'd come running. In heels. I just can't right now.","I can't, and I'm mad about it. Call me after."}}}
}
for name,keys in pairs(require("inner_calls_more").calls) do for key,levels in pairs(keys) do for l,list in pairs(levels) do
 for _,text in ipairs(list) do table.insert(W[name][key][l],text) end
end end end
return W
