extends Node3D

static var crater=true
static var size_choice=2
static var quick=false
static var hq_only=false
var sim=preload("res://battle.gd").new(crater,size_choice,quick,hq_only)
var kit=preload("res://models.gd").new()
var audio=preload("res://audio.gd").new()
var cam=Camera3D.new()
var hud=preload("res://command.gd").new()
var focus=Vector3.ZERO
var yaw=.33
var pitch=.86
var paused=true
var rate=1
var selected=[]
var dragging=false
var origin=Vector2.ZERO
var mouse=Vector2.ZERO
var actors={}
var economy=false
var roster=false
var build_menu=false
var placing=-1
var clinics=[]
var fixed_models=[]
var scar_count=0
var page=0
var fog=true
var explore=true
var explored=Image.create(352,240,false,Image.FORMAT_RGBA8)
var mask=Image.create(352,240,false,Image.FORMAT_RGBA8)
var mist
var last_spot=-1.0
var effects=[]
var barricades=[]
var lane=-1
var buildings=[]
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
 if sim.ash:
  for i in 5:hit=start+ray*(sim.ash.height(Vector2(hit.x,hit.z))-start.y)/ray.y
 return Vector2(hit.x,hit.z)
func at(p):
 var n=Node3D.new()
 add_child(n)
 n.position=world(p)
 return n
func wall(p,_s):
 var post=at(p)
 if _s<0:
  kit.box(0,1,0,3,2,2.6,"685853")
  kit.box(0,2,0,3.3,.2,2.9,"302d30")
  for z in [-1.31,1.31]:kit.box(0,1.35,z,2.75,.46,.12,"221d1d")
  for i in 5:
   kit.box(-1.25+i*.62,2.25,-1.29,.48,.35+(i%3)*.21,.22,"877263")
   for d in [-1,1]:kit.box(-1.4+i*.71,1.1,d*1.35,.15,1.9,.19,"a18b72")
  for j in 3:kit.box(-.82+j*.36,2.28,.33,.25,.3,1.2,"3d3936")
  kit.box(.9,2.5,.7,.45,1,.45,"944e36")
  kit.flush(post)
 else:kit.wall(post)
 barricades.append([post,p,_s])
func wreck(p,tank):
 if fog and not sim.visible_at(p):return
 if tank:effects.append([p,sim.clock])
 if tank:audio.play("wreck",focus.distance_to(world(p)))
 var node=at(p)
 kit.box(0,.05,0,2.4 if tank else 1.1,.1,1.8 if tank else .7,"514632",p.x)
 if tank:kit.box(0,.38,0,1.7,.66,1.2,"323333",p.x)
 kit.flush(node)
func trace(a,b,gun):
 if gun=="wreck":
  effects.append([a,sim.clock])
  audio.play("wreck",focus.distance_to(world(a)))
  return
 audio.play(gun,focus.distance_to(world(a)))
 if gun in ["AT","MTR"]:return
 var n=MeshInstance3D.new()
 var shape=BoxMesh.new()
 var thick=.085 if gun in ["HT","LT","SNP"] else .043
 shape.size=Vector3(thick,thick,max(.01,a.distance_to(b)))
 n.mesh=shape
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("ffca55" if gun=="MG" else "fff6b7")
 if gun=="SNP":mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 n.material_override=mat
 add_child(n)
 n.position=world(a,1.1).lerp(world(b,1.1),.5)
 if a.distance_to(b)>.01:n.look_at(world(b,1.1))
 beams.append([n,sim.clock+(1.0 if gun=="SNP" else .105),gun])
