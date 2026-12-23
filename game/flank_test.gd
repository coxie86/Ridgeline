extends SceneTree
func _init():
 for crater in [false,true]:
  var b=load("res://battle.gd").new(crater,2)
  assert(b.facilities.size()==4)
  var raiders=[]
  for u in b.army:
   if u.k=="RIF":
    b.think(u,.05)
    if u.task=="Flank raid":raiders.append(u)
  assert(raiders.size()==4)
  for u in b.army:
   # Isolate the flank mission from casualties on the central front.
   if not raiders.has(u):
    u.stats=u.stats.duplicate()
    u.stats.speed=0
    u.silent=true # Stationary snipers can now cover the far approach.
  b.supply.auto_train=[false,false]
  b.supply.auto_build=[false,false]
  for i in 1800:
   b.step(.05)

   if b.facilities.all(func(a):return a.owner>=0):break
  print("Flanks ",crater," ",b.clock," ",b.facilities.map(func(a):return a.owner))
  assert(b.facilities.all(func(a):return a.owner>=0))
  for s in 2:assert(b.supply.income(s)==Vector3(1,6,10))
  for s in 2:
   var guard=b.spawn(s,0,"RIF",0)
   guard.p=b.facilities[0].p
   b.order([guard],guard.p)
  b.step(.05)
  assert(b.facilities[0].busy and b.supply.income(0)==Vector3(1,1,8))
  assert(b.scores==[0.0,0.0])
  print("PASS autonomous raids, income, contested suspension, no victory points")
 quit()
