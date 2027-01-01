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
 var heavy=b.spawn(0,1,"HVI",0)
 var stock=b.spawn(0,1,"HVI",1)
 var rifle=b.spawn(0,1,"RIF",0)
 var enemy=b.spawn(1,1,"HVI",0)
 heavy.p=b.bases[0].p+Vector2(10,0)
 enemy.p=heavy.p+Vector2(12,0)
 assert(heavy.morale==125 and rifle.morale==100)
 heavy.morale=100
 heavy.retreat=true
 b.think(heavy,.05)
 assert(heavy.retreat)
 b.think(heavy,3)
 assert(heavy.morale==125 and not heavy.retreat)
 var e=b.supply
 e.hq_tier=[3,3]
 e.stock[0]=Vector3.ONE*3000
 for i in [0,4]:e.yards[0][i].progress=1
 var funds=e.stock[0]
 g.command(83)
 var carrier=b.spawn(0,1,"TH",4)
 stock.p=Vector2(-85,0)
 carrier.p=stock.p
 carrier.altitude=b.Air.LANDED
 assert(b.Air.cargo_action(b,carrier).begins_with("Boarded"))
 var baseline=heavy.duplicate(true)
 g.sync()
 g.command(38)
 e.advance_research(0,e.TECH_SECONDS[e.GAUSS])
 g.sync()
 assert(heavy.gauss and stock.gauss and not rifle.gauss and not enemy.gauss)
 assert(stock.stats.range==68 and b.spawn(0,1,"HVI",0).gauss)
 assert(e.stock[0]==funds-e.split(e.PRICE[e.GAUSS],"tech"))
 carrier.altitude=b.Air.LANDED
 assert(b.Air.cargo_action(b,carrier).begins_with("Deployed") and stock.gauss)
 for man in g.actors[heavy.id].get_children():assert(man.has_node("Body/Coils"))
 for victim in [enemy,b.spawn(1,1,"IFV",4),b.spawn(1,1,"HT",4)]:
  victim.p=enemy.p
  var hits=[]
  for shooter in [rifle,baseline,heavy]:
   shooter.p=heavy.p
   shooter.miss=0
   var hp=victim.hp
   b.fire(shooter,victim)
   hits.append(hp-victim.hp)
  assert(hits[2]>hits[1] and hits[1]>hits[0])
  print(victim.k," damage from rifle, heavy, Gauss ",hits)
  if victim==enemy:
   assert(is_equal_approx(hits[0],3.6) and is_equal_approx(hits[1],7.0) and is_equal_approx(hits[2],17.1))
 assert(g.motion.flashes.back().gun=="GAUSS")
 print("PASS heavy armour, morale recovery, team Gauss research and penetration")
 quit()
