package.path="SRTweakMenu/?.lua;"..package.path
local C,P,A=require("inner_circle"),require("inner_progress"),require("inner_style")
local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",committed=true}
for _,n in ipairs(P.names) do w.known[n]=true end
local function part(v) return {id=v,variant=v} end
local parts={Pants=part("blue"),Undershirt=part("blue"),Coat=part("black"),Hair={id="crop",tone="Pink"}}
assert(not A.describe(parts).group)
for _,n in ipairs(P.names) do
 local s=C.new("a","save",{})
 s:sync(w)
 w.witness=n
 -- Gat only quotes Aisha once the story has reunited them.
 w.vk07="complete";w.vk02=n=="Gat" and "complete" or "unstarted"
 parts.Hair.tone="Pink"
 parts.Coat=part("black")
 parts.Pants=part("blue")
 assert(not A.observe(s,w,n,A.describe(parts),0))
 s=C.new("b","save",{},s:snapshot())
 parts.Hair.tone="Redhead"
 assert(select(2,A.observe(s,w,n,A.describe(parts),310))=="natural")
 parts.Hat=part("black")
 parts.Hair.tone="Red"
 assert(select(2,A.observe(s,w,n,A.describe(parts),620))=="clothes")
 parts.Hat=nil
 assert(select(2,A.observe(s,w,n,A.describe(parts),930))=="vivid")
 local clock=930
 for c,e in pairs({blue="rollerz",red="carnales",yellow="kings",purple="purple"}) do
  clock=clock+310
  parts.Pants=part(c)
  parts.Coat=part(c.."_white")
  assert(select(2,A.observe(s,w,n,A.describe(parts),clock))==e)
 end
end
parts.Hat=part("purple")
parts.Shoes=part("purple")
parts.Pants=part("red")
parts.Coat=part("red")
assert(not A.describe(parts).group)
for i,tone in ipairs(require("custom").hair_colours) do
 parts.Hair.tone=tone
 assert(A.describe(parts).shade==(i==8 and "bleached" or i>=11 and "vivid" or "natural"))
end
print("IC six witnesses, 16 tones, what they wear and snapshot restoration passed")
