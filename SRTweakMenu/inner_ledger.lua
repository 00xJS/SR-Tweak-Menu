-- The pages about everybody in the menu: how far they trust the player, how they feel right now, how often they were
-- out together, their own missions (once more, if the player likes), the activities they sent the player to, the
-- places they went to on a ride, and what came from them lately.
local P=require("inner_progress")
local Jobs,Favors,Leads,Wish,Gifts,Trust=require("inner_jobs"),require("inner_favors"),require("inner_leads"),require("inner_wish"),require("inner_gifts"),require("inner_trust")
local L={}
-- id: a kind of inner_jobs or inner_theft, "favor" for the one of inner_favors, "rim" for Lin's.
L.own={
 Julius={{"favor","Name on the Wall","Put the Saints' name on three walls."},{"sweep","Clean Corner","Take a corner back with Julius."}},
 Gat={{"favor","Property Damage","Beat every level of a Mayhem."},{"carnage","Everybody's Invited","Gat, the player and every cop in town."},
  {"burger","Bag of Burgers","Take Gat to Freckle Bitch's."},{"guns","Window Shopping","Take Gat to Friendly Fire."}},
 Dex={{"favor","Supply and Demand","Beat every level of a Hijacking."},{"club","Business Meeting","Get Dex to a meeting at the strip club."},
  {"scout","Second Look","Three places Dex wants to see for himself."}},
 Troy={{"favor","Crash Course","Beat every level of an Insurance Fraud."},{"call","Wait in the Car","Troy has a call to make, and not from the church."}},
 Aisha={{"favor","Lost and Found","Bring Aisha three lost CDs."},{"clothes","Dressed to Kill","Get Aisha to Impressions without the press."},
  {"records","Off the Record","Take Aisha to Scratch That to check her sales."},
  {"jewelry","On the Rocks","Get Aisha to On Thin Ice without the press."},{"food","Extra Fries","Take Aisha to Freckle Bitch's."},
  {"liquor","Last Call","Take Aisha to the liquor store."}},
 Lin={{"rim","Fresh Paint","Build a car at Rim Jobs and show Lin what it does."},{"pick","Locked Out","Lin wants a car that belongs to somebody else."},
  {"jim","High Maintenance","The same thing, for a much nicer car."},
  -- Nobody knows about it until it has happened.
  {"last","One More Night","Lin's last night out with you and Gat.",secret=true}}
}
L.kinds={snatch="Snatch",derby="Demolition Derby",chop="Chop Shop",drug="Drug Trafficking",escort="Escort",fraud="Insurance Fraud",
 hijack="Hijacking",hit="Hitman",race="Racing",mayhem="Mayhem"}
L.places={food="Freckle Bitch's",liquor="Liquor store",movie="Movie theater",bar="Bar",strip="Strip club",club="Nightclub",show="Ultor Dome"}
L.order={"food","liquor","movie","bar","strip","club","show"}
L.next={"At 30 they start asking for favors.","At 75 they pick up when the player calls, and come along.",
 "There is one more thing to talk about.","As close as it gets."}
