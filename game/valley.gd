extends Node3D
const Pref=preload("res://preferences.gd")
var pointers=preload("res://pointers.gd").new()

static var crater=true
static var city=false
static var ocean=false
const CAPS=[500,1000,1500,2000]
static var cap=1000
static var size_choice=2
static var weather=0
static var time_of_day=1
var conditions=preload("res://conditions.gd").new()
var weapons=preload("res://weapon_light.gd").new()
var visuals=preload("res://visuals.gd").new()
var lighting=preload("res://lighting.gd").new()
static var quick=false
static var hq_only=false
var sim=preload("res://battle.gd").new(crater,size_choice,quick,hq_only,city,ocean)
var kit=preload("res://scenery.gd").new()
var audio=preload("res://audio.gd").new()
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var hud=preload("res://command.gd").new()
var focus=Vector3.ZERO
var yaw=.33
var pitch=.86
var zoom_steps=0
var last_limit=-2000
const MAX_ZOOM=180.0
var menu_open=false
var paused=false
var rate=1
var selected=[]
var facing_press_pos=Vector2.ZERO
var facing_press_dest=Vector2.ZERO
var facing_press_group=[]
var facing_map=false

func begin_facing(p):
 facing_map=strategy!=0
 facing_press_pos=mouse
 facing_press_dest=p
 facing_press_group=selected.filter(func(u):return u.hp>0)

func end_facing(pos):
 var group=facing_press_group.filter(func(u):return u.hp>0 and sim.army.has(u) and not u.forced_return)
 facing_press_group=[]
 if group.is_empty() or facing_map!=(strategy!=0):return
 if pos.distance_to(facing_press_pos)<10:
  sim.order(group,facing_press_dest)
  message("Attack move  /  %d squads"%group.size())
  return
 var heading=hud.map_point(pos)-hud.map_point(facing_press_pos) if facing_map else plane_point(pos)-plane_point(facing_press_pos)
 sim.order_facing(group,facing_press_dest,heading)
 message("Move and face  /  %d units"%group.size())

var dragging=false
var origin=Vector2.ZERO
var mouse=Vector2.ZERO
var actors={}
var motion=preload("res://motion.gd").new()
var damage=preload("res://damage.gd").new()
var strategy=0
var strike_choice=-1
var strike_origin=null
var strike_jet=null
var cpu_strike_jet=null
var production_tab=0
var facility=-1
var queue_page=0
var construction=false
var build_group=0

func inspect_site(index):
 facility=index
 queue_page=0
 selected=[]
 action=-1
 construction=false
 placing=-1
 if index==sim.supply.HQ:
  production_tab=6
  if strategy:strategy=10
  return
 index=sim.supply.yards[0][index].kind
 production_tab=7 if index==sim.supply.FACTORY else 5 if index==6 else 4 if index==5 else 2 if index==3 else 3 if index==4 else 1 if index in [1,2] else 0
 if strategy:strategy=10

func site_at(pos,on_map):
 var best=-1
 var nearest=10 if on_map else 25
 var hq=sim.bases[0].p
 var dist=pos.distance_to(hud.map_xy(hq)) if on_map else min(pos.distance_to(screen(hq,5)),pos.distance_to(screen(hq)))
 if dist<nearest:
  best=sim.supply.HQ
  nearest=dist
 for site in sim.supply.yards[0]:
  if not site.paid:continue
  var distance=pos.distance_to(hud.map_xy(site.p)) if on_map else min(pos.distance_to(screen(site.p,1.7)),pos.distance_to(screen(site.p)))
  if not on_map and Rect2(screen(site.p,3)-Vector2(39,11),Vector2(78,22)).has_point(pos):distance=0
  if distance<nearest:
   best=site.index
   nearest=distance
 return best

var action=-1
var napalm_start=null
var caster=null
var placing=-1
var clinics=[]
var fixed_models=[]
var scar_count=0
var scar_tiles={}
const SCAR_BATCH=128

func add_scar(p):
 var cell=Vector2i((p/40.0).floor())
 var mesh=scar_tiles.get(cell)
 if not mesh or mesh.visible_instance_count==SCAR_BATCH:
  mesh=MultiMesh.new()
  mesh.transform_format=MultiMesh.TRANSFORM_3D
  var cone=kit.primitive(1)
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("3d3430")
  cone.material=mat
  mesh.mesh=cone
  mesh.instance_count=SCAR_BATCH
  mesh.visible_instance_count=0
  var view=MultiMeshInstance3D.new()
  view.multimesh=mesh
  view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(view)
  scar_tiles[cell]=mesh
 var index=mesh.visible_instance_count
 mesh.set_instance_transform(index,Transform3D(Basis.from_scale(Vector3(1.7,.15,1.6)),world(p)))
 mesh.visible_instance_count=index+1

var page=0
static var start_fog=true
static var start_explored=false
var fog=start_fog:
 set(value):
  fog=value
  sim.command_fog=value
var explore=not start_explored
var shroud
var explored=Image.create(504,560,false,Image.FORMAT_RGBA8)
var mask=Image.create(504,560,false,Image.FORMAT_RGBA8)
var mist
var last_spot=-1.0
var effects=[]
var barricades=[]
var lane=-1
var reserve_lane=-1
var buildings=[]
var built_models=[0,0]
func sync_yards():
 for side in 2:
  var sites=sim.supply.yards[side]
  while built_models[side]<sites.size():
   var site=sites[built_models[side]]
   var model=at(site.p)
   if site.kind==6:sim.ash.dock(model,kit,side)
   else:kit.base_site(model,site.kind,side)
   model.scale=Vector3.ONE*sim.supply.model_scale(site.kind)
   buildings.append([site,model])
   built_models[side]+=1

var beams=[]
var accumulator=0.0
var age=0.0
var notice=""
var expiry=0.0

func world(p,h=0.0):
 return Vector3(p.x,h+(sim.ash.height(p) if sim.ash else 0),p.y)
func screen(p,h=0.0):
 return cam.unproject_position(world(p,h))
func ground(p):
 var ray=cam.project_ray_normal(p)
 var start=cam.project_ray_origin(p)
 var hit=start-ray*start.y/ray.y
 if sim.ash and not ocean:
  # Walk from above the rim to the first visible triangle, including
  # steep crater walls where fixed-point projection can oscillate.
  var top=15.0
  var bottom=-32.0
  var flat=Vector2(hit.x,hit.z)
  var axis=Vector2(ray.x,ray.z)/ray.y
  var level=top
  while level>bottom:
   level-=1.0
   if sim.ash.height(flat+axis*level)>=level:break
  for i in 10:
   var step_size=pow(.5,i+1)
   if sim.ash.height(flat+axis*(level+step_size))>=level+step_size:level+=step_size
  return flat+axis*level
 return Vector2(hit.x,hit.z)
func at(p):
 var n=Node3D.new()
 add_child(n)
 n.position=world(p)
 return n
func wall(p,_s):
 var post=at(p)
 var shed=-1
 if _s<0 and sim.ash:shed=sim.ash.SHEDS.find_custom(func(h):return sim.ash.pos(h)==p)
 if city and sim.ash.towers.has(p):
  sim.ash.tower(post,kit,sim.ash.towers[p])
 elif shed>=0:
  kit.warehouse(post,sim.ash.SHEDS[shed],shed)
 elif _s<0:
  var style=absi(roundi(p.x+p.y))%3
  kit.box(0,.76,0,3,2.52,2.6,["827369","8b805e","585f60"][style])
  for d in [-1,1]:
   kit.box(1.51*d,1.39,0,.08,.48,1.93,"202728")
   kit.box(1.56*d,1.4,0,.12,.52,.1,"999184")
   kit.box(.38,.59,d*1.33,.55,1.18,.08,"383a34")
   kit.box(-1,1.7,d*1.36,.31,.09,.08,"fbd37b")
  for d in [-1,1]:
   kit.box(1.58*d,1.07,0,.2,.09,2.17,"938371")
   kit.box(-1.24,1.02,1.4*d,.1,2.02,.13,"51504e")
   kit.box(-.66,.53,d*1.39,.51,.83,.16,"575549")
   for j in 5:kit.box(-.66,.3+j*.1,d*1.49,.41,.05,.08,"282e31")
   kit.box(.38,1.25,d*1.61,.99,.085,.63,"62574a")
   for j in 3:kit.box(.38,.08+j*.1,d*(2.06-j*.21),1,.18,.27,"897a66")
   for j in 4:kit.box(d*1.54,1.38,j*.5-.75,.085,.38,.053,"757567")
  kit.box(0,2,0,3.3,.2,2.9,"302d30")
  for z in [-1.31,1.31]:kit.box(0,1.35,z,2.75,.46,.12,"221d1d")
  if style==0 or (sim.ash and style==1):
   var roof=["754534","657174","9c8974","5b5655","9e563b","817663"][absi(int(p.x*13+p.y*3+p.y/7))%6] if sim.ash else "884a37"
   for side in [-1,1]:
    for j in 6:kit.box(0,2.19+j*.125,side*(1.38-j*.25),3.45,.17,.3,roof)
  elif style==2:
   kit.box(-.82,2.42,0,.78,.78,1.24,"848076")
   kit.box(-.82,2.86,0,.92,.16,1.36,kit.INK)
   kit.box(-.82,3.53,0,.06,1.27,.06,kit.INK)
  for i in 5:
   kit.box(-1.25+i*.62,2.25,-1.29,.48,.35+(i%3)*.21,.22,"877263")
   for d in [-1,1]:kit.box(-1.4+i*.71,1.1,d*1.35,.15,1.9,.19,"a18b72")
  for j in 3:kit.box(-.82+j*.36,2.28,.33,.25,.3,1.2,"3d3936")
  kit.box(.9,2.5,.7,.45,1,.45,"944e36")
  kit.flush(post)
  if sim.ash:
   post.scale=Vector3(2.8+style*.22,1.45+.12*style,2.45+fmod(absf(p.x),4)*.11)
   if sim.ash.frontage.has(p):post.rotation.y=PI/2-sim.ash.frontage[p].angle()
 elif sim.posts.any(func(a):return a.i==5 and a.p==p):kit.defence(post,5,_s)
 else:kit.wall(post)
 var ruin=null
 if _s<0:
  ruin=at(p)
  kit.collapse(Vector3.ZERO)
  kit.flush(ruin)
  if sim.ash:ruin.scale=Vector3(2.7,1.25,2.5)
  ruin.visible=false
 barricades.append([post,p,_s,ruin])

