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
 g.fog=false
 g.audio.silent=true
 var b=g.sim
 var tank=b.spawn(1,1,"HT",1)
 var rifle=b.spawn(0,1,"RIF",1)
 tank.p=Vector2(-50,0)
 rifle.p=Vector2(-64,0)
 g.focus=g.world(tank.p)
 g.aim()
 g.sync()
 var fx=g.weapons
 tank.shield=true
 tank.charge=60
 b.fire(rifle,tank)
 g.sync()
 assert(fx.patches.size()==1 and fx.patches[0].offset.x<-3.7)
 assert(g.motion.flashes.back().end.x < -53.7)
 assert(fx.lamps[0].visible and fx.lamps[1].visible)
 assert(tank.hp==100 and tank.charge<60)
 b.clock+=.55
 g.sync()
 assert(fx.patches.is_empty() and fx.lamps.all(func(l):return not l.visible))
 tank.charge=0
 b.fire(rifle,tank)
 assert(fx.patches.is_empty())
 tank.charge=60
 g.fog=true
 tank.seen=false
 b.absorb(tank,1,rifle,"RIF")
 assert(fx.patches.is_empty())
 g.fog=false
 var round_data={"p":tank.p,"radius":4,"origin":Vector3(-43,1,0),"impact":Vector3(-50,0,0),"lift":10}
 b.absorb(tank,2,round_data,"MTR")
 assert(fx.patches.back().offset.y>3.9)
 var guided={"p":tank.p,"radius":2.6,"origin":Vector3(-68,1,0),"impact":Vector3(-50,.85,0),"lift":.3,"flight":.4,"lock":tank}
 assert(fx.trail_time(g,guided,.4)<.4)
 b.absorb(tank,2,guided,"AT")
 assert(fx.patches.back().offset.x<-3.9)
 rifle.pulse=true
 rifle.miss=0
 b.fire(rifle,tank)
 g.sync()
 assert(not fx.patches.back().node.visible)
 b.clock+=.15
 g.sync()
 assert(fx.patches.back().node.visible)
 for i in 30:b.absorb(tank,1,rifle,"RIF")
 g.sync()
 assert(fx.patches.size()==16 and fx.lamps.size()==4)
 print("PASS shield clipping, absorption, fog, artillery direction, lighting limits and expiry")
 quit()
