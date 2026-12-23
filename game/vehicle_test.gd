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
 var c=Vector2(-97,0)
 b.clock=7
 var units=[]
 for kind in ["LT","HT","IFV","ART"]:
  var u=b.spawn(0,1,kind,0)
  units.append(u)
  u.p=c+Vector2(-6 if units.size()%2 else 5,-4 if units.size()<=2 else 4)
  u.dir=Vector2.from_angle(-.38)
  u.bearing=-.38
  u.mg_angle=-.38
 g.focus=g.world(c)
 g.sync()
 assert(g.actors[units[1].id].scale.x/g.actors[units[0].id].scale.x>1.5)
 var goal=g.world(Vector2(-90,-5),1)
 var start=g.aim_direct(units[2],"IFV",goal,0)
 var turret=g.actors[units[2].id].get_node("Turret")
 var barrel=turret.get_node("Barrel")
 assert(start.distance_to(barrel.get_node("Slide/Muzzle").global_position)<.001)
 assert(barrel.global_basis.x.normalized().dot(start.direction_to(goal))>.999)
 for u in units:u.sight=20
 g.fog=true
 var p=Vector2(-50,0)
 var far=Vector2(160,0)
 assert(not b.visible_at(p))
 var count=g.effects.size()
 g.trace(p,p,"wreck",{"side":1,"k":"ART"})
 assert(g.effects.size()==count+1 and not b.visible_at(p))
 g.trace(p,p,"wreck",{"side":1,"k":"FRAG"})
 g.trace(far,far,"wreck",{"side":1,"k":"ART"})
 assert(g.effects.size()==count+1)
 g.trace(far,far,"wreck",{"side":0,"k":"ART"})
 g.fog=false
 g.trace(far,far,"wreck",{"side":1,"k":"ART"})
 assert(g.effects.size()==count+3)
 print("Vehicle and distant blast checks passed")
 quit()
