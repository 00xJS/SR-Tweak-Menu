-- Nobody in the car talks about something the game does not show (2.6.180): no passers-by who did something,
-- no smells, and Aisha sits in the seat like everybody else.
package.path="SRTweakMenu/?.lua;"..package.path
local names={"julius","lin","gat","dex","troy","aisha"}
local invented={"That guy looked at us","Guy next to us","Kid on that bike","fryin' fish","See that roof","shot on that corner","What's that smell",
 "come by twice now","guy's walked by","That corner went quiet","Everybody on that corner","Look at that guy's tires","That guy on the corner",
 "Every head on that block","old lady just looked","People are looking%. I can","came out on their porches","That's a new stop sign","That streetlight's",
 "car sitting out front","That man's looking","across the way's been starin","guys on that porch","Three on the corner","See those guys","on this corner's wearing","colors on that wall"}
local seat={"on the floor","lying down here","from down here","earring down here","on to down here","coffee down here","mostly the floor","under the dash","Let me get down","saw it lying down","down there","back seat%. Nobody","I'm laundry"}
local bad={}
local function read(file) local f=io.open("SRTweakMenu/"..file,"rb");if not f then return "" end;local t=f:read("a");f:close();return t end
local function look(file,list) local t=read(file);for line in t:gmatch('"([^"\n]*)"') do for _,p in ipairs(list) do if line:find(p) then bad[#bad+1]=file..": "..line end end end end
for _,n in ipairs(names) do look("inner_words_"..n..".lua",invented);look("inner_road_"..n..".lua",invented) end
look("inner_ride_words.lua",invented);look("inner_wish_words.lua",invented);look("inner_ride_more.lua",invented)
for _,f in ipairs({"town_words","cruise_words","cruise_more","radio_words","call_words"}) do look("inner_"..f..".lua",invented) end
-- Stilwater lies on a river, not on the sea, and nobody says where in town the record label sits.
for _,f in ipairs({"town_words","cruise_words","cruise_more"}) do look("inner_"..f..".lua",{"[Ss]alt air","%f[%a][Oo]cean","%f[%a][Bb]each%f[%A]","label's got an office"}) end
look("inner_words_aisha.lua",seat);look("inner_road_aisha.lua",seat)
-- They are met inside the church and in front of it: a hello or a goodbye may not need a door, a step or a room.
for _,n in ipairs(names) do
 local file=require("inner_words_"..n)
 for _,pool in ipairs({"hi","again","bye"}) do for _,tier in ipairs(file[pool]) do for _,line in ipairs(tier) do
  for _,p in ipairs({"%f[%a]door","%f[%a]step%f[%A]","the room","in here","follow you in","Get in here","come in%f[%A]","loud board","knocks","to Troy"}) do
   if line:find(p) then bad[#bad+1]="words_"..n.." "..pool..": "..line end end end end end
end
-- The same joke is not told by two people.
do
 local seen={}
 for _,n in ipairs(names) do local t=read("inner_road_"..n..".lua")
  for _,joke in ipairs({"ladder to get","inspection sticker","car skinnier","Why didn't I think of that"}) do
   if t:find(joke,1,true) then if seen[joke] then bad[#bad+1]=n.." repeats "..seen[joke]..": "..joke else seen[joke]=n end end end end
end
assert(#bad==0,#bad.." invented lines:\n"..table.concat(bad,"\n"))
print("ok  the ride talk stays with what is there")
