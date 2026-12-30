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
var crowded=false
var pose_frame=0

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
 prepare_feet(game)
 pose_frame+=1
 crowded=game.sim.city and cells.size()>300
 var now=game.sim.clock
 dt=maxf(0,now-last)
 last=now
 flashes=flashes.filter(func(f):return now-f.time<1.4)
 dust=dust.filter(func(f):return now-f.time<1.5)
 while stamps.size() and stamps.front().time<now-16:
  var old=stamps.pop_front()
  marks.set_instance_color(old.index,Color.TRANSPARENT)
 for r in game.sim.rounds:
  if r.k in ["FRAG","SMOKE"] or r.time>now or r.get("lit",false):continue
  r.lit=true
  if game.fog and r.side and not game.sim.visible_at(r.start):continue
  flash(r.origin,r.impact+Vector3.UP*(4*r.lift),r.k)
  game.audio.play(r.k,game.focus.distance_to(r.origin))

func flash(start,end,gun,stamp=last):
 flashes.append({"p":start,"end":end,"dir":start.direction_to(end),"time":stamp,"gun":gun})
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

# One-metre buckets retain both pending and completed footsteps this frame.
var cells={}
var chassis=[]
func reserve(key,p):
 var cell=Vector2i(p.floor())
 if not cells.has(cell):cells[cell]={}
 cells[cell][key]=p

func prepare_feet(game):
 cells.clear()
 chassis.clear()
 for u in game.sim.army:
  if u.air or u.hp<=0 or (u.side and (u.get("cloaked",false) or (game.fog and not u.seen))):continue
  if u.tank:
   chassis.append([u.p,u.dir,2.05 if u.k=="HT" else 1.52])
   continue
  var a=game.actors.get(u.id)
  if not a or not a.has_meta("posed"):continue
  for man in a.get_children():
   if man.visible:
    var p=a.position+man.position
    reserve(man,Vector2(p.x,p.z))

func clear_step(sim,point,origin):
 if not sim.passable(point):return false
 for hull in chassis:
  var d=point-hull[0]
  if d.length_squared()>14:continue
  var prev=origin-hull[0]
  var dist=Vector2(maxf(0,absf(d.dot(hull[1]))-.99),d.cross(hull[1])).length()
  if dist<hull[2] and dist<=Vector2(maxf(0,absf(prev.dot(hull[1]))-.99),prev.cross(hull[1])).length():return false
 var base=Vector2i(point.floor())
 for x in range(-1,2):
  for y in range(-1,2):
   var bucket=cells.get(base+Vector2i(x,y))
   if bucket==null:continue
   for other in bucket.values():
    var d=point.distance_squared_to(other)
    if d<.4356 and d<=origin.distance_squared_to(other):return false
 return true

func footstep(sim,man,origin,goal,speed,reset):
 var cell=Vector2i(origin.floor())
 if cells.has(cell):cells[cell].erase(man)
 var point=origin
 if reset:
  point=goal
  for i in 44:
   var candidate=goal+Vector2.from_angle(i*2.4)*sqrt(i)*.44
   if clear_step(sim,candidate,candidate):
    point=candidate
    break
  man.set_meta("velocity",Vector2.ZERO)
 else:
  var velocity=man.get_meta("velocity",Vector2.ZERO)
  var steps=maxi(1,ceili(dt/.05-.00001))
  var h=dt/steps
  for j in steps:
   var delta=goal-point
   var remaining=delta.length()
   if remaining<.085:
    velocity=Vector2.ZERO
    break
   var wanted=delta.normalized()*minf(speed,remaining*6)
   velocity=velocity.move_toward(wanted,h*speed*5)
   var advance=velocity.limit_length(speed).limit_length(remaining/h)*h
   var best=0.0
   var chosen=Vector2.ZERO
   for angle in [0.0,.68,-.68,1.22,-1.22]:
    var candidate=advance.rotated(angle)
    if not clear_step(sim,point+candidate,point):continue
    var score=candidate.dot(delta.normalized())+.24*candidate.dot(velocity.normalized())
    if score>best:
     best=score
     chosen=candidate
    if angle==0.0 and score>0:break
   if chosen.is_zero_approx():
    velocity=Vector2.ZERO
    break
   point+=chosen
   velocity=chosen/h
  man.set_meta("velocity",velocity)
 reserve(man,point)
 return point

