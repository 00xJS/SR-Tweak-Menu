-- Stock hud_sheet_08. Laid out at the picture's own size with its corner at 912, 226, then made smaller and
-- put in the lower right of the 1280 x 720 screen.
-- scale: the phone's size, 1 is the picture's own. right, bottom: the corner it stands in.
local H={x=912,y=226,w=311,h=446,scale=.66,right=1236,bottom=676}
-- Where it is when it is out: left, top, right, bottom.
function H.rect() return {H.right-H.w*H.scale,H.bottom-H.h*H.scale,H.right,H.bottom} end
-- Dark selection, near-black status/soft keys, header, shaded LCD, signal/accent.
H.themes={
 {"Original Blue",{5,25,46},{4,16,29},{10,44,76},{16,73,116},{132,219,255}},
 {"Saints Purple",{27,10,49},{18,6,32},{50,20,83},{70,34,114},{224,177,255}},
 {"Pearl White",{36,42,51},{23,26,31},{57,64,75},{169,179,190},{241,246,255}},
 {"Sunset Orange",{53,18,3},{33,12,3},{88,33,6},{128,47,6},{255,200,133}},
 {"Olive Green",{10,34,23},{6,23,15},{21,54,37},{41,76,56},{167,242,189}}
}
-- The whole display, one pixel past the stock blue on every side. Inside it: status, header, list, soft keys.
H.screen={42,94,223,234}
local X,Y,W=42,94,223
local HEAD,LIST,KEYS,BOTTOM=126,154,296,328
local SIZE,STEP,ROW=.76,21,28
local white={255,255,255,255}
local ink={15,19,32,255}
-- The average of the stock LCD's woven picture, which a theme tints.
local weave={70,165,218}
local function clean(s) return tostring(s or ""):gsub("[^ -~]","?"):sub(1,240) end
-- Whole words, and never wider than room.
function H.wrap(s,room,size,font,width)
 local lines,line={},nil
 for word in clean(s):gmatch("%S+") do
  local longer=line and line.." "..word or word
  if line and width(font,longer)*size>room then lines[#lines+1],line=line,word else line=longer end
 end
 lines[#lines+1]=line or ""
 return lines
end
-- The pieces at the picture's own size.
function H.layout(v,width)
 local ops={}
 local x,y=H.x,H.y
 local function image(name,a,b,w,h,c,part)
  local op={image=name,x=x+a,y=y+b,w=w,h=h,colour=c,part=part}
  ops[#ops+1]=op
  return op
 end
 -- One light pixel of the case, tinted: 128 leaves the picture as it is.
 local function tint(c) return {math.floor(c[1]*.52),math.floor(c[2]*.52),math.floor(c[3]*.52),255} end
 local function panel(a,b,w,h,c,to)
  if v.fallback then return end
  local op=image("phone_base",a,b,w,h,tint(c),{30,150,1,1})
  if to then local p,q=tint(c),tint(to);op.colours={p,p,q,q} end
  return op
 end
 local function blend(a,b,k)
  local c={}
  for i=1,3 do c[i]=math.floor(a[i]+(b[i]-a[i])*k) end
  return c
 end
 local digital=v.digital or "thin"
 local function text(s,a,b,size,room,c,right)
  s=clean(s)
  if s=="" then return end
  if width(digital,s)*size>room then
   local lo,hi=0,#s
   while lo<hi do local mid=(lo+hi+1)//2
    if width(digital,s:sub(1,mid).."...")*size<=room then lo=mid else hi=mid-1 end
   end
   s=s:sub(1,lo):gsub("%s+$","").."..."
  end
  if right then a=a-width(digital,s)*size end
  ops[#ops+1]={text=s,x=x+a,y=y+b,size=size,font=digital,colour=c or white}
 end
 -- Wrapped once for each view, not on every frame.
 if v.wrapFont~=digital then v.wrapped,v.wrapFont={},digital end
 local function wrap(s,room)
  local key=room.."\0"..tostring(s)
  v.wrapped[key]=v.wrapped[key] or H.wrap(s,room,SIZE,digital,width)
  return v.wrapped[key]
 end
 local theme=H.themes[v.theme] or H.themes[1]
 local hover,edge,header,lcd,accent=table.unpack(theme,2,6)
 local light=lcd[1]>140 and not v.fallback
 local fg=light and ink or white
 if v.fallback then image("ui_menu_box_base_c",X-3,Y-1,W+6,BOTTOM-Y+2,{128,128,128,242})
 else image("phone_base",0,0,311,446) end
 panel(X,Y,W,HEAD-Y,edge,blend(edge,header,.45))
 panel(X,HEAD,W,LIST-HEAD,header)
 panel(X,LIST,W,KEYS-LIST,lcd)
 if not light and not v.fallback then
  -- The stock screen's own weave in the theme's shade.
  local op=ops[#ops]
  op.part={47,131,212,142}
  op.colour={}
  for i=1,3 do op.colour[i]=math.min(255,math.floor(lcd[i]*128/weave[i]+.5)) end
  op.colour[4]=255
 end
 panel(X,KEYS,W,BOTTOM-KEYS,blend(edge,header,.3),edge)
 panel(X,LIST-1,W,1,edge)
 if not v.fallback then
  -- The stock display has rounded corners.
  for _,c in ipairs({{X,Y},{X+W-2,Y},{X,BOTTOM-2},{X+W-2,BOTTOM-2}}) do panel(c[1],c[2],2,2,{8,8,8}) end
  if not v.icons then
   for i=0,3 do panel(53+i*5,114-i*3,3,4+i*3,accent) end
   panel(81,105,22,13,accent)
   panel(103,109,2,5,accent)
  end
 end
 -- The small pictures come from the mod's own font of pictures (build_carfx_font.py, n o p), white, half size.
 local function icon(letter,a,b)
  if v.icons and not v.fallback then ops[#ops+1]={text=letter,font="carfx",size=.5,x=x+a,y=y+b,colour={accent[1],accent[2],accent[3],255}} end
 end
 icon("p",52,102);icon("n",80,102)
 text(v.time,254,101,.77,90,white,true)
 local unread=math.min(99,v.unread or 0)
 if unread>0 then
  if not v.fallback then
   if v.icons then icon("o",113,102) else panel(115,106,17,11,accent) end
  end
  text(unread,140,101,.77,34,white)
 end
 local side=v.counter and width(digital,v.counter)*.74 or 0
 text(tostring(v.title):upper(),53,130,.76,196-side,white)
 if v.counter then text(v.counter,254,130,.74,90,white,true) end
 -- first..last of total, in the gutter at the right.
 local function scrollbar(first,shown,total,down)
  if v.fallback or shown>=total then return end
  local h,y0=136-(down or 0),157+(down or 0)
  local size=math.max(18,math.floor(h*shown/total))
  panel(258,y0,4,h,light and {126,136,148} or header)
  panel(258,y0+math.floor((h-size)*(first-1)/(total-shown)+.5),4,size,light and edge or accent)
 end
 if v.keypad then
  -- The game's own keypad (phone_btn_*), its keys and legends in the theme's colours: that picture is only blue.
  text(v.digits=="" and "_" or v.digits,250,156,.95,194,fg,true)
  panel(X,181,W,BOTTOM-181,edge)
  local rim,dim,lit=blend(edge,accent,.38),blend(edge,accent,.72),blend(header,accent,.42)
  -- Laid out in whole units of the screen, so every key and every line comes out alike.
  local u=1/H.scale
  local function key(i,a,b,w,h,name,letters)
   a,b,w,h=a*u,b*u,w*u,h*u
   local on=i==v.index
   local shade=on and white or {dim[1],dim[2],dim[3],255}
   if v.fallback then name,shade=on and "["..name.."]" or name,on and {255,208,89,255} or white end
   panel(a,b,w,h,on and accent or rim)
   panel(a+u,b+u,w-2*u,h-2*u,on and lit or edge)
   text(name,a+8,b+3,.8,w-10,shade)
   if letters and not v.fallback then text(letters,a+26,b+3,.52,w-26,shade) end
  end
  local letters={"","ABC","DEF","GHI","JKL","MNO","PRS","TUV","WXY","","OPER",""}
  for i,name in ipairs({"1","2","3","4","5","6","7","8","9","*","0","#"}) do key(i,31+(i-1)%3*48,122+(i-1)//3*19,46,17,name,letters[i]) end
  key(13,31,198,70,17,"CALL");key(14,103,198,70,17,"CLR/END")
  return ops
 end
 if v.body then
  local lines=wrap(v.body,192)
  -- With more texts before or after this one, the last line says which way they are.
  local most=(v.older or v.newer) and 5 or 6
  v.maxScroll=math.max(1,#lines-most+1)
  local first=math.max(1,math.min(v.scroll or 1,v.maxScroll))
  for i=first,math.min(first+most-1,#lines) do text(lines[i],53,161+STEP*(i-first),SIZE,194,fg) end
  if v.fallback and v.maxScroll>1 then text(first.."/"..v.maxScroll,254,275,.6,45,fg,true) end
  scrollbar(first,most,#lines)
  if most==5 then
   local tint=light and edge or accent
   if v.older then text("< Older",53,161+STEP*5+2,.66,90,tint) end
   if v.newer then text("Newer >",250,161+STEP*5+2,.66,90,tint,true) end
  end
 else
  local rows=v.rows
  -- What the Audio Player is on, above its list: a sign made of light pixels, and the song.
  local strip=v.now and 28 or 0
  if v.now then
   panel(X,LIST,W,strip,edge)
   -- Each part of the arrow starts at its left edge: side by side, thin gaps would show between them.
   if v.now.state=="playing" then for i=0,5 do panel(53,LIST+8+i,2+i*2,12-i*2+(i==5 and .5 or 0),accent) end
   elseif v.now.state=="paused" then panel(53,LIST+8,4,12,accent);panel(60,LIST+8,4,12,accent)
   else panel(53,LIST+9,10,10,accent) end
   text(v.now.text,72,LIST+4,SIZE,184,white)
  end
  local function room(r) return 192-(r.badge and 34 or 0)-(r.swatch and 26 or 0)-(r.dot and 14 or 0) end
  -- The selected one opens up, so a long reply can be read before it is sent.
  local picked=wrap(rows[v.index].label,room(rows[v.index]))
  local count=math.min(5,#picked)
  local function height(i) return i==v.index and ROW+STEP*(count-1) or ROW end
  local limit=KEYS-LIST-2-strip
  local first,used=v.index,height(v.index)
  while first>1 and v.index-first<2 and used+ROW<=limit do first=first-1;used=used+ROW end
  local last=v.index
  while last<#rows and used+ROW<=limit do last=last+1;used=used+ROW end
  while first>1 and used+ROW<=limit do first=first-1;used=used+ROW end
  local bar=(first>1 or last<#rows) and not v.fallback
  local top=LIST+strip
  for i=first,last do
   local r=rows[i]
   local active=i==v.index
   local h=height(i)
   local shade=active and (v.fallback and {255,208,89,255} or white) or fg
   if active then
    panel(X,top,bar and 213 or W,h-1,hover)
    panel(X,top,3,h-1,accent)
    if v.fallback then image("ui_menu_box_edge",X,top+h-3,W,2,{128,128,128,255}) end
    for n=1,count do text(picked[n]..(n==count and count<#picked and "..." or ""),53,top+4+STEP*(n-1),SIZE,room(r)+2,shade) end
   else text(r.label,53,top+4,SIZE,room(r)+2,shade) end
   local mark=(light and not active) and edge or accent
   if r.dot then panel(r.swatch and 220 or 244,top+11,6,6,mark) end
   if r.badge then text(r.badge,250,top+4,SIZE,30,shade,true) end
   if r.swatch then
    local t=H.themes[r.swatch]
    panel(232,top+8,18,11,(light and not active) and t[4] or t[6])
   end
   top=top+h
  end
  if bar then scrollbar(first,last-first+1,#rows,strip) end
 end
 text(v.left or "Select",53,302,.72,112)
 text(v.right or "Back",254,302,.72,82,white,true)
 return ops
end
-- progress: 0 is below the edge of the screen, 1 is in place. It only ever moves straight up and down.
function H.draw(v,width)
 local ops=H.layout(v,width)
 local k,r=H.scale,H.rect()   -- (r: left, top)
 -- Edges fall on whole units, so that panels that met still meet. The way down is not rounded: it would shake.
 local function X(a) return math.floor(r[1]+(a-H.x)*k+.5) end
 local function Y(a) return math.floor(r[2]+(a-H.y)*k+.5) end
 local down=(1-(v.progress or 1))*(722-r[2])
 for _,op in ipairs(ops) do
  if op.points then
   for i,p in ipairs(op.points) do op.points[i]={r[1]+(p[1]-H.x)*k,r[2]+(p[2]-H.y)*k+down} end
  end
  if op.text then op.x,op.y,op.size=r[1]+(op.x-H.x)*k,r[2]+(op.y-H.y)*k+down,op.size*k
  elseif op.w<30 and op.h>2 and op.h<=13 then
   -- The parts of an icon keep their exact places: rounded, the gaps between them would close.
   op.x,op.y,op.w,op.h=r[1]+(op.x-H.x)*k,r[2]+(op.y-H.y)*k+down,op.w*k,op.h*k
  else
   local a,b=X(op.x),Y(op.y)
   op.w,op.h=math.max(1,X(op.x+op.w)-a),math.max(1,Y(op.y+op.h)-b)
   op.x,op.y=a,b+down
  end
 end
 return ops
end
return H
