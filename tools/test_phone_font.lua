-- The phone's letters: only the c moves, and only in the files it was measured on. (Made-up files of the real size:
-- the game's own are not in this folder.)
package.path="SRTweakMenu/?.lua;"..package.path
local Font=require("phone_font")
local EMPTY="\0\0\0\0\0\0\0\0\0\1\0\0UUUU"
local function put(s,at,new) return s:sub(1,at)..new..s:sub(at+#new+1) end
local vf3=put(put(("v"):rep(6308),4784,string.pack(">I4",355)),5680,string.pack(">I4",28))
local peg=EMPTY:rep(8448)
for i,at in ipairs(Font.blocks) do peg=put(peg,at,string.char(64+i):rep(16)) end
local v,p=Font.fix(vf3,peg)
assert(v==put(vf3,5680,string.pack(">I4",156)) and #p==#peg)
local seen={}
for i,at in ipairs(Font.blocks) do
 assert(not seen[at]);seen[at]=true
 assert(p:sub(at+1,at+16)==peg:sub(at+1,at+16) and p:sub(at+65537,at+65552)==string.char(64+i):rep(16))
end
local changed=0
for at=0,#peg-16,16 do if p:sub(at+1,at+16)~=peg:sub(at+1,at+16) then changed=changed+1 end end
assert(changed==24,"nothing else in the picture changes")
assert(not Font.fix(v,p) and not Font.fix(nil,nil) and not Font.fix(vf3,peg.."x"),"once, and only the game's own files")
assert(not Font.fix(vf3,put(peg,Font.blocks[1]+65536,("x"):rep(16))),"never over another letter")
local store,wrote,log={["misc.vpp_xbox2px_digital.vf3_xbox2"]=vf3,["misc.vpp_xbox2px_digital.peg_xbox2"]=peg},{},{}
wml={packfile_read=function(a,b) return store[a..b] end,packfile_write=function(a,b,c) wrote[#wrote+1]=a..b;store[a..b]=c end,log=function(s) log[#log+1]=s end}
Font.apply();assert(#wrote==2 and #log==1);Font.apply();assert(#wrote==2)
wml.packfile_read=function() error("gone") end;Font.apply();assert(#wrote==2 and #log==3)
print("phone letters: OK")