func setup_fraction(u):
 if u.deployed:return 1.0
 if u.pack>0:return clampf(u.pack/1.25,0,1)
 if u.moving or (u.k=="MTR" and not u.task.begins_with("Set ")):return 0.0
 return clampf(u.still/(.8 if u.covered else 2.2),0,1)

func pose(game,u,a):
 var old=Vector2(a.position.x,a.position.z)
 var fresh=not a.has_meta("posed") or old.distance_to(u.p)>7
 var travel=u.p-old
 var heading=u.dir.angle()
 a.set_meta("posed",true)
 a.position=Vector3(u.p.x,game.ground_level(u.p),u.p.y)
 if u.air:
  a.position.y=game.sim.surface(u.p)+u.altitude
  a.basis=game.sim.Air.frame(u)
  if u.k=="JET":return
  if u.k=="HKD":
   for d in [-1,1]:a.get_node("Fan"+str(d)).rotation.y=game.age*74*d
   track_gun(game,u,a,"RoofMG",u.bearing,"gun")
   if a.visible:contact(game,u.p,u.dir,2.7,4.2)
   return
  if u.k=="TH":
   var crew=game.sim.Air.crew(u)
   for i in 2:
    a.get_node("Crew"+str(i)).visible=crew==2 or (crew==1 and u.door==i)
    var mount=a.get_node("Door"+str(i))
    var tube=mount.get_node("Barrel")
    if u.doors[i]!=null:
     aim_gun(mount,game.target_height(u.doors[i]),true)
     tube.get_node("Slide").rotation.x=game.sim.clock*32
    else:
     mount.rotation.y=rotate_toward(mount.rotation.y,(1-2*i)*PI/2,dt*5)
     tube.rotation.z=move_toward(tube.rotation.z,0,dt*4)
  else:
   var gun=a.get_node("RoofMG")
   if u.gun_target!=null:aim_gun(gun,game.target_height(u.gun_target),true)
   else:
    gun.rotation.y=rotate_toward(gun.rotation.y,0,dt*4)
    gun.get_node("Barrel").rotation.z=move_toward(gun.get_node("Barrel").rotation.z,0,dt*4)
  a.get_node("Rotor").rotation.y=game.age*42
  a.get_node("Tail").rotation=Vector3(PI/2,0,game.age*97)
  if a.visible:contact(game,u.p,u.dir,5.4,2.7)
  return
 if u.tank:
  if fresh or u.k in ["LT","HT","UGV"]:a.rotation.y=-heading
  elif travel.length_squared()>.00001 or u.k=="RKT":
   var yaw=travel.angle() if travel.length_squared()>.00001 else heading
   a.rotation.y=rotate_toward(a.rotation.y,-yaw,dt*2.65)
  var forward=Vector2.from_angle(-a.rotation.y)
  var slope=game.ground_level(u.p+forward)-game.ground_level(u.p-forward)
  a.rotation.z=atan(slope*.5)
  if game.sim.ash:
   var rubble=game.sim.ash.rubble
   var nose=float(rubble.has((u.p+forward*1.2).round()))
   var rear=float(rubble.has((u.p-forward*1.2).round()))
   a.position.y+=.12*(nose+rear)
   a.rotation.z+=(nose-rear)*.09
  # Lift the low side of a rigid hull clear of ridges and cross slopes.
  var half_length=1.95 if u.k=="ART" else 1.55
  var lift=0.0
  for x in [-half_length,0.0,half_length]:
   for z in [-.83,.83,0.0]:
    var sample=a.transform*Vector3(x,0,z)
    lift=maxf(lift,game.ground_level(Vector2(sample.x,sample.z))-sample.y)
  a.position.y+=lift
  if a.has_node("RoofMG"):
   track_gun(game,u,a,"RoofMG",u.mg_angle,"roof")
  if a.has_node("Turret/Barrel"):
   track_gun(game,u,a,"Turret",u.bearing,"gun")
  if a.has_node("Launcher"):
   var launcher=a.get_node("Launcher")
   if u.has("aim_frame"):
    launcher.global_basis=u.aim_frame
    if u.k=="ART":
     var axis=a.global_basis.inverse()*u.aim_frame.x
     a.get_node("Turret").rotation.y=-Vector2(axis.x,axis.z).angle()
   elif u.k=="ART":
    a.get_node("Turret").rotation.y=-u.bearing-a.rotation.y
    launcher.rotation.y=a.get_node("Turret").rotation.y
   launcher.position=Vector3.UP*game.sim.BORES[u.k].x
  if a.visible:contact(game,u.p,forward,(7.1 if u.k=="ART" else 6.0 if u.k=="IFV" else 5.3)*a.scale.x,3.2*a.scale.x)
  trail(game,a,u.p,u.k not in ["RKT","IFV","FLK"],1.09 if u.k=="IFV" else .98 if u.k=="ART" else .88*a.scale.x)
  return
 # Keep squad simulation and world transforms live outside the camera.
 if game.sim.city and not game.sim.on_roof(u) and not Rect2(-200,-200,1760,1200).has_point(game.cam.unproject_position(a.position)):
  a.remove_meta("posed")
  return
 var rooftop=game.sim.on_roof(u)
 if rooftop:
  a.position+=Vector3(0,game.sim.walls[u.wall].roof+.14,-10)
  fresh=true
 var count=ceili(u.hp*u.stats.troops/100)
 var close=game.cam.size<115
 # Keep all footsteps and collisions live. Distant joint transforms only
 # need periodic refreshes, except when aiming or deploying a crew weapon.
 var animate=fresh or u.k in ["AT","MG","MTR"] or last-u.fired<.25 or (roundi(last*20)+u.id)%4==0
 if not animate:animate=Rect2(-280,-280,1920,1360).has_point(game.cam.unproject_position(a.position))
 # In dense street scenes, stagger routine limb animation. Keep movement,
 # firing and crew setup at the full simulation rate.
 if crowded and not fresh and last-u.fired>.25 and u.k not in ["AT","MG","MTR"] and not game.selected.has(u):
  animate=(pose_frame+u.id)%3==0
 var span=.89 if u.covered else 1.13
 for i in a.get_child_count():
  var man=a.get_child(i)
  var reset=fresh or not man.visible
  man.visible=i<count
  if not man.visible or not a.visible:continue
  if u.k=="AT" and i<2:
   var tube=man.get_node("Body/Tube")
   tube.rotation.z=0 if last<u.get("tube_until",-1) else 1.26
   tube.position=Vector3.ZERO if tube.rotation.z==0 else Vector3(-.31,.31,.06)-tube.basis*Vector3(.16,.55,.245)
  if dt==0 and not reset and travel.is_zero_approx():
   contact(game,u.p+Vector2(man.position.x,man.position.z),Vector2.RIGHT,1.18,1.07)
   continue
  var seed=u.id*1.19+i*2.39
  var row=floori(i/3.0)
  var offset=Vector2(.62-row+.24*cos(seed),(i%3-1)+.23*sin(seed))*span
  if count<=2:offset=Vector2(.18*cos(seed),i-(count-1)*.5)
  # Keep each soldier on the same flank when the squad turns or aims.
  var axis=PI if u.side else 0.0
  var goal=u.p+offset.rotated(axis)
  if not game.sim.passable(goal):goal=u.p
  var from=old+Vector2(man.position.x,man.position.z)
  # Collision avoidance may strand a soldier on the wrong side of cover.
  if from.distance_to(goal)>5.0:reset=true
  var pace=u.stats.speed*(1.32+.09*sin(seed))+minf(2.4,from.distance_to(goal)*.64)
  var point=footstep(game.sim,man,from,goal,pace,reset)
  var stride=0.0 if reset else from.distance_to(point)
  var phase=man.get_meta("phase",seed)+stride*4.7
  man.set_meta("phase",phase)
  var walking=stride>.001
  var face=from.angle_to_point(point) if walking else heading+.09*cos(seed)
  man.rotation.y=-face if reset else rotate_toward(man.rotation.y,-face,dt*8)
  man.position=Vector3(point.x-u.p.x,game.ground_level(point)-a.position.y,point.y-u.p.y)
  if rooftop:man.position=Vector3(offset.x*2.5,0,offset.y*2.5)
  if not animate and not reset and not u.prone and man.get_meta("prone",0.0)==0:
   contact(game,point,Vector2.RIGHT,1.18,1.07)
   continue
  var swing=sin(phase)*.52 if walking and close else 0.0
  var ready=0.0
  if u.k in ["MG","MTR"]:
   ready=setup_fraction(u)
  var work=sin(PI*ready)
  if u.dig>=0 and u.dig<4:work=maxf(work,absf(sin(u.dig*PI+seed*.2)))
  var kneel=smoothstep(0.0,.85,u.dig)
  var crouch=1.0 if u.covered or u.dig>=4 or u.sup>=55 or u.task in ["Stabilise","Treat"] else maxf(kneel,smoothstep(.0,.71,ready))
  if walking:crouch*=.26
  var stance=move_toward(man.get_meta("stance",crouch),crouch,dt*3)
  man.set_meta("stance",stance)
  var recoil=maxf(0,1-(last-man.get_meta("fired",u.fired if u.k=="MTR" else -10.0))/.16)
  var flinch=maxf(0,1-(last-man.get_meta("struck",-10.0))/.36)
  var prone=move_toward(man.get_meta("prone",0.0),1.0 if u.prone and not walking else 0.0,dt*2.45)
  man.set_meta("prone",prone)
  var drop=lerpf(stance*.33+.071*abs(swing)+.09*flinch+.055*work,.565,prone)
  for j in 2:
   var leg=man.get_child(j)
   var step_angle=swing*(1 if j==0 else -1)
   var bend=stance*(1.27 if j==0 else -.14)
   leg.position.y=.8-drop
   leg.rotation.z=lerpf(step_angle+bend+.11,-1.46,prone)
   leg.get_node("Shin").rotation.z=lerpf(-.18-maxf(0,step_angle)*1.36-stance*(1.67 if j==0 else 1.2),-.22,prone)
   leg.rotation.y=(.21 if j else -.21)*prone
  # Separate hip, neck and shoulder pivots keep the gaze and rifle level when prone.
  var spine=man.get_node("Spine")
  spine.position.y=.8-drop+.01*sin(last*3+seed)
  spine.rotation=Vector3(.082*swing+.14*flinch,.18*swing,lerpf((-.21 if walking else -.055)-.14*stance+.09*recoil-.31*flinch-.34*work,-1.41,prone))
  var head=spine.get_node("Head")
  var neck=Vector3(.047,.494,0)
  head.rotation=Vector3(0,.26*sin(last*1.6+seed) if close and not walking and last-u.fired>2 else 0.0,-spine.rotation.z*.85-.23*work)
  head.position=neck-head.basis*neck
  var arms=man.get_node("Body")
  var shoulder=Vector3(.025,.409,0)
  var carry=(-.54+.16*swing if walking else -.13*stance)-.61*work+.12*recoil
  arms.rotation=Vector3(0,.15*swing,lerpf(carry,-.044,prone))
  arms.position=spine.position+spine.basis*shoulder-arms.basis*shoulder-Vector3.RIGHT*.072*recoil
  if prone>0:
   var facing_dir=Vector2.from_angle(-man.rotation.y)
   var support=maxf(game.ground_level(point-facing_dir*.75),game.ground_level(point+facing_dir*.75))
   man.position.y+=maxf(0,support-game.ground_level(point))*prone
  if u.k=="MG" and i==0:
   var gun=man.get_node("Gun")
   var hinge=Vector3(.32,1.24,.14)
   gun.rotation.z=-.49*(1-ready)+swing*.12
   gun.position=hinge-gun.basis*hinge+Vector3(arms.position.x,arms.position.y-.8,0)
   var stand=gun.get_node("Stand")
   stand.rotation.z=-1.5*(1-smoothstep(.26,.93,ready))
   stand.scale.y=lerpf(.39,maxf(.15,(1.21+gun.position.y)/1.21),ready)
  contact(game,point,Vector2.RIGHT,1.18,1.07)

 # Keep the tube aligned even on a redraw without a simulation step.
 if u.k=="MTR" and a.visible:
  var man=a.get_child(0)
  var tube=man.get_node("Launcher")
  var frame=u.get("aim_frame",Basis(Vector3.UP,-heading)*Basis(Vector3.BACK,1.12))
  var planted=Transform3D(frame,a.global_position+Vector3.UP*game.sim.BORES.MTR.x)
  var carried=man.global_transform*Transform3D(Basis(Vector3.BACK,1.83),Vector3(-.19,.49,-.29))
  var fraction=setup_fraction(u)
  tube.global_transform=carried.interpolate_with(planted,smoothstep(0.0,.88,fraction))
  tube.position.y+=.27*sin(PI*fraction)
  var mount=man.get_node("Baseplate")
  mount.global_position=planted.origin-Vector3.UP*.095
  mount.scale=Vector3.ONE*maxf(.01,smoothstep(0.0,.45,fraction))
  mount.visible=fraction>.02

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
 if contact_count>=contacts.instance_count or game.cam.size>150 or (crowded and game.cam.size>95):return
 var across=axis.orthogonal()
 var along_y=game.ground_level(p+axis*.45)-game.ground_level(p-axis*.45)
 var cross_y=game.ground_level(p+across*.45)-game.ground_level(p-across*.45)
 var basis=Basis(Vector3(axis.x,along_y/.9,axis.y)*length,Vector3.UP,Vector3(across.x,cross_y/.9,across.y)*width)
 contacts.set_instance_transform(contact_count,Transform3D(basis,Vector3(p.x,game.ground_level(p)+.045,p.y)))
 contact_count+=1

