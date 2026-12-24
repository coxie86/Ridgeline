extends SceneTree

func _initialize():run.call_deferred()

func check_pressure(b):
 var intel=b.intel
 var row=intel.sector(Vector2.ZERO,"A","")
 row.balance=10.0
 row.opposition=10.0
 row.units=1
 assert(intel.pressure(row)==0)
 row.age=0
 row.confidence=1
 for pair in [[4.9,1],[5,2],[8,3],[12.5,4],[17.5,4],[17.6,5]]:
  row.balance=pair[0]
  assert(intel.pressure(row)==pair[1])
 row.balance=7
 row.confidence=.5
 row.opposition=5
 assert(intel.pressure(row)==2)
 row.age=31
 assert(intel.pressure(row)==0)
 var blue=b.spawn(0,1,"RIF",0)
 var red=b.spawn(1,1,"HT",0)
 blue.p=Vector2(-10,0)
 red.p=Vector2(10,0)
 b.spot()
 intel.observe(b)
 assert(intel.views[0][1].seen==1)
 blue.p=Vector2(-200,-200)
 b.clock=2
 b.spot()
 intel.observe(b)
 var saved=intel.views[0].duplicate(true)
 red.p=Vector2(180,150)
 red.hp=12
 b.spot()
 intel.observe(b)
 assert(saved==intel.views[0])
 print("PASS pressure bands, unknown and hidden movement")

func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 for map in 4:
  scene.crater=map!=0
  scene.city=map==2
  scene.ocean=map==3
  var g=scene.new()
  root.add_child(g)
  g.set_process(false)
  var b=g.sim
  if map==0:check_pressure(b)
  var u=b.spawn(0,1,"RIF",1)
  u.target=b.points[1].p
  u.moving=true
  var post=b.post_data(u.p,0,4)
  post.progress=1
  b.posts.append(post)
  b.intel.observe(b)
  g.command(10)
  var hud=g.hud
  assert(hud.layer==0)
  for view in (2 if map==3 else 1):
   if view:g.command(-25)
   for i in hud.LAYERS.size():
    g.mouse=hud.MAP.get_center()
    hud.queue_redraw()
    await process_frame
    await process_frame
    assert(hud.buttons.has(-80-i))
    var click=InputEventMouseButton.new()
    click.button_index=MOUSE_BUTTON_LEFT
    click.position=hud.buttons[-80-i].get_center()
    click.pressed=true
    g._input(click)
    assert(hud.layer==i)
    g.mouse=hud.MAP.get_center()
    hud.queue_redraw()
    await process_frame
    await process_frame
   assert(hud.layer_polys.size()==b.intel.views[0].size())
   var area=0.0
   for poly in hud.layer_polys:
    for j in poly.size():area+=poly[j].cross(poly[(j+1)%poly.size()])*.5
   assert(absf(area-hud.MAP.get_area())<2)
   var key=InputEventKey.new()
   key.keycode=KEY_L
   key.pressed=true
   g._input(key)
   assert(hud.layer==0)
  print("PASS overlay controls and coverage on map ",map)
  g.queue_free()
  await process_frame
 quit()
