-- Shot down on a favor. The screen goes black, the player is back at the church, and after a while
-- they write: angry, let down, laughing about it, or from a hospital bed, wanting to be fetched.
local H={share=.45,wait=1200,back=2}
-- The game's own list of places to wake up (0x824C2DF8 picks from it after every death): 40 bytes
-- each, +4 what it is for (0x80000000 a hospital, 0x40000000 a police station), +8 its point.
local LIST,COUNT=0x83E36280,0x8370F8E4
function H.nearest(G,here)
 local n=wml.read_u32(COUNT)
 if n==0 or n>64 then return end
 local best,d
 for i=0,n-1 do
  local e=LIST+i*40
  local p=wml.read_u32(e+8)
  if wml.read_u32(e+4)&0x80000000~=0 and G.pointer_ok(p) then
   local x,y,z=G.vec(p+4)
   if x==x and y==y and z==z and math.abs(x)<10000 and math.abs(z)<10000 and math.abs(y)<1000 and (x~=0 or z~=0) then
    local far=(x-here[1])^2+(z-here[3])^2
    if not d or far<d then best,d={x,y,z},far end
   end
  end
 end
 return best
end
-- mad: a text instead of a pickup. bed: come and get me. ride: in the car. home: what they write
-- once they are back. no: the player will not come. Two of each: hardly any trust, and a friend.
H.words={
 Julius={
  mad={{"I told you to watch my back. You was watchin' somethin' else.","Two holes in me and you ain't got a scratch. Think about that.","I been shot by better people than that. Where was you?"},
   {"I ain't mad. I'm layin' here wonderin' if I got old or you got slow.","Doc says I'm lucky. I said you should see who I brought with me.","Next time you want me out the way, just ask me to retire."}},
  bed={{"Doc's done with me. Come get me from the hospital.","I'm at the hospital. You can at least give me a ride."},
   {"They stitched me up and took my cigar. Come get me out of here.","I'm at the hospital in a gown with no back. Hurry up."}},
  ride={{"Slow over the bumps.","I don't wanna talk about it. Drive."},{"You know what they charge for a aspirin in there?","Easy on the turns. I'm held together with thread."}},
  home={{"You came. That counts for somethin'.","I'm sittin' down now. Next time, stay close."},{"I had worse. Don't you go losin' sleep over it.","Thanks for the lift. We ain't gonna tell nobody about the gown."}},
  no={"I'll call a cab. I'll remember I called a cab.","Alright. I got two legs. One of 'em works."}},
 Gat={
  mad={{"I'm full of holes and you're fine. How the fuck does that work?","You had one job. Keep up. You couldn't even do that.","I've had better backup from a parking meter."},
   {"You let me get shot by those guys? They couldn't hit a bus!","I died for like a second. It was boring. That's on you.","I got shot, and I missed the end of the fight. Guess which one I'm mad about."}},
  bed={{"Hospital. Come get me before I hit a nurse.","They won't give me my gun back. Come pick me up at the hospital."},
   {"I'm at the hospital, I'm stoned on something great, and I need a ride.","Come bust me out of the hospital. The food's a crime."}},
  ride={{"Drive. I got blood on everything I like.","If you say sorry, I'm getting out."},{"I kept the bullet. You wanna see it? Look. Look at it.","They told me to rest. So, where are the guys that shot me?"}},
  home={{"I'm good. You still owe me a fight.","Doc says two weeks. I say tomorrow."},{"I'm showing everybody the scar. I'm telling it so you look okay.","Thanks for the ride. Now let's go find those assholes."}},
  no={"Fine. I'm stealing an ambulance.","Leave me here, then. I'll walk. I'll bleed on your steps."}},
 Dex={
  mad={{"I plan these things so nobody gets shot. Then you showed up.","I got a hole in me and no idea what you were doing.","That was sloppy. I'm the one who paid for it."},
   {"You had my back, dawg. Then you didn't. We're gonna talk about that.","I've been going over it all night. It always ends with you not being there.","I drew it up for the doctor. Even he saw where you went wrong."}},
  bed={{"I'm at the hospital. Pull up around the side, not the front.","They're letting me out. I need a ride, and I don't want a cab with a log book."},
   {"Come get me from the hospital. I signed in as you, so be quick.","I need out of this hospital before somebody asks for paperwork."}},
  ride={{"Don't take the main street.","I'm not ready to laugh about it."},{"I had a lot of time to think. Most of it was about you.","Go easy. I can feel every stitch, and I counted them."}},
  home={{"Appreciate the ride. Stay closer next time.","I'm back at my desk. Barely."},{"We're good, dawg. I'm still putting it in the report.","Alright, you came through late. Late still counts."}},
  no={"Cool. I'll remember that when you need a ride.","I'll make a call. I got other people."}},
 Troy={
  mad={{"I got shot. I just want to say that again. I got shot.","You left me hanging out there. I didn't care for it.","I thought we were a team. My shoulder's got questions."},
   {"Kid, I've been shot at plenty. Usually somebody shoots back for me.","I'm okay. My jacket's not. I'm not joking about the jacket.","I was lying there thinking you'd come around the corner any second."}},
  bed={{"They're done with me. Any chance you could pick me up at the hospital?","I'm at the hospital. I'd rather not take the bus like this."},
   {"Come get me from the hospital, would you? They won't let me smoke.","I need a lift from the hospital, kid. My ride was you."}},
  ride={{"Just get me out of here. Slowly.","Did anybody ask for me while I was in there?"},{"I had to lie to three doctors. I'm getting good at it.","First thing I want is a cigarette. Second thing's a nap."}},
  home={{"Thanks for the lift. I'll be all right.","I'm in one piece. Mostly."},{"I owe you for the ride, kid. You owe me for the rest.","I'm lying down. If anybody asks, I fell off a ladder."}},
  no={"Sure. I'll figure something out.","That's okay. I'll just sit here and leak."}},
 Lin={
  mad={{"I got shot because you were looking the other way. Nice.","Three stitches and a bill. Guess who I'm sending it to.","I've got a hole in me, and you've got all your blood. Explain that."},
   {"You owe me a jacket. And about a pint of blood.","I'm not mad. Okay, I'm mad. I got shot!","I told the nurse I fell. She asked on what. I said on your bright idea."}},
  bed={{"I'm at the hospital. Get me out of here before I punch somebody.","They're done sewing me up. Come get me from the hospital."},
   {"Come get me from the hospital. They won't let me smoke in here.","I'm at the hospital, and it smells like old soup. Hurry up."}},
  ride={{"Drive. Don't talk. Don't hit anything.","If you ask me how I feel, I'm taking the wheel."},{"I had a tube up my nose. We're never talking about it.","You came. Good. Now step on it. Gently."}},
  home={{"Thanks for the ride. You still owe me blood.","I'm home. Nothing fell off."},{"I'm okay. You can stop feeling bad. Or don't, I kind of like it.","You showed up. I won't forget that part."}},
  no={"Unbelievable. Fine. I'll find something with four wheels.","I'll walk, then. In a gown. With my ass out."}},
 Aisha={
  mad={{"I survived a car bomb I planned myself, and this is what gets me?","You were supposed to keep me out of it. I got blood on silk.","I've had fans protect me better than that."},
   {"I love you, but I am so mad at you right now.","There's a hole in my favorite coat. There's one in me, too, but the coat!","I was wheeled past a poster of myself. Do you know how that feels?"}},
  bed={{"I'm at the hospital with a sheet over my head. Come get me.","A nurse keeps humming my single. Get me out of this hospital."},
   {"Come get me from the hospital. I told them my name was Doris.","They want an autograph and a kidney. Pick me up at the hospital, please."}},
  ride={{"Don't look at me. Just drive.","If you hit one pothole, I will scream."},{"I wrote a verse on the discharge form. It's about you. It's mean.","I'm okay. Hold my bag and don't be nice to me yet."}},
  home={{"I'm back. Thank you for coming.","Next time I'm staying in the car."},{"I'm in bed with soup. You're forgiven. The coat isn't.","Thanks for the rescue. It was late, but it was a rescue."}},
  no={"Wow. Okay. I'll haunt you myself.","I'll get there on my own. In heels. Bleeding."}}
}
local function tier(s,name) return s:level(name)>=3 and 2 or 1 end
local function clock(s) return s.data.clock or 0 end
local function Ride() return require("inner_rides") end
-- Still at the doctor's: not at the church, and no use calling.
function H.away(s,name) return ((s.data.doctor or {})[name] or 0)>clock(s) end
-- stay: the player keeps going, there is no waking up at the church.
function H.fell(s,w,name,stay)
 s.data.doctor=s.data.doctor or {}
 s.data.doctor[name]=clock(s)+H.wait
 local R,f,t=Ride(),H.words[name],tier(s,name)
 local roll=(s.api.random or math.random)()
 local key=w.hospital and roll<H.share and "bed" or "mad"
 local text=R.line(s,w,name,"fell."..key..t,f[key][t])
 R.mail(s,name,"job."..name..".down",text)
 -- Only once the text is there can the player answer it.
 if text and key=="bed" then s.data.mail[#s.data.mail].bed=true end
 if s.api.wake and not stay then s.api.wake(name) end
end
function H.waiting(s,name)
 local b=s.data.bed
 if b and b.who==name then
  if clock(s)<b.till then return true end
  s.data.bed=nil
 end
 return false
end
function H.rows(s,w,name)
 if not H.waiting(s,name) or s.phase~="idle" or s.result then return {} end
 local R=Ride()
 local say=require("inner_playa").say
 local lv=s:level(name)
 return {
  {say("fetch",lv),does="ride",function()
   if not H.waiting(s,name) or s.phase~="idle" then return "Expired choice" end
   if not R.ready(s,w,name) or not w.hospital then return R.decline(s,w,name,nil,not w.partySpace and "full" or "away",say("fetch",lv)) end
   s:begin("ride_offer")
   s.rider,s.named,s.bed=name,true,true
   s.spot={name="@hospital",where="the hospital",at=w.hospital,pickup={w.hospital[1]+1.5,w.hospital[2],w.hospital[3]+1.5}}
   R.write(s,"Playa","ride.accept",say("fetch",lv),name)
   s.data.bed=nil
   s:reserve(w,"ride")
  end},
  {say("nofetch",lv),function()
   if not H.waiting(s,name) then return "Expired choice" end
   s.data.bed=nil
   R.write(s,"Playa","ride.later",say("nofetch",lv),name)
   local text=R.line(s,w,name,"fell.no",H.words[name].no)
   if text then R.write(s,name,"ride."..name..".later",text) end
   return text
  end}}
end
-- They are in the car.
function H.start(s,w)
 local name=s.rider
 s.phase,s.wait,s.back="dropoff",0,true
 Ride().speak(s,Ride().line(s,w,name,"fell.ride"..tier(s,name),H.words[name].ride[tier(s,name)]))
end
function H.finish(s,w)
 local R,name=Ride(),s.rider
 if s.api.farewell then s.api.farewell(s.owned) end
 if s.data.doctor then s.data.doctor[name]=nil end
 require("inner_trust").ease(s,name,2)
 -- Half of what it cost comes back.
 local lost=s.data.jobLost
 if lost and lost[name] then
  local P=require("inner_progress")
  P.set(s,name,P.pointsFor(s,name)+lost[name]//2)
  lost[name]=nil
 end
 R.mail(s,name,"job."..name..".home",R.line(s,w,name,"fell.home"..tier(s,name),H.words[name].home[tier(s,name)]))
 s:stop("fetched")
end
return H
