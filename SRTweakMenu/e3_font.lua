-- Solid-white Compacta Bold glyphs, carried by the existing HUD atlases.
local glyphs,tiles=require('e3_font_data'),require('e3_tiles')
local F={}
function F.ready()
 for ch in ('0123456789R'):gmatch('.') do local g=glyphs[ch];if not g or not tiles[g.name] then return false end end
 return true
end
function F.width(s)
 local width=0
 for ch in tostring(s):gmatch('.') do local g=glyphs[ch];if g then width=width+g.width+3 end end
 return math.max(0,width-3)
end
function F.build(op)
 local ops={};local scale=op.size;local x=op.x
 if op.align=='center' then x=x-F.width(op.text)*scale/2 end
 local c=op.colour or {255,255,255,255}
 for ch in tostring(op.text):gmatch('.') do
  local g=glyphs[ch]
  if g then
   for _,p in ipairs(tiles[g.name].parts) do
    ops[#ops+1]={image=p[1],part={p[6],p[7],p[4],p[5]},x=x+p[2]*scale,y=op.y+p[3]*scale,w=p[4]*scale,h=p[5]*scale,
     colour={c[1]*128/255,c[2]*128/255,c[3]*128/255,c[4]},tag=(op.tag or 'e3_text')..'_glyph'}
   end
   if op.gloss then
    for _,piece in ipairs(ops) do
     if not piece.colours then
      local function tint(y)
       local t=math.max(0,math.min(1,(y-op.y)/(35*scale)))
       local light=1+.45*(1-t)
       return {c[1]*128/255*light,c[2]*128/255*light,c[3]*128/255*light,c[4]}
      end
      local top,bottom=tint(piece.y),tint(piece.y+piece.h)
      piece.colours={top,top,bottom,bottom}
     end
    end
   end
   x=x+(g.width+3)*scale
  end
 end
 return ops
end
return F
