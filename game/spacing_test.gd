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
 g.audio.silent=true
 var b=g.sim
 var left=b.spawn(0,1,"RIF",0)
 var right=b.spawn(0,1,"RIF",1)
 left.p=Vector2(-55,20)
 right.p=Vector2(-35,20)
 b.order([left],right.p)
 b.order([right],left.p)
 g.sync()
 var previous={}
 var minimum=10.0
 for tick in 240:
  b.clock+=.05
  for u in [left,right]:
   var start=u.p
   b.move(u,u.target,.05)
   b.resolve_motion(u,start)
  assert(left.p.distance_to(right.p)>=2.6399)
  g.sync()
  var positions=[]
  for u in [left,right]:
   for man in g.actors[u.id].get_children():
    var p=Vector2(man.global_position.x,man.global_position.z)
    for other in positions:minimum=minf(minimum,p.distance_to(other))
    positions.append(p)
    assert(previous.get(man,p).distance_to(p)<.4)
    previous[man]=p
 print("Minimum spacing ",minimum," final ",left.p," ",right.p)
 assert(minimum>=.6599)
 assert(left.p.distance_to(left.target)<.26 and right.p.distance_to(right.target)<.26)
 for j in 15:
  b.clock+=.05
  left.dir=-left.dir
  g.sync()
  for man in g.actors[left.id].get_children():
   assert(previous[man].distance_to(Vector2(man.global_position.x,man.global_position.z))<.01)
 print("PASS crossing squads, stride limits and stationary facing")
 left.target=null
 left.task="Advance"
 b.move(left,left.p+Vector2.RIGHT*4,.05)
 var x=left.p.x
 b.move(left,left.p+Vector2.LEFT*4,.05)
 assert(left.p.x>x)
 b.order([left],left.p+Vector2.LEFT*4)
 b.move(left,left.target,.05)
 assert(left.p.x<=x)
 print("PASS automatic commitment and immediate player override")
 quit()
