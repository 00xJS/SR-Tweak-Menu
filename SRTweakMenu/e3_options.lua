local rows={}
local function slider(key,label,default,min,max,step,help)
 rows[#rows+1]={key='e3_'..key,label=label,default=default,min=min,max=max,step=step,help=help}
end
slider('x','Upper HUD horizontal',1060,830,1080,2,'Moves health, weapon and the three bars together. Homies remain beside the weapon.')
slider('y','Upper HUD vertical',24,16,260,2,'Moves the complete upper-right cluster.')
slider('scale','Upper HUD size',100,75,125,5,'Uniform scale for the upper-right cluster and follower display.')
slider('map_x','Radar horizontal',126,100,450,2,'Moves the native circular radar and its chrome frame together.')
slider('map_y','Radar vertical',590,430,620,2,'Radar centre height. Native markers and routes stay connected.')
slider('map_size','Radar size',168,128,208,4,'Diameter of the circular native radar.')
slider('wheel_x','Wheel horizontal',1000,860,1060,2,'Moves the chrome wheel and its consumables together.')
slider('wheel_y','Wheel vertical',360,220,480,2,'Moves the wheel centre vertically.')
slider('wheel_scale','Wheel size',100,75,120,5,'Uniform size of the eight stock weapon slots.')
slider('spin','Weapon ring spin',480,200,900,20,'Duration of the chrome ring animation after a committed weapon change. Wheel hover does not trigger it.')
return rows
