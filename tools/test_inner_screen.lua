-- What Inner Circle draws: the mission panel, the talk prompt, what somebody says out loud, and the
-- message card. All of them can be up at once, so they are laid out here by the game's own letters
-- and put through the drawing module's real placement.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
local function r(a) return mem[a] or 0 end
wml=setmetatable({read_u8=r,read_u16=r,read_u32=r,read_f32=function(a) return fl[a] or 0 end,write_u32=function() end,write_f32=function() end,
 hook=function() return true end,setting=function(_,v) return v end,log=function() end},{__index=function() return function() end end})
local measure=require("inner_widths")
local UI=require("gameui")
UI.width=function(_,font,text) return measure(font,text) end
local Card=require("inner_card")
local S=require("inner_screen")
local checks=0
local function test(name,fn) checks=checks+1;local ok,e=pcall(fn);if not ok then error(name..": "..tostring(e),0) end end
local function words(list) local out={} for _,o in ipairs(list or {}) do if o.text then out[#out+1]=o.text end end return out end
local function apart(a,b) return a[3]<=b[1] or b[3]<=a[1] or a[4]<=b[2] or b[4]<=a[2] end
local PEOPLE={"Lin","Gat","Julius","Dex","Troy","Aisha"}
local LONG="Same hood, different lawn. I saw two kids sharing one glove out in the alley, back there."
local function panel(o)
 o=o or {}
 return S.panel({title=o.title or S.title("ride","Julius"),part=o.part==nil and .5 or o.part or nil,label=o.label,
  timer=o.timer,count=o.count,slot=o.slot,bonus=o.bonus},measure)
end
local function card(lines)
 local c=Card.new();c:push("Julius",(({"Got it.",("word "):rep(16),("word "):rep(26)})[lines]:gsub("%s+$","")));c:tick(.1,false)
 local ops=c:ops(measure,true)
 assert(#words(ops)==lines+1,"a card of "..lines.." lines has "..#words(ops))
 return ops
end
test("the title names the mission and who it is for",function()
 assert(S.title("favor","Lin")=="FAVOR (LIN)" and S.title("ride","Lin")=="CRUISIN' (LIN)")
 for _,n in ipairs(PEOPLE) do
  for _,kind in ipairs({"favor","ride"}) do
   local p=panel({title=S.title(kind,n)})
   for _,o in ipairs(p) do
    if o.font=="giant" then
     assert(o.x==179 and o.size==.64,"where the missions have it, a little smaller")
     assert(o.x+measure("giant",o.text)*o.size<=179+p.width,"the title leaves the box: "..o.text)
    end
   end
  end
 end
end)
test("the panel is the game's own activity art with the Saints symbol",function()
 local p=panel()
 local seen={}
 for _,o in ipairs(p) do if o.image then seen[o.image]=(seen[o.image] or 0)+1 end end
 for _,id in ipairs({"hud_act_ornate_top","hud_act_ornate_bottom_left","hud_act_ornate_bottom_right","hud_act_box_c","hud_act_box_tr",
  "hud_act_circle","act_ico_saints","hud_act_bar_bg","hud_act_bar_fill"}) do assert(seen[id],"missing "..id) end
 assert(#p<=60,#p.." pieces")
 -- The game's mask holds back what is drawn. Painted, it is a black square.
 assert(not seen.hud_act_circle_mask)
end)
test("the box and its scrolls stop at the disc, and the see-through black covers every place once",function()
 local function covers(o,x,y)
  local q=o.points
  if not q then return x>=o.x and x<o.x+o.w and y>=o.y and y<o.y+o.h end
  if x<q[1][1] or x>=q[2][1] then return false end
  local k=(x-q[1][1])/(q[2][1]-q[1][1])
  return y>=q[1][2]+(q[2][2]-q[1][2])*k and y<q[3][2]+(q[4][2]-q[3][2])*k
 end
 for _,v in ipairs({{},{part=false},{part=false,count="12 left"},{timer="2:30",slot=true},{timer="0:42",count="Places  1/3",slot=true,bonus={text="Clean driving  +12",alpha=1}}}) do
  local p=panel(v)
  local top,bottom,right=1e9,0,179+p.width
  local disc,edge
  for _,o in ipairs(p) do if o.image=="hud_act_circle" then disc=o end end
  local mx,my,k=disc.x+disc.w/2,disc.y+disc.h/2,disc.w/72
  edge=math.floor(mx+3.5)
  for _,o in ipairs(p) do if o.image=="hud_act_box_c" then top,bottom=math.min(top,o.y),math.max(bottom,o.y+o.h) end end
  assert(top%2==0 and bottom%2==0 and right%2==0,"edges between two places are soft")
  for y=30.37,200,3 do for x=80.41,right+4,3 do
   local far,box,scroll=math.sqrt((x-mx)^2+(y-my)^2)/k,0,0
   for _,o in ipairs(p) do if o.image and covers(o,x,y) then
    if o.image=="hud_act_box_c" or o.image=="hud_act_box_tr" then box=box+1 elseif o.image:find("hud_act_ornate",1,true) then scroll=scroll+1 end
   end end
   if far<32 then assert(box==0 and scroll==0,"something shows through the disc at "..x.." "..y)
   elseif far>35 then
    local want=x>=edge and x<right and y>=top and y<bottom
    assert(box==(want and 1 or 0),box.." layers of black at "..x.." "..y)
   end
  end end
  for _,o in ipairs(p) do for _,uv in ipairs(o.uv_points or {}) do assert(uv[1]>=0 and uv[1]<=1 and uv[2]>=0 and uv[2]<=1) end end
 end
end)
test("the bar shows how much of it is full, and never leaves its track",function()
 for _,part in ipairs({0,.01,.5,1,1.4,-1}) do
  local fill,track
  for _,o in ipairs(panel({part=part})) do
   if o.image=="hud_act_bar_fill" then fill=o elseif o.image=="hud_act_bar_bg" then track=o end
  end
  local want=math.max(0,math.min(150,math.floor(150*part+.5)))
  assert(track and track.w==150 and (fill and fill.w or 0)==want and (not fill or math.abs(fill.part[3]-want*205/150)<1e-6),"part "..part)
 end
end)
-- Numbers from the game's own layout: "Activity HUD" is 500 left and 250 up from the middle.
test("the panel is where the missions have theirs",function()
 for _,o in ipairs({{},{part=false},{timer="2:30",slot=true}}) do
  local p=panel(o)
  local at={}
  for _,op in ipairs(p) do if op.image then at[op.image]=at[op.image] or op end end
  local c=at.hud_act_circle
  -- With a line or two it is the game's own. On a taller box it is larger, stays off the words and goes to the box's middle.
  if p.high<=62 then assert(c.w==72 and c.x+c.w/2==140 and c.y+c.h/2==110,"the circle")
  else assert(c.w>72 and c.w<=96 and math.abs(c.x+c.w-176)<.01 and c.y+c.h/2>=110 and c.y+c.h/2<=113 and c.w<p.high+20,"the larger circle") end
  local i=at.act_ico_saints
  assert(math.abs(i.x+i.w/2-c.x-c.w/2)<1e-6 and math.abs(i.y+i.h/2-c.y-c.h/2)<1e-6 and math.abs(i.w/c.w-64/72)<1e-6,"the symbol in it")
  local top,bottom
  for _,op in ipairs(p) do if op.image=="hud_act_box_c" then
   assert(op.x>=(p.high<=62 and 143 or 125));top=math.min(top or 999,op.y);bottom=math.max(bottom or 0,op.y+op.h) end end
  assert(math.abs((top+bottom)/2-113)<=.5,"the box grows both ways from 113, not "..(top+bottom)/2)
  local b=UI.bounds(nil,p)
  assert(b[1]>=45 and b[2]>=20 and b[4]<=215,table.concat(b," "))
 end
end)
test("the health bars of a HUD do not push it: they make room, as in missions",function()
 local b=UI.bounds(nil,panel())
 package.loaded.hud_settings={values={design=5,g6_view=1,g6_bars_at=1}}
 package.loaded.gta6_hud={ROW=10,GAP=8,bars_origin=function() return 34,100,1 end}
 assert(UI.bounds(nil,panel())[2]==b[2])
 package.loaded.hud_settings,package.loaded.gta6_hud=nil,nil
end)
test("meter, then the time with the bonus behind it",function()
 local p=panel({part=.4,timer="2:30",slot=true,bonus={text="Powerslide  +3",alpha=1}})
 local bar,timer,bonus,label
 for _,o in ipairs(p) do
  if o.image=="hud_act_bar_bg" then bar=o.y elseif o.text=="2:30" then timer=o
  elseif o.text=="Powerslide  +3" then bonus=o elseif o.text=="Satisfaction" then label=o end
 end
 assert(bar and timer and bonus and bar<timer.y+12 and timer.y==bonus.y and bonus.x>timer.x+measure("thin","2:30")*timer.size+4,"order")
 assert(p.high<=86,"as high as the missions' own at most")
 assert(label.x+measure(label.font,label.text)*label.size<=p.bar-6,"the label stays off the bar")
 -- Nothing special right now: the space stays, and it stays empty.
 local e=panel({part=.4,timer="2:30",slot=true})
 local a,b=UI.bounds(nil,p),UI.bounds(nil,e)
 assert(a[2]==b[2] and a[4]==b[4],"the box does not jump")
 assert(#words(e)==#words(p)-2,"the letters and their edge")
end)
test("a bonus fades instead of vanishing",function()
 local function alpha(v)
  for _,o in ipairs(panel({timer="1:00",slot=true,bonus={text="Near miss  +2",alpha=v}})) do if o.text=="Near miss  +2" then return o.colour[4] end end
 end
 assert(alpha(1)==255 and alpha(.5)>100 and alpha(.5)<150 and not alpha(0))
end)
test("minutes and seconds, never a bare number",function()
 assert(S.clock(150)=="2:30" and S.clock(59.2)=="1:00" and S.clock(9)=="0:09" and S.clock(-3)=="0:00")
end)
test("everything fits the box",function()
 for _,t in ipairs({"Tag spots  2/3","30% off up to three changes","12 left"}) do
  local p=panel({part=.4,count=t,slot=true,bonus={text="Clean driving  +12  x4",alpha=1}})
  for _,o in ipairs(p) do if o.text then assert(o.x+measure(o.font,o.text)*o.size<=179+p.width,"too wide: "..o.text) end end
 end
end)
test("somebody close by and somebody talking show low in the middle",function()
 assert(S.low(nil,nil,nil,measure)==nil,"nothing to show, nothing drawn")
 local ask=S.low({name="Julius",button="G"},nil,nil,measure)
 -- The gold letters are four layers of the same name. They count as one.
 local function seen(ops)
  local t,last={},nil
  for _,x in ipairs(words(ops)) do if x~=last or x~="JULIUS" then t[#t+1]=x end;last=x end
  return t
 end
 assert(table.concat(seen(ask),"|")=="JULIUS|G|Talk","the name is there once")
 local both=S.low({name="Julius",button="G"},"Julius",LONG,measure)
 local t=seen(both)
 assert(#t==9 and t[4]=="Julius: " and (t[5]..t[7].." "..t[9])=="Julius: "..LONG,table.concat(t,"|"))
 for _,list in ipairs({ask,both,S.low(nil,"Aisha","No.",measure)}) do
  local b=UI.bounds(nil,list)
  assert(math.abs((b[1]+b[3])/2-640)<=2,"in the middle")
  assert(b[2]>=570 and b[4]<=690 and b[1]>=318 and b[3]<=962,table.concat(b," "))
 end
end)
test("the prompt stays put while people talk",function()
 local function at(who,text) return S.low({name="Dex",button="G"},who,text,measure)[1].y end
 assert(at()==at("Dex","No.") and at()==at("Dex",LONG))
end)
-- The outline font holds only the edge: drawn in white alone it reads black on screen.
test("what is said is white inside a black edge",function()
 local list=S.low(nil,"Lin",LONG,measure)
 assert(#list==6)
 for i=1,#list,2 do
  local edge,fill=list[i],list[i+1]
  assert(edge.font=="thin_outline" and edge.colour[1]==0 and edge.colour[4]==255)
  local c=i==1 and S.gold or {255,255,255}
  assert(fill.font=="thin" and fill.colour[1]==c[1] and fill.colour[2]==c[2] and fill.colour[3]==c[3] and fill.colour[4]==255)
  assert(edge.text==fill.text and edge.x==fill.x and edge.y==fill.y and edge.size==fill.size and edge.align==fill.align)
 end
end)
test("the screen knows where the words are, so the area name can move away",function()
 local one,two=S.low(nil,"Lin","No.",measure),S.low(nil,"Lin",LONG,measure)
 assert(one.said and one.said[1]==632 and two.said[2]>one.said[2])
 assert(not S.low({name="Lin",button="G"},nil,nil,measure).said)
end)
-- An objective: where and how the missions show theirs, with one word in their colour.
test("an objective shows in the missions' place with its key word coloured",function()
 local n=S.notice("Keep Lin entertained","Lin",1,measure)
 local b=UI.bounds(nil,n)
 assert(math.abs((b[1]+b[3])/2-640)<=1.5 and b[2]>=490 and b[2]<=500,table.concat(b," "))
 local fill,keyed="",nil
 for _,o in ipairs(n) do
  if o.font=="thin" then fill=fill..o.text;if o.colour[1]==52 and o.colour[2]==213 and o.colour[3]==255 then keyed=o.text end end
 end
 assert(fill=="Keep Lin entertained" and keyed=="Lin",fill.."|"..tostring(keyed))
 assert(#words(S.notice("Leave Rim Jobs","Nobody",1,measure))==2,"no such word: plain white")
 assert(S.notice("x","x",0,measure)==nil)
 local wide=UI.bounds(nil,S.notice(("Drive Julius back to the church "):rep(4),"the church",1,measure))
 assert(wide[1]>=160 and wide[3]<=1120,"a long one shrinks")
end)
test("an objective comes, can be read, and goes again",function()
 local N=require("inner_notice").new()
 assert(not N:tick(nil,nil,.1))
 local seen,last,went=0,nil,nil
 for i=1,100 do
  local c=N:tick("Pick up Lin","Lin",.1)
  if c then seen=seen+1;last=c.alpha;if i==20 then assert(c.alpha==1 and c.text=="Pick up Lin" and c.key=="Lin") end elseif seen>0 then went=true end
 end
 assert(seen>=60 and seen<=72 and went and last<.3,"seven seconds, and it fades: "..seen)
 -- The next one straight away. The first again only after a while: in and out of the car is no news.
 assert(N:tick("Keep Lin entertained","Lin",.1));N:tick("Pick up Lin","Lin",.1);assert(N:tick("Keep Lin entertained","Lin",.1)==nil,"just told")
 for _=1,250 do N:tick("Keep Lin entertained","Lin",.1) end;assert(N:tick("Pick up Lin","Lin",.1),"told once more after a while")
 -- Told once: for a moment, and not a second time.
 local O=require("inner_notice").new();local n=0
 for _=1,100 do if O:tick("Look around","Look",.1,false,true) then n=n+1 end end;assert(n>=50 and n<=70,n)
 O:tick("Pick up Lin","Lin",.1);assert(not O:tick("Look around","Look",.1,false,true))
 -- The outing is over: at once gone, and the next one starts clean.
 assert(not N:tick(nil,nil,.1));assert(N:tick("Pick up Lin","Lin",.1))
 -- The game is showing one of its own there: ours waits and loses no time.
 local t=N.card.time;assert(not N:tick("Pick up Lin","Lin",.1,true) and N.card.time==t);assert(N:tick("Pick up Lin","Lin",.1))
end)
test("the prompt and a line never touch",function()
 local both=S.low({name="Aisha",button="G"},"Aisha",LONG,measure)
 local box,low
 box=both.box
 for _,o in ipairs(both) do if o.font=="thin_outline" and o.align=="center" then low=math.min(low or 999,o.y) end end
 assert(low>=box.y+box.h+4)
end)
test("the message card sits low",function()
 for n=1,3 do local b=UI.bounds(nil,card(n));assert(b[4]>=620 and b[4]<=690,"card of "..n.." ends at "..b[4]) end
end)
test("panel, message, prompt and a line are all up and nothing overlaps",function()
 for n=0,3 do
  for _,low in ipairs({S.low({name="Julius",button="G"},"Julius",LONG,measure),S.low(nil,"Gat","Yeah.",measure),S.low({name="Lin",button="G"},nil,nil,measure)}) do
   UI.arranged={}
   local out=UI.arrange(nil,{nil,nil,nil,n>0 and card(n) or nil,panel(),low,S.notice("Drive Lin back to the Ultor Dome and stop","the Ultor Dome",1,measure)},7)
   local b={}
   for i=4,7 do if out[i] then b[#b+1]=UI.bounds(nil,out[i]) end end
   assert(#b==(n>0 and 4 or 3))
   for i=1,#b do
    assert(b[i][1]>=0 and b[i][2]>=0 and b[i][3]<=1280 and b[i][4]<=716,"off the screen")
    for j=1,i-1 do assert(apart(b[i],b[j]),"card of "..n.." lines: "..i.." and "..j.." overlap") end
   end
  end
 end
end)
test("the drawing module draws all of them and marks them as ours",function()
 local drawn={}
 local kept={UI.draw,UI.with_state,UI.room,UI.frame,UI.backdrop}
 UI.draw=function(_,list) drawn[#drawn+1]={list=list,ours=UI.innerDrawing} end
 UI.with_state=function(_,_,f) f() end
 local limit=1e9
 local asked={}
 UI.room=function(n) asked[#asked+1]=n;return n<=limit end
 UI.frame,UI.backdrop=nil,nil
 UI.message,UI.task,UI.talk=card(2),panel(),S.low({name="Julius",button="G"},"Julius",LONG,measure)
 UI.arranged={}
 UI.draw_menu_contents(nil)
 assert(#drawn==3 and drawn[1].ours and drawn[2].ours and drawn[3].ours and not UI.innerDrawing,#drawn.." drawn")
 -- A frame that is nearly full: the message goes first, then the panel, and the talk waits.
 local count=UI.cost
 limit=count(UI.message)+count(UI.task);drawn={};UI.draw_menu_contents(nil)
 assert(#drawn==2 and UI.talk,"no room: only the talk waits, and it is not forgotten")
 limit=count(UI.message);drawn={};UI.draw_menu_contents(nil);assert(#drawn==1)
 limit=0;drawn={};UI.draw_menu_contents(nil);assert(#drawn==0)
 limit=1e9
 UI.message,UI.task=nil,nil
 drawn={};UI.draw_menu_contents(nil);assert(#drawn==1,"a line on its own")
 -- The pause map, or any other screen of the game: nothing of ours stays on top of it.
 local G=require("game")
 local up=G.screen_up;G.screen_up=function() return true end
 drawn={};UI.draw_menu_contents(nil);G.screen_up=up
 assert(#drawn==0 and UI.talk,"hidden, not forgotten")
 -- One that cannot be drawn goes away by itself.
 UI.draw=function() error("bad picture") end
 UI.draw_menu_contents(nil);assert(UI.talk==nil)
 UI.draw,UI.with_state,UI.room,UI.frame,UI.backdrop=table.unpack(kept,1,5)
end)
-- A line of text is one entry in the game's drawing list with two bytes for a letter, not a picture for each letter.
-- Counted as pictures, the objective stood aside in every other frame and flickered.
test("a text costs what it really takes",function()
 local goal=S.notice("Keep Gat entertained","Gat",1,measure)
 assert(#goal==6 and UI.cost(goal)<=9,"objective: "..UI.cost(goal))
 assert(UI.cost({{image="x"},{image="y"}})==2 and UI.cost({{text=("a"):rep(200)}})<=4)
 -- A frame with room for the panel and the words, and hardly anything else: the objective is still there.
 local kept={UI.draw,UI.with_state,UI.room}
 local drawn={}
 UI.draw=function(_,list) drawn[#drawn+1]=list end;UI.with_state=function(_,_,f) f() end
 UI.message,UI.alert=nil,nil
 UI.task,UI.talk,UI.goal=panel({timer="1:20",slot=true}),S.low(nil,"Gat",LONG,measure),goal
 local limit=UI.cost(UI.task)+UI.cost(UI.talk)+10
 UI.room=function(n) return n<=limit end
 UI.arranged={};UI.draw_menu_contents(nil)
 assert(#drawn==3,#drawn.." drawn")
 UI.task,UI.talk,UI.goal=nil,nil,nil
 UI.draw,UI.with_state,UI.room=table.unpack(kept,1,3)
end)
test("the name of whoever speaks is golden, the words are white",function()
 for _,text in ipairs({"Yeah.",LONG}) do
  local low=S.low(nil,"Julius",text,measure)
  local gold,rest,left,right="","",1280,0
  for _,o in ipairs(low) do
   if o.font=="thin" then
    local c=o.colour
    if c[1]==255 and c[2]==204 and c[3]==70 then gold=gold..o.text else assert(c[1]==255 and c[2]==255 and c[3]==255);rest=rest..o.text.." " end
    local a=o.align=="center" and o.x-measure("thin",o.text)*o.size/2 or o.x
    left,right=math.min(left,a),math.max(right,a+measure("thin",o.text)*o.size)
   end
  end
  assert(gold=="Julius: " and rest:gsub("%s+"," "):find(text:sub(1,12),1,true),gold.."|"..rest)
  assert(math.abs((left+right)/2-640)<1.5,"in the middle: "..(left+right)/2)
 end
 for _,o in ipairs(S.low(nil,nil,"Counted cash.",measure)) do assert(o.colour[3]~=70,"a note has no name") end
end)
test("words go softly",function()
 local W=require("inner_subtitle").new()
 local who,text,a=W:tick("Gat","Yeah.",.05);assert(text=="Yeah." and a>0 and a<1,"they come in")
 who,text,a=W:tick("Gat","Yeah.",.3);assert(a==1)
 local seen,before=0,1
 for _=1,60 do
  who,text,a=W:tick(nil,nil,1/60)
  if not text then break end
  assert(who=="Gat" and text=="Yeah." and a<before,"always a little less");before=a;seen=seen+1
 end
 assert(seen>=20 and seen<=40 and not text,"half a second: "..seen)
 -- The next line does not wait for the old one to go.
 W:tick("Gat","One.",1);W:tick(nil,nil,.1);who,text=W:tick("Dex","Two.",.1);assert(who=="Dex" and text=="Two.")
 -- And the drawing takes it: every piece as see-through as asked.
 for _,o in ipairs(S.low(nil,"Gat","Yeah.",measure,.5)) do assert(o.colour[4]>=127 and o.colour[4]<=128,o.colour[4]) end
end)
test("one thing is blue, not the whole phrase",function()
 for where,key in pairs({["the Ultor Dome"]="Ultor Dome",["the liquor store by the Docks"]="liquor store",["Freckle Bitch's on the Row"]="Freckle Bitch's",
  ["the clothing store Downtown"]="clothing store",["the side of the church"]="church",["the church"]="church",["Rim Jobs in the Truck Yard"]="Rim Jobs",
  ["the entrance to Price's place"]="Price's place",["the tattoo parlor in Chinatown"]="tattoo parlor",["Friendly Fire on the Row"]="Friendly Fire"}) do
  assert(S.keyword(where)==key,where..": "..tostring(S.keyword(where)))
 end
end)
print("inner screen OK: "..checks)
