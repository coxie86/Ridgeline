extends SceneTree
func _initialize():
 run.call_deferred()
func run():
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
 var tank=b.spawn(0,1,"LT",4)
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
 print("PASS persistent fatalities, bleed-out, wreck and later discovery")
 b.clock+=301
 g.sync()
 assert(b.remains.is_empty() and g.visible_remains.is_empty() and g.prototypes.is_empty())
 g.fog=false
 for j in b.REMAINS_LIMIT+12:b.casualty(Vector2(j,0),0,0)
 g.sync()
 assert(b.remains.size()==b.REMAINS_LIMIT and g.visible_remains.size()==b.REMAINS_LIMIT)
 assert(b.remains.front().p.x==12)
 b.casualty(Vector2.ZERO,0,0)
 g.sync()
 assert(g.visible_remains.size()==b.REMAINS_LIMIT)
 print("PASS timed and oldest-first remains cleanup")
 # Allow the audio mixer to finish the destruction sound before teardown.
 await create_timer(1.5).timeout
 g.queue_free()
 await process_frame
 quit()
