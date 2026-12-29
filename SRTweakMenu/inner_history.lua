-- Read-only exchanges. Order is local to each thread, never an inferred gang timeline.
local H={}
local scenes={
 {"Julius","tss01",
  {"You make it home, playa?","Yeah.","Good. Save this number. Everybody else can wait."},
  {"You still standing?","More or less.","Then you did better than a few I could name."},
  {"Church door sticks. Give it a shoulder.","Which one?","Whichever one still works, playa."}},
 {"Julius","tss02",
  {"People walked down to the docks this morning.","So?","They walked. Used to be they'd run."},
  {"You see anybody sweeping up down there?","One guy.","That's a man who figures he's opening tomorrow."}},
 {"Julius","lc07",
  {"Somebody put a round through a pew.","Just one?","One pew. I quit counting holes."},
  {"Church still standing. How about you?","Still here.","That's the part I called about."}},
 {"Julius","vk07",
  {"You gave me a minute with Ben. Appreciate that.","Old friends?","We knew each other before all these colors."},
  {"Ben always did know how to make an entrance.","An exit, too.","Yeah. You helped him with that."}},
 {"Troy","tss02",
  {"You smell diesel too?","Yeah.","Good. Thought it was my car."},
  {"I got half the docks in my shoes.","Sand?","I hope so."}},
 {"Troy","wr02",
  {"Next time I drive.","We won.","Yeah. My stomach's still back at the turn."},
  {"You always take corners like that?","Sometimes.","Let me know when it's a sometimes day."}},
 {"Gat","vk01",
  {"Everybody made it back to the church.","All of 'em?","Yeah. Counted twice. Don't tell anybody."},
  {"You got a talent for following people.","Thanks.","I meant it's creepy. Worked, though."}},
 {"Aisha","vk02",
  {"If anybody asks, you never got this message.","What message?","See? I like you."},
  {"It's quiet. I can hear the fridge from my room.","Too quiet?","Ask me after I get eight hours."}},
 {"Dex","lc02",
  {"Truck's here. Where'd you put the keys?","Visor.","See, that's the kind of detail I like before I climb in."},
  {"You check the mirrors on that truck?","Both.","I meant for a tail. But good to know they work."}},
 {"Lin","wr01",
  {"You got a truck home. Don't start calling yourself a driver.","Me? A driver?","Three words. Hell, I should've recorded that."},
  {"You always park that far from the curb?","Truck's wide.","So's the street. Try again."},
  {"Got the truck. You can quit looking pleased with yourself.","You watching?","You wish."}},
 {"Lin","wr03",
  {"You can quit asking about the mechanic.","Didn't ask.","I know that look."},
  {"If you see me with him, keep walking.","Who?","Good. Exactly like that."}},
 {"Lin","wr04",
  {"No calls tonight.","Trouble?","Trying to avoid it. Put the phone down."},
  {"Everything went fine. Leave it alone.","Fine.","Damn. You really can take directions."}}
}
function H.seed(s,w,seed)
 local d=s.data
 if d.archiveVersion or not s:unlocked() or w.tss01~="complete" or #d.history>0 then return end
 d.archiveVersion=1
 d.storySeed=d.storySeed or seed
 local roll=require("inner_replay").roll
 for _,scene in ipairs(scenes) do
  local name,id=scene[1],scene[2]
  if w[id]=="complete" then
   local key="archive."..name.."."..id
   local lines=scene[3+roll(s,key)%(#scene-2)]
   for i,text in ipairs(lines) do
    table.insert(d.history,{id=key.."."..i,who=i==2 and "Playa" or name,contact=name,
     text=text,channel="sms",read=true,archived=true,mission=id})
   end
  end
 end
end
-- Once for each save: older versions left every answer the player had already seen as unread, dozens of them.
-- Only the last few that came by themselves still count as new.
H.fresh=3
function H.tidy(d)
 if d.tidied then return end
 d.tidied=1
 local left=H.fresh
 for i=#d.history,1,-1 do
  local m,before=d.history[i],d.history[i-1]
  if m.who~="Playa" and not m.read then
   if left>0 and not m.channel and not (before and before.who=="Playa") then left=left-1 else m.read=true end
  end
 end
end
function H.page(data,live)
 local rows={}
 for _,name in ipairs(require("inner_progress").names) do
  local messages={}
  for _,line in ipairs(data.history) do
   if (line.archived and line.contact==name) or (live and not line.archived and (line.who==name or line.who=="Playa" and (line.contact or "Lin")==name)) then
    -- (2.6.181: the words, not a number. Who said them first, and all of it below.)
    local who=line.who=="Playa" and "You" or line.who
    local text=who..": "..line.text
    if #text>44 then text=text:sub(1,42):gsub("%s+%S*$","").."..." end
    table.insert(messages,1,{kind="action",needs="none",label=text,help=line.text,run=function() return line.text end})
   end
  end
  if #messages>0 then
   rows[#rows+1]={kind="page",needs="none",label=name,open=function() return {title=name,rows=messages} end}
  end
 end
 if #rows==0 then rows[1]={kind="header",label="Nothing yet"} end
 return {title="Messages",rows=rows}
end
-- The Message Log, like the one in the game's pause menu: texts and calls, the newest on top. What was said face to face
-- or in the car is no message.
H.most=60
function H.log(data)
 local rows={}
 for i=#data.history,1,-1 do
  local m=data.history[i]
  if m.who~="Playa" and not m.archived and (m.channel==nil or m.channel=="sms" or m.channel=="call") then
   local text=m.who..": "..m.text
   if #text>48 then text=text:sub(1,46):gsub("%s+%S*$","").."..." end
   rows[#rows+1]={kind="action",needs="none",fixed=true,label=text,help=m.text}
   if #rows>=H.most then break end
  end
 end
 if #rows==0 then rows[1]={kind="header",label="Nothing yet"} end
 return {title="Message Log",rows=rows}
end
return H
