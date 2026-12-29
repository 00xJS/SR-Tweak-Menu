-- What somebody gives the player for a favor, and the list of what came from whom (s.data.gifts, newest last).
-- Somebody who does not come along yet owes the player one call (inner_homie.lua). After that, and from everybody
-- else, it is something of theirs: it is there the moment the text about it arrives.
-- s.api.gift(kind) puts it in the player's hands (inner_field.lua), s.api.pay and s.api.tool do the same for money and
-- for what opens cars.
local G={keep=30,cash=50000}   -- how many are remembered, and Dex' cut in cents
G.own={Julius="respect",Gat="ammo",Dex="cash",Troy="40oz",Aisha="krystal",Lin="tool"}
G.label={respect="Respect",ammo="Ammo",["40oz"]="40 oz.",krystal="Bubbly",pick="Lockpick",jim="Slim Jim"}
G.words={
 Julius={"I been tellin' folks what you did. They listen when I talk.","Your name came up today. I made sure it came up right.","I put in a word for you. People gonna look at you different."},
 Gat={"Check your guns. I topped 'em off when you weren't looking.","I filled up all your guns. It's like flowers, but useful.","Your guns were hungry, so I fed 'em. Go nuts."},
 Dex={"Your cut's in. Count it. I did.","Money's yours. Don't blow it all in one place.","I moved some money your way. You earned it."},
 Troy={"Stuck a forty in your jacket. You looked like you could use one.","There's a forty in your coat. It might be warm. Sorry.","I left you a forty. Don't drink it and drive, kid."},
 Aisha={"There's a bottle of bubbly in your jacket. Drink it with somebody cute.","I snuck you a bottle of the good stuff. Don't you dare share it.","Check your jacket. Bubbly. I have taste, and now so do you."},
 Lin={"Check your pockets. That'll open a car or two.","I left something in your jacket. It's for doors. Not yours.","I slipped you a little something for locked cars. Don't bend it."}}
G.paid={Lin={"Some money for you. Don't get used to it.","I had a good week, so now you did, too."}}
local function clock(s) return s.data.clock or 0 end
function G.log(s,name,what)
 local list=s.data.gifts or {}
 s.data.gifts=list
 list[#list+1]={who=name,what=what,at=math.floor(clock(s))}
 while #list>G.keep do table.remove(list,1) end
end
-- Newest first.
function G.recent(s,name)
 local out,list={},s.data.gifts or {}
 for i=#list,1,-1 do if list[i].who==name then out[#out+1]=list[i] end end
 return out
end
-- cents that somebody paid the player.
function G.money(s,name,cents)
 if cents<=0 then return end
 if s.api.pay then s.api.pay(math.floor(cents)) end
 G.log(s,name,"$"..math.floor(cents)//100)
end
-- once more: they did this one before, so it is never a call.
function G.thank(s,w,name,again)
 local Homie=require("inner_homie")
 if not again and s:level(name)<require("inner_circle").call and not Homie.owed(s,name) then return Homie.owe(s,w,name) end
 local kind,list=G.own[name],G.words[name]
 if kind=="tool" then
  if s.api.locked and s.api.locked() then
   kind=s.data.toolLast=="pick" and "jim" or "pick"
   s.data.toolLast=kind
  else kind,list="cash",G.paid[name] end
 end
 local R=require("inner_rides")
 local text=R.line(s,w,name,"gift."..kind,list)
 if not text then return end
 R.mail(s,name,"gift."..name.."."..kind,text,30)
 s.data.mail[#s.data.mail].gift=kind
end
-- The text about it is here.
function G.hand(s,name,kind)
 if kind=="cash" then return G.money(s,name,G.cash) end
 if not G.label[kind] then return end
 if kind=="pick" or kind=="jim" then if s.api.tool then s.api.tool(kind) end
 elseif s.api.gift then s.api.gift(kind) end
 G.log(s,name,G.label[kind])
end
return G
