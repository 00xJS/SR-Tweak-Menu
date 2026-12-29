-- Import only current evidence. Never replay historical mission events.
local Core=require("inner_circle")
local M={}
local states={complete=true,active=true,failed=true,cancelled=true,unstarted=true}
local ids={"tss01","tss02","vk01","vk02","vk04a","vk05","vk07","lc02","lc03","lc07",
 "wr01","wr02","wr03","wr04","wr05","wr06","wr07","wr08"}
local names=require("inner_progress").names
function M.load(session,f,snapshot)
 if f.solo~=true or f.replay~=false or f.verified~=true or f.loading or
    type(f.campaign)~="string" or f.campaign=="" then return end
 if snapshot and snapshot.save~=f.campaign then return end
 local s=Core.new(session,f.campaign,{},snapshot)
 local w={known={},storyWitness={},single=true,replay=false,forced=true,free=false}
 for _,id in ipairs(ids) do
  local status=(f.missions or {})[id]
  w[id]=states[status] and status or "unknown"
  if w[id]=="complete" and f.storyWitness then w.storyWitness[id]=f.storyWitness[id] end
 end
 if w.tss01=="unknown" and f.canonized==true then w.tss01="complete" end
 for _,name in ipairs(names) do w.known[name]=(f.known or {})[name]==true end
 for _,field in ipairs({"julius","arrested","epilogue","gatHeld","gatRecovered","dexAvailable","aishaPrivate"}) do
  w[field]=f[field]
 end
 if f.troy=="early" then w.troy="early" end
 w.linIntroduced=f.introduced==true or w.tss02=="complete"
 if w.linIntroduced then w.known.Lin=true end
 if f.freshRules and not s.data.intro and (w.tss02=="unstarted" or not snapshot and w.tss02=="complete" and w.vk01=="unstarted" and w.wr01=="unstarted" and w.lc02=="unstarted" and not (f.past or {}).lc01) then
  s.data.intro={}
 end
 w.intro=s.data.intro
 if not w.intro and not snapshot and w.tss01=="complete" then
  if w.tss01=="complete" then s.data.seen.welcome=1 end
  local seed=math.tointeger(f.seed) or 0
  if not f.seed then
   for i=1,#f.campaign do seed=(seed*131+f.campaign:byte(i))%2147483647 end
  end
  require("inner_history").seed(s,w,seed)
  if math.type(f.day)=="integer" and f.day>0 then s.data.jobDay=f.day end
 end
 require("inner_history").tidy(s.data)
 return s,w
end
return M
