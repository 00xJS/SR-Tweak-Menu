-- A line may name somebody only while the story supports it. One rule for every file.
-- late: lines that are about her after her death (inner_late.lua).
local M={late={}}
local function names(text,who) return text:find("%f[%a]"..who.."%f[%A]")~=nil end
-- The city buries Aisha in vk02. Before it nobody says so, and after it she has no studio and no shows.
local buried={"supposed to be dead","car bomb I planned","The car bomb beat","car bomb jokes","my own funeral","forget I'm dead","think I'm dead","thinks I'm dead","If I still had shows","dead woman","since the funeral","at my funeral"}
-- wr07 ends with Sharp. wr08 opens with Martyrs. Price is still alive until wr09.
local sharpGone={"before he died","on Sharp's money","Sharp paid for that whole jury"}
local priceGone={"Price is gone","Price is dead","Price is done","You got Price"}
-- Words that are only true after dark.
local dark={"%f[%a][Tt]onight%f[%A]","this late%f[%A]","[Gg]ood night%.$","[Gg]o to bed%.$","past midnight","after midnight%."}
function M.night(text)
 for _,p in ipairs(dark) do if text:find(p) then return true end end
 return false
end
function M.fits(w,speaker,text)
 if type(text)~="string" then return false end
 -- w.hour is the game's clock; without it there is no rule.
 if w.hour and w.hour>=6 and w.hour<18 and M.night(text) then return false end
 if w.vk02~="complete" then
  if speaker=="Aisha" and text:find("%f[%w]I'm dead%f[%W]") then return false end
  for _,t in ipairs(buried) do if text:find(t,1,true) then return false end end
 elseif speaker=="Aisha" and text:find("in the booth",1,true) then return false end
 if w.wr07~="complete" and w.wr08~="complete" then for _,t in ipairs(sharpGone) do if text:find(t,1,true) then return false end end end
 if not (w.finished or {}).wr09 and not (w.past or {}).wr09 and w.wr09~="complete" then for _,t in ipairs(priceGone) do if text:find(t,1,true) then return false end end end
 -- Julius keeps his past with King to himself until the mission where he tells it.
 if names(text,"Ben") and w.vk07~="complete" then return false end
 -- Gat and Aisha are not speaking until she comes back.
 if speaker=="Gat" and (names(text,"Aisha") or names(text,"Eesh")) and w.vk02~="complete" then return false end
 if speaker~="Gat" and (names(text,"Johnny") or names(text,"Gat"))
  and not require("inner_progress").gatFree(w) then return false end
 if names(text,"Lin") and not M.late[text] and (w.wr06~="unstarted" or
  w.wr07 and w.wr07~="unstarted" or w.wr08 and w.wr08~="unstarted") then return false end
 return true
end
function M.only(w,speaker,list)
 local out={}
 for _,text in ipairs(list) do if M.fits(w,speaker,text) then out[#out+1]=text end end
 return out
end
function M.pick(s,w,speaker,id,pair)
 local ok=M.only(w,speaker,pair)
 if #ok<2 then return ok[1] end
 -- Longer lists: all of them before one comes again.
 if #ok>2 then
  s.data.rotations=s.data.rotations or {}
  local r=s.data.rotations
  local n=r[id] or require("inner_replay").roll(s,id)
  r[id]=n+1
  return ok[1+n%#ok]
 end
 return require("inner_variants").pick(s,id,ok[1],ok[2])
end
return M
