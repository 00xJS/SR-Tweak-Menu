-- The talk box over a page (inner_dialog.lua): a choice that is gone by now does not end the talk without a word.
package.path="SRTweakMenu/?.lua;"..package.path
local D=require("inner_dialog")
local pick
D.box.step=function() local p=pick;pick=nil;if p then return "pick",p end end
D.box.ops=function(_,_,rows) return {n=#rows} end
local ui={sound=function() end}
local function frame() return D.frame(nil,ui,.1,nil,nil,nil) end
local page={}
local answer
local function fill() page.rows={{label="Work.",help="Work.",run=function() local a=answer();return a end},{label="Later.",help="Later.",run=function() return "Fine." end}} end
answer=function() fill();return "Expired choice" end
fill();D.open(page,"Dex");D.box.age=1
assert(frame().n==2)
D.box.age=1;pick=1;assert(frame() and D.page==page and not D.said,"still talking")
-- Again and again nothing: then it does end.
D.box.age=1;pick=1;assert(not frame() and not D.page)
-- Something worked in between: the next one that is gone keeps the box, too.
fill();D.open(page,"Dex");D.box.age=1;pick=1;assert(frame())
D.box.age=1;pick=2;assert(frame() and D.said=="Fine.");D.box.age=1;pick=1;assert(frame() and D.page)
-- The visit itself is over: the page never made new rows.
answer=function() return "Expired choice" end
fill();D.open(page,"Dex");D.box.age=1;pick=1;assert(not frame() and not D.page)
-- Said yes and off they go.
answer=function() page.close_after=1;fill();return "Let's go." end
fill();D.open(page,"Dex");D.box.age=1;pick=1;assert(not frame() and not D.page and D.said=="Let's go." and D.left>0)
print("dialog: ok")
