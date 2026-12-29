-- Save/load observers report events only. File access is on the game update thread.
-- A new game never inherits a global customization or a previous slot's overrides.
local M={queue={}}
function M.event(name,b)
 if name~="reset" and name~="teardown" and name~="load" and name~="save" then return end
 if b.replay~=0 or b.state>=7 and b.state<=9 then return end
 local crc
 if b.mp==0 then
  if name=="load" then crc=tonumber(b.value,16)
  elseif name=="save" then crc=b.crc end
 end
 if not crc or crc<=0 or crc>0xffffffff then
  if name=="save" then return end
  name="reset"
 end
 if #M.queue>=32 then M.queue={{"reset"}};return end
 M.queue[#M.queue+1]={name,crc}
end
local function valid(F,name)
 for _,v in ipairs(F.VOICE_LIST or {}) do if v[1]==name then return name end end
end
local function clear(F)
 F.body_gender.disarm()
 F.body_gender.value,F.body_gender.error,F.body_gender.failed=0,nil,{}
 for k in pairs(F.voice) do F.voice[k]=nil end
 F.wear_pending=nil
end
local function run(F,events)
 for _,e in ipairs(events) do
  local name,crc=e[1],e[2]
  if name~="save" then clear(F) end
  if crc then
   M.store=M.store or require("inner_save").open(wml.mod_folder.."/playa_profiles.txt",wml.log)
   if name=="load" then
    local d=M.store.get(crc)
    if d and d.profile==1 and d.save==crc then
     F.voice.want=valid(F,d.voice)
     local n=math.tointeger(d.body or 0)
     if n and n>=-50 and n<=50 then F.body_gender.value=n end
    end
   elseif name=="save" then
    local d={version=1,profile=1,save=crc,body=F.body_gender.value,voice=valid(F,F.voice.want),
     seen={},awards={},trust=0,history={}}
    if not M.store.put(crc,d) then error("profile write failed") end
   end
  end
 end
end
function M.update(F)
 if not M.queue[1] then return end
 local q=M.queue
 M.queue={}
 local ok,err=pcall(run,F,q)
 if not ok then
  for _,e in ipairs(q) do if e[1]~="save" then clear(F);break end end
  if not M.warned then M.warned=true;wml.log("[SRT] Player profile unavailable: "..tostring(err)) end
 end
end
return M
