-- Quick camera entry and an owned native cutscene-pause reference.
local G=require('game')
local C={pad_down=false,key_down=false,pending=false,paused=false,tick=0}
C.key=tostring(wml.setting('camera_quick_key','F9'))
local PAUSE,RESUME,COUNT=0x8220C778,0x8220C868,0x8370DAE4
function C.pad(buttons,enabled)
 local down=(buttons&0xC0)==0xC0
 if enabled and down and not C.pad_down then C.pending=true;C.expires=C.tick+30 end
 C.pad_down=down
 return enabled and down and 0xC0 or 0
end
function C.poll(F)
 local ok,down=pcall(wml.key_down,C.key)
 local enabled=F.items.camera_shortcut and F.items.camera_shortcut.v
 if enabled and ok and down and not C.key_down then C.pending=true;C.expires=C.tick+30 end
 C.key_down=ok and down or false
end
function C.activate(ctx,F,M,FC)
 if not C.pending then return false end
 C.pending=C.tick<(C.expires or 0)
 if not F.items.camera_shortcut.v or G.in_front_end() or (not G.in_cutscene() and (G.player()==0 or (G.screen_up() and wml.read_u32(0x82B3106C)==0))) then return false end
 if require("snapshot").active(FC) or require("snapshot").creator_camera() then C.pending=false;return false end
 if not FC.enter(ctx) then return false end
 C.pending=false;C.expires=nil
 F.enabled=true;F.items.master.v=true
 F.items.free_cam.v=true;F.items.cam_mode.v=1;F.items.freeze_world.v=true
 FC.set_mode(1);M.open_camera(ctx);C.freeze(ctx,true);C.quick_session=true;C.sync_hide(ctx,F,FC)
 return true
end
function C.freeze(ctx,want)
 local cutscene=G.in_cutscene()
 local count=wml.read_u32(COUNT)
 if C.paused and count==0 then C.paused=false end
 if want and cutscene and not C.paused then
  G.call(ctx,PAUSE,{1})
  if wml.read_u32(COUNT)==count+1 then C.paused=true;C.since=C.tick end
 elseif C.paused and (not want or not cutscene) and C.tick-(C.since or 0)>=6 then
  -- Release only our own reference; other pause owners keep theirs.
  wml.write_u32(0x8370CF80,0)
  G.call(ctx,RESUME,{1});C.paused=false
 end
 local bt=package.loaded.classic_time
 if want or not (bt and bt.owns_time) then wml.write_f32(G.TIME_DIV,want and not cutscene and 100000 or 1) end
 C.wanted=want
end
function C.sync_hide(ctx,F,FC)
 local option=F.items.camera_hide_ui
 local hide=F.items.hide_hud
 if not option or not hide then return end
 local want=C.quick_session and FC.on and option.v
 if want and not C.owns_hide then
  C.previous_hide=hide.v;C.owns_hide=true;hide.v=true
  G.script(ctx,'hud_hide()')
 elseif not want and C.owns_hide then
  if hide.v then hide.v=C.previous_hide;G.script(ctx,hide.v and 'hud_hide()' or 'hud_show()') end
  C.owns_hide=false
 end
 if not FC.on then C.quick_session=false end
end
function C.maintain(ctx,F,M,FC)
 C.tick=C.tick+1
 C.sync_hide(ctx,F,FC)
 local wanted=F.on('freeze_world') and (M.is_open() or FC.flying())
 C.freeze(ctx,wanted)
end
return C
