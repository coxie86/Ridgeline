extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,0,false,false,false,true)
 var kit=load("res://models.gd").new()
 for kind in ["GUN","LST","DDG","CRS"]:
  var u=b.spawn(0,1,kind,0)
  var actor=b.ash.model(kit,u)
  root.add_child(actor)
  u.p=Vector2(-350,0)
  u.target=Vector2(350,0)
  var dt=.05
  for i in 180:
   var before=u.sail_speed
   b.clock+=dt
   b.Navy.update(b,u,dt)
   assert(u.sail_speed>=before and u.sail_speed-before<.6)
  assert(is_equal_approx(u.sail_speed,float(u.stats.speed)))
  var start=u.p
  var old=u.wash.back().p
  u.target=u.p+Vector2(0,250)
  for i in 20:
   var heading=u.dir.angle()
   b.clock+=dt
   b.Navy.update(b,u,dt)
   assert(absf(angle_difference(heading,u.dir.angle()))<.045)
  assert(u.p.x>start.x and u.p.y>start.y and u.sail_speed<u.stats.speed)
  assert(u.wash.any(func(s):return s.p==old))
  b.ash.pose(actor,u,b.clock)
  var wake=actor.get_node("Wake")
  assert(wake.visible and wake.mesh.get_surface_count()==5 and u.wash.size()<=30)
  b.order([u],null)
  start=u.p
  for i in 160:
   b.clock+=dt
   b.Navy.update(b,u,dt)
   if i==0:assert(u.sail_speed>0)
  assert(u.p.distance_to(start)>1 and not u.moving)
  assert(u.wash.is_empty())
  b.ash.pose(actor,u,b.clock)
  assert(not wake.visible)
  u.target=u.p-u.dir*140
  var goal=u.target
  for i in 600:
   b.clock+=dt
   b.Navy.update(b,u,dt)
   assert(b.ash.water(u.p))
   if not u.moving:break
  print(kind," final gap ",u.p.distance_to(goal)," speed ",u.sail_speed)
  assert(u.p.distance_to(goal)<.4 and not u.moving)
  actor.free()
 print("PASS acceleration, turning, coasting, wake history and reversal for all four ship classes")
 quit()