func _ready():
 explored.fill(Color("081522ef"))
 mist=ImageTexture.create_from_image(mask)
 add_child(audio)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("352f30" if crater else "80949a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cddded")
 env.ambient_light_energy=.73
 cam.environment=env
 add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.current=true
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-49,-33,0)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=660
 sun.light_energy=1.15
 sun.light_color=Color("ffe6c2")
 add_child(sun)
 if sim.ash:sim.ash.render(self,kit)
 else:kit.landscape(self,sim.lanes)
 for p in sim.supply.depots:kit.supply_site(at(p.p),-1,-1)
 for side in 2:
  for site in sim.supply.yards[side]:
   var model=at(site.p)
   kit.supply_site(model,site.index,side)
   buildings.append([site,model])
 for base in sim.bases:
  var root=at(base.p)
  if base.side:root.rotation.y=PI
  kit.headquarters(root,base.side)
 for w in sim.walls:wall(w.p,w.side)
 sim.hospital.connect(func(p):
  var n=at(p)
  clinics.append(n)
  kit.box(0,.8,0,3.4,1.6,2.5,"ddd8bc")
  kit.box(0,1.65,0,1.7,.1,.5,"cd3428")
  kit.box(0,1.66,0,.5,.1,1.7,"cd3428")
  kit.flush(n))
 sim.shot.connect(trace)
 sim.bunker.connect(wall)
 sim.lost.connect(wreck)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.game=self
 reset_camera()
 sync()
func reset_camera():
 stop_camera()
 focus=Vector3.ZERO
 pitch=.86
 yaw=.33
 cam.size=290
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
 focus.x=clampf(focus.x,-152,152)
 focus.z=clampf(focus.z,-96,96)
 cam.position=focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*390
 cam.look_at(focus)
func survey(center,r):
 for y in range(max(0,int(center.y+120-r)),min(240,ceili(center.y+120+r))):
  var delta=y-119.5-center.y
  var width=sqrt(max(0,r*r-delta*delta))
  var zone=Rect2i(roundi(center.x+176-width),y,roundi(width*2),1).intersection(Rect2i(0,0,352,240))
  if zone.size.x<=0:continue
  explored.fill_rect(zone,Color("12213486"))
  mask.fill_rect(zone,Color.TRANSPARENT)

func sync():
 for i in clinics.size():
  var h=sim.hospitals[i]
  clinics[i].visible=not fog or not h.side or sim.visible_at(h.p)
 while fixed_models.size()<sim.posts.size():
  var a=sim.posts[fixed_models.size()]
  var n=at(a.p)
  var h=[.16,1.4,4.6,1.7,2,1][a.i]
  kit.box(0,h*.45,0,1.4,h,1.4,"524f46")
  kit.box(0,h,0,2,.18,2,kit.TEAM[a.side])
  if a.i in [1,3,4]:kit.box(1-2*a.side,h+.25,0,3,.5,.65,"272f33")
  if a.i==2:kit.box(0,h+.55,0,1.8,1,1.8,"383436")
  kit.flush(n)
  fixed_models.append(n)
 for i in sim.posts.size():
  var a=sim.posts[i]
  fixed_models[i].visible=a.hp>0 and (a.i!=5 or a.progress<1) and (not fog or not a.side or (a.i!=0 and sim.visible_at(a.p)))
  fixed_models[i].scale.y=max(.06,min(a.progress,1))
 while scar_count<sim.scars.size():
  var p=sim.scars[scar_count]
  scar_count+=1
  var n=at(p)
  kit.part(Vector3.ZERO,Vector3(1.7,.15,1.6),"3d3430",1)
  kit.flush(n)
 if last_spot!=sim.visibility_due:
  last_spot=sim.visibility_due
  if explore:mask.copy_from(explored)
  else:mask.fill(Color("12213486"))
  survey(sim.bases[0].p,12)
  for u in sim.army:
   if not u.side and not u.retreat:survey(u.p,u.sight)
  mist.update(mask)
  for i in barricades.size():
   var item=barricades[i]
   item[0].visible=sim.walls[i].hp>0 and (not fog or item[2]<=0 or sim.visible_at(item[1]))
 effects=effects.filter(func(e):return sim.clock-e[1]<2.6)
 for pair in buildings:
  pair[1].visible=pair[0].paid and (not fog or not pair[0].side or sim.visible_at(pair[0].p))
  pair[1].scale.y=max(.04,pair[0].progress)
 for u in sim.army:
  if not actors.has(u.id):
   actors[u.id]=kit.unit(u)
   add_child(actors[u.id])
  var a=actors[u.id]
  a.visible=not fog or not u.side or u.seen
  a.position=world(u.p,.26 if not sim.ash and abs(u.p.x)<5 and abs(u.p.y-sim.lanes[sim.closest_lane(u.p.y)])<2.5 else 0)
  a.rotation.y=-u.dir.angle()
  if not u.tank:
   for i in a.get_child_count():
    var man=a.get_child(i)
    man.visible=i<ceil(u.hp*u.stats.troops/100)
    man.position.y=.105*abs(sin(sim.clock*10+i)) if u.moving else 0.0
    if sim.ash:
     var offset=Vector2(man.position.x,man.position.z).rotated(u.dir.angle())
     man.position.y+=sim.ash.height(u.p+offset)-a.position.y
    man.scale.y=.69 if u.covered else 1.0
 for id in actors.keys():
  if not sim.army.any(func(u):return u.id==id):
   actors[id].queue_free()
   actors.erase(id)
 selected=selected.filter(func(u):return u.hp>0)
 for e in beams.duplicate():
  if e[2]=="SNP":e[0].material_override.albedo_color=Color(.88,.87,.83,clamp(e[1]-sim.clock,0,1))
  if sim.clock>=e[1]:
   e[0].queue_free()
   beams.erase(e)
