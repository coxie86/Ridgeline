extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 b.posts.clear()
 var intel=b.intel
 var scout=b.spawn(0,1,"SNP",0)
 var tank=b.spawn(1,1,"HT",0)
 scout.p=Vector2(-50,0)
 tank.p=Vector2(10,0)
 b.spot()
 intel.observe(b)
 assert(intel.views[0].size()==b.points.size()+b.supply.depots.size()+2)
 assert(intel.memory[0].has(tank.id) and intel.memory[1].is_empty())
 var row=intel.views[0][1]
 assert(row.confidence==1 and row.seen==1 and row.balance==0)
 var old=row.enemy[1]
 scout.p=Vector2(-215,-220)
 tank.p=Vector2(180,120)
 tank.hp=20
 b.clock=31
 b.spot()
 intel.observe(b)
 row=intel.views[0][1]
 assert(row.seen==0 and row.stale==1 and is_equal_approx(row.enemy[1],old*.35))
 assert(intel.memory[0][tank.id].p==Vector2(10,0))
 b.clock=120
 intel.observe(b)
 assert(intel.memory[0].is_empty())
 print("PASS asymmetric observation, last known strength, decay, expiry")
 var crew=b.spawn(0,1,"MG",2)
 var initial=intel.profile(crew)[0]
 crew.deployed=true
 var ready=intel.profile(crew)[0]
 assert(ready>initial)
 crew.sup=60
 assert(intel.profile(crew)[0]<ready)
 crew.retreat=true
 assert(intel.profile(crew)[0]==0)
 crew.retreat=false
 crew.p=Vector2(-30,0)
 var post=b.post_data(Vector2(10,0),1,1)
 post.progress=1
 b.posts.append(post)
 b.clock+=2
 b.spot()
 intel.observe(b)
 assert(intel.memory[0].has(post.id))
 crew.p=scout.p
 post.hp=0
 b.clock+=130
 b.spot()
 intel.observe(b)
 assert(intel.memory[0].has(post.id))
 crew.p=Vector2(-30,0)
 b.clock+=2
 b.spot()
 intel.observe(b)
 assert(not intel.memory[0].has(post.id))
 print("PASS readiness, suppression, retreat, structure confirmation")
 g.command(59)
 for id in [-70,-72,-71,-70]:
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  assert(g.hud.buttons.has(id))
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=true
  click.position=g.hud.buttons[id].get_center()
  g._input(click)
 assert(not g.hud.intel_open and g.hud.sector_index==0)
 print("PASS strategy debug controls")
 var ocean=load("res://battle.gd").new(true,0,false,false,false,true)
 for k in ocean.cfg.units:
  var unit=ocean.spawn(0,1,k,0)
  assert(ocean.intel.profile(unit).size()==6)
 ocean.step(.05)
 assert(not ocean.intel.views[0].is_empty() and ocean.intel.views[1].is_empty())
 for i in 12:ocean.step(.05)
 assert(ocean.intel.views[1].size()==ocean.intel.views[0].size())
 print("PASS all roles and staggered updates")
 quit()
