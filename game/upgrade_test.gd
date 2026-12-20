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
 g.fog=false
 g.explore=false
 g.paused=false
 var b=g.sim
 g.audio.silent=true
 var tank=b.spawn(0,1,"HT",0)
 var other=b.spawn(0,1,"HT",1)
 var foe=b.spawn(1,1,"HT",0)
 var point=b.points[1]
 tank.p=point.p+Vector2(-14,0)
 foe.p=tank.p+Vector2(12,0)
 var start=tank.p
 g.selected=[tank]
 g.focus=g.world(start)
 g.cam.size=16
 g.aim()
 g.sync()
 b.supply.stock[0]=Vector3(0,500,500)
 g.command(93)
 assert(tank.module=="" and b.supply.stock[0].y==500)
 point.owner=0
 g.command(93)
 g.command(94)
 assert(tank.module=="shield" and b.supply.stock[0]==Vector3(0,360,340))
 b.order([tank],foe.p)
 b.fire(tank,foe)
 b.fire(tank,foe,true)
 b.think(tank,8)
 assert(tank.p==start and tank.elapsed==8 and foe.hp==100 and not b.visible_at(start))
 point.busy=true
 b.think(tank,10)
 assert(tank.elapsed==8)
 point.busy=false
 b.think(tank,8)
 assert(tank.shield and tank.charge==60 and not other.shield)
 print("PASS territory, payment, lockout and resumption")
 b.launch(foe,start,"AT",40)
 b.clock=2
 b.resolve()
 assert(tank.hp==100 and tank.charge<60)
 b.fire(foe,tank)
 assert(tank.charge==0 and tank.hp<100)
 b.clock+=5
 b.service(tank,.05)
 assert(tank.charge==0)
 for i in 240:
  b.clock+=.05
  b.service(tank,.05)
 assert(tank.charge==60)
 print("PASS projectile interception, overflow, delayed recharge")
 g.command(94)
 assert(tank.module=="rail")
 b.think(tank,24)
 assert(tank.rail and tank.shield and tank.stats.damage==68 and other.stats.damage==39)
 assert(b.cfg.units.HT.range==21 and tank.stats.range==30)
 g.sync()
 assert(g.actors[tank.id].has_meta("rail"))
 b.fire(tank,foe)
 assert(foe.hp==32)
 b.fire(tank,foe,true)
 assert(foe.hp<32)
 print("PASS isolated turret replacement, rail damage and independent MG")
 other.p=b.bases[0].p
 b.supply.stock[0]=Vector3(0,140,160)
 b.install(other,"shield")
 b.think(other,8)
 b.cancel_install(other)
 assert(other.module=="" and not other.shield and b.supply.stock[0]==Vector3(0,70,80))
 print("PASS HQ installation and proportional refund")
 quit()
