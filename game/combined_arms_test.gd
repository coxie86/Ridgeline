extends SceneTree
func _initialize():run.call_deferred()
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
 e.stock[0]=Vector3.ONE*9000
 e.yards[0][5].progress=1
 e.yards[0][4].progress=1
 assert(e.auto_research[0] and e.research(0,e.PULSE).contains("HQ Tier 3"))
 assert(e.recruit(0,"JET").contains("HQ Tier 2"))
 e.hq_tier=[2,2]
 g.inspect_site(5)
 g.command(53)
 assert(e.queues[0].back().k=="JET")
 g.strategy=0
 var jet=b.spawn(0,1,"JET",4)
 var foe=b.spawn(1,1,"AH",4)
 jet.p=Vector2(-130,0)
 foe.p=jet.p+Vector2(22,0)
 foe.seen=true
 jet.cd=0
 g.selected=[jet]
 g.sync()
 g.command(161)
 assert(g.action==161)
 assert(b.ability(jet,161,jet.p+Vector2(40,0))=="Napalm run")
 for i in 30:
  b.clock+=.05
  b.think(jet,.05)
 assert(jet.missiles==3 and jet.bombs==2)
 b.clock+=2
 b.resolve()
 assert(foe.flares==1 and b.fires.size()==1)
 jet.retreat=true
 for i in 900:
  b.clock+=.05
  b.think(jet,.05)
  if not jet.retreat:break
 assert(not jet.retreat and jet.bombs==3 and jet.missiles==4 and jet.altitude>=31)
 print("PASS tier gates, jet recruitment, interception, flares and napalm")
 var tank=b.spawn(0,1,"HT",4)
 var rifle=b.spawn(1,1,"RIF",0)
 tank.p=Vector2(-80,0)
 e.equip(tank,"rail")
 rifle.p=tank.p+Vector2(b.SECONDARY.HT+5,0)
 foe.seen=false
 rifle.seen=true
 tank.cd=0
 g.sync()
 for i in 80:
  b.clock+=.05
  b.think(tank,.05)
 assert(tank.p.x> -76 and rifle.hp<90 and tank.mg>0)
 assert(g.motion.flashes.any(func(f):return f.gun=="PULSE"))
 var before=rifle.hp
 assert(b.pulse_hits.size()>=2)
 b.clock+=.12
 b.resolve()
 assert(rifle.hp<before and b.pulse_hits.is_empty())
 var enemy=b.spawn(1,1,"LT",4)
 enemy.p=tank.p+Vector2(12,-6)
 enemy.seen=true
 tank.cd=0
 for i in 12:b.think(tank,.05)
 assert(enemy.hp<100 and tank.focus==enemy.id)
 var heavy=b.spawn(0,1,"HVI",0)
 e.equip(heavy,"gauss")
 heavy.p=tank.p
 heavy.cd=0
 rifle.seen=false
 var health=enemy.hp
 b.think(heavy,.05)
 assert(heavy.task=="Charging Gauss" and enemy.hp==health)
 b.clock+=.8
 b.think(heavy,.05)
 assert(enemy.hp<health and heavy.cd>heavy.stats.reload)
 print("PASS heavy pulse close, armoured priority and charged Gauss")
 var blue=b.spawn(0,0,"RIF",0)
 blue.p=Vector2(-100,-60)
 var aim=blue.p+Vector2(16,0)
 assert(b.ability(blue,61,aim).begins_with("Moving"))
 for i in 120:
  b.clock+=.05
  b.think(blue,.05)
  if b.events.FRAG:break
 assert(b.events.FRAG==1 and blue.p.distance_to(aim)<=10)
 b.order([blue],blue.p)
 b.clock+=60
 b.think(blue,.05)
 assert(blue.target==null)
 print("PASS grenade approach and order expiry")
 quit()
