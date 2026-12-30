extends RefCounted
# Analytic shore and flat navigable water. No map-sized navigation grid.
const EXTENT=Vector2(4000,4000)
const NODES=[[-690,-120],[0,0],[690,120],[-645,110],[645,-110]]
const NAMES=["West ridge","Shipping lane","East ridge","West beach","East beach"]
const PLANTS=[[-772,-58],[772,58],[-780,95],[780,-95],[-2100,3100],[2100,-3100]]
const FACILITIES=[[-890,-245],[890,-245],[-890,245],[890,245]]
const GATES=[0,0,2,2,0,2,0,0,2,2]
const SHEDS=[]
const ROADS=[[[-700,-300],[-700,300]],[[700,-300],[700,300]]]
var lots=[]
var frontage={}
var roads={}
var rubble={}
var shelter={}
static func pos(a):return Vector2(a[0],a[1])
static func coast(z):
 var t=maxf(absf(z)-320,0)
 return 620+t*.18+minf(t/1300,1)*(240*sin(z*.0019)+85*sin(z*.005))
static func water(p):return absf(p.x)<coast(p.y)
static func height(_p):return 0.0
static func occluded(_a,_b):return false
static func clear_run(a,b,_vehicle):return a.x*b.x>0 and not water(b)
static func steer(u,g):
 var d=signf(u.p.x)
 var limit=coast(g.y)+1
 if g.x*d<limit:g.x=d*limit
 if absf(u.p.x)<coast(u.p.y)+2 and absf(g.y-u.p.y)>2:g.x=d*(coast(u.p.y)+8)
 return g
static func chart(h,c,k,span=4000):
 var bounds=Vector2.ONE*span
 h.draw_rect(Rect2(c-bounds*k,bounds*2*k),Color("21495e"))
 for d in [-1,1]:
  var edge=PackedVector2Array()
  for z in range(-span,span+1,125):edge.append(c+Vector2(d*coast(z),z)*k)
  var poly=edge.duplicate()
  for z in [span,-span]:poly.append(c+Vector2(d*span,z)*k)
  h.draw_colored_polygon(poly,Color("455940"))
  h.draw_polyline(edge,Color("d4b588"),2)
func _init():
 for d in [-1,1]:
  for z in [-140,-82,-50,54,84,153]:
   var p=Vector2(d*(738+z%9),z)
   lots.append(p)
   frontage[p]=Vector2(-d,0)
  for z in range(-300,301):
   for x in range(697,704):roads[Vector2(x*d,z)]=true

