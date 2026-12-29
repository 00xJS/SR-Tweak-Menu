-- Continue is the first row of the main menu, and every other row still does what it says.
-- The game's list, its update and the host's own rows (Join Co-op third, Quit Game last) are played here.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,hooks,logs,loads={}, {}, {},0
local function read(a) return mem[a] or 0 end
local function write(a,v) mem[a]=v end
wml={mod_folder="no such folder",setting=function(_,v)return v end,read_u8=read,read_u16=read,read_u32=read,read_f32=read,write_u8=write,write_u16=write,write_u32=write,write_f32=write,hook=function(a,f)hooks[a]=f end,on_frame=function()end,log=function(s)logs[#logs+1]=s end,key_down=function()end}
local G={FRONT_END=1,MENU_A=2,player=function()return 0 end,in_front_end=function()return true end,screen_up=function()return false end,pointer_ok=function(a)return a>65535 end,cstr=function(_,s)return s end}
package.loaded.game=G
-- The page itself, and the logo over the list: its height is a float at +8 of its own object.
local MENU,PTR,OBJECT,PAD,LOGO=0x90000000,0x8370DDC4,0x8281650C,0x832BAAE8,0x82816CC8
local action,did,node=false,nil,0
local function add(name)
 node=node+1;local n=0x91000000+node*64;mem[n+8]=name
 local head=read(MENU)
 if head==0 then mem[MENU],mem[n],mem[n+4]=n,n,n
 else local last=mem[head];mem[last+4],mem[n],mem[n+4],mem[head]=n,last,head,n end
 mem[MENU+64+read(MENU+58)]=1;mem[MENU+58]=read(MENU+58)+1
end
local function names() local t,n={},mem[MENU];for i=1,mem[MENU+58] do t[i]=mem[n+8];n=mem[n+4] end;assert(n==mem[MENU]);return t end
G.call=function(_,a,args)
 if a==0x8251EBC8 then return 0x92000000 end
 if a==0x8228BAB0 then add("CONTINUE");return 0 end
 if a==0x8228BE98 then mem[MENU+62]=args[1];return 0 end
 if a==0x82288750 then return 1 end
 if a==0x8216FCA0 then return action and 1 or 0 end
 return 0
end
os.clock=function()return 0 end
local J=dofile('SRTweakMenu/juiced.lua')
J.setup({items={skip_intro={v=false},load_last_save={v=false},load_wait={v=1},main_continue={v=true}},add_rows=function()end})
J.install()
local GAME={"NEW GAME","LOAD GAME","XBOX LIVE","SYSTEM LINK","OPTIONS","EXTRAS","CREDITS"}
local coop,quit
local function gameRow(c) if not coop then return c end if c==2 then return 0xFFFF end return c>2 and c-1 or c end
local function listRow(g) if not coop then return g end if g==0xFFFF then return 2 end return g>=2 and g+1 or g end
local function build()
 mem[MENU],mem[MENU+58]=0,0
 for _,n in ipairs(GAME) do add(n) end
 hooks[0x8228CAD8]({lr=function()return 0x822861B8 end,r=function()return 1 end,set_r=function()end,call_original=function()
  if coop then
   add("JOIN");local head=mem[MENU];local n=mem[head];local before=mem[head+4]
   mem[mem[n]+4]=head;mem[head]=mem[n]
   local after=mem[before+4];mem[before+4],mem[n],mem[n+4],mem[after]=n,before,after,n
  end
  quit=mem[MENU+58];add("QUIT");mem[MENU+62]=listRow(read(OBJECT+8))
 end})
end
-- What the host and the game do in one frame.
local function original()
 local c,rows=mem[MENU+62],mem[MENU+58]
 if coop then mem[OBJECT+8]=gameRow(c) end
 if action and c==quit then did="QUIT" end
 if action and coop and c==2 then did="JOIN" end
 if read(PAD+24)~=0 or read(PAD+584+360)~=0 then local g=mem[OBJECT+8];if g<=6 then did=GAME[g+1] end
 elseif read(PAD+333)~=0 then mem[MENU+62]=(c+1)%rows;mem[OBJECT+8]=mem[MENU+62]
 elseif read(PAD+277)~=0 then mem[MENU+62]=(c-1)%rows;mem[OBJECT+8]=mem[MENU+62] end
end
local function frame(key)
 did,action=nil,key=="a"
 mem[PAD+24],mem[PAD+333],mem[PAD+277]=key=="a" and 1 or 0,key=="down" and 1 or 0,key=="up" and 1 or 0
 hooks[0x822861F0]({r=function(_,n)return n==3 and OBJECT or 1 end,set_r=function()end,call_original=original})
 assert(mem[PAD+24]==(key=="a" and 1 or 0),"the pad is as it was")
 assert(mem[LOGO]==148,"the list stays under the logo")
end
local function fresh(c)
 coop=c
 mem[1],mem[2],mem[PTR],mem[0x82B30E78],mem[OBJECT+8]=0xFFFFFFFF,0x82FFB7BC,MENU,2,0
 mem[OBJECT],mem[LOGO]=0x8205ECB0,148
 build()
end
for _,c in ipairs({true,false}) do
 fresh(c)
 local want=c and {"CONTINUE","NEW GAME","LOAD GAME","JOIN","XBOX LIVE","SYSTEM LINK","OPTIONS","EXTRAS","CREDITS","QUIT"} or {"CONTINUE","NEW GAME","LOAD GAME","XBOX LIVE","SYSTEM LINK","OPTIONS","EXTRAS","CREDITS","QUIT"}
 assert(table.concat(names(),",")==table.concat(want,","),table.concat(names(),","))
 -- Down through all of them, A on every one, and round again.
 mem[MENU+62]=0
 for i=1,#want do
  frame()
  assert(mem[MENU+62]==i-1)
  if i>1 then
   frame("a");assert(did==want[i],want[i].." did "..tostring(did));assert(mem[MENU+62]==i-1,"the cursor stays")
   -- Another screen and back: the list is built again, on the same row.
   if want[i]~="QUIT" then build();assert(mem[MENU+62]==i-1,want[i].." after a rebuild: "..mem[MENU+62]) end
  end
  frame("down")
 end
 assert(mem[MENU+62]==0,"round");frame("up");assert(mem[MENU+62]==#want-1);frame("down");assert(mem[MENU+62]==0)
end
-- Continue opens the load screen for the newest save, and starts nothing else.
fresh(true);mem[MENU+62]=0;frame();frame("a")
assert(did==nil and mem[0x8370DDB0]==44 and mem[0x8300FD40]==4,"the load screen")
local ctx={r=function()return 1 end,set_r=function()end,call_original=function()end,call=function(_,a)if a==0x822BF470 then loads=loads+1 end end}
mem[0x8370E1DC]=3;local io_open=io.open;io.open=function(p,m) if m=="w" then return {write=function()return true end,close=function()return true end} end return io_open(p,m) end
hooks[0x822BCDD8](ctx);hooks[0x822BCDD8](ctx);hooks[0x822BCDD8](ctx)
assert(loads==1 and mem[0x8300FD38]==0,"the newest one")
print("ok  Continue on top of the main menu, and every row does what it says")
