extends RefCounted

# Keep the whole landscape within the compatibility renderer's local light budget.
const LAMPS={"FLK":Vector3(2.47,1,.69),"LT":Vector3(1.94,1.02,.91),"HT":Vector3(1.94,1.02,.91),"RKT":Vector3(2.47,1,.69),"ART":Vector3(3.05,1.19,.83),"IFV":Vector3(2.44,1.14,.86)}
var spots=[]
var bursts=[]
var lens=BoxMesh.new()

func setup(g):
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("fff4ce")
 lens.size=Vector3(.08,.12,.235)
 lens.material=mat
 for i in 5:
  var light=SpotLight3D.new()
  light.light_color=Color("ffe8ba")
  light.spot_range=18
  light.spot_angle=27
  light.spot_attenuation=.54
  light.spot_angle_attenuation=1.65
  light.hide()
  g.add_child(light)
  spots.append(light)
 for i in 3:
  var light=OmniLight3D.new()
  light.omni_attenuation=1.18
  light.hide()
  g.add_child(light)
  bursts.append(light)

func update(g):
 var hour=g.conditions.hour
 var power=[1.8,0.0,2.5,4.6][hour]
 if g.conditions.weather in [2,4]:power=maxf(1.6,power)
 var near=[]
 for u in g.sim.army:
  if not LAMPS.has(u.k) or not g.actors.has(u.id):continue
  var actor=g.actors[u.id]
  var lit=power>0 and actor.visible and u.hp>0 and (not g.fog or not u.side or u.seen)
  if lit and not actor.has_node("Lenses"):
   var pair=Node3D.new()
   pair.name="Lenses"
   actor.add_child(pair)
   for side in [-1,1]:
    var lamp=MeshInstance3D.new()
    lamp.mesh=lens
    lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lamp.position=LAMPS[u.k]*Vector3(1,1,side)
    pair.add_child(lamp)
  if actor.has_node("Lenses"):actor.get_node("Lenses").visible=lit
  if lit:
   var d=g.cam.unproject_position(actor.position).distance_squared_to(Vector2(680,400))
   if d<1050000:near.append([d,u.k,actor])
 near.sort_custom(func(a,b):return a[0]<b[0])
 for i in spots.size():
  var light=spots[i]
  light.visible=i<near.size()
  if not light.visible:continue
  var actor=near[i][2]
  var anchor=LAMPS[near[i][1]]
  light.position=actor.to_global(Vector3(anchor.x+.16,anchor.y,0))
  light.look_at(light.position+actor.basis.x.normalized()-Vector3.UP*.19)
  light.light_energy=power*9
 var n=0
 for j in range(g.effects.size()-1,-1,-1):
  var hit=g.effects[j]
  var age=g.sim.clock-hit[1]
  var big=hit.size()>2 and hit[2]
  var life=.62 if big else .36
  if age<0 or age>=life:continue
  var pos=g.world(hit[0],(hit[4] if hit.size()>4 else g.sim.Air.HEIGHT) if hit.size()>3 and hit[3] else 2.25 if big else 1.3)
  if not Rect2(-280,-280,1920,1360).has_point(g.cam.unproject_position(pos)):continue
  var light=bursts[n]
  light.visible=true
  light.position=pos
  light.omni_range=21 if big else 11
  light.light_color=Color("fff2b6").lerp(Color("ff5417"),smoothstep(0,.58,age/life))
  light.light_energy=(33.0 if big else 20.0)*pow(1-age/life,2)
  n+=1
  if n==bursts.size():break
 for i in range(n,bursts.size()):bursts[i].hide()
