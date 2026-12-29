-- What they say on the way out of the church and to the Saints who hang around there: length, letters, no line twice,
-- nothing that sounds like somebody else, and every kind of line for every one of the six.
package.path="SRTweakMenu/?.lua;"..package.path
local P=require("inner_progress")
local O=require("inner_orders")
local other=""
for _,f in ipairs({"inner_walkin","inner_banter","inner_talks","inner_call_words","inner_ride_words","inner_words_julius","inner_words_gat","inner_words_dex","inner_words_troy","inner_words_aisha","inner_words_lin","inner_brief_words"}) do
 local h=assert(io.open("SRTweakMenu/"..f..".lua","rb"));other=other..h:read("a");h:close()
end
local seen,n={},0
local function line(name,t,most)
 local at=name..": "..tostring(t)
 assert(type(t)=="string" and #t<=(most or 100) and not t:find("[^ -~]") and t:find("[%.%?!]$"),at)
 assert(not seen[t],"twice: "..at);seen[t]=true;n=n+1
 if #t>=16 then assert(not other:find(t,1,true),"in another file: "..at) end
 if name=="Gat" then assert(not t:find("Aisha") and not t:find("Eesh"),at) end
 if name=="Julius" then assert(not t:find("ing%f[%A]") or t:find("thing"),at) end
 assert(not t:find("[Bb]oss") and not t:find("%f[%w]Lin%f[%W]") and not t:find("%f[%w]Ben%f[%W]") and not t:find("kiddo"),at)
 assert(not t:find("Roller") and not t:find("Carnales") and not t:find("Vice King"),"fits every part of the story: "..at)
end
for _,name in ipairs(P.names) do
 for _,kind in ipairs({"work","free"}) do
  for tier=1,2 do assert(#O.leaving[name][kind][tier]>=3,name);for _,t in ipairs(O.leaving[name][kind][tier]) do line(name,t) end end
 end
 for tier=1,2 do assert(#O.no[name][tier]>=2);for _,t in ipairs(O.no[name][tier]) do line(name,t) end end
 assert(#O.orders[name]>=5,name)
 for _,o in ipairs(O.orders[name]) do assert(#o==3);line(name,o[1]);line("Saint",o[2],60);line(name,o[3]) end
end
-- And the one who says them takes them in turn, for how close the two are.
local W=require("inner_words").new(function() return .5 end)
local level=1
local s={id="x",data={storySeed=5,history={}},level=function() return level end}
W:now(s,{})
local a,b=W:leaving("Troy","work"),W:leaving("Troy","work");assert(a and b and a~=b)
level=4;local c=W:leaving("Troy","free");local ok;for _,t in ipairs(O.leaving.Troy.free[2]) do ok=ok or t==c end;assert(ok)
local o=W:orders("Dex");assert(#o==3 and o[1][1]==1 and o[2][1]==2 and o[3][1]==1 and W:orders("Dex")[1][2]~=o[1][2])
assert(W:refuse("Gat"))
print("ok  "..n.." lines on the way out and to the Saints")