func render(g,k):
 var surface=MeshInstance3D.new()
 surface.mesh=PlaneMesh.new()
 surface.mesh.size=EXTENT*2
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type spatial;
 uniform sampler2D reflection : filter_linear, repeat_disable;
 uniform bool reflecting=false;
 varying vec2 p;
 void vertex(){p=VERTEX.xz;}
 float grain(vec2 v){return fract(sin(dot(v,vec2(17.27,53.77)))*1735.81);}
 void fragment(){
 float t=max(abs(p.y)-320.,0.);
 float shore=abs(p.x)-620.-t*.18-min(t/1300.,1.)*(240.*sin(p.y*.0019)+85.*sin(p.y*.005));
 float n=grain(floor(p*4.));
 float w=sin(p.x*1.7+sin(p.y*.76+TIME)+TIME*1.8)+sin(p.y*3.+p.x*.54-TIME)+n;
 vec3 sea=mix(vec3(.016,.081,.14),vec3(.045,.32,.33),exp(min(shore*.035,0.)))+w*.013;
 if(abs(shore+1.5+w*.52)<.45)sea+=vec3(.39);
 vec3 grass=mix(vec3(.12,.16,.05),vec3(.24,.26,.105),.5+.24*sin(p.y*.12)+.24*sin(p.x*.15+p.y*.05));
 vec3 land=mix(vec3(.57,.46,.28),grass,smoothstep(4.,13.,shore+2.*n))+n*.036;
 if(abs(abs(p.x)-700.)<3.5 && abs(p.y)<300.)land=vec3(abs(abs(p.x)-700.)<.09 && mod(p.y,6.)<3.?.62:.105)+n*.022;
 ALBEDO=shore<0.?sea:land;
 if(reflecting && shore<0.){
  vec2 coord=vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+vec2(w*.0015,(w+n)*.003);
  float fresnel=.13+.32*pow(1.-abs(dot(NORMAL,VIEW)),3.);
  ALBEDO*=1.-fresnel;
  EMISSION=texture(reflection,coord).rgb*fresnel;
 }
 ROUGHNESS=shore<0.?.45:1.;
 }"""
 surface.material_override=mat
 g.add_child(surface)
 g.visuals.ocean(surface,mat)
 var rng=RandomNumberGenerator.new()
 rng.seed=813
 k.tile_span=128
 for d in [-1,1]:
  for i in 4600:
   var z=rng.randf_range(-3900,3900) if i>680 else rng.randf_range(-360,360)
   var x=coast(z)+rng.randf_range(14,4000-coast(z) if i>680 else 300)
   if x<790 and absf(z)<145:continue
   if absf(x-700)<5:continue
   k.plant_origin=Vector2(x*d,z)
   var p=Vector3(x*d,0,z)
   k.part(p+Vector3.UP*1.4,Vector3(.45,3,.45),"574235",2)
   k.part(p+Vector3.UP*3.8,Vector3(3,6,3),"374932" if i%2 else "465637",1)
  for j in 200:
   var z=rng.randf_range(-340,340)
   k.plant_origin=Vector2(d*(coast(z)+rng.randf_range(1,9)),z)
   k.part(Vector3(k.plant_origin.x,.04,z),Vector3(.7,.34,.55),"897f71",3)
 k.plant_origin=null
 k.flush(g.at(Vector2.ZERO))

static func dock(root,k,side):
 root.rotation.y=PI*side
 k.box(0,.32,0,11,.64,9,"746e61")
 for z in [-4,4]:
  k.box(10,.35,z,13,.7,1.3,"928574")
  for x in range(5,17,3):k.box(x,.65,z,.38,1.65,.38,"34373a")
 for i in 3:k.box(-2,1.4,i*2-2,4,1.6,1.8,["925140","566775","be8b43"][i])
 k.box(3,3,-3,1,6,1,"d39538")
 k.box(6,6,-3,10,.55,.65,"e4aa43")
 k.box(10,5,-3,.09,2,.09,"333333")
 k.box(3,4,-2,1.7,1.6,1.5,k.TEAM[side])
 k.flush(root)

const FADE=2.4
const GUN_X=3.8
const BARREL=2.55
static func model(k,u,wreck=false):
 var n=Node3D.new()
 var length=20 if u.k=="CRS" else 15 if u.k=="DDG" else 12 if u.k=="GUN" else 11
 var paint=k.TEAM[u.side]
 k.box(0,.55,0,length,1.25,4,"374651")
 k.box(0,1.21,0,length,.2,3.8,"73858b")
 for d in [-1,1]:
  k.box(0,.96,d*2,length*.84,.28,.08,paint)

 if u.k=="GUN":
  k.box(0,1.95,0,2.9,1.3,2.95,"596b72")
  k.box(0,2.73,0,2.7,.45,2.8,"192f3c")
  k.box(0,3,0,3,.16,3,paint)
  k.box(-.8,3.95,0,.13,2,.13,"adb5b2")
  k.box(-.8,4.82,0,.25,.21,1.6,"bbc7cb")
  for d in [-1,1]:
   k.box(0,1.45,d*1.84,10,.12,.1,"a98a59")
   for j in 4:k.box(-4+j*2.6,1.89,d*1.84,.06,.8,.06,"b0b7b0")
  k.flush(n)
  var mount=Node3D.new()
  mount.name="DeckGun"
  n.add_child(mount)
  k.box(0,0,0,1.64,1.02,1.56,"56626b")
  k.box(0,.47,0,1.12,.18,1.32,paint)
  k.flush(mount)
  var barrel=Node3D.new()
  barrel.name="Barrel"
  mount.add_child(barrel)
  var length_m=BARREL
  k.box(length_m*.5,0,0,length_m,.21,.21,"222c33")
  k.box(length_m-.15,0,0,.3,.3,.3,"465357")
  k.flush(barrel)
 else:
  k.box(-2,2,0,3,2,3.1,"637480")
  k.box(-2,3.15,0,2.7,.61,2.9,"253948")
  k.box(-2,3.6,0,3,.32,3.2,paint)
  if u.k=="LST":
   for d in [-1,1]:k.box(2,1.72,1.85*d,6,.8,.3,"637480")
   k.box(5.45,1.85,0,.25,1.15,3.7,"b18f53")
  else:
   k.box(-1,5,0,.24,4,.24,"909fa5")
   k.box(-1,6,0,.22,.15,2.8,"b2bcc0")
   if u.k=="DDG":
    k.part(Vector3(-1,7,0),Vector3.ONE*1.7,"cedadc",3)
    for j in 6:k.box(2+j%3,2,-.6+floor(j/3.0)*1.2,.8,1.5,.8,"374651")
   else:
    for x in [-7,3,7]:
     k.part(Vector3(x,1.8,0),Vector3(2.5,1.2,2.5),"54636e",2)
 k.flush(n)
 if u.k=="CRS":
  if u.get("rail",false):n.set_meta("rail",true)
  for x in [-7,3,7]:
   var gun=Node3D.new()
   n.add_child(gun)
   gun.position=Vector3(x,2.26,0)
   gun.add_to_group("naval_guns")
   if u.get("rail",false):
    k.box(.62,0,0,1.65,.72,1.1,"253c51")
    for d in [-1,1]:
     k.box(2.45,0,.32*d,2.5,.41,.27,"192934")
     k.box(2.45,.2,.24*d,2.5,.08,.1,"53dcff")
    k.box(1.2,.41,0,.23,.13,1.05,"8de8ff")
   else:
    for z in [-.42,.42]:k.box(1.7,0,z,4,.26,.26,"222e38")
   k.flush(gun)
 if u.k=="LST":
  var deck=Node3D.new()
  deck.name="Cargo"
  n.add_child(deck)
  k.box(2,2,0,4,1.4,2.7,"656949")
  k.box(2,2.72,0,3.7,.12,.5,paint)
  k.flush(deck)
 if wreck:
  var shadow=MeshInstance3D.new()
  shadow.name="Submerged"
  shadow.mesh=PlaneMesh.new()
  shadow.mesh.size=Vector2(length+2,6)
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  shadow.material_override=submerged_material().duplicate()
  n.add_child(shadow)
  if u.k=="LST":n.get_node("Cargo").visible=false
  if u.k=="GUN":n.get_node("DeckGun").position=Vector3(GUN_X,1.9,0)
  return n
 var wake=MeshInstance3D.new()
 wake.name="Wake"
 wake.mesh=ImmediateMesh.new()
 wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 wake.material_override=foam_material()
 wake.set_meta("half",length*.5)
 n.add_child(wake)
 return n

static var foam_shader:ShaderMaterial
static func foam_material():
 if foam_shader:return foam_shader
 foam_shader=ShaderMaterial.new()
 foam_shader.shader=Shader.new()
 foam_shader.shader.code="""shader_type spatial;
 render_mode unshaded, cull_disabled, depth_draw_never;
 varying vec2 water_pos;
 void vertex(){water_pos=VERTEX.xz;}
 float grain(vec2 cell){return fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);}
 void fragment(){
  vec2 q=water_pos*2.4;
  float froth=grain(floor(q))+0.48*grain(floor(q*3.1));
  float streak=0.5+0.5*sin(q.x+sin(q.y*1.7)+froth*2.0);
  ALBEDO=mix(vec3(.13,.51,.57),vec3(.95,.99,1.),smoothstep(.35,1.6,froth+streak*.6));
  ALPHA=COLOR.a*smoothstep(.08,.98,froth+streak*.26);
 }"""
 return foam_shader

# Sampled stern positions stay in world space while the hull turns.
static func draw_wake(a,u,now):
 var wake=a.get_node("Wake")
 wake.visible=a.visible and u.wash.size()>1
 if not wake.visible or wake.get_meta("drawn",-1.0)==now:return
 wake.set_meta("drawn",now)
 var mesh=wake.mesh
 mesh.clear_surfaces()
 wake.transform=a.transform.affine_inverse()
 var half_length=wake.get_meta("half")
 var attached=now-u.wash.back().time<=.16
 # A turbulent propeller wash, two spreading waves and thinner outer crests.
 for band in [0,-1,1,-2,2]:
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for j in range(u.wash.size() if attached else u.wash.size()-1,-1,-1):
   var head=j==u.wash.size()
   var sample=u.wash.back() if head else u.wash[j]
   var age=0.0 if head else clampf((now-sample.time)/FADE,0,1)
   var dir=u.dir if head else sample.dir
   var pos=u.p if head else sample.p
   var churn=sqrt(sample.speed)
   var wave=sin(sample.time*21+band*4)
   var spread=age*churn
   var offset=0.0 if band==0 else signf(band)*(1.65+spread*(8 if abs(band)==1 else 11)+.17*wave)
   var width=(1.35+3*spread if band==0 else (.5 if abs(band)==1 else .21)+spread)*(.85+.18*wave)
   var center=pos-dir*(half_length*(.82 if band==0 else .18))+dir.orthogonal()*offset
   var fade=churn*(1-age)*(1-age)*(.78+.22*sin(sample.time*34+band))
   if not attached and j==u.wash.size()-1:fade=0
   for edge in [-1,1]:
    var p=center+dir.orthogonal()*width*edge
    var alpha=fade*(.38 if band==0 else .95 if signf(band)==edge else .18)
    mesh.surface_set_color(Color(.69,.93,.97,alpha if water(p) else 0.0))
    mesh.surface_add_vertex(Vector3(p.x,.065,p.y))
  mesh.surface_end()

static func pose(a,u,now):
 var speed=u.sail_speed/u.stats.speed
 a.position=Vector3(u.p.x,.08*sin(now*1.4+u.id),u.p.y)
 a.rotation=Vector3(-u.yaw_rate*speed*.15,-u.dir.angle(),speed*.032+.009*sin(now*2.2+u.id))
 draw_wake(a,u,now)
 if u.k=="LST":a.get_node("Cargo").visible=not u.manifest.is_empty()
 if u.k=="GUN":
  var gun=a.get_node("DeckGun")
  var aim=u.deck_gun
  gun.position=Vector3(GUN_X,1.9,0)
  gun.rotation.y=u.dir.angle()-aim.yaw
  var barrel=gun.get_node("Barrel")
  barrel.rotation.z=aim.pitch
  barrel.position.x=-.33*maxf(0,1-(now-aim.fired)*4)
 if u.k=="CRS":
  for gun in a.get_children():
   if gun.is_in_group("naval_guns"):gun.rotation.y=u.dir.angle()-u.bearing

static var submerged:ShaderMaterial
static func submerged_material():
 if submerged:return submerged
 submerged=ShaderMaterial.new()
 submerged.shader=Shader.new()
 submerged.shader.code="""shader_type spatial;
 render_mode unshaded,depth_draw_never;
 uniform float opacity=1.0;
 void fragment(){
  vec2 p=UV-vec2(.5);
  p.y+=.015*sin(p.x*33.+TIME*1.8)+.009*sin(TIME*3.+p.x*72.);
  float beam=.34-smoothstep(.20,.47,p.x)*.34;
  float hull=(1.-smoothstep(beam-.08,beam+.025,abs(p.y)))*(1.-smoothstep(.38,.46,abs(p.x)));
  float deck=1.-smoothstep(.09,.20,length(p+vec2(.11,.06)));
  ALBEDO=mix(vec3(.004,.027,.047),vec3(.035,.17,.185),deck);
  ALPHA=opacity*hull*(.48+.06*sin(p.y*34.+p.x*11.+TIME));
 }"""
 return submerged
