local P=require("inner_progress")
local T={}
local V=require("inner_variants")
-- A scene actor is not proof of an introduction to a Saint.
T.routes={
 {"Julius","pimping_saintsrow","Snatch","Will","Pimp on the Row's holdin' girls who want out. Go get 'em. Folks remember that.","Pimps on the Row got girls who want out. Will knows which corners. Go see him.","Them pimps are makin' money on my street. Go take their girls.","I could send anybody after them pimps. I want it done right, so I'm askin' you."},
 {"Lin","racing_ashland","Racing","Libby","Race in Ashland. Finish it and maybe I'll learn your name.","They're racing in Ashland. You got anything that goes over forty?","Ashland races are full of assholes with wings on their cars. Go ruin it.","If I could run that Ashland race myself, I would. Beat somebody for me."},
 {"Lin","chopshop_chinatown","Chop Shop","Dennis","There's a chop shop in Chinatown. They've got a list. You can read, right?","Chop shop list in Chinatown pays for the right car. So, not yours.","You see something on that Chinatown list, grab it before some idiot wrecks it.","You've got a decent eye now. Go steal something nice for Chinatown."},
 {"Gat","vandalism_highend","Mayhem","Mary","Somebody's paying cash to wreck shit. Cash. I thought Dex was fucking with me.","There's a guy who pays you to break shit. I've been doing it for free like an idiot.","You're gonna break stuff anyway. Might as well let somebody pay you for it.","Somebody's paying for broken windows. Save me a storefront. I like the big ones."},
 {"Gat","insurance_downtown","Insurance Fraud","Lee","You can get paid to get hit by a car Downtown. I ain't joking.","Insurance fraud, Downtown. Jump in front of a bus. You'll be great.","Try that insurance scam Downtown. Land on your face, it pays better.","You go throw yourself in traffic Downtown, I'm bringing a lawn chair."},
 {"Dex","escort_airport","Escort","Bruno","They need a driver by the airport. Keep the news vans off your ass and you get paid.","You know how to lose a tail? They pay for that over by the airport.","That driving job at the airport's all about the cameras. Lose the vans, get paid.","They need drivers at the airport. I'd do it, but I just cleaned my seats."},
 {"Troy","hitman_chinatown","Hitman","Wong","There's a hit list in Chinatown. I'm not saying do it. I'm saying it pays.","Guy in Chinatown's paying for bodies. Leave the rest of the street out of it.","That Chinatown list? Check the face twice. You can't take it back, man.","If you're doing the Chinatown list, be quick, be quiet, and don't tell me."},
 {"Troy","insurance_chinatown","Insurance Fraud","Raymond","People in Chinatown are getting hit by cars. On purpose. For money.","Chinatown's got an insurance scam. You jump in traffic. It's stupid. It pays.","You do that insurance thing in Chinatown, stretch first. I'm serious.","Do the Chinatown scam if you gotta. But pick something slow. Pick a van."}
}
local function ready(s,w,name)
 return s.phase=="idle" and not s.result and not w.recovering and w.control==true and P.allowed(s,w,name)
end
local function send(s,name,id,text)
 if s.data.seen[id] then return end
 s.data.seen[id]=1
 table.insert(s.data.history,{who=name,id=id,text=text,contact=name=="Playa" and "Aisha" or nil})
 return text
end
function T.tip(s,w,session,index,f)
 local r=T.routes[index]
 if session~=s.id or not r or not ready(s,w,r[1]) or not f or f.scene~=r[2] or
    f.available~=true or f.finished~=false then return end
 if index~=1 and not s.data.seen["tip.pimping_saintsrow"] and f.pastTutorial~=true then return end
 if s.data.seen["tip."..r[2]] then return end
 local level=s:level(r[1])
 local text=V.pick(s,r[2]..level,r[4+level],V.tips[index][level])
 if f.met==r[4] and f.informed==true then text="You met "..r[4]..", right? "..text end
 return send(s,r[1],"tip."..r[2],text)
