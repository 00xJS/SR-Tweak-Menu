-- The phone's sounds: when it rings, what it plays, and the game's own sounds when ours can't.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,bytes,floats={},{},{}
wml={mod_folder="SRTweakMenu",read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v end,
 write_u8=function(a,v) bytes[a]=v end,write_f32=function(a,v) floats[a]=v end}
-- The sounds are not in the repository: without them, say they are there.
local real,shipped=io.open,false
do
 local f=real("SRTweakMenu/gta_sfx/glass_1.wav","rb")
 if f then f:close();shipped=true else io.open=function(p,m) if p:find("/gta_sfx/",1,true) then return {close=function() end} end return real(p,m) end end
end
local Ringer=require("inner_ringer")
local SLOT=0x00F03680
local function file()
 local t={}
 for i=0,47 do local b=bytes[SLOT+12+i] or 0;if b==0 then break end;t[#t+1]=string.char(b) end
 return table.concat(t)
end
-- Without the player in the DLL, or with an older DLL, the game's own sounds are used.
local stock
local function own(n) stock=n end
for name,s in pairs(Ringer.sounds) do
 stock=nil;Ringer.play(name,own);assert(stock==s[3] and not mem[SLOT],name)
end
mem[0x00F034F8]=0x50484E31
local n=0
for name,s in pairs(Ringer.sounds) do
 n=n+1;stock=nil;Ringer.play(name,own)
 assert(not stock and file()==s[1] and mem[SLOT+4]==1 and mem[SLOT]==n and floats[SLOT+8]==s[2],name)
 -- What music_player.c asks of a file: 16-bit mono at 32000, a 44-byte header, no longer than four seconds.
 if shipped then
 local f=assert(io.open("SRTweakMenu/gta_sfx/"..s[1],"rb"))
 local d=f:read("a");f:close()
 local kind,channels,rate,_,_,bits=string.unpack("<I2I2I4I4I2I2",d,21)
 assert(d:sub(1,4)=="RIFF" and d:sub(37,40)=="data" and kind==1 and channels==1 and rate==32000 and bits==16,name)
 assert(string.unpack("<I4",d,41)==#d-44 and #d-44<=256000,name)
 end
end
Ringer.play("nonsense",own);assert(not stock)
local function text(who,t,more) local m={who=who,text=t,id=t};for k,v in pairs(more or {}) do m[k]=v end;return m end
local function card(m,ours) return {who=m.who,text=m.text,ours=ours} end
local s={data={history={}}}
local h=s.data.history
local r=Ringer.new()
local function add(m) h[#h+1]=m;return m end
-- A new text rings once, with the message that shows it.
assert(not r:tick(s,nil,false,.1))
local a=add(text("Lin","One."));local c=card(a)
assert(not r:tick(s,nil,false,.1) and r:tick(s,c,false,.1)=="message" and not r:tick(s,c,false,.1))
-- The mod's own notices have their own. A call and what is said face to face have none.
assert(r:tick(s,card({who="Inner Circle",text="x"},true),false,.1)=="notice")
assert(not r:tick(s,card(add(text("Gat","Yo.",{channel="visit"}))),false,.1))
-- Read already: no ring.
assert(not r:tick(s,card(add(text("Dex","Hm.",{read=true}))),false,.1))
-- Left alone, it reminds three times and then lets it be.
local at,time={},0
for _=1,20000 do time=time+.1;if r:tick(s,nil,false,.1)=="waiting" then at[#at+1]=math.floor(time+.5) end end
assert(#at==3 and math.abs(at[1]-120)<=1 and math.abs(at[2]-420)<=1 and math.abs(at[3]-720)<=1,table.concat(at," "))
-- Another text starts it over, reading stops it, and no time passes when none is given.
local b=add(text("Troy","Two."));assert(r:tick(s,card(b),false,.1)=="message")
for _=1,20000 do assert(not r:tick(s,nil,false,0)) end
local rang=false;for _=1,1300 do rang=rang or r:tick(s,nil,false,.1)=="waiting" end;assert(rang)
a.read,b.read=true,true
for _=1,20000 do assert(not r:tick(s,nil,false,.1)) end
-- With the phone out a text is heard as it comes, but not the one just answered on the screen, nor again after.
local old=add(text("Lin","Old."))
-- Two people are talking next to the player: the reminder waits until they are done.
do
 local q=require("inner_ringer").new()
 local c=add(text("Gat","Hey."));local n=#s.data.history;s.data.history[n]=nil
 q:tick(s,nil,false,.1);s.data.history[n]=c
 assert(q:tick(s,card(c),false,.1)=="message")
 for _=1,3000 do assert(not q:tick(s,nil,false,.1,false,true),"into a talk") end
 local heard;for _=1,1300 do heard=heard or q:tick(s,nil,false,.1,false,false)=="waiting" end
 assert(heard);c.read=true
end
assert(not r:tick(s,nil,true,.1),"what waits already is being looked at")
local d=add(text("Lin","New."));assert(r:tick(s,nil,true,.1)=="message" and not r:tick(s,nil,true,.1))
add(text("Playa","Mine."));add(text("Lin","Answer.",{read=true}));assert(not r:tick(s,nil,true,.1))
assert(not r:tick(s,card(d),false,.1))
-- What was read in the pause menu keeps no mark and never rang, so it brings no reminder.
for _,m in ipairs(h) do m.read=true end
assert(not r:tick(s,nil,false,.1));add(text("Dex","From the menu."))
for _=1,20000 do assert(not r:tick(s,nil,false,.1)) end
-- Another save starts clean.
local s2={data={history={text("Lin","Before.")}}}
assert(not r:tick(s2,nil,false,.1))
-- On a job the phone can't come out: only a real text rings, a line of the job is said.
do
 local R,s=Ringer.new(),{data={history={}}}
 local function comes(channel,shut)
  local m={who="Lin",text="line "..#s.data.history,channel=channel};s.data.history[#s.data.history+1]=m
  local c={who=m.who,text=m.text}
  local rings=R:tick(s,c,false,.1,shut);R:tick(s,c,false,.1,false)   -- What it was at first it stays.
  local texted=R.texted;R:tick(s,nil,false,.1);assert(not R.texted)
  return rings,texted
 end
 R:tick(s,nil,false,.1)
 local r,t=comes(nil,false);assert(r=="message" and t)
 r,t=comes(nil,true);assert(not r and not t)
 r,t=comes("sms",true);assert(r=="message" and t)
 r,t=comes("in person",false);assert(not r and not t)
end
print("ringer: texts, notices, reminders, files, stock fallback OK")
