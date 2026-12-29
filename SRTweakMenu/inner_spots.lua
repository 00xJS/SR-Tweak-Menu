-- Where the six can be fetched and dropped besides the church and the Dome: places that are theirs.
-- nav: the game's own point in front of the door. where: what the panel calls it. come: what they
-- write when they want to be fetched there. drop: what they say when they want to be let out there.
-- Both twice: to somebody they hardly trust, and to a friend. Without come they are never fetched there, without drop
-- never let out there. when: the place is only good while this holds. alt: another name of the same point.
local S={chance=.45,drops=.35,near=16}
-- Lin has four ends of a ride that are as likely as each other: the Dome is the fourth.
function S.dropChance(name) return name=="Lin" and .75 or S.drops end
local at="shops_sr_city_$"
S.list={
 Julius={
  {nav=at.."sr_liquor_out",where="the liquor store on the Row",
   come={"I'm at the liquor store on the Row. Come on by.","Liquor store on the Row. Man's tellin' me about his knee. Hurry up."},
   drop={"Let me out at the liquor store on the Row. I got a word for the owner.","Run me by the liquor store. Fella owes me a bottle, and I'm thirsty."}},
  {nav=at.."sr_fb",where="Freckle Bitch's on the Row",
   come={"Pick me up at Freckle Bitch's on the Row.","Freckle Bitch's on the Row. And no, I ain't savin' you none."},
   drop={"Drop me at Freckle Bitch's on the Row. I'll walk from there.","Let me off at Freckle Bitch's. Don't tell nobody you seen me there."}}},
 Gat={
  {nav=at.."sr_gun_out",where="Friendly Fire on the Row",
   come={"Friendly Fire, on the Row. I'm buying something loud.","Come get me at Friendly Fire. They won't let me test shit indoors anymore."},
   drop={"Friendly Fire. Drop me there, I'm low on everything.","Take me to Friendly Fire. I wanna see what came in, and I wanna hold it."}},
  {nav=at.."apart_fb",where="Freckle Bitch's by the Apartments",
   come={"I'm at Freckle Bitch's by the Apartments. Bring a car.","Freckle Bitch's by the Apartments. I already ate yours."},
   drop={"Drop me at Freckle Bitch's, by the Apartments. I'm starving.","Freckle Bitch's by the Apartments. All that driving made me want a burger."}}},
 Dex={
  {nav=at.."down_cloth_out",where="the clothing store Downtown",
   come={"I'm Downtown, outside the clothing store. Don't park right in front.","Clothing store Downtown. I've been looking at the same shirt for ten minutes."},
   drop={"Let me out Downtown by the clothing store. I got a meeting.","Drop me Downtown, at the clothing store. A guy's waiting, and he hates waiting."}},
  {nav=at.."proj_cloth_out",where="the clothing store in the Projects",
   come={"The clothing store in the Projects. I'm watching a corner.","I'm in the Projects by the clothing store. Come in slow, people are looking."},
   drop={"Take me to the Projects. The clothing store's fine.","The Projects, by the clothing store. I gotta count some cars."}}},
 Troy={
  {nav=at.."docks_liq_out",where="the liquor store by the Docks",
   come={"I'm over by the Docks. The liquor store. Can you come get me?","Liquor store by the Docks. I ran out of smokes. Don't ask how far I walked."},
   drop={"You can let me out by the Docks. The liquor store.","Drop me at the liquor store by the Docks. I need smokes, and I need some air."}},
  {nav=at.."mus_fb",where="Freckle Bitch's by the Museum",
   come={"Freckle Bitch's by the Museum. I'm the one with the coffee.","I'm at Freckle Bitch's, by the Museum. The coffee's terrible. I'm on my third."},
   drop={"Freckle Bitch's by the Museum is good. I'm meeting somebody.","Let me off by the Museum, at Freckle Bitch's. I haven't sat down all day."}}},
 Aisha={
  {nav=at.."down_music_out",where="the music store Downtown",
   come={"The music store Downtown. I'm hiding behind my own poster.","I'm at the music store Downtown. They filed me under Oldies. Come get me."},
   drop={"Let me out at the music store Downtown. I'll keep my hood up.","The music store Downtown. I want to see if I'm still on the wall."}},
  {nav=at.."train_hair_out",where="the hair salon by the train yard",
   come={"The hair salon by the train yard. Give me a minute to pay.","Hair salon by the train yard. If you don't notice, I'm getting back out."},
   drop={"The hair salon by the train yard, please.","Drop me at the salon by the train yard. This wig's not fooling anybody."}}},
 Lin={
  {nav=at.."truck_mech_out",where="Rim Jobs in the Truck Yard",
   come={"Rim Jobs, in the Truck Yard. I needed a part.","I'm at Rim Jobs in the Truck Yard. The guy here holds a wrench like a fork."}},
  {nav=at.."china_tat_out",where="the tattoo parlor in Chinatown",
   come={"The tattoo parlor in Chinatown. I'm just looking.","Chinatown, the tattoo parlor. Talk me out of it on the way."}},
  {nav=at.."arena_mech_out",where="Rim Jobs by the Ultor Dome",
   come={"Rim Jobs, by the Ultor Dome. I'm waiting on a part.","I'm at Rim Jobs by the Dome. I fixed two things and they charged me for it."},
   drop={"Let me out at Rim Jobs. The one by the Ultor Dome.","Rim Jobs by the Dome. I want to put my hands on something that works."}},
  {nav="saintsrow_church_gps",alt="saintsrow_church1_gps",where="the church",
   drop={"Drop me at the church. I need to talk to Julius.","Take me to the church. I want an hour where I don't have to lie to anybody."}},
  -- The spot in front of the house. She only goes there while she passes for one of them.
  {nav="wrsuburb_$t_sh_price_start",where="the entrance to Price's mansion",
   when=function(w) local p=w.past;return type(p)=="table" and p.wr03==true and not p.wr05 end,
   drop={"Price's mansion. Let me out at the entrance, and then get lost.","Price's mansion. Stop at the entrance. If anybody asks, I met you ten minutes ago."}}}
}
local function tier(level) return level>=3 and 2 or 1 end
-- known: {[name]={spot,...}} from the field, each with at={x,y,z}. here: where the player is.
-- Half the time the one nearest to the player, otherwise any of theirs. roll: 0 to 1.
-- key: "come" or "drop", for the places that are good for it now.
function S.pick(known,name,here,chance,roll,key,w)
 local list=known and known[name]
 if list and key then
  local fit={}
  for _,v in ipairs(list) do if v[key] and (not v.when or v.when(w or {})) then fit[#fit+1]=v end end
  list=fit
 end
 if not list or #list==0 or roll()>=chance then return end
 if here and roll()<.5 then
  local best,d
  for _,v in ipairs(list) do
   local e=(v.at[1]-here[1])^2+(v.at[3]-here[3])^2
   if not d or e<d then best,d=v,e end
  end
  return best
 end
 return list[1+math.min(#list-1,math.floor(roll()*#list))]
end
function S.words(spot,key,level) return {spot[key][tier(level)]} end
return S
