extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var unit=b.spawn(0,1,"RIF",0)
 var medic=b.spawn(0,1,"MED",3)
 var backup=b.spawn(0,1,"MED",3)
 unit.p=Vector2(-82,0)
 unit.hp=100-200.0/9
 medic.p=unit.p
 b.medical_step(.05)
 var w=b.wounded[0]
 g.selected=[unit]
 assert(g.hud.casualty_label(w)=="")
 g.selected.append(medic)
 assert(g.hud.casualty_label(w).ends_with("s"))
 for i in 62:
  b.think(medic,.05)
  b.medical_step(.05)
 assert(w.stable and w.helper==medic.id and is_equal_approx(unit.hp,100-200.0/9))
 g.sync()
 assert(g.damage.patients[w.body].get_node("Dressing").visible)
 medic.hp=0
 b.medical_step(.05)
 assert(w.helper==0 and w.stable)
 backup.p=w.p
 b.medic(backup,.05)
 assert(w.helper==backup.id and w.care>0)
 var guard=b.spawn(0,1,"RIF",0)
 var house=b.walls.filter(func(a):return a.side==-1)[0]
 house.p=Vector2(-70,0)
 guard.wall=b.walls.find(house)
 guard.p=house.p
 guard.hp=96
 b.update_positions(1)
 assert(guard.hp>96)
 b.hospitals.append({"side":0,"p":Vector2(-88,0)})
 var start=backup.p
 var mp=b.supply.stock[0].x
 for i in 31:
  if not b.wounded.has(w):break
  b.think(backup,.05)
  b.medical_step(.05)
 assert(backup.p==start and is_equal_approx(unit.hp,100-200.0/9) and not b.wounded.has(w) and b.supply.stock[0].x==mp+b.RECOVERY_MP)
 print("PASS medic timer, interrupted treatment, clinic speed and garrison healing")
 for kind in [5]:
  var origin=Vector2(-50,kind*6)
  b.supply.stock[0]=Vector3.ONE*3000
  var engineer=b.spawn(0,1,"ENG",0)
  engineer.p=origin
  assert(b.construct(origin,0,kind).begins_with("Queued"))
  b.work_post(engineer,7)
  var post=b.posts.back()
  var defense=b.walls[post.wall_index]
  var blue=b.spawn(0,1,"RIF",0)
  var red=b.spawn(1,1,"HVI",0)
  blue.p=origin
  red.p=origin+Vector2(.15,0)
  for u in [blue,red]:
   b.order([u],origin)
   b.think(u,.05)
   u.cd=0
  b.update_positions(.05)
  assert(defense.contested)
  for u in [blue,red]:b.think(u,.05)
  assert(blue.hp<100 and red.hp<100)
  blue.retreat=true
  b.update_positions(.05)
  assert(post.side==1 and defense.side==1 and not defense.contested)
 print("PASS contested bunkers and transfer after retreat")
 for k in ["LT","HT"]:
  var battle=load("res://battle.gd").new(false,0)
  var tank=battle.spawn(0,1,k,0)
  var armor=battle.spawn(1,1,"HT",0)
  var rifle=battle.spawn(1,1,"RIF",0)
  armor.p=tank.p+Vector2(15,0)
  rifle.p=tank.p+Vector2(0,6)
  battle.spot()
  tank.cd=0
  for i in 14:battle.think(tank,.05)
  assert(armor.hp<100 and rifle.hp<100 and tank.cd>0 and tank.mg>0)
  assert(abs(angle_difference(tank.bearing,tank.mg_angle))>1)
 print("PASS independent tank gun and MG aiming and fire")
 g.queue_free()
 await process_frame
 quit()
