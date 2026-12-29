-- The box for what the player can say (inner_choice.lua): how it is laid out by the game's own letters,
-- and what its buttons do.
package.path="SRTweakMenu/?.lua;"..package.path
local mem={}
wml=setmetatable({read_u8=function() return 0 end,read_u16=function() return 0 end,read_u32=function() return 0 end,read_f32=function() return 0 end,
 hook=function() return true end,setting=function(_,v) return v end,log=function() end},{__index=function() return function() end end})
local measure=require("inner_widths")
local C=require("inner_choice")
local checks=0
-- Each with the chrome corners and with the game's own frame, which is there if they are not.
local function test(name,fn)
 checks=checks+1
 for _,trim in ipairs({true,false}) do
  C.trim=trim
  local ok,e=pcall(fn);if not ok then error(name..(trim and " (chrome): " or " (the game's frame): ")..tostring(e),0) end
 end
end
local function box(rows,o)
 local v={name="Aisha",rows=rows,cursor=1,select=C.buttons("A","xbox"),leave=C.buttons("B","xbox")}
 for k,x in pairs(o or {}) do v[k]=x end
 return C.draw(v,measure)
end
local function bounds(ops)
 local a,b,c,d=1e9,1e9,-1e9,-1e9
 for _,o in ipairs(ops) do
  local w=o.trim and 22 or o.lily and 86 or o.fleur and 42 or o.w or measure(o.font,o.text)*o.size
  local h=o.trim and 22 or o.lily and 32 or o.fleur and 42 or o.h or 24*o.size
  a,b,c,d=math.min(a,o.x),math.min(b,o.y),math.max(c,o.x+w),math.max(d,o.y+h)
 end
 return a,b,c,d
end
local function strips(ops) return ops.rows end
-- Every letter lies inside the frame.
local function s0(ops,f)
 for _,o in ipairs(ops) do if o.text and not o.trim and not o.lily and not o.fleur and (o.x<f.x+12 or o.x+measure(o.font,o.text)*o.size>f.x+f.w-12 or o.y<f.y+8 or o.y+24*o.size>f.y+f.h-6) then return false end end
 return true
