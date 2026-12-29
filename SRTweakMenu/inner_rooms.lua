-- Where everybody belongs at the church, and what they do there. Places are read from the level's
-- own objects and checked again with the game's collision before anybody is put on one.
-- yaw: the way they face (forward is sin, cos in x and z). visitor: where a second person stands.
-- A look is what they do for a while: hold (a state kept up), acts (moves played now and then).
local M={}
-- The door of the main hall, and the middle of the building, for distances.
M.church={-752,-2.05,83}
M.far=170      -- metres from it before anybody is taken back
M.near=115     -- and before anybody is put there
local IN,OUT,HALL=.475,-2.667,2.045      -- into the armory, back out of it, from the altar to the front door
local ALTAR=-1.097

-- Moves by a short name. state: held for a moment. act: played once. time in seconds.
M.moves={
 -- (the states "talking yes", "talking dunno" and so on are in the clip lists, but the game knows none of them by name)
 -- plain: played instead when the game does not know the first one. Its log says so for all five that have it here.
 yes={act="talk move A",time=3.6,plain="respect"},dunno={act="talk move C",time=3.6,plain="low"},dis={act="talk disrespect",time=2.7},
 long={act="talk move B",time=3.6,plain="firm"},respect={act="talk with respect",time=4.9},firm={act="talk confrontational",time=3.8},
 low={act="talk submissive",time=3.6},yell={act="talk yell",time=3.6},wave={act="react Wave",time=2.8},
 nice={act="compliment",time=3.4},finger={act="flip off",time=2.6},sign={act="interaction gang sign stand 1",time=3},
 cough={act="stand Cough",time=2.5},drink={act="drink action",time=3.8},smoke={act="smoke action",time=10.6},
 up={act="trans Lean to Stand",time=3},laugh={act="react Laugh",time=3,plain="nice"},point={act="react Point",time=2.6,plain="firm"},
 idle0={act="idle",time=6},
 idle1={act="idle variant 1",time=6},idle2={act="idle variant 2",time=6},idle3={act="idle variant 3",time=7},
 idle4={act="idle variant 4",time=7},idle5={act="idle variant 5",time=7},idle6={act="idle variant 6",time=7},
 idle7={act="idle variant 7",time=7},
 -- Hers alone, and only while the game has these clips in memory. Without them she uses the ones above.
 showcase={act="idle showcase",time=7,set="PFL1",file="pfl1_bs_sd_idle_shc",plain="idle3"},
 nails={act="idle looknails",time=7,set="PFL1",file="pfl1_bs_sd_idle_lan",plain="idle5"},
 twirl={act="idle twirl hair",time=7,set="PFL1",file="pfl1_bs_sd_idle_twh",plain="idle6"},
 her3={act="idle variant 3",time=7,set="PFL1",file="pfl1_bs_sd_idle_d",plain="idle3"},
 her5={act="idle variant 5",time=7,set="PFL1",file="pfl1_bs_sd_idle_f",plain="idle5"},
 her6={act="idle variant 6",time=7,set="PFL1",file="pfl1_bs_sd_idle_g",plain="idle6"},
 her8={act="idle variant 8",time=7,set="PFL1",file="pfl1_bs_sd_idle_f",plain="idle2"}
}
-- Two names, one clip (GML1.xtbl): whoever looks at them sees the same move twice.
M.clips={["idle variant 1"]="hap",["idle variant 2"]="hap",["idle variant 3"]="e",["idle variant 4"]="e",["idle variant 5"]="f",
 ["idle variant 6"]="g",["idle variant 7"]="g",["compliment"]="wrs",["talk with respect"]="wrs",["flip off"]="drs",
 ["talking disrespect"]="drs",["talk disrespect"]="drs"}
-- How somebody talks, by mood: the speaker's moves, and the listener's now and then.
M.talk={
 warm={{"respect","long","yes","dunno"},{"yes","dunno","low"}},
 joke={{"long","dunno","respect","laugh","point"},{"laugh","yes","dunno","dis"}},
 friction={{"firm","dis","yell","long","point"},{"dis","dunno","low","firm"}},
 business={{"long","respect","firm","dunno"},{"yes","low","dunno"}}}
