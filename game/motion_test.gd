extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var tank=b.spawn(0,1,"HT",4)
 var squad=b.spawn(0,1,"RIF",0)
 var foe=b.spawn(1,1,"LT",4)
 tank.p=Vector2(-82,0)
 squad.p=Vector2(-80,4)
 foe.p=Vector2(-72,-13)
 g.fog=true
 g.cam.size=18
 g.focus=Vector3(-73,0,-2)
 g.yaw=.14
 g.pitch=.81
 g.aim()
 g.sync()
 var hull=g.actors[tank.id]
 var troops=g.actors[squad.id]
 var start=troops.get_child(0).global_position-troops.get_child(1).global_position
 for i in 35:
  b.clock+=.05
  tank.p.x+=.18
  squad.p+=Vector2(.12,.11)
  squad.moving=true
  squad.dir=Vector2(.12,.11).normalized()
  foe.p.x+=.08
  g.sync()
 assert(g.motion.stamps.size()>10 and not g.actors[foe.id].has_meta("print_pos"))
 assert(g.motion.contacts.visible_instance_count==squad.stats.troops+1)
 assert(start.distance_to(troops.get_child(0).global_position-troops.get_child(1).global_position)>.08)
 assert(abs(troops.get_child(0).get_child(0).rotation.z)>.001)
 print("PASS moving formation, stride, tracks and fog")
 foe.seen=true
 tank.cd=0
 tank.target=tank.p
 tank.hold=true
 b.think(tank,.05)
 assert(foe.hp==100)
 for i in 24:
  b.clock+=.05
  b.think(tank,.05)
  g.sync()
  if foe.hp<100:break
 assert(foe.hp<100 and abs(hull.rotation.y)<.05)
 assert(abs(hull.get_node("Turret").rotation.y)>.5)
 assert(g.motion.flashes.size()>0)
 print("PASS independent turret bearing, alignment before firing and flash")
 b.clock+=17
 g.sync()
 assert(g.motion.stamps.is_empty() and g.motion.flashes.is_empty())
 print("PASS effect expiry")
 quit()
