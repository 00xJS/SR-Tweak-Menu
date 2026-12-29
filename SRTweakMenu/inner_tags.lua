-- Tagging for somebody: where the walls are that nobody has done yet, the red squares on the map that
-- show them, and the errand itself. Julius asks for it first as his favor (inner_favors) and more
-- often than the others afterwards. The others only care about the gang they are up against.
local P=require("inner_progress")
local R=require("inner_replay")
-- list: the game's ring of tagging places. chance: out of 100, rolled anew every half hour of play.
local T={need=3,points=5,rest=5400,list=0x827E2644,chance={Julius=30,other=10},gang={Gat="vk",Aisha="vk",Dex="lc",Troy="wr",Lin="wr"}}
T.__index=T
-- FIND gives back the icon's own small number, or 0. That number is what REMOVE takes. It is no address.
local HASH,FIND,ADD,REMOVE=0x82637B58,0x822EC5D8,0x822EC550,0x822EC350
local SPOT,SQUARE,NONE=3,52,0xFFFFFFFF
-- tagging_globals.xtbl in memory: up to six levels of {inputs, highest notoriety, points of it a second}. While the
-- player paints, the game raises the gang's notoriety by that rate (821E5F20).
local LEVELS,RATES=0x82B2D58C,0x82B2D590
T.quiet=12      -- metres from one of our walls in which painting raises nothing
local DISABLED,TAGGED=0x80,0x40
T.words={
 Julius={offer={{"There's more bare walls out there than I like. Put our name on three of 'em.","Somebody been paintin' over us. Go fix three walls."},
   {"Got three more walls that need our name. You got a pen?","I drove around this mornin'. Counted three walls with nothin' to say."},
   {"Three more walls, and then I'll leave you alone. For a day.","I'd come hold the ladder, but my knees put in a complaint. Three walls."}},
  back={"Them walls are still sittin' there bare. You ready now?","Nobody else touched 'em. Same walls. You want 'em?"},
  yes="Good. You know the streets.",no="Aight. The walls'll wait.",
  done={"Three more. This block's startin' to look like it belongs to somebody.","Saw all three. You got a steadier hand than me."}},
 Gat={offer={{"Kings got walls. I don't like that they got walls. Go fuck up three.","Put our name on three Kings walls. Big. Make it rude."},
   {"Three walls in Kings territory. Hit 'em while they're standing there, if you want.","I want three Kings walls purple. Shoot whoever complains."},
   {"I'd shoot the walls, but Julius says that's not how it works. Tag three for me.","Three Kings walls. Sign one from me. They'll know."}},
  back={"Those walls are still ugly. You in or not?","I saved you those walls. That's love."},
  yes="Hell yeah. Make it big.",no="Fine. I'll think of something worse.",
  done={"Three walls. I bet somebody over there's crying with a bucket.","I went and looked at one. I laughed so hard some guy crossed the street."}},
 Dex={offer={{"Three walls in Carnales territory. I want them looking at us, not at the trucks.","Tag three Carnales walls. It keeps their people busy scrubbing."},
   {"Every wall they repaint is a guy who's not on a corner. Get me three.","I need Los Carnales distracted. Three walls ought to do it."},
   {"It's cheap and it drives them crazy. My favorite kind of plan. Three walls.","Three Carnales walls. I even picked ones with a good way out."}},
  back={"Same walls as before. Nobody's cleaned up, and nobody's looking.","It's still open. Same walls, same way out."},
  yes="Smart. Check your map first.",no="Okay. I've got other ways to annoy them.",
  done={"Three walls, and they pulled two guys off a corner to scrub. Told you.","They spent all day repainting. I spent all day working."}},
 Troy={offer={{"There's three Rollerz walls with nothing on them. In and out, okay?","Tag three walls in Rollerz territory. Don't hang around to admire it."},
   {"The Rollerz own too many walls. Take three. And look behind you while you do it.","Three walls on the Rollerz side. If you hear an engine, you leave."},
   {"I'll be honest, I just want to drive past one and smile. Three Rollerz walls.","Three walls. You've got a better hand than me. Mine looked like a grocery list."}},
  back={"Those walls are still there, if you want them. No rush.","Nobody got to them yet. I kind of hoped somebody would."},
  yes="Alright. Be careful.",no="That's fine. Nobody ever got shot for not tagging a wall.",
  done={"Three up and nobody chased you. That's my kind of favor.","I drove past one. Okay, I smiled. Don't make it a thing."}},
 Aisha={offer={{"The Kings have a wall with my face crossed out. Go tag three of theirs.","Do me something petty. Three Kings walls. Big letters."},
   {"I want three Kings walls ruined. I'd do it, but I'm supposed to be dead.","Three walls in Kings territory. Make it pretty. That'll hurt more."},
   {"If I can't go outside, my opinion can. Three Kings walls, baby.","Three walls. Write it like you're signing my album."}},
  back={"My walls are still waiting, baby.","I didn't ask anybody else. Same walls, if you're up for it."},
  yes="Perfect. Take a picture for me.",no="Fine. I'll be petty by myself.",
  done={"Three walls. That's the nicest mean thing anybody's done for me.","Johnny told me what they look like. I made him describe it twice."}},
 Lin={offer={{"Rollerz put their name on everything but their homework. Take three walls.","Three walls on the Rollerz side. Fast. You're double parked."},
   {"Tag three Rollerz walls. I want them reading us at every red light.","Three walls. Leave the engine running. That's not advice, that's a rule."},
   {"I used to have to look at those walls every night and say nothing. Go hit three.","Three Rollerz walls. Do one near a corner. They'll crash looking at it."}},
  back={"Still bare. I drove by. You doing it or not?","Same walls. Try finishing this time."},
  yes="You know where. Don't get paint in the car.",no="Whatever. They can't spell anyway.",
  done={"Saw one at sixty. Could still read it. Good size.","Three walls. One guy stopped to look and got rear-ended. Best day I've had."}}}
