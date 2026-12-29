-- Map Hybrid preferences are independent of the other two HUD designs.
local rows={}
local function slider(key,label,value,lo,hi,step,help)
 rows[#rows+1]={key='map_'..key,label=label,default=value,min=lo,max=hi,step=step,help=help}
end
slider('x','Map horizontal',44,24,430,2,'Moves the connected map, bars, tribal border and respect together.')
slider('y','Map vertical',486,330,550,2,'Moves the connected map group. Its bounds leave room for the portraits below.')
slider('scale','Map size',100,70,125,5,'Scales the complete map group while keeping its bars attached.')
slider('interior_zoom','Interior map zoom',100,50,200,5,'Fine adjustment of how close the map sits inside buildings and on multiplayer maps. The map already fits itself to each interior.')
slider('respect_gap','Respect spacing',24,20,36,1,'Spacing between the black tribal border and respect track.')
slider('respect_glow','Respect whiteout intensity',100,0,150,5,'Soft glow and whiteout inside the respect fill as it resets. Zero disables the light effect.')
slider('route_width','GPS line width',3,2,5,.5,'Continuous road navigation: deep Saints purple for custom waypoints, taxi yellow for missions.')
slider('cash_x','Cash horizontal',1236,1030,1240,2,'Right edge of the cash counter, bounded to the right side.')
slider('cash_y','Cash vertical',26,22,140,2,'Cash height. Ammo automatically fits below this and active notoriety.')
slider('cash_scale','Cash size',100,80,130,5,'Compacta Bold cash size, including its outline and shadow.')
slider('heat_x','Notoriety horizontal',0,-150,0,2,'Moves faction symbols relative to the cash right edge.')
slider('heat_y','Notoriety vertical',0,0,70,2,'Adds space below cash for faction symbols.')
slider('heat_scale','Notoriety size',100,80,125,5,'Size and spacing of the faction symbols.')
slider('heat_glow','Notoriety glow',100,0,150,5,'Strength of level transitions and the restrained full-notoriety outline.')
slider('ammo_x','Ammo horizontal',0,-150,0,2,'Ammo right edge relative to cash. Loaded and reserve counts stay aligned.')
slider('ammo_y','Ammo vertical',0,0,70,2,'Spacing below cash or active notoriety. No heat leaves the counters directly under cash.')
slider('ammo_scale','Ammo size',100,80,130,5,'Size of the loaded and reserve Compacta Light counts.')
slider('weapon_x','Weapon horizontal',0,-120,0,2,'Weapon position relative to the ammo block.')
slider('weapon_y','Weapon vertical',0,0,80,2,'Spacing beneath ammo; melee remains centred in the same weapon slot.')
slider('weapon_scale','Weapon size',100,75,140,5,'Scales the original weapon sprite without changing its proportions.')
rows[#rows+1]={key='map_homies',label='Homie placement',default=1,min=1,max=3,step=1,choices={'Lower right','Right of map: rows of three','Under map: horizontal'},help='Native portraits and health meters, with up to twelve slots aligned to the chosen area.'}
slider('homies_x','Homies horizontal',0,-100,100,2,'Fine adjustment within the selected portrait area.')
slider('homies_y','Homies vertical',0,-100,100,2,'Fine adjustment within the selected portrait area.')
slider('homies_scale','Homies size',100,75,125,5,'Portrait size. Long horizontal parties scale to fit the map width.')
slider('wheel_x','Wheel horizontal',640,480,710,2,'Moves the wheel and its consumables together within the screen.')
slider('wheel_y','Wheel vertical',360,240,460,2,'Wheel centre height; native selection and controls stay unchanged.')
slider('wheel_scale','Wheel size',100,75,120,5,'Uniform wheel scale, preserving its rigid depth animation.')
slider('wheel_glow','Wheel highlight',100,0,150,5,'Brightness of the gradient-white hover glow.')
return rows
