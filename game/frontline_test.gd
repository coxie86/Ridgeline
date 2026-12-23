extends SceneTree
func _initialize():run.call_deferred()
func run():
 for layout in 3:
  var sim=load("res://battle.gd").new(layout==1,3,false,false,layout==2)
  sim.opening()
  for side in 2:
   assert(sim.posts.filter(func(a):return a.side==side).size()==3)
   for unit in sim.army:
    if unit.side!=side:continue
    assert(sim.passable(unit.p) and unit.p.distance_to(sim.bases[side].p)<34)
    assert(not sim.army.any(func(v):return v.id!=unit.id and v.p.distance_to(unit.p)<2.7))
 print("PASS clustered starts and three guards per HQ on all maps")
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.paused=false
 var b=g.sim
 var e=b.supply
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.stock[0]=Vector3.ZERO
 assert(b.place(Vector2(-120,-20),13).begins_with("Placed"))
 assert(b.construct(Vector2(-90,-20),0,1).begins_with("Queued"))
 var yard=e.yards[0][3]
 var gun=b.posts.back()
 g.sync()
 assert(yard.has("invoice") and gun.has("invoice") and e.plans[0].size()==2)
 assert(g.fixed_models.back().get_meta("plan"))
 b.damage_site(gun,800)
 assert(gun.hp==135)
 var cost=yard.invoice+gun.invoice
 e.stock[0]=cost
 e.fund_plans(0)
 g.sync()
 assert(not gun.has("invoice") and e.stock[0].is_zero_approx() and e.plans[0].is_empty())
 assert(not g.fixed_models.back().get_meta("plan"))
 assert(e.recruit(0,"RIF").contains("queued"))
 var q=e.queues[0][0]
 e.pay_training(0,e.assignments(0),1)
 assert(q.stalled and q.left==10)
 e.stock[0]=q.cost*.5
 e.pay_training(0,e.assignments(0),8)
 assert(q.stalled and is_equal_approx(q.left,5) and e.stock[0].is_zero_approx())
 e.cancel(0)
 assert(e.stock[0].is_equal_approx(q.cost*.5))
 print("PASS unfunded plans, automatic purchase, partial training and exact refund")
 var sniper=b.spawn(0,1,"SNP",0)
 var enemy=b.spawn(1,1,"RIF",0)
 sniper.p=Vector2(-86,12)
 enemy.p=sniper.p+Vector2(18,0)
 g.focus=g.world(sniper.p)
 g.aim()
 b.spot()
 g.sync()
 sniper.cd=0
 b.think(sniper,.05)
 assert(b.events.SNP==1 and g.beams.back()[2]=="SNP" and g.audio.thresholds.has("SNP"))
 assert(g.actors[sniper.id].get_child(0).get_meta("fired")==b.clock)
 g.fog=false
 g.sync()
 enemy.seen=false
 var foe=b.spawn(1,1,"SNP",0)
 foe.p=enemy.p
 foe.seen=false
 g.sync()
 b.fire(foe,sniper)
 assert(g.beams.size()==2)
 b.clock+=1.1
 g.sync()
 assert(g.beams.is_empty())
 print("PASS rifle report, sniper aim, hidden enemy with fog off and trail expiry")
 sniper.p=b.walls[0].p
 sniper.wall=0
 b.update_positions(.05)
 g.sync()
 assert(not g.actors[sniper.id].visible and g.garrisons.size()==1)
 b.order([sniper],Vector2.ZERO)
 g.sync()
 assert(g.actors[sniper.id].visible and g.garrisons.is_empty())
 b.ground_impact({"side":0,"k":"ART","p":enemy.p,"power":160,"radius":4.0})
 b.medical_step(.05)
 g.sync()
 assert(g.visible_remains.any(func(n):return n.has_meta("blast_time")))
 b.clock+=15
 g.sync()
 assert(not g.visible_remains.any(func(n):return n.has_meta("blast_time")))
 print("PASS occupied building markers, exits and rapid blast casualty cleanup")
 quit()
