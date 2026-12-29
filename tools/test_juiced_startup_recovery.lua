return function()
 local read,write,log=wml.packfile_read,wml.packfile_write,wml.log
 local messages={}
 wml.packfile_read=function() error('recovery must not read expanded native morph banks') end
 wml.packfile_write=function() error('recovery must not replace native morph banks') end
 wml.log=function(s) messages[#messages+1]=s end
 local ok,why=pcall(dofile,wml.mod_folder..'/juiced_patch.lua')
 wml.packfile_read,wml.packfile_write,wml.log=read,write,log
 assert(ok,why)
 assert(#messages==1 and messages[1]:find('disabled'),'startup replacement remains disabled')
 local file=assert(io.open(wml.mod_folder..'/patch.lua','rb'));local script=file:read('*a');file:close()
 assert(not script:find('dofile%(wml%.mod_folder %.%. "/juiced_patch%.lua"%)'),'native startup patch no longer invokes expanded-bank replacement')
 print('Save-load recovery: expanded morph bank startup reads/writes blocked; native patch entry removed OK')
end
