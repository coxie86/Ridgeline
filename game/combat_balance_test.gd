extends SceneTree
const B=preload("res://battle.gd")
var failures=0
func check(ok,msg):
 if not ok:
  failures+=1
  print("FAIL ",msg)
 else:print("PASS ",msg)
func _init():
 var b=B.new(false,0,true)
 b.posts.clear()
 b.walls.clear()
 var truck=b.spawn(0,1,"FLK",0)
 truck.p=Vector2(-135,10)
 truck.cd=0
 var a=b.spawn(1,1,"AH",0)
 var near=b.spawn(1,1,"TH",0)
 var friend=b.spawn(0,1,"HKD",0)
 var high=b.spawn(1,1,"JET",0)
 a.p=truck.p+Vector2(50,0)
 near.p=a.p+Vector2(2,0)
 friend.p=a.p
 high.p=a.p
 b.fire(truck,a)
 check(a.hp==100 and b.rounds.size()==1 and b.rounds[0].k=="FLAK","delayed shell")
 b.clock=b.rounds[0].end+.001
 b.resolve()
 check(a.hp<near.hp and near.hp<100 and friend.hp==100 and high.hp==100,"3D falloff, altitude and friendly exclusion")
 var at=b.spawn(1,1,"AT",0)
 at.p=truck.p+Vector2(80,0)
 truck.moving=true
 truck.travel_velocity=Vector2(0,7)
 b.fire(at,truck)
 var shot=b.rounds.back()
 check(not shot.has("lock") and shot.p.y>truck.p.y+6 and shot.power==60,"AT predicts movement with fixed aim and 60 damage")
 truck.p.y-=10
 b.clock=shot.end+.01
 b.resolve()
 check(truck.hp==100,"AT misses after direction change")
 var hits=0
 var launches=0
 for i in 100:
  b.clock=10.0+i*.27
  truck.cd=0
  at.p=truck.p+Vector2(15+i%10*10,0)
  b.launch(at,truck.p,"AT",60)
  var incoming=b.rounds.back()
  if b.fire_flak(truck):
   launches+=1
   b.clock=b.rounds.back().end+.0001
   b.resolve()
   if incoming.get("intercepted",false):hits+=1
  b.rounds.clear()
 print("Interceptions per 100, 15–105 m: ",hits," from ",launches," shots")
 check(hits>0 and hits<90,"partial interception")
 truck.cd=0
 at.p=truck.p+Vector2(50,0)
 b.launch(at,at.p+Vector2(25,0),"AT",60)
 b.launch(at,truck.p,"SMOKE",0)
 b.launch(friend,truck.p,"AT",60)
 check(not b.fire_flak(truck),"ignore departing, smoke and friendly rounds")
 b.rounds.clear()
 b.launch(at,truck.p,"AT",60)
 var first=b.rounds.back()
 check(b.fire_flak(truck) and not b.fire_flak(truck),"shared reload")
 var shell=b.rounds.back()
 shell.impact=b.flight_position(first,shell.end-first.time)
 b.clock=first.end+.01
 b.resolve()
 check(first.get("intercepted",false) and truck.hp==100,"earlier burst wins on coarse tick")
 check(b.cfg.units.HKD.pop==14 and b.cfg.units.UGV.pop==10 and b.supply.unit_cost("HKD")==Vector3(54,261,135) and b.supply.unit_cost("UGV")==Vector3(36,174,90),"population and split costs")
 b=B.new(false,0,true)
 b.posts.clear()
 var drone=b.spawn(0,1,"HKD",0)
 drone.p=Vector2(-110,0)
 drone.hold=true
 var tank=b.spawn(1,1,"HT",0)
 tank.p=drone.p+Vector2(45,0)
 tank.seen=true
 for i in 4:
  drone.cd=0
  b.think(drone,.05)
  b.think(drone,.05)
  b.clock+=3
 check(drone.missiles==0 and b.rounds.size()==4 and b.rounds[0].lock==tank and tank.hp==100,"four missiles, no cooldown bypass")
 b.rounds.clear()
 tank.seen=false
 var inf=b.spawn(1,1,"RIF",0)
 inf.p=drone.p+Vector2(12,0)
 inf.seen=true
 drone.cd=0
 b.think(drone,.05)
 check(inf.hp<100 and b.rounds.is_empty(),"pulse against infantry")
 b.clock+=10
 b.think(drone,.05)
 check(drone.missiles==4,"magazine refills")
 inf.hp=100
 drone.cd=0
 b.think(drone,.05)
 check(inf.hp<100 and drone.missiles==4,"pulse preserves loaded missiles")
 for escape in [true,false]:
  b=B.new(false,0,true)
  var sam=b.post_data(Vector2(-130,0),0,10)
  var jet=b.spawn(1,1,"JET",0)
  jet.p=sam.p+Vector2(40,0)
  jet.flares=0
  b.launch(sam,jet.p,"AT",56,0,jet)
  for j in 100:
   b.clock+=.05
   if escape:jet.p.x+=1.7
   b.resolve()
  check(b.rounds.is_empty() and ((jet.hp==100)==escape),"finite chase, fleeing = "+str(escape))
 for k in ["AH","TH","HKD","JET"]:
  b=B.new(false,0,true)
  var plane=b.spawn(0,1,k,0)
  plane.velocity=Vector2(12,0)
  plane.hp=0
  b.step(.05)
  check(b.crashes.size()==1 and not b.army.has(plane),k+" detached")
  b.step_crashes(.3)
  check(b.crashes[0].altitude<plane.altitude and b.crashes[0].p.x>plane.p.x,k+" falls forward")
  for i in 80:b.step_crashes(.05)
  check(b.crashes.is_empty() and b.remains.size()==1,k+" single impact")
 print("COMBAT failures ",failures)
 quit(failures)
