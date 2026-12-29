-- One-time events: confirmed mission endings, losing Lin, and level four.
-- Nothing here infers knowledge. The adapter must say who was informed.
local M={points=10}
-- mission = {contact, {tier1 pair}, {tier2 pair}, {tier3 pair}, {tier4 pair}}
M.done={
 tss02={"Julius",{"You did what I asked. You'd be surprised how many can't.","Good work, playa. Don't get comfortable."},
  {"Damn, son. You about ran out of people to shoot.","You put in work on them docks. Folks on the Row are already talkin'."},
  {"I quit worryin' about you halfway through. After that I just watched.","You make that shit look easy. It ain't. I was there."},
  {"Anybody asks who took back the Row, I'm givin' 'em your name. Then mine.","There's folks I've known for years I wouldn't have took to them docks."}},
 lc02={"Dex",{"Truck's here and it runs. You're hired.","It's still got doors and everything. Good work."},
  {"Barely a scratch. I had a whole speech ready about the scratches.","Nice. Now I just gotta explain the plan to people who hate plans."},
  {"You brought it back clean. I told Julius sending you was my idea.","Truck's good. You're good. My blood pressure's almost good."},
  {"I didn't pace once. Okay, twice. But I knew you'd bring it in.","Only you could jack a truck and make it look like a delivery."}},
 vk01={"Gat",{"Everybody's home. You did all right.","Huh. Julius was right about you. Don't tell him."},
  {"You followed a guy that long and didn't shoot him? I could never.","Nice work. I'd have rammed the asshole at the first light."},
  {"You did good by my people. That's the only nice thing you're getting today.","Everybody's home and you barely got shot at. We'll work on that second part."},
  {"That could've gone real fuckin' bad. It didn't, 'cause it was you. I'm buying lunch.","You ever need somebody killed, you don't even gotta tell me why."}},
 vk02={"Aisha",{"It worked. I'm dead. Thank you.","I'm fine. My ears are ringing. Keep this number to yourself."},
  {"We sat on a bomb together. I think that makes us friends.","You drive like a maniac. I'm alive, so I'm not complaining. Much."},
  {"I'm officially dead and I've never felt better. You did that.","Everybody else talked about helping me. You just drove."},
  {"I was so scared in that car. You didn't even blink. I needed that.","They owned everything I ever sang. They don't own me. I won't forget who drove."}},
 wr02={"Troy",{"We won. I think I left my stomach back there.","Nice driving. I'm walking home."},
  {"You drive like there's nobody else on earth. It worked, so I'm not gonna bitch.","I shot at a guy doing ninety. I'm having a cigarette. I'm having all of 'em."},
  {"You see their faces when those cars went up? Shit, man. That was too easy.","You scared the shit outta me, but you should've seen those rich kids. Good day."},
  {"If I gotta die in a car, it's gonna be yours. I've made my peace with it.","That was fun. That stays in the car. I got a whole thing going."}},
 wr04={"Lin",{"It worked. Don't call me tonight.","They came up short. Nobody's looking at me. Good."},
  {"Sharp keeps asking how it happened. I just stood there. It was beautiful.","They keep counting. It's not getting any bigger."},
  {"I had to stand there and look upset. I deserve a fucking award.","Sharp asked who hit them. I said the 3rd Street Saints. With a straight face."},
  {"I can't talk. I just wanted somebody to know how hard I'm not laughing.","Stuck here smiling at these pricks. I'd kill for a smoke and your shitty car."}},
 lc07={"Julius",{"Church is standin'. So are you. That'll do.","You didn't run. I noticed."},
  {"They kicked in my door and found you behind it. Dumb muthafuckas.","I'm diggin' bullets out of the pews. Some of 'em are yours."},
  {"Big son of a bitch took half my ammo and a good door. We're still here.","You held this church with me. Ain't a lot of people can say that."},
  {"I was ready to die on that floor. Then I saw you reloadin' and changed my mind.","This church is all the house I got. You stood in the door. I ain't forgettin' that."}},
 vk05={"Gat",{"My knee's fucked. The rest of me says thanks.","Took you long enough. I was running out of shit to call those guys."},
  {"I had 'em right where I wanted 'em. Okay, I was tied to a chair.","Getting shot in the knee sucks. Don't try it. And thanks."},
  {"I told those assholes you'd show up. They laughed. Look who's laughing now.","Doc says stay off the leg. So come pick me up."},
  {"I knew you were coming. I just figured you stopped for food.","You came in there for me. I'm saying thanks once. Thanks. Okay, we're done."}}
}
-- Row: key, what the player opens with, a pair of answers for levels one to four, then two choices, each with
-- what the player says and two replies.
M.lin={
 Julius={"lin","About Lin.",
  {"She was a soldier. That's all I got to say about it.","I was waitin' on you to bring that up."},
  {"She never bitched about goin' in. She bitched about everything else.","I hear a loud engine and I look up. Every damn time."},
  {"I put her in there. You didn't. Get that straight in your head.","Lit a candle for her. She'd have lit a cigarette off it."},
  {"I tell everybody it had to be done. Ask me again at three in the mornin'.","I've been to enough funerals to know what to say. I ain't got shit for this one."},
  {"It wasn't your fault.","It was my call. Don't take that off me.","I gave the order, playa. That's what it costs."},
  {"She was the best driver I knew.","She'd have told you that herself. Twice.","Damn right she was. And she never let nobody forget it."}},
 Gat={"lin","About Lin.",
  {"Don't.","Not now, man."},
  {"Still got her number in my phone. I ain't deleting it. Don't say shit.","I'm making a list of guys. It's a long fuckin' list."},
  {"Last thing I did was hang up on her. That was our joke. Real fuckin' funny.","I still got her wrench. She'd kick my ass for touching it."},
  {"I miss her, man. Okay? That's all you're getting.","I keep wanting to call and piss her off. Who the fuck do I piss off now?"},
  {"She knew you cared.","Yeah. She called me an asshole every day. She didn't do that for everybody.","She fuckin' better."},
  {"Tell me something about her.","Said I drive like I'm mad at the road. Then she'd get in anyway.","She let me win a race once. Never let me forget it."}},
 Dex={"lin","About Lin.",
  {"I heard. Fuck.","She deserved better than that. We all know it."},
  {"I keep going over it. Where I'd have put somebody. It's too late, man.","I had her down for next week. I haven't crossed it out."},
  {"Everybody gets a way out. That's my one rule. She didn't get one.","I plan for every damn thing. I never sat down and planned for that."},
  {"I'm scared, man. I been scared the whole time. I just talk over it.","Call me before you go anywhere. I mean it. I can't do this twice."},
  {"You couldn't have planned for it.","Seeing it coming's the only thing I'm good for.","Maybe. Ask me again in a year."},
  {"I'll call before I go in anywhere.","Good. And if you forget, I'm coming down there. Slowly. With backup.","Good. That's about all I got the stomach for right now."}},
 Troy={"lin","About Lin.",
  {"Yeah. I heard early.","I don't got anything, man. Not tonight."},
  {"I said I didn't like her going under. I said it once. I should've yelled it.","She still had my lighter."},
  {"Somebody should've been close. I know people who could've been close.","She gave me shit every time I opened my mouth. I'd take it all again right now."},
  {"There's calls I could've made. I'm not gonna say more than that.","I lit one for her. Dumb, right? I just let it burn."},
  {"You all right?","No. You?","I'm gonna do what I always do. Smoke and not talk about it."},
  {"What do you remember?","She drove like hell and I never once put a hand on the dash.","She walked all the way around my car one time. Then she just laughed."}},
 Aisha={"lin","About Lin.",
  {"Johnny told me. I'm sorry.","I don't know what to say. I always know what to say."},
  {"Johnny says he's fine. He's cleaned the same gun four times.","I barely knew her. She scared me a little. I liked that."},
  {"I got to fake it. She didn't. I can't stop thinking about that.","Johnny's out on the steps again. I put a coat on him. He didn't notice."},
  {"I got to be dead for a record contract. She's just gone. I'm so damn mad.","Johnny won't say it, so I will. He needs you around right now. So do I."},
  {"How's Johnny?","Quiet. I'd give anything for one stupid joke.","Bad. He won't talk about her, and he gets pissed if I do."},
  {"Sing something for her.","I did. Last night. With the window shut.","I will. Something fast. She'd have hated a slow one."}}
}
-- Level four is agreed to, never bought. "Not yet" costs nothing.
M.finale={
 Julius={"You ever think about slowing down?","When I'm dead. Till then I need somebody on that front door I ain't gotta watch. That's you.",
  "I'll watch the door.","Good. First time in years I can turn my back on a door.","Ask me later.","I'll ask again. I ain't askin' nobody else."},
 Lin={"You ever let anybody drive your car?","Fuck no. But I had a key made, and it's yours. Say something sweet and I take it back.",
  "Hand it over.","Scratch it and they'll never find you. Move my seat and it's worse.","Not yet.","Fine. It's on the hook. I'm not gonna fucking beg."},
 Gat={"Who do you call when it goes bad?","Nobody. I just shoot till it gets quiet. But I'm putting you down for it. You in?",
  "Any time, any night.","Good. Now hang up before one of us cries and I gotta kill you.","Let me think about it.","Think fast. I get shot a lot."},
 Dex={"You ever show anybody the whole plan?","No. Everybody gets their piece and that's it. You wanna see all of it?",
  "Show me.","Page one's got your name on it. Don't get emotional. Page two's all money.","Not today.","Fine. But I cleared off the table and everything. Asshole."},
 Troy={"Is there anything you want to tell me?","Yeah. There is. I can't. But I'm on your side, and that part's true.",
  "That's enough for me.","Alright. ...Alright. You're a good kid, you know that?","What aren't you telling me?","I just told you I can't. Don't ask me again, alright?"},
 Aisha={"Who gets to hear the new songs?","Nobody yet. I've got a whole tape. I want it to be you. Every time. Before anybody.",
  "I'd be honored.","Good. Sit. And if you say \"it's nice\" I'm putting you out.","Save it for me.","Fine. But if I win something, I'm not thanking you."}
}
-- Said face to face where the words above only work on a phone.
M.here={Gat={[4]="Good. Now get outta here before one of us cries and I gotta kill you."}}
local function seen(s,id) return (s.data.seen[id] or 0)>0 end
function M.available(s,w,name,kind)
 if not require("inner_progress").allowed(s,w,name) then return false end
 -- Both of her talks assume she has gone into hiding. Her grief is about Johnny too.
 if name=="Aisha" and kind~="favor" and w.vk02~="complete" then return false end
 if kind=="lin" then
  if name=="Aisha" and not (require("inner_progress").gatFree(w) and type(w.knowsLin)=="table" and w.knowsLin.Gat==true) then return false end
  return M.lin[name]~=nil and w.wr08=="complete" and type(w.knowsLin)=="table" and
   w.knowsLin[name]==true and not seen(s,"moment.lin."..name)
 end
 if kind=="favor" then return require("inner_favors").available(s,w,name) end
 if name=="Aisha" and (s.data.songLater or 0)>(s.data.clock or 0) then return false end
 return kind=="finale" and M.finale[name]~=nil and s:level(name)==3
