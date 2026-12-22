extends SceneTree
func _initialize():
 for i in 3:
  var b=load("res://battle.gd").new(i==1,0,true,false,i==2)
  b.supply.auto_train=[false,false]
  b.supply.auto_build=[false,false]
  for site in b.supply.depots:
   var width=int(site.half_width)
   for x in range(-width,width+1):
    for z in range(-width,width+1):
     var p=site.p+Vector2(x,z)
     if b.city:assert(not b.ash.roads.has(b.ash.cell(p)))
     elif b.ash:assert(not b.ash.roads.has(p))
     else:assert(abs(p.y-b.crossing(p.y))>2.5 and abs(abs(p.x)-180)>2)
     if x*x+z*z<=18:assert(b.passable(p))
   var u=b.spawn(0,1,"RIF",0)
   u.p=site.p
   u.hold=true
   u.target=u.p
   for j in 125:b.step(.05)
   assert(site.owner==0 and b.supply.asset(site).length()>0)
   b.army.erase(u)
  print("PASS off-road compounds and capture on map ",i)
 quit()
