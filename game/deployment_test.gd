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
 var b=g.sim
 var rifle=b.spawn(0,1,"RIF",0)
 var engineer=b.spawn(0,1,"ENG",1)
 var tank=b.spawn(0,1,"LT",2)
 g.selected=[rifle]
 g.sync()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(69))
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.position=g.hud.buttons[69].get_center()
 click.pressed=true
 g._input(click)
 assert(rifle.hold and b.deployment_action(g.selected)=="Undeploy")
 b.think(rifle,1)
 g._input(click)
 assert(not rifle.hold and rifle.target==null and rifle.dig<0)
 print("PASS cancel during setup")
 g._input(click)
 for i in 82:b.think(rifle,.05)
 g.sync()
 assert(b.position_bonus(rifle)==1 and g.breastworks.has(rifle.id))
 assert(b.deployment_action(g.selected)=="Undeploy")
 g._input(click)
 g.sync()
 assert(b.position_bonus(rifle)==0 and g.breastworks.is_empty())
 var start=rifle.p
 b.think(rifle,.1)
 assert(rifle.p.x>start.x and not rifle.retreat)
 print("PASS visible deployment, bonus removal and automatic travel")
 g.command(69)
 g.selected=[rifle,engineer,tank]
 rifle.sup=80
 g.command(69)
 assert(not rifle.hold and not engineer.hold and not tank.hold)
 rifle.sup=0
 g.command(69)
 assert(rifle.hold and engineer.hold and not tank.hold)
 b.order([rifle,engineer],Vector2.ZERO)
 assert(b.deployment_action(g.selected)=="Deploy")
 print("PASS mixed groups, pinned release and movement orders")
 g.queue_free()
 await process_frame
 quit()
