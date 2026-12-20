extends RefCounted

# One rolling batch for both wheels and tracks. Only visible travel leaves marks.
const LIMIT=2400
var marks=MultiMesh.new()
var stamps=[]
var next=0
var flashes=[]
var dust=[]
var last=0.0
var dt=0.0

func setup(game):
 setup_contacts(game)
 var mesh=BoxMesh.new()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mesh.material=mat
 marks.transform_format=MultiMesh.TRANSFORM_3D
 marks.use_colors=true
 marks.mesh=mesh
 marks.instance_count=LIMIT
 marks.visible_instance_count=0
 var batch=MultiMeshInstance3D.new()
 batch.multimesh=marks
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 game.add_child(batch)

func tick(game):
 contact_count=0
 var now=game.sim.clock
 dt=maxf(0,now-last)
 last=now
 flashes=flashes.filter(func(f):return now-f.time<1.05)
 dust=dust.filter(func(f):return now-f.time<1.5)
 while stamps.size() and stamps.front().time<now-16:
  var old=stamps.pop_front()
  marks.set_instance_color(old.index,Color.TRANSPARENT)
 for r in game.sim.rounds:
  if r.k in ["FRAG","SMOKE"] or r.time>now or r.get("lit",false):continue
  r.lit=true
  if game.fog and r.side and not game.sim.visible_at(r.start):continue
  flash(r.origin,r.impact,r.k)
  game.audio.play(r.k,game.focus.distance_to(r.origin))

func flash(start,end,gun,stamp=last):
 flashes.append({"p":start,"dir":start.direction_to(end),"time":stamp,"gun":gun})
 if flashes.size()>128:flashes.pop_front()

func trail(game,node,p,wide,spread):
 if not node.visible or (not game.sim.ash and abs(p.x)<5):
  if node.has_meta("print_pos"):node.remove_meta("print_pos")
  return
 var prev=node.get_meta("print_pos",p)
 if not node.has_meta("print_pos") or prev.distance_to(p)>6:
  node.set_meta("print_pos",p)
  return
 var distance=prev.distance_to(p)
 if distance<.46:return
 var dir=prev.direction_to(p)
 node.set_meta("print_pos",p)
 var rear=p-dir*1.25
 for signum in [-1,1]:
  var point=rear+dir.orthogonal()*spread*signum
  var mid=point-dir*distance*.5
  var incline=atan2(game.ground_level(point)-game.ground_level(point-dir*distance),distance)
  var basis=Basis(Vector3.UP,-dir.angle())*Basis(Vector3.BACK,incline)
  var size=Vector3(distance*(.85 if wide else 1.03),.033,.39 if wide else .17)
  var pos=Vector3(mid.x,game.ground_level(mid)+.028,mid.y)
  marks.set_instance_transform(next,Transform3D(basis*Basis.from_scale(size),pos))
  marks.set_instance_color(next,Color(.058,.04,.026,.52))
  marks.visible_instance_count=mini(LIMIT,maxi(marks.visible_instance_count,next+1))
  if stamps.size()==LIMIT:stamps.pop_front()
  stamps.append({"time":last,"index":next})
  next=(next+1)%LIMIT
 if dust.size()<180:dust.append({"p":rear,"time":last})

