extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=true
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var hud=g.hud
 var u=b.spawn(0,1,"RIF",0)
 assert(b.extent==Vector2(250,250))
 assert(hud.MAP.size.x==hud.MAP.size.y and hud.MINI.size.x==hud.MINI.size.y)
 assert(hud.fog_region==Rect2(2,30,500,500))
 for d in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
  var p=d*250
  b.order([u],p*2)
  assert(u.target==p and b.passable(p) and b.passable(p,true))
  assert(not b.passable(p+d) and not b.in_bounds(p,1))
  assert(b.ash.grid.is_in_boundsv(Vector2i(p)))
  assert(b.ash.vehicle_routes().is_in_boundsv(Vector2i(p)))
  assert(hud.map_point(hud.map_xy(p)).distance_to(p)<.001)
  assert(hud.mini_world(hud.mini_xy(p)).distance_to(p)<.001)
  g.focus=Vector3(p.x*2,0,p.y*2)
  g.aim()
  assert(g.focus==Vector3(p.x,0,p.y))
  g.survey(p,6)
  assert(g.explored.get_pixel(int(252+p.x),int(280+p.y)).a==0)
 print("PASS 500 m playable square, camera, orders, fog, pathfinding and both maps")
 g.queue_free()
 await process_frame
 quit()
