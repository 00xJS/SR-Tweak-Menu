package.path="SRTweakMenu/?.lua;"..package.path
local mem,hooks,logs={}, {}, {}
local function read(a) return mem[a] or 0 end
local function write(a,v) mem[a]=v end
wml={mod_folder=".",setting=function(_,v)return v end,read_u8=read,read_u16=read,read_u32=read,read_f32=read,write_u8=write,write_u32=write,hook=function(a,f)hooks[a]=f end,on_frame=function()end,log=function(s)logs[#logs+1]=s end}
local G={FRONT_END=1,MENU_A=2,player=function()return 1 end,in_front_end=function()return false end,screen_up=function()return false end,pointer_ok=function(a)return a>65535 end}
package.loaded.game=G
local blocked=false
G.call=function(_,a,args) if a==0x8229B898 then assert(args[1]==0x8281E1B0);return blocked and 1 or 0 end assert(a==0x82288750);return 1 end
local t=0
os.clock=function()return t end
local function boot()
 hooks={}
 local J=dofile('SRTweakMenu/juiced.lua')
 J.setup({items={skip_intro={v=false},load_last_save={v=true},load_wait={v=1}},add_rows=function()end})
 J.install()
 return J
end
local orig,loads=0,0
local ctx={r=function()return 1 end,set_r=function()end,call_original=function()orig=orig+1 end,call=function(_,a)if a==0x822BF470 then loads=loads+1 end end}
local function start()
 mem={[1]=0xFFFFFFFF,[2]=0x82FFB6C0,[0x82B30E78]=2,[0x8370E1DC]=1}
 local j=boot()
 local menu=assert(hooks[0x822861F0])
 menu(ctx);t=t+2;menu(ctx)
 return assert(hooks[0x822BCDD8]),j
end
local list=start()
blocked=true;list(ctx);list(ctx);assert(loads==0)
blocked=false;list(ctx);assert(loads==0);list(ctx);list(ctx);assert(loads==1)
boot();assert(not hooks[0x822861F0])
local f,j=start();f(ctx);f(ctx);assert(loads==2)
mem[0x82B30E78]=5
for i=1,120 do j.after(ctx) end
boot();assert(hooks[0x822861F0])
local h=start();t=t+18;h(ctx);h(ctx);assert(loads==2)
print("autoload tests OK")
