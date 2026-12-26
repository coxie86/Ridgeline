extends SceneTree
const Battle=preload("res://battle.gd")
func _init():
 var b=Battle.new(false,0,false,false,false,true)
 for s in 2:
  b.supply.stock[s]=Vector3.ONE*5000
  b.supply.plan(s,b)
  assert(b.supply.queues[s].any(func(q):return q.auto and q.k=="GUN"))
  b.supply.queues[s].clear()
  b.supply.auto_fleet[s]=false
  b.supply.plan(s,b)
  assert(not b.supply.queues[s].any(func(q):return q.k in b.supply.FLEET))
 print("PASS both dock planners enabled by default and independently switchable")
 b=Battle.new(false,0,false,false,false,true)
 var ship=b.spawn(1,1,"LST",0)
 ship.p=Vector2(-512,0)
 ship.dir=Vector2.DOWN
 ship.sail_speed=12.0
 ship.moving=true
 for type in [1,3,4]:
  var a=b.post_data(Vector2(-625,0),0,type)
  a.progress=1
  b.posts.append(a)
  b.spot()
  assert(ship.seen)
  b.fixed_step(.1)
  assert(a.cd>.3 or ship.hp<100)
  if type!=1:
   var shell=b.rounds.pop_back()
   assert(shell.p.y>15 and not shell.has("lock"))
   var aim=shell.impact
   ship.p.y=-25
   assert(b.flight_position(shell,shell.flight).is_equal_approx(aim))
   ship.p.y=0
  b.posts.clear()
 print("PASS shore weapons detect and lead ships without steering shells")
 var rifle=b.spawn(1,0,"RIF",0)
 rifle.p=Vector2(-780,0)
 rifle.moving=true
 rifle.travel_velocity=Vector2(0,4)
 var gun=b.spawn(0,1,"ART",0)
 gun.p=Vector2(-640,0)
 b.fire(gun,rifle)
 var round=b.rounds.back()
 assert(round.p.y>10 and not round.has("lock"))
 var team=b.spawn(0,1,"DRN",1)
 team.p=Vector2(-680,0)
 rifle.seen=true
 assert(b.focus_fire([team],rifle).ok)
 b.update_drones(1.5)
 rifle.seen=false
 rifle.p.y=14
 b.update_drones(.1)
 assert(b.drones.front().goal==rifle.p)
 b.update_drones(1)
 assert(rifle.hp<50)
 var tank=b.spawn(1,1,"HT",0)
 tank.p=team.p+Vector2(80,0)
 tank.seen=true
 team.drone_ready=0
 b.auto_launch(team,tank.p)
 b.update_drones(1)
 tank.seen=false
 tank.p.y+=17
 b.update_drones(.1)
 assert(b.drones.front().goal==tank.p)
 b.update_drones(1)
 assert(tank.hp<50)
 print("PASS artillery lead and both drone types tracking through a turn")
 b=Battle.new(false,0,false,false,false,true)
 for s in 2:
  var route=b.Navy.landing(b,s)
  var post=b.post_data(route.beach,1-s,3)
  post.progress=1
  post.seen=true
  b.posts.append(post)
  b.intel.observe(b,s)
  var alternate=b.Navy.landing(b,s)
  assert(absf(route.beach.y-alternate.beach.y)>100)
  var boat=b.spawn(s,0,"LST",0)
  for j in 3:
   var unit=b.spawn(s,1,"RIF",0)
   unit.cross_goal=route.site.p
  b.Navy.assign_raids(b,s)
  assert(b.army.any(func(u):return u.side==s and u.has("raid_site")))
  b.Navy.dispatch(b,s)
  assert(boat.crossing==alternate.beach)
  var site=alternate.site
  site.owner=s
  var eng=b.spawn(s,1,"ENG",0)
  eng.p=site.p
  b.supply.stock[s]=Vector3.ONE*5000
  b.Navy.outpost(b,s)
  b.supply.assign(s)
  assert(b.supply.yards[s].any(func(y):return y.kind==1 and y.worker==eng.id and y.p.x*site.p.x>0))
 print("PASS mirrored threat-aware landings, resource raids and forward barracks")
 quit()
