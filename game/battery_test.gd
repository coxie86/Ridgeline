extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 g.fog=false
 var b=g.sim
 var e=b.supply
 e.hq_tier[0]=2
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.stock[0]=Vector3.ONE*10000
 for i in 4:
  assert(b.place(Vector2(-140,20+i*18),11 if i<2 else 13).begins_with("Placed"))
 for yard in e.yards[0]:
  if yard.paid:yard.progress=1
 g.sync()
 assert(e.online(0)==3 and e.online(0,3)==2)
 for k in ["RIF","RIF","RIF","LT","LT"]:e.recruit(0,k)
 assert(e.assignments(0)==[1,2,6,3,7])
 e.update(b,2)
 assert(e.queues[0].all(func(q):return q.left==e.cfg.units[q.k].seconds-2))
 g.inspect_site(7)
 assert(g.production_tab==2)
 g.command(14)
 assert(e.assignments(0)==[1,2,6,3])
 print("PASS five concurrent queues and isolated depot cancellation")
 var m=b.spawn(0,1,"MTR",0)
 m.p=Vector2(-61,32)
 b.ability(m,63,m.p+Vector2(16,-12))
 g.sync()
 for i in 43:b.think(m,.05)
 assert(b.rounds.is_empty() and not m.deployed)
 b.think(m,.05)
 assert(m.deployed and b.rounds.size()==1)
 check_bore(g,m)
 var start=m.p
 b.move(m,start+Vector2.RIGHT*4,.05)
 assert(m.p==start and m.pack>1 and not m.deployed)
 m.moving=true
 m.still=10
 b.fire(m,{"p":start+Vector2.RIGHT*20})
 assert(b.rounds.is_empty())
 print("PASS stationary setup, pack and moving fire lockout")
 for k in ["ART","AT","RKT"]:
  var unit=b.spawn(0,1,k,0)
  unit.p=Vector2(-110,20)
  g.sync()
  b.fire(unit,{"p":unit.p+Vector2(24,18) if k!="AT" else unit.p+Vector2(12,9)})
  check_bore(g,unit)
  b.rounds.clear()
 print("PASS animated muzzle origins and launch angles")
 quit()

func check_bore(g,u):
 var b=g.sim
 g.sync()
 var a=g.actors[u.id]
 var r=b.rounds.pop_front()
 var tip
 var axis
 if u.k=="AT":
  var body=a.get_child(0).get_node("Body")
  tip=body.to_global(Vector3(.924,.55,.245))
  axis=body.global_basis.x.normalized()
 else:
  var pivot=(a.get_child(0) if u.k=="MTR" else a).get_node("Launcher")
  var offset=Vector3(0,-.27,-.38) if u.k=="RKT" else Vector3.ZERO
  tip=pivot.to_global(Vector3.RIGHT*b.BORES[u.k].y+offset)
  axis=pivot.global_basis.x
 var tangent=r.origin.direction_to(r.impact+Vector3.UP*4*r.lift)
 print(u.k," muzzle error ",tip.distance_to(r.origin)," alignment ",axis.dot(tangent))
 assert(tip.distance_to(r.origin)<.02 and axis.dot(tangent)>.999)
