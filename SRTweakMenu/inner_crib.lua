-- Only a confirmed transfer may supply a location. No guess from the player's position.
local C={}
local labels={loft="the loft",lopez="Lopez's place",king="the penthouse",price="Price's place"}
function C.homes(world)
 if not world or not world.flags then return end
 local homes={}
 for key,id in pairs({loft="tss01",lopez="lc10",king="vk09",price="wr09"}) do
  local done=world:flags(id)
  if done==nil then return end
  homes[key]=done
 end
 return homes
end
local lines={
 Lin={
  loft={"Your door let me in before I knocked.","One of those roaches tried to walk me out.",
   "Place looked better when I lived there. And I had a mattress on the floor.",
   "Johnny tried to fix that lock once. We had to climb out the window.",
   "Tell Johnny I found his lighter. Under the same damn cushion.",
   "You got a new rug. I can still see the hole."},
  lopez={"You could fit my whole garage in that driveway.","Next time leave it closer to the gate."},
  king={"That elevator takes longer than the drive over.","Hell of a view. Where do you park?"}},
 Gat={loft={"I kicked the door shut. You're welcome.","You still got that couch? I thought we burned it."},
  king={"All those windows. Get some blinds.","I still don't like that elevator."},
  lopez={"Get a bigger driveway. I'm kidding.","I took the long way out. Wrong damn door."},
  price={"Hell of a garage. Shame about the house.","That lawn's begging for tire tracks."}},
 Julius={loft={"Get that lock fixed, son.","That place needs a little work. Start with the door."},
  king={"Don't forget what the street looks like from up there.","Nice view. Keep an eye on the block."},
  lopez={"All that room. Put it to some use.","Keep somebody watching that gate."},
  price={"Quiet out here. Keep it that way.","Long drive back to the Row, ain't it?"}},
 Dex={loft={"Buy a deadbolt. That's not a suggestion.","I heard every word your neighbor said."},
  king={"One elevator. One way out. Think about that.","You can see the whole intersection from up here."},
  lopez={"I counted three ways in. You should too.","Change those locks. All of 'em."},
  price={"Somebody can see your garage from the road.","Keep the gate closed next time."}},
 Troy={loft={"I think your door's hanging on by the paint.","That smell coming from the sink?"},
  king={"I could get used to that view.","You got a faster way down?"},
  lopez={"I parked outside. Didn't know which door.","Nice place. Too much grass to cut."},
  price={"It's quiet enough to hear the fridge.","Long way to go for a beer."}},
 Aisha={loft={"Baby, I knocked and the whole door moved.","I am not sitting on that couch."},
  king={"You ought to hear how my voice sounds up there.","You need curtains before you need anything else."},
  lopez={"I like the kitchen. You ever use it?","Put a piano in that front room."},
  price={"All that space and nowhere to put my coat.","You could record in there if you shut the windows."}}
}
local items={cash="the money",gun="the gun",melee="the weapon"}
local function Pstory(w) return require("inner_progress").story(w,"Gat") end
function C.comment(s,w,e,homes,random)
 if not e or e.confirmed~=true or e.session~=s.id or not items[e.item] or
    (e.direction~="pickup" and e.direction~="drop") or not lines[e.who] or
    not require("inner_progress").allowed(s,w,e.who) then return end
 local home=e.home
 if not homes or homes[home]~=true or not labels[home] then return end
 local set=lines[e.who][home]
 if not set or e.who=="Lin" and (home=="price" or home=="loft" and
    (homes.price~=false or homes.lopez~=false or homes.king~=false)) then return end
 local n=#set
 if e.who=="Lin" and home=="loft" and (s:level("Lin")<2 or not Pstory(w)) then n=2 end
 local key="crib."..e.who.."."..home
 local i=1+math.floor(math.min(.999999,math.max(0,random()))*n)
 if s.data.seen[key]==i then i=i%n+1 end
 s.data.seen[key]=i
 local action=e.direction=="pickup" and "Picked up " or "Dropped off "
 return action..items[e.item].." at "..labels[home]..". "..set[i]
end
return C
