extends RefCounted

# Local battlefield effects follow simulation time. They never consume AI randomness.
var patients={}
var wrecks=[]
var hits=[]
var previous={}
var clouds=[]
var plume
var detonations=0

# A small family of soft, irregular smoke masks shared by all emitters.
func _init():
 var noise=FastNoiseLite.new()
 noise.frequency=.039
 noise.fractal_octaves=5
 noise.fractal_gain=.59
 for index in 4:
  noise.seed=921+index*31
  var img=Image.create(128,128,false,Image.FORMAT_RGBA8)
  for y in 128:
   for x in 128:
    var r=Vector2(x-63.5,y-63.5).length()/63.5
    if r>1:continue
    var n=noise.get_noise_2d(x,y)
    var density=clampf(1.16-r*1.26+n*.94,0,1)*(1-smoothstep(.66,1,r))
    var value=clampf(.84+n*.42-y*.0015,.42,1)
    img.set_pixel(x,y,Color(value,value,value,density))
  img.generate_mipmaps()
  clouds.append(ImageTexture.create_from_image(img))
 plume=GradientTexture2D.new()
 plume.width=64
 plume.height=64
 plume.fill=GradientTexture2D.FILL_RADIAL
 plume.fill_from=Vector2(.5,.5)
 plume.fill_to=Vector2(1,.5)
 plume.gradient=Gradient.new()
 plume.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])

func record(g,event):
 if event.kind=="":return
 var seed_value=absi(hash(Vector3(event.p.x,event.time,event.p.y)))
 var chance=48 if event.kind in ["ART","RKT"] else 25
 var delay=1.4+float(seed_value%31)*.1 if seed_value%100<chance else -1.0
 wrecks.append({"p":event.p,"side":event.side,"time":event.time,"delay":delay,"visible":false})

func tick(g):
 var b=g.sim
 var now=b.clock
 hits=hits.filter(func(h):return now-h.time<.46)
 var health={}
 for u in b.army:
  var visible=not u.side or (not u.get("cloaked",false) and (not g.fog or u.seen))
  if not visible:continue
  health[u.id]=u.hp
  if previous.get(u.id,u.hp)<=u.hp or hits.size()>=96:continue
  var p=u.p
  if not u.tank and g.actors.has(u.id):
   var squad=g.actors[u.id]
   var count=clampi(ceili(previous[u.id]*u.stats.troops/100),1,squad.get_child_count())
   var man=squad.get_child(int(now*11)%count)
   man.set_meta("struck",now)
   p+=Vector2(man.position.x,man.position.z)
  hits.append({"p":p,"time":now,"metal":u.tank,"seed":u.id+now})
 previous=health
 var present={}
 for w in b.wounded:
  var key=w.get("body",w.p)
  present[key]=true
  if not patients.has(key):
   var node=g.at(key)
   node.position.y=g.ground_level(key)+.035
   node.rotation.y=w.unit*2.4
   g.kit.injured(node,w.side)
   node.set_meta("patient",w)
   patients[key]=node
  var n=patients[key]
  n.visible=not g.fog or not w.side or b.visible_at(key)
  n.get_node("Dressing").visible=w.stable
  n.get_node("Torso").rotation.z=.08+.045*sin(now*3+w.unit) if not w.stable else .018+.012*sin(now*1.6+w.unit)
 for key in patients.keys():
  if not present.has(key):
   var body=patients[key]
   if body.get_meta("patient").get("rescued",false) and body.visible:
    var fade=body.create_tween().set_parallel()
    for mesh in body.find_children("*","MultiMeshInstance3D",true,false):
     var mat=mesh.multimesh.mesh.material.duplicate()
     mesh.material_override=mat
     mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
     fade.tween_property(mat,"albedo_color:a",0.0,1.2)
    fade.chain().tween_callback(body.queue_free)
   else:body.queue_free()
   patients.erase(key)
 for wreck in wrecks:
  var t=now-wreck.time
  wreck.visible=not g.fog or not wreck.side or b.visible_at(wreck.p)
  if wreck.delay>0 and t>=wreck.delay:
   wreck.delay=-1.0
   if wreck.visible:
    detonations+=1
    g.effects.append([wreck.p,now])
    g.audio.at(g,"wreck",wreck.p)
 wrecks=wrecks.filter(func(w):return now-w.time<24)

func puff(hud,p,r,c):
 hud.draw_texture_rect(plume,Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false,c)

func cloud(hud,p,r,c,index):
 if c.a<=0 or r<=0:return
 hud.draw_texture_rect(clouds[index%4],Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false,c)

