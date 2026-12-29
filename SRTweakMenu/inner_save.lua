-- Keeps each game save's Inner Circle record in one file of the mod's own.
-- A record belongs to the CRC of the game save it was written with, so loading an
-- older save brings back the relationships it had. The game's save is never touched.
--
-- The file is read as data and never run. Every record has its own checksum: a damaged
-- one is dropped and the rest are kept.
local M={file="inner_circle.txt",keep=200,talk=80,depth=8,nodes=20000}
local header="inner circle 1"

-- Length-prefixed values: s<n>:text  n<number>;  b0 / b1  t<n>:key value ...
local function put(out,v,depth)
 local kind=type(v)
 if kind=="string" then out[#out+1]="s"..#v..":"..v
 elseif kind=="number" then
  if v~=v or v==math.huge or v==-math.huge then error("number",0) end
  local digits=math.type(v)=="integer" and tostring(v) or string.format("%.17g",v)
  -- A whole float keeps its point, so it does not come back as an integer.
  if math.type(v)=="float" and not digits:find("[%.e]") then digits=digits..".0" end
  out[#out+1]="n"..digits..";"
 elseif kind=="boolean" then out[#out+1]=v and "b1" or "b0"
 elseif kind=="table" then
  if depth>=M.depth then error("depth",0) end
  local keys={}
  for k in pairs(v) do
   if type(k)~="string" and math.type(k)~="integer" then error("key",0) end
   keys[#keys+1]=k
  end
  table.sort(keys,function(a,b)
   if type(a)==type(b) then return a<b end
   return type(a)=="number"
  end)
  out[#out+1]="t"..#keys..":"
  for _,k in ipairs(keys) do put(out,k,depth+1);put(out,v[k],depth+1) end
 else error("type "..kind,0) end
end
function M.pack(value)
 local out={}
 put(out,value,0)
 return table.concat(out)
end
function M.unpack(text)
 local at,nodes=1,0
 local function take(depth)
  nodes=nodes+1
  if nodes>M.nodes or depth>M.depth+1 then error("limit",0) end
  local kind=text:sub(at,at)
  if kind=="b" then
   local v=text:sub(at+1,at+1)
   if v~="0" and v~="1" then error("boolean",0) end
   at=at+2
   return v=="1"
  elseif kind=="n" then
   local digits,stop=text:match("^n([%-%+%.%deE]+);()",at)
   local v=digits and tonumber(digits)
   if not v or v~=v or v==math.huge or v==-math.huge then error("number",0) end
   at=stop
   return v
  elseif kind=="s" then
   local n,start=text:match("^s(%d+):()",at)
   n=tonumber(n)
   if not n or start+n-1>#text then error("string",0) end
   at=start+n
   return text:sub(start,start+n-1)
  elseif kind=="t" then
   local n,start=text:match("^t(%d+):()",at)
   n=tonumber(n)
   if not n or n>M.nodes then error("table",0) end
   at=start
   local t={}
   for _=1,n do
    local k=take(depth+1)
    if type(k)~="string" and math.type(k)~="integer" then error("key",0) end
    t[k]=take(depth+1)
   end
   return t
  end
  error("value",0)
 end
 local ok,v=pcall(take,0)
 if not ok then return nil,v end
 if at~=#text+1 then return nil,"trailing" end
 return v
end
local function sum(text)
 local a,b=1,0
 for i=1,#text do a=(a+text:byte(i))%65521;b=(b+a)%65521 end
 return string.format("%08X",b*65536+a)
end

-- Records in the order they were written, newest last: {crc=,body=}.
function M.parse(text)
 local list,dropped={},0
 if not text or text:sub(1,#header+1)~=header.."\n" then return nil,"header" end
 local at=#header+2
 while at<=#text do
  local crc,size,check,start=text:match("^save (%x%x%x%x%x%x%x%x) (%d+) (%x%x%x%x%x%x%x%x)\n()",at)
  local body=crc and text:sub(start,start+tonumber(size)-1)
  if body and #body==tonumber(size) and sum(body)==check and text:sub(start+#body,start+#body)=="\n" then
   list[#list+1]={crc=crc,body=body,check=check}
   at=start+#body+1
  else
   -- Damaged: carry on from the next line that starts a record.
   dropped=dropped+1
   local after=text:find("\nsave %x%x%x%x%x%x%x%x %d+ %x%x%x%x%x%x%x%x\n",at)
   if not after then break end
   at=after+1
  end
 end
 return list,dropped
end
function M.format(list)
 local out={header.."\n"}
 for i=math.max(1,#list-M.keep+1),#list do
  local r=list[i]
  r.check=r.check or sum(r.body)
  out[#out+1]=string.format("save %s %d %s\n%s\n",r.crc,#r.body,r.check,r.body)
 end
 return table.concat(out)
end

local function read(path)
 local f=io.open(path,"rb")
 if not f then return end
 local text=f:read("a")
 f:close()
 return text
end
local function key(crc) return string.format("%08X",crc&0xFFFFFFFF) end

-- path is the file. log is told about anything a person may want to look at.
function M.open(path,log)
 log=log or function() end
 local store,list={},{}
 local blocked=false
 local function load(from)
  local text=read(from)
  if not text then return end
  local found,dropped=M.parse(text)
  if found and dropped==0 then return found end
  if text:match("^inner circle %d+") and not found then
   blocked=true
   log("unknown relationship file version, writes disabled")
   return {}
  end
  local bad=io.open(from..".bad","wb")
  if not bad then blocked=true;return found end
  bad:write(text);bad:close()
  if read(from..".bad")~=text then blocked=true;return found end
  log("relationship file damaged; a copy is kept as "..from:match("[^/\\]+$")..".bad")
  return found
 end
 list=load(path) or load(path..".tmp") or load(path..".bak") or {}
 function store.count() return #list end
 -- data is a session snapshot. Old messages are left out so the file stays small.
 function store.put(crc,data)
  local slim={}
  for k,v in pairs(data) do slim[k]=v end
  local talk=data.history or {}
  slim.history={}
  for i=math.max(1,#talk-M.talk+1),#talk do slim.history[#slim.history+1]=talk[i] end
  local ok,body=pcall(M.pack,slim)
  if not ok then log("relationships not saved: "..tostring(body));return false end
  local name=key(crc)
  if blocked then return false end
  local nextList={}
  for _,v in ipairs(list) do if v.crc~=name then nextList[#nextList+1]=v end end
  nextList[#nextList+1]={crc=name,body=body}
  while #nextList>M.keep do table.remove(nextList,1) end
  local temp,backup=path..".tmp",path..".bak"
  local function fail()
   blocked=true
   log("relationship write failed; further writes disabled this session")
   return false
  end
  local text=M.format(nextList)
  local f=io.open(temp,"wb")
  if not f then return fail() end
  local wrote=f:write(text)
  local closed=f:close()
  if not wrote or not closed or read(temp)~=text then return fail() end
  local prior=read(path)
  if prior then
   if read(backup) and not os.remove(backup) then return fail() end
   if not os.rename(path,backup) then return fail() end
  end
  if not os.rename(temp,path) then
   if prior then os.rename(backup,path) end
   return fail()
  end
  list=nextList
  return true
 end
 function store.get(crc)
  local name=key(crc)
  for i=#list,1,-1 do
   if list[i].crc==name then
    local data,why=M.unpack(list[i].body)
    if type(data)=="table" and data.version==1 and type(data.history)=="table" and type(data.seen)=="table"
      and type(data.awards)=="table" and type(data.trust)=="number" then
     -- A save that is still played is not among the first to go.
     table.insert(list,table.remove(list,i))
     return data
    end
    log("relationship record "..name.." unreadable: "..tostring(why or "shape"))
    return
   end
  end
 end
 return store
end
return M
