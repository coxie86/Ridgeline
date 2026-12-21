extends SceneTree
func _init():
 var b=load("res://battle.gd").new(true,0)
 var h=b.bases[0].p
 for k in ["HT","LT","RIF"]:
  for end in [Vector2(-88,0),Vector2(-88,51)]:
   var u=b.spawn(0,1,k,0)
   u.p=h
   u.target=end
   var t=0
   var distance=0.0
   while t<2400 and u.p.distance_to(end)>1:
    var before=u.p
    b.move(u,end,.05)
    distance+=before.distance_to(u.p)
    t+=1
   assert(u.p.distance_to(end)<=1 and t*.05<65 and distance<135)
   print(k," ",end," seconds ",t*.05," travelled ",distance," left ",u.p.distance_to(end))
 for k in ["HT","RIF"]:
  var u=b.spawn(0,1,k,0)
  var rock=b.ash.rocks[0]
  u.p=rock-Vector2(8,0)
  u.target=rock+Vector2(8,0)
  for i in 600:
   b.clock+=.05
   b.move(u,u.target,.05)
   assert(b.passable(u.p,u.tank))
   if u.p.distance_to(u.target)<1:break
  print(k," rock distance left ",u.p.distance_to(u.target))
  assert(u.p.distance_to(u.target)<1)
 b.army.clear()
 b.supply.auto_train=[false,false]
 b.supply.auto_build=[false,false]
 for i in 36:
  var u=b.spawn(0,1,["HT","LT","RIF","RIF","MG","RIF"][i%6],0)
  u.p=b.exit_position(u,h+Vector2(6,0))
  u.target=h+Vector2(78,(i%9-4)*5)
 for i in 600:
  b.step(.05)
  if i%200==199:print(i," near ",b.army.filter(func(u):return u.p.distance_to(h)<25).size())
 assert(b.army.size()==36 and b.army.all(func(u):return u.p.distance_to(h)>=25))
 print("PASS direct movement, rock detour and mixed HQ departure")
 quit()
