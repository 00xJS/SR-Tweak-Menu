-- Stock activation/return markers, and contacts from chopshop_* and hijacking_* cutscene casts.
local M={}
M.drops={
 {"vk_chop01_start","the Downtown chop shop","Samson",29.6,21,-1295.2},
 {"wr_chop01_start","the Chinatown chop shop","Dennis",277.2,-4,321.3},
 {"lc_hijack01_$return","the airport lockup","Ralph",589.8,-2.9,1371.3},
 {"vk_hijack01_$return","the High End lockup","Sam",184,17.7,-1548.7},
 {"wr_hijack01_$return","the truck yard","Phil",-157.5,-3.6,369.9}}
M.lots={
 {name="at the Arena dealership",at={755.6,-3.9,-172.5,0},more={}},
 {name="at the dealership in the suburbs",at={475.7,22.3,-1776.5,0},more={}},
 {name="at the Museum dealership",at={-641.7,26.9,-1373.7,0},more={}}}
local function dice(s) return math.min(.9999,(s.api.random or math.random)()) end
function M.plan(s,j)
 if j.variant then return end
 if j.kind=="jim" and dice(s)<.3 then
  j.dealer=1+math.floor(dice(s)*3)
  j.car,j.model="Fer de Lance","car_2dr_exoticsports02"
 end
 if dice(s)<.6 then j.delivery=1+math.floor(dice(s)*#M.drops) end
end
function M.distance(j,at,field)
 local d=M.drops[j.delivery]
 if d then return math.sqrt((d[4]-at[1])^2+(d[6]-at[3])^2),math.abs(at[2]-d[5]) end
 local best,dy=math.huge
 for _,v in ipairs(field.shopAt or {}) do
  if v[2]==field.rimJobs then
   local dist=math.sqrt((v[1][1]-at[1])^2+(v[1][3]-at[3])^2)
   if dist<best then best,dy=dist,math.abs(v[1][2]-at[2]) end
  end
 end
 return best,dy
end
function M.begin(s,owner,former)
 local team=owner
 if team=="ours" then team=dice(s)<.8 and 4 or former end
 if team~=0 and team~=1 and team~=2 and team~=4 then return end
 return {team=team,delay=10+math.floor(dice(s)*21)}
end
-- Only release our own raise while it still matches. Never clear another faction.
function M.update(r,dt,d,stars)
 if not r or r.over then return end
 if r.base and stars~=3 then r.over=true;return end
 if d<=91.44 then r.over=true;if r.base then return r.base end;return end
 if r.base then return end
 r.delay=r.delay-dt
 if r.delay<=0 then
  if stars<0 or stars>=3 then r.over=true;return end
  r.base=stars
  return 3
 end
end
function M.drive(self,ctx,p,s,w,v,dt,d,inside,origin,former,guardTeam)
 local F=self.F
 if not F.set_notoriety or not self.field.jobs.owner then return end
 if inside and not v.started then
  v.started=true
  v.pursuit=M.begin(s,guardTeam or self.field.jobs:owner(ctx,origin),former)
 end
 local r=v.pursuit
 if not r or r.over then return end
 local stars=wml.read_u32(p+self.G.P.NOTORIETY+24*r.team)
 local target=M.update(r,dt,d,stars)
 if target then
  F.set_notoriety(ctx,p,r.team,target)
  if target==3 and r.team==4 and require("inner_progress").allowed(s,w,"Troy") and dice(s)<.4 then
   local later=w.lc03=="complete" or w.vk04a=="complete"
   local words=later and {"Dispatch has the color. Change it.","Leave that car. They've got the plates.","I heard the call go out. Don't ask me how.","I bought you a little time. Don't ask me to do it twice."}
    or {"Police are looking for a car like that.","I'd stay off the main drag in that thing.","A buddy heard your description on his scanner.","Tell me that wasn't you I just heard about."}
   require("inner_rides").mail(s,"Troy","theft.radio",words[s:level("Troy")],0)
  end
 end
end
return M