-- The game has four ways to stand. false is the plain one.
M.stands={false,"stand b","stand c","stand d"}
local plain={"idle0","idle1","idle3","idle5","idle6"}
local her={"showcase","nails","twirl","her3","her5","her6"}
local drink={hold="forty drinking",acts={"drink"},every={18,34},prop=true}
local smoke={hold="blunt smoking",acts={"smoke"},every={20,38},prop=true}
local think={hold="stand b",acts=plain,every={24,45}}
local stand={acts=plain,every={18,36}}
M.looks={drink=drink,smoke=smoke,think=think,stand=stand,
 lean={hold="Lean",acts={},every={30,60},lean=true},
 kneel={hold="crouch",acts={},every={40,80}},
 phone={hold="cell stand",acts={},every={30,60},prop=true},
 armed={acts=plain,every={16,32},armed=true},
 pretty={acts=her,every={16,32},own=true}}
-- A lean needs something solid on their right at chest height. from: where to feel for it, and yaws to
-- try. Whoever cannot find it stands instead.
M.stations={
 -- put: they are put down over there and walk the rest. The floor at the case is not solid yet when the building has just loaded.
 guncase={put="gunrug",room="armory",x=-759.04,y=-2.05,z=92.42,yaw=IN,visitor={-758.35,-2.05,93.7},looks={armed=1}},
 gunrug={room="armory",x=-756.88,y=-2.05,z=94.43,yaw=OUT,looks={stand=2,smoke=1}},
 window={room="armory",x=-754.3,y=-2.05,z=97.2,yaw=OUT,visitor={-754.92,-2.05,96},looks={pretty=1}},
 herrug={room="armory",x=-755.82,y=-2.05,z=95.18,yaw=ALTAR,looks={pretty=1}},
 dexdesk={room="planning",x=-765.06,y=-2.04,z=75.06,yaw=OUT,visitor={-765.68,-2.04,73.86},looks={drink=4,stand=2,phone=1}},
 dexmap={room="planning",x=-763.2,y=-2.04,z=74,yaw=HALL,visitor={-764.45,-2.04,73.55},looks={think=3,smoke=1}},
 dexrug={room="planning",x=-766.4,y=-2.04,z=73,yaw=IN,looks={smoke=2,stand=1}},
 doorway={room="candles",x=-773.65,y=-2.05,z=86.54,yaw=HALL,looks={lean=1},
  lean={{-773.65,86.54},{-770.92,92.15},{-772.05,80.8}},away={-772.5,89.32},instead="candles"},
 candles={room="candles",x=-771.3,y=-2.03,z=88.8,yaw=ALTAR,visitor={-771.5,-2.03,87.7},looks={think=2,stand=2,smoke=1}},
 hercandles={room="candles",x=-771.3,y=-2.03,z=88.8,yaw=ALTAR,visitor={-771.5,-2.03,87.7},looks={pretty=1}},
 pulpit={room="hall",x=-757.15,y=-2.07,z=82.0,yaw=HALL,visitor={-756.05,-2.07,81.4},looks={smoke=3,stand=2}},
 altar={room="hall",x=-761.39,y=-1.98,z=83.37,yaw=ALTAR,looks={think=1,stand=1}},
 pews={room="hall",x=-744.15,y=-2.08,z=76.98,yaw=ALTAR,visitor={-745.26,-2.08,77.55},looks={smoke=1,stand=1}},
 aisle={room="hall",x=-752.95,y=-2.07,z=75.74,yaw=IN,looks={stand=2,phone=1}},
 side={room="hall",x=-752.93,y=-2.08,z=86.66,yaw=OUT,visitor={-753.5,-2.08,85.55},looks={stand=1,think=1}},
 armdoor={room="hall",x=-747.54,y=-2.05,z=88.54,yaw=OUT,looks={stand=2,smoke=1}},
 steps={room="hall",x=-763.19,y=-1.95,z=79.9,yaw=HALL,looks={think=1,stand=1}},
 -- Behind the church: a smoke, or somewhere quiet. Lin comes out here from the hall now and then.
 tree={room="graves",out=true,x=-733.6,y=-3.86,z=98.7,yaw=HALL,looks={lean=1},trunk={-733.96,97.91},instead="graves"},
 graves={room="graves",out=true,x=-734.86,y=-3.86,z=103.28,yaw=OUT,visitor={-735.42,-3.86,102.19},looks={smoke=3,stand=1}},
 path={room="graves",out=true,x=-738.06,y=-3.86,z=96.29,yaw=HALL,visitor={-737.0,-3.86,95.75},looks={smoke=2,phone=1,stand=1}},
 -- Hers, after "No Time to Mourn" (inner_late.lua). Only Gat stands here.
 linstone={room="graves",out=true,x=-731.65,y=-3.85,z=112.65,yaw=OUT,visitor={-730.35,-3.85,111.5},looks={kneel=3,smoke=2,stand=1}},
 gravewall={room="graves",out=true,x=-737.28,y=-3.86,z=99.94,yaw=HALL,visitor={-736.21,-3.86,99.39},looks={smoke=1,stand=1}},
 car={room="graves",out=true,x=-720.45,y=-3.86,z=90.8,yaw=OUT,looks={smoke=2,stand=1},car=true}
}
-- Where they only pass the time: they turn their back to a wall and look at the room (inner_visit.lua, outlook).
M.idle={gunrug=true,dexrug=true,side=true,armdoor=true,aisle=true,pews=true,graves=true,path=true,gravewall=true,car=true}
-- home first. after a stay they pick one of the others, by weight. stay in seconds.
M.people={
 Julius={home={"doorway","candles"},also={candles=3,doorway=3,steps=1,side=1},stay={80,170}},
 Gat={home={"guncase"},also={guncase=5,gunrug=2,armdoor=1},stay={90,200},weapons={"ak47","m16","pump_action_shotgun","spas12",
  "desert_eagle_gold","desert eagle","mac10","tec9","sniper_rifle","rpg_launcher","baseball_bat","magnum"}},
 Dex={home={"dexdesk","dexmap"},also={dexdesk=4,dexmap=3,dexrug=2,steps=1},stay={80,180}},
 Troy={home={"side","path","aisle"},also={path=3,gravewall=2,aisle=1,side=3,armdoor=1},stay={60,140}},
 Aisha={home={"window"},also={window=4,herrug=1,hercandles=1},stay={80,170}},
 Lin={home={"side","pews"},also={side=4,pews=4,aisle=3,altar=2,armdoor=2,graves=1,path=1,tree=1,car=1},stay={80,180}}
}
-- Two people with something to say to each other. first: where both stand. host: the one who stays at
-- one of these places while the other comes over. w: how often it is the way a visit starts.
M.scenes={
 {"Gat","Aisha",w=30,first={{-756.88,-2.05,94.43},{-755.82,-2.05,95.18}},host=1,at={"guncase"}},
 {"Lin","Troy",w=22,smoke=true,host=1,at={"side","path","gravewall","graves"}},
 {"Julius","Dex",w=17,host=2,at={"dexdesk","dexmap"}},
 {"Julius","Gat",w=15,host=2,at={"guncase"}},
 {"Julius","Troy",w=13,host=2,at={"path","side"}},
 {"Julius","Aisha",w=8,host=2,at={"window","hercandles"}},
 {"Julius","Lin",w=6,host=2,at={"pews","side"}},
 {"Dex","Gat",w=14,host=1,at={"dexdesk","dexmap"}},
 {"Dex","Troy",w=14,host=2,at={"side","gravewall"}},
 {"Gat","Troy",w=8,host=1,at={"guncase"}},
 {"Gat","Lin",w=7,host=2,at={"pews","side","path"}},
 {"Dex","Aisha",w=5,host=2,at={"window"}},
 {"Aisha","Lin",w=4,host=1,at={"window"},night=true},
 {"Aisha","Troy",w=4,host=1,at={"window"}},
 {"Dex","Lin",w=5,host=2,at={"pews","side"}}
}
-- Every state and every action used here, so that one is never asked for as the other.
M.states,M.acts={},{}
for _,m in pairs(M.moves) do if m.state then M.states[m.state]=true else M.acts[m.act]=true end end
for _,l in pairs(M.looks) do if l.hold then M.states[l.hold]=true end end
for _,name in ipairs(M.stands) do if name then M.states[name]=true end end
function M.scene(a,b)
 for i,c in ipairs(M.scenes) do
  if c[1]==a and c[2]==b or c[1]==b and c[2]==a then return c,i end
 end
end
function M.weighted(list,random)
 local total,names=0,{}
 for k,v in pairs(list) do total=total+v;names[#names+1]=k end
 table.sort(names)
 local n=random()*total
 for _,k in ipairs(names) do n=n-list[k];if n<0 then return k end end
 return names[#names]
end
return M
