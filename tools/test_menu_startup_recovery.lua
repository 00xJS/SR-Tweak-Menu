return function(E)
 local G,B=require('game'),require('map_hybrid')
 local hook=wml.hook;local saved={};local addresses={0x8263E210,0x822E8A78,0x822E88B0}
 local broken={};for _,a in ipairs(addresses) do saved[a]=E.hooks[a];broken[a]=G.broken[a] end
 local count=0
 wml.hook=function() count=count+1;error("invalid option '%0' to 'lua_pushfstring'") end
 local K=assert(loadfile('SRTweakMenu/map_markers.lua'))()
 assert(pcall(K.attach,B) and count==1,'only the guarded native radial helper is attempted; projection and global scissor are untouched')
 -- Exercise the actual open-key path after the failure, not just a flag.
 local M=require('menu');local kp,kd=wml.key_pressed,wml.key_down
 local oldopen,oldtab,oldpages,oldresume,oldctx=M.open,M.tab,M.pages,M.resume,M.ctx
 M.open=false;M.pages={};M.resume=nil
 wml.key_pressed=function(key) return key=='F5' end;wml.key_down=function() return false end
 M.input(E.ctx(),1);assert(M.is_open(),'F5 still opens the real menu after rejected radar hook')
 M.leave_pages(E.ctx(),'test complete');M.open,M.tab,M.pages,M.resume,M.ctx=oldopen,oldtab,oldpages,oldresume,oldctx
 wml.key_pressed,wml.key_down=kp,kd
 wml.hook=hook
 for _,a in ipairs(addresses) do E.hooks[a]=saved[a];G.broken[a]=broken[a] end
 G.map_marker_rotated=require('map_markers').rotated
 local f=assert(io.open('SRTweakMenu/mod.ini','rb'));local ini=f:read('a');f:close()
 assert(ini:find('name = SR Tweak Menu',1,true) and not ini:find('name = SR Tweak Menu -',1,true),'original mod name restored; HUD name is separate')
 print('Startup recovery: observed rejected hook, later hooks, F5 opening and original display name OK')
end
