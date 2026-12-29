-- A contact's message on the screen: who, then up to three lines, at the bottom in the middle.
-- Plain on purpose. The box and the letters are the ones the mod's own prompts use.
-- One message at a time. While the game is busy nothing shows and no time runs, so a
-- message is never lost behind a cutscene, a menu or a pause.
local M={waiting=4,cap=17,width=560,y=636,limit=.25}   -- y: where its bottom edge is
local CAP,TOP=29.5,5   -- the letters' cell: capitals 29.5 tall, their top 5 down
local C={}
C.__index=C
function M.new() return setmetatable({queue={}},C) end
-- Time to notice it, then about 15 letters a second.
function M.seconds(text) return math.min(10,3.5+#text/15) end
-- ours: a word from the mod itself, not from one of the people.
function C:push(who,text,ours)
 if type(who)~="string" or type(text)~="string" or text=="" then return end
 while #self.queue>=M.waiting do table.remove(self.queue,1) end
 self.queue[#self.queue+1]={who=who,text=text,left=M.seconds(text),ours=ours}
end
function C:clear() self.queue,self.card,self.hidden={},nil,nil end
-- Drops what somebody who can no longer be talking still had to say.
function C:keep(fits)
 for i=#self.queue,1,-1 do if not self.queue[i].ours and not fits(self.queue[i].who) then table.remove(self.queue,i) end end
 if self.card and not self.card.ours and not fits(self.card.who) then self.card=nil end
end
function C:now() return self.card end
-- dt is seconds since the last call. A long stall counts as a quarter of a second.
function C:tick(dt,busy)
 self.hidden=busy
 if busy then return end
 if not (type(dt)=="number" and dt>=0) then dt=0 end
 if self.card then
  self.card.left=self.card.left-math.min(dt,M.limit)
  if self.card.left<=0 then self.card=nil end
 end
 if not self.card then self.card=table.remove(self.queue,1) end
end
-- measure(font,text) is the text's width at the font's own size. native: the baked font is missing.
function C:ops(measure,native)
 local card=self.card
 if not card or self.hidden then return end
 local font,size=native and "thin" or "compacta",M.cap/(native and 20 or CAP)
 local room=M.width-48
 local lines,line={},nil
 for word in card.text:gmatch("%S+") do
  local longer=line and line.." "..word or word
  if line and measure(font,longer)*size>room then lines[#lines+1],line=line,word else line=longer end
 end
 lines[#lines+1]=line
 local step=M.cap+9
 local h=38+#lines*step
 local x,y=640-M.width/2,M.y-h
 local ops={
  {image="ui_menu_box_base_c",x=x,y=y,w=M.width,h=h,colour={128,128,128,215},box=true},
  {image="ui_menu_box_edge",x=x,y=y,w=M.width,h=3,colour={128,128,128,255}},
  {image="ui_menu_box_edge",x=x,y=y+h-3,w=M.width,h=3,colour={128,128,128,255},flip_v=true}}
 local function text(s,row,colour)
  ops[#ops+1]={text=s,font=font,size=size,x=x+24,y=y+12+row*step-TOP*size,colour=colour}
 end
 text(native and card.who:upper() or require("loadout_ui").bold_text(card.who),0,{255,255,255,255})
 for i,s in ipairs(lines) do text(s,i,{205,205,205,255}) end
 return ops
end
return M
