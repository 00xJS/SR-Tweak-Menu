-- The phone's Audio Player. It works the game's own MP3 player the way the pause menu's page does (0x822AFCC8),
-- and opens the pause menu on its playlist editor. Unproven in play, so every call goes through the guard.
local PLAYER=0x827E69B8
-- In the player: how many things hold the music, paused by the player, repeat (2 is one song), shuffle, song,
-- 0 stopped 1 playing 2 paused 3 trying out a song, when the song started, 1 for a console playlist, the playlist.
local HOLD,PAUSED,REPEAT,SHUFFLE,SONG,STATE,START_TIME,CONSOLE,LIST=0,4,8,12,16,28,32,36,40
local START,UPDATE,NEXT,PREVIOUS,SET_SHUFFLE,CHOOSE=0x822178D0,0x82217588,0x82217118,0x82217280,0x822173F0,0x82217048
-- 32 playlists of 60 bytes: +20 songs, +28 in use, +29 not shown, +30 name.
local TABLE,SIZE,MOST=0x838FB33C,60,32
local FREE,UNIQUE,NAME,TEXT=0x82215EB8,0x82215F60,0x82216D40,0x8300F7F0
-- The game's states are a stack: 5 is play, 6 the pause menu on top of it (0x8229A9C0).
local TOP,STACK,REQUEST,PUSH,POP,FLAGS=0x827D5780,0x82B30E78,0x82B30E74,0x82B30E71,0x82B23ADB,0x82B30E6A
-- The pause menu: its page, the page it goes to, 1 when it is fully open. Its tabs: the one shown, the first.
local PAGE,GOTO,PHASE,TAB,TABS=0x8370DDAC,0x8370DDB0,0x8370DDB8,0x82FFE430,0x82FFE434
local MAP,AUDIO,EDITOR=26,27,28
local P={}
P.__index=P
function P.new(G,guard) return setmetatable({G=G,guard=guard},P) end
local function at(o) return wml.read_u32(PLAYER+o) end
local function signed(v) return v>=0x80000000 and v-0x100000000 or v end
local function wide(a,most)
 local t={}
 if not a or a<0x82000000 or a>=0xC0000000 then return end
 for i=0,most-1 do
  local c=wml.read_u16(a+i*2)
  if c==0 then break end
  t[#t+1]=c>=32 and c<127 and string.char(c) or "?"
 end
 return #t>0 and table.concat(t) or nil
end
local function plain(a)
 local t={}
 for i=0,127 do
  local c=wml.read_u8(a+i)
  if c==0 then break end
  t[#t+1]=string.char(c)
 end
 return #t>0 and table.concat(t) or nil
end
local function songs(list) local n=wml.read_u32(list+20);return n<=4096 and n or 0 end
-- The playlist in use, or nothing.
local function current()
 local l=at(LIST)
 if at(CONSOLE)==0 and l>=TABLE and l<TABLE+MOST*SIZE and wml.read_u8(l+28)==1 then return l end
end
function P:status()
 local state,l,song=at(STATE),current(),at(SONG)
 local known=(state==1 or state==2) and at(CONSOLE)==0 and self.G.pointer_ok(song)
 local file=known and wml.read_u32(song+12)
 return {state=state==1 and "playing" or state==2 and "paused" or "stopped",held=signed(at(HOLD))>0,
  shuffle=wml.read_u8(PLAYER+SHUFFLE)==1,once=at(REPEAT)==2,list=l and wide(l+30,15),
  song=known and wide(wml.read_u32(song+4),80) or nil,
  -- The song's file, and a time that is a new one whenever a song starts, also the same one again (0x822179A0).
  file=file and self.G.pointer_ok(file) and plain(file) or nil,start=at(START_TIME)}
end
function P:lists()
 local out,l={},current()
 for i=0,MOST-1 do
  local a=TABLE+i*SIZE
  if wml.read_u8(a+28)==1 and wml.read_u8(a+29)==0 then
   out[#out+1]={at=a,name=wide(a+30,15) or "Playlist "..i+1,songs=songs(a),on=a==l}
  end
 end
 return out
end
local lost="That did not work."
-- What went wrong, in words, or nothing.
function P:run(key,...)
 self.guard:run(key,...)
 if not self.guard:allowed(key) then return lost end
end
function P:play(ctx)
 local state=at(STATE)
 if state==3 then return end
 if state==1 then
  return self:run("music",function() wml.write_u8(PLAYER+PAUSED,1);self.G.call(ctx,UPDATE,{PLAYER}) end)
 end
 if at(CONSOLE)==0 then
  local l=current()
  if not l then return "Pick a playlist first." end
  if songs(l)==0 then return "This playlist is empty." end
 end
 local wrong=self:run("music",function()
  wml.write_u8(PLAYER+PAUSED,0)
  self.G.call(ctx,state==0 and START or UPDATE,{PLAYER})
 end)
 return wrong or signed(at(HOLD))>0 and "The music starts when the other sound is over." or nil
end
-- way: 1 next, -1 previous. 1 as the second argument goes on even when one song repeats.
function P:skip(ctx,way)
 local state=at(STATE)
 if state~=1 and state~=2 then return "Nothing is playing." end
 return self:run("music",self.G.call,ctx,way>0 and NEXT or PREVIOUS,{PLAYER,1})
end
function P:shuffle(ctx)
 local on=wml.read_u8(PLAYER+SHUFFLE)==1 and 0 or 1
 local l=current()
 -- The game mixes the songs of the playlist here, and again when another one is picked.
 if not l or songs(l)==0 then wml.write_u8(PLAYER+SHUFFLE,on);return end
 return self:run("music",self.G.call,ctx,SET_SHUFFLE,{PLAYER,on})
end
function P:again() wml.write_u32(PLAYER+REPEAT,at(REPEAT)==2 and 0 or 2) end
function P:choose(ctx,list)
 if wml.read_u8(list+28)~=1 then return "This playlist is gone." end
 return self:run("playlist",self.G.call,ctx,CHOOSE,{PLAYER,list})
end
-- Whether the pause menu may open now: the game's own checks for the Start button (0x822991D0).
function P:free()
 local top=signed(wml.read_u32(TOP))
 return top>=0 and top<16 and wml.read_u32(STACK+top*4)==5 and wml.read_u32(REQUEST)==0
  and wml.read_u8(PUSH)==0 and wml.read_u8(POP)==0 and not self.G.screen_up() and wml.read_u8(self.G.MULTIPLAYER)==0
  and wml.read_u8(0x827AF3E2)~=0 and wml.read_u32(0x8370D1A0)==0 and signed(wml.read_u32(0x8370DAE4))<=0
  and wml.read_u32(0x8370D99C)==0 and not (wml.read_u8(self.G.CUTSCENE_A)~=0 and wml.read_u8(self.G.CUTSCENE_B)~=0)
  and wml.read_u32(0x827D578C)~=6
end
function P:editor()
 if not current() then return "Pick a playlist first." end
 if not self.guard:allowed("pausemenu") then return lost end
 if not self:free() then return "The pause menu cannot open right now." end
 self.opening=0
 return self:run("pausemenu",function()
  wml.write_u8(PUSH,1);wml.write_u8(POP,0)
  wml.write_u8(FLAGS,wml.read_u8(FLAGS)|0xC0)
  wml.write_u32(REQUEST,6)
 end)
end
-- A new, empty playlist, in use from now on, and the editor to fill it.
function P:create(ctx)
 if not self.guard:allowed("pausemenu") then return lost end
 if not self:free() then return "The pause menu cannot open right now." end
 local full
 local wrong=self:run("playlist",function()
  local name="My Playlist"
  for i=1,#name do wml.write_u16(TEXT+(i-1)*2,name:byte(i)) end
  wml.write_u16(TEXT+#name*2,0)
  local call=self.G.call
  call(ctx,UNIQUE,{TABLE,TEXT})
  local list=call(ctx,FREE,{TABLE})&0xFFFFFFFF
  if list==0 then full=true;return end
  call(ctx,NAME,{list,TEXT})
  call(ctx,CHOOSE,{PLAYER,list})
 end)
 return wrong or full and "There is no room for another playlist." or self:editor()
end
-- Every update, also in the pause menu: it opens on the map and is sent on from there.
function P:tick()
 if not self.opening then return end
 self.opening=self.opening+1
 local top=signed(wml.read_u32(TOP))
 local state=top>=0 and top<16 and wml.read_u32(STACK+top*4)
 if self.opening>500 or self.opening>10 and state~=6 then self.opening=nil;return end
 if state~=6 or wml.read_u32(PHASE)~=1 then return end
 local page,to=wml.read_u32(PAGE),wml.read_u32(GOTO)
 if to~=MAP and not (page==MAP and to==0) then return end
 self.opening=nil
 self:run("pausemenu",function()
  local tab=wml.read_u32(TABS)
  for _=1,16 do
   if not self.G.pointer_ok(tab) then break end
   if wml.read_u32(tab+20)==AUDIO then wml.write_u32(TAB,tab);break end
   tab=wml.read_u32(tab)
  end
  wml.write_u32(GOTO,EDITOR)
 end)
end
return P
