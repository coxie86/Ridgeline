extends SceneTree

func _init():
 var battle=load("res://battle.gd")
 for m in 4:
  var b=battle.new(m==1,0,false,false,m==2,m==3)
  var net=b.lines
  for side in 2:
   for site in b.points+b.supply.depots:site.owner=side
   net.refresh(b)
   for i in net.sites.size()-2:
    assert(net.levels[side][i]==0)
    assert(net.levels[1-side][i]>0)
   if b.ocean:
    b.points[1].busy=true
    net.refresh(b)
    assert(net.levels[side][2 if side==0 else 0]>0)
    b.points[1].busy=false
  print("PASS both sides can connect all relays on map ",m)
 var b=battle.new(false,0)
 var net=b.lines
 var rifle=b.spawn(0,1,"RIF",0)
 rifle.p=b.points[1].p
 var tank=b.spawn(1,1,"LT",0)
 tank.p=rifle.p
 var heli=b.spawn(0,1,"AH",0)
 heli.p=rifle.p
 b.points[1].owner=0
 net.refresh(b)
 assert(rifle.supply_level==2 and tank.supply_level==2)
 assert(net.recovery(heli)==1)
 var north=b.supply.depots[0]
 var south=b.supply.depots[1]
 north.owner=0
 net.refresh(b)
 assert(rifle.supply_level==0 and tank.supply_level==2)
 north.busy=true
 net.refresh(b)
 assert(rifle.supply_level==2)
 south.owner=0
 net.refresh(b)
 assert(rifle.supply_level==0)
 south.owner=1
 net.refresh(b)
 assert(rifle.supply_level==2)
 north.busy=false
 net.refresh(b)
 assert(rifle.supply_level==0)
 print("PASS capture, contest, alternate route, loss and reconnection")
 b.army.erase(tank)
 b.army.erase(heli)
 for level in 4:
  rifle.supply_level=level
  rifle.sup=20
  rifle.morale=60
  rifle.cd=5
  rifle.incoming=0
  b.think_unit(rifle,.1)
  var scale=1.0-.02*level
  assert(is_equal_approx(rifle.sup,20-.9*scale))
  assert(is_equal_approx(rifle.morale,60+.3*scale))
  assert(is_equal_approx(rifle.cd,5-.1*(1-rifle.sup*.005)))
 print("PASS capped recovery modifiers without a direct reload penalty")
 quit()
