package.path="SRTweakMenu/?.lua;"..package.path
local C,P,H=require("inner_circle"),require("inner_progress"),require("inner_church")
local ids={Gat="vk01",Julius="vk07",Aisha="vk02",Troy="tss02",Dex="lc02",Lin="wr03"}
local count=0
for name,id in pairs(ids) do
 for level,x in ipairs({0,30,75,100}) do
  for choice=1,2 do
   for _,mode in ipairs({"sms","visit"}) do
    local w={single=true,free=true,control=true,replay=false,forced=false,tss01="complete",known={Julius=true,[name]=true},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,vk04a="unstarted",vk02="unstarted",lc03="unstarted",wr04="unstarted",churchSafe=true,absent={Aisha=true}}
    local s=C.new("s","s",{})
    s:sync(w)
    s.data.trust=x;s.data.contacts={[name]=x};s.data.finale=level==4;s.data.finales={[name]=level==4}
    local visit=mode=="visit" and function() return true end or nil
    local function open() return P.open(s,w,name,"roots",visit) end
    assert(not open())
    w[id]="complete"
    assert(not open())
    local key=name:lower().."Informed"
    w[key]=true;w.storyWitness={[id]=name}
    if name=="Aisha" then local n=0;for m=1,200 do n=n+#H.roster(s,w,m*90) end;assert(n>0,"Aisha hides at the church") end
    if visit and name=="Lin" then assert(not open())
    else
     local t=assert(open())
     w.storyWitness[id]=nil
     assert(not P.reply(s,w,t,choice) and s.phase=="idle")
     w[key]=true;w.storyWitness={[id]=name}
     local u,first=open()
     assert(first)
     s:stop("back")
     local v,second=open()
     assert(second~=first and P.reply(s,w,v,choice))
     assert(not open() and P.pointsFor(s,name)==x)
     local h=s.data.history
     for _,i in ipairs({#h-3,#h-1}) do
      local line=h[i].text
      -- They are asked in words. Only an answer may be a gesture, and only while the player hardly talks.
      if visit and i==#h-1 and level<3 and line:sub(1,1)=="[" then assert(#line<=70)
      else local _,words=line:gsub("%S+","")
       assert(#line<=70 and words<=({3,6,14,70})[level],line)
      end
     end
     count=count+1
    end
   end
  end
 end
end
assert(count==88,count)
print("IC 88 story-specific branches passed")