func message(t):
 notice=t
 expiry=age+3
func choose(i):
 selected=sim.army.filter(func(u):return u.side==0 and (i==3 or u.lane==i))
func command(i):
 var econ=sim.supply
 if i>=10 and sim.victor>=0:return
 if i>=100:
  for t in sim.teams:
   if t.id==i-100:
    selected=t.members.duplicate()
    roster=false
  return
 if i==50:
  build_menu=not build_menu
  roster=false
  economy=false
  return
 if i>=51 and i<=56:
  placing=i-51
  build_menu=false
  message("Left click to place "+sim.WORKS[placing])
  return
 if i==49 and sim.clock==0:
  get_tree().change_scene_to_file("res://Setup.tscn")
  return
 if i>=20 and i<=30:
  message(econ.recruit(0,econ.TYPES[i-20],lane))
  return
 if i>=40 and i<=42:
  message(econ.build(0,i-40))
  return
 match i:
  0,1,2,3:choose(i)
  4:
   sim.order(selected,null)
   message("Automatic assignments restored")
  5:
   for u in selected:u.retreat=true
   message("Returning to HQ for refit")
  6:paused=not paused
  7:rate=1 if rate==4 else rate*2
  8:reset_camera()
  9:get_tree().change_scene_to_file("res://Setup.tscn")
  10:
   economy=not economy
   roster=false
  15:
   roster=not roster
   economy=false
  16:page=max(0,page-1)
  17:page+=1
  18:
   fog=not fog
   last_spot=-1
   sync()
  19:
   explore=not explore
   last_spot=-1
   sync()
  11:econ.auto_build[0]=not econ.auto_build[0]
  12:econ.auto_train[0]=not econ.auto_train[0]
  13:lane=(lane+2)%4-1
  14:message(econ.cancel(0))
var camera_keys={}
var middle_down=false

func stop_camera():
 camera_keys.clear()
 middle_down=false

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  stop_camera()
  dragging=false

