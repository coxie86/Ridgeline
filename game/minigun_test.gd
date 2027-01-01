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
 var mg=b.spawn(0,1,"MG",2)
 var standard=b.spawn(0,1,"MG",2)
 var enemy=b.spawn(1,1,"RIF",0)
 mg.p=b.bases[0].p+Vector2(15,0)
 enemy.p=mg.p+Vector2(40,0)
 enemy.seen=true
 g.selected=[mg]
 g.sync()
 var e=b.supply
 e.hq_tier=[3,3]
 e.stock[0]=Vector3.ONE*3000
 for i in [0,4]:e.yards[0][i].progress=1
 var funds=e.stock[0]
 g.command(83)
 g.command(37)
 e.advance_research(0,e.TECH_SECONDS[e.MINIGUN])
 g.sync()
 assert(mg.minigun and standard.minigun and b.cfg.units.MG.reload==.21)
 assert(e.stock[0]==funds-e.split(e.PRICE[e.MINIGUN],"tech"))
 assert(b.spawn(0,1,"MG",2).minigun and not b.spawn(1,1,"MG",2).minigun)
 b.order([mg],mg.p)
 mg.hold=true
 mg.cd=0
 assert(g.actors[mg.id].get_child(0).has_node("Gun/Barrels"))
 var ratio=(mg.stats.damage/mg.stats.reload)/(b.cfg.units.MG.damage/b.cfg.units.MG.reload)
 assert(ratio>1.65 and ratio<1.8)
 mg.still=3
 for i in 11:
  b.clock+=.05
  b.think(mg,.05)
 assert(enemy.hp==100 and mg.spin>.9)
 for i in 20:
  b.clock+=.05
  b.think(mg,.05)
 var hits=ceili(20*b.direct_accuracy(mg,b.position_bonus(mg),mg.p.distance_to(enemy.p)))
 assert(hits==12 and g.motion.flashes.size()==20)
 assert(is_equal_approx(enemy.hp,100.0-hits*mg.stats.damage))
 assert(is_equal_approx(enemy.sup,hits*2.25) and enemy.sup<45)
 print("PASS 20 rounds in one second, sustained DPS ratio ",ratio)
 enemy.seen=false
 for i in 5:b.think(mg,.05)
 assert(mg.spin>0 and mg.spin<.5)
 for i in 5:b.think(mg,.05)
 assert(mg.spin==0)
 b.ability(mg,63,enemy.p)
 enemy.seen=true
 for i in 13:b.think(mg,.05)
 assert(mg.spin==1)
 var remaining=enemy.hp
 mg.retreat=true
 for i in 12:b.think(mg,.05)
 assert(mg.spin==0 and enemy.hp==remaining)
 print("PASS team miniguns, spin, overwatch and retreat")
 quit()