# Compute angles in the hull frame so driving on a slope cannot tilt the
# turret relative to its ring. The hinge sits forward of the yaw axis.
func aim_gun(mount,goal,snap):
 var barrel=mount.get_node("Barrel")
 var local=mount.get_parent().to_local(goal)-mount.position
 if snap:mount.rotation.y=-Vector2(local.x,local.z).angle()
 var distance=Vector2(local.x,local.z).length()-barrel.position.x
 var pitch=atan2(local.y-barrel.position.y,maxf(.01,distance))
 barrel.rotation.z=pitch if snap else move_toward(barrel.rotation.z,pitch,dt*1.8)
 return barrel.get_node("Slide/Muzzle").global_position

func track_gun(game,u,actor,node,bearing,key):
 var mount=actor.get_node(node)
 var barrel=mount.get_node("Barrel")
 var age=last-barrel.get_meta("shot_time",-10.0)
 var slide=barrel.get_node("Slide")
 var kick=clampf(age/.055,0,1)*clampf((.28-age)/.225,0,1)
 slide.position=-barrel.position-Vector3.RIGHT*barrel.get_meta("stroke")*kick
 if age<.12:
  aim_gun(mount,barrel.get_meta("shot_goal"),true)
  return
 var direction=Vector2.from_angle(bearing)
 var local_axis=actor.global_basis.inverse()*Vector3(direction.x,0,direction.y)
 mount.rotation.y=-Vector2(local_axis.x,local_axis.z).angle()
 if last-u.get(key+"_time",-10.0)<.35 and u.get(key+"_target")!=null:
  var p=u[key+"_target"]
  aim_gun(mount,game.target_height(p),false)
 else:
  barrel.rotation.z=move_toward(barrel.rotation.z,0,dt*.75)