var prototypes={}
var undiscovered=[]
var record_count=0
var visible_remains=[]
var sprays=[]

func splash(p,size):
 if sprays.size()>=48:sprays.pop_front()
 sprays.append({"p":p,"time":sim.clock,"size":size})
 audio.at(self,"splash" if size>=1 else "plip",p)

# A wreck has no unit reference, steering, gun updates or collision.
const SINK_SECONDS={"CRS":9.0,"DDG":7.5,"GUN":5.5,"LST":6.0}
func settle_ship(node,event):
 var age=sim.clock-event.time
 if age>=9 and age<sim.REMAINS_AGE-6 and node.has_meta("settled"):return
 var duration=SINK_SECONDS[event.kind]
 if age>=9:node.set_meta("settled",true)
 var t=clampf(age/duration,0,1)
 var roll=1 if event.serial%2 else -1
 var tilt=smoothstep(0,.8,t)
 var depth=smoothstep(.08,1,t)
 var retire=smoothstep(sim.REMAINS_AGE-6,sim.REMAINS_AGE,age)
 node.rotation=Vector3(roll*(.64*tilt+.09*sin(t*TAU*2)*(1-t)),-event.angle,-.32*tilt+.17*depth)
 node.position.y=-11.0*depth-10*retire
 # The sea is opaque. Project a tinted silhouette onto the surface while
 # the actual wreck sinks below it. Surface vessels still write depth.
 var shadow=node.get_node("Submerged")
 shadow.global_position=world(event.p,.018)
 shadow.global_rotation=Vector3(0,-event.angle,0)
 shadow.material_override.set_shader_parameter("opacity",smoothstep(.16,.52,depth)*(1-retire))

func ground_level(p):
 if sim.ash:return sim.ash.height(p)
 if abs(p.y-sim.crossing(p.y))<2.5:return .28 if abs(p.x)<5 else .11
 return .045

var cleaned=0
func details():
 sim.trim_remains()
 if cleaned!=sim.retired:
  cleaned=sim.retired
  undiscovered=undiscovered.filter(func(e):return e.serial>=cleaned)
  for i in range(visible_remains.size()-1,-1,-1):
   var node=visible_remains[i]
   if node.get_meta("serial")>=cleaned:continue
   var key=node.get_meta("prototype")
   if prototypes.get(key)==node:prototypes.erase(key)
   visible_remains.remove_at(i)
   node.queue_free()
 for i in range(visible_remains.size()-1,-1,-1):
  var node=visible_remains[i]
  if node.has_meta("ship"):
   settle_ship(node,sim.remains[node.get_meta("serial")-cleaned])
   continue
  if not node.has_meta("blast_time"):continue
  var age=sim.clock-node.get_meta("blast_time")
  if age<10:continue
  node.position.y=node.get_meta("surface")-.7*smoothstep(10,14,age)
  if age<14:continue
  visible_remains.remove_at(i)
  node.queue_free()
 # Sink retiring models through the terrain without transparent materials.
 if not sim.remains.is_empty() and sim.clock-sim.remains.front().time>sim.REMAINS_AGE-6:
  for node in visible_remains:
   var event=sim.remains[node.get_meta("serial")-cleaned]
   if node.has_meta("ship"):continue
   var left=sim.REMAINS_AGE-(sim.clock-event.time)
   if left<6:node.position.y=node.get_meta("surface")-smoothstep(0,6,6-left)*(3.5 if event.kind!="" else .65)
 record_count=maxi(record_count,cleaned)
 while record_count<sim.retired+sim.remains.size():
  var event=sim.remains[record_count-sim.retired]
  record_count+=1
  undiscovered.append(event)
  if event.kind in sim.Navy.TYPES:
   if blast_visible(event.p,event):
    audio.at(self,"wreck",event.p)
    splash(event.p,1.8)
   continue
  damage.record(self,event)
  if event.kind!="" and blast_visible(event.p,event):
   effects.append([event.p,sim.clock])
   audio.at(self,"wreck",event.p)
 if last_spot==sim.visibility_due and fog and not undiscovered.any(func(e):return e.side==0):return
 for event in undiscovered.duplicate():
  if fog and event.side and not sim.visible_at(event.p):continue
  undiscovered.erase(event)
  if event.kind in sim.Navy.TYPES:
   var hull=sim.ash.model(kit,{"k":event.kind,"side":event.side,"rail":event.get("rail",false)},true)
   add_child(hull)
   hull.position=world(event.p)
   hull.set_meta("ship",true)
   hull.set_meta("serial",event.serial)
   hull.set_meta("prototype","ship")
   settle_ship(hull,event)
   visible_remains.append(hull)
   continue
  var severe=event.get("severe",false)
  if severe and sim.clock-event.time>=14:continue
  var key=event.kind if event.kind!="" else str(event.side)
  var n
  if not severe and prototypes.has(key):
   n=prototypes[key].duplicate()
   add_child(n)
  else:
   n=at(event.p)
   if event.kind!="":kit.hull(n,event.kind)
   else:kit.fallen(n,event.side,severe)
   if severe:n.set_meta("blast_time",event.time)
   else:prototypes[key]=n
  var p=event.p
  var direction=Vector2.from_angle(event.angle)
  n.position=Vector3(p.x,ground_level(p)+.035,p.y)
  n.rotation=Vector3(0,-event.angle,atan((ground_level(p+direction*.6)-ground_level(p-direction*.6))/1.2))
  n.set_meta("surface",n.position.y)
  n.set_meta("serial",event.serial)
  n.set_meta("prototype",key)
  visible_remains.append(n)

# Aim a local +X bore through a world point, including an offset sight line.
func aim_bore(node,tip,pivot,goal,scale_factor=1.0):
 var base=node.to_global(pivot)
 var offset=(tip-pivot)*scale_factor
 var delta=goal-base
 var frame=Basis.IDENTITY
 for j in 4:
  var horizontal=Vector2(delta.x,delta.z)
  frame=Basis(Vector3.UP,-horizontal.angle())*Basis(Vector3.BACK,atan2(delta.y,horizontal.length()))
  delta=goal-base-frame*Vector3(0,offset.y,offset.z)
 node.global_transform=Transform3D(frame.scaled(Vector3.ONE*scale_factor),base-frame*pivot*scale_factor)
 return node.to_global(tip)

func aim_direct(u,gun,goal,index):
 var actor=actors[u.id]
 if u.tank:
  var mount=actor.get_node("Door"+str(u.door) if u.k=="TH" else "RoofMG" if u.k!="UGV" and gun in ["MG","PULSE"] else "Turret")
  var barrel=mount.get_node("Barrel")
  barrel.get_node("Slide").position=-barrel.position
  barrel.set_meta("shot_time",sim.clock)
  barrel.set_meta("shot_goal",goal)
  return motion.aim_gun(mount,goal,true)
 var man=actor.get_child(index)
 if gun=="MG":
  return aim_bore(man.get_node("Gun"),Vector3(1.67 if u.minigun else 1.41,1.24,.14),Vector3(.32,1.24,.14),goal,.74 if u.minigun else 1.0)
 var body=man.get_node("Body")
 var length=kit.PULSE_TIP if gun=="PULSE" else kit.GAUSS_TIP if gun=="GAUSS" else kit.HEAVY_TIP if gun=="HVI" else 1.42 if gun=="SNP" else .78 if gun in ["SMG","MED"] else 1.07
 var tip=Vector3(.924,.55,.245) if gun=="AT" else Vector3(length,.453,.137)
 var delta=goal-man.global_position
 man.rotation.y=-Vector2(delta.x,delta.z).angle()
 # Aim around the animated shoulder, including the lowered prone position.
 return aim_bore(body,tip,Vector3(.025,.409,0),goal,.97+.016*(index%4))

func remember_shot(u,gun,goal,index):
 if not u.tank:
  var actor=actors[u.id]
  var man=actor.get_child(index)
  var expected=world(u.p)
  if sim.on_roof(u):expected+=Vector3(0,sim.walls[u.wall].roof+.14,-10)
  if actor.position.distance_to(expected)>3:
   actor.position=expected
   actor.remove_meta("posed")
  if man.position.length()>5.5:
   man.position=Vector3.ZERO
   actor.remove_meta("posed")
  if gun=="AT":man.get_node("Body/Tube").transform=Transform3D.IDENTITY
  man.set_meta("fired",sim.clock)
  if not actor.has_meta("aims"):actor.set_meta("aims",{})
  actor.get_meta("aims")[index]=[gun,goal,sim.clock]
 return aim_direct(u,gun,goal,index)

func launch_anchor(u,kind):
 if u.has("i"):return world(u.p)
 if kind in ["ART","RKT"] and actors.has(u.id):
  var actor=actors[u.id]
  var height=sim.BORES[kind].x
  return actor.to_global(Vector3.UP*height)-Vector3.UP*height
 if kind=="AT":
  if actors.has(u.id):return remember_shot(u,"AT",u.aim_point,0)
  return world(u.p,1.35)
 return Vector3(u.p.x,ground_level(u.p),u.p.y)

# A blast can be seen over cover. This never updates unit spotting or exploration.
func blast_visible(p,source):
 if not fog or sim.visible_at(p):return true
 if source!=null and source.side==0:return true
 var radius=52.0 if source!=null and source.get("k","")=="ART" else 32.0
 if sim.bases[0].p.distance_to(p)<=radius:return true
 for observer in sim.army:
  if not observer.side and observer.hp>0 and observer.p.distance_to(p)<=radius:return true
 return false

func target_height(p):
 for aircraft in sim.army:
  if aircraft.air and aircraft.p==p and (not aircraft.side or aircraft.seen):return world(p,aircraft.altitude)
 if city and sim.ash.towers.has(p):
  for u in sim.army:
   if u.p==p and sim.on_roof(u):return world(p+Vector2(0,-10),sim.walls[u.wall].roof+1)
 return world(p,1.0+(.26 if not sim.ash and sim.surface(p)>0 else 0))

# Stagger the individual muzzle animations without duplicating combat damage.
var pending_fire=[]
func delayed_fire():
 for i in range(pending_fire.size()-1,-1,-1):
  var f=pending_fire[i]
  if f.time>sim.clock:continue
  pending_fire.remove_at(i)
  if sim.clock-f.time>.26:continue
  var u=f.unit
  if u.hp<=0 or u.retreat or u.sup>=75 or not actors.has(u.id) or not actors[u.id].visible:continue
  if f.index>=ceili(u.hp*u.stats.troops/100) or u.p.distance_to(f.origin)>3:continue
  var end=f.ray.end
  var start=remember_shot(u,f.gun,end,f.index)
  draw_round(start,end,u.minigun,f.gun,u.p,f.target,u)

