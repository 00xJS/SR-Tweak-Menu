-- A talk face to face, in the box of inner_choice.lua. The rows and every rule about them come from
-- inner_contacts.lua; this only shows them, moves through them and says the answer under the box.
-- The player can walk while it is up. Walking off ends it, the same way as before.
local Choice=require("inner_choice")
local D={box=Choice.new()}
-- What the pages answer when nothing was said. These are not somebody's words.
local plain={["Expired choice"]=true,["Unavailable"]=true,["Done"]=true,["Visit ended"]=true,["On the way"]=true}
function D.open(page,name)
 D.page,D.name,D.said,D.left,D.stale=page,name,nil,nil,nil
 D.box:reset()
end
function D.pad(buttons,blocked)
 if blocked then D.box:pad(buttons,true);return D.box.release end
 return D.box:pad(buttons,false)
end
-- keep: the last line stays long enough to be read. picked: closed by the player, true with an answer, false without.
function D.close(keep,picked)
 local page=D.page
 D.page=nil
 if picked~=nil then D.box:leave(picked) else D.box:hide() end
 if keep and D.said then D.left=math.min(8,2+#D.said/15) else D.said,D.left=nil,nil end
 if page and page.back then page.back() end
end
-- Who says what under the box now.
function D.saying(dt)
 if D.left then
  D.left=D.left-(dt or 0)
  if D.left<=0 then D.said,D.left=nil,nil end
 end
 local row=D.page and D.page.rows[D.box.cursor]
 -- Some rows answer a question of their own.
 local ask=row and row.help~=row.label and row.help
 local text=ask or D.said
 -- What people say ends like a sentence. A note from the page does not, and nobody says it.
 if text then return text:find("[%.%?!\"']$") and D.name or nil,text end
end
-- One update. Returns what to draw, or nothing when the talk is over.
function D.frame(ctx,ui,dt,key,look,measure)
 local page=D.page
 if not page then return end
 if page.practice and page.practice.left then
  page.practice.left=page.practice.left-math.max(dt or 0,0)
  if page.practice.left<=0 then D.close(nil,false);return end
 end
 -- The press that opened it does not answer as well.
 local what,i
 if D.box.age>0 then what,i=D.box:step(#page.rows,key,look and look.talk) end
 if what=="move" then ui.sound(ctx,"scroll")
 elseif what=="back" then
  ui.sound(ctx,"back")
  D.close(nil,false)
  return
 elseif what=="pick" then
  local before=page.rows
  local text=before[i].run()
  if page.answerBy then D.name=page.answerBy;page.answerBy=nil end
  ui.sound(ctx,"select")
  if type(text)=="string" and text~="" and not plain[text] then D.said,D.left=text,nil else D.said=nil end
  D.box:reset()
  D.box.age=Choice.fade
  D.box.cursor=page.focus or 1
  -- The next page is up at once; the glint on its bar says that the press was heard.
  D.box.landed=0
  page.focus=nil
  -- What was picked is off the table by now, but they still stand there: what there is instead comes up. Closing
  -- the box here looked like nobody answered.
  local gone=text=="Expired choice"
  if gone and page.rows~=before and #page.rows>0 and not D.stale then D.stale,gone=true,false
  elseif not gone then D.stale=nil end
  if page.close_after or gone then
   page.close_after=nil
   D.close(true,true)
   return
  end
 end
 return D.box:ops(D.name,page.rows,nil,dt,look,measure)
end
return D
