package.path="SRTweakMenu/?.lua;"..package.path
local C,P,S=require("inner_circle"),require("inner_progress"),require("inner_stories")
local cap={3,6,14,70}
local used,lines,talks={},0,0
local function clean(x,max)
 assert(#x<=max and not x:find("[^ -~]") and not used[x],x);used[x]=true;lines=lines+1
end
local function words(x) local _,n=x:gsub("%S+","");return n end
-- What hands and a face can do anywhere. Places, other people and things in another room stay out of it.
local function gesture(g,at)
 assert(g==false,at..": no stage directions in the answers");if g==false then return end
 assert(g:match("^%[.+%]$"),at)
 for _,w in ipairs({"Sunnyvale","docks","the Row","across","toward","street","road","pew","pulpit","door","room","wall","map","seat","Johnny","Lin","church","window","car"}) do
  assert(not g:find("%f[%w]"..w.."%f[%W]"),at.." points at something that is not there: "..g)
 end
end
for _,name in ipairs(P.names) do
 assert(#S.rows[name]==4,name)
 for _,r in ipairs(S.rows[name]) do
  local at=name.."."..r[1]
  assert(#r[3]==4 and #r[5]==4,at)
  local function playa(t)
   for l=1,4 do local x=t[l]
    assert(#x<=70 and not x:find("[^ -~]") and words(x)<=cap[l],at.." level "..l..": "..x.." "..#x)
   end
  end
  playa(r[3])
  assert(r[4]==false,at.." is opened with words")
  for l=1,4 do clean(r[5][l][1],100);clean(r[5][l][2],100) end
  for i=6,7 do local c=r[i]
   assert(#c==4,at);playa(c[1]);gesture(c[2],at)
   for b=3,4 do clean(c[b][1],100);clean(c[b][2],100) end
  end
  for l=1,4 do assert(r[6][1][l]~=r[7][1][l],at) end
 end
end
-- Every talk at every level, both choices, by text and in person.
local function world(name,past)
 local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",tss02="complete",known={},
  julius=true,arrested=false,epilogue=false,linIntroduced=true,dexAvailable=true,troy="early",aishaPrivate=true,past=past}
 for _,id in ipairs({"vk02","vk04a","vk07","wr06","wr07","wr08","wr04","lc03"}) do w[id]="unstarted" end
 w.known.Julius,w.known[name]=true,true
 return w
end
local function session(w,name,points)
 local s=C.new("s","s",{});s:sync(w)
 s.data.trust=points;s.data.contacts={[name]=points};s.data.finale=points==100;s.data.finales={[name]=points==100}
 return s
end
for _,name in ipairs(P.names) do for _,r in ipairs(S.rows[name]) do
 local index="story."..r[1]
 for level,points in ipairs({0,30,75,100}) do for choice=1,2 do for visit=0,1 do
  local w=world(name,{[r[1]]=true})
  if name~="Lin" then w.vk07="complete" end
  if name=="Gat" or name=="Aisha" then w.vk02="complete" end
  if name=="Aisha" and visit==1 then w.vk02="unstarted" end
  local s=session(w,name,points)
  local here=visit==1 and function() return true end or nil
  assert(S.next(s,w,name)==index)
  local t,text=P.open(s,w,name,index,here)
  assert(t and text,name.." "..index.." level "..level.." visit "..visit)
  local said=P.reply(s,w,t,choice)
  assert(said and said~=text)
  local h=s.data.history
  assert(h[#h].text==said and h[#h-1].who=="Playa" and h[#h-3].who=="Playa")
  assert(h[#h-3].text:sub(1,1)~="[","asked in words")
  if h[#h-1].text:sub(1,1)=="[" then assert(visit==1 and level<3) end
  assert(P.pointsFor(s,name)==points,"no trust for talk about the past")
  assert(not S.next(s,w,name) and not P.open(s,w,name,index,here),"told once a level")
  talks=talks+1
 end end end
end end
-- Told again once at the next level.
do
 local w=world("Troy",{lc02=true});local s=session(w,"Troy",0)
 P.reply(s,w,P.open(s,w,"Troy","story.lc02"),1)
 assert(not S.next(s,w,"Troy"))
 s.data.contacts.Troy=30;assert(S.next(s,w,"Troy")=="story.lc02")
end
-- Nothing unless the mission is finished, and nothing that the story has moved past.
do
 local w=world("Julius",{});local s=session(w,"Julius",0)
 assert(not S.next(s,w,"Julius"));w.past=nil;assert(not S.next(s,w,"Julius"))
 w.past={wr08=true};assert(S.next(s,w,"Julius")=="story.wr08")
 w.past.wr09=true;assert(not S.next(s,w,"Julius"))
 -- King's name waits for the mission that brings him in.
 w.past={vk08=true};s.data.contacts.Julius=0
 for _=1,8 do local t,x=P.open(s,w,"Julius","story.vk08");if t then assert(not x:find("Ben"));s:stop("next") end end
end
-- A held Gat is not talked about, a mission that ends mid-talk stops it, and talks keep their distance.
do
 local w=world("Troy",{vk05=true,lc02=true});local s=session(w,"Troy",75)
 w.vk04a="complete";w.gatRecovered=false
 local t=P.open(s,w,"Troy","story.vk05");assert(not t)
 w.gatRecovered=true;t=assert(P.open(s,w,"Troy","story.vk05"))
 w.past={lc02=true};assert(not P.reply(s,w,t,1) and s.phase=="idle")
 w.past={vk05=true,lc02=true};s.data.clock=1000
 assert(P.reply(s,w,P.open(s,w,"Troy","story.vk05"),2))
 assert(not S.next(s,w,"Troy"));s.data.clock=1000+S.rest;assert(S.next(s,w,"Troy")=="story.lc02")
end
-- The contact page offers one, for texts and for a visit.
do
 local w=world("Dex",{lc04=true,lc10=true});local s=session(w,"Dex",75)
 local yes=function() return true end
 for _,here in ipairs({false,true}) do
  local page=require("inner_contacts").page(s,w,yes,here and "Dex" or nil,true)
  if not here then for _,r in ipairs(page.rows) do if r.label=="Dex" then r.run();break end end end
  local n,first=0,page.rows[1].label
  for _,r in ipairs(page.rows) do for _,x in ipairs(S.rows.Dex) do if r.label==x[3][3] or r.label==x[4] then n=n+1 end end end
  -- What happened is talked about face to face. By text only with somebody who cannot be met.
  assert(n==(here and 1 or 0),"stories on the page: "..n)
  assert(not here or first==S.rows.Dex[4][3][3] or page.rows[2].label==S.rows.Dex[4][3][3],first)
 end
end
print("inner stories OK: "..lines.." lines, "..talks.." talks")
-- Backing out and revisiting must advance the church bag once, not twice.
for _,name in ipairs(P.names) do
 for _,r in ipairs(S.rows[name]) do
  local w=world(name,{[r[1]]=true})
  w.vk07,w.vk02="complete",name=="Aisha" and "unstarted" or "complete"
  local s=session(w,name,0)
  local function visit() return true end
  local id="story."..r[1]
  local t,a=P.open(s,w,name,id,visit)
  assert(t);s:stop("back")
  local u,b=P.open(s,w,name,id,visit)
  assert(u and a~=b,"church repeated "..name.." "..id)
  assert(not a:find("Stay off the phone") and not b:find("Stay off the phone"))
  assert(r[4]==false)
 end
end
