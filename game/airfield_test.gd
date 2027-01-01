extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 e.hq_tier[0]=2
 e.stock[0]=Vector3.ONE*5000
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 var eng=b.spawn(0,1,"ENG",3)
 g.selected=[eng]
 g.command(90)
 g.command(45)
 assert(g.placing==16 and g.action==90)
 var field=e.yards[0][5]
 assert(b.engineer_place(eng,field.p,16).begins_with("Placed"))
 assert(field.worker==eng.id)
 eng.p=field.p
 e.work(eng,11)
 assert(e.ready_site(0,5))
 assert(e.recruit(0,"AH",-1,false,3).contains("compatible"))
 for k in ["AH","TH"]:assert(e.recruit(0,k).contains("queued"))
 assert(e.assignments(0)==[5,-1])
 for i in 2:e.update(b,40)
 var gun=b.army[1]
 var lift=b.army[2]
 assert(gun.k=="AH" and lift.k=="TH")
 gun.p=Vector2(-90,0)
 var infantry=b.spawn(1,1,"RIF",0)
 var armour=b.spawn(1,1,"HT",4)
 infantry.p=gun.p+Vector2(7,3)
 armour.p=gun.p+Vector2(14,0)
 infantry.seen=true
 armour.seen=true
 g.sync()
 gun.cd=0
 gun.missiles=1
 b.think(gun,.05)
 assert(b.rounds.back().lock==armour and infantry.hp<100)
 assert(gun.retreat and gun.missiles==0 and g.motion.flashes.back().gun=="MG")
 print("PASS airfield production, independent weapons and empty missile return")
 armour.seen=false
 infantry.seen=false
 lift.p=field.p
 lift.hp=30
 lift.flares=0
 var passenger=b.spawn(0,1,"RIF",0)
 passenger.p=lift.p
 lift.altitude=b.Air.LANDED
 assert(b.Air.cargo_action(b,lift).begins_with("Boarded"))
 lift.altitude=b.Air.HEIGHT
 var carried=lift.cargo
 gun.p=field.p+Vector2(10,0)
 b.think(lift,.05)
 b.clock+=.05
 b.think(gun,.05)
 assert(lift.hp==30 and lift.altitude>2 and gun.task=="Await pad")
 var landed=false
 for i in 550:
  b.clock+=.05
  for u in [lift,gun]:b.think(u,.05)
  if lift.altitude==b.Air.LANDED:
   landed=true
   assert(gun.altitude==b.Air.HEIGHT)
 assert(landed and lift.cargo==carried and lift.flares==2 and lift.hp==100)
 assert(not gun.retreat and gun.missiles==6 and gun.altitude==b.Air.HEIGHT)
 print("PASS concurrent returns, touchdown, cargo, repair, rearm and takeoff")
 quit()
