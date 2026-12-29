-- Numbers dialed by hand on the live phone. The game's own list of numbers, its own ringing and voices, and its
-- own way to send somebody: what the pause phone does (0x822D54A0, 0x822D5D60, 0x822D6178), without the pause.
-- Unproven in play, so every call into the game goes through the guard (inner_guard.lua).
local COUNT,LIST,SIZE=0x8370E254,0x83A02BA0,36   -- cell_phone.xtbl, loaded: 36 bytes a number
local PLAY,PLAYING,HUSH=0x822C07E0,0x82101490,0x82101510
local SEND,FREE,PICKED=0x822CD138,0x822D1E90,0x8370E268
local RING,BUSY,INVALID,CONFIRM=0x827AF5FC,0x827AF600,0x827AF608,0x827B05B8
-- The Phone Book: a number that was dialed is known from then on, and two of them bring a homie (0x822D54A0).
local BOOK,LIN,NED,HOMIES=0x822D2350,0x822D1B88,0x822D1C68,0x822D2188
local SLOTS,SLOT,SLOTCOUNT,INDEX,ROOM=0x83018D18,888,0x8370E240,0x822D0118,0x822D1F70
local HELLO,SORRY,COME,WAY=0x822D0238,0x822D0338,0x822CD888,0x8281FE58
-- cheats.xtbl, loaded: 32 bytes a cheat. +1 is on, +8 name, +12 code. OPEN is the unlocked ones, their number behind them.
local CHEATS,CHEATCOUNT,OPEN,ACTIVATE=0x838F9638,0x8370D98C,0x82B2E0B0,0x821F4338
local D={}
D.__index=D
D.names={["911"]="Emergency",["8198415"]="Big Willy's Cab",["0180174"]="EagleLine Yellow",["4558008"]="TNA Taxis",
 ["5553939"]="News Station",["5553765"]="Brown Baggers",["5556278"]="Crash Landing",["5554247"]="Do it Up",
 ["5555966"]="Eye for an Eye",["5552046"]="Foreign Power",["5554448"]="Forgive and Forget",["5556328"]="Freckle Bitch's",
 ["5559473"]="Grounds for Divorce",["5556398"]="Image as Designed",["5553248"]="Impression",["5559467"]="Legal Lee's",
 ["5553863"]="Lik-a-Chik",["5557296"]="On The Fence",["5555926"]="On The Rag",["5552564"]="On Thin Ice",
 ["5553493"]="Rim Jobs",["5556666"]="Shear Intensity",["5557562"]="Sloppy Seconds",["5552626"]="$tock$",
 ["5552445"]="Chicken Ned",["4876837"]="Suicide Hotline",["5559866"]="Tee'N'Ay",["5556238"]="The Dead Cow",["1234567"]="Turbulence"}
