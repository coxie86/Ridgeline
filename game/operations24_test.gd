extends SceneTree

func _init():
 for kind in ["IFV","TH"]:
  var b=load("res://battle.gd").new(false,0,true)
  var u=b.spawn(0,0,kind,0)
  u.p=Vector2(-160,26)
  var initial=u.p
  var riders=[]
  for i in 2:
   var v=b.spawn(0,0,"RIF",i)
   riders.append(v)
   v.p=u.p+Vector2(35,0)
   var start=v.p
   assert(b.Air.request_pickup(b,u,v).begins_with("Rendezvous"))
   for j in 400:
    b.clock+=.05
    b.think(u,.05)
    if v.has("aboard"):break
    b.think(v,.05)
   assert(v.p!=start and u.p!=initial and v.has("aboard"))
  assert(b.supply.passengers(u).size()==2)
  assert(b.Air.request_pickup(b,u,b.spawn(0,0,"ENG",1))=="Pickup unavailable")
  var target=Vector2(-61,26)
  b.Air.deliver(b,u,target)
  for j in 500:
   b.clock+=.05
   b.think(u,.05)
   if u.cargo==null:break
  assert(u.cargo==null and riders.all(func(v):return b.army.has(v) and v.p.distance_to(target)<9))
  print("PASS ",kind," paired rendezvous and destination unloading")
 var b=load("res://battle.gd").new(false,0,true)
 for s in 2:
  var heli=b.spawn(s,0,"TH",0)
  var squad=b.spawn(s,0,"RIF",0)
  squad.p=heli.p
  b.Air.raid(b,s)
  for i in 60:b.think(heli,.05)
  assert(heli.cargo==squad and heli.has("delivery"))
 print("PASS both teams dispatch infantry for uncontested resources")
 var u=b.spawn(0,1,"AT",0)
 var t=b.spawn(1,1,"HT",0)
 var w=b.walls[0]
 u.p=w.p-Vector2(4,0)
 t.p=w.p+Vector2(24,0)
 assert(b.blocked(u.p,t.p))
 b.fire(u,t)
 assert(b.rounds.is_empty())
 w.hp=0
 assert(not b.blocked(u.p,t.p))
 var sniper=b.spawn(0,0,"SNP",1)
 sniper.seen=true
 sniper.p=t.p+Vector2(0,20)
 b.think(sniper,.05)
 assert(sniper.task=="Disengage" and not sniper.retreat)
 sniper.hp=30
 b.think(sniper,.05)
 assert(sniper.retreat)
 print("PASS building occlusion and sniper retreat priorities")
 b.supply.stock[0]=Vector3.ONE*5000
 b.supply.hq_tier[0]=3
 var ops=b.strikes
 assert(ops.request(b,1,Vector2.ZERO,Vector2.RIGHT,false)=="")
 assert(is_equal_approx(ops.jet_position(ops.active,b.clock).x,-b.extent.x))
 ops.dispatch(b,Vector2.ZERO)
 var frame=ops.active.airframe
 for i in 9:
  var a=b.post_data(Vector2(i,0),1,10)
  a.progress=1
  b.posts.append(a)
 b.clock=ops.active.first
 for i in 420:
  b.clock+=.05
  ops.update(b)
  b.fixed_step(.05)
  b.resolve()
  if ops.active==null:break
 assert(frame.hp<=0 and ops.active==null)
 print("PASS edge ingress and concentrated SAM fire downing gunship")
 quit()
