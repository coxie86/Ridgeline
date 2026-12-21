extends Node2D

const WEATHER=["Clear","Overcast","Rain","Snow","Mist"]
const TIMES=["Dawn","Day","Dusk","Night"]
# Sun altitude, compass angle, direct colour/strength, sky fill and horizon.
const LIGHT=[
 [-18,66,"ffb576",1.16,"b3bfde",.88,"e6b89e"],
 [-49,-33,"ffe6c2",1.07,"cddded",1.15,"b7cbd4"],
 [-13,-112,"ff884d",1.32,"b5a3c7",.77,"cf8272"],
 [-34,128,"8fbaff",.64,"98afe5",.79,"334869"]]
var weather=0
var hour=1
var elapsed=0.0
var drops=[]
var camera:Camera3D

func configure(cam,sun,w,t):
 camera=cam
 weather=w
 hour=t
 var env=cam.environment
 var key=LIGHT[t]
 var cloud=[0.0,.8,.92,.73,.59][w]
 sun.rotation_degrees=Vector3(key[0],key[1],0)
 sun.light_color=Color(key[2]).lerp(Color("dceaff"),cloud*.47)
 sun.light_energy=key[3]*(1-.71*cloud)
 sun.shadow_opacity=1-.58*cloud
 env.ambient_light_color=Color(key[4]).lerp(Color("94acbd"),cloud*.43)
 env.ambient_light_energy=key[5]*(1+.13*cloud)
 env.adjustment_saturation=.84-cloud*.2
 env.fog_enabled=w!=0 or t!=1
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_light_color=Color(key[6]).lerp(Color("93a9b6"),cloud*.54)
 env.fog_light_energy=[.81,1.0,.68,.25][t]
 env.fog_density=[.12,.19,.29,.35,.53][w]
 env.fog_depth_curve=1.35
 env.background_color=env.fog_light_color*env.fog_light_energy
 drops.clear()
 queue_redraw()
 if w in [2,3]:
  var rng=RandomNumberGenerator.new()
  rng.seed=9347
  for i in (480 if w==2 else 270):
   drops.append(Vector3(rng.randf(),rng.randf(),rng.randf()))
 advance(0)

func advance(dt):
 elapsed+=dt
 # Orthographic zoom moves the camera. Keep haze relative to the focus plane.
 var env=camera.environment
 var distance=clampf(camera.size*1.6,36,540)
 env.fog_depth_begin=maxf(.1,distance-camera.size*.76)
 env.fog_depth_end=distance+camera.size*.65
 if not drops.is_empty():queue_redraw()

func _draw():
 var rain=weather==2
 for d in drops:
  var z=d.z
  var speed=(.66+z*.62) if rain else (.055+z*.095)
  var cycle=d.y+elapsed*speed
  var x=d.x*1360+elapsed*speed*132
  if not rain:x+=sin(elapsed*1.5+d.y*90)*17
  var p=Vector2(fposmod(x,1360),fposmod(cycle,1)*820-10)
  if rain:
   draw_line(p,p+Vector2(2,12)*(z+.54),Color(.76,.86,1,.14+.23*z),1.0)
   if z<.22:
    var life=fposmod(cycle*3,1)
    draw_arc(Vector2(d.x*1360,d.y*800),1+life*4,0,TAU,8,Color(.86,.93,1,.29*(1-life)))
  else:
   draw_circle(p,.74+z*1.64,Color(.94,.97,1,.36+.53*z),true,-1,true)
