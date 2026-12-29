local P=require("inner_progress")
local bank=require("inner_style_lines")
local A={events={"hair","clothes","stale","colors","kings","carnales","rollerz","purple","vivid","natural"},globalDelay=60,contactDelay=300}
local palette={}
for word in ("red blue green purple yellow pink orange white black gray brown tan cyan gold silver beige navy burgundy"):gmatch("%a+") do
 palette[word]=word
end
palette.grey="gray"
palette.navy="blue"
palette.burgundy="red"
function A.color(variant)
 if type(variant)~="string" then return end
 local primary=variant:lower():match("^[^ ]+")
 if not primary then return end
 for word in primary:gmatch("%a+") do
  local base=word:gsub("^light",""):gsub("^dark",""):gsub("^med","")
  if palette[base] then return palette[base] end
 end
end
local tones={}
for i,name in ipairs(require("custom").hair_colours) do
 tones[name]=i>=11 and "vivid" or i==8 and "bleached" or "natural"
end
local teams={red="carnales",blue="rollerz",yellow="kings",gold="kings",purple="purple"}
local outer={"Coat","Overshirt","Special T-Shirts","Undershirt"}
function A.describe(parts)
 local visible={"Hat","Pants","Shoes"}
 for _,slot in ipairs(outer) do
  if parts[slot] then table.insert(visible,slot);break end
 end
 local pieces,colors,votes={},{},{}
 for _,slot in ipairs(visible) do
  local piece=parts[slot]
  if piece then
   pieces[#pieces+1]=slot.."="..piece.id.."/"..piece.variant
   local color=A.color(piece.variant)
   if color then colors[color]=true end
   local team=teams[color]
   if team then votes[team]=(votes[team] or 0)+1 end
  end
 end
 local group,high=nil,1
 for team,n in pairs(votes) do
  if n>high then group,high=team,n elseif n==high and n>=2 then group=nil end
 end
 local tone=parts.Hair and parts.Hair.tone
 local names={}
 for name in pairs(colors) do table.insert(names,name) end
 table.sort(names)
 return {group=group,tone=tone,shade=tones[tone],clothes=table.concat(pieces,"|"),hair=parts.Hair and parts.Hair.id or "none",
  hat=parts.Hat~=nil,count=#names,colors=table.concat(names,", ")}
end
-- Calendar order mirrors the year, month, day and time comparison at 820E6BA4.
function A.expired(now,deadline)
 if not now or not deadline or now[1]==0 or deadline[1]==0 then return nil end
 for i=1,4 do
  if now[i]~=deadline[i] then return now[i]>deadline[i] end
 end
 return false
end
function A.inspect(ctx,p,F)
 local G=require("game")
 local parts=F.inner_worn(ctx,p)
 if not parts then return "Outfit unavailable" end
 local v=A.describe(parts)
 local function date(a)
  return {wml.read_u16(a),wml.read_u8(a+2),wml.read_u8(a+3),wml.read_u32(a+12)}
 end
 local old=A.expired(date(0x82B2EF30),date(p+3992))
 local info="Colors "..v.count.." ("..v.colors..") | stale "..tostring(old).." | hair "..(v.tone or "?").." | colors "..(v.group or "-")
 wml.log("Inner Circle outfit "..info)
 return info
end
function A.line(s,name,event,w)
 local id="style."..name.."."..event.."."..s:level(name)
 local list=bank[name][event][s:level(name)]
 if w then list=require("inner_facts").only(w,name,list) end
 if #list==0 then return nil,id end
 local index=(s.data.seen[id] or 0)%#list+1
 return list[index],id
end
-- Supply confirmed observations and monotonic gameplay seconds only.
function A.observe(s,w,name,look,now)
 if not P.present(s,w,name) or s.phase~="idle" or s.result or not w.witness or w.witness~=name
  or not w.committed or w.preview or w.disguise
  or not look or type(now)~="number" or now<0 or now~=now then return end
 s.observers=s.observers or {}
 if now<(s.styleClock or 0) then return end
 s.styleClock=now
 local prev=s.observers[name]
 s.data.lastTone=s.data.lastTone or {}
 local prior=s.data.lastTone[name]
 if not prev and prior then
  prev={tone=prior,shade=tones[prior],at=0,clothes=look.clothes,group=look.group}
 end
 if not look.hat and look.shade and look.hair~="none" then s.data.lastTone[name]=look.tone end
 local nextSeen={hair=look.hat and prev and prev.hair or (not look.hat and look.hair or nil),
  tone=look.tone,shade=look.shade,group=look.group,
  clothes=look.clothes,stale=look.stale,at=prev and prev.at or 0}
 if look.hat or not look.shade then
  nextSeen.tone=prev and prev.tone
  nextSeen.shade=prev and prev.shade
 end
 s.observers[name]=nextSeen
 if not prev or now<(s.nextStyle or 0) or now<prev.at then return end
 local event
 if not look.hat and look.shade=="natural" and prev.shade=="vivid" then event="natural"
 elseif not look.hat and look.shade=="vivid" and look.tone~=prev.tone then event="vivid"
 elseif look.group and prev.group~=look.group then event=look.group
 elseif not look.hat and prev.hair and look.hair~=prev.hair and look.hair~="none" then event="hair"
 elseif look.clothes~="" and look.clothes~=prev.clothes then
  event=look.count>=3 and "colors" or "clothes"
 elseif look.clothes~="" and look.stale==true and prev.stale==false then event="stale" end
 if not event then return end
 local text,id=A.line(s,name,event,w)
 if not text then return end
 s.data.seen[id]=(s.data.seen[id] or 0)+1
 s.data.history[#s.data.history+1]={id=id,who=name,text=text,channel="in person"}
 nextSeen.at=now+A.contactDelay
 s.nextStyle=now+A.globalDelay
 return text,event
end
function A.preview(s,w,current)
 local page={title="Appearance rehearsal",rows={}}
 for _,name in ipairs(P.names) do
  if P.present(s,w,name) then
   table.insert(page.rows,{kind="page",needs="none",label=name,open=function()
    local rows={}
    local fixture={witness=name,committed=true}
    setmetatable(fixture,{__index=w})
    local demo=require("inner_circle").new("style","preview",{})
    demo.data.seen.welcome=1
    demo.data.trust=s.data.trust
    demo.data.contacts={[name]=P.pointsFor(s,name)}
    demo.data.finales={[name]=s:level(name)==4}
    demo.data.finale=s:level(name)==4
    local look={clothes="first",hair="first",stale=false,count=1}
    local clock=0
    A.observe(demo,fixture,name,look,clock)
    for _,event in ipairs(A.events) do
     rows[#rows+1]={kind="action",needs="none",label="Simulate "..event,run=function()
      if not current() or not P.present(s,w,name) then return "Unavailable" end
      clock=clock+A.contactDelay
      if event=="natural" or event=="vivid" then
       look.shade=event=="natural" and "vivid" or "natural"
       look.tone=event=="natural" and "Blue" or "Black"
       demo.observers[name].shade=look.shade
       demo.observers[name].tone=look.tone
       look.shade=event
       look.tone=event=="natural" and "Black" or "Blue"
      elseif event=="hair" then look.hair=tostring(clock)
      elseif event=="stale" then
       look.stale=false
       A.observe(demo,fixture,name,look,clock)
       look.stale=true
      else
       demo.observers[name].group=nil
       look.group=event~="colors" and event~="clothes" and event or nil
       look.clothes=tostring(clock)
       look.count=event=="colors" and 3 or 2
       look.stale=false
      end
      return A.observe(demo,fixture,name,look,clock)
     end}
    end
    for level=1,4 do
     for _,event in ipairs(A.events) do
      for i,line in ipairs(bank[name][event][level]) do
       rows[#rows+1]={kind="action",needs="none",label="L"..level.." "..event.." "..i,help=line,
        run=function() if current() and P.present(s,w,name) then return line end end}
      end
     end
    end
    return {title=name.." | Preview",rows=rows}
   end})
  end
 end
 if #page.rows==0 then return "Nobody available" end
 return page
end
return A
