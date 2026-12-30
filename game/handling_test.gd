extends SceneTree
const Battle=preload("res://battle.gd")
const DT=.05

func _init():
 var b=Battle.new(false,0)
 for k in b.DRIVE:
  var u=b.spawn(0,1,k,4)
  u.p=Vector2(-125,30)
  var spec=b.DRIVE[k]
  for i in 80:b.move(u,Vector2(-20,30),DT)
  var origin=u.p
  assert(u.pace>0)
  for i in 330:
   var nose=u.dir
   var speed=u.pace
   var pos=u.p
   b.move(u,origin-Vector2(40,0),DT)
   assert(absf(nose.angle_to(u.dir))<=spec.z*DT+.0001,k)
   assert(u.pace-speed<=spec.x*DT+.001 and speed-u.pace<=spec.y*DT+.001,k)
   if pos.distance_to(u.p)>.001:assert(pos.direction_to(u.p).dot(u.dir)>.999)
  assert(u.p.distance_to(origin-Vector2(40,0))<.3 and u.pace==0,k)
  b.army.erase(u)
  print("PASS ",k," accelerates, brakes and turns through reversal")
 for k in ["AH","TH","HKD"]:
  var u=b.spawn(0,1,k,4)
  u.p=Vector2.ZERO
  u.velocity=u.dir*u.stats.speed
  for i in 200:
   var nose=u.dir
   var speed=u.velocity
   b.Air.travel(b,u,Vector2(-120,0),DT)
   assert(absf(nose.angle_to(u.dir))<1.76*DT)
   assert(u.velocity.distance_to(speed)<9.01*DT)
  assert(u.p.x<0)
  print("PASS ",k," reversal")
 for side in 2:
  for j in 5:
   var sim=Battle.new(false,0)
   sim.supply.yards[side][5].progress=1
   var jet=sim.spawn(side,1,"JET",0)
   jet.p=[Vector2.ZERO,Vector2(-100,50),Vector2(158,-111),Vector2(208,0),Vector2(0,154)][j]
   jet.dir=Vector2.from_angle(j*1.24)
   jet.velocity=jet.dir*jet.stats.speed
   jet.retreat=true
   for i in 800:
    var nose=jet.dir
    var speed=jet.velocity.length()
    sim.clock+=DT
    sim.think(jet,DT)
    assert(absf(nose.angle_to(jet.dir))<1.4*DT)
    assert(absf(speed-jet.velocity.length())<25*DT)
    if not jet.retreat:break
   assert(not jet.retreat and jet.velocity.length()>30)
 print("PASS ten jet approaches and takeoffs")
 for k in b.DRIVE:
  var sim=Battle.new(false,0)
  var vehicle=sim.spawn(0,1,k,4)
  vehicle.p=Vector2(-140,25)
  var obstacle=sim.spawn(0,1,"HT",4)
  obstacle.p=Vector2(-120,25)
  var goal=Vector2(-90,25)
  for i in 440:
   var pos=vehicle.p
   var nose=vehicle.dir
   sim.clock+=DT
   sim.move(vehicle,goal,DT)
   if vehicle.p!=pos:sim.resolve_motion(vehicle,pos)
   assert(vehicle.p.distance_to(obstacle.p)>=sim.clearance(vehicle,obstacle))
   assert(absf(nose.angle_to(vehicle.dir))<=sim.DRIVE[k].z*DT+.0001)
   if vehicle.p.distance_to(goal)<.25:break
  assert(vehicle.p.distance_to(goal)<.25,k)
 print("PASS seven stationary vehicle bypasses")
 quit()
