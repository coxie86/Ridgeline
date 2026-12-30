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
 var e=b.supply
 e.hq_tier=[3,3]
 var rifle=b.spawn(0,1,"RIF",0)
 var enemy=b.spawn(1,1,"RIF",0)
 var mg=b.spawn(0,1,"MG",0)
 var heavy=b.spawn(0,1,"HVI",0)
 var original=rifle.duplicate(true)
 for i in [0,4]:e.yards[0][i].progress=1
 e.stock[0]=Vector3.ONE*2000
 g.command(83)
 g.command(39)
 g.command(39)
 e.advance_research(0,e.TECH_SECONDS[e.PULSE])
 g.sync()
 assert(e.stock[0]==Vector3.ONE*2000-e.split(e.PRICE[e.PULSE],"tech"))
 assert(rifle.pulse and b.spawn(0,1,"RIF",1).pulse and not enemy.pulse)
 assert(not heavy.pulse and not mg.pulse and b.cfg.units.RIF.damage==6)
 assert(g.actors[rifle.id].get_child(0).has_node("Body/Pulse"))
 assert(rifle.stats.range>original.stats.range and rifle.stats.range<heavy.stats.range)
 var hits=[]
 for shooter in [original,rifle,heavy,mg]:
  enemy.p=shooter.p+Vector2(7,0)
  var count=0
  for i in 100:
   enemy.hp=100
   b.fire(shooter,enemy)
   if enemy.hp<100:count+=1
  hits.append(count)
  if shooter==rifle:assert(g.motion.flashes.back().gun=="PULSE")
  print(shooter.k," hits ",count," expected DPS ",count*.01*shooter.stats.damage/shooter.stats.reload)
 assert(hits==[76,86,76,76])
 assert(b.miss_rate(rifle,1)==.07 and b.miss_rate(rifle,2)==0)
 assert(b.resistance(heavy,"PULSE")==b.resistance(heavy,"RIF"))
 assert(b.resistance(b.spawn(1,1,"HT",0),"PULSE")<.01)
 print("PASS pulse upgrade, weapon models, accuracy and armour")
 quit()
