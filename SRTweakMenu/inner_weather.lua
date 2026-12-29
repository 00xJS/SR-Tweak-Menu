local M={}
local snow={
 Julius={"Every coat on that rack belongs to somebody. Make sure they get home.","See those tracks? Kids been sledding down the church steps again.","Ease up on the gas. I got all day."},
 Gat={"Eesh said if I throw one more snowball in here I'm sleeping outside.","You see Dex come out, duck. I got one with his name on it.","Find me an empty lot. I'll show you something."},
 Aisha={"Hear how quiet it gets when it snows? Wish I could put that on a record.","I spent an hour on my hair. You better have a hood for me.","Turn the heat up, baby. My toes went numb three lights back."},
 Troy={"Somebody put salt down before Julius takes a header.","I can tell who came in late. Only one set of tracks out here.","You got a scraper? I can't see a damn thing."},
 Lin={"Whoever left those wet boots by my seat better move 'em.","Bet you ten bucks Johnny spins out before the corner.","Easy on the brake. Let it slide a little. There you go."},
 Dex={"We're out of salt. Somehow we got twelve shovels.","Fresh snow and I can already tell who's been cutting through here.","Take the long way. Nobody's cleared that hill yet."}}
local nerves={
 Julius={"We got somewhere to be, playa.","Don't make me ask you twice.","Pull over. I'll walk."},
 Gat={"You waiting on a light or a written invitation?","Shit, I could've run there by now.","Get moving or give me the wheel."},
 Aisha={"Baby, watch the road.","I got both hands on the door here.","I said slow the hell down!"},
 Troy={"Try keeping it between the lines.","I'm getting real tired of that sound.","One more and I'm walking."},
 Dex={"Every car you hit is a phone call to the cops.","I picked a quiet route. You're making it loud.","You just blew our cover, didn't you?"},
 Lin={"Easy. That's a curb.","That's another rim.","Get out. I'm driving."}}
local stone={
 Gat={"She'd hate all these flowers.","I brought her keys. Stupid, huh?"},
 Aisha={"I never did get to tell her thank you.","We'd get to talking and she'd forget to light her cigarette."},
 Julius={"I put her out there. That's on me.","I remember the first time she came through those doors."},
 Dex={"I kept her number. I know.","She used to call just to tell me my numbers were off."},
 Troy={"I should've checked in more.","I still buy two packs sometimes. One was always hers."}}
function M.warning(s,w,n,i)
 local a=nerves[n]
 if not a then return end
 local high=s:level(n)>=3
 return (high and i==1 and (w.female and "Hey, girl. " or "Hey, man. ") or "")..a[i]
end
function M.flurry(s,w,n,where)
 if not w.snow or not snow[n] or s:level(n)<3 then return end
 local d=s.data
 d.flurry=d.flurry or {}
 local k=n..where
 if (d.flurry[k] or -9999)+1200>(d.clock or 0) then return end
 d.flurry[k]=d.clock or 0
 return snow[n][where]
end
function M.greet(s,w,n)
 if not w or s.task or s.job then return end
 if w.atStone and w.atStone[n] and stone[n] and w.wr08=="complete" then
  return stone[n][s:level(n)>=3 and 2 or 1]
 end
 if w.rooms and w.rooms[n]=="candles" and w.wr08=="complete" then
  if n=="Julius" then return "One for Lin. One for the ones whose names you never heard." end
  if n=="Aisha" then return "Give me a minute. I wanna say something to her." end
  if n=="Gat" then return "You got a light? This one keeps going out." end
 end
 return M.flurry(s,w,n,w.outdoors and w.outdoors[n] and 2 or 1)
end
local clothes={
 "Shh. Let me have five minutes without the hat.",
 "Look who's talking. You wear that everywhere.",
 "I know. I almost asked myself for an autograph.",
 "You remember this one? I wore it in my first video.",
 "Don't get used to it. I gotta put that damn thing back on."}
function M.rows(s,w,n,add)
 if w.vk02~="complete" or not w.casual or s.task or s.job or n~="Aisha" and n~="Gat" then return end
 local d=s.data
 if (d.clothesTalk or {})[n]==w.casual then return end
 local lv=s:level(n)
 local q=n=="Gat" and (lv>=3 and "You recognize that girl over there?" or "Where's her hat?") or ({"Aisha?","No disguise today?","Well, look at you.","Somebody oughta tell Johnny there's a star in here."})[lv]
 add(q,function()
  if not w.casual or w.vk02~="complete" then return "Expired choice" end
  d.clothesTalk=d.clothesTalk or {};d.clothesTalk[n]=w.casual
  if n=="Gat" then return lv>=3 and "Man, I missed seeing her like that." or "She's home. Let her breathe." end
  local i=1+require("inner_replay").roll(s,"look."..w.casual..lv)%5
  return (w.female and lv>=3 and "Girl, please. " or "")..clothes[i]
 end)
end
return M
