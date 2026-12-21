extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 scene.time_of_day=3
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.focus=Vector3.ZERO
 g.aim()
 var b=g.sim
 var lights=g.lighting
 var enemy=b.spawn(1,1,"HT",2)
 enemy.p=Vector2(9,0)
 g.fog=true
 for spotted in [false,true,false]:
  enemy.seen=spotted
  g.sync()
  assert(lights.spots[0].visible==spotted)
 for i in 7:
  var u=b.spawn(0,1,["HT","LT","IFV","ART","RKT","LT","HT"][i],i%5)
  u.p=Vector2(-9,i*2)
  u.dir=Vector2.RIGHT
 g.sync()
 assert(lights.spots.size()==5 and lights.spots.all(func(s):return s.visible))
 assert(-lights.spots[0].basis.z.x>.95)
 g.conditions.hour=1
 g.sync()
 assert(lights.spots.all(func(s):return not s.visible))
 g.conditions.weather=2
 g.sync()
 assert(lights.spots[0].visible)
 for i in 7:g.effects.append([Vector2(i,0),0,true,false])
 g.sync()
 assert(lights.bursts.size()==3 and lights.bursts.all(func(l):return l.visible))
 var energy=lights.bursts[0].light_energy
 b.clock=.23
 g.sync()
 assert(lights.bursts[0].light_energy<energy)
 b.clock=.68
 g.sync()
 assert(lights.bursts.all(func(l):return not l.visible))
 print("PASS hidden vehicle lights, weather, direction, pooling and artillery falloff")
 quit()
