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
 var b=g.sim
 b.posts.clear()
 var e=b.supply
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.auto_research=[false,false]
 e.stock[0]=Vector3.ONE*5000
 assert(e.recruit(0,"DRN").contains("HQ Tier 3"))
 e.hq_tier=[3,3]
 g.command(-24)
 assert(e.queues[0].front().k=="DRN")
 e.update(b,19)
 var u=b.army.filter(func(a):return a.k=="DRN")[0]
 assert(u.stats.troops==2 and u.auto_drone)
 g.selected=[u]
 u.p=Vector2(-60,0)
 var p=Vector2(60,0)
 var foe=b.spawn(1,1,"RIF",0)
 foe.p=p
 var tank=b.spawn(1,1,"LT",0)
 tank.p=p
 b.index_army()
 assert(not b.visible_at(p))
 g.command(163)
 assert(g.action==163 and g.caster==u)
 assert(b.ability(u,163,p).contains("launched"))
 assert(not u.auto_drone and not b.visible_at(p))
 g.action=-1
 g.sync()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.drone_nodes.size()==1 and g.hud.buttons.has(164))
 b.clock=3
 b.update_drones(3)
 b.spot()
 g.sync()
 assert(foe.seen and b.visible_at(p) and not b.visible_at(p+Vector2(0,66)))
 assert(b.ability(u,162,p).contains("ready in"))
 b.clock=21
 b.update_drones(18)
 b.spot()
 assert(not foe.seen and not b.visible_at(p))
 assert(b.ability(u,163,p).contains("ready in"))
 b.clock=45
 assert(b.ability(u,162,p).contains("launched"))
 b.update_drones(1)
 assert(foe.hp==100)
 b.update_drones(2)
 assert(foe.hp<50 and tank.hp==100 and u.record.dealt>0)
 g.sync()
 assert(g.drone_nodes.is_empty())
 b.clock=91
 assert(b.ability(u,163,Vector2(130,0)).contains("Moving"))
 assert(u.has("mission") and u.target.x<0)
 u.p=Vector2(-23,0)
 b.think_unit(u,.05)
 assert(not u.has("mission") and u.target==u.p and b.drones.size()==1)
 g.command(164)
 assert(u.auto_drone)
 var cpu=b.spawn(1,1,"DRN",2)
 cpu.p=Vector2(20,0)
 u.seen=true
 b.auto_launch(cpu,p)
 assert(not b.drones.back().scout and b.drones.back().side==1)
 print("PASS two-person barracks team, manual and automatic launches, UAV expiry, shared cooldown, infantry strike and approach")
 g.queue_free()
 await process_frame
 quit()