end
local cds={
 [0]="People keep losing CDs all over Stilwater. Pick them up. There's music in it for you.",
 [1]="You found one. Find me ten and I'll owe you a song nobody's heard.",
 [10]="Ten. I put something of mine on your player. You're welcome.",
 [20]="Twenty. You know you can buy these, right?",
 [30]="Thirty. My feet hurt just thinking about it.",
 [40]="Forty CDs. Johnny wants to know if any of them explode.",
 [50]="Fifty. You can quit staring at the sidewalk any day now.",
 [60]="You got all of them. That's either talent or a problem. I'm impressed."
}
T.tracks={
 {"AISHA_DFM.wma","reward","Don't Fuck Me Like I'm Your Wife","So you found my record. What'd you think of that hook?","Good. It's supposed to stay in your head. That's how I get paid.","Honey, that's the clean take."},
 {"aisha_bouncelikemycheck.wma","purchase","Bounce Like My Checks","You bought Bounce Like My Checks. How's the bass in your car?","That's right. If your trunk's not rattling, you're playing it wrong.","Too much bass? Do you send back dessert, too?"},
 {"aisha_leavetheho.wma","purchase","Leave The Ho","You bought Leave The Ho. Was I too mean to him?","Thank you! Everybody keeps asking about his feelings.","A little? I took out the verse with his address."}
}
function T.music(s,w,session,f)
 if session~=s.id or not ready(s,w,"Aisha") or not f or f.informed~=true or f.confirmed~=true then return end
 local d=s.data
 if d.askTrack then return end
 if f.file then
  for _,r in ipairs(T.tracks) do
   if f.file==r[1] and f.source==r[2] and f.owned==true then
    if d.seen["song."..r[1]] then return end
    local q=V.pick(s,r[1],r[4],V.music[r[1]][1])
    local tier=s:level("Aisha")
    if tier==2 then q="Be honest. "..q elseif tier==3 then q="Just between us. "..q elseif tier==4 then q="I trust your ear. "..q end
    local line=send(s,"Aisha","song."..r[1],q)
    if line then d.askTrack=r[1] end
    return line
   end
  end
  return
 end
 local n=f.count
 if type(n)~="number" or n%1~=0 or n<0 or n>60 or n<=(d.cdHigh or -1) then return end
 d.cdHigh=n
 if f.baseline or not cds[n] or (n==10 and d.seen["song.AISHA_DFM.wma"]) then return end
 local text=V.pick(s,"disc"..n,cds[n],V.cd[n])
 if not require("inner_facts").fits(w,"Aisha",text) then text=V.cd[n] end
 return send(s,"Aisha","cd."..n,text)
end
function T.said(s,file,choice)
 return require("inner_playa").say(choice==3 and "song_later" or file.."."..choice,s:level("Aisha"))
end
function T.reply(s,w,session,file,choice)
 if session~=s.id or not ready(s,w,"Aisha") or not file or s.data.askTrack~=file then return end
 for i,r in ipairs(T.tracks) do
  if r[1]==file and (choice==1 or choice==2 or choice==3) then
   local id="review."..file
   send(s,"Playa",id.."."..choice,T.said(s,file,choice))
   if choice==3 then return send(s,"Aisha",id..".later",V.pick(s,id..".later","It's four minutes. You've got four minutes.","Well, hurry up. I'm fishing for compliments here.")) end
   s.data.askTrack=nil
   s.data.reviews=s.data.reviews or {}
   s.data.reviews[file]=choice
   return send(s,"Aisha",id..".answer",V.pick(s,id..choice,r[4+choice],V.music[file][1+choice]))
  end
 end
end
function T.page(s,w,current)
 local page={title="Tips rehearsal"}
 local function build()
  local rows={}
  page.rows=rows
  local function add(label,fn)
   rows[#rows+1]={kind="action",label=label,needs="none",run=function()
    if not current() or page.rows~=rows then return "Expired choice" end
    local text=fn()
    build()
    page.focus=1
    return text or "No new message"
   end}
  end
  for i,r in ipairs(T.tracks) do
   if s.data.askTrack==r[1] then
    for j=1,3 do
     add(T.said(s,r[1],j),function() return T.reply(s,w,s.id,r[1],j) end)
    end
    add("Leave unanswered",function() s.data.askTrack=nil end)
   end
  end
  for i,r in ipairs(T.routes) do
   add(r[1].." / "..r[3],function()
    return T.tip(s,w,s.id,i,{scene=r[2],available=true,finished=false})
   end)
  end
  for _,n in ipairs({0,1,10,20,30,40,50,60}) do
   add("Aisha / "..n.." CDs",function()
    return T.music(s,w,s.id,{confirmed=true,informed=true,count=n})
   end)
  end
  for _,r in ipairs(T.tracks) do
   add(r[2].." / "..r[3],function()
    return T.music(s,w,s.id,{confirmed=true,informed=true,file=r[1],source=r[2],owned=true})
   end)
  end
 end
 build()
 return page
end
return T
