-- The free camera comes on when it is switched on, whatever was up before (it took an off and on again).
package.path="SRTweakMenu/?.lua;"..package.path
local CAM,mem=0x827D9778,{}
local function read(a) return mem[a] or 0 end
wml={log=function()end,read_u32=read,read_f32=read,read_u8=read,read_u16=read,write_f32=function(a,v)mem[a]=v end,mouse_look=function()return 0,0 end,take_key=function()end,key_down=function()end,key_pressed=function(k)return k==KEY end}
local G={hook=function() return true end,P={POS=20,HEALTH=0},MULTIPLAYER=1,player=function()return 0x90000000 end,in_front_end=function()return false end,in_cutscene=function()return false end,screen_up=function()return false end,vec=function()return 0,0,0 end,pointer_ok=function(a)return a>65535 end}
package.loaded.game=G
local stack={}
local function show() mem[CAM]=stack[#stack] or 0;mem[CAM+36]=#stack;for i=1,8 do mem[CAM+i*4]=stack[i] end end
G.call=function(_,a,args) if a==0x8210A568 then stack[#stack+1]=args[1] else for i=#stack,1,-1 do if stack[i]==args[1] then table.remove(stack,i);break end end end;show() end
local FC=require("freecam")
-- From the fitting room (Customize, Emotes): its camera goes first.
assert(FC.orbit({},true,0));assert(FC.enter({}) and FC.on and not FC.orbiting and #stack==1,"one of it on the stack")
FC.orbit({},false);assert(FC.update({},false) and FC.on and mem[CAM]==5)
-- A holds the shot this time. The next time it flies again.
FC.set_mode(1);FC.update({},false);KEY="ENTER";FC.update({},false);KEY=nil
assert(FC.mode==2,"held");FC.exit({});assert(FC.mode==1 and FC.gone and #stack==0,"flying is what was picked")
FC.set_mode(3);FC.enter({});FC.exit({});assert(FC.mode==3,"picked in the menu: that stays")
-- The row says on and the camera is not (all tweaks off and on again): it comes back by itself.
local F={enabled=true,items={free_cam={v=true},cam_mode={v=1}}}
assert(FC.keep({},F) and FC.on and FC.mode==1)
FC.exit({});F.enabled=false;assert(not FC.keep({},F) and not FC.on)
F.enabled=true;F.items.free_cam.v=false;assert(not FC.keep({},F) and not FC.on)
print("ok  the free camera comes on the first time")
