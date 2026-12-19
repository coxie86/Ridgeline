extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var route=load("res://transport.gd").new(null)
 var path=route.dispatch(Vector2(-130,9),Vector2(109,12))
 assert(path.size()>225)
 assert(path.all(func(p):return abs(p.x)>=5 or route.road(p)))
 assert(path.filter(func(p):return route.road(p)).size()>200)
 assert(abs(route.stop(Vector2(0,20)).x)>=5)
 print("PASS Kestrel bridges, water pickup and road use")
 var ash=load("res://ash.gd").new()
 var trail=load("res://transport.gd").new(ash)
 var way=trail.dispatch(Vector2(-140,0),Vector2(140,0))
 assert(way.size()>200 and way.all(func(p):return not ash.grid.is_point_solid(p)))
 assert(way.filter(func(p):return trail.road(p)).size()>160)
 print("PASS Ashfall road preference and obstacle avoidance")
 var scene=load("res://valley.gd")
 scene.crater=false
 var g=load("res://Valley.tscn").instantiate()
 root.add_child(g)
 var b=g.sim
 var a=b.army[0]
 var w=b.walls.filter(func(x):return x.side==-1)[0]
 a.p=w.p
 b.order([a],w.p)
 b.think(a,.05)
 assert(a.covered and a.wall>=0)
 w.hp=0
 b.think(a,.05)
 assert(not a.covered)
 b.spot()
 g.last_spot=-1
 g.sync()
 var entry=g.barricades[b.walls.find(w)]
 assert(not entry[0].visible and entry[3].visible)
 print("PASS single garrison and collapse")
 a.p=Vector2(-122,0)
 a.hp=80
 b.medical_step(.05)
 assert(b.remains.size()==1 and b.wounded.size()==1)
 b.wounded[0].left=.02
 b.medical_step(.05)
 assert(b.remains.size()==2)
 var tank=b.army.filter(func(u):return u.tank)[0]
 tank.hp=0
 b.step(.05)
 g.sync()
 assert(g.visible_remains.size()==3)
 b.casualty(Vector2(105,21),1,.33)
 g.last_spot=-1
 g.sync()
 assert(g.undiscovered.size()==1)
 a.p=Vector2(105,21)
 b.clock+=600
 b.spot()
 g.sync()
 assert(g.undiscovered.is_empty() and g.visible_remains.size()==4)
 print("PASS permanent fatalities, bleed-out, wreck and later discovery")
 b.wounded.append({"p":Vector2(-112,0),"unit":a.id,"stable":true,"side":0})
 b.medical_step(.05)
 g.sync()
 assert(g.van_models.size()==1)
 for i in 180:b.medical_step(.05)
 g.sync()
 assert(g.van_models.is_empty() and b.vans.is_empty() and g.visible_remains.size()==4)
 print("PASS dispatch and return")
 # Allow the audio mixer to finish the destruction sound before teardown.
 await create_timer(1.5).timeout
 g.queue_free()
 await process_frame
 quit()
