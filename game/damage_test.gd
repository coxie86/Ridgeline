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
 var fx=g.damage
 var r=b.spawn(0,1,"RIF",0)
 var tank=b.spawn(0,1,"LT",4)
 g.sync()
 r.hp=80
 tank.hp=25
 b.medical_step(.05)
 g.sync()
 assert(fx.patients.size()==1 and fx.hits.size()==2)
 var w=b.wounded[0]
 var dressing=fx.patients[w.body].get_node("Dressing")
 assert(not dressing.visible)
 w.stable=true
 g.sync()
 assert(dressing.visible)
 b.wounded.clear()
 g.sync()
 assert(fx.patients.is_empty())
 assert(fx.engine_state(tank.hp)==2 and fx.engine_state(60)==1 and fx.engine_state(70)==0)
 print("PASS injuries, treatment, removal and damage stages")
 for i in 20:b.casualty(Vector2(-70+i*2,10),0,0,"RKT")
 g.sync()
 var expected=fx.wrecks.filter(func(e):return e.delay>0).size()
 assert(expected>0 and expected<20)
 var hidden=Vector2(110,60)
 b.casualty(hidden,1,0,"HT")
 g.sync()
 fx.wrecks.back().delay=1.0
 assert(not fx.wrecks.back().visible)
 b.clock=5
 g.sync()
 assert(fx.detonations==expected and tank.hp==25)
 b.clock=26
 g.sync()
 assert(fx.detonations==expected and fx.wrecks.is_empty() and fx.hits.is_empty())
 print("PASS occasional cook-offs, fog, expiry and no splash damage")
 quit()
