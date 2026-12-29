package.path="SRTweakMenu/?.lua;"..package.path
local Guard=require("inner_guard")
local path=os.tmpname()
local lines
local function log(text) lines[#lines+1]=text end
local function said(text) for _,l in ipairs(lines) do if l:find(text,1,true) then return true end end end
local function file() local f=assert(io.open(path,"rb"));local t=f:read("a");f:close();return t end
os.remove(path)
lines={}
local g=Guard.new(path,"1.0",log)
-- Values pass through, the marker is there during the call and gone afterwards.
local a,b=g:run("walk",function(x,y) assert(file():find("trying walk"));return x+y,y end,2,3)
assert(a==5 and b==3 and not file():find("trying"))
assert(said("walk ran"))
-- One that runs many times a second is only written down once a session, a rare one every time.
g:run("turn",function() assert(file():find("trying turn")) end)
g:run("turn",function() assert(not file():find("trying")) end)
g:run("walk",function() assert(file():find("trying walk")) end)
-- A Lua error costs that one call for this session, and nothing else.
assert(g:run("pose",function() error("bad") end)==nil and not g:allowed("pose") and g:allowed("walk"))
assert(g:run("pose",function() return 1 end)==nil and said("'pose' off for this session"))
assert(g:tally():find("walk 2") and g:tally():find("pose 1 %(off%)"))
-- The session ends inside a call: nothing is there to cross the name out.
for i=1,30 do g:step("Dex walks "..i) end
local dies=coroutine.create(function() g:run("put",function() coroutine.yield() end) end)
assert(coroutine.resume(dies))
assert(file():find("trying put"))
lines={}
local h=Guard.new(path,"1.0",log)
assert(not h:allowed("put") and h:allowed("walk") and h:allowed("pose"))
assert(h.notice and h.notice:find("^The game closed while ") and #h.notice<=100 and said("closed during 'put'"))
-- The player reads what happened, not the name it has here. Every guarded call has its words.
do
 local seen=0
 for _,name in ipairs({"trip","checkout","body","crew","field","hall","visit","crib","garage","repayment","fade","job_field","voxel","tags","dialer","player","late"}) do
  local f=assert(io.open("SRTweakMenu/inner_"..name..".lua","rb"));local t=f:read("a");f:close()
  for keys in t:gmatch("guard:run%(([^,]+),") do
   for key in keys:gmatch('"(%w+)"') do
    seen=seen+1
    assert(Guard.words[key],"no words for '"..key.."'")
    assert(#(Guard.tell(key))<=100 and not Guard.tell(key):find("'",1,true))
   end
  end
 end
 assert(seen>=10,seen)
 assert(Guard.tell("somethingnew"):find("^The game closed while "))
end
assert(said("Dex walks 30") and said("Dex walks 11") and not said("Dex walks 10 "),"the last twenty steps survive")
assert(h:run("put",function() error("never called") end)==nil)
-- It stays off on the start after that, quietly, and a new build tries again.
lines={}
local i=Guard.new(path,"1.0",log)
assert(not i:allowed("put") and not i.notice)
local j=Guard.new(path,"1.1",log)
assert(j:allowed("put"))
-- A place that cannot be written changes nothing else.
lines={}
local k=Guard.new("no/such/folder/x.txt","1.0",log)
assert(k:run("walk",function() return 7 end)==7 and said("cannot be written"))
assert(Guard.new(nil,"1.0",log):run("walk",function() return 8 end)==8)
os.remove(path)
print("ok  a call that closes the game stays off at the next start")
