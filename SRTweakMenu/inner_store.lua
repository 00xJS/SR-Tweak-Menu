-- Memory only. A snapshot returns only for the exact campaign and revision that
-- wrote it. Anything else gets nil, and the caller stays session-only.
local M={}
local function valid(x) return type(x)=="string" and x~="" and not x:find("|",1,true) end
function M.new()
 local kept,store={},{}
 function store.put(campaign,revision,session)
  if not valid(campaign) or not valid(revision) or type(session)~="table" or session.data.save~=campaign then return false end
  -- A retry nobody has answered holds no reward or message yet, so it may be left out.
  if session.phase~="idle" or session.result and not require("inner_progress").undecided(session.result) then return false end
  kept[campaign.."|"..revision]=session:snapshot()
  return true
 end
 function store.get(campaign,revision)
  if not valid(campaign) or not valid(revision) then return nil,"session only" end
  local found=kept[campaign.."|"..revision]
  if not found then return nil,"session only" end
  return found,"matched"
 end
 return store
end
return M
