return function(T)
 local M,F,UI,C=require('menu'),require('features'),require('gameui'),require('menu_settings')
 local old={open=M.open,pages=M.pages,tab=M.tab,ctx=M.ctx,dll=M.dll,frame=UI.frame,
  ready=UI.ready,width=UI.width,height=UI.line_height,build=M.build_frame,style=C.style,file=C.file,ok=UI.ok}
 C.file=wml.mod_folder..'/test_menu_ui.tmp'
 os.remove(C.file)
 C.load(C.file)
 assert(C.style=='game','specialized UI defaults on')
 local pg=F.page_sliders(T.ctx(),T.player,'Body','Body')
 pg.cursor,pg.scroll=3,1
 M.pages={pg};M.open=true;M.ctx=T.ctx();M.dll=true
 for i,cat in ipairs(F.categories) do if cat.name=='Customize' then M.tab=i end end
 UI.ready=function() return UI.ok end
 UI.width=function(_,_,s) assert(type(s)=='string');return #s*10 end
 UI.line_height=function() return 24 end
 M.set_style('game');M.render(100)
 assert(UI.frame and #UI.frame>0,'gender slider retains specialized frame')
 local saw=false
 for _,op in ipairs(UI.frame) do if op.image=='ui_menu_slide_base_control' then saw=true end end
 assert(saw,'gender page contains native sliders')
 local help=pg.rows[3].help
 pg.rows[3].help={'First sentence.','Second sentence.'}
 M.render(101);assert(UI.frame,'table help renders in specialized UI')
 assert(table.concat(M.wrap_help(pg.rows[3].help),' '):find('Second sentence.',1,true))
 M.set_style('text');M.render(102);assert(not UI.frame,'table help renders in basic UI without throwing')
 for _,v in ipairs({false,42,{true,'Safe line'}}) do M.wrap_help(v) end
 pg.rows[3].help=help
 -- Inject a real layout failure, then restore it: no permanent switch.
 M.set_style('game');M.build_frame=function() error('injected layout fault') end
 M.render(110);assert(not UI.frame,'layout failure falls back safely')
 M.build_frame=old.build
 M.render(171);assert(UI.frame,'specialized UI recovers after temporary layout failure')
 local settings=F.items.settings_ui_plus.open()
 local row=settings.rows[1]
 assert(row==F.items.specialized_menu_ui and row.needs=='none','UI switch is first in Settings UI+ and needs no player')
 row.v=1;row.change(T.ctx(),0,0,row)
 assert(C.style=='text');M.render(180);assert(not UI.frame,'OFF selects basic UI')
 C.style='game';C.load(C.file);assert(C.style=='text','OFF preference persists')
 UI.ok=false
 row.v=2;row.change(T.ctx(),0,0,row);assert(C.style=='game' and UI.ok,'ON rearms failed specialized drawing')
 M.render(181);assert(UI.frame,'ON restores specialized UI immediately')
 C.style='text';C.load(C.file);assert(C.style=='game','ON preference persists')
 UI.ready=function() return false end
 M.render(182);assert(not UI.frame,'unloaded UI assets use basic UI')
 UI.ready=function() return UI.ok end
 M.render(183);assert(UI.frame,'asset availability restores specialized UI')
 local f=assert(io.open(C.file,'wb'));f:write('invalid');f:close();C.load(C.file)
 assert(C.style=='game','invalid preference uses configured default')
 os.remove(C.file)
 M.open,M.pages,M.tab,M.ctx,M.dll=old.open,old.pages,old.tab,old.ctx,old.dll
 M.build_frame=old.build;M.set_style('text')
 UI.ready,UI.width,UI.line_height,UI.frame,UI.ok=old.ready,old.width,old.height,old.frame,old.ok
 C.style,C.file=old.style,old.file;row.v=old.style=='game' and 2 or 1
 print('Menu UI: gender frame, both help formats, temporary failure recovery, Settings toggle and saved preference OK')
end
