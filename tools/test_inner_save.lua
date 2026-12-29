-- The relationship file: round trips, damage, limits and loading older saves.
package.path="SRTweakMenu/?.lua;"..package.path
local S,C,P=require("inner_save"),require("inner_circle"),require("inner_progress")
local dir=(os.getenv("TEMP") or "."):gsub("\\","/").."/inner_save_test"
os.execute('mkdir "'..dir:gsub("/","\\")..'" >nul 2>nul')
local path=dir.."/inner_circle.txt"
local checks=0
local function clean() for _,e in ipairs({"",".tmp",".bad",".tmp.bad",".bak"}) do os.remove(path..e) end end
local function test(name,fn) clean();checks=checks+1;local ok,e=pcall(fn);clean();if not ok then error(name..": "..tostring(e),0) end end
local function same(a,b)
 if type(a)~=type(b) then return false end
 if type(a)~="table" then return a==b and math.type(a)==math.type(b) end
 for k,v in pairs(a) do if not same(v,b[k]) then return false end end
 for k in pairs(b) do if a[k]==nil then return false end end
 return true
end
local function raw(p) local f=io.open(p,"rb");if not f then return end;local t=f:read("a");f:close();return t end
local function spit(p,t) local f=assert(io.open(p,"wb"));f:write(t);f:close() end
local function data(trust)
 return {version=1,save="live",trust=trust,history={{who="Lin",id="a",text="Hey\nsave 00000000 1 00000000\nyou"}},seen={welcome=1},awards={},contacts={Gat=5}}
end
test("values round trip",function()
 local v={a=1,b=2.5,c=-0.1,d="x:y;\0z",e=true,f=false,g={1,2,{deep="s"}},[7]="seven",h={},i=1e-300,j=math.mininteger,k=3.0}
 assert(same(v,assert(S.unpack(S.pack(v)))))
end)
test("bad values are refused",function()
 for _,v in ipairs({{a=0/0},{a=math.huge},{a=print},{[1.5]=1},{[true]=1}}) do assert(not pcall(S.pack,v)) end
 local loop={};loop.me=loop
 assert(not pcall(S.pack,loop))
end)
test("no truncation or change passes unpack or the checksum",function()
 local text=S.pack(data(3))
 for i=0,#text-1 do assert(S.unpack(text:sub(1,i))==nil,"cut "..i) end
 local whole=S.format({{crc="0000000A",body=text}})
 local head=#"inner circle 1\n"
 for i=head+1,#whole do
  local ch=string.char((whole:byte(i)+1)%256)
  local list=S.parse(whole:sub(1,i-1)..ch..whole:sub(i+1))
  for _,r in ipairs(list or {}) do
   -- Only the CRC name itself may change, and then it names another save.
   assert(r.body==text,"byte "..i)
  end
 end
end)
test("a real session comes back equal",function()
 local w={single=true,free=true,replay=false,forced=false,tss01="complete",julius=true,arrested=false,epilogue=false,linIntroduced=true,
  wr06="unstarted",wr07="unstarted",vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,known={}}
 for _,n in ipairs(P.names) do w.known[n]=true end
 local s=C.new("one","live",{storySeed=9})
 s:sync(w)
 for _,i in ipairs({"bored","hit","good"}) do local t=P.open(s,w,"Gat","talk."..i);if t then P.reply(s,w,t,1) end end
 local store=S.open(path)
 assert(store.put(0xDEADBEEF,s:snapshot()))
 local back=assert(S.open(path).get(0xDEADBEEF))
 assert(same(back,s:snapshot()))
 local again=C.new("two","live",{storySeed=1},back)
 assert(again:level("Gat")==s:level("Gat") and again.data.storySeed==9)
 assert(P.open(again,w,"Gat","talk.kings") and not P.open(again,w,"Gat","talk.good"))
end)
test("each game save keeps its own record",function()
 local store=S.open(path)
 store.put(1,data(10));store.put(2,data(20));store.put(1,data(11))
 store=S.open(path)
 assert(store.count()==2 and store.get(1).trust==11 and store.get(2).trust==20 and store.get(3)==nil)
end)
test("CRCs above 2^31 are matched",function()
 local store=S.open(path);store.put(0xFFFFFFFE,data(4));assert(S.open(path).get(0xFFFFFFFE).trust==4)
end)
test("oldest records are dropped at the limit",function()
 local store=S.open(path)
 for i=1,S.keep+5 do assert(store.put(i,data(i))) end
 store=S.open(path)
 assert(store.count()==S.keep and not store.get(5) and store.get(6).trust==6 and store.get(S.keep+5))
end)
test("only recent talk is kept and the session's own is untouched",function()
 local d=data(1);d.history={}
 for i=1,S.talk+30 do d.history[i]={who="Lin",id="n"..i,text="t"} end
 local store=S.open(path);store.put(9,d)
 local back=S.open(path).get(9)
 assert(#back.history==S.talk and back.history[1].id=="n31" and #d.history==S.talk+30)
end)
test("damage costs one record and keeps a copy",function()
 local store=S.open(path)
 store.put(1,data(10));store.put(2,data(20));store.put(3,data(30))
 local text=raw(path)
 local at=assert(text:find("save 00000002",1,true))
 spit(path,text:sub(1,at+40).."!"..text:sub(at+42))
 local said
 store=S.open(path,function(m) said=m end)
 assert(said and raw(path..".bad"),"no copy")
 assert(store.get(1).trust==10 and not store.get(2) and store.get(3).trust==30)
end)
test("an empty, foreign or cut file starts empty without an error",function()
 for _,t in ipairs({"","junk","inner circle 1\nsave 0000"}) do
  clean();spit(path,t)
  local store=S.open(path)
  assert(store.count()==0 and store.put(5,data(5)) and S.open(path).get(5).trust==5)
 end
end)
test("a write stopped before the rename is found again",function()
 local store=S.open(path);store.put(6,data(6))
 os.rename(path,path..".tmp")
 assert(S.open(path).get(6).trust==6)
end)
test("a record of the wrong shape is refused",function()
 local store=S.open(path);local d=data(1);d.version=2;store.put(7,d)
 local said;assert(S.open(path,function(m) said=m end).get(7)==nil and said)
end)
test("a folder that cannot be written fails quietly",function()
 local said;local store=S.open(dir.."/none/x.txt",function(m) said=m end)
 assert(store.put(1,data(1))==false and said)
end)
test("newer versions stay untouched",function()
 spit(path,"inner circle 2\n")
 assert(not S.open(path).put(1,data(5)) and raw(path)=="inner circle 2\n")
end)
test("failed commit preserves previous revision",function()
 local st=S.open(path)
 assert(st.put(1,data(10)))
 local rename=os.rename
 os.rename=function(a,b) if a==path..".tmp" then return nil end;return rename(a,b) end
 local ok=st.put(2,data(20))
 os.rename=rename
 assert(not ok and not st.get(2) and S.open(path).get(1).trust==10)
end)
print("inner save OK: "..checks)
