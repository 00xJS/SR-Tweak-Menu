return function()
 local fixture=dofile('tools/facial_retarget_reference.lua')
 local filename=wml.mod_folder..'/juiced_runtime/pc_facial.bin'
 local file=assert(io.open(filename,'rb'));local data=file:read('*a');file:close()
 local function u(at) return string.unpack('>I4',data,at+1) end
 local refs=u(36);local count=u(8);assert(count>=42);count=42   -- (keys past 42: the face's own native targets, as authored)
 local function cross(a,b,c)
  local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local q,r,s=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  return {y*s-z*r,z*q-x*s,x*r-y*q}
 end
 local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
 local base={}
 for i,t in ipairs(fixture.triangles) do base[i]=cross(fixture.vertices[t[1]],fixture.vertices[t[2]],fixture.vertices[t[3]]) end
 local signatures={};local poses={}
 for key=0,count-1 do
  local at=u(28)+key*48;local n,offset=u(at+4),u(at+44)
  local px,py,pz,nx,ny,nz=string.unpack('>ffffff',data,at+9)
  local vertices={};for id,p in pairs(fixture.vertices) do vertices[id]={p[1],p[2],p[3]} end
  local signature={}
  for j=0,n-1 do
   local r=offset+j*16
   local x,y,z,index,a,b,c,repeat_count=string.unpack('>hhhI2bbbB',data,r+1)
   for k=0,repeat_count-1 do
    local buffer,id=string.unpack('>I2I2',data,refs+(index+k)*4+1)
    assert(buffer==0)
    local p=vertices[id]
    if p then
     p[1]=p[1]+x/32767*px;p[2]=p[2]+y/32767*py;p[3]=p[3]+z/32767*pz
     local native=fixture.vertices[id]
     local before=math.sqrt(native[4]^2+native[5]^2+native[6]^2)
     local after=math.sqrt((native[4]+a/127*nx)^2+(native[5]+b/127*ny)^2+(native[6]+c/127*nz)^2)
     assert(math.abs(after-before)<.014,'normal length remains native, key '..key..' vertex '..id)
     if key==2 then assert(x==0 and y==0 and z==0,'Blank stays neutral') end
    end
   end
  end
  for i,t in ipairs(fixture.triangles) do
   local normal=cross(vertices[t[1]],vertices[t[2]],vertices[t[3]])
   assert(dot(normal,base[i])>=-1e-18,'folded mouth/nose/cheek triangle: key '..key..', triangle '..i)
  end
  local ids={};for id in pairs(vertices) do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids) do local p=vertices[id];signature[#signature+1]=string.format('%.6f/%.6f/%.6f',p[1],p[2],p[3]) end
  signatures[key]=table.concat(signature,';');poses[key]=vertices
 end
 local unique={};local key=0
 for _,clip in ipairs(require('juiced_faces').clips) do unique[signatures[key]]=true;key=key+#clip.keys end
 local n=0;for _ in pairs(unique) do n=n+1 end
 assert(n==26,'26 distinct retargeted faces, including neutral Blank')
 print('SR1 face geometry: all 42 serialized keys preserve mouth/nose/cheek triangle orientation and native normal lengths; 26 distinct expressions and neutral Blank OK')
end
