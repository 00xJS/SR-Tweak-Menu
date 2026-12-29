-- Read-only snapshots of the native texture registration/binding path.
local expected=require('map_4k_diagnostic_data')
local seen={}
local function snapshot(record,phase)
 if not record or record<0x10000 then return end
 local chars={}
 for i=0,23 do local c=wml.read_u8(record+23+i);if c==0 then break end;chars[#chars+1]=string.char(c) end
 local name=table.concat(chars);local want=expected[name];if not want then return end
 local key=phase..name..':'..record;if seen[key] then return end;seen[key]=true
 local data=wml.read_u32(record);local width,height=wml.read_u16(record+4),wml.read_u16(record+6)
 local size=wml.read_u32(record+52);local positions={0,4096,65536,math.max(0,size-16)};local parts={};local matches=0
 if data~=0 and size>=65540 then
  for i,at in ipairs(positions) do local word=wml.read_u32(data+at);parts[#parts+1]=string.format('%08X',word);if word==want[i] then matches=matches+1 end end
 end
 wml.log(string.format('4K diagnostic %s %s: %dx%d fmt=%04X flags=%02X mips=%d ptr=%08X bytes=%d root=%d expected_samples=%d/4 actual=%s',phase,name,width,height,wml.read_u16(record+8),wml.read_u8(record+20),wml.read_u8(record+22),data,size,wml.read_u16(record+48),matches,table.concat(parts,',')))
 local gpu=wml.read_u32(record+68)
 if gpu~=0 then local words={};for i=0,12 do words[#words+1]=string.format('%08X',wml.read_u32(gpu+i*4)) end;wml.log('4K diagnostic resource '..name..': '..table.concat(words,',')) end
end
local function safe(record,phase)
 local ok,err=pcall(snapshot,record,phase)
 if not ok then wml.log('4K diagnostic read skipped: '..tostring(err)) end
end
wml.hook(0x8264ABA8,function(ctx)
 local entry=ctx:r(3)&0xFFFFFFFF;local record=entry>=0x10000 and wml.read_u32(entry+4) or 0
 safe(record,'register-before');ctx:call_original();safe(record,'register-after')
end)
wml.hook(0x8263E960,function(ctx)
 local id=ctx:r(3)&0xFFFFFFFF;local count=wml.read_u32(0x832B61CC);local records=wml.read_u32(0x832B6024)
 if id<count and records~=0 then safe(wml.read_u32(records+id*20+4),'bind') end
 ctx:call_original()
end)
-- Pause map: 82201668 loads interface-map.peg on pause (82645660 -> 82645258: file size
-- at slot+4, allocation from the UI pool at slot+8) and 82201D30 unloads it. A failed
-- allocation leaves the map art out, which matches the grey pause map.
local function cname(p)
 if p<0x10000 then return '' end
 local s={};for i=0,63 do local c=wml.read_u8(p+i);if c==0 then break end;s[#s+1]=string.char(c) end
 return table.concat(s)
end
wml.hook(0x82645258,function(ctx)
 local slot=ctx:r(3)&0xFFFFFFFF
 ctx:call_original()
 pcall(function()
  local name=cname(wml.read_u32(slot))
  if name:lower():find('interface%-map') then
   wml.log(string.format('4K diagnostic pause-map load %s: file bytes=%d data=%08X result=%d',
    name,wml.read_u32(slot+4),wml.read_u32(slot+8),ctx:r(3)&0xFF))
  end
 end)
end)
return true
