extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 e.auto_build[0]=false
 e.auto_train=[false,false]
 e.auto_research=[false,false]
 e.auto_hq=[false,false]
 e.auto_build[1]=false
 assert(e.recruit(0,"FLK").contains("depot"))
 for s in 2:
  e.stock[s]=Vector3.ONE*5000
  e.yards[s][3].paid=true
  e.yards[s][3].progress=1
 assert(e.unit_stage("HT")==2 and e.TECH_STAGE[e.RAIL]==3)
 assert(e.recruit(0,"HT").contains("Tier 2"))
 g.inspect_site(3)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-40))
 g.command(-40)
 assert(e.queues[0][0].k=="FLK" and e.queues[0][0].site==3)
 e.update(b,28)
 var truck=b.army[0]
 assert(truck.k=="FLK")
 e.hq_tier[0]=2
 assert(e.recruit(0,"HT").contains("queued"))
 var ground=b.spawn(1,1,"RIF",0)
 ground.p=truck.p+Vector2(4,0)
 ground.seen=true
 assert(not b.focus_fire([truck],ground).ok)
 truck.cd=0
 b.think_unit(truck,.05)
 assert(truck.focus==null and ground.hp==100)
 var air=b.spawn(1,1,"AH",0)
 air.p=truck.p+Vector2(70,0)
 air.seen=true
 g.sync()
 assert(g.actors[truck.id].has_node("Turret/Barrel/Slide/Muzzle"))
 b.think_unit(truck,.05)
 assert(truck.focus==air.id and air.hp==100 and b.rounds.back().k=="FLAK")
 b.clock=b.rounds.back().end+.01
 b.resolve()
 assert(air.hp<100)
 for k in ["JET","TH","HKD"]:
  var other=b.spawn(1,1,k,0)
  other.p=air.p+Vector2(1,0)
  other.seen=true
  assert(b.focus_fire([truck],other).ok)
  truck.cd=0
  b.think_unit(truck,.05)
  assert(other.hp==100 and b.rounds.back().k=="FLAK")
  b.clock=b.rounds.back().end+.01
  b.resolve()
  assert(other.hp<100)
  other.hp=0
  b.step(.05)
  g.sync()
  assert(g.actors.has(other.id))
  for j in 60:b.step_crashes(.05)
  g.sync()
  assert(not g.actors.has(other.id))
 e.auto_train[1]=true
 b.response.requests[1]={"index":0,"reason":"air","k":"AT","p":b.points[0].p}
 e.plan(1,b)
 assert(e.queues[1].any(func(q):return q.k=="FLK"))
 print("PASS flak truck, depot UI, air targets, CPU response, heavy tank gates")
 quit()
