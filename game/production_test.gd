extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,2,true)
 var e=b.supply
 e.auto_research=[false,false]
 e.hq_tier=[3,3]
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 var engineer=b.army[3]
 var rifle=b.army[0]
 var enemy=b.army.filter(func(u):return u.side==1)[0]
 for k in e.TYPES:
  if e.vehicle(k):assert(e.recruit(0,k).contains("airfield" if k in ["AH","TH","JET"] else "depot"))
 assert(e.research(0,0).contains("armory"))
 assert(e.stock[0].dot(Vector3.ONE)==2500 and e.queues[0].is_empty())
 for i in [0,1,3,4]:
  assert(e.build(0,i).ends_with("ordered"))
  var site=e.yards[0][i]
  engineer.p=site.p
  e.assign(0)
  assert(e.work(engineer,11)==site and site.progress==1)
 assert(e.stock[0].dot(Vector3.ONE)==1470)
 print("PASS depot and armory construction, prerequisites and prices")
 e.recruit(0,"RIF")
 e.recruit(0,"RIF")
 e.recruit(0,"LT")
 assert(e.assignments(0)==[1,-1,3])
 e.update(b,10)
 assert(e.queues[0][0].left==10 and e.queues[0][1].left==28)
 e.update(b,28)
 var tank=b.army.filter(func(u):return u.tank)[0]
 assert(tank.p==e.yards[0][3].p+Vector2(11,0))
 print("PASS parallel training and vehicle depot deployment")
 e.stock[0]=Vector3.ZERO
 assert(e.research(0,0)=="Insufficient manpower")
 e.stock[0]=Vector3.ONE*15000
 for i in e.tech_count():
  if i==e.NAVAL_RAIL:continue
  var before=e.stock[0]
  assert(e.research(0,i).ends_with("queued"))
  e.advance_research(0,e.TECH_SECONDS[i])
  assert(e.research(0,i)=="Already equipped")
  assert(e.stock[0]==before-e.split(e.PRICE[i],"tech"))
 var new_rifle=b.spawn(0,1,"RIF",0)
 assert(rifle.sight==79 and new_rifle.sight==79 and enemy.sight==75)
 assert(e.damage_scale(tank)==.85 and e.damage_scale(rifle)==.85 and e.damage_scale(enemy)==1)
 enemy.p=tank.p+Vector2(9,0)
 b.fire(tank,enemy)
 assert(is_equal_approx(tank.cd,tank.stats.reload*.85))
 assert(e.unlocked[1].is_empty())
 print("PASS team upgrades, existing units, reinforcements and duplicate purchases")
 var ai=load("res://battle.gd").new(false,2,true)
 ai.supply.hq_tier=[2,2]
 for s in 2:
  for j in [0,1,3,4]:
   ai.supply.yards[s][j].paid=true
   ai.supply.yards[s][j].progress=1
  ai.supply.stock[s]=Vector3.ONE*5000
 for i in 130:ai.supply.update(ai,1.0)
 assert(ai.supply.vehicle_turn.min()>0 and not ai.supply.unlocked[1].is_empty() and not ai.supply.unlocked[0].is_empty())
 print("PASS automatic depot training and both teams researching")
 quit()
