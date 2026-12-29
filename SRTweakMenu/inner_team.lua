-- Pure adapter for inner_shared. A trusted observer supplies confirmed event edges.
-- One line ID per group. Never send dialogue, trust records or local decisions over the wire.
local words=require("inner_team_words")
local T={}
local function pool(name,event)
 if not words[name] or event=="repair" then return end
 if event=="crew" or event=="crewbig" then return require("inner_road_"..name:lower())[event] end
 local rows=words[name][event]
 if rows then return {{rows[1],rows[2]},{rows[3],rows[4]}} end
end
function T.read(session,level,eligible)
 local v=session.v
 local msg=v and v.line
 if not msg or eligible~=true or msg.who~=v.who or msg.expires<=session.now or v.choice
  or not v.members or #v.members<2 or math.type(level)~="integer" or level<1 or level>4 then return end
 local term,event,n=msg.key:match("^team%.(%d+)%.(%a+)%.(%d+)$")
 if tonumber(term)~=v.term then return end
 local rows=pool(v.who,event)
 if not rows then return end
 local list=rows[level>=3 and 2 or 1]
 return list[1+tonumber(n)%#list]
end
function T.react(session,e)
 local v=session.v
 if not session:owner() or not e or e.mid~=v.mid or e.term~=v.term or e.confirmed~=true or e.eligible~=true
  or v.stage=="offered" or #v.members<2 or math.type(e.id)~="integer" or e.id<1 or e.id<=(v.lastCue or 0) then return end
 local present=false
 for _,i in ipairs(v.members) do if e.peer==i then present=true end end
 if not present then return end
 local event=e.event
 if event=="crew" and #v.members>2 then event="crewbig"
 elseif event=="crewbig" then return end
 if type(event)~="string" or not pool(v.who,event) then return end
 v.lastCue=e.id
 if v.choice or session.now<(v.nextCue or 0) or v.line and v.line.expires>session.now then return end
 session.cues=session.cues or {}
 local id=v.who.."."..event
 local r=session.cues[id] or {n=(session.epoch+session.serial)%6}
 if session.now<(r.after or 0) then return end
 local key="team."..v.term.."."..event.."."..r.n
 if session.seq>=99999 or not session:line(v.who,key) then return end
 v.line={key=key,who=v.who,expires=session.now+3}
 session.cues[id]={n=(r.n+1)%6,after=session.now+25}
 v.nextCue=session.now+7
 return key
end
return T