end
function M.topic(s,name,kind,visit)
 if kind=="favor" then return require("inner_favors").topic(s,name) end
 if kind=="lin" then
  local row=M.lin[name]
  if not row then return end
  local pair,a,b=row[2+s:level(name)],row[7],row[8]
  return {"lin",row[2],pair[1],pair[1],a,b,pair[2],{a[3],b[3]}}
 end
 local r=kind=="finale" and M.finale[name]
 if not r then return end
 local here=visit and M.here[name]
 if here then r=setmetatable({},{__index=function(_,k) return here[k] or M.finale[name][k] end}) end
 return {"finale",r[1],r[2],r[2],{r[3],r[4],r[4]},{r[5],r[6],r[6]},r[2],{r[4],r[6]}}
end
-- No trust for grief. Only an accepted finale moves the level.
function M.answered(s,w,name,kind,choice)
 if kind=="favor" then return require("inner_favors").answered(s,w,name,choice) end
 if kind=="lin" then s.data.seen["moment.lin."..name]=1;return end
 if choice~=1 then if name=="Aisha" then s.data.songLater=(s.data.clock or 0)+1800 end;return end
 if name=="Lin" then s.data.finale=true
 else s.data.finales=s.data.finales or {};s.data.finales[name]=true end
end
function M.complete(s,w,id,award)
 local row=M.done[id]
 if not row then return end
 local name=row[1]
 if w[name:lower().."Informed"]~=true or not require("inner_progress").allowed(s,w,name) then return end
 local key=id..".done"
 if seen(s,key) then return end
 local pair=row[1+s:level(name)]
 award(s,name,id,M.points)
 local line=require("inner_facts").pick(s,w,name,key,pair)
 if line then return name,key,line end
end
return M