func trace(a,b,gun,source=null):
 if gun=="MICROWAVE":
  if source.side and fog and not source.seen:return
  var from_point=world(a,2.65)
  if actors.has(source.id):
   var turret=actors[source.id].get_node("Turret")
   motion.aim_gun(turret,source.beam_end,true)
   turret.get_node("Barrel").set_meta("shot_goal",source.beam_end)
   turret.get_node("Barrel").set_meta("shot_time",sim.clock)
   from_point=turret.get_node("Barrel/Slide/Muzzle").global_position
  motion.flash(from_point,source.beam_end,gun,sim.clock)
  return
 if gun=="splash":
  if blast_visible(a,source):splash(a,1.05 if source.k in ["HT","LT","RAIL","IFV"] else .36)
  return
 if gun=="wreck":
  if not blast_visible(a,source):return
  var aerial=source!=null and source.get("aerial",false)
  if not aerial and sim.open_water(a):
   var radius=source.get("radius",3.0) if source!=null else 3.0
   splash(a,clampf(radius*.31,1.0,2.5))
   return
  var height=source.impact.y-sim.surface(a) if aerial else 0.0
  visuals.burst(world(a,height+.35))
  effects.append([a,sim.clock,source!=null and source.get("k","")=="ART",aerial,height])
  var kind=source.get("k","") if source!=null else ""
  audio.at(self,{"FRAG":"frag","RAIL":"RAIL","IFV":"IFV"}.get(kind,"impact"),a)
  return
 if gun=="SNP" and source!=null and source.side and fog and not source.seen:
  # Only reveal the incoming end of a hidden shot.
  if sim.visible_at(b) or sim.army.any(func(v):return not v.side and v.p==b):
   audio.at(self,"SNP",b)
   var end=target_height(b)
   var tail=world(b.move_toward(a,4),1.25)
   draw_round(tail,end,false,gun,a,b,source)
  return
 var rotary=source!=null and (source.get("minigun",false) or source.get("k","")=="TH") and gun=="MG"
 audio.at(self,"MINI" if rotary else gun,a)
 if gun in ["AT","MTR"]:return
 var start=world(a,(1.48 if gun in ["LT","HT","IFV","RAIL"] else .85)+(.26 if not sim.ash and sim.surface(a)>0 else 0))
 var finish=target_height(b)
 if source!=null and actors.has(source.get("id",-1)):
  if not source.tank and indoors(source):
   var w=sim.walls[source.wall]
   start=world(w.p+source.p.direction_to(b)*.65,1.7)
   draw_round(start,finish,rotary,gun,a,b,source)
   return
  if not source.tank:
   var count=ceili(source.hp*source.stats.troops/100)
   if gun=="SNP":count=mini(count,1)
   var rays=[]
   var victims=actors.get(source.get("volley_target",-1))
   var targets=[]
   if victims!=null and victims.visible and victims.position.distance_to(finish)<4:
    for soldier in victims.get_children():
     if soldier.visible and soldier.position.length()<5:
      targets.append(soldier.global_position+Vector3.UP*(1.04-.66*soldier.get_meta("prone",0.0)))
   for index in range(sim.first_shooter(source,gun),1 if gun=="MG" and not rotary else count):
    if not targets.is_empty():finish=targets[(index+source.id)%targets.size()]
    var first=sim.first_shooter(source,gun)
    if index!=first:
     var man=actors[source.id].get_child(index)
     var muzzle=man.global_position+Vector3.UP
     var ray={"p":muzzle,"dir":muzzle.direction_to(finish),"end":finish,"gun":gun}
     var spread=.15 if gun=="SMG" else .28
     var delay=spread*(index-first+fmod(index*.71+source.id*.33,1.0))/maxi(1,count-first)
     pending_fire.append({"time":sim.clock+delay,"unit":source,"origin":a,"target":b,"index":index,"gun":gun,"ray":ray})
     rays.append([ray,null])
     continue
    start=remember_shot(source,gun,finish,index)
    draw_round(start,finish,rotary,gun,a,b,source)
    rays.append([weapons.last_ray.flash,weapons.last_ray.beam])
   weapons.last_ray.volley=rays
   return
  start=remember_shot(source,gun,finish,0)
 elif source!=null and source.get("i",-1)==1:
  source.heading=-a.angle_to_point(b)
  start=world(a+Vector2.from_angle(-source.heading)*2.5,1.72)
 draw_round(start,finish,rotary,gun,a,b,source)

func draw_round(start,finish,rotary,gun,a,b,source):
 motion.flash(start,finish,"MINI" if rotary else gun,sim.clock)
 weapons.last_ray={"source":source.get("id",-1) if source!=null else -1,"time":sim.clock,"target":b,"flash":motion.flashes.back(),"beam":null}
 if rotary or gun=="PULSE":return
 var n=MeshInstance3D.new()
 var shape=BoxMesh.new()
 var thick=.11 if gun=="RAIL" else .045 if gun=="GAUSS" else .034 if gun=="HVI" else .053 if gun in ["HT","LT","SNP"] else .021
 shape.size=Vector3(thick,thick,max(.01,start.distance_to(finish)))
 n.mesh=shape
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("92f8ff" if gun=="GAUSS" else "ff9844" if gun=="HVI" else "69edff" if gun=="RAIL" else "ffca55" if gun=="MG" else "fff6b7")
 if gun=="SNP":mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 n.material_override=mat
 add_child(n)
 n.position=start.lerp(finish,.5)
 if a.distance_to(b)>.01:n.look_at(finish)
 weapons.last_ray.beam=n
 beams.append([n,sim.clock+(1.0 if gun=="SNP" else .105),gun])
var diagnostics
func _ready():
 if Pref.dev:
  sim.supply.infinite=Pref.cheats[0]
  sim.supply.instant_train=Pref.cheats[1]
  sim.supply.instant_build=Pref.cheats[2]
 sim.command_fog=fog
 sim.cfg.population=cap
 sim.opening()
 sim.muzzle_provider=launch_anchor
 motion.setup(self)
 explored.fill(Color("081522ef"))
 mist=ImageTexture.create_from_image(mask)
 shroud=ImageTexture.create_from_image(explored)
 add_child(audio)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("352f30" if crater else "80949a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cddded")
 env.ambient_light_energy=1.15
 env.adjustment_enabled=true
 env.adjustment_saturation=.78
 env.adjustment_contrast=.99
 cam.environment=env
 add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.current=true
 sun.rotation_degrees=Vector3(-49,-33,0)
 sun.shadow_enabled=not Pref.values[6]
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 # Orthographic projection keeps a constant pixel scale across depth.
 sun.shadow_normal_bias=.32
 sun.shadow_bias=.022
 sun.directional_shadow_max_distance=540
 sun.light_energy=1.07
 sun.light_color=Color("ffe6c2")
 add_child(sun)
 add_child(conditions)
 conditions.configure(cam,sun,weather,time_of_day)
 visuals.setup(self)
 lighting.setup(self)
 weapons.setup(self)
 if sim.ash:sim.ash.render(self,kit)
 else:kit.landscape(self,sim.CROSSINGS)
 if not city and not ocean:kit.landscape_detail(self,sim)
 for p in sim.supply.depots:
  kit.driveway(at(p.p),p,sim)
  kit.compound(at(p.p),p)
 sync_yards()
 for base in sim.bases:
  var root=at(base.p)
  if base.side:root.rotation.y=PI
  # Clear the route from the HQ apron through the starting formation.
  kit.clear_ground(Rect2(base.p+Vector2(-48 if base.side else 0,-7),Vector2(48,14)))
  kit.clear_ground(sim.supply.footprint(base.p,-1).grow(4))
  kit.base_site(root,-1,base.side)
  root.scale=Vector3.ONE*sim.supply.model_scale(-1)
 for w in sim.walls:wall(w.p,w.side)
 sim.hospital.connect(func(p):
  var n=at(p)
  clinics.append(n)
  kit.box(0,.8,0,3.4,1.6,2.5,"ddd8bc")
  kit.box(0,1.65,0,1.7,.1,.5,"cd3428")
  kit.box(0,1.66,0,.5,.1,1.7,"cd3428")
  kit.flush(n))
 sim.shot.connect(trace)
 sim.discharge.connect(func(p,key):audio.at(self,key,p))
 sim.intercept.connect(func(unit,_source,_gun,_full):
  if not fog or not unit.side or unit.seen:audio.at(self,"shield",unit.p))
 sim.bunker.connect(wall)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.game=self
 hud.set_extent(sim.extent)
 reset_camera()
 focus=world(sim.bases[0].p)+Vector3(20,0,0)
 cam.size=68
 aim()
 sync()
 if Pref.dev:
  diagnostics=preload("res://diagnostics.gd").new()
  if diagnostics.begin(self):
   sim.diagnostics=diagnostics
   message("Dev mode   •   Logging active   •   F8 to mark")
  else:
   diagnostics=null
   message("Dev mode   •   Cannot open diagnostic log")
func reset_camera():
 stop_camera()
 focus=Vector3.ZERO
 pitch=.86
 yaw=.33
 cam.size=MAX_ZOOM
 aim()
# Camera deltas are horizontal vectors, never terrain sample positions.
func pan(delta):
 focus+=Vector3(delta.x,0,delta.y)
 aim()

func plane_point(p):
 var ray=cam.project_ray_normal(p)
 var start=cam.project_ray_origin(p)
 var hit=start-ray*start.y/ray.y
 return Vector2(hit.x,hit.z)

func aim():
 focus.y=0.0
 focus.x=clampf(focus.x,-sim.extent.x,sim.extent.x)
 focus.z=clampf(focus.z,-sim.extent.y,sim.extent.y)
 cam.position=focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*clampf(cam.size*1.6,150 if city else 36,540)
 cam.look_at(focus)
 sun.directional_shadow_max_distance=cam.position.distance_to(focus)+cam.size*1.35+40
 conditions.advance(0)
 if paused:lighting.update(self)
func survey(center,r):
 if ocean:
  center=center/16.0
  r=maxf(1.2,r/16.0)
 elif city:
  center=center/4.0
  r=r/4.0
 for y in range(max(0,int(center.y+280-r)),min(560,ceili(center.y+280+r))):
  var delta=y-279.5-center.y
  var width=sqrt(max(0,r*r-delta*delta))
  var zone=Rect2i(roundi(center.x+252-width),y,roundi(width*2),1).intersection(Rect2i(0,0,504,560))
  if zone.size.x<=0:continue
  explored.fill_rect(zone,Color.TRANSPARENT)
  mask.fill_rect(zone,Color.TRANSPARENT)

