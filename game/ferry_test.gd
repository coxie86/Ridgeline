extends SceneTree

func _initialize():
 var b=load("res://battle.gd").new(true,0,false,false,false,true)
 var e=b.supply
 e.auto_research=[false,false]
 e.auto_build=[false,false]
 var squads=[[],[]]
 for s in 2:
  e.stock[s]=Vector3.ONE*4000
  var d=2*s-1
  for i in 3:
   var v=b.spawn(s,1,["RIF","AT","HT"][i],i)
   v.p=Vector2(670*d,20+i*5)
   squads[s].append(v)
  b.order(squads[s],Vector2(725*d,30))
  b.Navy.dispatch(b,s)
  assert(e.committed(s,"LST")==0)
  b.order(squads[s],Vector2(-725*d,90))
  b.Navy.dispatch(b,s)
  b.Navy.dispatch(b,s)
  assert(e.committed(s,"LST")==1)
 e.auto_train=[false,false]
 var loaded=[false,false]
 for j in 2700:
  b.step(.05)
  for ship in b.army:
   if ship.k!="LST":continue
   assert(b.Navy.used(ship)<=4)
   if ship.manifest.size()==3:
    loaded[ship.side]=true
    assert(e.committed(ship.side,"HT")==1)
  if j%500==0:print(j," ",b.army.filter(func(u):return u.k=="LST").map(func(u):return [u.task,u.p,u.waiting.size()]))
  if loaded==[true,true] and squads[0].all(func(v):return v.p.x>0) and squads[1].all(func(v):return v.p.x<0):break
 assert(loaded==[true,true])
 for s in 2:
  for v in squads[s]:
   assert(b.army.has(v) and v.p.x*(2*s-1)<0 and v.target!=null and abs(v.target.x)>710)
 print("PASS two-way automatic mixed landings and restored destinations")
 var f=load("res://battle.gd").new(true,0,false,false,false,true)
 var ship=f.spawn(0,1,"LST",0)
 var group=[]
 for i in 18:group.append(f.spawn(0,1,"RIF",0))
 f.order(group,Vector2(700,30))
 f.Navy.dispatch(f,0)
 assert(ship.waiting.size()==4)
 assert(f.supply.committed(0,"LST")==2)
 f.Navy.dispatch(f,0)
 assert(f.supply.committed(0,"LST")==2)
 f.order([ship],null)
 assert(group.all(func(v):return not v.has("ferry")))
 f.supply.auto_train=[false,false]
 f.supply.stock[0]=Vector3.ONE*2000
 f.supply.update(f,14)
 f.supply.auto_train[0]=true
 f.clock=20
 f.Navy.dispatch(f,0)
 assert(f.supply.committed(0,"LST")==2)
 f.clock=46
 f.Navy.dispatch(f,0)
 assert(f.supply.committed(0,"LST")==3)
 f.supply.auto_train[0]=false
 f.supply.update(f,14)
 f.supply.auto_train[0]=true
 f.clock=120
 f.Navy.dispatch(f,0)
 assert(f.supply.committed(0,"LST")==3)
 print("PASS four reservations, cancellation, cooldown and three-ship ceiling")
 quit()
