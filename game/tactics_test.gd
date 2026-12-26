extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,0)
 var tank=b.spawn(1,1,"HT",0)
 var start=tank.p
 for i in 10:b.move(tank,start+Vector2(20,0),.05)
 assert(tank.p==start and abs(tank.dir.angle())>2.8)
 for i in 160:b.move(tank,start+Vector2(20,0),.05)
 assert(tank.p.x>start.x and tank.p.x<start.x+13)
 var rifle=b.spawn(0,1,"RIF",0)
 tank.p=rifle.p+Vector2(9,0)
 b.fire(rifle,tank)
 assert(tank.hp>99.9)
 var cannon=b.spawn(0,1,"HT",0)
 b.fire(cannon,tank)
 assert(tank.hp<66)
 b.launch(rifle,tank.p,"AT",47)
 b.clock+=10
 b.resolve()
 assert(tank.hp<26)
 print("PASS limited hull traverse, travel, small arms resistance, AP and rockets")
 # A rifle squad retreats from armour before damage. Use infantry that can stand and fight.
 rifle=b.spawn(0,1,"AT",0)
 tank.p=rifle.p+Vector2(9,0)
 b.ability(rifle,69,rifle.p)
 for i in 82:b.think(rifle,.05)
 assert(b.position_bonus(rifle)==1)
 b.fire(tank,rifle)
 var dug=100-rifle.hp
 assert(dug<15 and dug>13)
 b.order([rifle],b.walls[0].p)
 assert(b.position_bonus(rifle)==0)
 rifle.p=b.walls[0].p
 b.think(rifle,.05)
 assert(b.position_bonus(rifle)==2)
 tank.p=rifle.p+Vector2(9,0)
 var hp=rifle.hp
 b.fire(tank,rifle)
 assert(hp-rifle.hp<dug*.5)
 b.walls[0].hp=0
 assert(b.position_bonus(rifle)==0)
 print("PASS dig in, movement cancellation, stronger garrison and destruction")
 # Isolate the two targets from the previous engagement.
 b=load("res://battle.gd").new(false,0)
 tank=b.spawn(1,1,"HT",0)
 var squad=b.spawn(0,1,"AT",0)
 var foe=b.spawn(1,1,"RIF",0)
 foe.seen=true
 tank.seen=true
 tank.p=squad.p+Vector2(35,0)
 foe.p=squad.p+Vector2(6,0)
 squad.cd=0
 b.think(squad,.05)
 assert(foe.hp<100 and squad.mg>0 and squad.cd>0 and b.rounds.back().k=="AT")
 var mg=b.spawn(0,0,"MG",0)
 b.order([mg],mg.p)
 mg.hold=true
 for i in 46:b.think(mg,.05)
 assert(mg.deployed)
 start=mg.p
 b.order([mg],start+Vector2(10,0))
 b.think(mg,.05)
 assert(mg.pack>1 and not mg.deployed and mg.p==start)
 for i in 30:b.think(mg,.05)
 assert(mg.p.x>start.x and mg.pack==0)
 print("PASS independent SMGs and rockets, MG deployment and packing")
 var e=b.supply
 for i in 3:
  var old=Vector3.ONE*1000
  old[i]=0
  e.stock[0]=old
  assert(e.recruit(0,"RIF").contains("queued"))
  e.pay_training(0,e.assignments(0),1)
  assert(e.queues[0][0].stalled)
  e.cancel(0)
  assert(e.stock[0]==old and e.queues[0].is_empty())
 print("PASS stalled orders with each resource missing")
 quit()