func _input(e):
 if e is InputEventKey and not e.echo:
  if e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_T,KEY_G]:
   if e.pressed:camera_keys[e.keycode]=true
   else:camera_keys.erase(e.keycode)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE:
  middle_down=e.pressed
 if e is InputEventKey and e.pressed and not e.echo:
  var index=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_F,KEY_R,KEY_SPACE,KEY_TAB,KEY_HOME,KEY_N,KEY_B].find(e.keycode)
  if index>=0:command(index)
  if e.keycode==KEY_P:command(15)
  if e.keycode==KEY_M:
   audio.silent=not audio.silent
   message("Sound off" if audio.silent else "Sound on")
  if e.keycode==KEY_ESCAPE:
   stop_camera()
   placing=-1
   build_menu=false
   economy=false
   roster=false
   selected=[]
   dragging=false
  if e.keycode==KEY_F11:
   var win=get_window()
   win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
 if e is InputEventMouseMotion:
  mouse=e.position
  if middle_down and e.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
   pan(plane_point(mouse-e.relative)-plane_point(mouse))
 if not e is InputEventMouseButton:return
 if (economy or roster) and e.position.x>972 and e.position.y>72 and e.position.y<705 and e.button_index!=MOUSE_BUTTON_LEFT:return
 mouse=e.position
 if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  for i in hud.buttons:
   if hud.buttons[i].has_point(mouse):
    command(i)
    return
  if (economy or roster) and mouse.x>972:return
  if mouse.y<72 or mouse.y>705:return
  if placing>=0:
   message(sim.construct(ground(mouse),0,placing))
   placing=-1
   return
  dragging=true
  origin=mouse
 elif e.button_index==MOUSE_BUTTON_LEFT and dragging and not e.pressed:
  dragging=false
  var rect=Rect2(origin,mouse-origin).abs()
  var choice=[]
  var best=24.0
  for u in sim.army:
   if u.side:continue
   var pp=screen(u.p,1)
   if rect.size.length()>6:
    if rect.has_point(pp):choice.append(u)
   else:
    var d=min(mouse.distance_to(pp),mouse.distance_to(pp+Vector2(0,-15)))
    if d<best:
     choice=[u]
     best=d
  if not e.shift_pressed:selected=[]
  for u in choice:
   if not selected.has(u):selected.append(u)
 elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
  if (economy or roster) and mouse.x>972:return
  if placing>=0:
   placing=-1
   return
  if selected.is_empty():
   for a in sim.points+sim.supply.depots:
    if screen(a.p,3).distance_to(mouse)<28:
     sim.priorities[a.p]=(sim.priorities.get(a.p,1)+1)%5
     message("Priority  /  "+["Low","Normal","High","Critical","Absolute"][sim.priorities[a.p]])
     return
   message("Select blue squads first")
   return
  var p=ground(mouse)
  for site in sim.points+sim.supply.depots:
   if screen(site.p).distance_to(mouse)<26 or screen(site.p,3).distance_to(mouse)<22:p=site.p
  if e.shift_pressed:
   for u in selected:
    if u.k in ["MTR","ART","MG"]:u.mark=p
   message("Fire position assigned   /   F to clear")
   return
  sim.order(selected,p)
  message("Attack move  /  %d squads"%selected.size())
 elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
  var point=plane_point(mouse)
  cam.size=clampf(cam.size*(.84 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.19),13,348)
  pan(point-plane_point(mouse))
func axis(a,b):
 return float(camera_keys.has(a))-float(camera_keys.has(b))
func _process(dt):
 age+=dt
 yaw+=dt*axis(KEY_E,KEY_Q)
 pitch=clampf(pitch+dt*axis(KEY_T,KEY_G),.39,1.48)
 pan(Vector2(axis(KEY_D,KEY_A),axis(KEY_S,KEY_W)).rotated(-yaw)*dt*cam.size*.72)
 if not paused and sim.victor<0:
  accumulator+=min(dt,.18)*rate
  while accumulator>=.05:
   sim.step(.05)
   accumulator-=.05
  sync()
 hud.queue_redraw()

func cam_scale():
 return 800.0/cam.size
