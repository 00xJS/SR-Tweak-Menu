-- Explicit developer evidence only. No inferred objective counts or mission clocks.
local X={}
local routes={
 wr01={"Lin","intercept_truck","get_home"},
 tss02={"Julius","goto_docks","drop_off"},
 lc02={"Dex","goto_warehouse","goto_garage"},
 vk01={"Gat","follow","return_to_sr"},
 vk02={"Aisha","use_car","goto_studio"}
}
local lines={
 wr01_intercept_truck={"You in, or do I find somebody who can drive?","You could've bailed before I stood around in this parking lot.","What happened? You don't usually flake on me.","It's fine, I'll watch the truck. You better have a good reason, though."},
 wr01_get_home={"You stole it and then you left it? Who does that?","All you had to do was drive home. That's the easy part.","Did something happen, or did you just get hungry?","Where are you? Don't move. I'll come get your dumb ass."},
 tss02_goto_docks={"You quittin' before we even get to the docks?","Docks ain't gonna clear themselves. Where'd you go?","Somethin' spook you, or did you just get bored?","Handle your business. I'll hold off on them docks. Not forever."},
 tss02_drop_off={"You did all that and couldn't run us home?","Troy's been bitchin' about his feet for six blocks. That's on you.","Hard part was done, playa. What happened?","We're walkin'. Nice night for it. You better have a damn good reason."},
 lc02_goto_warehouse={"So are we stealing that truck or not?","Next time quit before I draw the map.","You bailed. Something smell wrong over there?","If you backed out, you had a reason. Tell me what you saw."},
 lc02_goto_garage={"I got a garage here with no truck in it.","You were almost back, man. Who quits on the last mile?","What happened, somebody follow you to the garage?","Ditch it if it's hot. Trucks I can steal. You I'd have to train."},
 vk01_follow={"You following this guy or what?","Great. I'll just ask him where he lives.","You quit on me? You better be shot. That's the only excuse I'm taking.","You bailed, so I figure it's bad. Where are you? I'm bringing the shotgun."},
 vk01_return_to_sr={"You had 'em. Then you left 'em. Explain that.","You were five minutes from done. What the hell?","What happened, you stop for a burger? And you didn't call me?","Sit tight. I'll come get everybody. You okay?"},
 vk02_use_car={"Are you driving me or not?","Oh, now you're busy? Give me my keys.","You left? I did my hair for this.","Fine, I'll drive. You'd better have a good reason. And you'd better be okay."},
 vk02_goto_studio={"So I'm walking? In heels?","You drove me halfway. Who does halfway?","I'll say I got stuck in traffic. What happened to you?","Let the studio wait. They always make me wait. You okay?"},
 tss02_abandon_julius={"You left me standin' there. I don't forget that.","Next time you bail on me, leave the car.","That ain't like you. Somebody on your ass?","I got out. Now tell me you did, so I can start bein' pissed off."},
 lc02_fail_truck={"One piece. That was the whole instruction.","You know how hard it is to find a truck that isn't on fire?","Heard the truck blew. Tell me you weren't in it.","Fuck the truck. You still got all your fingers?"},
 vk01_fail_too_close={"He saw you. Fuckin' great.","You want his phone number while you're back there?","You're supposed to tail the guy, not hump his bumper.","He see your face? Good. He can dream about it till we find him."},
 vk02_fail_car_destroyed={"My car! You wrecked my car!","It was supposed to blow up later. Later!","The car I can replace. My good shoes were in there. Are you hurt?","Forget the car. Pick up the phone so I can yell at you."},
 lc02_abandon={"You left me in a hot truck with no cover.","I had to walk home. With my back.","What happened? You see something I didn't?","I got out fine. You better have, too."}
}
local troy={
 {"I'm standing here like an asshole. You coming?","I smoked half a pack waiting on you.","You change your mind? Wouldn't blame you.","Alright, forget the truck. You good?"},
 {"We were almost home, man. What the hell?","I hotwired that thing for nothing?","You bail 'cause of a cop? Tell me it was a cop.","I'll ditch the truck. Get yourself home."}
}
-- The second line at each level. A new attempt alternates with the first set.
local again={
 wr01_intercept_truck={"The truck's moving. Are you?","Samson's got the garage open and nothing to put in it. Nice going.","I skipped lunch for this. Where'd you go?","You don't bail for nothing. So who do I have to hit with a wrench?"},
 wr01_get_home={"You had the truck. You had the fucking truck.","So it's just sitting in the street? With the keys in it?","You parked a stolen truck and walked off. I'm almost impressed.","Leave it. If somebody was on you, I want to know who."},
 tss02_goto_docks={"We still goin' to them docks, or you just out for a drive?","Them boys on the docks ain't gonna be scared of a no-show.","You don't walk off for nothin'. Talk to me.","I ain't mad, son. Tell me what you saw and we'll go again."},
 tss02_drop_off={"Church is that way, playa. You forget somethin'?","You'll shoot up a dock, but a ride home's too much?","My knees ain't built for this walk. You're buyin' dinner.","We made it back. I been to that door twice lookin' for you. You alright?"},
 lc02_goto_warehouse={"Truck's still out there, man. You're not on it. See the problem?","I had the whole job worked out, man. The part where you quit wasn't in it.","If the plan had a hole in it, say so. I'd rather hear it from you.","You walked, so something was off. I trust that more than my map."},
 lc02_goto_garage={"You had it. You had the truck. One garage, man.","I'm standing here holding the door open like a valet.","Troy's got the truck and nobody watching his ass. What happened to you?","Forget the garage. Troy can dump that truck. You just get clear, aight?"},
 vk01_follow={"You lose that asshole or just lose interest?","I hate following people. That's why I sent you.","I was sitting by the phone with a loaded gun. Don't do that to me.","If he made you, say so. I'll knock on every door till I find the prick."},
 vk01_return_to_sr={"Those girls still ain't home. What the fuck, man?","You shot all those guys and then quit on the driving part?","Those girls need a ride and you're the only one there with a license. Do you have a license?","Where are you? I'm already in the car. I ran two lights."},
 vk02_use_car={"Do I look like I drive myself?","I sat in that car ten minutes before I figured out you weren't coming.","You ditched me? People pay to sit next to me.","I can't do this with anybody else. You're the only one who shuts up."},
 vk02_goto_studio={"Where'd my driver go? I'm serious. Where'd you go?","So I still have a record deal. You know how much I hate that sentence?","You could've dropped me at a bar, at least. What happened?","Did something scare you off? Tell me. I won't even make fun of you."},
 tss02_abandon_julius={"You were with me, then you were a pair of taillights.","I turned around to tell you somethin' and you was gone.","You got a reason for takin' off like that, I'm listenin'. Make it good, playa.","I don't leave my people behind, and that means you too. You hurt?"},
 lc02_fail_truck={"That truck's a barbecue now. I needed it to drive.","I had a list of things that could go wrong. You did number one.","Okay. New plan. Step one is nobody shoots the truck.","They told me the truck's gone. Nobody told me about you. Pick up the phone, man."},
 vk01_fail_too_close={"You were so far up his ass he felt it. Back off next time.","Stay two cars back. Or get in front. I don't know, I just shoot people.","You kill him, we got nobody to follow. I can't believe I'm the one saying that.","I'd have shot him at the first red light. You did better than me. Don't tell Dex."},
 vk02_fail_car_destroyed={"What did you do to my car? No. Don't tell me.","I loved that car. I was going to say goodbye to it and everything.","You know what that car cost the label? Actually, good.","I can steal another car. Well, you can. Are you in one piece?"},
 lc02_abandon={"I looked up and you were gone. Real nice.","I looked over and nobody was covering me. You know what that feels like?","I turned around and had nobody to yell at. What happened to you?","I went back around the block for you. Twice. Where'd you end up?"}
}
local troyAgain={
 {"So I'm sitting out here waiting on you. Great.","You know how it looks, a guy sitting in a car out here by himself?","You see a patrol car? 'Cause I didn't. I'm just asking.","You got a bad feeling, you walk. That's the smart play. Where are you?"},
 {"You were supposed to stick with the truck. That was the whole job.","If I lose this truck, Dex is gonna bitch at me. Not you. Me.","So now I'm sitting in a stolen truck by myself. You see my problem?","I don't care about the truck. Call me when you're someplace quiet."}
}
-- Play seconds before the same contact brings up the same exit again at the same level.
X.rest=300
function X.options(id)
 local r=routes[id]
 local list={}
 if not r then return list end
 for i=1,2 do
  local k=id.."_"..r[i+1]
  list[#list+1]={r[1],k,"cancelled",lines[k],again[k]}
  if id=="lc02" then list[#list+1]={"Troy",k,"cancelled",troy[i],troyAgain[i]} end
 end
 local k=({tss02="abandon_julius",lc02="fail_truck",vk01="fail_too_close",vk02="fail_car_destroyed"})[id]
 if k then
  k=id.."_"..k
  list[#list+1]={r[1],k,"failed",lines[k],again[k]}
 end
 if id=="lc02" then list[#list+1]={"Troy","lc02_abandon","failed",lines.lc02_abandon,again.lc02_abandon} end
 return list
end
local function known(e)
 for _,row in ipairs(X.options(e.id)) do
  if row[1]==e.contact and row[2]==e.reason and row[3]==e.result then return row end
 end
end
-- Both failures and cancellations require a declined retry. A cancellation needs a named checkpoint,
-- so an abort, a cleanup or anything unexplained stays silent even after a hospital trip.
-- A confirmed hospital trip or arrest gets a check-in and never the criticism below.
function X.deliver(s,w,e)
 local row=known(e)
 local hurt=e.condition=="hospital" or e.condition=="arrest"
 if e.choice~="decline" or e.result=="cancelled" and not row then return end
 if e.contact=="Lin" and (e.result=="failed" or hurt) then return require("inner_failures").deliver(s,w,e) end
 if hurt then return require("inner_recovery").deliver(s,w,e) end
 if not row or not e.informed or w[e.contact:lower().."Informed"]~=true or
    e.condition~="alive" or not require("inner_progress").allowed(s,w,e.contact) then return end
 local d,level=s.data,s:level(e.contact)
 local key=e.result.."."..e.contact.."."..e.reason..".L"..level
 -- Without a play clock the time since the last comment is unknown, so it stays quiet.
 local now,last=d.clock or 0,(d.exits or {})[key]
 if last and now-last<X.rest then return end
 d.exits=d.exits or {}
 d.exits[key]=now
 d.seen[key]=(d.seen[key] or 0)+1
 local text=require("inner_variants").pick(s,key,row[4][level],row[5][level])
 table.insert(d.history,{id=key,who=e.contact,text=text,attempt=e.token})
 return text
end
return X
