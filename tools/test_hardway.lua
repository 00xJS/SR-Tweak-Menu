local folder=arg[1] or "SRTweakMenu"
package.path=folder.."/?.lua;"..package.path
local h=require("hard_way")
local file=os.tmpname()
local calls,logs=0,0
wml={read_u8=function() return 0 end,read_u32=function() return 0 end,key_down=function() return false end,log=function() logs=logs+1 end}
package.loaded.game={player=function() return 1 end,world_ready=function() return true end,playing=function() return true end}
local ui={sound=function() end}
package.loaded.gameui=ui
local m={canNotice=function() return true end,is_open=function() return false end,show_page=function(_,tab,make)
 assert(tab=="Settings" and make().autoUpdate);calls=calls+1;return true end}
local g={PLAYER=1,pointer_ok=function() return true end}
local ram={[1]=123,[0x8309AC54]=123,[4223]=125}
wml.read_u32=function(p) return ram[p] or 0 end
assert(h.session(g));ram[4223]=123;assert(not h.session(g))
assert(h.session(g,function() error("disconnected") end));assert(not h.session(g,function() return true end))
local function frames(n) for _=1,n do h.tick({},m) end end
h.load(file,"2.6.189")
m.locked=true;frames(130);m.locked=false
frames(119);ui.prompt={};frames(20);ui.prompt=nil;frames(119);assert(calls==0)
frames(300);assert(calls==1)
h.load(file,"2.6.189");frames(120);assert(calls==1)
h.toggle();h.load(file,"2.6.190");frames(125);assert(not h.alerts and calls==1)
h.settings().rows[1].run();h.load(file,"2.6.190");assert(h.alerts and not h.pending)
h.load(file,"2.6.191");frames(125);assert(calls==2)
h.load(file,"2.6.189");assert(not h.pending)
assert(h.tutorial().rows[5].label=="Weapons & Wages")
os.remove(file)
h.load(file.."/missing/test","1.2.3");frames(300);h.toggle();assert(logs==1 and calls==3)
print("update gates, opt out, re-enable, downgrade and failed write OK")