-- What the player says, by trust (2 to 4): asks, yes, no.
T.say={{"Need anything done?","You got anything for me to do?","I got an hour and a can of paint. What do you need?"},
 {"I'll do it.","Yeah, I'll do it.","I got you. I already smell like paint."},
 {"Not right now.","Can't do it right now.","Not today. The last wall had a dog behind it."}}
function T.new(field) return setmetatable({field=field,G=field.G,guard=field.guard,log=field.log or function() end,names={},icons={},wait=0},T) end

-- ----------------------------------------------------------------- the errand
local function clock(s) return s.data.clock or 0 end
local function count(w) local n=type(w.counts)=="table" and w.counts.tags;return type(n)=="number" and n>=0 and n%1==0 and n or nil end
-- Who has the player out tagging, and how many walls are still to do.
function T.open(s,w)
 local n=count(w)
 if not n then return end
 local job=s.data.tagJob
 if job then return job.who,math.max(0,T.need-(n-job.base)) end
 local f=(s.data.favors or {}).Julius
 if f and not f.done and f.base then return "Julius",math.max(0,T.need-(n-f.base)) end
end
-- Whose walls. Gat has one gang in mind between Sharp and the nephew (inner_late.lua).
local function gang(w,name) return name=="Gat" and require("inner_late").angry(w or {}) and "wr" or T.gang[name] end
function T.available(s,w,name)
 if require("inner_late").off(s,name) then return false end
 if s:level(name)<2 or not T.words[name] or T.open(s,w) or not count(w) then return false end
 -- His own favor comes first.
 if name=="Julius" and not (s.data.favors or {}).Julius then return false end
 -- Something of theirs was called off: they take it up again whenever the player wants.
 local off=s.data.tagOff
 if off and off.who==name then return true end
 if ((s.data.tagNext or {})[name] or 0)>clock(s) then return false end
 local left=w.walls
 if not left or (gang(w,name) and left[gang(w,name)] or not gang(w,name) and left.all or 0)<T.need then return false end
 return R.roll(s,"tags/"..name.."/"..clock(s)//1800)<(T.chance[name] or T.chance.other)
end
function T.topic(s,name)
 local v,n=T.words[name],math.max(1,s:level(name)-1)
 local Late=require("inner_late")
 if name=="Gat" and Late.w and Late.angry(Late.w) and not s.data.tagOff then
  local a=Late.words.angry.tags
  return {"tags",T.say[1][n],a[1],a[1],{T.say[2][n],v.yes,v.yes},{T.say[3][n],v.no,v.no},a[2],{v.yes,v.no}}
 end
 local off=s.data.tagOff
 local pair=off and off.who==name and v.back or v.offer[n]
 return {"tags",T.say[1][n],pair[1],pair[1],{T.say[2][n],v.yes,v.yes},{T.say[3][n],v.no,v.no},pair[2],{v.yes,v.no}}
end
local function rest(s,name)
 s.data.tagNext=s.data.tagNext or {}
 s.data.tagNext[name]=clock(s)+T.rest
end
-- Where the counter starts from. What was called off goes on with the walls that are still left of it.
function T.base(s,w,name)
 local off=s.data.tagOff
 local n=count(w)
 if off and off.who==name then
  s.data.tagWalls,s.data.tagOff=off.walls,nil
  n=n-(T.need-#off.walls)
 end
 return n
end
function T.answered(s,w,name,choice)
 rest(s,name)
 if choice==1 then s.data.tagJob={who=name,base=T.base(s,w,name)} end
end
-- Called off on the phone. The walls are remembered: they can still be done, asked for or not.
-- own: it was Julius' own favor (inner_favors).
function T.cancel(s,name,own)
 local walls={}
 for i,h in ipairs(s.data.tagWalls or {}) do walls[i]=h end
 s.data.tagOff=#walls>0 and {who=name,own=own or nil,walls=walls} or nil
 s.data.tagJob,s.data.tagWalls=nil,nil
end
function T.progress(s,w)
 local job=s.data.tagJob
 local n=job and count(w)
 if not n then return end
 n=math.max(0,math.min(T.need,n-job.base))
 return n,T.need,"Tag the marked walls  "..n.."/"..T.need
end
-- Paid and over. Not again right away.
function T.settle(s,name,award)
 s.data.tagJob=nil
 s.data.tagTurn=(s.data.tagTurn or 0)+1
 award(s,name,"tags."..s.data.tagTurn,T.points)
 rest(s,name)
end
T.rested=rest
-- The three are up. Says so once. ripe: it has been done long enough for them to notice by themselves.
function T.check(s,w,award,ripe)
 local job=s.data.tagJob
 local off=s.data.tagOff
 -- Called off, and then it was done anyway.
 if off and off.done and not job and P.allowed(s,w,off.who) and ripe(s,off) then
  local text=require("inner_facts").pick(s,w,off.who,"tags.alone."..off.who,require("inner_favors").words[off.who].alone)
  if not text then return end
  s.data.tagOff=nil
  T.settle(s,off.who,award)
  if off.own then
   s.data.favors=s.data.favors or {}
   s.data.favors[off.who]={done=true}
   award(s,off.who,"favor."..off.who,require("inner_favors").points)
  end
  return off.who,"tags."..off.who..".alone",text
 end
 if not job then return end
 local n=count(w)
 -- Another save, or a counter that went back.
 if n and n<job.base then job.base=n end
 if not n or n-job.base<T.need or not P.allowed(s,w,job.who) or not ripe(s,job) then return end
 local text=require("inner_facts").pick(s,w,job.who,"tags."..job.who,T.words[job.who].done)
 if not text then return end
 T.settle(s,job.who,award)
 return job.who,"tags."..job.who..".done",text
end

-- ----------------------------------------------------------------- the walls
-- The game knows them by a number made from their name.
function T:learn(ctx)
 for _,g in ipairs({{"lc","lc_tagging_spot%02d"},{"vk","vk_tagging_spot%02d"},{"wr","wr_tagging_spot%02d"}}) do
  for i=0,24 do
   self.names[self.G.call(ctx,HASH,{self.G.cstr(ctx,string.format(g[2],i),1),0})&0xFFFFFFFF]=g[1]
  end
 end
 self.ready=true
end
-- Every wall that is still bare: {hash,gang,x,z}. And the ones that have our name on them.
function T:walls()
 local G,out,ours=self.G,{},{}
 local first=wml.read_u32(T.list)
 local at,n=first,0
 while G.pointer_ok(at) and n<200 do
  n=n+1
  local flags,data=wml.read_u8(at),wml.read_u32(at+4)
  if flags&TAGGED~=0 and G.pointer_ok(data) then ours[wml.read_u32(data)]=true end
  if flags&(DISABLED|TAGGED)==0 and G.pointer_ok(data) then
   local hash=wml.read_u32(data)
   local x,z=wml.read_f32(data+4),wml.read_f32(data+12)
   if self.names[hash] and x==x and math.abs(x)<10000 and math.abs(z)<10000 then out[#out+1]={hash=hash,gang=self.names[hash],x=x,z=z} end
  end
  at=wml.read_u32(at+20)
  if at==first then break end
 end
 return out,ours
end
-- Painting somebody's wall because one of ours asked for it raises nothing. Everywhere else the game's rate stays.
function T:paint(quiet)
 if quiet and not self.rates then
  local n=wml.read_u32(LEVELS)
  if n<1 or n>6 then return end
  self.rates={}
  for i=0,n-1 do
   local at=RATES+i*12+8
   local rate=wml.read_u32(at)
   if rate>0 and rate<=100 then self.rates[at]=rate;wml.write_u32(at,0) end
  end
 elseif not quiet and self.rates then
  for at,rate in pairs(self.rates) do if wml.read_u32(at)==0 then wml.write_u32(at,rate) end end
  self.rates=nil
 end
end
function T:square(ctx,hash)
 local G=self.G
 return self.guard:run("walls",function()
  if G.call(ctx,FIND,{SPOT,hash})&0xFFFFFFFF~=0 then return true end
  G.call(ctx,ADD,{SPOT,hash,SQUARE,NONE,0,0},0.0)
  return true
 end)==true
end
function T:unsquare(ctx,hash)
 self.icons[hash]=nil
 self.guard:run("walls",function()
  -- One of ours each. A few more tries, so that none can stay behind.
  for _=1,8 do
   local icon=self.G.call(ctx,FIND,{SPOT,hash})&0xFFFFFFFF
   if icon==0 then break end
   self.G.call(ctx,REMOVE,{icon,4})
  end
  return true
 end)
end
function T:hide(ctx)
 if ctx then for hash in pairs(self.icons) do self:unsquare(ctx,hash) end end
 self.icons={}
end
function T:clear(ctx)
 self:hide(ctx)
 self:paint(false)
 self.chosen=nil
end
-- The world is another one: the squares went with the old one.
function T:drop() self:paint(false);self.icons,self.chosen,self.wait={},nil,0 end
function T:tick(ctx,s,w,at,dt,free)
 self.wait=self.wait-dt
 if self.wait>0 then return end
 self.wait=1
 if not self.guard:allowed("walls") then w.walls=nil;self:paint(false) return end
 if not self.ready then
  if self.guard:run("walls",function() self:learn(ctx);return true end)~=true then return end
 end
 local bare,ours=self:walls()
 local left={all=#bare}
 for _,b in ipairs(bare) do left[b.gang]=(left[b.gang] or 0)+1 end
 w.walls=left
 local off=s.data.tagOff
 if off and not off.done then
  local all=true
  for _,hash in ipairs(off.walls) do all=all and ours[hash]==true end
  off.done=all or nil
 end
 local by={}
 for _,b in ipairs(bare) do by[b.hash]=b end
 local who,need=T.open(s,w)
 self.chosen=self.chosen or s.data.tagWalls
 -- (also while the game is busy: painting may count as that)
 local near=false
 if who and need>0 then
  for _,hash in ipairs(self.chosen or {}) do
   local b=by[hash]
   near=near or b~=nil and (b.x-at[1])^2+(b.z-at[3])^2<T.quiet^2
  end
 end
 self:paint(near)
 if not who or need==0 or not free then
  if next(self.icons) then self:hide(ctx) end
  if not who then self.chosen,s.data.tagWalls=nil,nil end
  return
 end
 -- The ones already picked stay, as long as they are bare. New ones are the closest.
 local keep,has={},{}
 for _,hash in ipairs(self.chosen or {}) do if by[hash] and #keep<need then keep[#keep+1]=hash;has[hash]=true end end
 local gang=gang(w,who)
 table.sort(bare,function(a,b)
  local p=(a.x-at[1])^2+(a.z-at[3])^2
  local q=(b.x-at[1])^2+(b.z-at[3])^2
  if p~=q then return p<q end
  return a.hash<b.hash
 end)
 for pass=1,2 do
  for _,b in ipairs(bare) do
   if #keep<need and not has[b.hash] and (pass==2 or not gang or b.gang==gang) then keep[#keep+1]=b.hash;has[b.hash]=true end
  end
 end
 self.chosen=keep
 s.data.tagWalls={table.unpack(keep)}
 for hash in pairs(self.icons) do if not has[hash] then self:unsquare(ctx,hash) end end
 for _,hash in ipairs(keep) do if self:square(ctx,hash) then self.icons[hash]=true end end
end
return T
