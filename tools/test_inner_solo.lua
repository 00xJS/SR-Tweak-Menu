package.path="SRTweakMenu/?.lua;"..package.path
local mem={[0x82B2FD94]=100,[100]=123,[0x82B2FC28]=200,[200]=456}
-- As in the game: the list of active players holds the local player, linked at +4100.
local ME,PARTNER=0x91000000,0x92000000
mem[0x8309ABEC]=ME;mem[0x8309AC54]=ME
local hooks={}
local function read(a) return mem[a] or 0 end
local G={MULTIPLAYER=1,playing=function() return true end,player=function() return mem[0x8309ABEC] end,
 in_cutscene=function() return false end,screen_up=function() return false end,in_front_end=function() return false end,
 vehicle_object=function() end,vec=function(a) return 0,0,0 end,OBJECTS=0x5000000,P={VEHICLE=2496,HEALTH=0},CAMERA=0x6000000,
 pointer_ok=function(p) return p>0 end,hook=function(a,f) hooks[a]=f;return true end}
package.loaded.game=G
package.loaded.gameui={hush=function() end}
package.loaded.menu={parse_combo=function() return 0x200,4 end}
package.loaded.loadout={button_text=function() return "G" end}
package.loaded.inner_story={read=function() return {tss01="complete",tss02="complete",wr01="complete",
 wr06="incomplete",wr07="incomplete",wr08="incomplete"} end}
wml={read_u32=read,read_f32=read,read_u8=read,read_u16=read,mod_folder=os.getenv("TEMP"),log=print,
 setting=function(k,v) if k=="inner_solo_pilot" then return true end;return v end}
local menu=require("inner_menu")
local F={enabled=true,items={},categories={},on=function() return false end,guards_joining={},
 people={alive=function() return false end,models=function() return 0 end,most=8}}
-- This test is about sessions. The people and places have their own (test_inner_field).
require("inner_field").sense=function() end
menu.install(F)
assert(menu.phoneOption.v and not F.items.inner_handset,"the phone is a part of it")
menu.phoneOption.v=false
local function hook(a)
 local calls=0
 hooks[a]({r=function() return 0 end,call_original=function() calls=calls+1 end})
 assert(calls==1)
end
local function find(label)
 for _,row in ipairs(F.items.inner_circle.open().rows) do if row.label==label then return row end end
end
hook(0x82208C48)
F.items.inner_enabled.v=true
menu.tick(true,{})
assert(find("Start Inner Circle").run({})=="Reopen Inner Circle")
menu.tick(true,{})
local function contact()
 local p=find("Contacts").open()
 assert(p.rows[1].label=="Lin")
 p.rows[1].run()
 return p
end
local p=contact()
assert(p.rows[1].run() and p.rows[1].run())
assert(p.title:find("Trust [1-9]$"))  -- the first row is a question now
hook(0x82207428)
menu.tick(false,{})
mem[100]=456
hook(0x82208C48)
assert(p.rows[1].run()=="Expired choice")
assert(find("Start Inner Circle").run({})=="Reopen Inner Circle")
menu.tick(true,{})
assert(contact().title:find("Trust [1-9]$"))
-- The page is for playing: the switch, the people, what they wrote, the phone. Nothing to build the mod with, also not when
-- the log is asked for more (inner_probe).
do
 local seen={}
 for _,row in ipairs(F.items.inner_circle.open().rows) do seen[#seen+1]=row.label;if row.kind=="value" then assert(row.fmt and row.fmt(row.v)=="Original Blue",row.label) end end
 assert(table.concat(seen,"|")=="Inner Circle|The Crew|Message Log|Contacts|Tutorial",table.concat(seen,"|"))
 menu.phoneOption.v=true;seen={}
 for _,row in ipairs(F.items.inner_circle.open().rows) do seen[#seen+1]=row.label;if row.kind=="value" then assert(row.fmt and row.fmt(row.v)=="Original Blue",row.label) end end
 assert(table.concat(seen,"|")=="Inner Circle|The Crew|Message Log|Tutorial",table.concat(seen,"|"))
 menu.phoneOption.v=false
 local list=find("Message Log").open()
 assert(list.title=="Message Log" and #list.rows>0);for _,r in ipairs(list.rows) do assert(r.fixed or r.kind=="header") end
 for _,t in ipairs(find("Tutorial").open().rows) do for _,r in ipairs(t.open().rows) do assert(r.fixed and #r.help<=230 and not r.help:find("%%"),r.label) end end
end
-- A replay, a chained mission and the switch only pause. The next save keeps the record.
local function saveload(crc,why)
 mem[200]=crc
 hook(0x82207428)
 menu.tick(false,{})
 mem[100]=crc
 hook(0x82208C48)
 assert(find("Start Inner Circle").run({})=="Reopen Inner Circle")
 menu.tick(true,{})
 local page=find("Contacts").open()
 page.rows[1].run()
 assert(page.title:find("Trust [1-9]$"),why)
end
mem[0x8370DB31]=1;hook(0x82212728)
for _=1,50 do menu.tick(true,{}) end
assert(find("Mission replay") and not find("Contacts") and find("Message Log") and find("Tutorial"))
hook(0x82212BB0);mem[0x82B31080]=9;menu.tick(true,{})
mem[0x82B31080]=0;mem[0x8370DB31]=0;menu.tick(true,{})
assert(find("Contacts"),"the session resumes after a replay")
saveload(501,"after a replay")
mem[0x8370DB31]=1;menu.tick(true,{})
mem[200]=502;hook(0x82207428)
mem[0x8370DB31]=0;mem[100]=502;hook(0x82208C48)
saveload(503,"saved during a replay")
mem[0x82B31080]=10;menu.tick(true,{});mem[0x82B31080]=0
saveload(504,"after a chained mission")
F.items.inner_enabled.v=false;menu.tick(false,{});assert(not find("Contacts"))
mem[200]=505;hook(0x82207428);menu.tick(false,{})
F.items.inner_enabled.v=true;menu.tick(true,{})
assert(find("Contacts"),"the session resumes when switched back on")
mem[100]=505;hook(0x82208C48)
saveload(506,"saved while switched off")
-- The local player can be missing for a moment while the game rebuilds it.
mem[0x8309ABEC]=0
for _=1,200 do menu.tick(true,{}) end
mem[0x8309ABEC]=ME
menu.tick(true,{})
assert(find("Contacts"),"a rebuilt player keeps the session")
-- A partner hides the page at once. A brief one does not end the session.
mem[ME+4100]=PARTNER
menu.tick(true,{})
assert(not find("Contacts") and find("Co-op partner present"))
mem[ME+4100]=0
menu.tick(true,{})
assert(find("Contacts"),"a one-frame partner is ignored")
mem[ME+4100]=PARTNER
for _=1,60 do menu.tick(true,{}) end
mem[ME+4100]=0
menu.tick(true,{})
assert(not find("Contacts"),"a real partner ends the session")
assert(find("Start Inner Circle").run({})=="Load a solo save first")
-- Partner ahead of the local player, and a list that loops back on itself.
hook(0x82208C48)
mem[0x8309AC54]=PARTNER;mem[PARTNER+4100]=ME;mem[ME+4100]=PARTNER
assert(not find("Start Inner Circle"))
mem[0x8309AC54]=ME;mem[ME+4100]=ME
assert(find("Start Inner Circle"),"a circular list of one is solo")
print("menu, probe, trust, stale callbacks, save-as, partner guard pass")
