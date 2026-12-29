-- Compacta is exclusive to Map Hybrid. Face shading, black ink and soft
-- shadow are baked into the glyphs, including their filtered gutters.
local metrics,tiles=require('map_font_metrics'),require('map_asset_tiles')
local F={}
local function byte(v) return math.floor(math.max(0,math.min(255,v))+.5) end
-- 2.6.136: money is shown with cents ($9,404.75), and the baked Compacta has no full stop, so the cash
-- never drew. The stop is the comma's head: its first tile cut off just under the baseline (ink, face
-- shading and shadow as baked), with the comma's ink width and the figures' baseline.
for _,family in ipairs({'bold','light'}) do
 local m=metrics[family];local comma,zero=m[','],m['0']
 if comma and zero and not m['.'] then m['.']={comma[1],comma[2],comma[3],zero[4],comma[5]} end
end
local function full_stop(ops,family,x,y,k,colour,tag)
 local t=(tiles['srt_map_'..family..'_44'] or {})[1];if not t then return end
 local h=math.max(1,math.min(t[5],math.floor(metrics[family]['0'][4]-.5-t[3])))
 ops[#ops+1]={image=t[1],x=x+t[2]*k,y=y+t[3]*k,w=t[4]*k,h=h*k,part={t[6],t[7],t[4],h},
  colour={byte(colour[1]),byte(colour[2]),byte(colour[3]),byte(colour[4] or 255)},tag=tag}
end
function F.picture(ops,name,x,y,k,colour,tag)
 for _,tile in ipairs(tiles[name] or {}) do
  ops[#ops+1]={image=tile[1],x=x+tile[2]*k,y=y+tile[3]*k,w=tile[4]*k,h=tile[5]*k,
   part={tile[6],tile[7],tile[4],tile[5]},colour={byte(colour[1]),byte(colour[2]),byte(colour[3]),byte(colour[4] or 255)},tag=tag}
 end
end
function F.measure(text,family,height)
 if type(text)~='string' or text=='' then return nil end
 local m=metrics[family];local first,last,top,bottom,advance
 advance=0
 for i=1,#text do
  local g=m[text:sub(i,i)];if not g then return nil end
  first=first or g[1];last=advance+g[3]
  top=math.min(top or g[2],g[2]);bottom=math.max(bottom or g[4],g[4])
  advance=advance+g[5]+.8
 end
 local k=height/(bottom-top)
 return (last-first)*k,k,first,top
end
function F.text(ops,text,family,anchor,y,height,opacity,warning,tag,align,tone)
 local width,k,first,top=F.measure(text,family,height)
 if not width then return nil end
 local left=anchor-(align=='centre' and width/2 or (align=='left' and 0 or width))
 local x=left-first*k
 local mix=type(warning)=='number' and math.max(0,math.min(1,warning)) or (warning and 1 or 0)
 tone=tone or 1
 local c={(128-38*mix)*tone,(128-113*mix)*tone,(128-112*mix)*tone,255*opacity}
 for i=1,#text do
  local ch=text:sub(i,i);local g=metrics[family][ch]
  if ch=='.' then full_stop(ops,family,x,y-top*k,k,c,tag) else F.picture(ops,'srt_map_'..family..'_'..ch:byte(),x,y-top*k,k,c,tag) end
  x=x+(g[5]+.8)*k
 end
 return width
end
return F