local function times(n) return n==1 and "1 time" or n.." times" end
local function level(s,name) return s:level(name) end
-- ------------------------------------------------------------ what there is to count
local function before(s,name)
 local n,a=0,s.data.awards or {}
 for key,k in pairs(s.data.jobDone or {}) do if key:sub(1,#name+1)==name.."." and not (name=="Lin") then n=n+k end end
 if name=="Lin" then
  if a.dome or a["dome.half"] then n=n+1 end
  if a.rim then n=n+1 end
 elseif a["ride."..name] or a["ride."..name..".half"] then n=n+1 end
 return n
end
function L.hung(s,name)
 local n=(s.data.hung or {})[name]
 return n or before(s,name)
end
-- They were out together once more. Called before what came of it is written down.
function L.out(s,name)
 s.data.hung=s.data.hung or {}
 s.data.hung[name]=L.hung(s,name)+1
end
local function done(s,name,id)
 if id=="favor" then
  local f=Favors.state(s,name)
  return f and (f.count or f.done and 1) or 0
 end
 if id=="rim" then return (s.data.awards or {}).rim and math.max(1,s.data.rimDone or 0) or 0 end
 if id=="last" then return (s.data.outDone or {}).last or 0 end
 return (s.data.jobDone or {})[name.."."..id] or 0
end
-- How to do it once more, if it can be done now.
local function again(s,w,name,id)
 if s.phase~="idle" or s.result or not P.present(s,w,name) or Trust.mad(s,name) or require("inner_hospital").away(s,name) then return end
 if id=="favor" then return Favors.can(s,w,name) and function() return Favors.again(s,w,name) end or nil end
 if id=="rim" then
  local Lin=require("inner_lin")
  return Lin.available(s,w,true) and function() return Lin.offer(s,w,true) end or nil
 end
 if id=="last" then return end
 if name=="Lin" then
  if require("inner_late").off(s,name) then return end
  local Theft=require("inner_theft")
  return Theft.can(s,w,id) and function() return Theft.again(s,w,id) end or nil
 end
 return Jobs.can(s,w,name,id) and function() return Jobs.redo(s,w,name,id) end or nil
end
function L.missions(s,w,name)
 local out={}
 for _,m in ipairs(L.own[name]) do
  local n=done(s,name,m[1])
  local hidden=m.secret and n==0
  out[#out+1]={id=m[1],title=hidden and "?????" or m[2],what=hidden and "Nobody has said a word about this one." or m[3],hidden=hidden or nil,done=n,again=n>0 and again(s,w,name,m[1]) or nil}
 end
 if (name=="Aisha" or name=="Gat") and s.data.duo then
  for _,r in ipairs({{"safe","Daylight Robbery","Open five safes before nightfall."},{"kings","Royal Treatment","Face the Vice Kings together."},{"block","Three Deep","Take a stronghold or clear three rival corners."}}) do
   out[#out+1]={id="duo."..r[1],title=r[2],what=r[3],done=s.data.duo.done[r[1]] and 1 or 0}
  end
 end
 return out
end
function L.acts(s,name)
 local out,mine={},(s.data.acts or {})[name] or {}
 for _,r in ipairs(Leads.list) do
  if Leads.knows(name,r[1]) then out[#out+1]={id=r[1],label=L.kinds[r[2]].." "..r[3],done=mine[r[1]] or 0} end
 end
 return out
end
function L.outings(s,name)
 local out,went={},(s.data.went or {})[name] or {}
 for _,k in ipairs(L.order) do out[#out+1]={id=k,label=L.places[k],done=went[k] or 0} end
 return out
end
local function count(list) local n=0 for _,r in ipairs(list) do if r.done>0 then n=n+1 end end return n.." of "..#list end
-- ------------------------------------------------------------ the pages
-- To read, not to press.
local function row(label,help) return {kind="action",needs="none",fixed=true,label=label,help=help} end
local function list(title,items)
 return function()
  local rows={}
  for _,r in ipairs(items) do rows[#rows+1]=row(r.label..": "..(r.done>0 and times(r.done) or "Not yet")) end
  return {title=title,rows=rows}
 end
end
local function missions(s,w,name,current)
 return function()
  local rows={}
  for _,m in ipairs(L.missions(s,w,name)) do
   local label=m.title..(m.hidden and "" or ": "..(m.done>0 and "Done" or "Not yet"))
   if m.again then
    rows[#rows+1]={kind="page",needs="none",label=label,help=m.what,open=function()
     return {title=m.title,rows={{kind="action",needs="none",label="Play Again",help=m.what,run=function()
      if not current() then return "Expired" end
      -- What was possible when the page was opened may not be any more.
      for _,now in ipairs(L.missions(s,w,name)) do
       if now.id==m.id then return now.again and now.again() or "Not right now." end
      end
     end}}}
    end}
   else rows[#rows+1]=row(label,m.done>0 and not m.id:match("^duo%.") and m.what.." It can be played again when "..name.." has time." or m.what) end
  end
  return {title=name.."'s Unique Missions",rows=rows}
 end
end
local function gifts(s,name)
 return function()
  local rows={}
  for i,g in ipairs(Gifts.recent(s,name)) do
   if i>12 then break end
   local m=math.max(0,(s.data.clock or 0)-g.at)//60
   rows[#rows+1]=row(g.what,m<1 and "Just now." or m<60 and m.." minutes of play ago." or (m//60).." hours of play ago.")
  end
  return {title=name.."'s Recent Rewards",rows=rows}
 end
end
local top={30,75}
function L.person(s,w,name,current)
 return function()
  if not current() then return "Expired" end
  local lv,points=level(s,name),P.pointsFor(s,name)
  local own,acts,outings=L.missions(s,w,name),L.acts(s,name),L.outings(s,name)
  local standing=Trust.standing(s,name)
  local out={title=name,rows={
   row("Trust: Level "..lv..(top[lv] and ", "..points.." of "..top[lv] or ""),L.next[lv]),
   row("Standing: "..standing),
   row("Hung Out: "..times(L.hung(s,name)),"Rides and missions you finished together."),
   {kind="page",needs="none",label="Unique Missions: "..count(own),open=missions(s,w,name,current)},
   {kind="page",needs="none",label="Activities: "..count(acts),help="What "..name.." sent you to do.",open=list(name.."'s Activities",acts)},
   {kind="page",needs="none",label="Places: "..count(outings),help="Where you went together on a ride.",open=list(name.."'s Places",outings)}}}
  if #Gifts.recent(s,name)>0 then out.rows[#out.rows+1]={kind="page",needs="none",label="Recent Rewards",open=gifts(s,name)} end
  return out
 end
end
-- Whoever the player knows, and whoever was there and is gone.
function L.page(s,w,current)
 local rows={}
 for _,name in ipairs(P.names) do
  if P.allowed(s,w,name) or P.pointsFor(s,name)>0 then
   rows[#rows+1]={kind="page",needs="none",label=name..": Level "..level(s,name),help="Standing: "..Trust.standing(s,name),open=L.person(s,w,name,current)}
  end
 end
 if #rows==0 then rows[1]={kind="header",label="Nobody yet"} end
 return {title="The Crew",rows=rows}
end
return L
