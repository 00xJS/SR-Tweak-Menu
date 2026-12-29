package.path=(arg[1] or "SRTweakMenu").."/?.lua;SRTweakMenu/?.lua;"..package.path
local mem,down={},false
local function get(a) return mem[a] or 0 end
local function put(a,v) mem[a]=v end
local function no()return false end
wml={mod_folder="SRTweakMenu",read_u32=get,read_u8=get,read_f32=function(a)return mem[a] or 1 end,write_u8=put,write_u32=put,write_f32=put,key_down=function()return down end,log=print}
package.loaded.game={pointer_ok=no,P={HEALTH=0},TIME_DIV=100,in_cutscene=no,screen_up=no,in_front_end=no,vehicle_object=function()return 0 end}
package.loaded.e3_hud={}
-- The sounds are not in the repository: without them, say they are there.
do
 local real=io.open
 local f=real("SRTweakMenu/gta_sfx/glass_1.wav","rb")
 if f then f:close() else io.open=function(p,m) if p:find("/gta_sfx/",1,true) then return {close=function() end} end return real(p,m) end end
end
local A=require("car_audio")
local function check(ch,cmd,file)
 local a=0xf03500+64*ch
 assert(get(a+4)==cmd,ch)
 if file then
  local n=""
  for i=12,59 do if get(a+i)==0 then break end n=n..string.char(get(a+i)) end
  assert(n==file,n)
 end
 return get(a)
end
assert(not A.glass())
put(0xf034fc,0x53465831)
put(0xf034f8,0x50484e31)
for _,v in pairs(require("inner_ringer").sounds) do assert(A.phone(v[1],v[2])) check(6,1,v[1]) end
A.random=function()return 1 end
assert(A.glass()) check(3,1,"glass_1.wav")
assert(A.jim()) check(2,1,"jim_1.wav")
assert(A.jim_catch()) check(1,1,"jim_catch.wav")
assert(A.jim_open()) check(1,1,"jim_open.wav")
assert(A.wire("sports")) assert(A.sputter()) assert(A.start("truck")) assert(A.trunk("truck","close"))
assert(A.play(0,A.alarm_file(),1,true)) check(0,2,"alarm_1.wav")
local C=require("classic_time")
C.setup({items={bullet_time={}},add_rows=function()end,on=function()return true end})
C.frame=function()end
local function step(key)down=key C.update({},1)end
put(0xf03024,0x53504431)
local clock=0
C.clock=function() clock=clock+.1 return clock end
step(true)
for i=1,12 do step(false) end
assert(math.abs(get(0xf03020)-.7)<.01)
package.loaded.loadout={wheel_up=function()return true end}
step(false) assert(get(0xf03020)==1)
package.loaded.loadout=nil
step(false) assert(get(0xf03020)<.8)
local seq=check(4,2,"srt_bullet_time.wav")
check(5,1,"srt_bt_in.wav")
C.sm.meter=.2 step(false)
local warning=check(5,1,"srt_bt_low.wav")
step(false)
assert(warning==check(5,1) and seq==check(4,2))
step(true) check(4,3) check(5,1,"srt_bt_out.wav")
step(false) step(true) C.sm.meter=0 step(false) check(4,3)
step(true) C.off() check(4,3) assert(get(0xf03020)==1)
local B=require("bullet_time")
local st={meter=1}
B.sound(st,true) check(4,2) check(5,1,"srt_bt_in.wav")
B.sound(st,false) check(4,3) check(5,1,"srt_bt_out.wav")
print("Phone, car tools, glass, alarm, engine, trunk and both Bullet Time paths OK")
