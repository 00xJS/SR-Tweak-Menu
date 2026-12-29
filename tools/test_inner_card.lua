-- The message card: one message at a time, wrapped, timed, and quiet while the game is busy.
package.path="SRTweakMenu/?.lua;"..package.path
wml=wml or {log=function() end,setting=function(_,d) return d end}
local Card=require("inner_card")
local checks=0
local function test(name,fn) checks=checks+1;local ok,e=pcall(fn);if not ok then error(name..": "..tostring(e),0) end end
local function measure(_,s) return #s*14 end
local function words(ops)
 local out={}
 for _,o in ipairs(ops or {}) do if o.text then out[#out+1]=o.text end end
 return out
end
local function shows(c,text)
 local all=table.concat(words(c:ops(measure))," ")
 return all:find(text,1,true)~=nil
end
test("nothing is drawn with no message",function() assert(Card.new():ops(measure)==nil) end)
test("a message shows its sender and words",function()
 local c=Card.new();c:push("Lin","Truck's in.");c:tick(.1,false)
 assert(shows(c,"Truck's in.") and c:now().who=="Lin")
end)
test("a message leaves after its reading time",function()
 local c=Card.new();c:push("Lin","Truck's in.")
 for _=1,40 do c:tick(.1,false) end
 assert(c:ops(measure),"gone before four seconds")
 for _=1,80 do c:tick(.1,false) end
 assert(c:ops(measure)==nil,"still up after twelve seconds")
end)
test("longer messages stay longer",function()
 assert(Card.seconds(("word "):rep(19))>Card.seconds("Hey.")+2)
end)
test("nothing shows or runs down while busy",function()
 local c=Card.new();c:push("Lin","Hey.");c:tick(.1,false)
 for _=1,500 do c:tick(.1,true);assert(c:ops(measure)==nil) end
 c:tick(.1,false);assert(shows(c,"Hey."))
end)
test("messages wait their turn in order",function()
 local c=Card.new();c:push("Lin","First.");c:push("Dex","Second.");c:tick(.1,false)
 assert(shows(c,"First.") and not shows(c,"Second."))
 for _=1,120 do c:tick(.1,false);if shows(c,"Second.") then return end end
 error("second never came")
end)
test("a flood keeps the newest and stays small",function()
 local c=Card.new();for i=1,50 do c:push("Lin","m"..i.."!") end
 local seen={}
 for _=1,2000 do c:tick(.1,false);local n=c:now();if n then seen[n.text]=true end end
 local n=0;for _ in pairs(seen) do n=n+1 end
 assert(n<=Card.waiting+1 and seen["m50!"])
end)
test("clear drops everything",function()
 local c=Card.new();c:push("Lin","a b");c:push("Lin","c d");c:tick(.1,false);c:clear();c:tick(.1,false)
 assert(not c:now() and not c:ops(measure))
end)
test("a broken clock never sticks a card",function()
 local c=Card.new();c:push("Lin","Hey.")
 for _,dt in ipairs({0/0,-5,math.huge}) do c:tick(dt,false) end
 assert(shows(c,"Hey."));for _=1,120 do c:tick(.1,false) end;assert(not c:now())
end)
test("every line in the script fits inside the card",function()
 local count=0
 local function each(t,seen)
  if seen[t] then return end;seen[t]=true
  for _,v in pairs(t) do
   if type(v)=="table" then each(v,seen)
   elseif type(v)=="string" and v:find(" ") then
    count=count+1
    assert(not v:find("[^ -~]"),"the font has no such letter: "..v)
    local c=Card.new();c:push("Julius",v);c:tick(.1,false)
    local lines,box=0,nil
    for _,o in ipairs(c:ops(measure)) do if o.box then box=o end end
    for _,o in ipairs(c:ops(measure)) do
     if o.text then
      lines=lines+1
      assert(o.x>=box.x and o.x+measure(o.font,o.text)*o.size<=box.x+box.w,"too wide: "..v)
      assert(o.y+44*o.size<=box.y+box.h+6,"too low: "..v)
     end
    end
    assert(lines>=2 and lines<=4,lines.." lines: "..v)
   end
  end
 end
 for _,m in ipairs({"talks","ride_words","hospital","spots","calls","extra","playa","moments","failures","exits","recovery","favors","reminders","roots",
  "tips","stories","dialogue","variants","style_lines","words_julius","words_gat","words_dex","words_troy","words_aisha","words_lin","replay"}) do
  local t=require("inner_"..m);if type(t)=="table" then each(t,{}) end
 end
 assert(count>3000,"only "..count)
end)
test("the card is a small part of the drawing budget",function()
 local c=Card.new();c:push("Lin",("word "):rep(19));c:tick(.1,false)
 assert(#c:ops(measure)<=8)
end)
test("words are as bright as the mod's other prompts",function()
 local c=Card.new();c:push("Lin","Hey.");c:tick(.1,false)
 for _,o in ipairs(c:ops(measure)) do if o.text then assert(o.colour[1]>=205 and o.colour[4]==255) end end
end)
print("inner card OK: "..checks)
