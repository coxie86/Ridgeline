extends SceneTree
func _init():
 for ash in [false,true]:
  var b=load("res://battle.gd").new(ash,0)
  b.supply.auto_train=[false,false]
  b.supply.auto_build=[false,false]
  var h=b.bases[0].p
  for i in 18:
   var u=b.spawn(0,1,"RIF",0)
   u.p=h+Vector2(13+3*(i%3),3*(floor(i/3.0)-2.5))
   u.retreat=true
   u.hp=65
   u.target=h+Vector2(48,0)
  for i in 900:
   b.step(.05)
   for u in b.army:
    if u.task=="Refit" and not u.retreat:assert(u.hp==b.aid_limit(u))
  assert(b.army.size()==18 and b.army.all(func(u):return not u.retreat and u.hp>65 and u.p.distance_to(h)>20))
  print(ash," stuck ",b.army.filter(func(u):return u.retreat).size()," near ",b.army.filter(func(u):return u.p.distance_to(h)<20).size())
 quit()
