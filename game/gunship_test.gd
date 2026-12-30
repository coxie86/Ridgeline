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
 g.fog=false
 g.explore=false
 g.paused=false
 var b=g.sim
 g.audio.silent=true
 var e=b.supply
 e.hq_tier=[3,3]
 var ops=b.strikes
 var center=Vector2(-60,10)
 var funds=Vector3.ONE*5000
 e.stock=[funds,funds]
 e.hq_tier[0]=2
 assert(ops.problem(b,3).contains("Tier 3"))
 e.hq_tier[0]=3
 g.command(52)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(48))
 g.command(48)
 g.mouse=g.hud.map_xy(center)
 g.map_order(MOUSE_BUTTON_LEFT)
 var m=ops.active
 assert(m.kind==ops.GUNSHIP and m.pos.x< -b.extent.x and m.height>52)
 assert(e.stock[0]==funds-ops.SPECS[3].cost and ops.wait_time(b,3)==210)
 var men=b.spawn(1,1,"RIF",0)
 var tank=b.spawn(1,1,"HT",4)
 var truck=b.spawn(1,1,"FLK",4)
 var plane=b.spawn(1,1,"AH",4)
 var ally=b.spawn(0,1,"RIF",0)
 for u in [men,tank,plane,ally,truck]:
  u.p=center+Vector2(u.id,0)
  u.seen=true
 truck.p=center+Vector2(24,0)
 g.sync()
 assert(g.strike_jet.has_node("Rapid/Barrel/Slide/Muzzle"))
 b.clock=m.first-.001
 ops.update(b)
 assert(m.pos.distance_to(m.entry)<.1 and men.hp==100 and tank.hp==100)
 b.clock=m.first
 ops.update(b)
 g.sync()
 assert(m.targets==[men.id,tank.id] and men.hp<100 and tank.hp<100)
 var hp=tank.hp
 var health=men.hp
 b.clock+=.17
 ops.update(b)
 assert(tank.hp==hp and men.hp<health)
 men.p+=Vector2(60,0)
 b.clock+=.17
 ops.update(b)
 assert(truck.hp<100 and m.targets[0]==truck.id)
 assert(plane.hp==100 and ally.hp==100)
 b.clock=m.first+2
 ops.update(b)
 assert(is_equal_approx(m.pos.distance_to(m.p),ops.ORBIT))
 g.sync()
 b.clock=m.exit
 ops.update(b)
 assert(m.pos.distance_to(m.entry)<.01)
 b.clock=m.until-.001
 ops.update(b)
 assert(not b.in_bounds(m.pos))
 b.clock=m.until
 ops.update(b)
 g.sync()
 assert(ops.active==null and g.strike_jet==null)
 print("PASS gunship UI, ingress, orbit, separate mounts, target filtering, exit")
 for j in 20:
  var side=j%2
  var support=b.cpu_strikes if side else ops
  var p=b.extent*Vector2(1 if j%3 else -1,1 if j%4 else -1)
  support.dispatch(b,p)
  var mission=support.active
  assert(mission.pos.x*(2*side-1)>b.extent.x)
  support.fly(mission,mission.first-.0001)
  assert(mission.pos.distance_to(mission.entry)<.1)
  support.fly(mission,mission.until)
  assert(not b.in_bounds(mission.pos))
 print("PASS both entry edges and corner targets")
 var test=load("res://battle.gd").new(false,0,true)
 test.supply.hq_tier[1]=3
 test.supply.stock[1]=Vector3.ONE*5000
 test.spawn(1,1,"SNP",0).p=Vector2(60,0)
 for k in ["RIF","MG","LT","HT"]:test.spawn(0,1,k,0).p=Vector2.ZERO
 test.spot()
 test.response.plan_support(test,1,false,true)
 assert(test.cpu_strikes.active.kind==ops.GUNSHIP)
 print("PASS CPU selects gunship against a mixed formation")
 quit()
