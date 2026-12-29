-- Who answers a call says only what the story allows, whichever of the two lines is due.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Facts=require("inner_circle"),require("inner_progress"),require("inner_facts")
local Calls=require("inner_calls")
local heard=0
for _,vk02 in ipairs({"unstarted","complete"}) do for level,points in pairs({[3]=75,[4]=100}) do for seed=1,12 do
 local w={single=true,free=true,control=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",
  vk02=vk02,vk04a="unstarted",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",
  wr08="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true}}
 for _,n in ipairs(P.names) do w.known[n]=true end
 local said
 local s=Core.new("t","save",{storySeed=seed,say=function(_,t) said=t end,random=function() return 0 end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.contacts,s.data.finales={Aisha=points},{Aisha=level==4}
 s:sync(w)
 s.caller="Aisha";s:record("joined");assert(not said and #s.data.history==0,"nothing pops up when they get there")
 for _,key in ipairs({"missed"}) do for _=1,4 do
  s.caller="Aisha";said=nil
  local n=#s.data.history
  s:record(key)
  local text=said or #s.data.history>n and s.data.history[#s.data.history].text
  assert(text,key.." is answered");heard=heard+1
  assert(Facts.fits(w,"Aisha",text),"vk02 "..vk02..", level "..level..": "..text)
 end end
end end end
print("inner call words OK: "..heard.." answers fit the story")
