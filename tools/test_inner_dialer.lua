-- The keypad and the calls dialed on it, against a made-up engine holding the game's own records.
package.path="SRTweakMenu/?.lua;"..package.path
local mem={}
local function put(a,s) for i=1,#s do mem[a+i-1]=s:byte(i) end mem[a+#s]=0 end
wml={read_u8=function(a) return mem[a] or 0 end,read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v end,write_u8=function(a,v) mem[a]=v end}
local LIST,ACT=0x83A02BA0,0x84000000
local rows={{"911","cell_ambulance",40,true},{"8198415","cell_taxi BigWilly",41,true},{"5556328",nil,42,false}}
mem[0x8370E254]=#rows
for i,r in ipairs(rows) do
 local at=LIST+(i-1)*36
 mem[at+8]=0x85000000+i*32;put(mem[at+8],r[1]);mem[at+27]=r[4] and 1 or 0;mem[at+16]=r[2] and ACT+i*64 or 0;mem[at+28]=r[3]
 if r[2] then put(ACT+i*64,r[2]) end
end
mem[0x827AF5FC],mem[0x827AF600],mem[0x827AF608]=1,2,3
mem[0x8370E268]=777
mem[0x827B05B8]=4
-- Three cheats, one name as the game keeps it (two bytes a letter).
local CH,OPEN=0x838F9638,0x82B2E0B0
mem[0x8370D98C],mem[OPEN+512]=3,0
for i,c in ipairs({{"#78669","Clear Skies"},{"#47246","Heavy Rain"},{"#1","One"}}) do
 local at,p=CH+(i-1)*32,0x86000000+i*256
 mem[at+8],mem[at+12]=p,p+128;put(p+128,c[1])
 if i==1 then for k=1,#c[2] do mem[p+k*2-1]=c[2]:byte(k) end else put(p,c[2]) end