func screen_smoke(hud,cl):
 var g=hud.game
 var age=clamp(7+g.sim.clock-cl.until,0,7)
 var fade=min(1,(7-age)*.85)
 var expand=min(1,.18+age*1.04)
 var size=g.cam_scale()
 var count=24 if size>6 else 10
 for i in count:
  var cycle=fposmod(age*.26+i*.637,1)
  var range_factor=.5+(i%5)*.43
  var wind=Vector2(cycle*cycle*1.28,.22*sin(i+age))
  var xy=cl.p+(Vector2.from_angle(i*2.4)*range_factor+wind)*expand
  var xy_screen=g.screen(xy,.3+cycle*2.75*expand)
  var shade=.64+cycle*.32
  var opacity=fade*min(1,cycle*8)*min(1,(1-cycle)*6)
  cloud(hud,xy_screen,size*(1.27+cycle*1.47)*expand,Color(shade,shade,shade*.98,opacity),i)

func burn(hud,p,height,amount,flame,seed):
 var g=hud.game
 var scale_px=maxf(3.2,g.cam_scale())
 var now=g.sim.clock
 var origin=g.world(p,height)
 var screen=g.cam.unproject_position(origin)
 if not Rect2(-110,-120,1580,1120).has_point(screen):return
 var count=14 if scale_px>7 else 6
 for i in count:
  var t=fposmod(now*.38+i/float(count)+seed,1.0)
  var drift=Vector3(t*t*3+sin(seed+i*4+t*6)*t*.58,t*(3.7+amount*2.8),cos(i*8+t*6)*t*.68)
  var point=g.cam.unproject_position(origin+drift)
  var shade=.41-amount*.34+t*.12+.036*sin(i)
  cloud(hud,point,maxf(2,scale_px*(.76+t*1.92)*(.67+amount*.48)),Color(shade,shade*.97,shade*.92,minf(1,(.77+.51*amount)*(1-t))),i)
 if not flame:return
 puff(hud,screen,scale_px*1.27,Color(1,.22,.014,.54))
 for i in 8:
  var t=fposmod(now*1.63+i*.127,1)
  var pos=origin+Vector3(.41*sin(i*4+now*3)+.23*t,1.43*t,.3*cos(i*2.3))
  var point=g.cam.unproject_position(pos)
  var tip=g.cam.unproject_position(pos+Vector3(.12,.28+.31*sin(i+now*12),0))
  cloud(hud,tip,scale_px*(.64-.36*t),Color(1,.37-.16*t,.025,.93*(1-t)),i)
  puff(hud,point,maxf(1.8,scale_px*(.59-.38*t)),Color(1,.78-.61*t,.045,1-t*.48))
  if scale_px>8:
   var ember=g.cam.unproject_position(pos+Vector3(t*.85,t*1.64,.26*sin(i)))
   hud.draw_circle(ember,1.25,Color(1,.66,.11,1-t))

func engine_state(hp):
 if hp<=28:return 2
 if hp<70:return 1
 return 0

func draw(hud):
 var g=hud.game
 var b=g.sim
 for u in b.army:
  if not u.tank or engine_state(u.hp)==0 or (g.fog and u.side and not u.seen):continue
  if not g.actors.has(u.id):continue
  var rear=u.p-Vector2.from_angle(-g.actors[u.id].rotation.y)*1.15
  burn(hud,rear,u.altitude if u.air else 1.35,1-u.hp*.01,engine_state(u.hp)==2,u.id*.17)
 for w in wrecks:
  if w.visible:burn(hud,w.p,.89,minf(1,(24-b.clock+w.time)/17),b.clock-w.time<8,w.time)
 for base in b.bases:
  if base.hp>=b.cfg.hq_health*.65 or (g.fog and base.side and not b.visible_at(base.p)):continue
  burn(hud,base.p+Vector2(.5,1.6),2.4,1-base.hp/b.cfg.hq_health,base.hp<b.cfg.hq_health*.3,base.side)
 for wall in b.walls:
  if wall.side!=-1 or wall.hp<=0 or wall.hp>110 or (g.fog and not b.visible_at(wall.p)):continue
  burn(hud,wall.p,2.2,.77,wall.hp<50,wall.p.x)
 if g.cam.size>280:return
 for hit in hits:
  var t=b.clock-hit.time
  for i in 7:
   var v=Vector2.from_angle(hit.seed+i*2.4)
   var speed=2.4+i*.59
   var h=(1.1 if hit.metal else .65)+t*(i%4)-10*t*t
   if h<0:continue
   var pos=g.screen(hit.p+v*speed*t,h)
   if hit.metal:
    hud.draw_line(pos,g.screen(hit.p+v*speed*(t-.045),h+.05),Color("ffe094"),1.7,true)
   else:
    hud.draw_circle(pos,clampf(g.cam_scale()*.058,1,3.3),Color(.53,.04,.024,1-t*2))
