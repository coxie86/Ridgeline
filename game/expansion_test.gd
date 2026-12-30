extends SceneTree
func _init():
 var b=load("res://battle.gd").new(false,0,true)
 var eng=b.spawn(0,1,"ENG",3)
 var heavy=b.spawn(0,1,"HVI",0)
 var truck=b.spawn(0,1,"RKT",2)
 var p=Vector2(-62,20)
 for i in [7,8,9]:
  eng.p=p+Vector2((i-7)*10,0)
  assert(b.place(eng.p,i).begins_with("Queued"))
  assert(b.work_post(eng,6.1))
 heavy.p=p
 b.order([heavy],p)
 b.think(heavy,.05)
 assert(b.entrenched(heavy))
 assert(b.protection(p,heavy)<.3)
 print("PASS trench construction and occupation")
 eng.p=Vector2(-110,10)
 assert(b.visible_at(p+Vector2(150,0)))
 b.posts[1].hp=0
 assert(not b.visible_at(p+Vector2(150,0)))
 print("PASS sensor spotting and destruction")
 truck.p=p-Vector2(22,0)
 truck.still=4
 truck.cd=0
 b.ability(truck,63,p)
 b.think(truck,.05)
 assert(b.rounds.size()==4 and b.rounds.back().time>.6)
 b.fixed_step(.05)
 assert(b.rounds.size()==4)
 b.posts[2].side=1
 b.posts[2].p=p
 b.clock=b.rounds[0].flight*.75
 b.fixed_step(.05)
 b.fixed_step(.05)
 assert(b.rounds.size()==3 and b.posts[2].cd>3)
 print("PASS ground salvo, friendly rockets ignored and interception cooldown")
 b.supply.yards[0][3].progress=1
 assert(b.supply.recruit(0,"RKT").contains("limit"))
 truck.hp=0
 b.supply.hq_tier=[3,3]
 for side in 2:
  for code in ["HVI","RKT"]:
   b.supply.yards[side][3].progress=1
   b.supply.recruit(side,code)
   assert(b.supply.queues[side].back().k==code)
 print("PASS both production queues")
 quit()
