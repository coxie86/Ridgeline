extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 var u=b.spawn(0,1,"SNP",0)
 var v=b.spawn(1,1,"RIF",0)
 u.p=Vector2(-40,0)
 v.p=u.p+Vector2(5,0)
 g.selected=[u]
 assert(b.toggle_cloak(u).contains("Research"))
 e.yards[0][4].progress=1
 e.stock[0]=Vector3.ONE*3000
 assert(e.research(0,e.CLOAK).contains("HQ Tier 3"))
 e.hq_tier=[3,3]
 g.command(83)
 await process_frame
 await process_frame
 var id=g.hud.RESEARCH_IDS[e.CLOAK]
 assert(g.hud.buttons.has(id))
 g.command(id)
 e.advance_research(0,100)
 assert(e.unlocked[0].has(e.CLOAK))
 g.command(58)
 g.selected=[u]
 var start=u.p
 b.move(u,start+Vector2(10,0),.1)
 var distance=start.distance_to(u.p)
 u.p=start
 g.command(166)
 b.spot()
 assert(u.cloaked and not u.seen)
 b.move(u,start+Vector2(10,0),.1)
 assert(distance>0 and abs(start.distance_to(u.p)/distance-.6)<.001)
 g.command(166)
 assert(not u.cloaked)
 g.command(166)
 b.fire(u,v)
 b.spot()
 assert(not u.cloaked and u.seen and u.cloak_ready==10)
 b.clock=9.99
 g.command(166)
 assert(not u.cloaked)
 b.clock=10
 g.command(166)
 assert(u.cloaked)
 var enemy=b.spawn(1,1,"SNP",0)
 enemy.p=start
 e.unlocked[1][e.CLOAK]=true
 g.fog=false
 enemy.seen=true
 assert(b.selectable_enemy(enemy))
 b.toggle_cloak(enemy)
 g.sync()
 assert(not b.selectable_enemy(enemy) and not g.actors[enemy.id].visible)
 assert(not b.focus_fire([u],enemy).ok)
 print("PASS late research, cloak, movement penalty, shot lockout, enemy hiding and targeting")
 g.queue_free()
 await process_frame
 quit()
