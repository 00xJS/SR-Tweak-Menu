-- The Audio Player against a made-up engine that keeps the game's own records and does what its functions do.
package.path="SRTweakMenu/?.lua;"..package.path
local mem={}
wml={read_u8=function(a) return mem[a] or 0 end,read_u16=function(a) return mem[a] or 0 end,read_u32=function(a) return mem[a] or 0 end}
wml.write_u8=function(a,v) mem[a]=v end;wml.write_u16=wml.write_u8;wml.write_u32=wml.write_u8
local PL,T=0x827E69B8,0x838FB33C
local function wide(a,s) for i=1,#s do mem[a+i*2-2]=s:byte(i) end mem[a+#s*2]=0 end
local function read(a) local t={} while (mem[a] or 0)~=0 do t[#t+1]=string.char(mem[a]);a=a+2 end return table.concat(t) end
local function list(i,name,n) local a=T+i*60;mem[a+28],mem[a+29],mem[a+20]=1,0,n;wide(a+30,name);return a end
local A,B,E=list(0,"My Playlist",3),list(1,"Drive By",2),list(3,"Empty",0)
mem[T+4*60+28],mem[T+4*60+29]=1,1   -- one the game does not show
mem[PL+40]=A
for i=0,2 do mem[0x90000000+i*64+4]=0x91000000+i*256;wide(mem[0x90000000+i*64+4],"Song "..i+1) end
local log={}
local function song(i) mem[PL+20]=i;mem[PL+16]=0x90000000+i*64 end
local function update()
 local st=mem[PL+28] or 0
 local hold=(mem[PL+4] or 0)~=0 or (mem[PL] or 0)>0
 if st==1 and hold then mem[PL+28]=2 elseif st==2 and not hold then mem[PL+28]=1 end
end
local up=false
local G={MULTIPLAYER=0x8370E9F6,CUTSCENE_A=0x8370D991,CUTSCENE_B=0x8370D990,screen_up=function() return up end,pointer_ok=function(v) return v>=0x10000 and v<0xC0000000 end}
function G.call(_,fn,a)
 log[#log+1]=string.format("%X",fn)
 if fn==0x822178D0 then song(0);mem[PL+28]=1
 elseif fn==0x82217588 then update()
 elseif fn==0x82217118 or fn==0x82217280 then
  assert(a[2]==1,"goes on when one song repeats")
  local n=mem[mem[PL+40]+20];song((mem[PL+20]+(fn==0x82217118 and 1 or n-1))%n);return 1
 elseif fn==0x822173F0 then mem[PL+12]=a[2]
 elseif fn==0x82217048 then mem[PL+40]=a[2];mem[PL+36]=0
 elseif fn==0x82215F60 then wide(a[2],read(a[2]).."2");return 1
 elseif fn==0x82215EB8 then
  for i=0,31 do local s=T+i*60;if (mem[s+28] or 0)==0 then mem[s+28],mem[s+29],mem[s+20]=1,0,0;return s end end
  return 0
 elseif fn==0x82216D40 then wide(a[1]+30,read(a[2]))
 else error(string.format("%X",fn)) end
 return 0
end
local guard=require("inner_guard").new(nil,"t")
local P=require("inner_player").new(G,guard)
local ctx={}
-- In play, nothing in the way.
mem[0x827D5780],mem[0x82B30E78],mem[0x827AF3E2]=0,5,1
local Phone=require("inner_phone")
local s={data={history={}},phase="idle",level=function() return 1 end,unlocked=function() return false end}
local api={s=s,w={},time="21:04",width=function(_,v) return #v*11 end,icons=true,digital=7,song=function() return "By file" end,
 player={status=function() return P:status() end,lists=function() return P:lists() end,play=function() return P:play(ctx) end,skip=function(w) return P:skip(ctx,w) end,
  shuffle=function() return P:shuffle(ctx) end,again=function() return P:again() end,choose=function(l) return P:choose(ctx,l) end,create=function() return P:create(ctx) end,editor=function() return P:editor() end}}
local phone=Phone.new()
local ops
local function key(k) api.key=function(b) return b==k end;ops=phone:frame(api,.25);api.key=nil;return phone.view end
local function pick(want)
 for _=1,20 do
  local v=phone.view
  local l=v.rows[v.index].label
  if l==want or l:sub(1,#want+1)==want..":" or l:sub(1,#want+2)==want.." (" then return key("ENTER") end
  key("DOWN")
 end
 error("no row "..want)
end
local function open() phone:frame(api,.25);key("F7");return pick("Audio Player") end
local v=open()
assert(v.title=="Audio Player" and v.now.state=="stopped" and v.now.text=="My Playlist" and #v.rows==8)
assert(pick("Next").body=="Nothing is playing.");key("ENTER")
v=pick("Play");assert(v.now.state=="playing" and v.now.text=="Song 1" and v.rows[1].label=="Pause")
pick("Next");assert(phone.view.now.text=="Song 2");pick("Previous");pick("Previous");assert(phone.view.now.text=="Song 3")
pick("Pause");assert(mem[PL+4]==1 and phone.view.now.state=="paused" and phone.view.rows[1].label=="Play")
pick("Next");assert(phone.view.now.text=="Song 1" and phone.view.now.state=="paused")
pick("Play");assert(mem[PL+4]==0 and mem[PL+28]==1)
pick("Shuffle: Off");assert(mem[PL+12]==1 and phone.view.rows[4].label=="Shuffle: On");pick("Shuffle: On");assert(mem[PL+12]==0)
pick("Repeat Song: Off");assert(mem[PL+8]==2);pick("Repeat Song: On");assert(mem[PL+8]==0)
-- A mission or a radio holds the music: the player says so instead of doing nothing.
pick("Pause");mem[PL]=1;assert(pick("Play").body:find("other sound") and mem[PL+4]==0);mem[PL]=0;update();key("ENTER")
assert(phone.view.now.state=="playing")
-- The song without a name of its own is told by its file.
local name=mem[mem[PL+16]+4];mem[mem[PL+16]+4]=0;ops=phone:frame(api,.25);assert(phone.view.now.text=="By file");mem[mem[PL+16]+4]=name
v=pick("Playlists")
assert(#v.rows==3 and v.rows[1].dot and v.index==1 and v.rows[2].label=="Drive By (2)" and v.rows[3].label=="Empty (0)")
v=pick("Drive By");assert(v.title=="Audio Player" and mem[PL+40]==B)
mem[PL+28]=0;pick("Playlists");pick("Empty");assert(pick("Play").body=="This playlist is empty.");key("ENTER")
local n=#log;pick("Shuffle");assert(mem[PL+12]==1 and #log==n,"nothing to mix");pick("Shuffle")
-- Every page stays inside the phone and its piece limit, in every theme.
for i=1,5 do
 phone.theme=i;ops=phone:frame(api,.25)
 local r,pieces=require("inner_handset").rect(),0
 for _,op in ipairs(ops) do pieces=pieces+(op.text and #op.text or 1);assert(op.x>=r[1]-1 and op.x+(op.w or 0)<=r[3]+1 and op.y>=r[2]-1 and op.y+(op.h or 0)<=r[4]+1) end
 assert(pieces<=240,pieces)
end
-- New Playlist: a name of its own, in use, the phone away, the pause menu asked for and sent on to the editor.
local function tabs() -- as the pause menu builds them
 local first=0x92000000
 for i,p in ipairs({26,32,42,29,27,44,43}) do local a=first+(i-1)*32;mem[a]=first+(i%7)*32;mem[a+20]=p end
 mem[0x82FFE434],mem[0x82FFE430]=first,first
end
pick("New Playlist")
local made=mem[PL+40]
assert(made==T+2*60 and read(made+30)=="My Playlist2" and not phone.open)
assert(mem[0x82B30E74]==6 and mem[0x82B30E71]==1 and mem[0x82B23ADB]==0 and mem[0x82B30E6A]==0xC0)
P:tick();assert((mem[0x8370DDB0] or 0)==0)
mem[0x82B30E74],mem[0x82B30E71],mem[0x827D5780],mem[0x82B30E7C]=0,0,1,6
tabs();for _=1,20 do P:tick() end
assert((mem[0x8370DDB0] or 0)==0 and P.opening,"waits until the menu is open")
mem[0x8370DDB8],mem[0x8370DDB0]=1,26
P:tick();assert(mem[0x8370DDB0]==28 and not P.opening and mem[mem[0x82FFE430]+20]==27,"the editor, under the Audio Player's tab")
mem[0x8370DDB0]=0;P:tick();assert(mem[0x8370DDB0]==0,"only once")
-- The map was already up: the same.
mem[0x827D5780],mem[0x8370DDB8]=0,0
assert(not P:editor());mem[0x82B30E74],mem[0x82B30E71],mem[0x827D5780]=0,0,1;mem[0x8370DDAC],mem[0x8370DDB8]=26,1
P:tick();assert(mem[0x8370DDB0]==28)
mem[0x8370DDB0],mem[0x827D5780]=0,0
-- A pause that never came is forgotten, and a later one opens as always.
assert(not P:editor());mem[0x82B30E74],mem[0x82B30E71]=0,0
for _=1,20 do P:tick() end;assert(not P.opening)
-- Whenever Start would not work, nothing is asked for and no playlist is made.
local function shut(a,v)
 local was=mem[a];mem[a]=v;local k=#log
 assert(P:create(ctx)=="The pause menu cannot open right now." and #log==k and mem[0x82B30E74]==0,string.format("%X",a));mem[a]=was
end
shut(0x827AF3E2,0);shut(0x8370D1A0,1);shut(0x8370DAE4,1);shut(0x8370D99C,1);shut(0x827D578C,6);shut(0x82B30E78,7);shut(G.MULTIPLAYER,1);shut(0x82B23ADB,1)
up=true;assert(P:editor():find("cannot open"));up=false
for i=0,31 do mem[T+i*60+28]=1 end
assert(P:create(ctx)=="There is no room for another playlist." and mem[0x82B30E74]==0)
-- What closed the game stays off, in words.
guard.off.playlist="x";assert(P:choose(ctx,A)=="That did not work.")
guard.off.pausemenu="x";assert(P:create(ctx)=="That did not work." and P:editor()=="That did not work.")
for _,k in ipairs({"music","playlist","pausemenu"}) do assert(require("inner_guard").words[k],k) end
print("audio player: play, pause, next, previous, shuffle, repeat, playlists, new playlist, editor OK")
