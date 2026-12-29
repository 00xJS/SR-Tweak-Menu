-- What the running game says about the story. Plain memory reads: no engine calls and no writes.
-- A value that cannot be read stays nil, and everything that needs it stays quiet.
local P=require("inner_progress")
local M={}
M.__index=M
local COUNT,STATUS,RECORDS=0x82B31084,0x82B31088,0x82B313A8
local DATE,STATS=0x82B2EF30,0x82B89A80
-- Who asks the player to do each job. Jobs after the giver is out of reach have no entry.
M.jobs={tss02="Julius",vk01="Gat",vk02="Gat",vk03a="Gat",vk04a="Gat",vk05="Julius",vk06a="Gat",vk06b="Gat",
 vk07="Julius",vk08="Gat",vk09="Gat",wr01="Lin",wr02="Lin",wr03="Lin",wr04="Lin",wr05="Lin"}
for i=1,10 do M.jobs[string.format("lc%02d",i)]="Dex" end
M.strongholds={"saintsrow_stronghold","barrio_stronghold","docks_sh_peninsula","docks_stronghold_ware",
 "factory_sh_oil","factory_sh_steel","downtown_sh_parking","projects_police","projects_sh_loft",
 "redlight_sh_rooftop","vksuburb_sh_grocery","wrsuburb_stronghold_price","wrsuburb_stronghold_apart",
 "racetrack_stronghold_store","truckyard_stronghold"}
-- Who was there, or gave the job and hears how it went.
M.informed={tss02={"Julius","Troy"},lc02={"Dex","Troy"},vk01={"Gat"},vk02={"Aisha"},wr01={"Lin"},
 wr02={"Lin","Troy"},wr03={"Lin"},wr04={"Lin"},wr05={"Lin"},lc07={"Julius"},vk05={"Gat"}}
local witness={tss02="Troy",vk07="Julius",wr03="Lin",vk01="Gat",lc02="Dex",vk02="Aisha"}
-- The activity behind each tip in inner_tips, on the streets of the one who tells.
M.tips={"tss_pimp01","wr_racing01","wr_chop01","vk_vandal01","vk_fraud01","lc_escort01","wr_hitman01","wr_fraud01"}
local tracked={"tss01","tss02","vk01","vk02","vk04a","vk05","vk07","lc02","lc03","lc07",
 "wr01","wr02","wr03","wr04","wr05","wr06","wr07","wr08"}

