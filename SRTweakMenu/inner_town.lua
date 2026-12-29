-- Which part of town the car is in, and a word about it on a ride (2.6.180). The game's own lookup (0x82120280) gives the
-- neighborhood at a point; its record starts with the name from neighborhoods.xtbl. Not proven in play: the log says it.
local HOOD=0x82120280
-- most: lines about places on one ride, stay: seconds in one before it is worth a word, gap: seconds between two of them,
-- again: seconds of play before the same lines about a place may come back.
local T={most=3,stay=4,gap=30,again=10800,every=2}
T.__index=T
T.areas={lc_airport01="airport",lc_barrio01="barrio",lc_barrio02="barrio",lc_barrio03="barrio",lc_barrio04="barrio",
 lc_docks01="docks",lc_docks02="docks",lc_docks03="docks",lc_factory01="factory",lc_factory02="factory",lc_factory03="factory",lc_factory04="factory",
 ts_saintsrow01="row",ts_saintsrow02="row",ts_saintsrow03="row",
 vk_downtown01="downtown",vk_downtown02="downtown",vk_downtown03="downtown",vk_downtown04="downtown",vk_highend01="highend",vk_highend02="highend",
 vk_museum01="museum",vk_museum02="museum",vk_projects01="projects",vk_projects02="projects",
 vk_redlight01="redlight",vk_redlight02="redlight",vk_redlight03="redlight",
 wr_apartments01="apartments",wr_arena01="arena",wr_arena02="arena",wr_chinatown01="chinatown",
 wr_suburb01="suburbs",wr_suburb02="suburbs",wr_suburb03="suburbs",wr_truckyard01="truckyard"}
-- A name that belongs to one neighborhood only.
T.only={Sunnyvale="vk_projects01"}
function T.new(G,guard,log) return setmetatable({G=G,guard=guard,log=log or function() end,wait=0},T) end
function T:look(ctx,at,dt)
 self.wait=self.wait-dt
 if self.wait>0 then return self.area,self.hood end
 self.wait=T.every
 self.war=nil
 local hood=self.guard:run("town",function()
  local rec=self.G.call(ctx,HOOD,{self.G.floats(ctx,{at[1],at[2],at[3],0},0),0})
  if not self.G.pointer_ok(rec) then return end
  -- The game's is_hood_contested (0x824D0560) reads this same bit: somebody is fighting over the place now.
  self.war=wml.read_u8(rec+84)&0x80~=0
  local t={}
  for i=0,62 do
   local c=wml.read_u8(rec+i)
   if c==0 then break end
   t[#t+1]=string.char(c)
  end
  return table.concat(t)
 end)
 self.hood=hood and T.areas[hood] and hood or nil
 self.area=self.hood and T.areas[self.hood]
 if hood~=self.told then self.told=hood;self.log("[IC] part of town: "..tostring(self.area).." ("..tostring(hood)..")") end
 return self.area,self.hood
end
-- Driving through a neighborhood that is being fought over. Once a ride.
T.wars={
 Julius={"Somebody's fightin' over this block right now. Eyes up.","Hear that? That's a war over a street sign. Stop and help, or keep movin'.","This whole neighborhood's up for grabs. Don't let it get away from us."},
 Gat={"Is that shooting? Is that for us? Pull over!","They started a turf war and didn't call me? Rude.","Oh, this block's hot. Slow down, I wanna see who's winning."},
 Dex={"This block's being fought over. In or out, but decide.","Count the guns before you stop here.","If we lose this one, I gotta redraw the whole map."},
 Troy={"There's a fight going on out here. Keep your head down.","That's a turf war. Can we not park in it?","People live on this street. Let's get it over with or get out."},
 Lin={"They're shooting at each other. Don't let 'em hit the paint.","Turf war. Floor it or fight, but don't just sit here.","You take the corner, I'll keep it running."},
 Aisha={"Baby, those are gunshots. Those are real close gunshots.","They're fighting over this street? Have they seen it?","I'm getting down in this seat till you tell me it's over."}}
function T.fight(s,w,name,L)
 if w.war~=true or L.war then return end
 local text=require("inner_rides").line(s,w,name,"war",T.wars[name])
 if text then L.war=true end
 return text
end
-- How long the car has been in this part of town. L: what this ride remembers (s.lines).
function T.sense(L,w,dt)
 if w.area~=L.area then L.area,L.areaFor=w.area,0 end
 L.areaFor=(L.areaFor or 0)+dt
end
local function fits(w,text)
 for word,hood in pairs(T.only) do if text:find(word,1,true) and w.hood~=hood then return false end end
 return true
end
-- The next thing they have to say about where they are, or nil.
function T.line(s,w,name,L)
 local area=w.area
 local list=area and require("inner_town_words")[name][area]
 L.towns=L.towns or {}
 if not list or L.towns[area] or (L.townCount or 0)>=T.most then return end
 local first=s:level(name)>=3 and 2 or 1
 local now=s.data.clock or 0
 s.data.town=s.data.town or {}
 local key=name.."."..area
 local r=s.data.town[key]
 if not r or r.n>=2 and now-r.at>=T.again then r={n=0,at=now};s.data.town[key]=r end
 while r.n<2 do
  local text=list[first+r.n]
  r.n,r.at=r.n+1,now
  if fits(w,text) and require("inner_facts").fits(w,name,text) and not (s.heard and s.heard[text]) then
   if s.heard then s.heard[text]=true end
   L.towns[area],L.townCount,L.townAt=true,(L.townCount or 0)+1,s.elapsed or 0
   return text
  end
 end
end
function T.ready(s,L) return (L.areaFor or 0)>=T.stay and (s.elapsed or 0)-(L.townAt or -99)>=T.gap end
return T
