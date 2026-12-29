-- One check-in after a confirmed recovery, once the player refused to retry or had
-- already left the mission at a named checkpoint (inner_exits decides that).
-- Lin keeps her own lines in inner_dialogue. Pairs are ordered by trust level.
local M={}
local lines={
 Julius={
  hospital={{"Heard they had to put you back together. You done lyin' around?","You walkin'? Good. Crawlin' don't count."},
   {"You still got all your parts?","Heard you was in the hospital. Somebody better be in worse shape."},
   {"I don't like gettin' that phone call. Don't make me get it again.","Sit your ass down tonight. I ain't askin'."},
   {"I had my coat on and my keys in my hand, son. You alright?","Nurse wouldn't tell me a damn thing over the phone. So you tell me."}},
  arrest={{"They let you go quick. Why's that?","You out? Go home. Don't come straight here."},
   {"You ain't sign nothin' in there, did you?","One night in there's plenty. They still servin' that green bologna?"},
   {"They bring up my name in there? Tell me to my face, not over this phone.","Cops get bored, they grab whoever's closest. Stand further away."},
   {"I was countin' out bail. Now I gotta put it back and act like I never had it.","You're out. Good. I hate talkin' to lawyers. They bill you for hello."}}},
 Gat={
  hospital={{"You dead?","They get all the bullets out?"},
   {"I know a guy at that hospital. He's sewed me up twice. You okay?","You get a scar? Tell me you got a scar."},
   {"Quit catching bullets with your body, dumbass. You good?","I was gonna bring flowers. I'm bringing a gun. You out yet?"},
   {"I was loading the car to go kill somebody over you. You better be okay.","Don't do that shit to me. Who did it? I got a free night."}},
  arrest={{"You out? What'd you do, park wrong?","They let you go? Cops are getting lazy."},
   {"Did you at least hit one?","You didn't tell 'em shit, right? Right?"},
   {"That bench in holding still smell like piss? Good times. You all right?","You should've called. I had a truck and a real bad idea. You out?"},
   {"I was gonna drive through the front of that station for you. You okay?","Next time I'm getting arrested with you. It's boring as fuck out here."}}},
 Dex={
  hospital={{"Did they discharge you, or did you discharge yourself?","Heard you got lit up. You done doing that?"},
   {"Take the day. Dead guys are bad for morale.","What'd they give you? If it's the good stuff, share."},
   {"Next time I say 'duck,' try ducking.","I told everybody you'd be fine. Then I went and threw up. You good?"},
   {"I got a plan for if you die. I hate it. Don't make me use it.","I asked twice. They wouldn't tell me a damn thing. You all right?"}},
  arrest={{"You out? Say nothing. You're good at that.","My name come up in there? Tell me in person."},
   {"Check your car before you drive it. Under it, too.","You didn't tell 'em anything, right? I don't know why I'm even asking."},
   {"I had your bail counted out in ones. They hate that.","Don't come straight here. Go eat. Lose whoever's behind you."},
   {"I was up all night with a lawyer's number in my hand. You owe me sleep.","You're out. Good. I was about to do something stupid, and that's Johnny's job."}}},
 Troy={
  hospital={{"You out? They stitch you up alright?","Heard you got hurt. What'd I say about being careful?"},
   {"Don't drive yourself home. You're bad enough healthy.","How bad? And don't tell me 'it's nothing.' I use that one."},
   {"They ask you how it happened? What'd you say? Just curious.","You scared me, kid. Stay in bed. One day. It won't kill you."},
   {"I sat in the lot for an hour. They don't let you smoke in there.","I thought I was gonna have to tell people. Don't make me tell people."}},
  arrest={{"They cut you loose quick. Good. Go home.","You out? Keep your head down tonight."},
   {"Who was on the desk? Never mind. You get your stuff back?","You ask for a lawyer? You always ask for a lawyer. Always."},
   {"Could've been a lot longer in there. Somebody must like you.","Don't give 'em a reason to pick you up twice. They're looking."},
   {"I called around about you. Took a while. Doesn't matter. You're out.","I hate seeing you on that side of the glass. Go home, kid."}}},
 Aisha={
  hospital={{"You okay? Somebody said hospital.","Did they let you out, or did you walk out?"},
   {"Did they put you in one of those awful gowns? Are you all right?","You're eating real food tonight. Not from a drive-through. How do you feel?"},
   {"I had to hear it from Johnny. He was laughing. I was not.","You got hurt and nobody called me? I'm furious. Are you okay?"},
   {"I cried off a whole face of makeup over you. That's forty minutes. You all right?","Don't you ever do that to me again. Say something so I know it's you."}},
  arrest={{"They picked you up? What did you do?","You home yet? Don't tell me anything good on the phone."},
   {"How's your mug shot? Did you at least find your light?","Take a shower. Then take another one. You all right?"},
   {"I'd have come and got you, but this face starts a riot. You okay?","Johnny wanted to break you out. I had to hide his keys."},
   {"I sat up waiting for you to call. I had things to do. I didn't do them.","Did they feed you that bologna? Oh God. Come by. I'll make you a plate."}}}
}
local answers={
 Julius={reassure={"That's what I wanted to hear. Go lay down.","You lie like shit. But aight."},later={"When you're ready. I ain't goin' nowhere.","Aight. Holla at me."}},
 Gat={reassure={"Knew it. You're too stupid to die.","Good. Now I gotta go unload all these fuckin' guns."},later={"Yeah, yeah. Go lie down or whatever.","Fine. Don't die before you call back."}},
 Dex={reassure={"Good. Take it slow, dawg.","Aight. Then I can quit pacing."},later={"Aight. Just don't take all year.","Whenever. Get some food in you first."}},
 Troy={reassure={"Alright. Good. That's good.","Okay. Watch the road going home."},later={"Sure, man. No rush.","Take your time. I'm not going anywhere."}},
 Aisha={reassure={"You'd better be. I look terrible at funerals.","Good. I wasn't worried. Who said I was worried?"},later={"Fine. But I'm timing you.","Okay. Go to bed. Drink some water. Go."}}
}
M.lines,M.answers=lines,answers
local function add(s,name,id,text,token,contact)
 local d=s.data
 d.seen[id]=(d.seen[id] or 0)+1
 table.insert(d.history,{who=name,id=id,text=text,attempt=token,contact=contact})
 return text
end
function M.deliver(s,w,e)
 local set=lines[e.contact]
 if not set or not set[e.condition] or e.choice~="decline" or e.informed~=true or
    w[e.contact:lower().."Informed"]~=true or
    not require("inner_progress").allowed(s,w,e.contact) then return end
 local level=s:level(e.contact)
 local id=e.condition.."."..e.contact..".L"..level
 local n=s.data.seen[id] or 0
 local pair=require("inner_facts").only(w,e.contact,set[e.condition][level])
 if #pair==0 then return end
 local text=add(s,e.contact,id,pair[1+n%#pair],e.token)
 s:begin("checkin",e.token)
 s.checkin=e.contact
 return text
end
function M.reply(s,name,key,said)
 local set=answers[name] and answers[name][key]
 if not set then return end
 local attempt=s.attempt or s.token
 add(s,"Playa","checkin."..key..".said",said,attempt,name)
 local id="checkin."..name.."."..key
 return add(s,name,id,set[1+(s.data.seen[id] or 0)%2],attempt)
end
return M
