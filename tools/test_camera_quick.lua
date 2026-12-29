return function(E)
 local C,G,UI=require('camera_quick'),require('game'),require('gameui')
 local gp,cs,fe,su,call=G.player,G.in_cutscene,G.in_front_end,G.screen_up,G.call
 local key=wml.key_down;local snapshot={};for k,v in pairs(C) do snapshot[k]=v end
 G.player=function() return E.player end;G.in_cutscene=function() return true end
 G.in_front_end=function() return false end;G.screen_up=function() return false end
 C.pending=false;C.pad_down=false;C.key_down=false;C.paused=false;C.tick=0
 assert(C.pad(0xC0,true)==0xC0 and C.pending,'both sticks queue entry and are swallowed')
 C.pending=false;C.pad(0xC0,true);assert(not C.pending,'held stick click does not repeat')
 C.pad(0,true);C.pad(0xC0,true);assert(C.pending,'release rearms the chord')
 C.pending=false;C.pad(0,false);assert(C.pad(0xC0,false)==0 and not C.pending,'optional shortcut can be disabled')
 local F={enabled=false,items={camera_shortcut={v=true},free_cam={v=false},cam_mode={v=3},freeze_world={v=false},master={v=false}}}
 wml.key_down=function(k) return k==C.key end;C.poll(F);assert(C.pending,'keyboard entry queued')
 C.pending=false;C.poll(F);assert(not C.pending,'keyboard hold does not repeat')
 local opened,mode,entered=0,nil,0
 local M={open_camera=function() opened=opened+1 end,is_open=function() return true end}
 local FC={enter=function() entered=entered+1;return true end,set_mode=function(m) mode=m end,flying=function() return true end}
 local count=0x8370DAE4;local oldcount=wml.read_u32(count);wml.write_u32(count,2)
 local pauses,resumes=0,0
 G.call=function(_,address,args)
  if address==0x8220C778 then pauses=pauses+1;wml.write_u32(count,wml.read_u32(count)+1)
  elseif address==0x8220C868 then resumes=resumes+1;wml.write_u32(count,wml.read_u32(count)-1) end
 end
 C.pending=true;assert(C.activate(E.ctx(),F,M,FC),'valid shortcut activates')
 assert(opened==1 and entered==1 and mode==1 and F.items.free_cam.v and F.items.freeze_world.v and F.items.master.v,'one action opens Camera, enables master, Fly, Free Camera and Freeze')
 assert(C.paused and pauses==1 and wml.read_u32(count)==3,'cutscene owns exactly one extra pause reference')
 C.freeze(E.ctx(),true);assert(pauses==1,'freeze updates do not add pause references')
 C.freeze(E.ctx(),false);assert(C.paused,'wait for native audio pause acknowledgement')
 C.tick=6;C.freeze(E.ctx(),false);assert(not C.paused and resumes==1 and wml.read_u32(count)==2,'unfreeze releases only our own pause')
 C.tick=7;C.freeze(E.ctx(),false);assert(resumes==1,'running freecam never unpauses someone else')
 G.in_cutscene=function() return false end;C.freeze(E.ctx(),true);assert(wml.read_f32(G.TIME_DIV)>100,'normal world freeze retains existing behavior')
 C.freeze(E.ctx(),false);assert(wml.read_f32(G.TIME_DIV)==1,'normal world unfreezes')
 local script=G.script;local messages={};G.script=function(_,code) messages[#messages+1]=code end
 F.items.camera_hide_ui={v=true};F.items.hide_hud={v=false};FC.on=true;C.quick_session=true
 C.sync_hide(E.ctx(),F,FC);assert(F.items.hide_hud.v and messages[#messages]=='hud_hide()','quick camera hides HUD by default')
 F.items.camera_hide_ui.v=false;C.sync_hide(E.ctx(),F,FC)
 assert(not F.items.hide_hud.v and messages[#messages]=='hud_show()','hide option can be turned off during camera session')
 F.items.camera_hide_ui.v=true;F.items.hide_hud.v=true;C.sync_hide(E.ctx(),F,FC)
 FC.on=false;C.sync_hide(E.ctx(),F,FC);assert(F.items.hide_hud.v and messages[#messages]=='hud_hide()','leaving camera preserves a HUD already hidden beforehand')
 G.script=script
 wml.write_u32(count,oldcount);G.player,G.in_cutscene,G.in_front_end,G.screen_up,G.call=gp,cs,fe,su,call;wml.key_down=key
 for k in pairs(C) do C[k]=nil end;for k,v in pairs(snapshot) do C[k]=v end
 -- Menu drawing stays in the UI pass; no late world-renderer callback.
 local draw=UI.draw_menu;local order={};UI.draw_menu=function() order[#order+1]='menu' end
 local inner=E.ctx();inner.call_original=function() order[#order+1]='native UI' end
 E.hooks[0x82200700](inner)
 assert(table.concat(order,',')=='native UI,menu' and not E.hooks[0x822018A0],'menu drawn inside safe UI pass only')
 UI.draw_menu=draw
 local menu=require('menu');local opened_before,tab_before=menu.open,menu.tab
 local pages_before,resume_before=menu.pages,menu.resume
 menu.pages={};menu.open=false;menu.open_camera(E.ctx())
 assert(menu.is_open() and menu.tab_name()=='Visual' and menu.pages[1] and menu.pages[1].from=='visual_free_camera','shortcut opens the actual Free Camera page')
 menu.leave_pages(E.ctx(),'test complete');menu.open,menu.tab=opened_before,tab_before;menu.pages,menu.resume=pages_before,resume_before
 print('Quick Camera: input edges, optional entry, Fly/freeze setup, owned cutscene pause and final menu overlay OK')
end