end
local room=1
mem[0x8370E240]=3;mem[0x83018D18+2*888+192]=1
local log,free,length={},1,2
local left=0
local G={buffer=function(_,i) return 0x90000000+i*1024 end,cstr=function(_,s) put(0x91000000,s);return 0x91000000 end}
function G.call(_,fn,a)
 if fn==0x822C07E0 then log[#log+1]="play "..a[2].." "..a[3];left=length;mem[a[1]]=5;return a[1] end
 if fn==0x82101490 then return left>0 and 1 or 0 end
 if fn==0x82101510 then log[#log+1]="hush";left=0;return 0 end
 if fn==0x822D1E90 then log[#log+1]="free "..((mem[0x8370E268]-LIST)//36+1);return free end
 if fn==0x822CD138 then log[#log+1]="send "..((a[1]-ACT)//64);return 0 end
 if fn==0x822D2350 then log[#log+1]="book";return 0 end
 if fn==0x822D1B88 then assert(mem[0x8370E268]>=LIST);return 0 end
 if fn==0x822D1C68 then assert(mem[mem[mem[0x8370E268]+8]+6]==0x35);log[#log+1]="ned";return 1 end
 if fn==0x822D0118 then return 2 end
 if fn==0x822D2188 then return 0 end
 if fn==0x822D1F70 then assert(a[1]==0x83018D18+2*888);return room end
 if fn==0x822D0238 then return 90+a[1] end
 if fn==0x822D0338 then return 80+a[1] end
 if fn==0x822CD888 then log[#log+1]="come "..a[2];return 0 end
 if fn==0x821F4338 then log[#log+1]="cheat "..((a[1]-CH)//32);mem[a[1]+1]=1;return 0 end
 error(string.format("%X",fn))
end
local guard=require("inner_guard").new(nil,"t")
local D=require("inner_dialer").new(G,guard)
local ctx={}
local Phone=require("inner_phone")
local s={data={history={}},phase="idle",level=function() return 1 end,unlocked=function() return false end}
local heard={}
local api={s=s,w={},calling={can=function() return false end},time="21:04",width=function(_,v) return #v*11 end,icons=true,digital=7,sound=function(n) heard[#heard+1]=n end,
 dial={start=function(n) return D:start(ctx,n) end,step=function(t) left=left-t;D:step(ctx,t) end,stop=function() D:stop(ctx) end,known=function() return D:known() end,cheats=function() return D:cheats() end,activate=function(c) return D:activate(ctx,c) end}}
local phone=Phone.new()
local ops
local function key(k) api.key=function(b) return b==k end;ops=phone:frame(api,.05);api.key=nil;return phone.view end
local function wait(t) for _=1,t*20 do ops=phone:frame(api,.05) end return phone.view end
local at={["1"]={0,0},["9"]={2,2},["7"]={0,2},["#"]={2,3},["5"]={1,1},call={0,4},clr={2,4}}
local names={"1","2","3","4","5","6","7","8","9","*","0","#"}
local function press(n)
 local v=phone.view
 local want=n=="call" and 13 or n=="clr" and 14
 for i,k in ipairs(names) do if k==n then want=i end end
 -- Down or up to its row, then along it.
 for _=1,30 do
  if v.index==want then break end
  local row=function(i) return i>12 and 4 or (i-1)//3 end
  if row(v.index)~=row(want) then key(row(v.index)<row(want) and "DOWN" or "UP") else key("RIGHT") end
 end
 assert(v.index==want,"reached "..n);return key("ENTER")
end
local function open() phone:frame(api,.05);key("F7");key("DOWN");key("DOWN");key("ENTER");assert(phone.view.title=="Dial" and phone.view.rows[1].label=="Keypad");return key("ENTER") end
local v=open();assert(v.keypad and v.digits=="")
-- Every key can be reached from every other, and the art is on the phone.
for _,a in ipairs(names) do for _,b in ipairs({"1","0","#"}) do press(a);v.digits="";press(b);v.digits="" end end
wait(2)
-- All of it is inside the phone, in every theme, in that theme's own colours.
local function words() local t={} for _,op in ipairs(ops) do if op.text then t[op.text]=op end end return t end
local seen={}
for i=1,5 do
 phone.theme=i;wait(.1)
 local t,r=words(),require("inner_handset").rect()
 for _,n in ipairs({"1","9","#","OPER","WXY","CALL","CLR/END"}) do assert(t[n],n) end
 for _,op in ipairs(ops) do assert(op.x>=r[1]-1 and (op.x+(op.w or 0))<=r[3]+1) end
 assert(#ops<200,#ops)
 seen[table.concat(t["1"].colour,",")]=true
end
local n=0 for _ in pairs(seen) do n=n+1 end assert(n==5,"five themes, five shades: "..n)
phone.theme=1
press("9");press("1");press("1");press("1");assert(v.digits=="9111");press("clr");assert(v.digits=="911")
-- 911: rings twice, the dispatcher speaks, then the ambulance is sent. Once.
log={};local c=press("call");assert(c.title=="Emergency" and c.right=="Hang Up",c.title)
assert(c.body=="Calling 911...");wait(5);assert(phone.view.body=="Connected.");wait(4)
assert(phone.view.body=="An ambulance is on the way." and phone.view.right=="Back",phone.view.body)
assert(table.concat(log,",")=="book,play 0 1,play 0 1,free 1,play 1 40,send 1",table.concat(log,","))
assert(mem[0x8370E268]==777,"the game's own pick is as it was")
key("ENTER");assert(phone.view.keypad and phone.view.digits=="911")
-- Hung up while it rings: silence, nobody comes.
log={};press("call");wait(.5);key("BACKSPACE");wait(8);assert(table.concat(log,",")=="book,play 0 1,hush" and phone.view.keypad)
-- Somebody is on the way already.
log={};free=0;press("call");wait(6);assert(phone.view.body=="The line is busy." and log[#log]=="play 0 2");free=1;key("ENTER")
-- No such number, a cheat, a shop, a cab.
local function dial(n) D:stop(ctx);phone:keypad(n);phone.view.index=13;log={};key("ENTER");wait(9);return phone.view,table.concat(log,",") end
local r,l=dial("123");assert(r.body=="That number is not in service." and l=="play 0 3")
r,l=dial("#711");assert(r.body=="That code is not valid." and l=="play 0 3",tostring(r.body).." "..l)
r,l=dial("5556328");assert(r.title=="Freckle Bitch's" and r.body=="Call ended." and not l:find("send") and not l:find("play 0 1"))
r,l=dial("15558198415");assert(l:find("send 2"),l)
r,l=dial("5558198415");assert(l:find("send 2"),l)
r,l=dial("8198415");assert(r.body=="Your cab is on the way." and l:find("send 2"))
-- Chicken Ned is in no list. He comes, or he cannot, or he is with the player already.
r,l=dial("5552445");assert(r.title=="Chicken Ned" and r.body=="Chicken Ned is on the way." and l=="ned,play 0 1,play 0 1,play 1 92,come 2",l)
mem[0x8281FE58+476]=0;room=0;r,l=dial("5552445");assert(r.body=="Call ended." and l:find("play 1 82") and not l:find("come"));room=1
mem[0x83018D18+2*888+192]=5;r,l=dial("5552445");assert(r.body=="The line is busy." and not l:find("come"))
-- What was dialed is in the Phone Book.
phone:book();v=phone.view;assert(#v.rows==3 and v.rows[1].label=="Big Willy's Cab" and v.rows[2].label=="Emergency" and v.rows[3].label=="Freckle Bitch's")
key("DOWN");key("ENTER");assert(phone.view.title=="Emergency");key("BACKSPACE");assert(phone.view.title=="Phone Book")
-- Cheats: a code unlocks one, once. It is switched on from its own page, after the game's warning.
phone:cheats();assert(phone.view.rows[1].label:find("Dial a #"))
r,l=dial("#78669");assert(r.body=="Cheats enabled: Clear Skies" and r.left=="Activate" and l=="play 0 4",r.body)
dial("#47246");dial("#78669");assert(mem[OPEN+512]==2)
log={};key("ENTER");assert(phone.view.body:find("Achievements will be disabled") and #log<2 and mem[CH+1]==nil)
key("BACKSPACE");v=phone.view;assert(v.title=="Cheats" and #v.rows==2 and v.rows[1].label=="Clear Skies" and v.rows[2].label=="Heavy Rain" and not v.rows[1].dot)
log={};key("ENTER");key("ENTER");assert(phone.view.body=="Clear Skies activated." and log[1]=="cheat 0")
key("BACKSPACE");assert(phone.view.rows[1].dot and not phone.view.rows[2].dot);log={};key("ENTER");assert(phone.view.body=="This cheat is already active.");key("ENTER");assert(#log==0)
-- A step the guard has switched off loses the call and nothing else.
guard.off.dialed="closed the game";r,l=dial("911");assert(r.body=="The call was lost." and not l:find("send"));guard.off.dialed=nil
-- Without the pictures there is still a keypad.
api.fallback=true;phone:keypad("911");wait(.1);local n=0;for _,op in ipairs(ops) do assert(not op.image or not op.image:find("btn"));if op.text then n=n+1 end end;assert(n>14)
print("dialer: keypad, 911, hang up, busy, unknown, shop, cab, homie, Phone Book, cheats, guard OK")
