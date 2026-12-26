extends SceneTree

const Battle=preload("res://battle.gd")
const DT=.05

func _init():
 var b=Battle.new(false,0,false,false,false,true)
 var stats=b.cfg.units
 var speeds={}
 for kind in stats:
  var u=b.spawn(0,1,kind,0)
  var start=Vector2(-1500,500) if not u.air and not u.has("naval") else Vector2(-300,500)
  u.p=start
  u.dir=Vector2.RIGHT
  var dest=start+Vector2(580,0)
  u.target=dest
  var elapsed=0.0
  var peak=0.0
  while u.p.x-start.x<500 and elapsed<220:
   var prev=u.p
   if u.has("naval"):b.Navy.sail(u,DT)
   elif u.k=="JET":b.Air.fly_jet(b,u,DT)
   elif u.air:b.Air.travel(b,u,dest,DT)
   else:b.move(u,dest,DT)
   elapsed+=DT
   peak=maxf(peak,u.p.distance_to(prev)/DT)
  print("%s  %.1f m/s  500 m in %.2f s"%[kind,peak,elapsed])
  assert(absf(peak-u.stats.speed)<.005 and elapsed<220)
  speeds[kind]=elapsed
  if kind in ["AH","TH"]:
   for i in 250:b.Air.travel(b,u,dest,DT)
   assert(u.p==dest and not u.moving)
  b.army.erase(u)
 for order in [["JET","AH","TH","GUN","DDG","CRS","LST","IFV","LT","RKT","ART","HT","MED","SNP","RIF","ENG","AT","MG","HVI","MTR"],["RIF","DRN","MG"]]:
  for j in range(1,order.size()):assert(speeds[order[j-1]]<speeds[order[j]])
 var valley=Battle.new(false,0)
 for k in ["RIF","HT","IFV"]:
  var u=valley.spawn(0,1,k,0)
  for y in [0,40]:
   u.p=Vector2(-150,y)
   u.pace=0
   var dest=u.p+Vector2(140,0)
   for j in 160:valley.move(u,dest,DT)
   var prev=u.p
   valley.move(u,dest,DT)
   assert(absf(u.p.distance_to(prev)/DT-u.stats.speed*(1.14 if y==0 else 1.0))<.005)
 print("PASS roster travel order, long-range hover and road bonus")
 quit()
