extends SceneTree
func _init():
 for side in 2:
  var b=load("res://battle.gd").new(false,0)
  b.supply.yards[side][5].progress=1
  var j=b.spawn(side,1,"JET",0)
  j.p=Vector2(0,120)
  var landed=false
  var recalled=false
  for i in 4000:
   var p=j.p
   b.clock+=.05
   b.think(j,.05)
   var travel=j.p-p
   if travel.length()>.001:
    var nose=b.Air.frame(j).x
    assert(Vector2(nose.x,nose.z).normalized().dot(travel.normalized())>.999)
   if j.low_fuel and j.service_at<0:
    assert(j.retreat and travel.length()<=.05*j.stats.speed*.701)
    recalled=true
   if j.task=="Repair and reload":landed=true
   if landed and not j.retreat:break
  assert(recalled and landed and j.fuel==j.capacity and not j.low_fuel and j.altitude==52)
 print("PASS both sides fuel, speed, heading, landing, refuel and relaunch")
 var b=load("res://battle.gd").new(false,0)
 var tank=b.spawn(1,1,"HT",0)
 var gunship=b.spawn(1,1,"AH",0)
 for k in ["RIF","MG","HVI","ENG","AT","MTR"]:
  var u=b.spawn(0,1,k,0)
  u.p=tank.p+Vector2(20,0)
  b.fire(tank,u,true)
  assert(u.forced_return==(k not in ["AT","MTR"]))
 var gauss=b.spawn(0,1,"HVI",0)
 b.supply.equip(gauss,"gauss")
 gauss.p=tank.p+Vector2(10,0)
 b.fire(tank,gauss,true)
 assert(not gauss.retreat)
 b.fire(gunship,gauss,true)
 assert(gauss.forced_return)
 var rifle=b.spawn(0,1,"RIF",1)
 b.launch(gunship,rifle.p,"AT",5)
 b.clock+=20
 b.resolve()
 assert(rifle.forced_return)
 print("PASS direct and projectile threat responses and counter exceptions")
 quit()
