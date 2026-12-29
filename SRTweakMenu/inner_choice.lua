-- The box for what the player can say or do, on foot and in the car. Made like the game's own menus: see-through
-- black in the knotted frame of its dialogs, drawn anew in chrome, the name in gold letters, a thin silver line and a
-- short list with a groove between the rows. The row that is picked lies on a rounded bar in the yellow of the menus,
-- which glides from row to row.
-- The same box with a single row is the prompt for somebody close by.
-- It stands low, right above the words that are said (inner_screen.lua, say), and leaves the middle of the screen free.
local M={middle=640,bottom=612,row=22,more=16,gap=2,edge=12,pad=2,wide=400,least=130,shown=5,size=13/20,fade=.14,out=.1,glide=.09,spark=.2,clear=158}
local GOLD,PALE,BLACK,WHITE={255,204,70},{224,222,226},{0,0,0},{255,255,255}
local NAME=.54
local KEY,SIGN=.55,18     -- the letter on a key, and how large a button's picture is
-- The chrome corners are in the font of pictures (tools/build_carfx_font.py, A B K L, 48 pixels for 22 units).
-- inner_menu.lua says whether it is loaded. Without it the frame is the game's own.
M.trim=false
local CORNER,TRIM=22,22/48
-- A rounded bar from its upper to its lower edge, the way the game's gold rank bar is painted: a dark rim, a bright
-- streak under it, its colour, and a deep lower edge. {units from the top, or from the bottom when below 0; colour}.
local GOLDEN={{0,{150,96,6}},{2,{250,214,120}},{5,{255,246,212}},{9,{255,224,112}},{.6,{238,187,51}},{-3,{196,142,18}},{0,{104,70,8}}}
local STEEL={{0,{92,92,98}},{2,{232,232,238}},{5,{250,250,252}},{9,{206,206,212}},{.6,{176,176,184}},{-3,{126,126,134}},{0,{60,60,66}}}
-- The time to answer: the yellow of the game's own meters, which slowly turns red.
local TIME={{0,{206,22,18}},{.15,{214,34,22}},{.5,{236,112,36}},{.85,{238,187,51}},{1,{238,187,51}}}
local function hue(left)
 for i=2,#TIME do
  local a,b=TIME[i-1],TIME[i]
  if left<=b[1] then
   local k=(left-a[1])/(b[1]-a[1])
   return {a[2][1]+(b[2][1]-a[2][1])*k,a[2][2]+(b[2][2]-a[2][2])*k,a[2][3]+(b[2][3]-a[2][3])*k}
  end
 end
 return TIME[#TIME][2]
end
-- What a row does besides talking, from the map's own signs.
M.icons={ride="act_ico_demoderby",favor="hud_health_ico_saints",pay="act_ico_loanoffice",leave="ui_menu_arrow_left"}
M.tags={ride="[Ride]",favor="[Work]"}

-- ------------------------------------------------------------ buttons
local pictures={A="a_button",B="b_button",X="x_button",Y="y_button",RB="control_rb",LB="control_lb",RT="control_rt",LT="control_lt",
 UP="control_dpad_up",DOWN="control_dpad_down",LEFT="control_dpad_left",RIGHT="control_dpad_right",UPDOWN="control_dpad_ud",
 BACK="control_back",START="control_start"}
local sony={A=242,B=243,CROSS=242,CIRCLE=243,TRIANGLE=245,SQUARE=246}
local named={A="CROSS",B="CIRCLE"}
-- text: "RB + LEFT", "G" ... device: keys, xbox or playstation. baked: the font with the PlayStation signs is there.
function M.buttons(text,device,baked)
 local out={}
 if device=="keys" then return {{key=text}} end
 for word in text:gmatch("[^%+%s]+") do
  local sign=device=="playstation" and sony[word]
  if sign then out[#out+1]=baked and {sign=string.char(sign)} or {key=named[word] or word}
  elseif pictures[word] then out[#out+1]={image=pictures[word]}
  else out[#out+1]={key=word} end
 end
 return out
end
local function room(list,measure)
 local w=0
 for _,b in ipairs(list or {}) do w=w+(b.key and math.max(16,math.ceil(measure("thin",b.key)*KEY)+8) or SIGN)+3 end
 return w
end
-- Every piece on a whole pixel at 720p, 1080p and 1440p, so nothing shifts or leaves a line open.
local function even(v) return 2*math.floor(v/2+.5) end
local function line(text,width,measure)
 local lines,now={},nil
 for word in text:gmatch("%S+") do
  local longer=now and now.." "..word or word
  if now and measure("thin",longer)*M.size>width then lines[#lines+1],now=now,word else now=longer end
 end
 lines[#lines+1]=now or ""
 -- Two lines of about the same length, never one word left alone.
 if #lines==2 then
  local best
  for cut in text:gmatch("()%s") do
   local a,b=text:sub(1,cut-1),text:sub(cut+1)
   local longer=math.max(measure("thin",a),measure("thin",b))
   if not best or longer<best then best,lines=longer,{a,b} end
  end
 end
 return lines
end

-- ------------------------------------------------------------ the look
-- v: name; rows={{label=,does=}}; cursor (nil: no row is picked, each has its own key); first, the top row;
-- select and leave: button lists; from, way: the row the bar comes from and how far it is, 0 to 1; landed: seconds
-- since it set off; keys: a number before every row; left: 0 to 1, time to answer; age: for what moves by itself,
-- nil stands still; press: 0 to 1, how much the picked row lights up; alpha.
function M.draw(v,measure)
 local ops={}
 local a=math.max(0,math.min(1,v.alpha or 1))
 local function art(image,x,y,w,h,colour,alpha)
  local c=colour or {128,128,128}
  local op={image=image,x=x,y=y,w=w,h=h,colour={c[1],c[2],c[3],math.floor((alpha or 255)*a+.5)}}
  ops[#ops+1]=op
  return op
 end
 local function write(text,font,size,x,y,c,alpha)
  ops[#ops+1]={text=text,font=font,size=size,x=x,y=y,colour={c[1],c[2],c[3],math.floor((alpha or 255)*a+.5)}}
  return ops[#ops]
 end
 -- Plain colour, shaded from corner to corner. Colours as they are seen; k: strength of each corner.
 local function shade(x,y,w,h,upper,lower,k1,k2,k3,k4)
  local op=art("ui_menu_respect_fill",x,y,w,h)
  local function c(t,k) return {math.floor(math.max(0,math.min(255,t[1]))/2+.5),math.floor(math.max(0,math.min(255,t[2]))/2+.5),math.floor(math.max(0,math.min(255,t[3]))/2+.5),math.floor(k*a+.5)} end
  op.part={8,4,180,12}
  op.colours={c(upper,k1),c(upper,k2 or k1),c(lower,k3 or k1),c(lower,k4 or k2 or k1)}
  return op
 end
 -- A rounded bar: GOLDEN under the picked row, STEEL for a key. All of it stays inside its own outline.
 local function strip(finish,x,y,w,h,mark)
  local last,from
  for i,s in ipairs(finish) do
   local at=i==#finish and h or s[1]<0 and h+s[1] or s[1]>0 and s[1]<1 and h*s[1] or math.min(s[1],h*.36*s[1]/9)
   if last then shade(x,y+last,w,at-last,from,s[2],255)[mark]=true end
   last,from=at,s[2]
  end
  -- Its ends turn away from the light.
  shade(x,y,2,h,BLACK,BLACK,90,0);shade(x+w-2,y,2,h,BLACK,BLACK,0,110)
 end
 -- A chrome rod, 2 units thick with a dark line on both sides, as the corners have it: sky, horizon, ground.
 local SKY,MIRROR,GROUND={255,255,255},{104,107,118},{214,216,226}
 local function rod(x,y,w,h,back)
  local across=w>h
  if across then
   shade(x,y-1,w,4,BLACK,BLACK,150);shade(x,y,w,1,SKY,MIRROR,255);shade(x,y+1,w,1,MIRROR,GROUND,255)
  else
   shade(x-1,y,4,h,BLACK,BLACK,150)
   for i=0,1 do
    local one,two=i==0 and SKY or MIRROR,i==0 and MIRROR or GROUND
    if back then one,two=i==0 and GROUND or MIRROR,i==0 and MIRROR or SKY end
    shade(x+i,y,1,h,one,one,255).colours=(function() local c={};for n,t in ipairs({one,two,one,two}) do c[n]={math.floor(t[1]/2+.5),math.floor(t[2]/2+.5),math.floor(t[3]/2+.5),math.floor(255*a+.5)} end;return c end)()
   end
  end
 end
 -- The clock lies on the silver line of the frame's upper edge. It burns down from both ends to the lily in the
 -- middle and leaves the line behind. When time is short it beats. No light falls outside of it.
 -- It has any length, not just whole units, and its ends run out softly: so it shrinks without steps.
 local function clock(x,y,w,left)
  local mid,long=x+w/2,w/2*left
  if long<.5 then return end
  local t=hue(left)
  local beat=v.age and left<.34 and .5+.5*math.cos(v.age*2*math.pi*(left<.17 and 2 or 1)) or 0
  local function tone(k,white) return {t[1]*k+white,t[2]*k+white,t[3]*k+white} end
  local soft=math.min(12,long)
  local edge,face,foot=tone(1,70+40*beat),tone(1,6+30*beat),tone(.62+.2*beat,0)
  for _,p in ipairs({{y,2,edge,face},{y+2,4,face,foot}}) do
   shade(mid-long,p[1],soft,p[2],p[3],p[4],0,255,0,255).clock=true
   if long>soft then shade(mid-long+soft,p[1],2*(long-soft),p[2],p[3],p[4],255).clock=true end
   shade(mid+long-soft,p[1],soft,p[2],p[3],p[4],255,0,255,0).clock=true
  end
 end
 local function buttons(list,x,y)
  for _,b in ipairs(list) do
   local w=room({b},measure)-3
   if b.key then
    strip(STEEL,x,y+3,w,16,"cap")
    write(b.key,"thin",KEY,x+(w-measure("thin",b.key)*KEY)/2,y+3,BLACK)
   elseif b.sign then write(b.sign,"compacta",.52,x+1,y+2,{255,255,255})
   else art(b.image,x-1,y+1,20,20) end
   x=x+w+3
  end
 end
 -- All rows are measured, also those out of sight: the box keeps its width while the list goes by.
 local list,wide={},#v.rows>1 and M.least or 40
 local signs=false
 for _,r in ipairs(v.rows) do signs=signs or M.icons[r.does]~=nil end
 for i,r in ipairs(v.rows) do
  local tag=M.tags[r.does] or r.label:match("^%b[]")
  local text=M.tags[r.does] and tag.." "..r.label or r.label
  local lines=line(text,M.wide,measure)
  for _,t in ipairs(lines) do wide=math.max(wide,measure("thin",t)*M.size) end
  list[i]={lines=lines,tag=tag,icon=M.icons[r.does],h=M.row+(#lines-1)*M.more}
 end
 local first=v.first or 1
 local last=math.min(#list,first+M.shown-1)
 local tall=0
 for i=first,last do tall=tall+list[i].h+(i>first and M.gap or 0) end
 local keys=even(v.keys and room({{key="4"}},measure) or room(v.select,measure))
 local many=#list>1
 local name=v.name:upper()
 local called=math.ceil(measure("giant",name)*NAME)
 local wl=v.leave and many and room(v.leave,measure)
 local tw=measure("thin","Leave")*.58
 local side=even(math.max(called,wl and wl+tw or 0)+18)
 local inset=signs and 28 or 10
 local w=even(wide+inset+12)
 -- From left to right: frame, name plate, rail, buttons, rows, frame.
 local inner=side+6+4+keys+4+w+M.pad
 local x=even(M.middle-inner/2)
 local y=even(M.bottom-tall)
 local rail=x+side
 local text=rail+6+4+keys+4
 local top,high=y-M.pad,tall+2*M.pad
 local fx,fy,fw,fh=x-M.edge,top-M.edge,inner+2*M.edge,high+2*M.edge
 -- It opens a little from the middle. Only the frame moves: letters that are moved shift against each other.
 local shut=v.age and even(12*(1-a)) or 0
 -- The frame and what is in it are one sheet of the same see-through black, without a seam.
 if M.trim then
  local k,X,W=CORNER,fx+shut,fw-2*shut
  shade(X,fy,W,fh,BLACK,BLACK,M.clear).sheet=true
  -- A little light on the black just inside the upper edge.
  local half=even(W/2)-k
  shade(X+k,fy+8,half,14,WHITE,WHITE,0,34,0,0);shade(X+k+half,fy+8,W-2*k-half,14,WHITE,WHITE,34,0,0,0)
  rod(X+k-1,fy+4,W-2*k+2,2);rod(X+k-1,fy+fh-6,W-2*k+2,2)
  if fh>2*k then rod(X+4,fy+k-1,2,fh-2*k+2);rod(X+W-6,fy+k-1,2,fh-2*k+2,true) end
  for i,letter in ipairs({"A","B","K","L"}) do
   write(letter,"carfx",TRIM,i%2==1 and X or X+W-k,i<3 and fy or fy+fh-k,WHITE)
   ops[#ops].trim=true
  end
 else
  local k=22
  local X,W,silver=fx+shut,fw-2*shut,{210,208,214}
  for _,p in ipairs({{"tl",0,0,k,k},{"t",k,0,W-2*k,k},{"tr",W-k,0,k,k},{"l",0,k,k,fh-2*k},{"r",W-k,k,k,fh-2*k},
   {"bl",0,fh-k,k,k},{"b",k,fh-k,W-2*k,k},{"br",W-k,fh-k,k,k},{"c",k,k,W-2*k,fh-2*k}}) do
   if p[4]>0 and p[5]>0 then art("ui_dialog_box_"..p[1],X+p[2],fy+p[3],p[4],p[5],silver,M.clear) end
  end
 end
 ops.box={box=true,x=fx,y=fy,w=fw,h=fh}
 -- Only where there is room for it between the name and the button below.
 local free=tall-22-(wl and M.row or 0)
 if free>=44 then
  -- The Saints' fleur in the frame's chrome (carfx I, 124 pixels), or the menus' own dark one without the font.
  if M.trim then write("I","carfx",42/124,x+(side-42)/2,y+22+even((free-42)/2),WHITE).fleur=true
  else art("ui_menu_respect_ico",x+even((side-40)/2),y+22+even((free-42)/2),40,42,{150,148,154},70) end
 end
 -- Gold letters: a dark lower and a bright upper edge look out from under the face.
 do
  local nx=x+(side-called)/2
  write(name,"giant",NAME,nx+1,y+3,BLACK,200)
  write(name,"giant",NAME,nx,y+2,{132,82,8})
  write(name,"giant",NAME,nx,y-1,{255,250,226})
  write(name,"giant",NAME,nx,y+1,GOLD)
 end
 if wl then
  local lx,ly=math.floor(x+(side-wl-tw)/2),y+tall-M.row
  buttons(v.leave,lx,ly)
  write("Leave","thin",.58,lx+wl+1,ly+4,WHITE)
 end
 -- A silver line that runs out at both ends, or the menus' scroll bar for a long list.
 if #list>M.shown then
  local h=even(math.max(18,tall*M.shown/#list))
  shade(rail+2,y,2,tall,{150,148,154},{150,148,154},90)
  art("ui_menu_scroll_bar",rail,y+even((tall-h)*(first-1)/(#list-M.shown)),6,h)
 else
  local half=even(tall/2)
  shade(rail+4,y,1,half,BLACK,BLACK,0,0,170,170);shade(rail+4,y+half,1,tall-half,BLACK,BLACK,170,170,0,0)
  shade(rail+2,y,2,half,{196,194,200},{196,194,200},20,20,190,190)
  shade(rail+2,y+half,2,tall-half,{196,194,200},{196,194,200},190,190,20,20)
 end
 -- How long there is to answer, and the menus' lily on top of a list.
 local mid=fx+fw/2
 if v.left then clock(fx+22+shut,fy+(M.trim and 2 or 4),fw-44-2*shut,math.max(0,math.min(1,v.left))) end
 if many then
  -- The same ornament in the frame's chrome, 258 pixels for 172 units, in two halves. It lies on the frame: its own
  -- dark edge and the soft shadow below it are in the picture.
  if M.trim then
   write("d","carfx",2/3,even(mid)-86,fy-12,WHITE).lily=true
   write("e","carfx",2/3,even(mid),fy-12,WHITE).lily=true
  else art("ui_menu_ornate_0",even(mid)-86,fy-12,172,32,{168,168,172}) end
 end
 -- The rows.
 local spots,at={},y
 for i=first,last do
  spots[i]={y=at,h=list[i].h}
  at=at+list[i].h+M.gap
 end
 -- A groove between the rows: a dark cut with light on its lower lip, and a bright notch at both ends that runs out into it.
 for i=first,last-1 do
  local gy,half=spots[i].y+spots[i].h,even(w/2)
  shade(text,gy,w,1,BLACK,BLACK,220).groove=true
  shade(text,gy+1,half,1,{178,176,186},{178,176,186},150,60)
  shade(text+half,gy+1,w-half,1,{178,176,186},{178,176,186},60,150)
  shade(text,gy,28,2,{236,236,242},{150,148,158},230,0).notch=true
  shade(text+w-28,gy,28,2,{236,236,242},{150,148,158},0,230).notch=true
 end
 -- The gold bar, on its way from the row it was on.
 local goal=spots[v.cursor]
 if goal then
  local from=spots[v.from or 0]
  local k=from and math.max(0,math.min(1,v.way or 1)) or 1
  k=1-(1-k)*(1-k)
  local by,bh=goal.y,goal.h
  if k<1 then by,bh=from.y+(goal.y-from.y)*k,from.h+(goal.h-from.h)*k end
  strip(GOLDEN,text,by,w,bh,"gold")
  ops.bar={x=text,y=by,w=w,h=bh}
  -- It lights up when it is picked, and a little when it arrives somewhere.
  local lit=math.max(190*(v.press or 0),v.age and v.landed and v.landed<M.spark and 80*(1-v.landed/M.spark) or 0)
  if lit>0 then shade(text,by,w,bh,WHITE,{255,240,190},lit) end
  goal.covered=k>.5
 end
 ops.rows={}
 for i=first,last do
  local r,sp=list[i],spots[i]
  local on=i==v.cursor and sp.covered
  y=sp.y
  ops.rows[#ops.rows+1]={x=text,y=y,w=w,h=r.h,on=on}
  local by=y+math.floor((r.h-M.row)/2)
  if v.keys then buttons({{key=tostring(i)}},rail+10,by)
  elseif i==v.cursor and v.select then buttons(v.select,rail+10,by) end
  if r.icon then
   local arrow=r.icon=="ui_menu_arrow_left"
   art(r.icon,text+(arrow and 9 or 6),by+(arrow and 5 or 2),arrow and 10 or 18,arrow and 12 or 18,on and arrow and BLACK or nil)
  end
  for j,t in ipairs(r.lines) do
   local tx,ty=text+inset,y+2+(j-1)*M.more
   local tag=j==1 and r.tag and t:sub(1,#r.tag)==r.tag and r.tag
   if tag and not on then
    write(tag,"thin",M.size,tx,ty,GOLD)
    tx,t=tx+measure("thin",tag)*M.size,t:sub(#tag+1)
   end
   if t~="" then write(t,"thin",M.size,tx,ty,on and BLACK or PALE) end
  end
 end
 return ops
end
-- Somebody close by. text: the button or key that talks.
function M.prompt(name,text,device,baked,measure)
 return M.draw({name=name,rows={{label="Talk"}},cursor=1,select=M.buttons(text,device or "keys",baked)},measure)
end

-- ------------------------------------------------------------ the buttons
-- In the car only the D-pad is ours: up and down move, right answers. On foot A answers and B leaves.
local C={}
C.__index=C
local UP,DOWN,LEFT,RIGHT,A,B=1,2,4,8,0x1000,0x2000
function M.new(car) return setmetatable({car=car,held=0,release=0,cursor=1,first=1,age=0},C) end
function C:reset() self.cursor,self.first,self.age,self.press=1,1,0,nil;self.from,self.way,self.landed,self.out=nil,nil,nil,nil end
function C:hide() self.up,self.press=false,nil end
-- It goes the way it came, only quicker. picked: the row lights up as it does.
function C:leave(picked)
 self:hide()
 if self.view and not require("inner_motion").steady() then self.out,self.picked=0,picked end
end
-- What is still to be seen of a box that has left, or nothing. It takes no buttons any more.
function C:fading(dt,measure)
 if not self.out then return end
 self.out=self.out+(dt or M.out)
 local k=self.out/M.out
 if k>=1 or self.up or not self.view then self.out,self.view=nil,nil;return end
 local v=self.view
 v.alpha,v.from,v.landed,v.press=1-k*k,nil,nil,self.picked and 1-k or nil
 return M.draw(v,measure)
end
-- Called for every read of the pad: it only notes what was pressed. Returns what the game must not see.
function C:pad(buttons,blocked)
 local mine=self.car and 15 or 0x300F
 local edge=buttons&~self.held
 self.held=buttons
 self.release=self.release&buttons
 if blocked then self.up,self.press=false,nil end
 if not self.up then return self.release end
 -- With a shoulder button held it is somebody else's shortcut.
 if not self.press and buttons&0x300==0 then
  for _,b in ipairs({UP,DOWN,self.car and RIGHT or A,not self.car and B or nil}) do
   if edge&mine==b then self.press=b end
  end
 end
 self.release=self.release|(buttons&mine)
 return mine
end
-- n rows. key(name): pressed now. Returns "move", "back", or "pick" with the row.
function C:step(n,key,talk)
 local p=self.press
 self.press=nil
 local function hit(k) return key and k and k~="" and key(k) end
 if n<=M.shown then for i=1,n do if hit(tostring(i)) then return "pick",i end end end
 if not self.car then
  p=p or hit("UP") and UP or hit("DOWN") and DOWN or (hit("ENTER") or hit(talk)) and A or hit("BACKSPACE") and B
 end
 self.cursor=math.max(1,math.min(n,self.cursor))
 if p==UP or p==DOWN then
  if n<2 then return end
  self.from,self.way,self.landed=self.cursor,0,0
  self.cursor=(self.cursor-1+(p==UP and -1 or 1))%n+1
  self:follow(n)
  return "move"
 end
 if p==B then return "back" end
 if p==A or p==RIGHT then return "pick",self.cursor end
end
function C:follow(n)
 self.cursor=math.max(1,math.min(n,self.cursor))
 self.first=math.max(1,math.min(self.first,self.cursor,math.max(1,n-M.shown+1)))
 if self.cursor>self.first+M.shown-1 then self.first=self.cursor-M.shown+1 end
end
-- look: device, baked, and talk (the key that also answers on foot).
function C:ops(name,rows,left,dt,look,measure)
 self.up,self.out=true,nil
 self:follow(#rows)
 self.age=self.age+(dt or M.fade)
 -- With the HUD's movement switched off the bar is simply there.
 if self.way then
  self.way=self.way+(dt or M.glide)/M.glide
  if self.way>=1 or require("inner_motion").steady() then self.from,self.way=nil,nil end
 end
 if self.landed then self.landed=self.landed+(dt or M.spark) end
 local device=look and look.device or "keys"
 local baked=look and look.baked
 local numbers=self.car and device=="keys"
 local v={name=name,rows=rows,first=self.first,from=self.from,way=self.way,landed=self.landed,left=left,age=not require("inner_motion").steady() and self.age or nil,alpha=math.min(1,self.age/M.fade),keys=numbers,cursor=not numbers and self.cursor or nil}
 if not numbers then v.select=M.buttons(self.car and "RIGHT" or device=="keys" and (look and look.talk or "ENTER") or "A",device,baked) end
 if not self.car then v.leave=M.buttons(device=="keys" and "BKSP" or "B",device,baked) end
 self.view=v
 return M.draw(v,measure)
end
return M
