extends SceneTree

func _initialize():
 var b=load("res://battle.gd").new(false,0,true)
 for k in ["AH","TH"]:
  var u=b.spawn(0,1,k,4)
  u.p=Vector2.ZERO
  u.dir=Vector2.RIGHT
  var goal=Vector2(50,0)
  assert(u.altitude==13.0)
  var braking=false
  for i in 180:
   var prev=u.velocity
   b.Air.travel(b,u,goal,.05)
   assert(u.velocity.length()<=u.stats.speed+.001)
   assert(prev.distance_to(u.velocity)<=.451)
   if i==12:assert(b.Air.frame(u).x.y<-.1)
   if u.velocity.x>1 and u.pitch>.1:braking=true
  assert(braking and not u.moving and u.p==goal and abs(u.pitch)<.01)
  for i in 12:b.Air.travel(b,u,goal-Vector2(9,0),.05)
  assert(u.dir.x>.99 and u.velocity.x<0 and b.Air.frame(u).x.y>.1)
  for i in 12:b.Air.travel(b,u,goal+Vector2(0,50),.05)
  assert(u.dir.y>.7 and u.dir.x>.4 and b.Air.frame(u).z.y<-.04)
  print("PASS ",k," acceleration, braking, hover, reverse and banking")
 quit()
