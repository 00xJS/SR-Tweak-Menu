-- What Inner Circle draws besides its messages (inner_card.lua): the mission panel at the top left, an
-- objective for a moment low in the middle, and under it the talk prompt with what somebody says.
-- measure(font,text) is the text's width at the font's own size.
local Choice=require("inner_choice")
local M={say=632,step=22,wide=560,size=14/20}
local FONT="thin"
local WHITE={255,255,255,255}
M.key={52,213,255}      -- the colour the missions give the word that matters
M.gold={255,204,70}     -- whoever says it
-- The one word of a place that matters: "the liquor store by the Docks" is a liquor store.
function M.keyword(where)
 local s=where:gsub("^the ",""):gsub("^side of the ",""):gsub("^entrance to ","")
 for _,cut in ipairs({" on the "," by the "," in the "," at the "," in "," Downtown"}) do
  local i=s:find(cut,1,true)
  if i and i>1 then s=s:sub(1,i-1) end
 end
 return s
end
-- The headings' letters are capitals only.
local kinds={favor="FAVOR",ride="CRUISIN'"}
function M.title(kind,name) return kinds[kind].." ("..name:upper()..")" end
-- 0:00, rounded up, so that it ends when it says so.
function M.clock(seconds)
 local n=math.max(0,math.ceil(seconds-1e-6))
 return string.format("%d:%02d",n//60,n%60)
end
-- The outline fonts hold only the edge of the letters. The game draws that first and the plain font on
-- the same spot after it, and so does this.
local function edged(ops,text,font,size,x,y,colour,align)
 ops[#ops+1]={text=text,font=font.."_outline",size=size,x=x,y=y,align=align,colour={0,0,0,colour[4]}}
 ops[#ops+1]={text=text,font=font,size=size,x=x,y=y,align=align,colour=colour}
end
-- The missions' own box (user_interface.xtbl, "Activity HUD", and 822D9118, which draws it): the disc is 72 across with
-- its middle 500 left and 250 up from the middle of the screen, the words start 39 right of that, the box starts 36
-- left of the words, behind the disc, and grows up and down from y 113.
M.at={140,110,179,113}
-- With a line or two it is as large as theirs. With more under the title the letters, the rows and the bar are
-- smaller, so that a ride's box ends up as high as the missions' own fullest one (86) and not much wider.
local FULL={title=32,meter=24,line=24,text=.75,big=.75,bar=205,up=3}
local TIGHT={title=27,meter=17,line=18,text=.58,big=.64,bar=150,up=2}
local GREY={220,220,220,255}
-- The game cuts the box and its scrolls away under the disc (hud_act_circle_mask holds back what is drawn there).
-- Here they are drawn in slices that end under the disc's solid black edge, 32 to 35 from its middle.
-- disc: its middle and how large it is, 1 for the game's own size.
local function outside(ops,disc,id,x,y,w,h)
 local cx,cy,RIM=disc[1],disc[2],33.5*disc[3]
 local function reach(a) return math.sqrt(math.max(0,RIM*RIM-(a-cx)^2)) end
 local right=math.min(x+w,cx+RIM)
 local cuts={x,x+w}
 local function cut(a) if a>x and a<right then cuts[#cuts+1]=a end end
 if y<cy+RIM and y+h>cy-RIM then
  for k=-90,90,15 do cut(cx+RIM*math.sin(math.rad(k))) end
  -- Where the disc's edge meets the upper and the lower edge.
  for _,e in ipairs({y,y+h}) do local d=RIM*RIM-(e-cy)^2;if d>0 then cut(cx-math.sqrt(d));cut(cx+math.sqrt(d)) end end
  if cx+RIM>x and cx+RIM<x+w then cuts[#cuts+1]=cx+RIM end
 end
 table.sort(cuts)
 local function piece(a,b,ya,yb,za,zb)
  if za-ya<.01 and zb-yb<.01 then return end
  local function part(n) return math.max(0,math.min(1,n)) end
  local u,v=part((a-x)/w),part((b-x)/w)
  local top,low=math.min(ya,yb),math.max(za,zb)
  ops[#ops+1]={image=id,x=a,y=top,w=b-a,h=low-top,colour={128,128,128,255},
   points={{a,ya},{b,yb},{a,za},{b,zb}},uv_points={{u,part((ya-y)/h)},{v,part((yb-y)/h)},{u,part((za-y)/h)},{v,part((zb-y)/h)}}}
 end
 for i=1,#cuts-1 do
  local a,b=cuts[i],cuts[i+1]
  if b-a>.01 then
   if math.abs((a+b)/2-cx)>=RIM then piece(a,b,y,y,y+h,y+h)
   else
    local ra,rb=reach(a),reach(b)
    local function inside(v) return math.max(y,math.min(y+h,v)) end
    piece(a,b,y,y,inside(cy-ra),inside(cy-rb))
    piece(a,b,inside(cy+ra),inside(cy+rb),y+h,y+h)
   end
  end
 end
end
-- title; part (0 to 1) and label for a meter; timer, a clock text; count, a counter's text;
-- slot: this outing has bonuses, so their line keeps its room; bonus={text,alpha}.
function M.panel(p,measure)
 local cx,cy,x,middle=M.at[1],M.at[2],M.at[3],M.at[4]
 local label=p.part and (p.label or "Satisfaction")
 -- A bonus stands behind the time, when there is a time.
 local own=p.slot and not p.timer
 local rows=(p.timer and 1 or 0)+(p.count and 1 or 0)+(own and 1 or 0)
 local tight=p.part~=nil and p.part~=false or rows>1
 local ROW=tight and TIGHT or FULL
 local SMALL=ROW.text
 local bar=label and math.ceil(measure("thin",label)*SMALL)+(tight and 9 or 12)
 if p.health then
  for _,meter in ipairs(p.health) do
   bar=math.max(bar or 0,math.ceil(measure("thin",meter.name)*SMALL)+(tight and 9 or 12))
  end
 end
 local w=math.max(205,math.ceil(measure("giant",p.title)*ROW.big)+10,bar and bar+ROW.bar+10 or 0,p.count and math.ceil(measure("thin",p.count)*SMALL)+10 or 0)
 w=math.min(w,401)
 w=w+(w+1)%2
 local h=ROW.title+(p.part and ROW.meter*(p.health and #p.health or 1) or 0)+(p.timer and ROW.line or 0)+(p.count and ROW.line or 0)+(own and ROW.line or 0)+6
 h=h+(2-h)%4        -- (so that the upper and the lower edge are on even places)
 local y=middle-h/2
 local ops={width=w,high=h,bar=bar and x+bar}
 -- The missions' box holds a line or two. On a taller one the disc and the scrolls grow along, or they would look lost.
 -- The disc keeps its distance to the words and its middle goes to the box's.
 local big=math.max(0,math.min(1,(h-62)/48))
 local k,d=1+.36*big,1+math.max(0,math.min(.45,.62*(h-62)/48))        -- the scrolls, the disc
 cx,cy=x-3-36*d,cy+(middle-cy)*big
 local disc={cx,cy,d}
 local left=math.floor(cx+3.5)
 local function art(id,ax,ay,aw,ah,colour) ops[#ops+1]={image=id,x=ax,y=ay,w=aw,h=ah,colour=colour or {128,128,128,255}} end
 local function write(text,font,dy,colour,dx) dx=dx or 0;edged(ops,text,font,math.min(font=="giant" and ROW.big or SMALL,(w-4-dx)/math.max(1,measure(font,text))),x+dx,y+dy,colour) end
 -- In the game's order.
 art("hud_act_box_tr",x+w-16,y,16,16)
 outside(ops,disc,"hud_act_box_c",left,y,x+w-16-left,16)
 outside(ops,disc,"hud_act_box_c",left,y+16,x+w-left,h-16)
 -- (one lower than the game has it: its soft lower edge leaves a light line above the box on larger screens)
 -- On a tall box the disc no longer covers the scroll's flat end, so its tip (15 pixels in) meets the box's corner.
 outside(ops,disc,"hud_act_ornate_top",x-60+(left-15*k-x+60)*big,y-20*k+1,199*k,25*k)
 outside(ops,disc,"hud_act_ornate_bottom_left",x-10,y+h,125*k,16*k)
 outside(ops,disc,"hud_act_ornate_bottom_right",x+w-87*k,y+h-5*k,87*k,19*k)
 art("hud_act_circle_ornate",cx-52.5*d,cy-35.5*d,61*d,87*d)
 art("hud_act_circle",cx-36*d,cy-36*d,72*d,72*d)
 art("act_ico_saints",cx-32*d,cy-32*d,64*d,64*d)
 write(p.title,"giant",0,WHITE)
 local row=ROW.title
 if p.part then
  for _,meter in ipairs(p.health or {{name=label,part=p.part}}) do
  write(meter.name,"thin",row-ROW.up,GREY)
  -- The native track is 205 x 6. The fill is cropped, so its shading stays where it is.
  local long=ROW.bar
  local width=math.max(0,math.min(long,math.floor(long*meter.part+.5)))
  local at=y+row+(tight and 6 or 9)
  art("hud_act_bar_bg",x+bar,at,long,6)
  if width>0 then
   art("hud_act_bar_fill",x+bar,at,width,6,p.health and {207,24,18,255} or {155,122,12,255})
   ops[#ops].part={0,0,205*width/long,6}
  end
  row=row+ROW.meter
  end
 end
 local b=p.slot and p.bonus
 local alpha=b and math.floor(255*math.max(0,math.min(1,b.alpha or 1))+.5) or 0
 for _,text in ipairs({p.timer or false,p.count or false}) do
  if text then
   write(text,"thin",row-ROW.up,GREY)
   if text==p.timer and alpha>0 then write(b.text,"thin",row-ROW.up,{255,214,92,alpha},bar or math.ceil(measure("thin","00:00")*SMALL)+9) end
   row=row+ROW.line
  end
 end
 if own and alpha>0 then write(b.text,"thin",row-ROW.up,{255,214,92,alpha}) end
 return ops
end
-- An objective the way the missions tell theirs: one line, the word that matters in their colour.
-- alpha 0 to 1. key: a word, or a list of them.
function M.notice(text,key,alpha,measure)
 local a=math.floor(255*math.max(0,math.min(1,alpha))+.5)
 if a==0 then return end
 local x,y,size=640,498,.9
 local H=package.loaded.gta6_mission
 local C=package.loaded.hud_settings
 if H and H.anchor and C and (C.preview or C.values.design)==5 then x,y=H.anchor();size=size*(C.values.g6_obj_size or 100)/100 end
 local total=measure(FONT,text)
 size=math.min(size,940/math.max(1,total))
 local parts,from={},1
 for _,k in ipairs(type(key)=="table" and key or {key}) do
  local i,j=text:find(k,from,true)
  if i then
   parts[#parts+1]={text:sub(from,i-1)}
   parts[#parts+1]={text:sub(i,j),true}
   from=j+1
  end
 end
 parts[#parts+1]={text:sub(from)}
 local ops={}
 local left=x-total*size/2
 for _,v in ipairs(parts) do
  if v[1]~="" then
   local c=v[2] and M.key or WHITE
   edged(ops,v[1],FONT,size,left,y,{c[1],c[2],c[3],a})
   left=left+measure(FONT,v[1])*size
  end
 end
 return ops
end
-- One line, or two of about the same length. Measured by the word: the module that measures keeps
-- every piece of text it is asked about.
local last,lines
local function split(text,measure)
 if text==last then return lines end
 local word,total,gap={},0,measure(FONT," ")*M.size
 for w in text:gmatch("%S+") do
  word[#word+1]={w,measure(FONT,w)*M.size}
  total=total+word[#word][2]+(#word>1 and gap or 0)
 end
 last,lines=text,{text}
 if total<=M.wide then return lines end
 local left,best,at=-gap,nil,nil
 for i=1,#word-1 do
  left=left+word[i][2]+gap
  local longer=math.max(left,total-left-gap)
  if not best or longer<best then best,at=longer,i end
 end
 if at then
  local a,b={},{}
  for i,w in ipairs(word) do local side=i<=at and a or b;side[#side+1]=w[1] end
  lines={table.concat(a," "),table.concat(b," ")}
 end
 return lines
end
-- ask is the talk prompt: {name=,button=,look=}. who says text, or it is said by nobody. Either can be missing,
-- and neither moves the other. alpha: how solid the words are, 0 to 1 (inner_subtitle.lua).
-- drop: how much lower than usual, while the name of the car stands there.
function M.low(ask,who,text,measure,alpha,drop)
 local say=M.say+(drop or 0)
 local ops={}
 if ask then
  local look=ask.look or {}
  ops=Choice.prompt(ask.name,ask.button,look.device,look.baked,measure)
 end
 if text then
  local list=split((who and who..": " or "")..text,measure)
  local a=math.floor(255*math.max(0,math.min(1,alpha or 1))+.5)
  local function put(part,x,row,c) edged(ops,part,FONT,M.size,x,say+(row-1)*M.step,{c[1],c[2],c[3],a},"center") end
  for i,line in ipairs(list) do
   local name=i==1 and who and who..": "
   if name and line:sub(1,#name)==name then
    local rest=line:sub(#name+1)
    local a1,a2=measure(FONT,name)*M.size,measure(FONT,rest)*M.size
    local left=640-(a1+a2)/2
    put(name,left+a1/2,i,M.gold)
    put(rest,left+a1+a2/2,i,WHITE)
   else put(line,640,i,WHITE) end
  end
  -- Where the words are, for whatever else the game wants to write there (gta6_mission.lua).
  ops.said={say,say+(#list-1)*M.step+36*M.size}
 end
 if #ops>0 then return ops end
end
return M
