extends SceneTree
var failures=0
func check(ok,label):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.ocean=false
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 if not b.has_method("fire_microwave"):
  print("FAIL missing microwave weapon")
  quit(1)
  return
 e.yards[0][4].progress=1
 e.stock[0]=Vector3.ONE*5000
 e.auto_research=[false,false]
 var u=b.spawn(0,1,"FLK",0)
 var foe=b.spawn(1,1,"FLK",0)
 g.sync()
 check(not u.microwave,"stock flak")
 e.hq_tier[0]=2
 check(e.research(0,e.MICROWAVE).contains("Tier 3"),"tier gate")
 e.hq_tier[0]=3
 g.strategy=10
 g.inspect_site(4)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 var id=g.hud.RESEARCH_IDS[e.MICROWAVE]
 check(g.hud.buttons.has(id),"land armory button")
 g.command(id)
 check(e.lab_position(0,e.MICROWAVE)>=0,"queue")
 e.advance_research(0,100)
 g.sync()
 check(u.microwave and not foe.microwave and g.actors[u.id].has_meta("microwave"),"retrofit and emitter")
 check(b.spawn(0,1,"FLK",0).microwave,"new truck")
 u.p=Vector2(-110,0)
 u.cd=0
 var at=b.spawn(1,1,"AT",0)
 at.p=u.p+Vector2(65,0)
 b.launch(at,u.p,"AT",60)
 var initial=b.rounds.size()
 for j in 20:
  b.clock+=.05
  b.think_unit(u,.05)
 check(initial>0 and b.rounds.size()<initial,"intercept without aircraft")
 var plane=b.spawn(1,1,"AH",0)
 plane.p=u.p+Vector2(40,0)
 plane.seen=true
 var hp=plane.hp
 b.fire(u,plane)
 check(plane.hp==hp-8.5 and u.heat>0 and u.cd>0,"instant damage")
 check(not b.fire_microwave(u,plane),"pulse spacing")
 b.clock+=.2
 u.cd=0
 check(b.fire_microwave(u,plane) and u.heat>=1 and u.cd>=2,"shared burst limit")
 check(not b.fire_microwave(u,plane),"cooldown")
 b.clock+=2.3
 u.cd=0
 check(b.fire_microwave(u,plane),"recharged")
 check(g.motion.flashes.back().gun=="MICROWAVE","beam")
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 quit(1 if failures else 0)
