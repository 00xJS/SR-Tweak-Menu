-- What the six say out loud: hello, goodbye, what they notice about the player, talk among
-- themselves, mutters, and the questions they ask. The lines are in inner_words_<name> and
-- inner_banter. Every line goes through inner_facts, so nobody names somebody the story has gone
-- quiet about. Session data: asked, askedAt, askedLevel, recalled, heard (words by key).
local P=require("inner_progress")
local F=require("inner_facts")
local walkin=require("inner_walkin")
local Orders=require("inner_orders")
local W={rest=600,later=1500,anew=5400,stale=14400,trust={4,2,0}}
W.__index=W
-- Missions the lines can wait for. inner_world reads all of them into w.past.
W.missions={"tss01","tss02","tss03","vk01","vk02","vk03a","vk04a","vk05","vk06a","vk06b","vk07","vk08","vk09",
 "lc01","lc02","lc03","lc04","lc05","lc06","lc07","lc08","lc09","lc10","wr01","wr02","wr03","wr04","wr05","wr06","wr08"}
-- The player lets them ask.
-- On the phone nobody sees the other one's face.
W.prompt={"Go ahead.","What's on your mind?","Something on your mind?","Talk to me."}
local files={}
for _,n in ipairs(P.names) do files[n]=require("inner_words_"..n:lower()) end
local banter={}
for _,r in ipairs(require("inner_banter")) do banter[#banter+1]=r end
-- The last stretch with Lin (inner_late.lua).
local Late=require("inner_late")
for _,k in ipairs({"secret","banter"}) do for _,r in ipairs(require("inner_late_words")[k]) do banter[#banter+1]=r end end
function W.new(random) return setmetatable({random=random or math.random},W) end
-- The session and the world the lines are for. Called on every update.
function W:now(s,w) self.s,self.w=s,w end
function W:level(name) return self.s and self.s:level(name) or 1 end
local function clock(s) return s.data.clock or 0 end
local function bag(s,key) s.data[key]=s.data[key] or {};return s.data[key] end
-- The next line of a list that fits the story. All of them come round before one repeats.
function W:turn(key,speaker,list)
 local s=self.s
 local ok=s and F.only(self.w,speaker,list) or {}
 if #ok==0 then return end
 local r=bag(s,"rotations")
 local n=r[key] or require("inner_replay").roll(s,key)
 r[key]=n+1
 return require("inner_address").fix(ok[1+n%#ok],speaker~="Playa" and self.w and self.w.female)
end
local function tier(level) return level>=3 and 2 or 1 end
local function gates(w,row)
 local past=w.past or {}
 for _,id in ipairs(row.after or {}) do if not past[id] then return false end end
 for _,id in ipairs(row.before or {}) do if past[id] or w[id] and w[id]~="unstarted" then return false end end
 return true
end
local function find(name,key) for _,r in ipairs(files[name].asks) do if r.key==key then return r end end end

-- An answer from a while ago comes back up, once.
function W:recall(name)
 local s=self.s
 local asked,at,done=s.data.asked or {},s.data.askedAt or {},bag(s,"recalled")
 for _,r in ipairs(files[name].asks) do
  local key=name.."."..r.key
  local pick=asked[key]
  if pick and pick<4 and not done[key] and clock(s)-(at[key] or 0)>=W.later and F.fits(self.w,name,r.later[pick]) then
   done[key]=true
   return r.later[pick]
  end
 end
end
-- env: hurt, armed, hour. The second value asks for a plain nod.
function W:greet(name,env)
 if not self.s then return end
 local intro=self.w and require("inner_introductions").greet(self.s,self.w,name)
 if intro then return intro,true end
 local check=self.s.data.houseCheck
 if check and clock(self.s)>check.untilAt then self.s.data.houseCheck=nil
 elseif check and name==check.who and require("inner_progress").present(self.s,self.w,name) then
  self.s.data.houseCheck=nil
  local pool=name=="Gat" and {"They give you your shoes back? Last time I got out I had one damn shoe.","We go look at houses and you come home in cuffs. You all right?"}
    or {"Baby, I was worried. Did they give you any trouble down there?","Next time we look at houses, we're taking my car. How you holding up?"}
  return self:turn("houses.check."..name,name,pool),true
 end
 local cross=require("inner_trust").hello(self.s,self.w,name)
 if cross then return cross,true end
 -- They sent for the player: that comes before anything else (inner_host.lua).
 if require("inner_host").greet(self.s,self.w,name) then
  local text=self:turn("sent."..name,name,require("inner_brief_words").here[name] or {})
  if text then return text,true end
 end
 local file,level=files[name],self:level(name)
 local t=tier(level)
 if env.hurt then return self:turn("hurt."..name,name,file.notice.hurt[t]),true end
 local r=bag(self.s,"rotations")
 local n=(r["hello."..name] or 0)+1
 r["hello."..name]=n
 if name=="Aisha" and self.s.data.pressBreak and self.w then
  local answer=require("inner_social").back(self.s,self.w)
  if answer then return answer,true end
 end
 local localLine=require("inner_weather").greet(self.s,self.w,name)
 if localLine then return localLine,true end
 local edge=Late.line(self.s,self.w,name,"hi")
 if edge then return n%2==0 and self:recall(name) or edge,true end
 if n%5==0 and self.w and type(self.w.female)=="boolean" then
  local talk={
   Julius={"There he is. Come on in, playa.","There she is. Come on in, playa."},
   Gat={"There he is. I was just telling 'em you're crazier than me.","There she is. I was just telling 'em you're crazier than me."},
   Lin={"Look who finally made it. Thought he got lost.","Look who finally made it. Thought she got lost."},
   Aisha={"There he is. How you doing, baby?","There she is. How you doing, baby?"},
   Dex={"Here he comes. Give us a minute.","Here she comes. Give us a minute."},
   Troy={"Hey, man. How you holding up?","Hey, girl. How you holding up?"}}
  if talk[name] then return talk[name][self.w.female and 2 or 1],true end
 end
 if n%2==0 then
  local social=n>3 and require("inner_social").greet(self,name)
  if social then return social end
  local later=self:recall(name)
  if later then return later end
  local h=env.hour or 12
  local kind=env.armed and "armed" or h<5 and "late" or h<9 and h>=5 and "early"
  if kind then return self:turn(kind.."."..name,name,file.notice[kind][t]) end
 end
 return self:turn("hi."..name..level,name,file.hi[level])
end
function W:interrupt(name,kind)
 if not self.s then return end
 -- The player walked off in the middle: a small thing, and it adds up.
 if kind=="walk" or kind=="leave" then require("inner_trust").lose(self.s,name,"mild") end
 local group=require("inner_road_"..name:lower()).talk[kind]
 if group then return self:turn("interrupt."..name.."."..kind,name,group[tier(self:level(name))]),true end
end
function W:resume(name) return self:interrupt(name,"resume") end
function W:again(name) if self.s then local edge=Late.line(self.s,self.w,name,"again");if edge then return edge,true end;local l=self:level(name);return self:turn("again."..name..l,name,files[name].again[l]),true end end
function W:cutin(name) if self.s then local t=tier(self:level(name));return self:turn("cutin."..name..t,name,files[name].cutin[t]),true end end
-- The player walked into a talk (inner_walkin.lua): mid, follow or after.
function W:walkin(name,kind)
 if not self.s then return end
 if kind=="secret" then return Late.follow(self.s) end
 local t=tier(self:level(name))
 local pool={}
 for _,text in ipairs(walkin[name][kind][t]) do pool[#pool+1]=text end
 if kind=="mid" then for _,text in ipairs(files[name].cutin[t]) do pool[#pool+1]=text end end
 return self:turn("walkin."..kind.."."..name..t,name,pool)
end
-- Into the one talk nobody was meant to hear: what Troy says to that.
function W:caught() if self.s then return (Late.caught(self.s,self.w)) end end
-- On the way out of the church (inner_orders.lua), what they say to a ride then, and what they tell a Saint.
function W:leaving(name,kind)
 if not self.s then return end
 local t=tier(self:level(name))
 return self:turn("leaving."..kind.."."..name..t,name,Orders.leaving[name][kind][t])
end
function W:refuse(name)
 if not self.s then return end
 local t=tier(self:level(name))
 return self:turn("leaving.no."..name..t,name,Orders.no[name][t])
end
function W:orders(name)
 local list=Orders.orders[name]
 if not self.s or not list then return end
 local r=bag(self.s,"rotations")
 local n=(r["orders."..name] or require("inner_replay").roll(self.s,"orders."..name))+1
 r["orders."..name]=n
 local o=list[1+n%#list]
 return {{1,o[1]},{2,o[2]},{1,o[3]}}
end
function W:bye(name) if self.s then local edge=Late.line(self.s,self.w,name,"bye");if edge then return edge end;local l=self:level(name);return self:turn("bye."..name..l,name,files[name].bye[l]) end end
-- One mutter a visit's time apart: silence is fine once they have all been heard lately.
function W:alone(name)
 if not self.s then return end
 if name=="Gat" and Late.angry(self.w) then return end
 local heard=bag(self.s,"heard")
 -- Lin talks to herself about other things by then.
 local edge=name=="Lin" and Late.edge(self.w)
 local list=edge and require("inner_late_words").edge.alone or files[name].alone
 for _=1,#list do
  local text=self:turn((edge and "edge.alone." or "alone.")..name,name,list)
  if not text then return end
  local id="alone."..name.."."..text:sub(1,24)
  if not heard[id] or clock(self.s)-heard[id]>=W.stale then heard[id]=clock(self.s);return text end
 end
end
-- An exchange for these two. New ones first; an old one only after hours of play.
function W:banter(a,b)
 local s,w=self.s,self.w
 if not s then return end
 if Late.angry(w) and (a=="Gat" or b=="Gat") then
  if (a=="Aisha" or b=="Aisha") and not bag(s,"heard")["talk."..("She still hasn't called?"):sub(1,24)] then
   return {mood="warm",flip=a~="Aisha",lines={{1,"She still hasn't called?"},{2,"No. I drove the whole shoreline twice."},{1,"I keep thinking she's gonna walk in here and tell us we're idiots."},{2,"Yeah. Me too."}}}
  end
  return
 end
 local heard=bag(s,"heard")
 if w.wr08=="complete" and (a=="Aisha" and b=="Gat" or b=="Aisha" and a=="Gat") and w.atStone and w.atStone.Gat and w.atStone.Aisha then
  return {flip=a~="Gat",mood="warm",lines={{1,"I never know what to say when I get here."},{2,"Tell her what you told me in the car."},{1,"She'd call me a dumbass."},{2,"Yeah. Then she'd listen."}}}
 end
 local d=s.data.duo
 if d and not next(d.done) and not s.task and (a=="Gat" and b=="Aisha" or b=="Gat" and a=="Aisha") then
  local first="Eesh, I'm just saying you oughta know how to shoot."
  if not heard["talk."..first:sub(1,24)] then
   return {flip=a~="Gat",mood="warm",lines={{1,first},
    {2,"Last time you tried to teach me something, I had to post bail."},
    {1,"That was a misunderstanding."},{2,"You drove through the window, Johnny."},
    {1,"Fine. You pick somebody you trust. I'll ride along."},
    {2,s:level("Aisha")>=3 and "I got somebody in mind. You better behave." or "I'll think about it. That's all you're getting."}}}
  end
 end
 local new,old,age,now={},nil,nil,{}
 for i,row in ipairs(banter) do
  if (row[1]==a and row[2]==b or row[1]==b and row[2]==a) and gates(w,row) and (not row.low or s:level("Lin")<3) and (not row.high or s:level("Lin")>=3) then
   local ok=true
   for j=3,#row do ok=ok and F.fits(w,row[row[j][1]],row[j][2]) end
   local at=heard["talk."..row[3][2]:sub(1,24)]
   if ok and not at then
    new[#new+1]=row
    if row.secret or row.edge then now[#now+1]=row end
   elseif ok and clock(s)-at>=W.stale and (not age or at<age) then old,age=row,at end
  end
 end
 -- What only fits these days comes first, most of the time.
 if #now>0 and self.random()<.7 then new=now end
 local row=#new>0 and new[1+math.floor(self.random()*#new*.9999)] or old
 if not row then return end
 local lines={}
 for j=3,#row do lines[#lines+1]=row[j] end
 return {mood=row.mood,lines=lines,flip=row[1]~=a or nil,secret=row.secret}
end
-- And for three. Whoever is third came over for it. Lines: 1, 2 and 3 are a, b and c as given here.
function W:trio(a,b,c)
 local s,w=self.s,self.w
 if not s or Late.angry(w) then return end
 -- Nobody jokes around at Lin's stone.
 local grave=w.atStone or {}
 if grave[a] or grave[b] or grave[c] then return end
 local heard,place=bag(s,"heard"),{[a]=1,[b]=2,[c]=3}
 local new,old,age={},nil,nil
 for _,row in ipairs(require("inner_trio")) do
  if place[row[1]] and place[row[2]] and place[row[3]] and gates(w,row) then
   local ok=true
   for j=4,#row do ok=ok and F.fits(w,row[row[j][1]],row[j][2]) end
   local at=heard["talk."..row[4][2]:sub(1,24)]
   if ok and not at then new[#new+1]=row
   elseif ok and clock(s)-at>=W.stale and (not age or at<age) then old,age=row,at end
  end
 end
 local row=#new>0 and new[1+math.floor(self.random()*#new*.9999)] or old
 if not row then return end
 local lines={}
 for j=4,#row do lines[#lines+1]={place[row[row[j][1]]],row[j][2]} end
 return {mood=row.mood,lines=lines}
end
function W:said(row) if self.s then bag(self.s,"heard")["talk."..row.lines[1][2]:sub(1,24)]=clock(self.s) end end

-- ------------------------------------------------------------ questions
-- Which of their questions they would ask now. visit: in person.
function W:question(s,w,name,visit)
 if s.phase~="idle" or s.result or not P.allowed(s,w,name) or visit and not P.present(s,w,name) then return end
 return self:pick(s,w,name,visit and "church" or "phone")
end
-- where: church, phone or car.
function W:pick(s,w,name,where)
 local d,level=s.data,s:level(name)
 if d.askNext and (d.askNext[name] or 0)>clock(s) then return end
 local asked,at,then_=d.asked or {},d.askedAt or {},d.askedLevel or {}
 local redo
 local pool=files[name].asks
 local start=name=="Dex" and require("inner_replay").roll(s,"questions.Dex")%#pool or 0
 for i=1,#pool do
  local r=pool[(i-1+start)%#pool+1]
  local key=name.."."..r.key
  if (not r.where or r.where==where) and gates(w,r) and self:whole(w,name,r,level) then
   if not asked[key] then return r end
   -- People change their minds. Asked again once they know each other better.
   if not redo and level>(then_[key] or level) and clock(s)-(at[key] or 0)>=W.anew then redo=r end
  end
 end
 return redo
end
-- Something to ask, something to answer and something to say back, whichever is picked.
function W:whole(w,name,r,level)
 if #F.only(w,name,r.ask[level])==0 then return false end
 for i=1,3 do
  if not F.fits(w,"Playa",r.say[i][level]) or #F.only(w,name,r.reply[i][tier(level)])==0 then return false end
 end
 return true
end
-- An answer by phone is on the screen as it comes, so it is not left as unread.
local function write(s,who,id,text,name,channel)
 s.data.seen[id]=(s.data.seen[id] or 0)+1
 table.insert(s.data.history,{who=who,id=id,text=text,channel=channel,read=channel=="sms" and who~="Playa" or nil,contact=who=="Playa" and name or nil})
 return text
end
function W:open(s,w,name,visit)
 if visit and not visit() then return end
 local r=self:question(s,w,name,visit)
 if not r then return end
 self:now(s,w)
 local token=s:begin("conversation")
 local key=name.."."..r.key
 local level=s:level(name)
 s.thread={name=name,key="ask."..key,index="ask",ask=r.key,level=level,visit=visit,channel=visit and "in person" or "sms"}
 if not visit then write(s,"Playa","ask.go",W.prompt[level],name,"sms") end
 return token,write(s,name,"ask."..key,self:turn("ask."..key..level,name,r.ask[level]),name,s.thread.channel)
end
-- The three answers to what was just asked.
function W:answers(s)
 local t=s.thread
 local r=t and t.ask and find(t.name,t.ask)
 if not r then return end
 return {r.say[1][t.level],r.say[2][t.level],r.say[3][t.level]}
end
-- pick 1 to 3, or 4 to say nothing.
function W:reply(s,w,token,pick)
 local t=s.thread
 if not t or not t.ask or token~=s.token or s.phase~="conversation" or w.paused then return end
 if not P.allowed(s,w,t.name) or t.visit and (not t.visit() or not P.present(s,w,t.name)) then s:stop("story hold");return end
 if pick~=1 and pick~=2 and pick~=3 and pick~=4 then return end
 local text=self:settle(s,w,t.name,t.ask,t.level,pick,t.channel)
 s:stop(text and "answered" or "story hold")
 return text
end
-- The answer is given: what they say to it, what it is worth, and that they remember it.
-- late: nobody answered in time. That is taken as silence, but it earns nothing.
function W:settle(s,w,name,ask,level,pick,channel,late)
 self:now(s,w)
 local d,r=s.data,find(name,ask)
 local key=name.."."..r.key
 local list=pick==4 and files[name].quiet[level] or r.reply[pick][tier(level)]
 -- The one answer that hurts. Face to face they send the player off, and either way they do not want to talk for a while.
 local sore=pick==r.sore
 if sore and channel=="in person" then list=require("inner_road_"..name:lower()).talk.angry[tier(level)] end
 if #F.only(w,name,list)==0 then return end
 if pick<4 then write(s,"Playa","ask."..key.."."..pick,r.say[pick][level],name,channel) end
 local text=write(s,name,"ask."..key..".reply",self:turn("answer."..(pick==4 and name..level or key..pick..tier(level)),name,list),name,channel)
 local first=not (d.asked and d.asked[key])
 bag(s,"asked")[key]=pick
 bag(s,"askedAt")[key]=clock(s)
 bag(s,"askedLevel")[key]=level
 bag(s,"recalled")[key]=nil
 bag(s,"askNext")[name]=clock(s)+W.rest
 if channel=="in person" then require("inner_talks").met(s,name) end
 -- Trust once for each question, by what they think of the answer.
 if sore then require("inner_trust").lose(s,name,"bad",{quiet=true})
 elseif first and not late then P.award(s,name,"ask."..key,W.trust[pick==4 and 3 or pick==r.best and 1 or 2]) end
 return text
end
return W
