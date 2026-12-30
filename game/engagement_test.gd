extends SceneTree
const Battle=preload("res://battle.gd")

func tick(b,u):
 b.clock+=.05
 b.think(u,.05)

func _init():
 for code in ["LT","HT","RAIL","IFV","UGV","FLK","AH","HKD","TH"]:
  var b=Battle.new(false,0,true)
  var k="HT" if code=="RAIL" else code
  var u=b.spawn(0,1,k,4)
  if code=="RAIL":b.supply.equip(u,"rail")
  if k=="TH":u.cargo=b.spawn(0,1,"RIF",0)
  var reach=float(u.stats.range)
  if k in ["LT","HT","AH","TH"]:reach=b.secondary_range(u)
  var foe=b.spawn(1,1,"AH" if k=="FLK" else "RIF",0)
  u.p=Vector2(-180,0)
  foe.p=u.p+Vector2(reach*.99,0)
  foe.seen=true
  if k in ["HT","LT"]:foe.p.x+=35
  if k in ["TH","HKD"] or code=="RAIL":assert(b.focus_fire([u],foe).ok)
  u.cd=100
  var fired=false
  for j in 400:
   foe.hp=100
   tick(b,u)
   if u.mg>0:fired=true
  var gap=u.p.distance_to(foe.p)
  assert(absf(gap-reach*.80)<.4,code+" margin "+str(gap))
  if k in ["LT","HT","AH"]:assert(fired)
  var settled=u.p
  for j in 80:
   foe.p.x=settled.x+reach*(.87+.04*sin(j*.31))
   foe.hp=100
   tick(b,u)
   assert(u.p.distance_to(settled)<.05,code+" oscillated")
  foe.p.x=settled.x+reach*.95
  for j in 30:
   foe.hp=100
   foe.p.x+=.05
   tick(b,u)
  assert(u.p.x>settled.x+.5,code+" did not follow")
  print("PASS ",code," settled at ",snappedf(gap,.1)," m and resumed tracking")
 var b=Battle.new(false,0,true)
 var tank=b.spawn(0,1,"HT",4)
 var enemy=b.spawn(1,1,"LT",4)
 tank.p=Vector2(-180,0)
 enemy.p=Vector2(-20,0)
 enemy.seen=true
 tank.cd=100
 for j in 270:tick(b,tank)
 assert(absf(tank.p.distance_to(enemy.p)-132)<.3)
 tank.hold=true
 tank.target=tank.p
 enemy.p=Vector2(-10,0)
 for j in 80:tick(b,tank)
 assert(tank.p==tank.target)
 print("PASS main cannon spacing and hold")
 quit()
