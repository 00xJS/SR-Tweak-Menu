-- What the car's radio plays, read from the game's own tables (sub_82564888 keeps them up to date, whether somebody
-- listens or not). Nothing is written and no engine code is called. Not proven in play yet: the log says what was found.
local Songs=require("inner_songs")
-- A vehicle: u16 number of the station. The stations: 60 bytes each: +0 name, +16 and +36 the sounds playing now
-- (an intro and the song after it are two sounds), -1 for none. The sounds: a pointer each to a record that starts with
-- the hash of its name.
local STATION,TABLE,COUNT,OFF,SIZE,FIRST,SECOND=53836,0x832898C0,0x83710224,0x83710208,60,16,36
local SOUNDS,NUMBER=0x8291FB78,0x8370CFD8
local M={every=.5}
M.__index=M
local names={{"SIZZURP","sizzurp"},{"KRONIC","kronic"},{"KRHYME","krhyme"},{"ROCK FM","rock"},{"KRUNCH","krunch"},{"GENERATION X","genx"},
 {"FACTION","faction"},{"K12","k12"},{"FOUR-20","four20"},{"KLASSIC","klassic"},{"EZZZY","ezzzy"},{"KBOOM","kboom"},{"POLICE","police"}}
local function text(G,a)
 if not G.pointer_ok(a) then return "" end
 local t={}
 -- 16-bit letters: 0x82520D20 widens them as the table is loaded.
 for i=0,47 do
  local c=wml.read_u8(a+i*2+1)
  if c==0 then break end
  t[#t+1]=string.char(c)
 end
 return table.concat(t)
end
local function sound(G,id)
 if id>=wml.read_u32(NUMBER) or id>0xFFFF then return end
 local record=wml.read_u32(SOUNDS+id*4)
 return G.pointer_ok(record) and Songs.cue[wml.read_u32(record)] or nil
end
-- tape: the Audio Player's status, if there is one. While it plays, it is what they hear.
function M.read(G,car,tape)
 if tape and tape.state=="playing" and (tape.file or tape.song) then
  local file=Songs.plain(tape.file or tape.song)
  return {kind="tape",file=file,song=Songs.file[file],music=Songs.kind[file],start=tape.start}
 end
 local stations,n=wml.read_u32(TABLE),wml.read_u16(COUNT)
 local i=wml.read_u16(car+STATION)
 if not G.pointer_ok(stations) or i>=n or n>64 then return end
 if i==wml.read_u16(OFF) then return {kind="off"} end
 local a=stations+i*SIZE
 local name=text(G,wml.read_u32(a))
 for _,v in ipairs(names) do
  if name:find(v[1],1,true) then
   return {kind="radio",station=v[2],song=sound(G,wml.read_u32(a+SECOND)) or sound(G,wml.read_u32(a+FIRST))}
  end
 end
end
function M.new(G,guard,log)
 return setmetatable({G=G,guard=guard,log=log or function() end,player=require("inner_player").new(G,guard),wait=0},M)
end
-- Twice a second is enough. The last answer stays until the next one.
function M:look(car,dt)
 self.wait=self.wait-dt
 if self.car==car and self.wait>0 then return self.now end
 self.car,self.wait=car,M.every
 self.now=self.guard:run("radio",function() return M.read(self.G,car,self.player:status()) end)
 local r=self.now
 local told=r and (r.kind..(r.station and " "..r.station or "")..(r.file and " "..r.file or "")..(r.song and " ("..r.song..")" or "")) or "nothing known"
 if told~=self.told then self.told=told;self.log("[IC] radio: "..told) end
 return r
end
return M
