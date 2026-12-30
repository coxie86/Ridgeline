extends SceneTree

const Battle=preload("res://battle.gd")
func _init():
 var b=Battle.new(true,0)
 for k in ["TH","AH","JET"]:
  var u=b.spawn(0,1,k,4)
  u.p=Vector2(-176,0)
  u.target=Vector2(180,0)
  var low=INF
  var high=-INF
  var ground=0.0
  for j in 360:
   var y=b.surface(u.p)+u.altitude
   b.think(u,.05)
   var next=b.surface(u.p)+u.altitude
   assert(absf(next-y)<.61 and u.altitude>=4)
   if absf(u.p.x)<70:
    low=minf(low,next)
    high=maxf(high,next)
    ground=minf(ground,b.surface(u.p))
   if u.p.x>=150:break
  assert(u.p.x>=150 and ground< -20 and high-low<2)
  print("PASS ",k," crater crossing, terrain low ",ground,", aircraft elevation ",low," to ",high)
 b=Battle.new(false,0)
 var e=b.supply
 e.stock[0]=Vector3.ONE*5000
 e.stock[1]=Vector3.ONE*5000
 var scout=b.spawn(1,1,"SNP",0)
 scout.p=Vector2(60,0)
 var targets=[]
 for j in 3:
  var u=b.spawn(0,1,"HT",4)
  u.p=Vector2(j*2,0)
  targets.append(u)
 b.clock=400
 e.hq_tier=[3,3]
 b.response.support(b)
 assert(b.cpu_strikes.active==null)
 b.spot()
 b.clock+=6
 assert(b.strikes.request(b,1,Vector2.ZERO)=="")
 var before=e.stock[0]
 var cpu=e.stock[1]
 b.response.support(b)
 var ops=b.cpu_strikes
 assert(ops.active.kind==ops.LASER and ops.active.hits[0].side==1)
 assert(e.stock[1]==cpu-ops.SPECS[0].cost and e.stock[0]==before)
 assert(b.strikes.active.kind==1 and b.strikes.ready[0]==0)
 b.clock+=4
 ops.update(b)
 assert(targets[0].hp==0 and scout.hp==100)
 print("PASS independent strikes, sight, targeting, cooldowns, payment and damage")
 for stage in [100,240]:
  b=Battle.new(false,0)
  b.clock=stage
  b.supply.hq_tier=[2,2] if stage==100 else [3,3]
  b.supply.stock[1]=Vector3.ONE*4000
  var spotter=b.spawn(1,1,"SNP",0)
  spotter.p=Vector2(60,0)
  for i in 3:b.spawn(0,1,"RIF",0).p=Vector2(i*3,0)
  b.spot()
  b.response.support(b)
  assert(b.cpu_strikes.active.kind==(2 if stage==100 else 1))
 print("PASS tier-aware artillery and bombing choices")
 b=Battle.new(false,0)
 e=b.supply
 var base=b.bases[1].p
 var tank=b.spawn(0,1,"HT",4)
 tank.p=base+Vector2(-5,0)
 b.clock=100
 e.hq_tier=[2,2]
 b.spot()
 b.intel.observe(b)
 b.response.review(b,1)
 e.stock[1]=Vector3.ZERO
 b.response.support(b)
 assert(b.army.size()==1)
 e.stock[1]=Vector3.ONE*2000
 before=e.stock[0]
 b.clock+=6
 b.response.support(b)
 assert(b.army.size()==4 and e.committed(1,"AT")==2 and e.stock[0]==before)
 assert(e.stock[1]==Vector3.ONE*2000-b.reserve_price(2,1).cost)
 assert(b.reserves_ready==0 and b.cpu_reserves_ready==b.clock+b.CALL_DELAY)
 assert(b.army.back().side==1 and b.army.back().p.distance_to(base)<25 and b.army.back().has("relief"))
 print("PASS CPU buys appropriate HQ reinforcements only when affordable")
 quit()
