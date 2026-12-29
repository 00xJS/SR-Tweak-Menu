-- Who is at the church. Worked out from the save's own story seed and the game's clock: the same
-- visit gives the same people however often it is asked for, and the next one gives others.
-- Two of them usually have something to say to each other, and start the visit doing that.
local P=require("inner_progress")
local R=require("inner_replay")
local Rooms=require("inner_rooms")
local M={minutes=90,most=4}
local weight={Julius=75,Gat=62,Dex=60,Troy=52,Aisha=34,Lin=34}
-- Lin has the Rollerz to look after. She drops in at dawn or at dusk; by day hardly ever.
function M.weight(n,hour)
 if n~="Lin" then return weight[n] end
 return (hour>=5 and hour<8 or hour>=18 and hour<21) and 170 or hour>=8 and hour<18 and 3 or 14
end
M.rooms={armory="armory",planning="planning room",candles="candle room",hall="main hall",graves="behind the church"}
local function eligible(s,w,n)
 if n=="Aisha" and require("inner_social").layingLow(s,w) then return false end
 return P.present(s,w,n) and not require("inner_hospital").away(s,n) and w.control==true and not w.recovering and
  not s.result and w.churchSafe==true and w.absent and w.absent[n]==true
end
M.can=eligible
local function pick(s,key,list)
 local total=0
 for _,v in ipairs(list) do total=total+v[2] end
 if total<=0 then return end
 local n=(R.roll(s,key)+.5)/100*total
 for _,v in ipairs(list) do n=n-v[2];if n<0 then return v[1] end end
 return list[#list][1]
end
-- recent: names that were here last time. o.most: how many can be placed. o.waiting: names with
-- something for the player, who turn up a little more often. o.again: another set of people for the same hours.
-- o.must: somebody who is there whatever the dice say, with nobody else to talk to.
-- Rows: name, slot, place (words), at (a station) or spot ({x,y,z}), scene and with for two who talk.
function M.roster(s,w,minute,recent,o)
 local list,open={},{}
 if type(minute)~="number" or minute<0 or minute%1~=0 then return list end
 o,recent=o or {},recent or {}
 local slot=math.floor(minute/M.minutes)
 local hour=slot*M.minutes//60%24
 local night=hour>=22 or hour<5
 for _,n in ipairs(P.names) do if eligible(s,w,n) then open[n]=true;open[#open+1]=n end end
 local most=math.min(o.most or M.most,#open)
 if most<1 then return list end
 local must=o.must and open[o.must] and o.must or nil
 local key="church/"..slot..(o.again and "/again" or "")
 local size=R.roll(s,key.."/size")
 size=math.min(most,size<40 and 2 or size<78 and 3 or 4)
 local used={}
 local function add(name,row)
  used[name]=true
  row.name,row.slot=name,slot
  list[#list+1]=row
 end
 local function odds(n) return (recent[n] and .3 or 1)*(o.waiting and o.waiting[n] and 1.7 or 1) end
 local stoneTaken=false
 local function alone(n)
  local home=Rooms.people[n].home
  local at=home[1+R.roll(s,key.."/"..n.."/home")%#home]
  -- Where Lin is (inner_late.lua): he waits there once, and is there about every third time after that.
  if n=="Gat" and (o.stone=="wait" or o.stone=="visit" and R.roll(s,key.."/stone")<35) then at="linstone" end
  if o.stone=="visit" and not stoneTaken and n~="Lin" and R.roll(s,key..n.."remember")<18 then at="linstone" end
  if at=="linstone" then if stoneTaken then at=home[1] end;stoneTaken=true end
  add(n,{at=at,place=M.rooms[Rooms.stations[at].room]})
 end
 if must then alone(must) end
 -- Two people in the middle of something.
 if size>=(must and 3 or 2) and R.roll(s,key.."/pair")<72 then
  local scenes={}
  for i,c in ipairs(Rooms.scenes) do
   if open[c[1]] and open[c[2]] and c[1]~=must and c[2]~=must and (not c.night or night) then scenes[#scenes+1]={i,c.w*odds(c[1])*odds(c[2])*((c[1]=="Lin" or c[2]=="Lin") and M.weight("Lin",hour)/34 or 1)} end
  end
  local i=pick(s,key.."/scene",scenes)
  local c=i and Rooms.scenes[i]
  if c then
   local at=c.at[1+R.roll(s,key.."/where")%#c.at]
   local memorial=o.stone=="visit" and not stoneTaken and c[1]=="Gat" and c[2]=="Aisha" and R.roll(s,key.."pairGrave")<28
   if memorial then at="linstone";stoneTaken=true end
   local place=M.rooms[Rooms.stations[at].room]
   for side=1,2 do
    local row={scene=i,side=side,with=c[3-side],place=place}
    if c.first and not memorial then row.spot=c.first[side]
    elseif side==c.host then row.at=at
    else row.spot=Rooms.stations[at].visitor end
    add(c[side],row)
   end
  end
 end
 while #list<size do
  local rest={}
  for _,n in ipairs(open) do if not used[n] then rest[#rest+1]={n,M.weight(n,hour)*odds(n)} end end
  local n=pick(s,key.."/"..#list,rest)
  if not n then break end
  alone(n)
 end
 return list
end
function M.page(s,world,current)
 local w=setmetatable({churchSafe=true,absent={}},{__index=world})
 for _,n in ipairs(P.names) do w.absent[n]=true end
 local page={rows={}}
 local function build()
  local rows={}
  page.rows=rows
  local minute=s.demoMinute or 0
  page.title="Church demo | Visit "..(minute/M.minutes+1)
  local function add(label,fn)
   rows[#rows+1]={label=label,needs="none",kind="action",run=function()
    if not current() or rows~=page.rows or (s.demoMinute or 0)~=minute or s.phase~="idle" then return "Expired visit" end
    local answer=fn()
    build()
    return answer
   end}
  end
  for _,v in ipairs(M.roster(s,w,minute)) do
   local n=v.name
   local function valid()
    return current() and minute==(s.demoMinute or 0) and eligible(s,w,n)
   end
   rows[#rows+1]={label=n.." / "..v.place,kind="page",needs="none",open=function()
    if rows~=page.rows or not valid() or s.phase~="idle" then return "Unavailable" end
    return require("inner_contacts").page(s,w,valid,n)
   end}
  end
  if #rows==0 then add("Quiet right now",function() return "Nobody here" end) end
  add("Advance 90 simulated minutes",function() s.demoMinute=minute+M.minutes;page.focus=1 end)
 end
 build()
 return page
end
return M
