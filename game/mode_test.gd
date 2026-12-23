extends SceneTree
func _init():
 for crater in [true,false]:
  for mode in [true,false]:
   var b=load("res://battle.gd").new(crater,2,false,mode)
   var site=b.points[1]
   assert(b.bases[0].p.distance_to(b.bases[1].p)==420)
   var unit=b.army[0]
   b.order([unit],Vector2(300,300))
   assert(unit.target==(Vector2(250,250) if crater else Vector2(228,256)))
   unit.p=site.p
   unit.target=site.p
   b.cfg.victory_points=1
   for i in 165:b.step(.05)
   assert(site.owner==0)
   if mode:
    assert(b.scores[0]==0 and b.victor==-1)
    assert(b.supply.income(0)==Vector3(3,1,1))
    site.busy=true
    assert(b.supply.income(0)==Vector3.ONE)
    b.army.clear()
    b.step(.05)
    assert(b.victor==-1)
    b.bases[1].hp=1
    unit.p=b.bases[1].p-Vector2(6,0)
    b.fire(unit,b.bases[1])
    assert(b.victor==0)
   else:assert(b.victor==0 and b.scores[0]>=1)
 # A breakthrough must result in HQ fire, even with no opposing units left.
 var siege=load("res://battle.gd").new(false,2,false,true)
 siege.army.clear()
 siege.teams.clear()
 siege.supply.auto_build=[false,false]
 siege.supply.auto_train=[false,false]
 var tank=siege.spawn(0,1,"HT",4)
 tank.p=Vector2(78,0)
 for i in 3300:
  siege.step(.05)
  if siege.victor>=0:break
 assert(siege.victor==0 and siege.bases[1].hp==0 and siege.scores==[0.0,0.0])
 print("PASS autonomous HQ assault")
 print("PASS control scoring, sector economy, empty armies, HQ victory and map bounds")
 quit()
