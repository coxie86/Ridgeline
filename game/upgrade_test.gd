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
 var e=b.supply
 e.hq_tier=[3,3]
 e.stock[0]=Vector3.ONE*4000
 var initial=e.stock[0]
 var full_price=b.reserve_price(0).cost
 g.command(83)
 g.command(93)
 assert(not tank.shield and e.stock[0]==initial)
 for i in [0,4]:e.yards[0][i].progress=1
 b.order([tank],foe.p)
 var dest=tank.target
 g.command(93)
 g.command(93)
 e.advance_research(0,e.TECH_SECONDS[e.SHIELD])
 assert(e.stock[0]==initial-e.split(e.PRICE[e.SHIELD],"tech"))
 assert(tank.target==dest and tank.shield and other.shield and not foe.shield)
 assert(tank.charge==60 and not b.spawn(0,1,"AH",4).shield)
 print("PASS powered Armory, payment, active orders and team shields")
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
 e.advance_research(0,e.TECH_SECONDS[e.RAIL])
 assert(tank.rail and tank.shield and tank.stats.damage==68 and other.stats.damage==68)
 assert(not foe.rail and foe.stats.damage==39)
 var future=b.spawn(0,1,"HT",4)
 assert(future.rail and future.shield)
 var light=b.spawn(0,1,"LT",4)
 assert(light.shield and not light.rail)
 assert(b.reserve_price(0).cost==full_price-Vector3(0,140,160))
 assert(b.cfg.units.HT.range==165 and tank.stats.range==205)
 g.sync()
 assert(g.actors[tank.id].has_meta("rail"))
 b.fire(tank,foe)
 assert(foe.hp==32)
 b.fire(tank,foe,true)
 assert(foe.hp<32)
 print("PASS team railguns, reserve pricing, rail damage and independent pulse gun")
 quit()
