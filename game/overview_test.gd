extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var menu=load("res://Setup.tscn").instantiate()
 root.add_child(menu)
 var config=load("res://valley.gd")
 menu.action(1)
 for fog in [true,false]:
  for revealed in [true,false]:
   if config.start_fog!=fog:menu.action(11)
   if config.start_explored!=revealed:menu.action(12)
   var view=load("res://Valley.tscn").instantiate()
   root.add_child(view)
   view.set_process(false)
   assert(view.fog==fog and view.explore!=revealed)
   var red=view.sim.army.filter(func(a):return a.side==1)[0]
   assert(view.actors[red.id].visible!=fog)
   assert(view.explored.get_pixel(176,120).a>.8)
   view.survey(Vector2.ZERO,4)
   assert(view.explored.get_pixel(176,120).a==0)
   view.free()
 print("PASS independent setup switches and scouting memory")
 menu.action(0)
 menu.action(8)
 for i in 4:await process_frame
 var g=root.get_child(root.get_child_count()-1)
 g.set_process(false)
 var b=g.sim
 for sites in [b.points,load("res://battle.gd").new().points]:
  var shares=g.hud.territory(sites)
  assert(is_equal_approx(shares[2],1.0))
  for i in sites.size():
   assert(Geometry2D.is_point_in_polygon(g.hud.map_xy(sites[i].p),g.hud.sectors[i]))
   sites[i].owner=i%2
  shares=g.hud.territory(sites)
  assert(is_equal_approx(shares[0]+shares[1],1.0))
  assert(shares[0]>0 and shares[1]>0 and shares[2]==0)
  sites[0].owner=1
  assert(g.hud.territory(sites)[0]<shares[0])
 print("PASS complete area coverage and live ownership changes on both maps")
 g.command(15)
 g._process(.1)
 assert(g.paused and b.clock==0)
 g.command(6)
 g.command(7)
 for tab in [10,15,50]:
  g.command(tab)
  var before=b.clock
  g._process(.1)
  assert(is_equal_approx(b.clock-before,.2))
 g.command(6)
 var frozen=b.clock
 g._process(.1)
 assert(b.clock==frozen)
 g.command(6)
 b.points[0].owner=0
 b.points[0].cap=1.0
 b.scores[0]=b.cfg.victory_points-.01
 g._process(.1)
 assert(b.victor==0 and g.strategy==0)
 print("PASS deployment, live time, speed, manual pause and end of match")
 quit()
