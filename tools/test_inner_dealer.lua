package.path="SRTweakMenu/?.lua;"..package.path
local W=require("inner_theft_field")
local Task=require("inner_task_field")
local health={[17]=100,[18]=100}
wml={read_f32=function(address) return health[address] end}
local owner=2
local posted,attacks=0,0
Task.post=function(group,ctx,player,team,spots,count)
 assert(team==2 and count==2 and #spots==12)
 posted=posted+1
 group.crowd={17,18}
end
local f={G={P={HEALTH=0}},F={},voxel={left={}},jobs={left={},
 owner=function() return owner end,
 object=function(_,handle) return health[handle] and handle end,
 attack=function() attacks=attacks+1 end}}
local w=W.new(f)
local s={api={random=function() return .7 end}}
local j={dealer=1}
local car={handle=42,at={0,0,0}}
w.car=car
assert(not w:dealership({},1,s,car,j,{30,0,0},false,1,2))
assert(posted==1 and attacks==0)
health[17]=65
assert(w:dealership({},1,s,car,j,{30,0,0},false,1,2))
assert(posted==1 and attacks==2)
health[17]=0
assert(w:dealership({},1,s,car,j,{30,0,0},true,4,2))
assert(attacks==3)
w:leave()
assert(#f.jobs.left==2 and #f.voxel.left==1)
w:leave()
assert(#f.jobs.left==2)
owner="ours"
car={handle=43,at={0,0,0}}
assert(not w:dealership({},1,s,car,j,{30,0,0},false,1,2))
assert(posted==1,"most Saints lots do not get rival guards")
s.api.random=function() return .05 end
car={handle=44,at={0,0,0}}
w:dealership({},1,s,car,j,{30,0,0},false,1,2)
assert(posted==2 and car.guards.team==2)
print("dealership guard lifecycle OK")
