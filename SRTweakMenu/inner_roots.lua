-- Original exchanges. See INNER-CIRCLE-SOURCES.md for the SR1 evidence behind each.
local M={}
local rows={
 Julius={"vk07",{"Sunnyvale?","What was Sunnyvale like?","What do you remember about Sunnyvale?","When you think of Sunnyvale, what comes back first?"},
 false,
 {{"We lived there. That's what gets left out.","Ask Ben. He'll give you the long version."},
 {"Everybody tells you who took what corner. I remember who lived on it.","Ben could name every boy on that block. Knew their mothers too."},
 {"We wanted the Carnales gone. Nobody thought about the morning after.","When Ben got those boys together, folks actually slept that night."},
 {"If folks on the Row start crossin' the street to avoid us, you tell me.","I keep wonderin' what some kid on this block's gonna remember about us."}},
 {"And now?","What about now?","Same thing happening here?","You think the Row's headed the same way?"},
 {"I'll watch.","I'll keep my eyes open.","I'll keep an eye on the block.","I'll see who's still sitting out on their porch tonight."},
 false,false,
 {"That's why I don't leave the Row.","Depends on us, don't it?","Show me who's afraid to come outside.","Keep both eyes open. Even around here."}},
 Lin={"wr03",{"The mechanic?","How's the mechanic?","That mechanic still talking to you?","Tell me that mechanic was worth keeping in one piece."},
 false,
 {{"He's breathing. That's all you need to know.","I said leave him alone. That still goes."},
 {"He knows every car that goes in that shop.","He's got Price's ear. That's worth more than the whole garage."},
 {"Ask him about a car and he forgets he's supposed to be careful.","He's good with an engine. I don't have to fake being interested in that."},
 {"Some days I get to talk cars for an hour. I almost forget why I'm there.","I hate that I have to remember which parts of a good day I made up."}},
 {"Worth it?","Getting anywhere?","You getting what you need?","You getting anywhere with him, or just talking shop?"},
 {"You good?","You holding up?","And how are you doing?","I meant how are you doing, Lin?"},
 false,false,
 {"Every time he opens that hood.","When I know something you can use, you'll hear it.","I'm fine. Quit looking at me like that.","Give me a minute before I go back."}},
 Gat={"vk01",{"The girls?","Everybody get home?","Anybody hear from those girls?","Did everybody we got out of there make it home?"},
 false,
 {{"We got 'em out. That's what counts.","They're out of that goddamn place."},
 {"Last I saw, they were safe here.","Nobody had to spend another night locked up."},
 {"I keep thinking about that asshole walking around with the key.","I oughta feel better about it. Mostly I just wanna hit somebody."},
 {"You got 'em back here. I haven't said thanks yet, have I?","Every time that door opens I look up. Stupid, huh?"}},
 {"Still pissed?","Still pissed off?","Still thinking about the Kings?","You're still thinking about that guy with the key, huh?"},
 {"We got 'em.","We got them out.","We got them home, Johnny.","They're here. That's the part I keep thinking about."},
 false,false,
 {"Oh, I'm gonna be pissed for a while.","Yeah. You got a cure for that?","Yeah. We did.","Shit. You're right. I'll take the win."}},
 Dex={"lc02",{"That truck?","What's the truck for?","You gonna tell me why we needed that truck?","We got you the truck. Do I get to know what for yet?"},
 false,
 {{"Congratulations. You've discovered step one.","You keep the truck here. I'll handle the rest."},
 {"You noticed how many guys they sent with one truck?","Look what it cost them to get one truck down the street."},
 {"They know how to defend that plant. So we let 'em drive something out of it.","You know what's expensive? Moving product when you can't trust the road."},
 {"You saw the escort. Tell me what you'd have done different.","I want your take before I tell you mine. You were there."}},
 {"The escort.","That escort was heavy.","They sure put a lot of men on it.","They put half the damn crew on one truck. That's expensive."},
 {"The plant.","Why skip the plant?","You still thinking about the plant?","You knew better than to take us straight into that plant."},
 false,false,
 {"Exactly. Now imagine paying those guys every trip.","All those guns and we still got the truck.","It wasn't going anywhere. The truck was.","I like a plan where I get to use the front door."}},
 Troy={"tss02",{"The docks?","Been by the docks?","You been back to the docks since?","You been down to the docks since we took the Row?"},
 false,
 {{"I was there. Once was plenty.","What, you miss the noise?"},
 {"Funny how normal it looks in daylight.","People gotta clock in down there. Can you imagine?"},
 {"Three gangs shooting at each other. Hell of a place to work.","I keep thinking about the poor guy who had to open up in the morning."},
 {"Sometimes I go by just to see people going to work. Helps.","I get why Julius wanted it done. I still hate how easy it got."}},
 {"Quiet now?","It's quiet now, right?","You think it'll stay quiet?","Think we'll get a week before somebody starts something?"},
 {"You okay?","You doing all right?","You sure you're all right?","I'm asking about you. You haven't said much since."},
 false,false,
 {"Quiet today. I'll take it.","Ask me again in a week.","Yeah. Just tired, that's all.","I will be. Give me a second."}},
 Aisha={"vk02",{"Still singing?","You still singing?","You still making music at home?","You got your voice back to yourself. What're you singing now?"},
 false,
 {{"I quit the label. I didn't quit singing.","You think a contract taught me how to sing?"},
 {"I finished a song yesterday. Nobody called to change it.","I sang the same verse twelve times. Because I felt like it."},
 {"It's strange finishing something and having nobody to fight about it.","I miss hearing people sing along. There. I said it."},
 {"I got a whole tape with no name on it. You can be the first to hear it.","I wanna play you something. Just promise you won't ask when it comes out."}},
 {"Let's hear it.","Can I hear it?","I wanna hear what you kept.","Play me the one they'd have made you change."},
 {"Keep it.","Keep it for yourself.","You don't owe anybody a record.","It's yours. Keep it to yourself as long as you want."},
 false,false,
 {"Over the phone? With this reception?","In person. And leave the damn recorder at home.","You have no idea how good that sounds.","That's the plan. I might change my mind tomorrow."},
 -- Face to face she has no bad line to blame.
 {"Not in here. This room makes everybody sound good.","Later. When it's just us and nobody's cleaning a gun."}}
}
function M.ready(s,w,n,visit)
 local r=rows[n]
 if not r or w[r[1]]~="complete" or type(w.storyWitness)~="table" or w.storyWitness[r[1]]~=n then return false end
 if n=="Dex" and w.lc03~="unstarted" then return false end
 if n=="Gat" and w.vk02~="unstarted" then return false end
 if n=="Lin" and (w.wr04~="unstarted" or visit) then return false end
 if n=="Troy" and w.troy~="early" then return false end
 return not s.data.seen["roots."..n]
end
function M.topic(s,n,visit)
 local r,l=rows[n],s:level(n)
 if not r then return end
 local pair,a=r[4][l],r[9]
 if visit and r[10] then a={r[10][1],r[10][2],a[3],a[4]} end
 return {"roots",r[2][l],pair[1],pair[1],{visit and l<3 and r[7] or r[5][l],a[1],a[1]},
  {visit and l<3 and r[8] or r[6][l],a[3],a[3]},pair[2],{a[2],a[4]},r[2][l],pair[1],pair[2]}
end
return M
