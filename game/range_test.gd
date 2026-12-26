extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,0)
 b.posts.clear()
 var target=b.spawn(1,1,"RIF",0)
 for k in ["RIF","ENG","HVI","MG","SNP","HT","LT","IFV"]:
  var u=b.spawn(0,1,k,0)
  u.p=Vector2(-100,0)
  var reach=u.stats.range
  var near=b.direct_accuracy(u,0,5)
  var mid=b.direct_accuracy(u,0,reach*.72)
  var far=b.direct_accuracy(u,0,reach)
  assert(near>mid and mid>far and far>0)
  assert(b.direct_accuracy(u,0,reach+.1)==0)
  assert(b.direct_accuracy(u,2,reach)<b.direct_accuracy(u,2,5))
  for distance in [5,reach,reach+1]:
   u.miss=0.0
   target.p=u.p+Vector2(distance,0)
   var hits=0
   for i in 100:
    target.hp=100
    b.fire(u,target)
    if target.hp<100:hits+=1
   assert(abs(hits-100*b.direct_accuracy(u,0,distance))<1.01)
   if distance==reach:print(k," at ",reach," m: ",hits," hits per 100 shots")
  if k=="MG":
   b.supply.equip(u,"minigun")
   assert(u.stats.range>reach and u.stats.range<b.REACH[1])
   assert(b.direct_accuracy(u,0,26,true)==0)
  if k=="HT":
   target.p=u.p+Vector2(60,0)
   var previous=u.miss
   b.fire(u,target,true)
   assert(u.miss==previous and u.secondary_miss>0)
 b.army.clear()
 b.construct(Vector2(-100,0),0,1)
 var post=b.posts.back()
 post.progress=1
 var foe=b.spawn(1,1,"RIF",0)
 foe.p=post.p+Vector2(b.REACH[1]-1,0)
 b.spot()
 assert(foe.seen)
 foe.p=post.p+Vector2(b.REACH[1]+1,0)
 b.fixed_step(.05)
 assert(foe.hp==100)
 foe.p=post.p+Vector2(b.REACH[1]-1,0)
 post.cd=0
 var scout=b.spawn(0,1,"RIF",0)
 scout.p=foe.p-Vector2(30,0)
 b.spot()
 b.fixed_step(.05)
 assert(foe.seen and foe.hp<100)
 for i in 20:
  b.clock+=.13
  var close=b.dispersion(Vector2.ZERO,Vector2(100,0),200,8)
  var edge=b.dispersion(Vector2.ZERO,Vector2(200,0),200,8)
  assert(edge.length()<=8.001 and edge.is_equal_approx(close*4))
 print("PASS distance curves, shot counts, secondary fire, observers and dispersion")
 quit()
