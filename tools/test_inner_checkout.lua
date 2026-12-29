package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_checkout")
local h,m={},{}
local function read(a) return m[a] or 0 end
local function write(a,v) m[a]=v end
wml={read_u32=read,read_u8=read,read_f32=read,write_f32=write}
local p,car,screen,k=10000,13000,0x83A0A7F0,0x8370E734
local G={SLOT_TYPES=10,CUST_STATE=128,P={CASH=20},pointer_ok=function(v) return v>=100 end,
 player=function() return p end,vehicle_object=function() return car,9 end,
 hook=function(a,f) h[a]=f;return true end}
local run=true
local s={data={},phase="rim_shop",rim={chain=true,car=9}}
local field={inside=true,guard=require("inner_guard").new(nil,"t"),log=function() end}
local function state() if run then return s end end
m[p+20]=90000;m[k]=.1;m[screen+8]=1234;m[screen+12]=9
m[car+128]=20000;m[20008]=21000;m[21000]=5;m[21004]=22000;m[10]=23000
local function choose(i,kind)
 local slot=22000+16*i
 local part=24000+100*i
 m[screen+20]=1;m[screen+24]=slot;m[screen+164]=part
 m[slot]=23000+16*kind;m[slot+8]=1;m[slot+12]=part
 m[part+44]=i;m[part+8]=100
end
local part,paint,ask,buy=0x8230F088,0x8230F1A0,0x8230E148,0x8230ECF0
local function call(address,expected,spend,other)
 local times=0
 local ctx={r=function() return screen end,call_original=function()
  times=times+1;assert(math.abs(m[k]-expected)<.00001,tostring(m[k]).." vs "..expected)
  if spend then m[p+20]=m[p+20]-spend end
  if other then m[k]=other end
  return 77
 end}
 local old=m[k]
 assert(h[address](ctx)==77 and times==1 and m[k]==(other or old),"restore")
end
assert(C.install(G,field,state))
choose(0,1);run=false;call(ask,.1);run=true
m[screen+12]=8;call(ask,.1);m[screen+12]=9
field.inside=false;call(ask,.1);field.inside=true
m[screen+300]=999;call(ask,.1);m[screen+300]=0
call(part,.3);call(ask,.3);call(buy,.3);assert(not s.data.rimPaid)
call(buy,.3,7000);assert(s.data.rimPaid);call(buy,.1,9000)
choose(1,46);m[screen+20]=3;m[screen+292]=30000;m[30012]=24100
m[screen+304]=31000;m[31028]=32000;m[32000]=100;m[screen+1292]=1
call(paint,.3);call(ask,.3);call(buy,1-math.sqrt(.7),7000)
choose(2,9);m[k]=.5;call(ask,.5);m[k]=.1
call(buy,.3,7000)
choose(3,3);call(ask,.1)
assert(s.rim.counter.saved==9000 and s.rim.counter.count==3)
s.rim={chain=true,car=9};call(ask,.1)
s.data={};call(part,.3,nil,.17);m[k]=.1
choose(4,8888);call(ask,.1)
G.hook=function(a,f) h[a]=f;return a~=part end
assert(not C.install(G,field,state));choose(0,1);call(part,.1)
print("Garage price, confirmation, paint math, three distinct changes, disabled and partial hooks OK")
