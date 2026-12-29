-- Own words after a mission, turf wars on a ride, how the player is addressed, first words with variations.
package.path="SRTweakMenu/?.lua;"..package.path
wml=wml or {log=function() end}
local seen,n={},0
local function clean(t,who) n=n+1;assert(#t<=100 and not t:find("[^ -~]") and t:find("[%.%?!]$") and not seen[t],who..": "..t);assert(not t:find("Boss") and not t:find("on your map") and not (who=="Gat" and t:find("Aisha")),t);seen[t]=true end
for id,row in pairs(require("inner_backup_words")) do assert(id~="wr06" and id~="wr07" and id~="wr08");for who,t in pairs(row) do clean(t,who);assert(not (id:find("^wr0") and who=="Lin"),"Lin is in it") end end
local I=require("inner_introductions")
for _,g in ipairs({I.texts,I.first}) do for who,l in pairs(g) do assert(#l==3);for _,t in ipairs(l) do clean(t,who) end end end
local T=require("inner_town")
for who,l in pairs(T.wars) do assert(#l==3);for _,t in ipairs(l) do clean(t,who) end end
local A=require("inner_address")
for a,b in pairs({["Damn, son. You make me proud."]="Damn, playa. You make me proud.",["Not now, man."]="Not now.",["Later, man. Go."]="Later. Go.",["That son of a bitch, huh?"]="That son of a bitch, huh?",["Hey, man. Good timing."]="Hey, girl. Good timing."}) do
 assert(A.fix(a,true)==b,A.fix(a,true));assert(A.fix(a,false)==a) end
local h={{who="Playa",text="Not now, man."},{who="Dex",text="Not now, man."}}
A.history({data={history=h}},{female=true});assert(h[1].text=="Not now, man." and h[2].text=="Not now.")
local flag=0
wml.read_u8=function(a) return a==1084 and flag or 0 end
local t=T.new({call=function() return 1000 end,pointer_ok=function() return true end,floats=function() return 0 end},{run=function(_,_,f) return f() end})
t:look(0,{0,0,0},9);assert(t.war==false);flag=0x80;t:look(0,{0,0,0},9);assert(t.war==true)
local L={};assert(not T.fight({},{war=false},"Dex",L) and not L.war)
local C=require("inner_call")
local old={who="Gat",text="Later, man."}
local call=setmetatable({s={data={history={old}}},w={female=true},name="Troy"},C)
assert(call:say("hello","Hey, man. Good timing.")=="Hey, girl. Good timing.")
assert(call:write("Playa","reply","Later, man.")=="Later, man.")
assert(A.fix("Hey, manager!",true)=="Hey, manager!")
for i=1,6 do table.insert(call.s.data.history,{who="Dex",text="Later, man."}) end
A.history(call.s,call.w,4)
assert(old.text=="Later, man." and call.s.data.history[4].text=="Later.")
t.guard.run=function() end;t:look(0,{0,0,0},99);assert(not t.war)
for who in pairs(I.first) do
 local s={data={},api={random=function() return .999 end}}
 local w={intro={[who]=true}}
 assert(I.greet(s,w,who)==I.first[who][3] and not I.greet(s,w,who))
end
print("open leads: "..n.." lines OK")
