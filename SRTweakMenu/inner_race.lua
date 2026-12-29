-- Offline only. No native actions. Caller must supply verified identities, seat and race state.
local R={}
local function valid(w)
 return w.enabled==true and w.single==true and w.replay==false and w.eligible==true and w.loading==false
  and w.ready==true and w.actor and w.car and w.session and w.attempt and w.race=="lc_racing01"
end
function R.offer(w,roll)
 if not valid(w) or w.phase~="free" or w.tipAccepted~=true or w.safeSeat~=true or w.unique~=true
  or type(roll)~="number" or not (roll>=0 and roll<.35) then return end
 return {phase="offer",session=w.session,attempt=w.attempt,actor=w.actor,car=w.car,left=120}
end
function R.step(r,w,dt,roll)
 if not r or r.phase=="closed" then return end
 local function stop(reason) r.phase="closed";r.reason=reason;return reason end
 if not valid(w) or r.session~=w.session or r.attempt~=w.attempt or w.actor~=r.actor or w.car~=r.car
  or w.cancel or type(dt)~="number" or not (dt>=0 and dt<=5) then return stop("cancel") end
 if w.paused then return end
 r.left=r.left-dt
 if r.left<=0 then return stop("timeout") end
 if r.phase=="offer" then
  if w.phase~="free" or w.unique~=true or w.safeSeat~=true then return stop("cancel") end
  if w.accepted==true then r.phase="boarding";r.left=30;return "seat_request" end
 elseif r.phase=="boarding" then
  if w.phase=="free" then return end
  if w.phase~="race" or w.seated~=r.actor or w.driver~=true then return stop("cancel") end
  r.phase="racing";r.left=900;return "started"
 elseif r.phase=="racing" then
  if w.seated~=r.actor or w.driver~=true then return stop("cancel") end
  if w.phase=="race" then return end
  if w.phase~="free" or w.finished~=true then return stop("cancel") end
  if w.destinationVerified==true and type(roll)=="number" and roll>=0 and roll<.5 then
   r.phase="returning";r.left=300;return "dropoff"
  end
  r.phase="leaving";r.left=20;return "exit_request"
 elseif r.phase=="returning" then
  if w.phase~="free" or w.destinationVerified~=true or w.driver~=true or w.seated~=r.actor then return stop("cancel") end
  if w.arrived==true and w.stopped==true then return stop("farewell") end
 elseif r.phase=="leaving" then
  if w.phase~="free" then return stop("cancel") end
  if w.exited==r.actor and not w.seated then return stop("text") end
 end
end
return R