function M.new(api,ok) return setmetatable({api=api,ok=ok},M) end
local function name(self,at)
 local out={}
 for i=0,30 do
  local c=self.api.read_u8(at+i)
  if c==0 then break end
  if c<32 or c>126 then return end
  out[#out+1]=string.char(c)
 end
 if #out>0 then return table.concat(out) end
end
-- The mission table. Names stay put while a game is loaded, so they are read once per load.
-- Records and status words are two lists; the game pairs them by hash, and so does this.
function M:reset() self.index=nil end
function M:scan()
 local n=self.api.read_u32(COUNT)
 if n<20 or n>100 then return end
 if self.index and self.size==n then return self.index end
 local index,at,status={},{},{}
 for i=0,n-1 do at[self.api.read_u32(STATUS+i*8)]=STATUS+i*8 end
 for i=0,n-1 do
  local record=RECORDS+i*100
  local id=name(self,record+4)
  local word=at[self.api.read_u32(record)]
  if id and word then index[id],status[id]=record,word end
 end
 if not index.tss01 or not index.wr08 then return end
 self.index,self.status,self.size=index,status,n
 return index
end
-- complete, unlocked
function M:flags(id)
 local at=self.index and self.status[id]
 if not at then return end
 local bits=self.api.read_u8(at+4)
 return bits&0x40~=0,bits&0x80~=0
end
function M:done(id) local c=self:flags(id);return c==true end
function M:open(id) local c,u=self:flags(id);return u==true and c==false end
-- What is being played now, a mission or an activity.
function M:running()
 local at=self.api.read_u32(0x82B3106C)
 if at>=RECORDS and at<RECORDS+10000 and (at-RECORDS)%100==0 then return name(self,at+4) end
end
-- Where the start marker of an activity stands, when it is there and switched on. The game makes one object for it
-- (its handle is at record+52, kind 7) and hides it with bit 0x10 while something else is being played.
local OBJECTS=0x830866C8
function M:spot(id)
 local record=self.index and self.index[id]
 local _,unlocked=self:flags(id)
 if not record or not unlocked then return end
 local a,h=self.api,self.api.read_u32(record+52)
 if h==0 or h&0xFFFF>=4096 then return end
 local obj=a.read_u32(OBJECTS+12+(h&0xFFFF)*16)
 if not self.ok(obj) or a.read_u32(obj+68)~=h or a.read_u32(obj+72)~=7 or a.read_u8(obj+284)&0x10~=0 then return end
 local x,y,z=a.read_f32(obj+20),a.read_f32(obj+24),a.read_f32(obj+28)
 if x~=x or z~=z or math.abs(x)>5000 or math.abs(z)>5000 or math.abs(y)>1000 or x==0 and z==0 then return end
 return {x,y,z}
end
function M:reached(id) local c,u=self:flags(id);return c==true or u==true end

-- A whole number that only grows with the game's calendar. Nil before a level runs.
function M:day()
 local a=self.api
 local year,month,day=a.read_u16(DATE),a.read_u8(DATE+2),a.read_u8(DATE+3)
 if year==0 or month>11 or day<1 or day>31 then return end
 return year*372+month*31+day
end
function M:minute()
 local day=self:day()
 local h,m=self.api.read_u8(DATE+4),self.api.read_u8(DATE+5)
 if day and h<24 and m<60 then return day*1440+h*60+m end
end
function M:stat(id)
 local at=self.api.read_u32(STATS+id*64+52)
 if not self.ok(at) then return end
 local n=self.api.read_u32(at)
 if n<1000000 then return n end
end
function M:counts(p)
 local cds=p and p~=0 and self.api.read_u32(p+21228) or nil
 if cds and cds>60 then cds=nil end
 -- (the numbers are the game's own, from its list of names at 0x827D4960)
 local kills=0
 for _,id in ipairs({9,13,14}) do local n=self:stat(id);kills=kills and n and kills+n or nil end
 return {shots=self:stat(36),kills=kills,ran=self:stat(18),tags=self:stat(23),vandalism=self:stat(58),hijacking=self:stat(53),fraud=self:stat(52),cds=cds}
end

-- Every mission and stronghold somebody has words for (inner_brief_words.lua) that is behind the player.
function M:finished()
 if not self.index then return end
 local out={}
 for id in pairs(require("inner_brief_words").after) do if self:done(id) then out[id]=true end end
 return out
end
-- What the city still needs: jobs somebody gives out, and strongholds.
function M:left()
 if not self.index then return end
 local missions,hoods=0,0
 for id in pairs(M.jobs) do if self.index[id] and not self:done(id) then missions=missions+1 end end
 for _,id in ipairs(M.strongholds) do if self.index[id] and not self:done(id) then hoods=hoods+1 end end
 return {missions=missions,hoods=hoods}
end
-- Facts that follow from the table alone. attempted is what this save's record remembers.
local function story(self,data)
 local d=data or {}
 local f={known={},storyWitness={},past={}}
 local first=self:done("tss01")
 for _,n in ipairs({"Julius","Gat","Troy","Dex"}) do f.known[n]=first end
 f.known.Lin=self:done("tss02") or self:done("wr01")
 f.known.Aisha=self:done("vk01") or self:done("vk02") or d.vk02Seen==true
 f.introduced=f.known.Lin
 f.julius=first
 f.arrested=self:reached("tss03") or self:done("tss04")
 f.epilogue=self:done("tss04") or self:reached("tss05")
 f.gatRecovered=self:done("vk05")
 f.gatHeld=self:done("vk04a") and not f.gatRecovered
 f.dexAvailable=self:done("tss02") and not self:done("tss04")
 f.troy=first and not self:reached("tss03") and "early" or nil
 f.aishaPrivate=f.known.Aisha
 for id in pairs(require("inner_stories").missions) do f.past[id]=self:done(id) or nil end
 for _,id in ipairs(require("inner_words").missions) do f.past[id]=self:done(id) or nil end
 f.past.wr09=self:done("wr09") or nil
 for id,who in pairs(witness) do if self:done(id) then f.storyWitness[id]=who end end
 -- By the end of wr08 Johnny and Aisha have caught up. Wider knowledge waits for wr09.
 if self:done("wr08") then
  f.knowsLin={Julius=true,Troy=true,Gat=true,Aisha=f.known.Aisha or nil}
  if self:done("wr09") then for _,n in ipairs(P.names) do f.knowsLin[n]=true end end
 end
 return f
end
-- Evidence for the first link to a loaded save.
function M:baseline(crc,data)
 if not self:scan() then return end
 local f=story(self,data)
 f.freshRules=true
 f.solo,f.replay,f.verified=true,false,true
 f.campaign=string.format("%08X",crc)
 f.missions={}
 for _,id in ipairs(tracked) do f.missions[id]=self:done(id) and "complete" or "unstarted" end
 if data and data.wr06Seen and f.missions.wr06~="complete" then f.missions.wr06="failed" end
 f.day=self:day()
 return f
end
-- Keeps the session's picture of the story current. A mission in progress and a result
-- still waiting to be answered are left alone.
function M:refresh(s,w,p)
 if not self:scan() then return end
 local f=story(self,s.data)
 for _,n in ipairs(P.names) do w.known[n]=f.known[n]==true end
 for _,k in ipairs({"julius","arrested","epilogue","gatHeld","gatRecovered","dexAvailable","troy","aishaPrivate","storyWitness","knowsLin","past"}) do
  w[k]=f[k]
 end
 w.icMinute=self:minute()
 w.linIntroduced=f.introduced
 w.counts=self:counts(p)
 w.left=self:left()
 w.finished=self:finished()
 local held=s.phase=="mission" and s.mission or s.result and s.result.id
 local function status(id)
  if id==held then return end
  local complete=self:flags(id)
  if complete==nil then return end
  if complete then w[id]="complete"
  else
   -- Failed or quit, and answered for: it is on offer again like before.
   w[id]=id=="wr06" and s.data.wr06Seen and "failed" or "unstarted"
  end
 end
 for _,id in ipairs(tracked) do status(id) end
 for id in pairs(s.data.jobs or {}) do status(id) end
end
-- What each open job looks like today, for the reminders.
function M:facts(p)
 local out={}
 local respect=p and p~=0 and self.api.read_u32(p+3848)
 local function add(id)
  if not self:open(id) or not respect then return end
  local at=self.index[id]
  local kind,cost=self.api.read_u32(at+44),nil
  if kind==0 then cost=self.api.read_u32(at+96)
  elseif kind==3 then
   local def=self.api.read_u32(at+56)
   cost=self.ok(def) and self.api.read_u32(def+80) or nil
  end
  if cost then out[id]={open=true,actionable=respect>=cost} end
 end
 for id in pairs(M.jobs) do add(id) end
 for _,id in ipairs(M.strongholds) do add(id) end
 return out
end
-- A job counts from the first time it is on offer while its giver can be reached.
function M:assign(s,w,facts)
 local R=require("inner_reminders")
 for id,who in pairs(M.jobs) do if facts[id] then R.assign(s,w,id,who,"mission") end end
 for _,id in ipairs(M.strongholds) do if facts[id] then R.assign(s,w,id,"Julius","stronghold") end end
end
return M
