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
 enemy.p=mg.p+Vector2(11,0)
 enemy.seen=true
 g.selected=[mg]
 g.sync()
 var funds=b.supply.stock[0]
 g.command(37)
 assert(mg.module=="minigun" and b.supply.stock[0]==funds-Vector3(0,120,60))
 b.think(mg,6)
 assert(mg.elapsed==6 and enemy.hp==100)
 g.command(95)
 assert(mg.module=="" and b.supply.stock[0]==funds-Vector3(0,60,30))
 g.command(37)
 b.think(mg,12)
 g.sync()
 assert(mg.minigun and not standard.minigun and standard.stats.reload==.21)
 assert(g.actors[mg.id].get_child(0).has_node("Gun/Barrels"))
 var ratio=(mg.stats.damage/mg.stats.reload)/(standard.stats.damage/standard.stats.reload)
 assert(ratio>1.2 and ratio<1.3)
 mg.still=3
 for i in 11:
  b.clock+=.05
  b.think(mg,.05)
 assert(enemy.hp==100 and mg.spin>.9)
 for i in 20:
  b.clock+=.05
  b.think(mg,.05)
 assert(g.motion.flashes.size()==20 and enemy.hp<90 and enemy.sup<45)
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
 print("PASS upgrade, cancel, independent squad loadout, spin, overwatch and retreat")
 quit()
