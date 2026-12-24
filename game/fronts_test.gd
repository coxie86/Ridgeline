extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var game=scene.new()
 root.add_child(game)
 game.set_process(false)
 var b=game.sim
 var f=b.response.fronts
 for i in 10:
  var u=b.spawn(0,i%3,["RIF","HVI","MG","LT","AT"][i%5],0)
  u.p=Vector2(-154,i*3)
 b.intel.observe(b)
 b.response.review(b,0)
 assert(f.staged[0]==2 and not f.fronts[0].is_empty())
 game.command(15)
 game.command(-90)
 game.command(-92)
 game.command(-95)
 assert(f.percent[0]==20)
 var reserve=b.army.filter(func(u):return u.has("reserve_at"))[0]
 b.response.assign(b,reserve,{"index":0,"p":b.points[0].p,"reason":"test"})
 b.response.review(b,0)
 assert(f.staged[0]==1 and f.committed[0]==1)
 game.command(-93)
 var team=b.teams[1]
 game.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(game.hud.buttons.has(-1000-team.id))
 game.command(-1000-team.id)
 b.response.review(b,0)
 assert(f.staged[0]==team.members.size())
 var chosen=team.members.front()
 b.order([chosen],Vector2(20,40))
 b.response.review(b,0)
 assert(not chosen.has("reserve_at") and chosen.target==Vector2(20,40))
 print("PASS reserve quota, dispatch accounting, platoon controls and orders")
 for city in [false,true]:
  var sim=load("res://battle.gd").new(false,0,false,false,city)
  var ai=sim.response
  var front=ai.fronts
  sim.clock=60
  for i in 10:sim.spawn(0,1,"RIF" if i%2 else "MG",0)
  sim.intel.observe(sim)
  ai.review(sim,0)
  var op=front.attack[0]
  assert(not op.is_empty() and op.phase=="Gather" and sim.passable(op.rally))
  var group=sim.army.filter(func(u):return u.has("operation"))
  assert(group.size()>=2)
  for u in group:u.p=op.rally
  ai.review(sim,0)
  assert(op.phase=="Attack")
  for u in group.slice(1):sim.order([u],Vector2.ZERO)
  ai.review(sim,0)
  assert(op.phase=="Regroup")
  ai.review(sim,0)
  assert(front.attack[0].is_empty())
  print("PASS staging, coordinated advance, regroup on map city=",city)
 var sea=load("res://battle.gd").new(false,0,false,false,false,true)
 var ship=sea.spawn(0,1,"LST",0)
 var boat=sea.spawn(0,1,"GUN",0)
 var cruiser=sea.spawn(0,1,"CRS",0)
 ship.target=Vector2(700,0)
 ship.crossing=ship.target
 ship.manifest.append({"k":"RIF"})
 sea.Navy.screen_convoys(sea,0)
 assert(boat.screen_goal.x>ship.p.x and cruiser.landing==ship.target)
 sea.order([boat],Vector2.ZERO)
 sea.Navy.screen_convoys(sea,0)
 assert(not boat.has("screen_goal"))
 print("PASS naval screen, cruiser support and explicit sailing orders")
 var supply_map=load("res://battle.gd").new(false,0)
 supply_map.supply.depots[0].owner=0
 supply_map.points[1].owner=0
 supply_map.lines.refresh(supply_map)
 supply_map.response.fronts.trace(supply_map,1)
 assert(supply_map.response.fronts.critical[1][3]>=1)
 supply_map.supply.depots[1].owner=0
 supply_map.lines.refresh(supply_map)
 supply_map.response.fronts.trace(supply_map,1)
 assert(not supply_map.response.fronts.critical[1].has(3))
 print("PASS vulnerable relay and alternate supply route")
 var crossing=load("res://battle.gd").new(false,0,false,false,false,true)
 var one=crossing.spawn(0,1,"LST",0)
 var two=crossing.spawn(0,1,"LST",0)
 for i in 8:
  var unit=crossing.spawn(0,1,"RIF",0)
  unit.cross_goal=crossing.points[4].p
 crossing.Navy.dispatch(crossing,0)
 assert(one.waiting.size()==4 and two.waiting.is_empty())
 crossing.points[4].owner=0
 crossing.Navy.dispatch(crossing,0)
 assert(two.waiting.size()==4)
 print("PASS automatic first wave and beachhead release")
 game.queue_free()
 await process_frame
 quit()
