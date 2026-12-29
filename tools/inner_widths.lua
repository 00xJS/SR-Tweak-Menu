-- For the tests: how wide the game's own letters are (px_thin and px_giantvar, from their font files:
-- cell width less the tracking, codes 32 to 126). The headings' font has capitals only.
local thin={6,7,11,13,13,20,17,5,7,7,9,13,6,7,6,6,13,13,13,13,13,13,13,13,13,13,7,7,13,13,13,14,23,16,17,17,17,15,14,18,17,6,13,17,14,19,
 17,18,15,18,17,15,14,17,16,22,15,15,14,7,6,7,13,13,7,13,14,13,14,13,8,14,14,6,6,13,6,21,14,14,14,14,9,13,7,14,12,18,13,12,11,9,6,9,13}
local giant={12,13,11,24,24,36,26,6,14,14,16,26,10,12,10,17,25,15,24,24,25,25,25,19,25,25,10,10,26,26,26,24,31,24,25,25,25,18,18,25,25,12,24,
 25,18,33,25,25,25,25,25,25,21,25,24,35,23,24,20,15,17,15,31,15}
return function(font,text)
 local of=font:find("giant",1,true) and giant or thin
 local w=0
 for i=1,#text do
  local n=of[text:byte(i)-31]
  assert(n,"the "..font.." letters have no '"..text:sub(i,i).."': "..text)
  w=w+n
 end
 return w
end
