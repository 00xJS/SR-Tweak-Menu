return function(E)
 local G=require('game');local P=require('loadout_probe')
 local source=io.open((arg and arg[1] or 'SRTweakMenu')..'/loadout_probe.lua','rb')
 local text=source:read('a');source:close()
 assert(not text:find('wml%.write') and not text:find('G%.script') and not text:find('set_r') and not text:find('set_f'),'probe never writes')

 local logged={};local old_log,old_setting,old_call=wml.log,wml.setting,G.call
 wml.log=function(s) if s:match("^loadout probe: ") then logged[#logged+1]=s else old_log(s) end end
 local function saw(pattern) for _,s in ipairs(logged) do if s:find(pattern) then return true end end return false end
 wml.setting=function(name,default) if name=='loadout_probe' then return true end return old_setting(name,default) end

 -- Hooks: each runs the original once and sees the CRC the save carries.
 P.on=false;P.lines=0;P.install();assert(P.on,'switch turns it on')
 local BUF=0x7E000000
 wml.write_u32(0x82B2FC28,BUF);wml.write_u32(0x82B2FC24,4096);wml.write_u32(BUF,0x12345678)
 local function run(address,r3)
  local ctx=E.ctx();local count=0;local inner=ctx.call_original
  ctx.call_original=function(c) count=count+1;inner(c) end
  ctx:set_r(3,r3 or 0);E.hooks[address](ctx);assert(count>=1,'original runs');return ctx
 end
 run(0x82207428);assert(saw('SAVE crc 12345678'),'save CRC logged')
 local ctx=run(0x82203ED8,BUF);assert(saw('LOAD crc 12345678 same as last save: true'),'load matches save')
 assert(ctx:r(3)==BUF,'load result left alone')
 wml.write_u32(BUF,0xAAAAAAAA);run(0x82203ED8,BUF);assert(saw('LOAD crc AAAAAAAA same as last save: false'),'other save differs')
 -- A bad buffer cannot stop a load.
 run(0x82203ED8,0)
 run(0x82202358,E.player);assert(saw('BUSTED'),'player arrest logged')
 local before=#logged;run(0x82202358,E.player+4096);assert(#logged==before,'someone else being arrested is not logged')

 -- The mission test matches is_mission_active.
 local function flags(a,b,c) wml.write_u32(0x82B3106C,a);wml.write_u32(0x82B31080,b);wml.write_u32(0x827D578C,c) end
 flags(0,0,4);assert(not P.mission_flags(),'free roam')
 flags(1,0,4);assert(P.mission_flags(),'first flag')
 flags(0,5,4);assert(P.mission_flags(),'state 5');flags(0,6,4);assert(P.mission_flags(),'state 6')
 flags(0,0,2);assert(P.mission_flags(),'third flag');flags(0,0,4)

 -- Inventory: a ring of two items, one with ammo and one melee.
 local p=E.player;local saved_inv=wml.read_u32(p+G.P.INVENTORY)
 local A,B,RA,RB,NA,NB,AM,INFO=0x7E001000,0x7E001100,0x7E001200,0x7E001210,0x7E001300,0x7E001320,0x7E001400,0x7E001500
 local function name(at,s) for i=1,#s do wml.write_u8(at+i-1,s:byte(i)) end wml.write_u8(at+#s,0) end
 name(NA,'AK47');name(NB,'knife')
 wml.write_u32(RA,NA);wml.write_u32(RB,NB)
 wml.write_u32(A,B);wml.write_u32(A+8,RA);wml.write_u32(A+16,AM)
 wml.write_u32(B,A);wml.write_u32(B+8,RB);wml.write_u32(B+16,0)
 wml.write_u32(AM+8,INFO);wml.write_u32(AM+16,30);wml.write_u32(AM+20,120)
 wml.write_u32(INFO+100,0);wml.write_u16(INFO+104,30)
 wml.write_u32(p+G.P.INVENTORY,A)
 local inv=P.inventory(p)
 assert(inv.ak47 and inv.ak47.rounds==30 and inv.ak47.reserve==120 and inv.ak47.class==0 and inv.ak47.clip==30,'gun read')
 assert(inv.knife and inv.knife.rounds==-1,'melee has no ammo')
 -- A list that never comes back to its head still ends.
 wml.write_u32(B,B);assert(P.inventory(p).knife,'bounded walk');wml.write_u32(B,A)

 -- Updates: only the two navpoint lookups are game calls, and changes are logged.
 local called={}
 G.call=function(_,address) called[address]=true;return 0 end
 P.player=nil;P.carried=nil;P.tick=0
 for _=1,10 do P.after(E.ctx(),0) end
 assert(saw('carrying ak47%(30/120 c0%)'),'first look lists what you carry')
 wml.write_u32(p+G.P.INVENTORY,B);wml.write_u32(B,B)
 for _=1,10 do P.after(E.ctx(),0x1000) end
 assert(saw('LOST ak47'),'loss logged')
 wml.write_u32(B,A);wml.write_u32(p+G.P.INVENTORY,A)
 for _=1,10 do P.after(E.ctx(),0x1000) end
 assert(saw('GOT ak47 rounds 30 reserve 120 class 0 clip 30; pad in the last 30 updates 01000'),'gain logged with the buttons pressed')
 local cash=wml.read_u32(p+G.P.CASH);wml.write_u32(p+G.P.CASH,cash+500)
 P.after(E.ctx(),0);assert(saw('cash '),'cash change logged');wml.write_u32(p+G.P.CASH,cash)
 for address in pairs(called) do assert(address==G.NAME_HASH or address==0x824C12D0,'only navpoint lookups') end
 assert(P.on,'still running')

 -- A failing step turns the probe off instead of breaking the update.
 local step=P.step;P.step=function() error('boom') end
 P.after(E.ctx(),0);assert(not P.on and saw('off after an error'),'fails closed');P.step=step

 wml.write_u32(p+G.P.INVENTORY,saved_inv)
 P.on=false;wml.log,wml.setting,G.call=old_log,old_setting,old_call
end