local ends={cell_ambulance="An ambulance is on the way.",cell_news="The news van is on the way.",cell_taxi="Your cab is on the way."}
local function str(a,n)
 local t={}
 if not a or a<0x82000000 then return "" end
 for i=0,n-1 do local c=wml.read_u8(a+i);if c==0 then break end t[#t+1]=string.char(c) end
 return table.concat(t)
end
function D.new(G,guard) return setmetatable({G=G,guard=guard},D) end
local function each()
 local count,i=wml.read_u32(COUNT),-1
 if count>64 then count=0 end
 return function() i=i+1;if i<count then return LIST+i*SIZE end end
end
-- The number's record: where it is, its voice and what it sends. The game takes 555 and 1555 in front as well.
function D:find(number)
 local n=number
 if #n==11 and n:sub(1,4)=="1555" then n=n:sub(5) elseif #n==10 and n:sub(1,3)=="555" then n=n:sub(4) end
 for at in each() do
  if str(wml.read_u32(at+8),12)==n then
   local action=wml.read_u32(at+16)
   return {at=at,number=n,name=D.names[n],action=action,sends=str(action,40):match("^[%w_]+"),voice=wml.read_u32(at+28),rings=wml.read_u8(at+27)==1}
  end
 end
end
-- Numbers the player has dialed or was given.
function D:known()
 local out={}
 for at in each() do
  local n=str(wml.read_u32(at+8),12)
  if n~="" and wml.read_u8(at+24)==1 then out[#out+1]={number=n,name=D.names[n] or n} end
 end
 table.sort(out,function(a,b) return a.name<b.name end)
 return out
end
-- What the game does looks at its own pick. It gets ours for the moment.
local function picked(self,at,fn)
 local was=wml.read_u32(PICKED)
 wml.write_u32(PICKED,at)
 local ok,r=pcall(fn)
 wml.write_u32(PICKED,was)
 if not ok then error(r,0) end
 return r
end
function D:learn(ctx)
 local at=self.entry.at
 self.guard:run("callbook",function()
  wml.write_u8(at+24,1);wml.write_u8(at+25,1)
  self.G.call(ctx,BOOK,{})
  picked(self,at,function() self.G.call(ctx,LIN,{}) end)
 end)
end
-- A number that is in no list but belongs to a homie.
function D:homie(ctx,number)
 if number~="5552445" then return end
 return self.guard:run("callbook",function()
  local at,s=self.G.buffer(ctx,1),self.G.cstr(ctx,number)
  wml.write_u32(at+8,s)
  if picked(self,at,function() return self.G.call(ctx,NED,{}) end)&0xFF~=1 then return end
  local i=self.G.call(ctx,INDEX,{self.G.cstr(ctx,"chicken_ned")})
  self.G.call(ctx,HOMIES,{})
  if i<wml.read_u32(SLOTCOUNT) then return {homie=i,number=number,name=D.names[number],rings=true} end
 end)
end
-- ------------------------------------------------------------ cheats
local function title(at)
 local a=wml.read_u32(at+8)
 local wide,t=wml.read_u8(a)==0,{}
 for i=0,59 do
  local c=wml.read_u8(wide and a+i*2+1 or a+i)
  if c==0 then break end
  t[#t+1]=string.char(c)
 end
 return #t>0 and table.concat(t) or str(wml.read_u32(at+12),16)
end
local function cheat(at) return {at=at,name=title(at),code=str(wml.read_u32(at+12),16),on=wml.read_u8(at+1)~=0} end
-- The unlocked ones, in the game's own order. They are part of the save.
function D:cheats()
 local out={}
 local n=wml.read_u32(OPEN+512)
 if n>128 then n=0 end
 for i=0,n-1 do
  local at=wml.read_u32(OPEN+i*4)
  if at>=CHEATS and at<CHEATS+128*32 then out[#out+1]=cheat(at) end
 end
 return out
end
-- A code that was dialed: unlocked from then on, not switched on yet.
function D:unlock(code)
 for _,c in ipairs(self:cheats()) do if c.code==code then return c end end
 local n,count=wml.read_u32(OPEN+512),wml.read_u32(CHEATCOUNT)
 if n>=128 or count>128 then return end
 for i=0,count-1 do
  local at=CHEATS+i*32
  if str(wml.read_u32(at+12),16)==code then
   wml.write_u32(OPEN+n*4,at);wml.write_u32(OPEN+512,n+1)
   return cheat(at)
  end
 end
end
function D:activate(ctx,c)
 if wml.read_u8(c.at+1)~=0 then return "This cheat is already active." end
 self.guard:run("cheat",self.G.call,ctx,ACTIVATE,{c.at})
 return self.guard:allowed("cheat") and c.name.." activated." or "That did not work."
end
-- ------------------------------------------------------------ the call
-- group 0 is the game's sound list, 1 the voices at the other end.
function D:play(ctx,group,id)
 self.handle=nil
 if id==0xFFFFFFFF then return end
 self.handle=self.guard:run("callsound",function()
  local out=self.G.buffer(ctx,0)
  self.G.call(ctx,PLAY,{out,group,id})
  return {wml.read_u32(out),wml.read_u32(out+4),wml.read_u32(out+8)}
 end)
end
local function held(self,ctx)
 local out=self.G.buffer(ctx,0)
 for i=1,3 do wml.write_u32(out+(i-1)*4,self.handle[i]) end
 return out
end
function D:playing(ctx)
 if not self.handle then return false end
 return self.guard:run("callsound",function() return self.G.call(ctx,PLAYING,{held(self,ctx)})&0xFF~=0 end)==true
end
-- One ring at the other end, for a call to somebody who is in no list of the game.
function D:tone(ctx) self:stop(ctx);self:play(ctx,0,wml.read_u32(RING)) end
function D:start(ctx,number)
 self:stop(ctx)
 self.wait,self.rings,self.cheat=0,2,nil
 self.number=number
 if number:sub(1,1)=="#" then
  self.cheat=self:unlock(number)
  if self.cheat then self.text="Cheats enabled: "..self.cheat.name;self:play(ctx,0,wml.read_u32(CONFIRM));return self end
 else self.entry=self:find(number) or self:homie(ctx,number) end
 local e=self.entry
 if not e then
  self.state,self.text=nil,number:sub(1,1)=="#" and "That code is not valid." or "That number is not in service."
  self:play(ctx,0,wml.read_u32(INVALID))
  return self
 end
 if e.at then self:learn(ctx) end
 self.state="ring"
 -- Some lines pick up at once: their recording starts with its own ringing.
 if e.rings then self:play(ctx,0,wml.read_u32(RING)) else self.rings,self.wait=1,1.5 end
 return self
end
-- The game's own check: nobody else is on the way, and no cab during a mission or where none can come.
function D:free(ctx)
 return self.guard:run("callsound",function()
  return picked(self,self.entry.at,function() return self.G.call(ctx,FREE,{}) end)&0xFF~=0
 end)==true
end
function D:answer(ctx)
 local e=self.entry
 self.state="talk"
 if e.homie then
  local slot=SLOTS+e.homie*SLOT
  local at=wml.read_u32(slot+192)
  if at==1 or at==7 then
   e.come=self.guard:run("callsound",function() return self.G.call(ctx,ROOM,{slot})&0xFF==1 end)==true
   local voice=self.guard:run("callsound",self.G.call,ctx,e.come and HELLO or SORRY,{e.homie})
   self:play(ctx,1,voice or 0xFFFFFFFF)
   return
  end
 elseif self:free(ctx) and e.voice~=0xFFFFFFFF then self:play(ctx,1,e.voice);return end
 self.state,self.text=nil,"The line is busy."
 self:play(ctx,0,wml.read_u32(BUSY))
end
function D:step(ctx,dt)
 if not self.state then return end
 self.wait=self.wait+math.min(dt,.25)
 -- A sound that could not play still takes its time.
 if self.wait<1.5 or self:playing(ctx) and self.wait<30 then return end
 self.wait=0
 if self.state=="ring" then
  self.rings=self.rings-1
  if self.rings>0 then self:play(ctx,0,wml.read_u32(RING)) else self:answer(ctx) end
  return
 end
 self.state,self.text=nil,"Call ended."
 local e=self.entry
 if e.come then
  -- 0x822D6178, state 7: only one can be on the way.
  if wml.read_u32(WAY+476)==0 then
   self.guard:run("dialed",function()
    wml.write_u32(WAY+476,1);wml.write_u32(WAY+460,0);wml.write_u32(WAY+456,0);wml.write_u8(WAY+544,0)
    self.G.call(ctx,COME,{WAY,e.homie})
   end)
   self.text=self.guard:allowed("dialed") and e.name.." is on the way." or "The call was lost."
  end
 elseif e.sends then
  self.guard:run("dialed",self.G.call,ctx,SEND,{e.action})
  self.text=self.guard:allowed("dialed") and ends[e.sends] or "The call was lost."
 end
end
-- Hung up, or the phone was put away: silence, and nobody is sent.
function D:stop(ctx)
 if self.handle and ctx then self.guard:run("callsound",function() self.G.call(ctx,HUSH,{held(self,ctx)}) end) end
 self.handle,self.state,self.text,self.entry,self.cheat=nil,nil,nil,nil,nil
end
return D