end
local function bar(ops) return ops.bar end
-- Everything anybody can be answered with.
local all={}
for _,n in ipairs({"gat","dex","julius","troy","aisha","lin"}) do
 for _,r in ipairs(require("inner_words_"..n).asks) do for l=1,4 do all[#all+1]={{label=r.say[1][l]},{label=r.say[2][l]},{label=r.say[3][l]},{label="Stay Quiet"}} end end
end
test("every set of answers stays inside its strips and the middle of the screen",function()
 assert(#all>100)
 for _,rows in ipairs(all) do
  for _,o in ipairs({{},{keys=true,cursor=false},{left=.5,cursor=4}}) do
   local ops=box(rows,o)
   local a,b,c,d=bounds(ops)
   assert(a>=290 and c<=990 and b>=440 and d<=632,rows[1].label.." "..a.." "..b.." "..c.." "..d)
   assert(math.abs((a+c)/2-640)<=8)
   local f=ops.box
   assert(f.x>=250 and f.x+f.w<=1030 and f.y+f.h<=632 and s0(ops,f),"out of the frame")
   local s=strips(ops)
   assert(#s==4)
   for i,q in ipairs(s) do
    assert(q.w==s[1].w and q.x==s[1].x and (i==1 or q.y==s[i-1].y+s[i-1].h+C.gap))
    assert(q.x%2==0 and q.w%2==0)
   end
   for _,t in ipairs(ops) do if t.text and not t.trim and t.x>=s[1].x then assert(t.x+measure(t.font,t.text)*t.size<=s[1].x+s[1].w-6,"leaves the strip: "..t.text) end end
  end
 end
end)
test("one row is picked, black on the gold bar",function()
 local ops=box(all[1],{cursor=2})
 local s=strips(ops)
 local b=bar(ops);assert(b.x==s[2].x and b.y==s[2].y and b.w==s[2].w and b.h==s[2].h)
 for _,t in ipairs(ops) do if t.text and t.x>=s[1].x then assert((t.colour[1]==0)==(t.y>s[2].y and t.y<s[2].y+s[2].h),t.text) end end
end)
test("what a row does is said in front of it",function()
 local ops=box({{label="You driving?",does="ride"},{label="Need anything?",does="favor"},{label="What's on your mind?"},{label="Leave It There",does="leave"}},{cursor=4})
 local seen={}
 for _,o in ipairs(ops) do seen[o.text or o.image]=o end
 assert(seen["[Ride]"].colour[1]==255 and seen["[Work]"] and seen["What's on your mind?"] and seen[" You driving?"])
 assert(seen.act_ico_demoderby and seen.hud_health_ico_saints and seen.ui_menu_arrow_left)
end)
test("a long list scrolls and keeps its width",function()
 local rows={} for i=1,12 do rows[i]={label=("word "):rep(i)..i} end
 local c=C.new()
 local w
 for i=1,12 do
  local ops=c:ops("Dex",rows,nil,.1,{device="xbox"},measure)
  local s=strips(ops)
  assert(#s==5 and s[i<=5 and i or 5].on)
  w=w or s[1].w;assert(s[1].w==w)
  c:pad(0);c:pad(2);assert(c:step(12)=="move")
 end
 assert(c.cursor==1);c:follow(12);assert(c.first==1)
 c:pad(0);c:pad(1);c:step(12);assert(c.cursor==12 and c.first==8)
end)
test("the prompt is the same box with one row",function()
 local ops=C.prompt("Julius","RB + LEFT","xbox",false,measure)
 local seen={} for _,o in ipairs(ops) do seen[o.text or o.image]=o end
 assert(seen.JULIUS and seen.Talk and seen.control_rb and seen.control_dpad_left and #strips(ops)==1 and not seen.ui_menu_ornate_0 and not (seen.d and seen.d.lily))
 local a,b,c,d=bounds(ops);assert(b>=570 and d<=632)
end)
test("the buttons go by the pad in hand",function()
 assert(C.buttons("A","xbox")[1].image=="a_button" and C.buttons("A","playstation",true)[1].sign==string.char(242))
 assert(C.buttons("A","playstation",false)[1].key=="CROSS" and C.buttons("R1 + LEFT","playstation")[2].image=="control_dpad_left")
 assert(C.buttons("G","keys")[1].key=="G")
end)
test("on foot A answers and B leaves, and the game sees neither",function()
 local c=C.new()
 c:pad(0x1000);c.up=true
 assert(c:pad(0x1000)&0x1000~=0 and not c:step(4),"held since before the box came up")
 c:pad(0);c:pad(0x1000);local what,i=c:step(4);assert(what=="pick" and i==1)
 c:hide();assert(c:pad(0x1000)==0x1000 and c:pad(0)==0 and c:pad(0x1000)==0)
 c.up=true;c:pad(0);c:pad(0x2000);assert(c:step(4)=="back")
 -- At the wheel A is the gas. It never answers, and the game keeps it. Right on the D-pad does.
 local d=C.new(true);d.up=true
 d:pad(0);assert(d:pad(0x1000)&0x1000==0 and not d:step(4),"A is the gas")
 assert(d:pad(0x2000)&0x2000==0 and not d:step(4));d:pad(0x1000);d:pad(0x1002);assert(d:step(4)=="move","with the gas held")
 d:pad(0x1000);d:pad(0x1008);local w,k=d:step(4);assert(w=="pick" and k==2)
 c:pad(0);c:pad(0x200);c:pad(0x204);c:pad(0x201);assert(not c:step(4),"a shortcut with a shoulder button")
 c:pad(0);c:pad(3);assert(not c:step(4),"not a direction")
 local function key(k) return function(n) return n==k end end
 assert(c:step(4,key("DOWN"))=="move" and c.cursor==2);what,i=c:step(4,key("G"),"G");assert(what=="pick" and i==2)
 what,i=c:step(4,key("3"));assert(what=="pick" and i==3);assert(not c:step(9,key("3")),"no numbers for a long list")
end)
test("the bar glides to the next row and the letters stay where they are",function()
 local rows=all[1]
 local c=C.new()
 local look={device="xbox"}
 local function id(o) return o.text..(o.font=="giant" and table.concat(o.colour,",",1,3) or "") end
 local at={} for _,o in ipairs(c:ops("Dex",rows,nil,.02,look,measure)) do if o.text and not o.trim then at[id(o)]=o.x..","..o.y end end
 c:pad(0);c:pad(2);c:step(4)
 local last,seen=bar(C.draw({name="Dex",rows=rows,cursor=1},measure)).y,0
 for _=1,8 do
  local ops=c:ops("Dex",rows,nil,.02,look,measure)
  local y=bar(ops).y
  assert(y>=last);if y>last and y<ops.rows[2].y then seen=seen+1 end;last=y
  for _,o in ipairs(ops) do if o.text and not o.trim then assert(at[id(o)]==o.x..","..o.y,o.text) end end
 end
 assert(seen>=2 and last==c:ops("Dex",rows,nil,.02,look,measure).rows[2].y)
end)
test("time to answer burns down to the lily, from the game's yellow to red, and the lily stays as it is",function()
 local function lily(ops) 
  local out={}
  for _,o in ipairs(ops) do if o.lily or o.image=="ui_menu_ornate_0" then out[#out+1]=table.concat({o.text or o.image,o.x,o.y,table.unpack(o.colour)},",") end end
  assert(#out==(C.trim and 2 or 1) and (out[1]:find("ui_menu",1,true)~=nil)==not C.trim)
  return table.concat(out," ")
 end
 local plain=lily(box(all[1]))
 local function strip(left,age)
  local ops=box(all[1],{left=left,age=age})
  assert(plain and lily(ops)==plain,"the lily never changes")
  -- All of its pieces together, in the colour of its lower half's upper edge.
  local a,b,face=1e9,-1e9,nil
  for _,o in ipairs(ops) do if o.clock then a,b=math.min(a,o.x),math.max(b,o.x+o.w);if o.h==4 then face=face or o end end end
  if face then return {x=a,w=b-a,colours={face.colours[1],face.colours[1],face.colours[1]}},ops end
 end
 local full,half,late=strip(1),strip(.5),strip(.1)
 assert(math.abs(half.w-full.w/2)<=2 and math.abs(half.x+half.w/2-full.x-full.w/2)<=1 and late.w<half.w and not strip(0))
 -- It shrinks evenly: every sixtieth of a second takes the same small bit off, also less than a pixel.
 local frame=1/12/60
 for i=1,600 do
  local one,two=strip(1-i*frame),strip(1-(i+1)*frame)
  assert(math.abs((one.w-two.w)-full.w*frame)<1e-6,"it jumps")
 end
 -- Red over green tells yellow from orange from red. It only ever goes up.
 local last=0
 for i=40,1,-1 do
  local c=strip(i/40).colours[3];local k=c[1]/math.max(1,c[2])
  assert(k>=last-.05 and c[3]<c[1]/2,"never back, never purple");last=k
 end
 local f,l=full.colours[3],late.colours[3]
 assert(f[2]>f[1]*.7 and l[1]>4*l[2],"yellow first, red last")
 for i=0,40 do
  local _,ops=strip(.05+i/43,i*.13)
  -- Its ends run out to nothing, and nowhere do two pieces of it lie on each other.
  local pieces={} for _,o in ipairs(ops) do if o.clock then pieces[#pieces+1]=o end end
  table.sort(pieces,function(p,q) return p.y<q.y or p.y==q.y and p.x<q.x end)
  for n,o in ipairs(pieces) do
   local q=pieces[n+1]
   if q and q.y==o.y then assert(math.abs(o.x+o.w-q.x)<1e-6) end
  end
  assert(pieces[1].colours[1][4]==0 and pieces[#pieces].colours[2][4]==0)
  assert(#ops<330)
  for _,o in ipairs(ops) do for _,c in ipairs(o.colours or {}) do for k=1,4 do assert(c[k]>=0 and c[k]<=255 and c[k]%1==0) end end end
 end
end)
test("nothing bleeds: every piece keeps to its own place",function()
 local function within(o,b) return o.x>=b.x and o.y>=b.y and o.x+o.w<=b.x+b.w and o.y+o.h<=b.y+b.h end
 for _,rows in ipairs(all) do for _,v in ipairs({{age=3},{left=1,age=.3},{left=1,age=.05,alpha=.3},{left=.12,age=.5},{cursor=2,landed=.05,age=1},{cursor=3,press=1}}) do
  local ops=box(rows,v)
  local f,sheet,left,right=ops.box,{},1e9,0
  local function black(o) return o.sheet or o.image and o.image:find("ui_dialog_box_",1,true) end
  for _,o in ipairs(ops) do if black(o) then left,right=math.min(left,o.x),math.max(right,o.x+o.w) end end
  for _,o in ipairs(ops) do if o.image then
   -- Only the lily stands out of the frame.
   assert(o.image=="ui_menu_ornate_0" or within(o,f),o.image)
   assert(not o.points)
   if black(o) then
    sheet[#sheet+1]=o
    local k=math.floor(C.clear*(v.alpha or 1)+.5)
    for n=1,4 do assert((o.colours and o.colours[n] or o.colour)[4]==k) end
   end
   if o.clock then assert(o.x>=left+22 and o.x+o.w<=right-22 and o.y+o.h<=f.y+12,"clear of the corners and the rows") end
  end end
  -- The see-through black covers the box once: no gap, and nowhere twice, which would show as a darker seam.
  local area=0
  for i,a in ipairs(sheet) do
   area=area+a.w*a.h
   for j=1,i-1 do local b=sheet[j];assert(a.x+a.w<=b.x or b.x+b.w<=a.x or a.y+a.h<=b.y or b.y+b.h<=a.y) end
  end
  for _,o in ipairs(ops) do if o.trim then assert(o.x>=left and o.x+22<=right and o.y>=f.y and o.y+22<=f.y+f.h,"a corner sticks out") end end
  assert(#sheet==(C.trim and 1 or 9) and area==(right-left)*f.h and (v.alpha and right-left<f.w or right-left==f.w))
 end end
end)
test("it stays lean",function()
 for _,rows in ipairs(all) do local n=0 for _,o in ipairs(box(rows,{left=.5,age=.2,from=1,way=.5,landed=.1,cursor=2})) do n=n+(o.text and #o.text or 1) end;assert(n<330,n) end
end)
test("the bar lights up where it arrives, only on itself, and not when movement is off",function()
 local function lit(v)
  local ops=box(all[1],v);local b=bar(ops)
  for _,o in ipairs(ops) do if o.colours and o.x==b.x and o.y==b.y and o.w==b.w and o.h==b.h then return o.colours[1][4] end end
  return 0
 end
 local last=256
 for i=0,14 do local k=lit({cursor=2,age=1,landed=i*.02});assert(k<last or k==0);last=k;assert((k>0)==(i*.02<C.spark)) end
 assert(lit({cursor=2,landed=.05})==0 and lit({cursor=2})==0 and lit({cursor=2,press=1})>150)
end)
test("the lily never touches the name or the button to leave",function()
 for n=2,5 do for _,leave in ipairs({true,false}) do
  local rows={} for i=1,n do rows[i]={label="Yeah."} end
  local ops=box(rows,{leave=leave and C.buttons("B","xbox") or false})
  local lily,name,out
  for _,o in ipairs(ops) do if o.fleur then lily={x=o.x,y=o.y,w=42,h=42} elseif o.image=="ui_menu_respect_ico" then lily=o elseif o.font=="giant" then name=o elseif o.image=="b_button" then out=o end end
  assert((lily~=nil)==(n>=(leave and 4 or 3)),n)
  if lily then assert(lily.y>=name.y+18 and (not out or lily.y+lily.h<=out.y)) end
 end end
end)
test("a box that is answered or left goes out quickly, and takes no buttons while it does",function()
 local look={device="xbox"}
 for _,picked in ipairs({true,false}) do
  local c=C.new()
  assert(not c:fading(.01,measure),"nothing was there")
  c:ops("Dex",all[1],nil,1,look,measure);c:leave(picked)
  local last,n=256,0
  while true do
   local ops=c:fading(.02,measure)
   if not ops then break end
   n=n+1
   local a=0 for _,o in ipairs(ops) do if o.text then a=math.max(a,o.colour[4]) end end
   assert(a<last and a>0);last=a
   c:pad(0);assert(c:pad(0x1000)==0,"the game gets its buttons back")
   assert(not c:step(4))
  end
  assert(n==4 and C.out<C.fade and not c:fading(.02,measure))
  -- Up again before it was gone: only the new one is left.
  c:ops("Dex",all[1],nil,1,look,measure);c:leave(picked);c:ops("Dex",all[1],nil,.01,look,measure)
  assert(not c:fading(.01,measure))
 end
end)
test("the picked row has a rounded bar in the yellow of the menus, without a gap",function()
 for _,rows in ipairs(all) do for c=1,3 do
  local ops,n=box(rows,{cursor=c}),0
  local b=bar(ops)
  local y,hue=b.y,false
  for _,o in ipairs(ops) do if o.gold then
   n=n+1;assert(o.x==b.x and o.w==b.w and math.abs(o.y-y)<1e-6 and o.h>0);y=o.y+o.h
   local c=o.colours[3];hue=hue or c[1]==119 and c[2]==94 and c[3]==26
  end end
  assert(n==6 and hue and math.abs(y-b.y-b.h)<1e-6)
 end end
end)
test("a groove with two notches between the rows, none under the last one",function()
 for _,rows in ipairs(all) do for _,cut in ipairs({2,4}) do
  local list={table.unpack(rows,1,cut)}
  local ops,g,n=box(list),0,0
  for _,o in ipairs(ops) do
   if o.groove then g=g+1;assert(o.y==ops.rows[g].y+ops.rows[g].h and o.w==ops.rows[g].w,"in the gap under its row") end
   if o.notch then n=n+1;assert(o.h==C.gap) end
  end
  assert(g==#list-1 and n==2*g)
 end end
 assert(#C.prompt("Dex","G","keys",false,measure).rows==1)
end)
test("the name is one set of letters: a face with a bright upper and a dark lower edge",function()
 local ops,g=box(all[1]),{}
 for _,o in ipairs(ops) do if o.font=="giant" then g[#g+1]=o;assert(o.text=="AISHA") end end
 assert(#g==4)
 local face=g[4]
 for i=1,3 do assert(math.abs(g[i].x-face.x)<=1 and math.abs(g[i].y-face.y)<=2) end
 assert(g[3].y<face.y and g[2].y>face.y and g[3].colour[3]>face.colour[3] and g[2].colour[1]<face.colour[1])
end)
test("the four corners are there only with their font",function()
 local seen="" for _,o in ipairs(box(all[1])) do if o.trim then assert(o.font=="carfx");seen=seen..o.text end end
 assert(seen==(C.trim and "ABKL" or ""))
end)
print("inner choice OK: "..checks)
