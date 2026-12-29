-- The black screen of the visits and the goodbyes: ours to time, and never left on.
local mem,fl={},{}
wml={read_f32=function(a) return fl[a] or 0 end,read_u32=function(a) return mem[a] or 0 end,log=function() end}
package.path="SRTweakMenu/?.lua;"..package.path
local AMOUNT=0x8370D1A4
local ran,broken={},nil
local G={script=function(_,code) assert(not code:find("thread_new"));if broken then error("x") end;ran[#ran+1]=code;return true end}
local off=false
local guard={run=function(_,k,fn) assert(k=="fade");if off then return end;local ok,v=pcall(fn);if ok then return v end;off=true end}
local Fade=require("inner_fade")
local function new() ran,broken,off={},nil,false;fl[AMOUNT]=0;return Fade.new(G,guard) end
local f=new()
assert(f:start({}, {hold=1,back=.6,code="set_time_of_day(1,2)"}) and #ran==1 and ran[1]=="fade_out_do(0.5, 0, 0, 0)")
assert(not f:start({}, {hold=1}),"one at a time")
fl[AMOUNT]=.5;f:tick({},.3);assert(#ran==1)
fl[AMOUNT]=1;f:tick({},.3);assert(#ran==2 and ran[2]=="set_time_of_day(1,2)","only in the dark, once")
f:tick({},.5);assert(#ran==2);f:tick({},.6);assert(#ran==3 and ran[3]=="fade_in(0.6)" and not f.on)
f:tick({},1);assert(#ran==3)
-- Somebody else's fade is left alone.
f=new();fl[AMOUNT]=.2;assert(not f:start({}, {}) and #ran==0)
-- The screen never got dark: back in all the same, without the time skip.
f=new();assert(f:start({}, {hold=1,code="x"}));for _=1,40 do f:tick({},.1) end
assert(#ran==2 and ran[2]:find("fade_in") and not f.on)
-- Broken off early: back in at once.
f=new();f:start({}, {hold=5});fl[AMOUNT]=1;f:tick({},.1);f:finish({});assert(ran[#ran]:find("fade_in") and not f.on)
f:finish({});assert(#ran==2)
-- The guard switched itself off in the middle: the screen still comes back.
f=new();f:start({}, {hold=0});fl[AMOUNT]=1;off=true;f:tick({},.1);assert(ran[#ran]:find("fade_in") and not f.on)
-- Could not even begin.
f=new();broken=true;assert(not f:start({}, {}) and not f.on)
print("fade OK")
