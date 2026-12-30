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
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 e.hq_tier=[3,3]
 e.stock[0]=Vector3.ZERO
 assert(b.call_reserves(1,1) is String and b.army.is_empty())
 e.stock[0]=Vector3.ONE*5000
 g.command(10)
 g.command(51)
 g.command(57)
 g.command(96)
 var heavy=g.selected[0]
 assert(heavy.lane==2 and not heavy.rail and heavy.shield and heavy.charge==60 and heavy.stats.damage==39)
 for i in [0,4]:e.yards[0][i].progress=1
 assert(e.research(0,e.RAIL).ends_with("queued"))
 e.advance_research(0,100)
 g.sync()
 assert(heavy.rail and heavy.stats.damage==68)
 assert(heavy.team and not heavy.hold and g.actors[heavy.id].has_meta("rail"))
 var paid=e.stock[0]
 assert(b.call_reserves(1,1) is String and e.stock[0]==paid)
 b.clock+=90
 var cap=b.cfg.population
 b.cfg.population=e.pop(0)+29
 assert(b.call_reserves(1,0)=="Population limit" and e.stock[0]==paid)
 b.cfg.population=cap
 g.command(55)
 g.command(97)
 assert(g.selected.size()==3 and g.selected.all(func(u):return u.lane==0 and u.team and u.k=="RIF"))
 assert(e.stock[0]==paid-3*e.unit_cost("RIF"))
 for i in [2,3]:
  b.clock+=90
  var group=b.call_reserves(i,-1)
  assert(group.size()==3 and group.all(func(u):return u.team and u.p.distance_to(b.bases[0].p)<22))
 print("PASS four packages, upgrades, platoons, cooldown, prices and population")
 var rock=b.ash.rocks[0]
 var low=b.ash.rocks[2]
 assert(not b.passable(rock,true) and not b.passable(low) and b.passable(low,true))
 for k in ["LT","HT","ART","IFV","RKT"]:
  var vehicle=b.spawn(0,1,k,4)
  vehicle.p=low-Vector2(4,0)
  var crossed=false
  for i in 225:
   b.clock+=.05
   b.move(vehicle,low+Vector2(4,0),.05)
   if b.ash.rubble.has(vehicle.p.round()):crossed=true
  assert(crossed and vehicle.p.distance_to(low+Vector2(4,0))<.3)
 print("PASS five vehicle types cross low rubble while large formations stay blocked")
 var road=Vector2(-120,0)
 b.casualty(road,0,0)
 b.casualty(road+Vector2(3,0),1,0,"LT")
 var tank=b.spawn(0,1,"HT",4)
 tank.p=road-Vector2(4,0)
 var passed_body=false
 var passed_wreck=false
 for i in 250:
  var start=tank.p
  b.move(tank,road+Vector2(7,0),.05)
  b.resolve_motion(tank,start)
  if tank.p.distance_to(road)<.6:passed_body=true
  if tank.p.distance_to(road+Vector2(3,0))<.6:passed_wreck=true
 assert(passed_body and passed_wreck and tank.p.x>road.x+6)
 print("PASS tank crosses fallen infantry and vehicle wreck")
 quit()
