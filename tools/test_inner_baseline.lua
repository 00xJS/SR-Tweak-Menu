package.path="SRTweakMenu/?.lua;"..package.path
local B,P=require("inner_baseline"),require("inner_progress")
local f={solo=true,replay=false,verified=true,campaign="old",day=56,known={},aishaPrivate=true,
 missions={tss01="complete",tss02="complete",vk02="complete",vk04a="complete",lc02="complete",
 lc03="unstarted",wr01="complete",wr06="complete",wr07="complete",wr08="complete"},
 storyWitness={lc02="Dex"},dexAvailable=true}
for _,n in ipairs(P.names) do f.known[n]=true end
local s,w=B.load("first",f)
w.free,w.forced=true,false
for _,name in ipairs(P.names) do assert(s:level(name)==1 and P.pointsFor(s,name)==0) end
assert(s:unlocked() and s.data.jobDay==56 and not next(s.data.awards))
assert(not P.allowed(s,w,"Lin") and not P.allowed(s,w,"Gat"))
assert(P.allowed(s,w,"Aisha") and P.present(s,w,"Aisha"))
assert(P.ways(s,w,"Dex","roots"))
assert(not P.start(s,w,"wr01"))
for i=1,100 do assert(not P.tick(s,w,56,{},.1)) end
local history=require("inner_history")
local size=#s.data.history
assert(size==18 and not next(s.data.awards))
local page=history.page(s.data)
assert(#page.rows==5)
for _,row in ipairs(page.rows) do
 local thread=row.open()
 assert((#thread.rows==3 or #thread.rows==6) and thread.rows[1].label~="" and thread.rows[1].help:find("%S") and thread.title==row.label)
end
local again=B.load("repeat",f)
for i,line in ipairs(s.data.history) do
 assert(line.read and line.archived and w[line.mission]=="complete")
 assert(line.text==again.data.history[i].text)
end
history.seed(s,w,12)
assert(#s.data.history==size)
local variants={}
for seed=1,100 do
 f.seed=seed
 local sample=B.load("variant",f)
 variants[sample.data.history[1].text]=true
end
assert(next(variants,next(variants)))
f.seed=nil
s.data.contacts={Dex=75}
local snapshot=s:snapshot()
f.missions.lc03="complete"
local restored,world=B.load("again",f,snapshot)
world.free,world.forced=true,false
assert(#restored.data.history==size and restored.data.history[1].text==s.data.history[1].text)
assert(restored:level("Dex")==3 and not P.ways(restored,world,"Dex","roots"))
f.campaign="other";assert(not B.load("other",f,snapshot))
f.missions={tss01="unstarted"}
local early=B.load("early",f)
assert(not early:unlocked() and early:level("Dex")==1)
f.replay=true;assert(not B.load("replay",f))
print("Mid-campaign context, six level-one contacts, silence, revision and rollback passed")


-- Exercise both menu actions with a fake engine and a real card.
local game={MULTIPLAYER=10,playing=function() return true end,player=function() return 1 end,
 hook=function() return true end}
package.loaded.game=game
package.loaded.inner_story={read=function() return {tss01="complete",wr01="complete"},"wr01=complete" end}
local ui={width=function(_,_,text) return #text*9 end}
package.loaded.gameui=ui
wml={setting=function(k,v) return k=="inner_probe" or k=="inner_developer" or v end,read_u8=function() return 0 end,
 read_u32=function() return 44 end,log=function() end}
local menu=require("inner_menu")
local F={enabled=true,items={},categories={}}
menu.install(F)
F.items.inner_enabled.v=true
-- (2.6.181: the two rehearsal rows are only there for whoever builds the mod)
local rows={}
for _,r in ipairs(F.items.inner_circle.open().rows) do rows[r.label]=r end
rows[3],rows[4]=rows["Earlier texts preview"],rows["Preview Lin message"]
local pg=rows[3].open({})
assert(#pg.rows==2 and pg.rows[2].label=="Lin")
assert(pg.rows[2].open().rows[1].run()==rows[3].open({}).rows[2].open().rows[1].run())
rows[4].run()
menu.tick(true,{})
assert(not ui.message)
menu.tick(false,{})
assert(ui.message and #ui.message>=5)
F.items.inner_stop.run()
menu.tick(false,{})
assert(not ui.message)
print("Preview page, stable thread, UI message and cleanup passed")
