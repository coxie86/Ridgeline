extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=2
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 assert(e.hq_tier==[1,1] and b.army.all(func(u):return e.unit_stage(u.k)==1))
 e.auto_build=[false,false]
 e.auto_train=[false,false]
 e.auto_research=[false,false]
 e.elapsed=10000
 for s in 2:
  for site in e.yards[s]:site.progress=1
  e.stock[s]=Vector3.ONE*5000
  assert(e.recruit(s,"LT").contains("HQ Tier 2"))
  assert(e.research(s,e.PULSE).contains("HQ Tier 3"))
  assert(e.recruit(s,"DRN").contains("HQ Tier 3"))
  assert(b.reserve_error(0,s).contains("Tier 3"))
 g.strategy=10
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-34))
 g.command(-34)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-35) and g.hud.buttons.has(-36))
 g.command(-36)
 e.plan(0,b)
 assert(not e.auto_hq[0] and e.hq_work[0]==null)
 g.command(-35)
 e.stock[0]=Vector3(500,0,500)
 e.advance_hq(0,10)
 assert(e.hq_work[0].stalled and e.hq_work[0].progress==0)
 e.stock[0]=Vector3.ONE*5000
 e.advance_hq(0,15)
 g.command(-35)
 e.advance_hq(0,75)
 assert(e.stock[0].is_equal_approx(Vector3.ONE*5000-e.HQ_COST[0]))
 assert(e.hq_tier==[2,1])
 assert(e.recruit(0,"HT").contains("queued"))
 assert(e.recruit(0,"SNP").contains("queued"))
 assert(e.research(0,e.RAIL).contains("Tier 3"))
 assert(b.strikes.problem(b,2)=="" and b.cpu_strikes.problem(b,2).contains("Tier 2"))
 assert(b.strikes.problem(b,0).contains("Tier 3"))
 g.command(-35)
 e.advance_hq(0,150)
 assert(e.hq_tier==[3,1] and e.upgrade_hq(0).contains("maximum"))
 assert(e.recruit(0,"DRN").contains("queued"))
 assert(e.research(0,e.RAIL).contains("queued"))
 e.advance_research(0,100)
 assert(e.research(0,e.PULSE).contains("queued"))
 e.advance_research(0,100)
 assert(b.spawn(0,0,"HT",4).rail and not b.spawn(1,0,"HT",4).rail)
 for level in [2,3]:
  e.elapsed+=400
  e.plan(1,b)
  e.advance_hq(1,150)
  assert(e.hq_tier[1]==level)
 print("PASS HQ controls, payment, stalls, per-side locks, automatic upgrades and Armory")
 quit()
