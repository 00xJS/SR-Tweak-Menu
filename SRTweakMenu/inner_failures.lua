-- Keys are the arguments used by the local WR scripts. Each adjacent pair
-- belongs to one trust level. A failed timeline never establishes a death.
local M={}
M.reasons={
 wr01={"truck_reached_destination","truck_destroyed"},
 wr02={"fail_driver","troy_dismissed","lost_race"},
 wr03={"lost_car","lin_died","donnie"},
 wr04={"time_out_1","lose_1","lose_2","lose_3","lose_5"},
 wr05={"mission_fail"}
}
local lines={
 wr01_truck_reached_destination={"Truck got away",
 "It's a truck. It's the size of a house. How'd you lose it?","Next time get in front of it. That's how stopping works.",
 "You know you're allowed to pass him, right?","Did you get a good look at his bumper, at least?",
 "He's only got so many ways to go. Get there first. Want the route?","Okay, so that sucked. I'll talk you through the turns.",
 "Leave the truck. It's late and you're pissed off. So am I. Go eat.","You and me are driving that route till you can do it blind."},
 wr01_truck_destroyed={"Truck destroyed",
 "I said steal the truck. That's a bonfire.","Samson can't rig cars that are already on fire. Think it through.",
 "What part of \"bring it back\" sounded like \"blow it up\"?","There were cars in that truck. Nice cars. I'm in mourning.",
 "I heard it went up fast. You get out okay?","That was a lot of gas. You still got eyebrows?",
 "Screw the truck. Are you hurt?","I don't care what it cost. Say something so I know you're breathing."},
 wr02_fail_driver={"Attacked too early",
 "You couldn't wait for a fucking green light?","You're supposed to be there to race. Look like it.",
 "Flag goes down, then you ruin their lives. In that order.","You jumped 'em at the line. Real subtle.",
 "Let 'em get comfortable first. Guys get stupid when they think they're winning.","I know sitting still makes you itch. Sit still anyway.",
 "You don't usually jump the gun. Who got under your skin?","If one of those pricks said something to you, tell me which one."},
 wr02_troy_dismissed={"Dismissed Troy",
 "I didn't send Troy so you could throw him out of the car.","You need Troy for this. Go get him back.",
 "What'd he do, tell you to buckle up?","One passenger. You had one passenger.",
 "He's a nag. I know. Keep him in the car anyway.","Turn up the radio and let him bitch. It works.",
 "Something going on with you and Troy? You can tell me.","If Troy's being weird, say so. I'll handle it."},
 wr02_lost_race={"Rollerz still in race",
 "It's not about winning. It's about them blowing up.","There's still Rollerz driving around. That's the opposite of the plan.",
 "Congratulations on the race. Now what about the fucking job?","You left some. I can hear 'em revving from here.",
 "It's hard counting cars at a hundred and twenty. Take a breath.","Stay on their ass till those engines cook. That's all it is.",
 "You had too much on you at once. Quit for tonight.","We'll go over who slipped past. I bring smokes, you bring dinner."},
 wr03_lost_car={"Lost the car",
 "You lost us. We were right in front of you.","You were following the wrong car, weren't you?",
 "I said be subtle. I didn't say vanish.","I kept looking in the mirror. He thinks I'm checking my makeup.",
 "That last turn's a bitch. You get boxed in?","I slowed down for you twice. One more and they'd have noticed.",
 "I look for you in that mirror now. Didn't like it empty.","You make it home? Good. I hate driving with those people alone."},
 wr04_time_out_1={"Time expired",
 "There was a clock. You lost to a clock.","You were late. They're not gonna wait for you.",
 "You stop for a burger? Be honest.","That thing on your dash with the numbers? That's the time.",
 "That was close. We can shave a minute off that, easy.","Where'd you lose it? Traffic? It's always fucking traffic.",
 "You pushed it as hard as it goes. Come up for air.","Go have a smoke. I'll find us a faster way while you do."},
 wr04_lose_1={"Truck compromised",
 "Keep 'em off the truck. That's the whole job.","You were supposed to stay next to it, not admire it.",
 "That escort needed an escort.","You wandered off. It's a truck, not a museum.",
 "They came at you from all over. There's only one of you. Thank God.","Show me where they hit you. I'll tell you where they'll hit you next.",
 "I know you tried. Are you okay, or are you being tough?","Take a minute. Then tell me who shot first so I can hate him."},
 wr04_lose_2={"Driver down",
 "Heard about the driver. Get off the street.","That went bad. Don't call me for a few hours.",
 "You weren't in that cab, were you?","They got the driver. You in one piece?",
 "That was ugly. Don't sit there chewing on it.","He knew what he was driving into. So did you. Go home.",
 "You don't have to talk. Just pick up so I can hear you breathing.","I'd come sit with you if I could get away from these people. I can't."},
 wr04_lose_3={"Delivery truck destroyed",
 "There's no delivery if there's no truck.","Watch the smoke. Black smoke means it's fucked.",
 "Good luck explaining that to the insurance company.","I hear it's a convertible now.",
 "How close were you when it went?","I heard it blew and my stomach dropped. You okay?",
 "I've been staring at this phone since that truck blew. You jerk.","Tell me you were nowhere near it. Lie if you have to."},
 wr04_lose_5={"Took the wheel",
 "He drives. You shoot. Who told you to switch?","Why the hell were you in the cab?",
 "You see a steering wheel and you lose your mind.","You want to drive trucks? They're hiring. Get a hat.",
 "You figured you'd do it faster. You would've. Still wrong.","I'd have grabbed the wheel, too. That's how I know it's dumb.",
 "You can't drive it and cover it. I'm two people right now. It sucks.","Next time you want to be a hero, call me. I'll talk you out of it."},
 wr05_mission_fail={"Too many cars stolen",
 "How many did you let 'em take? Don't round down.","The cars were supposed to still be there after.",
 "You holding the door for 'em?","They're gonna need a bigger garage. Thanks for that.",
 "They hit it from everywhere. Nobody covers that alone.","Which side did they come in on? We start there.",
 "Fuck the cars. They make more of 'em every day. You okay?","You held that lot longer than anybody else would've. Come on. I'm buying."}
}
function M.label(key)
 return lines[key] and lines[key][1] or "Story casualty - silence"
end
local casualty={wr03_lin_died=true,wr03_donnie=true}
function M.deliver(s,w,e)
 if e.choice~="decline" or e.informed~=true or w.linInformed~=true or
    not require("inner_progress").allowed(s,w,"Lin") then return end
 local key=e.reason
 local condition=e.condition
 local named=type(key)=="string" and key:sub(1,5)==e.id.."_" and lines[key]~=nil
 -- A death in the story stays silent. Otherwise a hospital or arrest needs no named reason.
 if casualty[key or ""] or condition=="alive" and not named then return end
 if condition=="hospital" or condition=="arrest" then
  s:begin("checkin",e.token)
  s:record(condition)
  return s.data.history[#s.data.history].text
 end
 if condition~="alive" then return end
 local level=s:level()
 local id="fail."..key..".L"..level
 local n=s.data.seen[id] or 0
 local text=lines[key][2*level+n%2]
 s.data.seen[id]=n+1
 table.insert(s.data.history,{who="Lin",id=id,text=text,attempt=e.token})
 return text
end
return M
