package.path="SRTweakMenu/?.lua;"..package.path
-- Native texture metadata regression: the shipped +48/+52 bug must fail closed.
local P=require('map_4k_patch')
local function header(width,offset,size)
 local h=string.rep('\0',72)
 local function put(at,data) h=h:sub(1,at)..data..h:sub(at+#data+1) end
 put(0,string.pack('>I4I2I2I2',offset,width,width,0x190));put(52,string.pack('>I4',size));return h
end
local old=header(2048,4096,2097152)
local source=old..string.rep('\0',4096-#old)
local new=header(4096,4096,8388608)
local function blob(h) return 'S4K1'..string.pack('>I4I4I4I4',#source,4096,8388608,1)..string.pack('>I4',0)..old..h..string.rep('\0',8388608) end
local out=assert(P.build(source,blob(new)))
assert(string.unpack('>I4',out,53)==8388608,'native +52 size preserved')
local bad=new:sub(1,48)..string.pack('>I4I4',8388608,0)..new:sub(57)
local result,why=P.build(source,blob(bad));assert(result==nil and why=='native texture header invalid','reject prior +48 size / zero +52 regression')
local neighbor=new:sub(1,48)..string.pack('>I4',1)..new:sub(53)
result,why=P.build(source,blob(neighbor));assert(result==nil and why=='non-size texture field changed','preserve neighboring native metadata')
print('4K map native headers: correct byte count, shipped regression rejected, neighboring field preserved OK')
