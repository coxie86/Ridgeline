extends RefCounted

const ENERGY={"RAIL":Color("45cdff"),"GAUSS":Color("48ffec"),"PULSE":Color("bc64ff")}
const BLUE=Color("288cff")
const LIFE=.48
var lamps=[]
var patches=[]
var sphere=SphereMesh.new()
var shader=Shader.new()
var last_ray={}

func setup(g):
 # Four local lights share the camera's budget with three explosion lights.
 for i in 4:
  var lamp=OmniLight3D.new()
  lamp.omni_attenuation=.86
  lamp.hide()
  g.add_child(lamp)
  lamps.append(lamp)
 sphere.radius=1
 sphere.height=2
 sphere.radial_segments=48
 sphere.rings=24
 shader.code="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 strike;
uniform float phase;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 float d=distance(normalize(point),strike);
 float wave=.055+.83*sqrt(phase);
 float edge=abs(d-wave);
 float band=1.0-smoothstep(.0,.062,edge);
 float halo=1.0-smoothstep(.0,.21,edge);
 float core=exp(-d*10.0)*(1.0-phase);
 float skin=(1.0-smoothstep(wave,wave+.07,d))*(1.0-smoothstep(.48,.93,d));
 float tail=1.0-smoothstep(.02,.05,abs(d-wave*.63));
 ALBEDO=vec3(.035,.39,1.0)+vec3(.73,.62,.25)*(core+band*.66);
 ALPHA=(core*2.6+band*.81+halo*.34+tail*.36+skin*.26)*(1.0-phase)*(smoothstep(-.08,.03,point.y));
}
"""
 g.sim.intercept.connect(intercept.bind(g))

const RADII={"HT":4.05,"LT":2.75,"ART":3.83,"IFV":3.18,"RKT":3.35}

# Remap the final part of a guided missile trail to the shield surface.
# The simulation retains its original timing, splash radius and damage.
func trail_time(g,r,elapsed):
 if not r.has("lock"):return elapsed
 var u=r.lock
 if not u.get("shield",false) or u.charge<=0 or (g.fog and u.side and not u.seen):return elapsed
 var reach=RADII.get(u.k,3.0)
 var span=r.origin.distance_to(r.impact)
 return elapsed*maxf(.01,1-reach/maxf(.01,span))

func intercept(u,source,gun,full,g):
 if g.fog and u.side and not u.seen:return
 var radius=RADII.get(u.k,3.0)
 var center=g.world(u.p,.38)
 var direction=Vector3.UP
 var delay=0.0
 var direct=not source.has("radius")
 if direct:
  direction=center.direction_to(g.world(source.p,1.55))
  if last_ray.get("source",-2)==source.get("id",-1) and last_ray.time==g.sim.clock and last_ray.target==u.p:
   for ray in last_ray.get("volley",[[last_ray.flash,last_ray.beam]]):
    var f=ray[0]
    delay=.14 if gun=="PULSE" else .13 if f.gun=="MINI" else 0.0
    var delta=center-f.p
    var along=delta.dot(f.dir)
    var cross_sq=delta.length_squared()-along*along
    if along>radius and cross_sq<radius*radius:
     var contact=f.p+f.dir*(along-sqrt(radius*radius-cross_sq))
     direction=center.direction_to(contact)
     if full:f.end=contact
     var beam=ray[1]
     if is_instance_valid(beam):
      beam.position=f.p.lerp(f.end,.5)
      beam.mesh.size.z=f.p.distance_to(f.end)
 else:
  # A nearby blast pushes into the facing side. Direct impacts use the
  # approaching tangent of the projectile's arc, including overhead fire.
  if source.p.distance_to(u.p)>radius:
   direction=center.direction_to(g.world(source.p,1.3))
  elif source.has("origin"):
   var arrival=trail_time(g,source,source.flight) if source.has("lock") else 0.0
   if arrival>0:
    direction=center.direction_to(g.sim.flight_position(source,arrival))
   else:
    direction=(source.origin-source.impact+Vector3.UP*4*source.lift).normalized()
 direction.y=maxf(.11,direction.y)
 direction=direction.normalized()
 if patches.size()>=16:patches.pop_front().node.queue_free()
 var node=MeshInstance3D.new()
 node.mesh=sphere
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=shader
 mat.set_shader_parameter("strike",direction)
 mat.set_shader_parameter("phase",.001)
 node.material_override=mat
 node.scale=Vector3.ONE*radius
 node.position=center
 node.visible=delay==0
 g.add_child(node)
 patches.append({"node":node,"time":g.sim.clock+delay,"offset":direction*radius,"unit":u})

func illuminate(g,index,pos,tint,energy,reach):
 if not Rect2(-140,-140,1640,1080).has_point(g.cam.unproject_position(pos)):return index
 var lamp=lamps[index]
 lamp.position=pos
 lamp.light_color=tint
 lamp.light_energy=energy
 lamp.omni_range=reach
 lamp.show()
 return index+1

func update(g):
 var n=0
 var now=g.sim.clock
 for i in range(patches.size()-1,-1,-1):
  var hit=patches[i]
  var age=now-hit.time
  var u=hit.unit
  if age>=LIFE or (g.fog and u.side and not u.seen):
   hit.node.queue_free()
   patches.remove_at(i)
   continue
  if age<0:continue
  hit.node.show()
  hit.node.position=g.world(u.p,.38)
  hit.node.material_override.set_shader_parameter("phase",maxf(.001,age/LIFE))
  if n<2 and age<.32:
   n=illuminate(g,n,hit.node.position+hit.offset,BLUE,14*pow(1-age/.32,2),7)
 var flashes=g.motion.flashes
 for i in range(flashes.size()-1,-1,-1):
  if n>=lamps.size():break
  var f=flashes[i]
  var age=now-f.time
  var energy=ENERGY.has(f.gun)
  var heavy=f.gun in ["HT","LT","ART","MTR","AT","IFV","RAIL"]
  var life=.22 if energy else .17 if heavy else .115
  if age<0 or age>=life:continue
  var power=10 if energy else 8 if heavy else 3.8
  n=illuminate(g,n,f.p+f.dir*.25,ENERGY.get(f.gun,Color("ffac54")),power*pow(1-age/life,1.6),8 if heavy else 5)
  if energy and n<lamps.size():
   n=illuminate(g,n,f.p.lerp(f.end,minf(1,age/.16) if f.gun=="PULSE" else 1.0),ENERGY[f.gun],5*(1-age/life),5)
 for i in range(n,lamps.size()):lamps[i].hide()
