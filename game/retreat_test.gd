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
 var u=b.spawn(0,1,"MG",2)
 u.p=Vector2(-80,0)
 u.mark=u.p+Vector2(7,0)
 u.deployed=true
 u.sup=90
 var v=b.spawn(1,1,"RIF",0)
 v.p=u.p+Vector2(4,0)
 v.seen=true
 g.selected=[u]
 g.command(5)
 b.order([u],Vector2.ZERO)
 b.focus_fire([u],v)
 g.command(65)
 b.think(u,.05)
 assert(u.forced_return and u.p.x< -80 and u.target==null and not u.hold and u.pursuit==0)
 assert(not u.deployed and u.pack==0 and u.mark==null and v.hp==100)
 u.p=b.bases[0].p
 b.think(u,.05)
 assert(not u.forced_return and not u.retreat)
 var r=b.spawn(0,1,"RIF",1)
 r.p=Vector2(-85,0)
 r.morale=0
 r.dig=4
 r.hold=true
 b.think(r,.05)
 assert(r.forced_return and not r.hold and r.dig<0 and r.p.x< -85)
 print("PASS manual and morale retreat, orders locked, refit release")
 b.army=[r]
 r.p=b.bases[0].p
 for i in 180:b.think(r,.05)
 assert(not r.retreat)
 r.p=Vector2(-96,15)
 b.walls.clear()
 r.incoming=2
 b.think(r,.05)
 assert(r.prone and not r.moving and is_equal_approx(b.protection(v.p,r),.85))
 r.incoming=0
 b.think(r,.05)
 assert(not r.prone)
 b.fort(r.p+Vector2(3,0),0)
 r.incoming=2
 b.think(r,.05)
 assert(r.task=="Take cover" and not r.prone)
 for i in 20:b.think(r,.05)
 assert(r.covered and r.wall==0 and not r.prone)
 print("PASS prone mitigation, recovery and dash to nearby cover")
 b.ash=load("res://ash.gd").new()
 var a=b.ash
 var p=Vector2(-101,19)
 a.heights[p]=0.0
 a.heights[p+Vector2.ONE]=2.0
 a.heights[p+Vector2.RIGHT]=1.0
 a.heights[p+Vector2.DOWN]=0.0
 assert(is_equal_approx(a.height(p+Vector2(.75,.25)),1.0))
 assert(is_equal_approx(a.height(p+Vector2(.25,.75)),.5))
 var tank=b.spawn(0,1,"HT",0)
 tank.p=p
 r.p=p+Vector2(6,0)
 g.sync()
 var hull=g.actors[tank.id]
 for x in [-1.55,0,1.55]:
  for z in [-.83,0,.83]:
   var foot=hull.to_global(Vector3(x,0,z))
   assert(foot.y+.001>=a.height(Vector2(foot.x,foot.z)))
 for man in g.actors[r.id].get_children():
  var foot=man.global_position
  assert(foot.y+.001>=a.height(Vector2(foot.x,foot.z)))
 print("PASS rendered triangle heights, hull footprint and individual soldiers")
 g.queue_free()
 await process_frame
 quit()
