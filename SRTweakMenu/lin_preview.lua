-- Local single-player preview. Never replace the story character or zombie.
local function check(data,expected,label)
  assert(data,"missing "..label)
  local a,b=1,0
  for i=1,#data do
    a=(a+data:byte(i))%65521
    b=(b+a)%65521
  end
  assert(b*65536+a==expected,"different or occupied asset: "..label)
  return data
end
local function patch(data,kind,sum)
  local file=assert(io.open(wml.mod_folder.."/lin_"..kind..".delta","rb"))
  local edits=file:read("a")
  file:close()
  local parts,pos={},1
  for i=1,#edits,260 do
    local at,old,new=string.unpack(">I4c128c128",edits,i)
    assert(at>=pos-1 and data:sub(at+1,at+128)==old,"unexpected "..kind.." block")
    parts[#parts+1]=data:sub(pos,at)
    parts[#parts+1]=new
    pos=at+129
  end
  parts[#parts+1]=data:sub(pos)
  return check(table.concat(parts),sum,kind)
end
return function()
  local jobs={}
  local donor="pd_x_m_pimp-01"
  local function queue(pack,name,data)
    jobs[#jobs+1]={pack..".vpp_xbox2",name,data}
  end
  local function copy(pack,suffix,src,dst,convert)
    local function read(key,sum)
      return check(wml.packfile_read(pack..".vpp_xbox2",key..suffix),sum,key..suffix)
    end
    read(donor,dst)
    local d=read("ts_a_f_lin",src)
    queue(pack,donor..suffix,convert and convert(d) or d)
  end
  copy("cmesh_stream",".cmesh_xbox2",1994843091,2042154031,function(d) return patch(d,"mesh",812585808) end)
  copy("cmesh_stream",".peg_xbox2",1793690257,2957087803,function(d) return patch(d,"peg",2719654899) end)
  for _,pack in ipairs({"cmesh_stream","morph_stream"}) do
    copy(pack,".morph_xbox2",698890120,3977273470)
  end
  copy("misc",".xtbl",3247425945,1761531152,function(d) return (d:gsub("TS_A_F_Lin",donor,1)) end)
  for _,pack in ipairs({"misc","misc2"}) do
    local xml=assert(wml.packfile_read(pack..".vpp_xbox2","character.xtbl"))
    assert(not xml:lower():find(donor,1,true) and not xml:lower():find("ts_a_f_linsaints",1,true),"slot occupied")
    local original,slot
    for row in xml:gmatch("<Character>.-</Character>") do
      if row:find("<Name>TS_A_F_Lin</Name>",1,true) then original=row end
      if row:find("<Name>AC_X_X_christest</Name>",1,true) then slot=row end
    end
    check(slot,523441462,"development row")
    local variant=assert(original):gsub("TS_A_F_Lin%.cmeshx",donor..".cmeshx",1):gsub("TS_A_F_Lin</Name>","TS_A_F_LinSaints</Name>",1)
    assert(variant:find("TS_A_F_Lin.rigx",1,true) and variant:find(donor,1,true))
    local first,last=xml:find(slot,1,true)
    queue(pack,"character.xtbl",xml:sub(1,first-1)..variant..xml:sub(last+1))
  end
  for _,j in ipairs(jobs) do wml.packfile_write(j[1],j[2],j[3]) end
  wml.log("Lin (Saints): preview staged in both character tables")
end
