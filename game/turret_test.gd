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
 g.fog=false
 g.explore=false
 g.paused=false
 var b=g.sim
 g.audio.silent=true
 for kind in ["LT","HT","IFV","RAIL","MG"]:
  var u=b.spawn(0,1,"HT" if kind in ["RAIL","MG"] else kind,0)
  u.p=Vector2(-100,b.army.size()*7)
  if kind=="RAIL":b.supply.equip(u,"rail")
  g.sync()
  var actor=g.actors[u.id]
  var mount=actor.get_node("RoofMG" if kind=="MG" else "Turret")
  var barrel=mount.get_node("Barrel")
  var hinge=barrel.position
  var slide=barrel.get_node("Slide")
  var muzzle=slide.get_node("Muzzle")
  for elevation in [-2,7]:
   actor.rotation.z=.14
   var goal=actor.to_global(Vector3(10,elevation,5))
   var start=g.aim_direct(u,kind,goal,0)
   assert(mount.position.is_zero_approx() and mount.basis.y.is_equal_approx(Vector3.UP))
   assert(barrel.position==hinge and sign(barrel.rotation.z)==sign(elevation))
   assert(start.distance_to(muzzle.global_position)<.001)
   assert(barrel.global_basis.x.normalized().dot(start.direction_to(goal))>.99999)
  b.clock+=.055
  g.sync()
  assert(slide.position.x < -hinge.x and mount.position.is_zero_approx())
  b.clock+=.3
  g.sync()
  assert(slide.position.is_equal_approx(-hinge) and mount.basis.y.is_equal_approx(Vector3.UP))
  print("PASS independent elevation, recoil and muzzle ",kind)
 var art=b.spawn(0,1,"ART",0)
 art.p=Vector2(-5,0)
 g.sync()
 var chassis=g.actors[art.id]
 var tube=chassis.get_node("Launcher")
 assert(abs(chassis.rotation.z)>.01)
 b.fire(art,{"p":art.p+Vector2(28,10)})
 g.sync()
 var r=b.rounds.back()
 assert(tube.position.is_equal_approx(Vector3.UP*b.BORES.ART.x))
 assert(tube.to_global(Vector3.RIGHT*b.BORES.ART.y).distance_to(r.origin)<.001)
 assert(chassis.get_node("Turret").basis.y.is_equal_approx(Vector3.UP))
 print("PASS sloped artillery mount and projectile")
 quit()