# Temporary breastworks belong to the squad and never create a capturable post.
var garrisons={}
var blueprint=null
func paint_plan(node,enabled):
 if node.get_meta("plan",false)==enabled:return
 node.set_meta("plan",enabled)
 if blueprint==null:
  blueprint=StandardMaterial3D.new()
  blueprint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  blueprint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  blueprint.albedo_color=Color(.3,.85,1,.35)
 for child in node.find_children("*","GeometryInstance3D",true,false):
  if enabled:
   child.set_meta("old_material",child.material_override)
   child.material_override=blueprint
  else:child.material_override=child.get_meta("old_material") if child.has_meta("old_material") else null

func indoors(u):
 return sim.inside(u) and not sim.on_roof(u)

func sync_flags():
 var occupied={}
 for u in sim.army:
  if not indoors(u) and not sim.on_roof(u):continue
  if u.side and (u.get("cloaked",false) or (fog and not u.seen)):continue
  var w=sim.walls[u.wall]
  var key=Vector2i(u.wall,u.side)
  occupied[key]=true
  if garrisons.has(key):continue
  var marker=at(w.p)
  var tower=w.has("roof")
  if w.has("facade"):marker.rotation.y=w.p.direction_to(w.facade).angle_to(Vector2.UP)
  elif not tower:marker.position.z+=2.1 if not sim.ash else 4.2
  var height=w.get("height",w.get("roof",3.6 if w.side>=0 or not sim.ash else 6.0))
  kit.garrison(marker,u.side,minf(9,height+1.75),tower or w.get("wide",false) or w.side>=0)
  if tower:
   var roof=Node3D.new()
   marker.add_child(roof)
   roof.position=Vector3(0,height,-10)
   kit.garrison(roof,u.side,3.4,false)
  garrisons[key]=marker
 for key in garrisons.keys():
  if occupied.has(key):continue
  garrisons[key].queue_free()
  garrisons.erase(key)

var breastworks={}
func sync_deployment(u,actor):
 if u.dig<=0:return
 if not breastworks.has(u.id):
  var node=at(u.p)
  breastworks[u.id]=node
  kit.sandbags(self,node,u)
 breastworks[u.id].scale.y=maxf(.01,smoothstep(0.0,4.0,u.dig))
 breastworks[u.id].visible=actor.visible

var drone_nodes=[]
func sync_drones():
 while not sim.sight.flattened.is_empty():
  var parcel=sim.sight.flattened.pop_back()
  kit.clear_ground(Rect2(parcel+Vector2(10000,10000),Vector2.ZERO).grow(.5))
  var rubble=at(parcel)
  kit.collapse(Vector3.ZERO)
  kit.flush(rubble)
  rubble.scale=Vector3(4,1,4)
  if not fog or sim.visible_at(parcel):audio.at(self,"collapse",parcel)
 while drone_nodes.size()>sim.drones.size():
  drone_nodes.pop_back().queue_free()
 for i in sim.drones.size():
  var r=sim.drones[i]
  if i==drone_nodes.size():
   var craft=kit.drone()
   add_child(craft)
   drone_nodes.append(craft)
  var node=drone_nodes[i]
  node.visible=sim.drone_visible(r,fog)
  node.position=world(r.p,sim.drone_height(r))
  node.rotation.y=-r.bearing
  node.rotation.z=0 if r.active or r.get("mine","")=="armed" else -.22
  for blade in node.get_children():
   if blade is Node3D and blade.has_meta("rotor"):blade.rotation.y=sim.clock*97+i

var radar_level=0
var before_radar_fog=false
func sync_radar():
 var level=sim.supply.radar_tier(0)
 if level==radar_level:return
 if level>=2:
  explored.fill(Color.TRANSPARENT)
  shroud.update(explored)
  explore=false
 if level==3:
  before_radar_fog=fog
  fog=false
 elif radar_level==3:fog=before_radar_fog
 radar_level=level
 last_spot=-1

func sync_strike_jet(ops,actor):
 var mission=ops.active
 if mission==null or mission.kind not in [ops.AIR,ops.GUNSHIP]:
  if actor!=null:actor.queue_free()
  return null
 if actor==null:
  actor=kit.orbit_gunship(ops.team) if mission.kind==ops.GUNSHIP else kit.strike_aircraft(ops.team)
  add_child(actor)
 if mission.kind==ops.GUNSHIP:
  actor.position=Vector3(mission.pos.x,mission.height,mission.pos.y)
  actor.rotation=Vector3(mission.bank,-mission.dir.angle(),0)
  if sim.in_bounds(mission.pos,16):
   motion.contact(self,mission.pos,mission.dir,25,5)
   motion.contact(self,mission.pos,mission.dir,6,31)
  for j in 2:
   var burst=mission.bursts[j]
   if burst==null or burst.has("drawn"):continue
   burst.drawn=true
   if fog and burst.hidden:continue
   var goal=world(burst.p,1.3 if j else .9)
   var start=motion.aim_gun(actor.get_node("Cannon" if j else "Rapid"),goal,true)
   audio.at(self,burst.gun,burst.p)
   draw_round(start,goal,false,burst.gun,mission.pos,burst.p,null)
  return actor
 var p=ops.jet_position(mission,sim.clock)
 actor.position=Vector3(p.x,mission.height,p.y)
 actor.rotation.y=-mission.dir.angle()
 return actor

var outlines={}
func outline_actor(actor,u):
 if not outlines.has(u.side):
  var mat=ShaderMaterial.new()
  mat.shader=Shader.new()
  mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest;
