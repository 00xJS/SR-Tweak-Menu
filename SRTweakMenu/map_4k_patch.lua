-- Always-on visual assets. Existing pack entries only; no settings or gameplay edits.
local D=require('map_4k_data')
local P={}
local function read(name)
 local f=io.open(wml.mod_folder..'/map_4k/'..name,'rb')
 if not f then return end
 local b=f:read('a');f:close();return b
end
function P.build(source,bin,copies)
 if not source or not bin or bin:sub(1,4)~='S4K1' then return nil,'missing asset' end
 local size,gpu,extra,n=string.unpack('>I4I4I4I4',bin,5)
 if #source~=size then return nil,'source size differs' end
 local at=21;local changes={}
 for _=1,n do
  local offset=string.unpack('>I4',bin,at);local old=bin:sub(at+4,at+75);local new=bin:sub(at+76,at+147);at=at+148
  if source:sub(offset+1,offset+72)~=old then return nil,'source texture metadata differs' end
  -- Native texture_copy (82645830) reads byte count at +52, not +48.
  local width,height,fmt=string.unpack('>I2I2I2',new,5)
  local data_offset=string.unpack('>I4',new,1)
  local data_bytes=string.unpack('>I4',new,53)
  local expected=width*height*(fmt==0x190 and 0.5 or 1)
  if width~=4096 or height~=4096 or (fmt~=0x190 and fmt~=0x191 and fmt~=0x192) or data_bytes~=expected or data_offset<size or data_offset%4096~=0 or data_offset+data_bytes>size+extra then return nil,'native texture header invalid' end
  if new:sub(49,52)~=old:sub(49,52) then return nil,'non-size texture field changed' end
  changes[#changes+1]={offset,new}
 end
 local tail=bin:sub(at)
 if #tail~=extra or gpu>size then return nil,'truncated asset' end
 if copies and #copies>0 then
  local parts,from={},1
  for _,v in ipairs(copies) do
   local src,dst=v[1],v[2]
   if src<gpu or src+16>size or dst+1<from or dst+16>extra then return nil,'invalid sprite copy' end
   parts[#parts+1]=tail:sub(from,dst);parts[#parts+1]=source:sub(src+1,src+16);from=dst+17
  end
  parts[#parts+1]=tail:sub(from);tail=table.concat(parts)
 end
 changes[#changes+1]={12,string.pack('>I4',size-gpu+extra)}
 table.sort(changes,function(a,b) return a[1]<b[1] end)
 local parts,from={},1
 for _,v in ipairs(changes) do parts[#parts+1]=source:sub(from,v[1]);parts[#parts+1]=v[2];from=v[1]+#v[2]+1 end
 parts[#parts+1]=source:sub(from);parts[#parts+1]=tail
 return table.concat(parts)
end
function P.layout(xml)
 local changed=0;local seen={}
 local out=xml:gsub('<BitmapSheets>.-</BitmapSheets>',function(sheet)
  local name=sheet:match('<Name>([^<]+)</Name>');local layout=D.layouts[name]
  if not layout then return sheet end
  seen[name]=true
  local found={};local invalid=false
  local result=sheet:gsub('<Properties>.-</Properties>',function(p)
   local id=p:match('<Name>([^<]+)</Name>');local row=id and layout[id]
   if not row then invalid=true;return p end
   local tags={'StartX','StartY','ImageWidth','ImageHeight'}
   for i,tag in ipairs(tags) do
    local value=tonumber(p:match('<'..tag..'>(%d+)</'..tag..'>'))
    if value~=row.old[i] then invalid=true;return p end
   end
   found[id]=true
   for i,tag in ipairs(tags) do p=p:gsub('<'..tag..'>%d+</'..tag..'>','<'..tag..'>'..row.new[i]..'</'..tag..'>',1) end
   changed=changed+1;return p
  end)
  for id in pairs(layout) do if not found[id] then invalid=true end end
  if invalid then error('4K map: unknown or changed bitmap layout in '..name) end
  return result
 end)
 for name in pairs(D.layouts) do if not seen[name] then error('4K map: bitmap sheet missing: '..name) end end
 return out,changed
end
-- Improve pause-map artwork within its original allocation and UV extent.
function P.fixed(source,bin)
 if not source or not bin or bin:sub(1,4)~='SMP1' then return nil,'missing fixed-size map' end
 local size,offset,bytes=string.unpack('>I4I4I4',bin,5)
 if #source~=size or source:sub(25,96)~=bin:sub(17,88) or #bin~=88+bytes then return nil,'fixed-size metadata mismatch' end
 local width,height,fmt=string.unpack('>I2I2I2',source,29)
 if width~=2048 or height~=2048 or fmt~=0x190 or bytes~=2097152 or offset~=string.unpack('>I4',source,25) or offset+bytes>#source then return nil,'fixed-size texture bounds invalid' end
 return source:sub(1,offset)..bin:sub(89)..source:sub(offset+bytes+1)
end
function P.apply()
 local count=0
 for _,entry in ipairs(D.maps) do
  local original=wml.packfile_read(entry.pack,entry.file)
  if original then
   local new,err
   if entry.file=='interface-map.peg_xbox2' then new,err=P.fixed(original,read(entry.asset..'.native'))
   else new,err=P.build(original,read(entry.asset)) end
   if new then wml.packfile_write(entry.pack,entry.file,new);count=count+#entry.maps
   else wml.log('4K map: '..entry.file..' left intact ('..tostring(err)..')') end
  end
 end
 wml.log('4K map: '..count..' map layers; pause map enhanced at native 2048; stock UI atlases retained; always on')
 return count,false
end
return P
