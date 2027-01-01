extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,2,true)
 var e=b.supply
 e.hq_tier=[3,3]
 e.auto_build=[false,false]
 e.auto_train=[false,false]
 e.auto_research=[false,false]
 for s in 2:
  e.stock[s]=Vector3.ONE*50000
  for site in e.yards[s]:
   site.paid=true
   site.progress=1
 b.spawn(0,1,"MTR",2)
 assert(e.committed(0,"MTR")==1 and e.unit_limit("MTR")==3)
 var mortar=b.army.filter(func(u):return u.side==0 and u.k=="MTR")[0]
 var lift=b.spawn(0,1,"TH",4)
 lift.p=Vector2(-80,0)
 mortar.p=lift.p
 lift.altitude=b.Air.LANDED
 assert(b.Air.cargo_action(b,lift).begins_with("Boarded"))
 assert(e.committed(0,"MTR")==1)
 for k in ["MTR","ART","RKT"]:
  var limit=e.unit_limit(k)
  for j in limit-e.committed(0,k):
   assert(e.recruit(0,k,-1,false,1+j if k=="MTR" else 3).contains("queued"))
  var balance=e.stock[0]
  assert(e.recruit(0,k).contains("limit") and e.stock[0]==balance)
  assert(not e.at_limit(1,k))
  assert(e.cancel(0).contains("refunded") and not e.at_limit(0,k))
  assert(e.recruit(0,k).contains("queued"))
 print("PASS side limits, queued orders, refunds, starting troops and embarked mortars")
 for i in 4:e.update(b,60)
 for k in ["MTR","ART","RKT"]:assert(e.at_limit(0,k))
 var truck=b.army.filter(func(u):return u.side==0 and u.k=="RKT")[0]
 truck.hp=0
 assert(e.recruit(0,"RKT").contains("queued"))
 e.update(b,60)
 for kind in ["RIF","MED","MED"]:b.spawn(0,1,kind,0)
 e.auto_train[0]=true
 e.vehicle_turn[0]=3
 e.turn[0]=3
 e.plan(0)
 assert(e.queues[0].any(func(q):return q.k=="HT"))
 assert(e.queues[0].any(func(q):return not e.vehicle(q.k) and q.k!="RIF"))
 assert(not e.queues[0].any(func(q):return q.k in ["MTR","ART","RKT"]))
 print("PASS losses release slots and automation skips full types")
 b.cfg.population=2000
 assert(e.unit_limit("MTR")==6 and e.unit_limit("ART")==4 and e.unit_limit("RKT")==2)
 assert(e.recruit(0,"RKT").contains("queued"))
 assert(e.unit_limit("RIF")==0)
 print("PASS 2000 population scaling")
 # Run both automated economies without attrition across two army sizes.
 for size in [1000,2000]:
  var sim=load("res://battle.gd").new(false,0,true)
  sim.cfg.population=size
  var econ=sim.supply
  for s in 2:
   econ.stock[s]=Vector3.ONE*100000
   for yard in econ.yards[s]:
    yard.paid=true
    yard.progress=1
  for i in 120:
   econ.update(sim,65)
   for s in 2:
    for k in econ.TYPES:
     if k=="RIF":continue
     assert(econ.committed(s,k)<=econ.unit_limit(k))
  for s in 2:
   print("Population ",econ.pop(s),"/",size," side ",s," MTR ",econ.committed(s,"MTR")," ART ",econ.committed(s,"ART")," RKT ",econ.committed(s,"RKT"))
   assert(econ.pop(s)>size*.95 and econ.pop(s)<=size)
 quit()
