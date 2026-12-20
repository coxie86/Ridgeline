extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 for mode in [true,false]:
  for ash in [true,false]:
   for size in 4:
    for quick in [true,false]:
     var b=load("res://battle.gd").new(ash,size,quick,mode)
     var counts=[0,6,16 if ash else 15,25 if ash else 24]
     assert(b.army.size()==counts[size]*2)
     assert(b.army.all(func(u):return not u.tank))
     assert(b.supply.stock[0].dot(Vector3.ONE)==(2500 if quick else 850))
     assert(b.supply.stock[0]==b.supply.stock[1])
     if size==0:
      for i in 330:b.step(.05)
      assert(b.supply.produced.min()>0)
 print("PASS 32 setups and empty army recruitment")
 var m=load("res://Setup.tscn").instantiate()
 root.add_child(m)
 current_scene=m
 m.action(1)
 m.action(5)
 m.action(7)
 m.action(10)
 m.action(8)
 for i in 4:await process_frame
 assert(current_scene.sim.annihilation and current_scene.sim.army.size()==48 and current_scene.sim.supply.stock[0].dot(Vector3.ONE)==2500)
 print("PASS configuration transferred to Kestrel")
 quit()
