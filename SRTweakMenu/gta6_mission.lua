-- Stock banners, timer and pictures always pass through. Deferred text
-- arrives as separate coloured runs in scaled 1280x720 coordinates.
local M={TEXT=0x8264EAA8}
local C,G=require('hud_settings'),require('game')
local rf,ru16=wml.read_f32,wml.read_u16
local function scale()
  local s = math.max(rf(0x82FFB4EC), rf(0x82FFB4E8))
  return (s > .1 and s < 20) and s or 1
end
function M.text_of(ptr)
  if not G.pointer_ok or not G.pointer_ok(ptr) then return "" end
  local out = {}
  for i = 0, 63 do
    local ch = ru16(ptr + i * 2)
    if ch == 0 then break end
    out[#out + 1] = ch < 128 and string.char(ch) or "?"
  end
  return table.concat(out)
end

function M.results() return M.until_time and os.clock()<M.until_time end
function M.anchor()
 local c=C.values
 if c.g6_obj==2 then return 640+(c.g6_obj_dx or 0),626+(c.g6_obj_dy or 0) end
 return 640,498
end
-- While somebody in Inner Circle is talking, the game's own words in that place (the name of the
-- neighborhood) make room and come back when it is quiet: below what they say where that is up there, and above the box
-- with the answers, which stands where the name would be. In every HUD design.
M.lift=0
-- The game does not draw text at once: it keeps it (0x8264E440) and comes through the same function again
-- when it draws, long after innerDrawing is off. So what is ours is remembered by its place and its words.
M.ours={}
function M.own(ctx)
 local ui=package.loaded.gameui
 local x,y=ctx:f(1),ctx:f(2)
 local k=scale()
 -- Only the places the two below look at.
 if y<90*k or y>700*k then return ui~=nil and ui.innerDrawing==true end
 local text=M.text_of(ctx:r(5))
 if text=='' then return false end
 -- (kept as 32-bit floats: compared as those, never rounded to a decimal, or a place on the edge misses itself)
 local key=string.pack('<ff',x,y)..text
 local now=os.clock()
 if ui and ui.innerDrawing then
  M.ours[key]=now
  if now-(M.swept or 0)>1 then
   M.swept=now
   for name,at in pairs(M.ours) do if now-at>1 then M.ours[name]=nil end end
  end
  return true
 end
 local at=M.ours[key]
 return at~=nil and now-at<.25
end
function M.make_room(ctx)
 local ui=package.loaded.gameui
 if not ui or ui.innerDrawing or ui.frame or ui.preview then return end
 local said=ui.talk and ui.talk.said
 local top=ui.talk and ui.talk.top
 if not said and not top and M.lift==0 and not ui.outing then return end
 local now=os.clock()
 local dt=math.min(.1,now-(M.liftAt or now))
 M.liftAt=now
 -- Two lines in the place of one move it further.
 local want=top and math.min(0,top-620) or said and said[1]<616 and math.min(84,said[2]-568) or 0
 M.lift=want>M.lift and math.min(want,M.lift+dt*240) or math.max(want,M.lift-dt*240)
 if G.screen_up() or G.in_front_end() then return end
 local k=scale()
 local x,y=ctx:f(1)/k,ctx:f(2)/k
 if y>=488 and y<=537 and x>=160 and x<=1120 then
  if M.text_of(ctx:r(5))~='' then M.noticeAt=now end
 elseif M.lift~=0 and y>=560 and y<=660 and x>=318 and x<=962 then
  ctx:set_f(2,(y+M.lift)*k)
 end
end
function M.on_text(ctx)
 if (C.preview or C.values.design)~=5 then return end
 local ui=package.loaded.gameui
 if ui and (ui.innerDrawing or ui.frame or ui.preview) then return end
 local H=package.loaded.tribal_hud
 if not H or not H.enabled() or H.failed then return end
 local k=scale()
 local x,y=ctx:f(1)/k,ctx:f(2)/k
 local c=C.values
 local notice=y>=488 and y<=537 and x>=160 and x<=1120
 if not notice and (y>330 or y<90 or x<220 or x>1050) then return end
 local text=M.text_of(ctx:r(5))
 if text=='' then return end
 local norm=text:upper():gsub('[^A-Z]','')
 if norm=='MISSIONCOMPLETED' or norm=='MISSIONCOMPLETE' or norm=='MISSIONFAILED' or norm=='NEIGHBORHOODGAINED' or norm=='TOTALOWNED' then
  if not M.results() then wml.log('GTA VI HUD: native results screen') end
  M.until_time=os.clock()+.65
  return
 end
 if not notice or M.results() or G.screen_up() or G.in_cutscene() or G.in_front_end() then return end
 -- A button prompt is split into a prefix, a bitmap, then more text.
 -- Leave the entire line native, including colour runs following the glyph.
 if norm:match('^PRESS') or norm:match('^HOLD') or norm:match('^TAP') or
    norm:match('^TOSTART') or norm:match('^TOGETIN') or norm:match('^TOPURCHASE') then
   M.promptY=y;M.promptAt=os.clock()
   return
 end
 if M.promptY and os.clock()-M.promptAt<.1 and math.abs(y-M.promptY)<6 then return end
 local id=ctx:r(7)&0xFFFFFFFF
 local base=ctx:f(3)/k
 if id>=0 and id<=64 and base>.2 and base<2 then
  M.font,M.base,M.baseline=id,base,y
 end
 if c.g6_obj~=2 and c.g6_obj_size==100 then return end
 if not M.logged then
  wml.log(string.format('GTA VI HUD: notice adjusted at %.1f, %.1f',x,y))
  M.logged=true
 end
 local tx,ty=M.anchor()
 local size=(c.g6_obj_size or 100)/100
 ctx:set_f(1,(tx+(x-640)*size)*k)
 if c.g6_obj==2 then
  -- Keep outline and glyphs on the same baseline.
  ctx:set_f(2,(ty+(y-498)*size)*k)
  -- Where the line is, for whatever wants to stand clear of it (hud_space.lua). Its width is an estimate.
  local half=math.min(470,math.max(#text*6*size,math.abs(x-640)*size))
  M.lowAt,M.lowBox=os.clock(),{tx-half,ty-4,tx+half,ty+34*size}
 end
 ctx:set_f(3,ctx:f(3)*size)
end
function M.install()
 if M.installed then return end
 G.hook(M.TEXT,function(ctx)
  local known,own=pcall(M.own,ctx)
  if known and own then ctx:call_original();return end
  if not M.roomFailed then
   local ok,err=pcall(M.make_room,ctx)
   if not ok then M.roomFailed=true;wml.log('Subtitle room off: '..tostring(err)) end
  end
  if not M.failed then
   local ok,err=pcall(M.on_text,ctx)
   if not ok then M.failed=true; wml.log('Objective hook bypassed: '..tostring(err)) end
  end
  ctx:call_original()
 end)
 M.installed=true
end
function M.preview_ops()
 local x,y=M.anchor()
 if C.values.g6_obj~=2 then y=M.baseline or y end
 local size=(M.base or 1)*(C.values.g6_obj_size or 100)/100
 return {{x=x,y=y,text='This is an ',font=M.font or 'thin_outline',size=size,colour={255,255,255,255},tag='obj_example'},
 {x=x,y=y,text='example.',font=M.font or 'thin_outline',size=size,colour={52,213,255,255},tag='obj_colour'}}
end
return M
