-- The tutorial in the Inner Circle menu (2.6.183): everything there is, one page a subject. Reading only.
-- %talk is the button that starts a talk (mod.ini, loadout_pad and loadout_key).
local T={}
T.list={
 {"Getting Started",{
  {"Meet the Crew","Call Julius, Gat, Dex, Troy, Lin or Aisha. Stop by the church to talk or ask someone to ride along."},
  {"Getting Started","Finish Canonized to hear from Julius. Meet the others as you play through the story."},
  {"During Missions","You can read your messages during a mission. New invitations wait until you are back in free roam."},
  {"Saving Progress","Save the game to keep your messages and trust levels with that save."}}},
 {"The Cell Phone",{
  {"Phone Controls","Press BACK or F7. Use the D-pad or arrow keys to move, A or ENTER to select, and B or BACKSPACE to go back."},
  {"Messages","Everything they wrote. The box in the corner blinks when there is something new."},
  {"Contacts","Call them, or answer what they asked. Who picks up depends on how much they trust you."},
  {"Dial","Every number in the city, and the cheats you know."},
  {"Audio Player","Listen to your playlists in the car or on foot."},
  {"Settings","Choose a theme for your phone."}}},
 {"Trust",{
  {"Level 1","They know your name. Short answers."},
  {"Level 2","From 30 points on. They start asking for favors."},
  {"Level 3","From 75 points on. They pick up when you call, and come along."},
  {"Level 4","Finish their personal story to unlock backup during missions and strongholds."},
  {"What earns it","Rides, favors, work, talks, and saying the right thing. Never the same way twice."},
  {"What costs it","Leaving them in a fight, wrecking the car with them in it, saying the wrong thing, letting them down."},
  {"Standing","How they feel about you right now. Somebody who is not talking to you can be asked about it."}}},
 {"The Church",{
  {"Who is there","Different people at different hours, inside, behind the church and in the graveyard."},
  {"Talking","Walk up and press %talk. Pick an answer with the D-pad or the arrow keys. B or BACKSPACE leaves."},
  {"Invitations","Check your messages before heading to the church. A story mission can take somebody away."},
  {"Listening in","They talk to each other. Stand close and you hear it."}}},
 {"Rides",{
  {"How it starts","They ask, or you do. Pick them up, or walk out of the church with them."},
  {"Satisfaction","Watch the meter. Drive the way your passenger likes and listen for requests."},
  {"Driving Styles","Gat likes trouble. Troy prefers a quiet ride. Lin wants speed and clean turns."},
  {"Wishes","They see something and want it: a place, a song, a fight. A wish has its own goal on the screen."},
  {"The end","Bring them back. The better the ride, the more it was worth."}}},
 {"Favors and Work",{
  {"Favors","From level 2 on they ask for something: walls, a Mayhem, lost CDs. You do it whenever you like."},
  {"Store Robberies","Open each safe before time runs out. Watch for guards and alarms. Check your GPS for a getaway car or a trip back to the church."},
  {"Scouting","Park 10 to 35 meters away. Keep Dex in the car. Slow to a crawl and stay clear of the storefront."},
  {"Activities","Ask around for activities. Check your GPS for directions."},
  {"Unique missions","Each of them has their own. They are listed under The Crew, and can be played again."},
  {"Thank you","Cash, ammo, respect, something to drink, or a tool for car doors."}}},
 {"Cars and Lin",{
  {"Car Theft","Lin texts when she wants a car. The rest she says in person."},
  {"Locked cars","A lockpick or a Slim Jim opens them quietly. A window is faster, and louder."},
  {"Rim Jobs","Build a car with her, and show her what it does."},
  {"Group Rides","Bring a car with room for three when Gat joins Lin or Aisha."}}},
 {"Homies",{
  {"Calling them","From level 3 on. They need a moment to get to you."},
  {"They owe you","Somebody who owes you one comes once, whatever level you are at."},
  {"During missions","Level 4, or whoever owes you one. Not somebody who is in the mission already."},
  {"Shot down","They wake up in the hospital, and they are gone for a while."},
  {"Left behind","They get home by themselves. They remember it, too."}}},
 {"The Story",{
  {"The next mission","Whoever has work for you says so by text, on the phone or at the church. Check your GPS after you accept."},
  {"Strongholds","Julius keeps count of them, and tells you which one is still standing."},
  {"Afterwards","They talk about what happened, and about who is not there anymore."},
  {"Message Log","Review texts and phone calls, even during a mission."}}},
}
function T.page(talk)
 local rows={}
 for _,t in ipairs(T.list) do
  rows[#rows+1]={kind="page",needs="none",label=t[1],help=(t[2][1][2]:gsub("%%talk",talk or "G")),open=function()
   local out={}
   for i,r in ipairs(t[2]) do out[i]={kind="action",needs="none",fixed=true,label=r[1],help=(r[2]:gsub("%%talk",talk or "G"))} end
   return {title=t[1],rows=out}
  end}
 end
 return {title="Tutorial",rows=rows}
end
return T
