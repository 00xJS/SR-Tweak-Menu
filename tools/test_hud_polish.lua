return function(E)
  local H,W,G,UI=require("tribal_hud"),require("tribal_wheel"),require("game"),require("gameui")
  local wf,w32=wml.write_f32,wml.write_u32
  local bitmap_ready=UI.bitmap_ready
  UI.bitmap_ready=function(h) return h~=nil end
  local function sample(t,patch)
    local s={player=E.player,health=1,sprint=1,armed=false,on_foot=true,x=0,z=0,weapon_icon=350,ammo_text="3/42"}
    for k,v in pairs(patch or {}) do s[k]=v end
    return H.update(s,t)
  end
  H.motion=nil
  assert(sample(0).visibility==0,"unarmed idle starts hidden")
  assert(sample(1,{armed=true}).visibility==1,"armed remains visible")
  assert(sample(2).visibility==1,"holstering waits for on-foot movement")
  for t=2.1,3,.1 do sample(t,{x=1}) end
  assert(sample(3.1,{x=1}).visibility==0,"walking after holstering hides the HUD")
  local reveal=sample(4,{x=1,health=.9}).visibility
  assert(reveal>0 and reveal<1,"unarmed damage fades in")
  H.motion=nil
  assert(sample(10,{attacking=true}).visibility<1,"unarmed attack fades in")
  for t=10.1,14,.1 do sample(t) end
  assert(sample(14.1).visibility==0,"combat linger expires")
  assert(sample(15,{sprint=.8,sprinting=true}).visibility>0,"sprinting starts fade in")
  local s=sample(16,{sprint=0,health=.249,exhausted=true})
  assert(s.sprint_warning and s.health_warning,"low warnings")
  s=sample(17,{sprint=.4,health=.251,exhausted=false})
  assert(s.sprint_glow==1 and s.health_glow==1,"recovery begins with a full warning before fade")
  s=sample(17.8,{sprint=.7,health=.7})
  assert(not s.sprint_warning and not s.health_warning,"recovery warning fades out")
  wf(0x838F8420,.3)
  assert(sample(18,{health=.29}).health_warning,"use native configured health threshold")
  wf(0x838F8420,0)
  H.motion=nil
  sample(20,{armed=true})
  assert(sample(20.05,{armed=true,ammo_text="2/42"}).shot>.9,"clip decrease pulses")
  assert(sample(20.3,{armed=true,ammo_text="12/32"}).reloaded>.9,"reload feedback")
  assert(sample(21,{armed=true,weapon_icon=351,ammo_text="1/10"}).shot==0,"weapon switch is not a shot")
  local warning=H.build(nil,{health=.2,sprint=.2,health_warning=true,sprint_warning=true,time=.125,respect_text="0",ammo_text="0/0"})
  local tags={}
  for _,op in ipairs(warning) do
    tags[op.tag or ""]=true
    if op.image=="srt_slate_digits" and op.tag=="respect_digit" then assert(op.colour[1]==128 and op.colour[2]==128 and op.colour[3]==128,"white supplied glyphs") end
    if op.tag=="tribal" then assert(op.colour[4]==235,"darker but transparent tribal art") end
    if op.tag=="health_fill" then assert(op.colours[1][1]>op.colours[3][1],"vertical meter gradient") end
    if op.tag=="health_highlight" or op.tag=="sprint_highlight" then
      assert(op.colours[1][1]==128 and op.colours[1][4]>0 and op.colours[3][4]==0,"white finish feathers into fill")
    end
    if op.tag=="health_warning" or op.tag=="sprint_warning" then
      assert(op.colours and op.colour[4]<=190,"visible warning must feather rather than use a harsh rectangle")
    end
    if op.tag=="health_shadow" or op.tag=="sprint_shadow" then
      assert(op.colours and op.colour[4]<=38 and op.colour[1]==0,"subtle feathered black meter shadow")
    end
    assert(op.tag~="paint_backing" and op.tag~="paint_body" and op.tag~="ammo_feedback","no solid paint rectangle, including empty ammo")
    if op.tag=="brush" then assert(op.image=="srt_brush_left" or op.image=="srt_brush_right","paint must use ABR alpha") end
  end
  assert(tags.health_warning and tags.sprint_warning and tags.respect_digit,"warnings and zero respect are visible")
  assert(tags.health_highlight and tags.sprint_highlight and tags.health_shadow and tags.sprint_shadow,"meter finish and shadows")
  assert(tags.brush,"layered supplied paint brush")
  assert(math.abs(H.LAYOUT.scale/.9-.85)<.00001,"another fifteen percent smaller HUD")
  assert(H.LAYOUT.segments==4,"four meter segments")
  local single=H.build(nil,{health=1,sprint=1,ammo_text="27"})
  local left,right,top,bottom
  for _,op in ipairs(single) do if op.tag=="clip_digit" then
    local b=op.ink
    left=math.min(left or b[1],b[1]);right=math.max(right or 0,b[1]+b[3])
    top=math.min(top or b[2],b[2]);bottom=math.max(bottom or 0,b[2]+b[4])
  end end
  assert(math.abs((left+right)/2-222)<.00001 and math.abs((top+bottom)/2-82)<.00001,"throwable count centred by white ink, not glyph cell")
  local at_flag=H.glow({health=.25,time=0},"health")
  local near_empty=H.glow({health=.01,time=0},"health")
  assert(at_flag.period>near_empty.period and near_empty.opacity>at_flag.opacity and at_flag.opacity>100,"health glow starts slower and visibly increases")
  assert(H.glow({sprint=.39},"sprint").period>H.glow({sprint=.01},"sprint").period,"exhaustion increases pulse rate")
  assert(H.glow({health=.1,health_beat_age=0},"health").pulse==1
    and H.glow({health=.1,health_beat_age=.3},"health").pulse<.25,"health pulse anchored to audio request")
  H.camera=nil
  assert(H.camera_pose(E.player,0,0,0,1)==0,"camera starts without a HUD kick")
  local cx,cy=H.camera_pose(E.player,.05,math.sin(.05),0,math.cos(.05))
  assert(cx>0 and cy==0,"camera rotation drives horizontal depth motion")
  for i=2,30 do cx,cy=H.camera_pose(E.player,i*.05,math.sin(.05),0,math.cos(.05)) end
  assert(math.abs(cx)<.00001,"motion rests when camera stops, independent of player movement")
  local posed=H.build(nil,{health=1,sprint=1,ammo_text="27",camera_x=.7,camera_y=-.5})
  local moving=false
  for i,op in ipairs(posed) do if op.tag=="clip_digit" then
    moving=math.abs(op.x-single[i].x)>.01
    assert(math.abs(op.w/op.h-single[i].w/single[i].h)<.000001,"HUD glyphs retain aspect during camera motion")
  end end
  assert(moving,"HUD follows camera pose")

  local slots={}
  for i=0,7 do slots[i]={icon=350,angle=-math.pi/2+i*math.pi/4,alpha=1} end
  local function wheel(sx,sy,hover)
    return W.build({slots=slots,drugs={},sx=sx,sy=sy,hover=hover,circle=350,glow=350,drug_circle=350})
  end
  local neutral=wheel(0,0,{})
  local reactive=wheel(1,-1,{[0]=.63})
  local function tagged(ops,tag)
    local out={}
    for _,v in ipairs(ops) do if v.tag==tag then out[#out+1]=v end end
    return out
  end
  local a,b=tagged(neutral,"wheel_weapon"),tagged(reactive,"wheel_weapon")
  local byslot=function(list) local out={} for _,op in ipairs(list) do out[op.slot]=op end return out end
  local aa,bb=byslot(a),byslot(b)
  assert(#a==8 and #b==8 and bb[0].w>aa[0].w and bb[0].y<aa[0].y,"selected circle moves out and forward in perspective")
  assert(bb[2].x~=aa[2].x and #tagged(reactive,"wheel_highlight")>0,"rigid rotation changes depth and native circle glow")
  assert(#tagged(reactive,"wheel_circle")==8 and #tagged(reactive,"wheel_sector")==0,"original circles replace custom wedges")
  for _,op in ipairs(reactive) do
    for _,v in ipairs(op.colour) do assert(v%1==0 and v>=0 and v<=255,"renderer colour channels are packed integers") end
    if op.tag=="wheel_weapon" or op.tag=="wheel_circle" then
      assert(not op.points and op.w==op.h,"round billboards have no shearing or unequal axis scale")
      assert(op.x>420 and op.x+op.w<850 and op.y>140 and op.y+op.h<550,"wheel centred clear of HUD")
    end
  end
  for _,sx in ipairs({-1,0,1}) do for _,sy in ipairs({-1,0,1}) do
    for _,op in ipairs(wheel(sx,sy,{[0]=.5})) do
      if op.tag=="wheel_circle" then assert(op.w==op.h and not op.points,"all stick extremes preserve circle aspect") end
    end
  end end
  slots[0].has_ammo=true;slots[0].ammo_fraction=.375
  local ammo=W.build({slots=slots,drugs={},sx=0,sy=0,circle=350,ammo_empty=350,ammo_fill=350})
  assert(#tagged(ammo,"wheel_ammo_fill")>0,"native ammo arc is retained")
  for _,op in ipairs(tagged(ammo,"wheel_ammo_fill")) do
    assert(op.fraction==.375 and op.uv_points,"fractional ammo clips the native texture")
    for _,uv in ipairs(op.uv_points) do assert(uv[1]>=0 and uv[1]<=1 and uv[2]>=0 and uv[2]<=1,"arc UV bounds") end
  end
  -- Exercise the real hooks; only draw calls are intercepted. Native slot
  -- selection, inventory and stick memory must remain byte-for-byte intact.
  local saved_ready,saved_draw,saved_player=UI.ready,UI.draw,G.player
  local saved_bitmap=UI.bitmap
  UI.ready=function() return true end
  UI.bitmap=function() return 350 end
  G.player=function() return E.player end
  local enabled=false
  local saved_enabled=W.enabled
  W.enabled=function() return enabled end
  local drew,native,other=0,0,0
  UI.draw=function(_,ops) drew=drew+1 end
  w32(W.ADDR.selected,3); wf(W.ADDR.stick_x,.7); wf(W.ADDR.stick_y,-.2)
  w32(W.ADDR.drug_mode,0)
  for i=0,7 do wf(0x827B0248+i*20+8,1) end
  local function frame()
    local c=E.ctx()
    c.call_original=function()
      native=native+1
      local h=E.ctx();h.regs[3]=3
      h.call_original=function()
        local icon=E.ctx();icon.regs[3]=350
        icon.call_original=function() other=other+1 end
        E.hooks[H.ADDR.bitmap](icon)
      end
      E.hooks[W.ADDR.slot](h)
      assert(G.radial_bitmap_hidden()==(enabled and not W.failed),"direct arrow shared hook scope")
    end
    E.hooks[W.ADDR.draw](c)
  end
  frame(); assert(drew==0 and other==1,"wheel off leaves native path")
  enabled=true;frame()
  assert(drew==1 and other==1 and native==2,"native logic runs while its wheel drawing is replaced")
  assert(W.pose.x>0 and W.pose.x<.7 and W.pose.y<0 and W.pose.y>-.2,"stick rotation eases into the requested pose")
  assert(wml.read_u32(W.ADDR.selected)==3 and math.abs(wml.read_f32(W.ADDR.stick_x)-.7)<.001,"wheel never changes selection or input")
  assert(not G.radial_bitmap_hidden(),"interception ends after wheel draw")
  local play=E.fake[0x82287FC0]
  local cue=wml.read_u32(0x827B01F0)
  w32(0x827B01F0,1911)
  local ticks=0
  E.fake[0x82287FC0]=function(c) assert(c.regs[3]==1911);ticks=ticks+1 end
  frame();assert(ticks==0,"held selection makes no scroll spam")
  w32(W.ADDR.selected,4);frame();assert(ticks==1,"slot change plays native radial selection cue")
  frame();assert(ticks==1,"selection cue once per slot change")
  G.hud_radial_tick();w32(W.ADDR.selected,5);frame();assert(ticks==1,"do not double a native selection sound already submitted")
  w32(W.ADDR.selected,3);frame();assert(ticks==2,"next silent native change gets its missing cue")
  E.fake[0x82287FC0]=play;w32(0x827B01F0,cue)
  local sound=UI.sound
  local backs,closes=0,0
  UI.sound=function(_,name) assert(name=="back"); backs=backs+1 end
  local close=E.ctx()
  close.call_original=function() closes=closes+1 end
  local hp=wml.read_f32(E.player+G.P.HEALTH)
  wf(E.player+G.P.HEALTH,100)
  E.hooks[W.ADDR.close](close)
  E.hooks[W.ADDR.close](close)
  assert(backs==1 and closes==2,"native close runs and Back plays once per wheel exit")
  frame();wf(E.player+G.P.HEALTH,0);E.hooks[W.ADDR.close](close)
  assert(backs==1,"death does not play the wheel exit sound")
  wf(E.player+G.P.HEALTH,hp)
  UI.sound=sound
  UI.draw=function() error("wheel renderer failure") end
  frame();assert(W.failed,"wheel rendering failure enables native fallback")
  frame();assert(other==2,"wheel restores native drawing after failure")
  enabled=false;frame();assert(not W.failed,"off clears wheel failure")
  UI.ready,UI.draw,UI.bitmap,G.player,W.enabled=saved_ready,saved_draw,saved_bitmap,saved_player,saved_enabled
  local F=require("features")
  local enabled_was,echo_was,id_was=H.enabled,F.items.low_health_echo.v,wml.read_u32(0x827ACCF4)
  H.enabled=function() return true end
  F.items.low_health_echo.v=2
  w32(0x827ACCF4,777)
  local req=0x5B600000;w32(req+4,777)
  local audio=E.ctx();audio.regs[4]=req;audio.call_original=function() end
  E.hooks[0x821FE3E8](audio)
  assert(H.beat and H.beat.player==E.player,"actual low-health sound starts HUD pulse even with echo off")
  H.beat=nil;F.echoing=true;E.hooks[0x821FE3E8](audio)
  assert(not H.beat,"echo cannot start a second health beat")
  F.echoing=nil;H.enabled=enabled_was;F.items.low_health_echo.v=echo_was;w32(0x827ACCF4,id_was)
  H.motion=nil
  H.camera,H.beat=nil,nil
  UI.bitmap_ready=bitmap_ready
  print("HUD polish: four bars, real ABR edges, centred ink/throwables, darker tribal art, camera-driven depth, audible wheel scrolling, audio-synced accelerating soft glow, visibility and fallback OK")
end
