-- What the player is called in a line, once Body Type is past -10% (w.female). Only words at the end of a phrase
-- that speak to the player change: "Damn, son. You..." So "son of a bitch" and somebody else's brother stay.
local A={swap={son="playa",brother="playa",boy="playa",man=false,dude=false,bro=false}}
function A.fix(text,female)
 if female~=true or type(text)~="string" then return text end
 text=text:gsub("^Hey, man%f[%A]","Hey, girl")
 return (text:gsub(", (%l+)([%.%?!,])",function(word,mark)
  local new=A.swap[word]
  if new then return ", "..new..mark elseif new==false then return mark end
 end))
end
-- Everything they said or wrote since the last look.
function A.history(s,w,first)
 local h=s and s.data and s.data.history
 if not h or not w or w.female~=true then return end
 for i=first or 1,#h do
  local v=h[i]
  if v.who~="Playa" then v.text=A.fix(v.text,true) end
 end
end
return A