func pose(game,u,a):
 var old=Vector2(a.position.x,a.position.z)
 var fresh=not a.has_meta("posed") or old.distance_to(u.p)>7
 var travel=u.p-old
 var heading=u.dir.angle()
 a.set_meta("posed",true)
 a.position=Vector3(u.p.x,game.ground_level(u.p),u.p.y)
 if u.tank:
  if fresh or u.k in ["LT","HT"]:a.rotation.y=-heading
  elif travel.length_squared()>.00001 or u.k=="RKT":
   var yaw=travel.angle() if travel.length_squared()>.00001 else heading
   a.rotation.y=rotate_toward(a.rotation.y,-yaw,dt*2.65)
  var forward=Vector2.from_angle(-a.rotation.y)
  var slope=game.ground_level(u.p+forward)-game.ground_level(u.p-forward)
  a.rotation.z=atan(slope*.5)
  if a.has_node("RoofMG"):a.get_node("RoofMG").rotation.y=-u.mg_angle-a.rotation.y
  if a.has_node("Turret"):
   var turret=a.get_node("Turret")
   turret.rotation.y=-u.bearing-a.rotation.y
   var kick=maxf(0,1-(last-u.fired)/.25)
   turret.position=-turret.transform.basis.x*.18*kick
  if a.visible:contact(game,u.p,forward,5.3*a.scale.x,3.2*a.scale.x)
  trail(game,a,u.p,u.k!="RKT",.88*a.scale.x)
  return
 var count=ceili(u.hp*u.stats.troops/100)
 var close=game.cam.size<115
 var span=.74 if u.covered else (1.07 if u.moving else 1.29)
 for i in a.get_child_count():
  var man=a.get_child(i)
  var reset=fresh or not man.visible
  man.visible=i<count
  if not man.visible or not a.visible:continue
  if dt==0 and not reset:
   contact(game,u.p+Vector2(man.position.x,man.position.z),Vector2.RIGHT,1.18,1.07)
   continue
  var seed=u.id*1.19+i*2.39
  var row=floori(i/3.0)
  var offset=Vector2(.62-row+.24*cos(seed),(i%3-1)+.23*sin(seed))*span
  if count<=2:offset=Vector2(.18*cos(seed),i-(count-1)*.5)
  if u.patient!=null:offset=Vector2(.61 if i<2 else -1.06,.68 if i%2 else -.68)
  if u.moving and u.patient==null:offset.x-=abs(offset.y)*.42
  var goal=u.p+offset.rotated(heading)
  if not game.sim.passable(goal):goal=u.p
  var from=old+Vector2(man.position.x,man.position.z)
  var pace=u.stats.speed*(1.14+.12*sin(seed))+.67*from.distance_to(goal)
  var point=goal if reset else from.move_toward(goal,dt*pace)
  if not game.sim.passable(point):point=goal
  var stride=0.0 if reset else from.distance_to(point)
  var phase=man.get_meta("phase",seed)+stride*4.7
  man.set_meta("phase",phase)
  var walking=stride>.001
  var face=from.angle_to_point(point) if walking and u.focus==null else heading+.09*cos(seed)
  man.rotation.y=-face if reset else rotate_toward(man.rotation.y,-face,dt*8)
  var swing=sin(phase)*.52 if walking and close else 0.0
  var ready=0.0
  if u.k=="MG":
   ready=1.0 if u.deployed else u.pack/1.25 if u.pack>0 else clampf(u.still/(.8 if u.covered else 2.2),0,1)
  var crouch=1.0 if u.covered or u.dig>=4 or u.sup>=55 or u.task=="Stabilise" else ready
  if walking:crouch*=.26
  var stance=move_toward(man.get_meta("stance",crouch),crouch,dt*3)
  man.set_meta("stance",stance)
  var recoil=maxf(0,1-(last-u.fired)/.16)
  var flinch=maxf(0,1-(last-man.get_meta("struck",-10.0))/.36)
  var drop=stance*.33+.092*abs(swing)+.11*flinch
  for j in 2:
   var leg=man.get_child(j)
   var step_angle=swing*(1 if j==0 else -1)
   var bend=stance*(1.27 if j==0 else -.14)
   leg.position.y=.8-drop
   leg.rotation.z=step_angle+bend+.11
   leg.get_node("Shin").rotation.z=-.18-maxf(0,step_angle)*1.36-stance*(1.67 if j==0 else 1.2)
  var torso=man.get_node("Body")
  torso.position.y=.8-drop+.009*sin(last*3+seed)
  torso.rotation.z=(-.16 if walking else -.055)-.125*stance+.107*recoil-.31*flinch
  torso.rotation.x=.04*swing+.14*flinch
  man.position=Vector3(point.x-u.p.x,game.ground_level(point)-a.position.y,point.y-u.p.y)
  if u.k=="MG" and i==0:
   var gun=man.get_node("Gun")
   gun.position.y=-drop
   gun.rotation.z=.48*(1-ready)
   gun.get_node("Stand").scale.y=1-drop/1.23
   gun.get_node("Stand").position.y=drop
   gun.get_node("Stand").visible=ready>.8
  contact(game,point,Vector2.RIGHT,1.18,1.07)

# Soft contact under feet and chassis complements the sun's long shadows.
var contacts=MultiMesh.new()
var contact_count=0
func setup_contacts(game):
 var texture=GradientTexture2D.new()
 texture.gradient=Gradient.new()
 texture.gradient.colors=PackedColorArray([Color(0.04,0.035,0.03,.58),Color(0.04,0.035,0.03,0)])
 texture.fill=GradientTexture2D.FILL_RADIAL
 texture.fill_from=Vector2(.5,.5)
 texture.fill_to=Vector2(1,.5)
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 var mat=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_texture=texture
 plane.material=mat
 contacts.transform_format=MultiMesh.TRANSFORM_3D
 contacts.mesh=plane
 contacts.instance_count=2400
 contacts.visible_instance_count=0
 var batch=MultiMeshInstance3D.new()
 batch.multimesh=contacts
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 game.add_child(batch)

func contact(game,p,axis,length,width):
 if contact_count>=contacts.instance_count or game.cam.size>150:return
 var across=axis.orthogonal()
 var along_y=game.ground_level(p+axis*.45)-game.ground_level(p-axis*.45)
 var cross_y=game.ground_level(p+across*.45)-game.ground_level(p-across*.45)
 var basis=Basis(Vector3(axis.x,along_y/.9,axis.y)*length,Vector3.UP,Vector3(across.x,cross_y/.9,across.y)*width)
 contacts.set_instance_transform(contact_count,Transform3D(basis,Vector3(p.x,game.ground_level(p)+.045,p.y)))
 contact_count+=1
