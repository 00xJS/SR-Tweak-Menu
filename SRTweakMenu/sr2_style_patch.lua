-- Preserve the original IDs. The experimental scalp mesh stays unregistered.
local C = {}
for _,style in ipairs(require("sr2_style_catalog")) do
  if style[4]=="Eyebrows" then C[#C+1]=style end
end
local M = {}
local PACKS = { "misc.vpp_xbox2", "misc2.vpp_xbox2" }
local STREAM = "cmesh_stream.vpp_xbox2"
local MORPH = "morph_stream.vpp_xbox2"

local function append(xml, close, value)
  local at = assert(xml:find(close, 1, true), "missing " .. close)
  return xml:sub(1, at - 1) .. value .. "\n" .. xml:sub(at)
end

local function utf16(text)
  return (text:gsub(".", "%0\0"))
end

local function clone_row(xml, tag, name)
  for row in xml:gmatch("<" .. tag .. ">.-</" .. tag .. ">") do
    if row:match("<Name>([^<]+)</Name>") == name then return row end
  end
  error("missing template " .. name)
end

local function build_items(items, player, strings, reserved)
  local table_rows = 0
  for _ in items:gmatch("<Customization_Item>") do table_rows = table_rows + 1 end
  assert(table_rows + #C <= 700, "customization item table would overflow")
  local item_rows, component_rows = {}, { Hair={}, Eyebrows={} }
  for _, style in ipairs(C) do
    local name, label, asset, category, key, id, mesh, variant = table.unpack(style)
    local template = category == "Hair" and "short clippered" or "eyebrows 4"
    local mesh_template = category == "Hair" and "htop_shortclippered.cmeshx" or "heyeb_a.cmeshx"
    local row = clone_row(items, "Customization_Item", template)
    assert(not reserved:find(key,1,true), "label key in use: " .. key)
    for tag, value in pairs({ID=id, MeshID=mesh, VariantID=variant}) do
      for used in (items..player):gmatch("<" .. tag .. ">%s*(%d+)%s*</" .. tag .. ">") do
        assert(tonumber(used) ~= value, tag .. " collision " .. value)
      end
    end
    local wear = assert(row:match("<Wear_Option>.-</Wear_Option>"))
    wear = wear:gsub("<Mesh_Name>[^<]+</Mesh_Name>", "<Mesh_Name>"..asset..".cmeshx</Mesh_Name>")
      :gsub("<MeshID>%d+</MeshID>", "<MeshID>"..mesh.."</MeshID>")
    row = row:gsub("<Name>[^<]+</Name>", "<Name>"..name.."</Name>",1)
      :gsub("<DisplayName>[^<]+</DisplayName>", "<DisplayName>"..key.."</DisplayName>",1)
      :gsub("<Wear_Options>.-</Wear_Options>", "<Wear_Options>"..wear.."</Wear_Options>",1)
      :gsub("<ID>%d+</ID>", "<ID>"..id.."</ID>",1)
      :gsub("<VariantID>%d+</VariantID>", "<VariantID>"..variant.."</VariantID>",1)
      :gsub("<Store>[^<]+</Store>", "<Store>any store</Store>",1)
    item_rows[#item_rows+1] = row
    local component
    for c in player:gmatch("<Component>.-</Component>") do
      if c:lower():find("<filename>"..mesh_template.."</filename>",1,true)
         and c:find("<Variant_name>default</Variant_name>",1,true) then
        component=c
        break
      end
    end
    assert(component,"missing component template for "..category)
    if category=="Eyebrows" then
      local changed
      component,changed=component:gsub("heyeb_a_pc_facial%.morphx",asset.."_pc_facial.morphx",1)
      assert(changed==1,"missing eyebrow cutscene morph")
    end
    component=component:gsub("<Filename>[^<]+</Filename>","<Filename>"..asset..".cmeshx</Filename>")
      :gsub("<Name>[^<]+</Name>","<Name>"..asset.."</Name>")
      :gsub("<MeshID>%d+</MeshID>","<MeshID>"..mesh.."</MeshID>")
      :gsub("<VariantID>%d+</VariantID>","<VariantID>"..variant.."</VariantID>")
    local list=component_rows[category]
    list[#list+1]=component
    local start_tag=utf16("\r\n"..key.."=")
    local start=assert(strings:find(start_tag,1,true),"label key missing: "..key)
    local finish=assert(strings:find(utf16("\r\n"),start+#start_tag,true),"incomplete strings table")
    strings=strings:sub(1,start-1)..start_tag..utf16(label)..strings:sub(finish)
  end
  for category, slot_name in pairs({ Eyebrows="hair eyebrows" }) do
    local start,finish,slot=player:find("(<Custom_player_slot>%s*<Name>"..slot_name.."</Name>.-</Custom_player_slot>)")
    assert(slot,"missing slot "..slot_name)
    slot=append(slot,"</Components>",table.concat(component_rows[category],"\n"))
    player=player:sub(1,start-1)..slot..player:sub(finish+1)
  end
  return append(items,"</Table>",table.concat(item_rows,"\n")),player,strings
end

function M.apply()
  if not wml.setting("sr2_styles",true) then return end
  if not wml.packfile_add then
    wml.log("SR2 styles require the additive streaming build of WML")
    return
  end
  local additions, replacements = {}, {}

  local ok,why=pcall(function()
    local tables={"customization_items.xtbl","player_cust.xtbl","US_Strings.txt"}
    for _, pack in ipairs(PACKS) do
      local raw={}
      for i,name in ipairs(tables) do raw[i]=assert(wml.packfile_read(pack,name),name) end
      local stores=assert(wml.packfile_read(pack,"customization_stores.xtbl"))
      local patched={build_items(raw[1],raw[2],raw[3],raw[1]..raw[2]..stores)}
      for i,name in ipairs(tables) do replacements[#replacements+1]={pack,name,patched[i]} end
    end
    local existing={}
    for _,pack in ipairs({STREAM,MORPH}) do
      existing[pack]={}
      for _,filename in ipairs(wml.packfile_files(pack)) do existing[pack][filename:lower()]=true end
    end
    for _, style in ipairs(C) do
      local base=style[3]
      for _,part in ipairs({".cmesh_xbox2",".peg_xbox2","_pc.morph_xbox2"}) do
        local name=base..part
        local f=assert(io.open(wml.mod_folder.."/sr2_styles/"..name,"rb"))
        local data=f:read("a")
        f:close()
        assert(#data>0 and #data<16*1024*1024,"invalid asset "..name)
        assert(not existing[STREAM][name],"stream name already exists: "..name)
        additions[#additions+1]={STREAM,name,data}
        if part=="_pc.morph_xbox2" then
          assert(not existing[MORPH][name],"morph name already exists: "..name)
          additions[#additions+1]={MORPH,name,data}
        end
      end
      if style[4]=="Eyebrows" then
        local name=base.."_pc_facial.morph_xbox2"
        local f=assert(io.open(wml.mod_folder.."/sr2_styles/"..name,"rb"))
        local data=f:read("a")
        f:close()
        assert(#data>0 and not existing[MORPH][name],"invalid cutscene morph "..name)
        additions[#additions+1]={MORPH,name,data}
      end
    end
  end)
  if not ok then
    wml.log("SR2 styles skipped: "..tostring(why))
    return
  end
  for _,entry in ipairs(additions) do wml.packfile_add(table.unpack(entry)) end
  for _,entry in ipairs(replacements) do wml.packfile_write(table.unpack(entry)) end
  wml.log("SR2 styles: "..#C.." eyebrows registered for SRTweaks only")
end

return M
