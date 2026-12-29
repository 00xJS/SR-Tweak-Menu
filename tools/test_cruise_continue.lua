-- Cruise control and Continue, both after Saints Row 2, against a small fake of the game's memory.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl,keys,hud={},{},{},{}
local function u(a) return mem[a] or 0 end
wml={mod_folder=os.tmpname():gsub("[^/\\]+$",""):gsub("[/\\]$",""),setting=function(_,v) return v end,read_u8=u,read_u16=u,read_u32=u,read_f32=function(a) return fl[a] or 0 end,
 write_u8=function(a,v) mem[a]=v end,write_u16=function(a,v) mem[a]=v end,write_u32=function(a,v) mem[a]=v end,write_f32=function(a,v) fl[a]=v end,
 key_down=function(k) return keys[k] or false end,key_pressed=function() return false end,on_frame=function() end,log=function() end}
local P,V,E=0x10000000,0x20000000,0x20001000
local G={P={VEHICLE=4,NOT_DRIVING=8},OBJECTS=0x1000,player=function() return P end,vehicle_object=function() return mem[P+4]~=0 and V or nil end,
 engine_object=function() return E end,pointer_ok=function(a) return a>65535 end,hud=function(t) hud[#hud+1]=t end}
package.loaded.game=G
do
 local C=require("cruise")
 local t,hook,pad=0,nil,nil
 local on,quiet=true,false
 C.setup({now=function() return t end,key="C",on=function() return on end,quiet=function() return quiet end,
  hook=function(a,_,f) assert(a==0x82587108 or a==0x825872E0);if a==0x82587108 then hook=f end end,pad=function(f) pad=f end})
 local BODY,M,ST=0x30000000,0x31000000,0x32000000
 mem[P+4],mem[P+8]=77,0
 mem[V+244],mem[BODY+88]=BODY,M
 fl[V+56],fl[V+60],fl[V+64]=0,0,1
 local function speed(v) fl[M+208],fl[M+212],fl[M+216]=0,0,v end
 local function frame(buttons,trigger,dt) t=t+(dt or .05);mem[ST+4],mem[ST+6]=buttons or 0,trigger or 0;pad(ST);return mem[ST+4] end
 local function gas(f) local got=f;hook({r=function() return E end,f=function() return f end,set_f=function(_,i,v) assert(i==1);got=v end,call_original=function() end});return got end
 local LB,RB=0x100,0x200
 -- A tap turns it on and holds the speed; the game never sees the tap.
 speed(20);assert(frame(LB)==0 and not C.active);frame(0);assert(C.active and C.speed==20)
 C.after();C.after();assert(#hud==1 and hud[1]=="Cruise Control Active","said once")
 assert(gas(0)>.2 and gas(0)<.4);speed(17);assert(gas(0)>.9,"more gas when it slows");speed(22);assert(gas(0)==0,"none when it runs too fast")
 -- The player's own gas counts, and the higher speed is kept.
 speed(25);assert(gas(1)==1 and C.speed==25)
 -- The brake ends it.
 assert(gas(-1)==-1 and not C.active)
 -- Holding the button still looks sideways.
 frame(LB);local seen;for _=1,8 do seen=frame(LB) end;assert(seen==LB,"held, it is the game's again");frame(0);assert(not C.active)
 -- The key. X with C is the game's own look back.
 keys.C=true;assert(frame(RB)==0);keys.C=false;frame(0);assert(C.active);C.stop()
 keys.C,keys.X=true,true;assert(frame(RB|LB)==RB|LB);keys.C,keys.X=nil,nil;frame(0);assert(not C.active)
 -- Too slow to hold; a wall; the handbrake; out of the car.
 speed(1);frame(LB);frame(0);assert(not C.active)
 speed(20);frame(LB);frame(0);speed(5);assert(gas(0)==0 and not C.active,"stopped by something")
 speed(20);frame(LB);frame(0);frame(0,200);assert(not C.active)
 frame(LB);frame(0);assert(C.active);mem[P+4]=0;frame(0);assert(not C.active and gas(.4)==.4);mem[P+4]=77
 -- Switched off, or a menu is up: the buttons are the game's.
 on=false;assert(frame(LB)==LB);frame(0);assert(not C.active);on=true
 quiet=true;assert(frame(LB)==LB);frame(0);assert(not C.active);quiet=false
end
print("cruise control OK")
