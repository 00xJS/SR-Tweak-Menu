package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local P=require("inner_progress")
local A=require("inner_style")
local bank=require("inner_style_lines")
local w={single=true,free=true,replay=false,forced=false,tss01="complete",julius=true,
 linIntroduced=true,wr06="unstarted",wr07="unstarted",known={},arrested=false,epilogue=false,
 dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",committed=true}
local unique={}
local function validate(line)
 assert(#line>0 and #line<=110 and not line:find("[^ -~]") and not unique[line],line)
 unique[line]=true
end
for _,name in ipairs(P.names) do w.known[name]=true end
for _,name in ipairs(P.names) do
 -- Gat only quotes Aisha once the story has reunited them.
 w.vk07="complete";w.vk02=name=="Gat" and "complete" or nil
 for level,points in ipairs({0,30,75,100}) do
  local s=C.new("a","b",{})
  s:sync(w)
  s.data.contacts={[name]=points}
  s.data.trust=points
  s.data.finales={[name]=level==4}
  s.data.finale=level==4
  for _,event in ipairs(A.events) do
   for variant=1,2 do validate(bank[name][event][level][variant]) end
  end
 end
end
assert(A.color("zootpants_red leather_black")=="red")
assert(A.color("darkblue_white")=="blue" and not A.color("default"))
assert(A.expired({2006,1,2,0},{2005,12,31,99}))
assert(not A.expired({2006,1,2,0},{2006,1,2,0}))
local s=C.new("new","campaign",{})
s:sync(w)
w.witness="Lin"
local parts={Pants={id="jeans",variant="blue"},Shoes={id="s",variant="black"},
 Coat={id="coat",variant="darkblue_white"},Undershirt={id="shirt",variant="red"}}
local function observe(time,stale)
 local v=A.describe(parts)
 v.stale=stale
 return A.observe(s,w,"Lin",v,time)
end
assert(A.describe(parts).count==2)
assert(not observe(0,false))
parts.Coat.variant="purple"
local first,event=observe(1,false)
assert(event=="colors")
assert(not observe(2,false))
parts.Hair={id="fade"}
w.preview=true
assert(not observe(310,false))
w.preview=false
assert(select(2,observe(311,false))=="hair")
assert(select(2,observe(620,true))=="stale")
assert(not observe(960,true))
parts.Coat.variant="blue"
assert(select(2,observe(970,false))=="rollerz")
parts.Coat.variant="purple"
assert(observe(1300,false)~=first)
w.wr06="active"
assert(not observe(1610,true))
assert(s.data.trust==0)
print("IC 480 style lines, 72 alternate answers and appearance changes passed")
w.wr06="unstarted"
local preview=A.preview(s,w,function() return true end)
for _,contact in ipairs(preview.rows) do
 local page=contact.open()
 for i=1,#A.events do
  local one=page.rows[i].run()
  local two=page.rows[i].run()
  assert(one and two and one~=two)
 end
end