void vertex(){
 VERTEX+=NORMAL*0.08;
}
void fragment(){
 float behind=texture(scene_depth,SCREEN_UV).r;
 if(behind<=FRAGCOORD.z+0.00015)discard;
 ALBEDO=tint;
 ALPHA=0.64;
}
"""
  mat.set_shader_parameter("tint",Color(kit.TEAM[u.side]))
  outlines[u.side]=mat
 var show=sim.sight.crosses(u.p,u.p+Vector2(cam.global_basis.z.x,cam.global_basis.z.z)*150,cam.global_basis.z.y*150)
 if show==actor.get_meta("outlined",false):return
 actor.set_meta("outlined",show)
 for part in actor.find_children("*","GeometryInstance3D",true,false):
  part.material_overlay=outlines[u.side] if show else null

var announced_tier=1
func sync():
 if announced_tier!=sim.supply.hq_tier[0]:
  announced_tier=sim.supply.hq_tier[0]
  message("HQ Tier 2 unlocked • Armour and specialists" if announced_tier==2 else "HQ Tier 3 unlocked • Drones and advanced weapons")
 sync_radar()
 sync_drones()
 motion.tick(self)
 sync_flags()
 delayed_fire()
 strike_jet=sync_strike_jet(sim.strikes,strike_jet)
 cpu_strike_jet=sync_strike_jet(sim.cpu_strikes,cpu_strike_jet)
 details()
 damage.tick(self)
 for i in clinics.size():
  var h=sim.hospitals[i]
  clinics[i].visible=sim.clinic_active(h) and (not fog or not h.side or sim.visible_at(h.p))
 while fixed_models.size()<sim.posts.size():
  var a=sim.posts[fixed_models.size()]
  var n=at(a.p)
  kit.defence(n,a.i,a.side)
  fixed_models.append(n)
 for i in sim.posts.size():
  var a=sim.posts[i]
  if a.i!=0 and a.hp>0 and not fixed_models[i].has_meta("cleared"):
   var clearance=6 if a.i in [4,5,6,10] else 4
   kit.clear_ground(Rect2(a.p,Vector2.ZERO).grow(clearance))
   fixed_models[i].set_meta("cleared",true)
  if a.has("heading"):fixed_models[i].rotation.y=a.heading
  if a.has("aim_frame"):
   fixed_models[i].get_node("Launcher").global_basis=a.aim_frame
  fixed_models[i].visible=a.hp>0 and (a.i not in [5,6] or a.progress<1) and (not fog or not a.side or (a.i!=0 and sim.visible_at(a.p)))
  paint_plan(fixed_models[i],a.has("invoice"))
  if a.has("invoice"):fixed_models[i].visible=a.side==0
  fixed_models[i].scale.y=1.0 if a.has("invoice") else max(.18,min(a.progress,1))
 while scar_count<sim.scars.size():
  var p=sim.scars[scar_count]
  scar_count+=1
  add_scar(p)
 if last_spot!=sim.visibility_due:
  last_spot=sim.visibility_due
  mask.fill(Color("12213486"))
  survey(sim.bases[0].p,12)
  for mast in sim.posts:
   if mast.i in [1,3,8] and mast.side==0 and mast.progress>=1 and mast.hp>0:survey(mast.p,sim.post_sight(mast))
  for u in sim.army:
   if not u.side and not u.retreat:survey(u.p,u.sight)
  for drone in sim.drones:
   if not drone.side and drone.active:survey(drone.p,sim.UAV_RADIUS)
  mist.update(mask)
  if explore:shroud.update(explored)
  for i in barricades.size():
   var item=barricades[i]
   var w=sim.walls[i]
   if item[2]!=w.side:
    item[0].queue_free()
    item[0]=at(w.p)
    item[2]=w.side
    kit.defence(item[0],5,w.side)
   if item[3]!=null:
    if w.hp<=0 and not item[3].visible and (not fog or sim.visible_at(w.p)):audio.at(self,"collapse",w.p)
    item[3].visible=w.hp<=0
   item[0].visible=sim.walls[i].hp>0 and (not fog or item[2]<=0 or sim.visible_at(item[1]))
 while not sprays.is_empty() and sim.clock-sprays.front().time>2.2:sprays.pop_front()
 effects=effects.filter(func(e):return sim.clock-e[1]<(5.0 if e.size()>2 and e[2] else 2.6))
 sync_yards()
 for pair in buildings:
  var site=pair[0]
  if site.paid and pair[1].get_meta("cleared_at",Vector2.INF)!=site.p:
   kit.clear_ground(sim.supply.footprint(site.p,site.kind).grow(4))
   pair[1].set_meta("cleared_at",site.p)
  if site.kind==6:pair[1].rotation.y=PI if site.p.x>0 else 0.0
  pair[1].position=world(pair[0].p)
  pair[1].visible=pair[0].paid and (not fog or not pair[0].side or sim.visible_at(pair[0].p))
  paint_plan(pair[1],pair[0].has("invoice"))
  if pair[0].has("invoice"):pair[1].visible=pair[0].side==0
  pair[1].scale.y=sim.supply.model_scale(site.kind)*(1.0 if site.has("invoice") else max(.18,site.progress))
 var live={}
 for u in sim.army:
  live[u.id]=u
  if u.get("microwave",false) and actors.has(u.id) and not actors[u.id].has_meta("microwave"):
   actors[u.id].queue_free()
   actors.erase(u.id)
  if u.k=="CRS" and u.rail and actors.has(u.id) and not actors[u.id].has_meta("rail"):
   actors[u.id].queue_free()
   actors.erase(u.id)
  if not actors.has(u.id):
   actors[u.id]=sim.ash.model(kit,u) if u.has("naval") else kit.unit(u)
   add_child(actors[u.id])
  var a=actors[u.id]
  a.visible=not u.has("parked") and (not u.side or (not u.get("cloaked",false) and (not fog or u.seen))) and not indoors(u)
  if a.visible and not u.air and not u.has("naval") and not sim.on_roof(u) and Rect2(-40,-40,1440,860).has_point(unit_screen(u)):
   outline_actor(a,u)
  if u.has("naval"):
   sim.ash.pose(a,u,sim.clock)
   continue
  if u.rail and not a.has_meta("rail"):
   kit.rail_turret(a.get_node("Turret"))
   a.set_meta("rail",true)
  if u.pulse and not a.has_meta("pulse"):
   kit.fit_pulse(a)
   a.set_meta("pulse",true)
  if u.gauss and not a.has_meta("gauss"):
   kit.fit_gauss(a)
   a.set_meta("gauss",true)
  if u.minigun:
   for man in a.get_children():
    if not man.has_node("Gun"):man.add_child(a.get_child(0).get_node("Gun").duplicate())
    var weapon=man.get_node("Gun")
    if not weapon.has_node("Barrels"):kit.rotary(weapon)
    weapon.scale=Vector3.ONE*.74
    weapon.get_node("Stand").visible=false
    weapon.get_node("Barrels").rotation.x=u.angle
  motion.pose(self,u,a)
  if indoors(u):
   var house=sim.walls[u.wall]
   var centre=house.get("facade",house.p+Vector2(0,-16) if house.has("roof") else house.p)
   a.position=world(centre,.35)
  if a.has_meta("aims"):
   var aims=a.get_meta("aims")
   for index in aims.keys():
    var shot=aims[index]
    if sim.clock-shot[2]<.2 and a.get_child(index).visible:
     aim_direct(u,shot[0],shot[1],index)
    else:aims.erase(index)
   if aims.is_empty():a.remove_meta("aims")
  sync_deployment(u,a)
  if not a.visible:a.remove_meta("posed")
 for id in breastworks.keys():
  if not live.has(id) or live[id].hp<=0 or live[id].dig<=0:
   breastworks[id].queue_free()
   breastworks.erase(id)
 for c in sim.crashes:
  live[c.id]=c
  if not actors.has(c.id):
   actors[c.id]=kit.unit(c)
   add_child(actors[c.id])
  var wreck=actors[c.id]
  wreck.visible=not fog or not c.side or sim.visible_at(c.p)
  wreck.position=world(c.p,c.altitude)
  wreck.basis=sim.Air.frame(c)
 motion.contacts.visible_instance_count=motion.contact_count
 for id in actors.keys():
  if not live.has(id):
   actors[id].queue_free()
   actors.erase(id)
 lighting.update(self)
 weapons.update(self)
 selected=selected.filter(func(u):return u.hp>0 and not u.has("aboard"))
 if selected.size()!=1 or selected[0].k!="ENG":construction=false
 if action==90 and not selected.has(caster):action=-1
 for e in beams.duplicate():
  if e[2]=="SNP":e[0].material_override.albedo_color=Color(.88,.87,.83,clamp(e[1]-sim.clock,0,1))
  if sim.clock>=e[1]:
   e[0].queue_free()
   beams.erase(e)
func message(t):
 if diagnostics:diagnostics.event(sim,"message",{"text":t})
 notice=t
 expiry=age+3
func choose(i):
 selected=sim.army.filter(func(u):return u.side==0 and (i==3 or u.lane==i))
func toggle_menu():
 menu_open=not menu_open
 stop_camera()
 dragging=false
 hud.buttons.clear()
 hud.queue_redraw()

func command(i):
 napalm_start=null
 if strategy in [51,52] and not menu_open and i in [-61,-62,-63,-64]:
  var ai=sim.response
  if i==-61:ai.auto_strikes=not ai.auto_strikes
  elif i==-62:ai.auto_reserves=not ai.auto_reserves
  else:ai.floor_index=clampi(ai.floor_index+(1 if i==-64 else -1),0,ai.SUPPORT_FLOORS.size()-1)
  hud.queue_redraw()
  return
 if strategy==15 and not menu_open and (i in [-90,-91,-92,-93,-94,-95,-96,-97] or i<=-1000):
  var f=sim.response.fronts
  if i==-90:hud.fronts_open=not hud.fronts_open
  elif i in [-96,-97]:hud.front_page+=1 if i==-97 else -1
  else:
   if i in [-91,-92,-93]:f.mode[0]=-91-i
   elif i in [-94,-95]:f.percent[0]=clampi(f.percent[0]+(5 if i==-95 else -5),0,100)
   else:
    var id=-1000-i
    if not f.manual[0].erase(id):f.manual[0][id]=true
   sim.response.next_review=sim.clock
  hud.queue_redraw()
  return
 if strategy==59 and i in [-73,-74,-75,-76] and not menu_open:
  var ai=sim.response
  if i==-73:hud.response_open=not hud.response_open
  if i==-74:
   ai.enabled[0]=not ai.enabled[0]
   if not ai.enabled[0]:
    for u in sim.army:
     if u.side==0:ai.clear(u)
  if i==-75:ai.adaptive[0]=not ai.adaptive[0]
  if i==-76:hud.show_reports=not hud.show_reports
  hud.queue_redraw()
  return
 if strategy and not menu_open and i>=-79-hud.LAYERS.size() and i<=-80:
  hud.layer=-80-i
  hud.queue_redraw()
  return
 if strategy==59 and i in [-70,-71,-72] and not menu_open:
  if i==-70:hud.intel_open=not hud.intel_open
  else:hud.sector_index+=1 if i==-72 else -1
  hud.queue_redraw()
  return
 if menu_open:
  match i:
   -1:toggle_menu()
   -2:get_tree().change_scene_to_file("res://Valley.tscn")
   -3:get_tree().change_scene_to_file("res://Setup.tscn")
   -4:get_tree().quit()
  return
 if i==96 and selected.size()==1:
  message(sim.roof_order(selected[0]))
  return
 if i==-1:
  toggle_menu()
  return
 var econ=sim.supply
 if i>=10 and sim.victor>=0:return
 action=-1
 caster=null
 if i in [4,60,61,62,63,64,65,66,67,69,166] and not selected.is_empty() and selected.all(func(v):return v.forced_return):
  message("Retreating to HQ")
  return
 if strategy==52 and i in [45,46,47,48]:
  var issue=sim.strikes.problem(sim,i-45)
  if issue!="":
   message(issue)
   return
  strike_choice=i-45
  strike_origin=null
  message("Click the target on the strategy map")
  return
 if strategy==51 and i in [54,55,56,57]:
  reserve_lane=i-55
  return
 if strategy==51 and i in [96,97,98,99]:
  var result=sim.call_reserves(i-96,reserve_lane)
  if result is String:message(result)
  else:
   selected=result
   sync()
   message("Reinforcements selected   /   "+["North","Centre","South"][selected[0].lane])
  return
 if i==-34:
  inspect_site(econ.HQ)
  return
 if i==-35:
  message(econ.upgrade_hq(0))
  return
 if i==-36:
  econ.auto_hq[0]=not econ.auto_hq[0]
  return
 if i==-31:
  message(econ.recruit(0,"ENG",lane,false,econ.HQ))
  return
 if i==-33 and sim.ocean:
  if not econ.auto_train[0]:message("Enable Auto recruit in Base first")
  else:econ.auto_fleet[0]=not econ.auto_fleet[0]
  return
 if i==-32 and sim.ocean:
  placing=18
  if not strategy and construction:
   caster=selected[0]
   construction=false
   action=90
  elif not strategy:strategy=10
  message("Place a dock on the shoreline")
  return
 if i==-26:
  var dock=econ.yards[0][facility if facility>=0 else 6].p
  command(58)
  focus=world(dock-Vector2(signf(dock.x)*31,0))
  cam.size=70
  aim()
  return
 if i==-25:
  hud.harbour=not hud.harbour
  hud.set_extent(sim.extent)
  hud.sectors.clear()
  return
 if i==-20:
  inspect_site(6)
  return
 if i==-27:
  message(econ.recruit(0,"GUN",1,false,facility if facility>=0 else 6))
  return
 if i in [-21,-22,-23]:
  message(econ.recruit(0,econ.FLEET[-21-i],1,false,facility if facility>=0 else 6))
  return
 if i==-24:
  message(econ.recruit(0,"DRN",lane,false,facility))
  return
 if not strategy and i in [162,163,164,sim.MINE_ACTION]:
  if selected.size()!=1 or selected[0].k!="DRN":return
  var team=selected[0]
  if i==164:
   team.auto_drone=not team.auto_drone
   return
  if i==sim.MINE_ACTION:
   if econ.hq_tier[0]<3:
    message("Mine drones unlock at HQ Tier 3")
    return
   if sim.mine_count(0)>=sim.MINE_LIMIT:
    message("Mine drone limit reached")
    return
  if team.drone_ready>sim.clock:
   message("Drone ready in %ds"%ceili(team.drone_ready-sim.clock))
   return
  caster=team
  action=i
  team.auto_drone=false
  if i==sim.MINE_ACTION:
   message("Mine • place within %d m • %d m trigger • no expiry"%[sim.MINE_RANGE,sim.MINE_RADIUS])
   return
  message("Select infantry, ground vehicle or area" if i==162 else "Choose surveillance area • manual mode")
  return
 if i==53:
  message(econ.recruit(0,"JET",lane,false,facility))
  return
 if i in [-10,-11,-12]:
  build_group=-i-10
  placing=-1
  expiry=0
  return
 if i==90:
  construction=not construction
  return
 if i in [91,92]:
  queue_page=max(0,queue_page+(1 if i==92 else -1))
  return
 if i in [10,15,50,51,52,59,58,0,1,2,3]:
  facility=-1
  construction=false
  queue_page=0
 if i in [10,15,50,51,52,59,58]:
  stop_camera()
  facing_press_group=[]
  dragging=false
  placing=-1
  strike_choice=-1
  strike_origin=null
  if i==58:
   hud.magnified=false
   hud.set_extent(sim.extent)
  strategy=0 if i==58 else i
  expiry=0
  return
 if i>=100 and (strategy or i not in [160,161,166,236]):
  for t in sim.teams:
   if t.side==0 and t.id==i-100:
    selected=t.members.duplicate()
    placing=-1
    message("Right-click the map to redirect this platoon")
  return
 if i==236 and selected.size()==1:
  action=236
  caster=selected[0]
  message("Click the ground to unload on arrival")
  return
 if i==36 and selected.size()==1:
  message(sim.Air.cargo_action(sim,selected[0]))
  return
 if i<=-400 and i>-400-econ.autonomous.size() and production_tab==7:
  message(econ.recruit(0,econ.autonomous[-400-i],lane,false,facility))
  return
 if i in [-38,-39]:
  var kind=econ.FOUNDRY if i==-39 else econ.FACTORY
  var factory=econ.foundries[0] if i==-39 else econ.factories[0]
  if factory!=null and factory.paid:
   inspect_site(factory.index)
   return
  var reason=econ.factory_error(0,kind)
  if reason!="":
   message(reason)
   return
  if construction and not strategy:
   caster=selected[0]
   construction=false
   action=90
  elif not strategy:strategy=10
  placing=kind+11
  message("Place Foundry on the map" if i==-39 else "Place Drone Factory on the map")
  return
 if i==-30:
  message(econ.upgrade_radar(0))
  sync_radar()
  sync()
  return
 if i==-29 and not construction:
  if econ.radar[0]!=null and econ.radar[0].paid:
   message("Radar already ordered")
   return
  if not strategy:strategy=10
  placing=17
  message("Place radar on the map")
  return
 if not strategy and construction and (i in [-29,40,41,42,43,44,45,35] or (i>=70 and i<80)):
  placing=17 if i==-29 else 16 if i==45 else 15 if i==35 else i-30 if i<70 else i-70
  caster=selected[0]
  construction=false
  action=90
  message("Click terrain to build   /   Right click cancels")
  return
 if (i>=70 and i<80) or i==35:
  placing=15 if i==35 else i-70
  message("Place "+sim.WORKS[10 if placing==15 else placing]+" on the map")
  return
 if i==69:
  var release=sim.deployment_action(selected)=="Undeploy"
  for u in selected:
   if not u.tank and (u.dig>=0)==release:message(sim.ability(u,69,u.p))
  return
 if i==68:
  sim.reserve_grenades=not sim.reserve_grenades
  message("All rifle platoons reserve grenades for you" if sim.reserve_grenades else "Automatic grenades restored")
  return
 if i==166 and selected.size()==1:
  message(sim.toggle_cloak(selected[0]))
  return
 if i==67 and selected.size()==1:
  var u=selected[0]
  u.silent=not u.silent
  if u.silent and u.pursuit:
   u.pursuit=0
   u.target=u.p
  message("Holding fire" if u.silent else "Weapons free")
  return
 if i in [60,61,62,63,64,66,160,161]:
  if selected.is_empty():return
  caster=selected[0]
  action=i
  message({160:"Choose bomb target",161:"Drag a napalm run up to 90 m",60:"Click a spotted enemy",61:"Choose frag target • auto approach",62:"Choose smoke target • auto approach",63:"Left click to aim   /   Esc cancels",64:"Choose a wounded soldier",66:"Choose a damaged friendly building or vehicle"}[i])
  return
 if i==65:
  for u in selected:
   if u.forced_return:continue
   sim.order([u],u.p)
   u.hold=true
  message("Hold position")
  return
 if i==49 and sim.clock==0:
  get_tree().change_scene_to_file("res://Setup.tscn")
  return
 if i==-505:
  message(econ.recruit(0,"4WD",lane,false,facility))
  return
 if i==-40:
  message(econ.recruit(0,"FLK",lane,false,facility))
  return
 if i>=20 and i<35:
  message(econ.recruit(0,econ.TYPES[i-20],lane,false,facility))
  return
 if i==95 or (i>=80 and i<=83):
  facility=-1
  queue_page=0
  if not strategy:strategy=10
  production_tab=4 if i==95 else i-80
  placing=-1
  expiry=0
  return
 if i==84:
  econ.auto_research[0]=not econ.auto_research[0]
  return
 if i in hud.RESEARCH_IDS:
  message(econ.research(0,hud.RESEARCH_IDS.find(i)))
  return
 if i>=40 and i<40+econ.POSTS.size():
  if i not in [40,41,43] and econ.yards[0][i-40].progress>0:
   message("Construction already started")
   return
  if not strategy:strategy=10
  placing=16 if i==45 else i-30
  message("Place "+econ.POSTS[i-40]+" on the map")
  return
 match i:
  0,1,2,3:
   placing=-1
   choose(i)
  4:
   sim.order(selected,null)
   message("Automatic assignments restored")
  5:
   for u in selected:
    if u.k=="JET":u.park_after=true
    sim.retreat_to_hq(u)
   message("Returning to airfield" if selected.all(func(v):return v.air) else "Retreat to HQ" if selected.any(func(v):return not v.tank) else "Returning to HQ for refit")
  6:
   paused=not paused
  7:rate=1 if rate==4 else rate*2
  8:reset_camera()
  9:get_tree().change_scene_to_file("res://Setup.tscn")
  16:page=max(0,page-1)
  17:page+=1
  18:
   if not Pref.dev or radar_level==3:return
   fog=not fog
   last_spot=-1
   sync()
  19:
   if not Pref.dev or radar_level>=2:return
   explore=not explore
   last_spot=-1
   sync()
  11:econ.auto_build[0]=not econ.auto_build[0]
  12:econ.auto_train[0]=not econ.auto_train[0]
  13:lane=(lane+2)%4-1
  14:message(econ.cancel(0,facility))
var camera_keys={}
var middle_down=false

func stop_camera():
 camera_keys.clear()
 middle_down=false

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  stop_camera()
  facing_press_group=[]
  dragging=false

func repair_at(pos):
 var score=32
 var best=null
 for a in sim.army+sim.posts+sim.supply.yards[0]+sim.bases:
  if not sim.repairable(a,0):continue
  var dist=minf(pos.distance_to(screen(a.p,1)),pos.distance_to(screen(a.p,3)))
  if a.has("index") and sim.supply.footprint(a.p,a.kind).has_point(ground(pos)):dist=0
  if dist<score:
   score=dist
   best=a
 return best

func enemy_at(pos):
 var best=null
 var score=INF
 var pixels=cam_scale()
 for v in sim.army+sim.targets_sites:
  if not sim.selectable_enemy(v):continue
  var centre=unit_screen(v)
  var delta=pos.distance_to(centre)
  var label=centre-Vector2(0,15)
  if v.has("i"):label=screen(v.p,[.5,2.6,7,3.6,4.5,0,0,0,0,0,4,2][v.i])-Vector2(0,9)
  var distance=minf(delta,pos.distance_to(label))
  var hit=distance<=23
  # Only project individual soldiers for squads near the pointer.
  if not v.has("i") and delta<32+pixels*14:
   if v.tank:
    var half={"CRS":10,"GUN":6,"DDG":7.5,"LST":5.5,"HT":3.2,"AH":4,"TH":4,"JET":5}.get(v.k,2.4)
    var axis=Vector2.from_angle(-actors[v.id].rotation.y) if actors.has(v.id) else v.dir
    var h=v.altitude if v.air else 1.3
    var line=Geometry2D.get_closest_point_to_segment(pos,screen(v.p-axis*half,h),screen(v.p+axis*half,h))
    var hull=pos.distance_to(line)
    if hull<=maxf(14,pixels*(2.1 if v.has("naval") else 1.55)):
     hit=true
     distance=minf(distance,hull+delta*.04)
   elif actors.has(v.id) and not indoors(v):
    for man in actors[v.id].get_children():
     if not man.visible:continue
     var foot=cam.unproject_position(man.global_position)
     var head=cam.unproject_position(man.global_position+Vector3.UP*(.5 if v.prone else 1.65))
     var gap=pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,foot,head))
     if gap<=maxf(12,pixels*.55):
      hit=true
      distance=minf(distance,gap+2)
  if hit and distance<score:
   score=distance
   best=v
 if best==null and action==60:
  var ground_point=ground(pos)
  var lot=sim.ash.street_at(cam.project_ray_origin(pos),cam.project_ray_normal(pos),ground_point) if city else null
  if lot==null:
   for w in sim.walls:
    if w.has("building_id") and w.hp>0 and (w.p.distance_to(ground_point)<3 or (w.has("roof") and w.p.distance_to(ground_point+Vector2(0,16))<12)):
     lot=w
     break
  if lot!=null:
   var house=sim.house_target(lot)
   if sim.selectable_enemy(house):return house
 return best

func cancel_strike():
 strike_choice=-1
 strike_origin=null
 message("Strike targeting cancelled")

func map_order(button):
 var p=hud.map_point(mouse)
 if strategy==52 and strike_choice>=0:
  if button==MOUSE_BUTTON_RIGHT:
   cancel_strike()
   return
  if button!=MOUSE_BUTTON_LEFT or not hud.MAP.has_point(mouse):return
  var target=p if strike_origin==null else strike_origin
  var issue=sim.strikes.problem(sim,strike_choice,target,fog)
  if issue!="":
   message(issue)
   return
  if strike_choice==sim.strikes.AIR and strike_origin==null:
   strike_origin=p
   message("Click again to set the flight direction")
   return
  var axis=p-target if strike_origin!=null else Vector2.RIGHT
  var result=sim.strikes.request(sim,strike_choice,target,axis,fog)
  if result!="":
   message(result)
   return
  message(sim.strikes.SPECS[strike_choice].title+" inbound")
  strike_choice=-1
  strike_origin=null
  return
 if button==MOUSE_BUTTON_RIGHT and placing>=0:
  placing=-1
  message("Placement cancelled")
  return
 if not hud.MAP.has_point(mouse):return
 if button==MOUSE_BUTTON_LEFT:
  if placing>=0:
   var result=sim.place(p,placing)
   message(result)
   if result.begins_with("Queued") or result.begins_with("Placed"):
    placing=-1
    sync()
   return
  if ocean:
   var closest=6.0
   var vessel=null
   for v in sim.army:
    if v.side or not v.has("naval"):continue
    var distance_px=mouse.distance_to(hud.map_xy(v.p))
    if distance_px<closest:
     vessel=v
     closest=distance_px
   if vessel!=null:
    selected=[vessel]
    facility=-1
    return
  var site=site_at(mouse,true)
  if site>=0:
   inspect_site(site)
   return
  facility=-1
  for a in sim.points+sim.supply.depots:
   if mouse.distance_to(hud.map_xy(a.p))<14:
    sim.priorities[a.p]=(sim.priorities.get(a.p,1)+1)%5
    message("Priority  /  "+hud.PRIORITY[sim.priorities[a.p]])
    return
  var nearby=null
  var distance=4
  for u in sim.army:
   if not u.side and u.p.distance_to(p)<distance:
    distance=u.p.distance_to(p)
    nearby=u
  if nearby!=null:selected=[nearby]
  else:
   focus=Vector3(p.x,0,p.y)
   cam.size=min(cam.size,58)
   aim()
   command(58)
 elif button==MOUSE_BUTTON_RIGHT:
  if selected.is_empty():
   message("Choose a front or platoon first")
   return
  var unfinished_site=construction_at(mouse,true)
  if unfinished_site!=null:
   message(sim.resume_build(selected[0],unfinished_site))
   return
  var ferry=group_ship(mouse,true)
  if ferry!=null:
   board_group(ferry)
   return
  if ocean and selected.size()==1:
   var u=selected[0]
   if u.k=="CRS" and Input.is_key_pressed(KEY_SHIFT):
    message(sim.ability(u,63,p))
    return
   for v in sim.army:
    if v==u or v.side or mouse.distance_to(hud.map_xy(v.p))>6:continue
    var ship=u if u.k=="LST" else v
    var rider=v if u.k=="LST" else u
    if sim.Navy.can_board(ship,rider):
     message(sim.Navy.pickup(sim,ship,rider))
     selected=[ship]
     return
   if u.k=="LST" and not u.manifest.is_empty():
    sim.order([u],p)
    message("Sailing" if sim.ash.water(p) else "Landing at the shoreline")
    return
  if ocean and selected.all(func(v):return v.has("naval")):
   begin_facing(p)
   return
  var site=site_at(mouse,true)
  if site>=0:
   inspect_site(site)
   return
  facility=-1
  for a in sim.points+sim.supply.depots:
   if mouse.distance_to(hud.map_xy(a.p))<14:p=a.p
  if selected.all(func(v):return v.forced_return):
   message("Retreating to HQ")
   return
  begin_facing(p)

func unit_screen(v):
 if city and v.has("wall") and sim.on_roof(v):
  return screen(v.p+Vector2(0,-10),sim.walls[v.wall].roof+1)
 return screen(v.p,v.altitude if v.get("air",false) else 1)

func tower_at(pos,roof_only=false):
 var origin=cam.project_ray_origin(pos)
 var ray=cam.project_ray_normal(pos)
 var best=-1
 var top=0
 for i in sim.walls.size():
  var w=sim.walls[i]
  if w.hp<=0 or not w.has("roof"):continue
  var center=w.p+Vector2(0,-16)
  var hit=origin+ray*((w.roof-origin.y)/ray.y)
  var offset=(Vector2(hit.x,hit.z)-center).abs()
  if offset.x<=11 and offset.y<=11 and w.roof>top:
   best=i
   top=w.roof
  elif not roof_only and best<0:
   var body=AABB(Vector3(center.x-11,0,center.y-11),Vector3(22,w.roof,22))
   if body.intersects_ray(origin,ray)!=null:best=i
 return best

func transport_at(pos,u):
 if ocean and not u.retreat:
  for v in sim.army:
   if v.side!=u.side or v==u:continue
   var ship=u if u.k=="LST" else v
   var rider=v if u.k=="LST" else u
   if not sim.Navy.can_board(ship,rider):continue
   if minf(pos.distance_to(unit_screen(v)),pos.distance_to(unit_screen(v)-Vector2(0,15)))<24:return ["load",ship,rider]
  if u.k=="LST" and not u.manifest.is_empty():
   var point=ground(pos)
   if not sim.ash.water(point):return ["unload",u,point]
 if u.retreat or u.hp<=0 or (u.tank and u.k not in ["TH","IFV"]):return []
 if u.k in ["TH","IFV"] and u.cargo!=null:
  if pos.distance_to(screen(u.p,u.get("altitude",1)))<24 or pos.distance_to(screen(u.p))<17:
   return ["unload",u] if not u.moving else ["hover",u]
  if u.has("second"):return []
 var best=[]
 var radius=21.0
 for v in sim.army:
  if v.side!=u.side or v.hp<=0 or v.retreat:continue
  var heli=u if u.k in ["TH","IFV"] else v
  var squad=v if u.k in ["TH","IFV"] else u
  if heli.k not in ["TH","IFV"] or heli.has("second") or not sim.Air.eligible(heli,squad):continue
  var point=screen(v.p,v.altitude if v.air else 1)
  var dist=minf(pos.distance_to(point),pos.distance_to(point-Vector2(0,15)))
  if dist<radius:
   radius=dist
   best=["load",heli,squad]
 return best

func board_group(ship):
 var result="No room for these units"
 for v in selected:
  if sim.Navy.can_board(ship,v):result=sim.Navy.pickup(sim,ship,v)
 selected=[ship]
 message(result)

func group_ship(pos,strategic):
 if not ocean or selected.size()<2:return null
 for ship in sim.army:
  if ship.k!="LST" or ship.side or selected.has(ship):continue
  var xy=hud.map_xy(ship.p) if strategic else unit_screen(ship)
  if pos.distance_to(xy)<(6 if strategic else 25):return ship
 return null

func construction_at(pos,strategic=false):
 if selected.size()!=1 or selected[0].k!="ENG":return null
 var point=hud.map_point(pos) if strategic else ground(pos)
 var best=INF
 var result=null
 for site in sim.supply.yards[0]+sim.posts:
  if not sim.unfinished(site):continue
  var distance=pos.distance_to(hud.map_xy(site.p) if strategic else screen(site.p))
  if not strategic:
   distance=minf(distance,pos.distance_to(screen(site.p,1.6)))
   if site.has("index") and sim.supply.footprint(site.p,site.kind).has_point(point):distance=0
  if distance<best and distance<=(9 if strategic else 22):
   result=site
   best=distance
 return result

func order_at(pos,shift=false):
 var p=ground(pos)
 for site in sim.points+sim.supply.depots:
  if screen(site.p).distance_to(pos)<26 or screen(site.p,3).distance_to(pos)<22:p=site.p
 if shift:return ["aim",p]
 var enemy=enemy_at(pos)
 if enemy!=null:return ["attack",enemy]
 var unfinished_site=construction_at(pos)
 if unfinished_site!=null:return ["build",unfinished_site]
 var ferry=group_ship(pos,false)
 if ferry!=null:return ["load",ferry]
 if selected.size()==1:
  var selected_unit=selected[0]
  if city:
   var tower=tower_at(pos,selected_unit.air)
   if tower>=0:
    if selected_unit.k=="TH" and selected_unit.cargo!=null and not selected_unit.retreat:
     return ["drop",tower] if sim.roof_free(tower) else ["occupied",tower]
    if selected_unit.k in ["RIF","MG","ENG","SNP","AT","HVI"]:
     if sim.army.any(func(v):return v.side==0 and v.wall==tower and v.id!=selected_unit.id):return ["blocked",sim.walls[tower]]
     return ["garrison",sim.walls[tower]]
  var cargo=transport_at(pos,selected[0])
  if cargo:return cargo
 if selected.size()==1 and selected[0].k in ["RIF","MG","ENG","SNP","AT","HVI"]:
  if city:
   var lot=sim.ash.street_at(cam.project_ray_origin(pos),cam.project_ray_normal(pos),p)
   if lot!=null:
    if sim.army.any(func(a):return a.id!=selected[0].id and a.wall==lot.get("index",-2) and a.side==0 and a.hp>0):return ["blocked",lot]
    return ["garrison",lot]
  var radius=minf(34,cam_scale()*1.65)
  for i in sim.walls.size():
   var w=sim.walls[i]
   if not sim.enterable(w) or w.hp<=0 or p.distance_to(w.p)>6:continue
   if p.distance_to(w.p)>2.45 and screen(w.p,1.65).distance_to(pos)>radius:continue
   if w.side==1 and fog and not sim.visible_at(w.p):continue
   if sim.army.any(func(a):return a.id!=selected[0].id and a.wall==i and a.side==0 and a.hp>0):return ["blocked",w]
   return ["garrison",w]
 return ["move",p]

func pointer_kind():
 if strategy and strategy!=52 and placing<0 and hud.MAP.has_point(mouse) and construction_at(mouse,true)!=null:return "build"
 if strategy or dragging or middle_down or sim.victor>=0 or selected.is_empty():return ""
 if hud.over_ui(mouse):return ""
 if action==90:return "move" if sim.site_error(ground(mouse),placing)=="" else "blocked"
 if action==66:return "repair" if repair_at(mouse)!=null else "blocked"
 if action==64:return "aid"
 if action==sim.MINE_ACTION and sim.mine_error(0,ground(mouse))!="":return "blocked"
 if action==60:return "attack"
 if action>=0:return "aim"
 var kind=order_at(mouse,Input.is_key_pressed(KEY_SHIFT))[0]
 return "unload" if kind=="drop" else "blocked" if kind in ["hover","occupied"] else kind

func _exit_tree():
 if diagnostics:
  sim.diagnostics=null
  diagnostics.close(self)
  diagnostics=null
 pointers.show("")

func _input(e):
 if not facing_press_group.is_empty():
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and not e.pressed:
   mouse=e.position
   end_facing(mouse)
   return
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
   facing_press_group=[]
   message("Move cancelled")
   return
  var new_order=e is InputEventKey and e.pressed and e.keycode in [KEY_B,KEY_F,KEY_R,KEY_TAB,KEY_P,KEY_1,KEY_2,KEY_3,KEY_4]
  if new_order or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
   facing_press_group=[]
 if diagnostics and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
  diagnostics.event(sim,"marker",{"selected":selected.map(func(u):return u.id)})
  message("Diagnostic marker saved")
  diagnostics.sample(self)
  return
 if menu_open:
  if e is InputEventMouse:mouse=e.position
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:toggle_menu()
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
   for id in hud.buttons:
    if hud.buttons[id].has_point(mouse):
     command(id)
     return
  return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F11,KEY_M]:
  var index=0 if e.keycode==KEY_F11 else 5
  var result=Pref.toggle(get_window(),index)
  if result!=OK:message("Settings could not be saved")
  elif index==5:message("Sound on" if Pref.values[5] else "Sound off")
  return
 if strategy:
  if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
   var inward=e.button_index==MOUSE_BUTTON_WHEEL_UP
   if inward and hud.magnified:
    var anchor=hud.map_point(e.position) if hud.MAP.has_point(e.position) else Vector2(focus.x,focus.z)
    command(58)
    cam.size=MAX_ZOOM
    focus=world(anchor)
    aim()
   else:
    hud.magnified=inward
    hud.set_extent(sim.extent)
   return
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode==KEY_ESCAPE and strike_choice>=0:
    cancel_strike()
   elif e.keycode==KEY_ESCAPE and placing>=0:
    placing=-1
    message("Placement cancelled")
   elif e.keycode in [KEY_ESCAPE,KEY_B]:command(58)
   elif e.keycode==KEY_L:command(-80-(hud.layer+1)%hud.LAYERS.size())
   elif e.keycode==KEY_P:command(15)
   elif e.keycode>=KEY_1 and e.keycode<=KEY_4:command(e.keycode-KEY_1)
   elif e.keycode==KEY_F:command(4)
   elif e.keycode==KEY_R:command(5)
  if e is InputEventMouse:mouse=e.position
  if e is InputEventMouseButton and e.pressed:
   if e.button_index==MOUSE_BUTTON_LEFT:
    for id in hud.buttons:
     if hud.buttons[id].has_point(mouse):
      command(id)
      return
   map_order(e.button_index)
  return
 if e is InputEventKey and not e.echo:
  if e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_T,KEY_G]:
   if e.pressed:camera_keys[e.keycode]=true
   else:camera_keys.erase(e.keycode)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE:
  middle_down=e.pressed
 if e is InputEventKey and e.pressed and not e.echo:
  var index=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_F,KEY_R,0,0,KEY_HOME,KEY_N,KEY_B].find(e.keycode)
  if index>=0 and index not in [6,7]:command(index)
  if e.keycode==KEY_P:command(15)
  if e.keycode==KEY_ESCAPE:
   stop_camera()
   if action>=0:
    action=-1
    expiry=0
   else:
    selected=[]
    facility=-1
    construction=false
   dragging=false
 if e is InputEventMouseMotion:
  mouse=e.position
  if middle_down and e.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
   pan(plane_point(mouse-e.relative)-plane_point(mouse))
 if not e is InputEventMouseButton:return
 mouse=e.position
 if facility<0 and not construction and not dragging and hud.mini_rect().has_point(mouse):
  if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
   var dest=hud.mini_world(hud.mini_transform().affine_inverse()*mouse)
   focus=Vector3(dest.x,0,dest.y)
   aim()
  return
 if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  for i in hud.buttons:
   if hud.buttons[i].has_point(mouse):
    command(i)
    return
  if hud.over_ui(mouse):return
  if action>=0:
   if action==236:
    if selected.has(caster):
     var feedback=sim.Air.deliver(sim,caster,ground(mouse))
     message(feedback)
     if not caster.has("delivery"):return
   elif action==90:
    var result=sim.engineer_place(caster,ground(mouse),placing)
    message(result)
    if not (result.begins_with("Queued") or result.begins_with("Placed")):return
    placing=-1
    sync()
   elif action==162 and caster!=null and selected.has(caster):
    var enemy=enemy_at(mouse)
    if enemy==null:message(sim.ability(caster,162,ground(mouse)))
    else:message(sim.focus_fire([caster],enemy).message)
   elif action==60:
    var result=sim.focus_fire(selected,enemy_at(mouse))
    message(result.message)
    if not result.ok:return
   elif action==161:
    napalm_start=ground(mouse)
    return
   elif action==66 and caster!=null:
    var job=repair_at(mouse)
    if job==null:return
    message(sim.ability(caster,66,job.p))
   elif caster!=null and selected.has(caster):message(sim.ability(caster,action,ground(mouse)))
   action=-1
   return
  dragging=true
  origin=mouse
 elif e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and action==161 and napalm_start!=null:
  if selected.has(caster):
   message(sim.ability(caster,161,napalm_start))
   if caster.has("payload"):caster.fire_line=(napalm_start+(ground(mouse)-napalm_start).limit_length(90)).clamp(-sim.extent,sim.extent)
  napalm_start=null
  action=-1
 elif e.button_index==MOUSE_BUTTON_LEFT and dragging and not e.pressed:
  dragging=false
  var rect=Rect2(origin,mouse-origin).abs()
  var choice=[]
  var best=24.0
  for u in sim.army:
   if u.side:continue
   var pp=unit_screen(u)
   if rect.size.length()>6:
    if rect.has_point(pp):choice.append(u)
   else:
    var d=min(mouse.distance_to(pp),mouse.distance_to(pp+Vector2(0,-15)))
    if d<best:
     choice=[u]
     best=d
  if city and choice.is_empty() and rect.size.length()<=6:
   var tower=tower_at(mouse)
   if tower>=0:choice=sim.army.filter(func(v):return v.side==0 and v.wall==tower and sim.inside(v))
   else:
    var lot=sim.ash.street_at(cam.project_ray_origin(mouse),cam.project_ray_normal(mouse),ground(mouse))
    if lot!=null and lot.has("index"):
     choice=sim.army.filter(func(v):return not v.side and v.wall==lot.index and sim.inside(v))
  facility=-1
  construction=false
  if rect.size.length()<=6:
   var site=site_at(mouse,false)
   var center=sim.bases[0].p if site==sim.supply.HQ or site<0 else sim.supply.yards[0][site].p
   if site>=0 and (choice.is_empty() or min(mouse.distance_to(screen(center,5 if site==sim.supply.HQ else 3)),mouse.distance_to(screen(center,1.7)))<best):
    inspect_site(site)
    return
  if not e.shift_pressed:selected=[]
  for u in choice:
   if not selected.has(u):selected.append(u)
 elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
  if action==60 and not hud.over_ui(mouse):
   var enemy=enemy_at(mouse)
   if enemy!=null:
    var result=sim.focus_fire(selected,enemy)
    message(result.message)
    if result.ok:action=-1
    return
  if action>=0:
   action=-1
   message("Cancelled")
   return
  if hud.over_ui(mouse):return
  if selected.is_empty():
   message("Select blue squads first")
   return
  if selected.all(func(v):return v.forced_return):
   message("Retreating to HQ")
   return
  var context=order_at(mouse,e.shift_pressed)
  var p=context[1]
  if context[0]=="build":
   message(sim.resume_build(selected[0],p))
   return
  if context[0] in ["drop","occupied"]:
   message(sim.drop_order(selected[0],p))
   return
  if context[0]=="load":
   if context.size()==2:
    board_group(p)
    return
   selected=[p]
   message(sim.Navy.pickup(sim,p,context[2]) if p.k=="LST" else sim.Air.request_pickup(sim,p,context[2]))
   return
  if context[0]=="unload" and p.k=="LST":
   sim.order([p],context[2])
   message("Landing at the nearest shore")
   return
  if context[0] in ["unload","hover"]:
   message(sim.Air.cargo_action(sim,p))
   return
  if context[0]=="aim":
   var result="Select an MG, mortar or artillery crew"
   for u in selected:
    if u.k in ["MTR","ART","RKT","MG","CRS"]:result=sim.ability(u,63,p)
   message(result)
   return
  if context[0]=="blocked":
   message("Friendly squad already assigned")
   return
  if context[0]=="garrison":
   if p.has("district") and not p.has("index"):
    p.index=sim.walls.size()
    sim.walls.append(p)
    var marker=at(p.p)
    kit.box(0,.16,0,1.7,.3,.62,"d0a846")
    kit.flush(marker)
    barricades.append([marker,p.p,-1,null])
   sim.order(selected,p.p)
   selected[0].wall=sim.walls.find(p)
   message("Assault position" if p.get("occupant",-1)==1 else "Occupy position")
   return
  if context[0]=="attack":
   message(sim.focus_fire(selected,p).message)
   return
  begin_facing(p)
 elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN and cam.size>=MAX_ZOOM-.01:
   var now=Time.get_ticks_msec()
   zoom_steps=zoom_steps+1 if now-last_limit<1250 else 1
   if zoom_steps>=5:
    zoom_steps=0
    last_limit=-2000
    command(10)
    return
   last_limit=now
  else:
   last_limit=-2000
   zoom_steps=0
  var point=plane_point(mouse)
  cam.size=clampf(cam.size*(.84 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.19),13,MAX_ZOOM)
  pan(point-plane_point(mouse))
func axis(a,b):
 return float(camera_keys.has(a))-float(camera_keys.has(b))
func _process(dt):
 if diagnostics:diagnostics.frame(self)
 audio.update(self,dt)
 if menu_open:
  pointers.show("")
  hud.queue_redraw()
  return
 age+=dt
 conditions.visible=not strategy
 if not paused and sim.victor<0:conditions.advance(dt*rate)
 if action>=0 and not selected.has(caster):action=-1
 if not strategy:
  var turn=axis(KEY_E,KEY_Q)
  var tilt=axis(KEY_T,KEY_G)
  var move=Vector2(axis(KEY_D,KEY_A),axis(KEY_S,KEY_W))
  if turn or tilt or not move.is_zero_approx():
   yaw+=dt*turn
   pitch=clampf(pitch+dt*tilt,.39,1.48)
   pan(move.rotated(-yaw)*dt*cam.size*.72)
 if not paused and sim.victor<0:
  accumulator+=min(dt,.18)*rate
  var advanced=accumulator>=.05
  sim.response.targeting=strike_choice if strategy==52 else -1
  while accumulator>=.05:
   var t=Time.get_ticks_usec() if diagnostics else 0
   sim.step(.05)
   if diagnostics:diagnostics.timing(t,false)
   accumulator-=.05
  if advanced:
   var t=Time.get_ticks_usec() if diagnostics else 0
   sync()
   if diagnostics:diagnostics.timing(t,true)
  if strategy and sim.victor>=0:
   strategy=0
   placing=-1
   hud.buttons.clear()
 if (cam.cull_mask==0)!=bool(strategy):cam.cull_mask=0 if strategy else 1048575
 pointers.show(pointer_kind(),Pref.values[3]*.01)
 hud.queue_redraw()

func cam_scale():
 return 800.0/cam.size
