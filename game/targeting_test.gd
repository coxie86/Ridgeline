extends SceneTree
func _initialize():
 run.call_deferred()

func click(g,p,button=MOUSE_BUTTON_LEFT):
 var e=InputEventMouseButton.new()
 e.button_index=button
 e.position=p
 e.pressed=true
 g._input(e)
 e.pressed=false
 g._input(e)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var rifle=b.spawn(0,1,"RIF",0)
 var foe=b.spawn(1,1,"RIF",0)
 var w=b.walls.filter(func(a):return a.side==-1)[0]
 foe.p=w.p
 rifle.p=w.p-Vector2(105,0)
 g.focus=g.world(foe.p)
 g.cam.size=16
 g.aim()
 b.spot()
 g.selected=[rifle]
 g.fog=false
 g.sync()
 assert(not foe.seen)
 var man=g.actors[foe.id].get_child(1)
 man.position=Vector3(2.7,0,0)
 var edge=g.cam.unproject_position(man.global_position+Vector3.UP)
 assert(edge.distance_to(g.unit_screen(foe))>50)
 g.mouse=edge
 assert(g.pointer_kind()=="attack")
 click(g,edge,MOUSE_BUTTON_RIGHT)
 assert(b.contact(rifle)==foe)
 b.think(rifle,.05)
 assert(rifle.pursuit==foe.id and rifle.moving)
 b.order([rifle],null)
 g.command(60)
 click(g,Vector2(205,400))
 assert(g.action==60)
 click(g,g.unit_screen(foe))
 assert(g.action==-1 and b.contact(rifle)==foe)
 g.fog=true
 assert(b.contact(rifle)==null and g.enemy_at(edge)==null)
 print("PASS outer soldier, garrison priority, fog, missed click and pursuit")
 var tank=b.spawn(1,1,"HT",0)
 tank.p=foe.p
 foe.p+=Vector2(0,25)
 tank.seen=true
 g.sync()
 var hull=g.screen(tank.p+tank.dir*2.6,1.3)
 assert(g.enemy_at(hull)==tank)
 g.command(60)
 click(g,hull,MOUSE_BUTTON_RIGHT)
 assert(g.action==-1 and rifle.pursuit==tank.id)
 print("PASS hull pick and right-click with Target armed")
 g.queue_free()
 await process_frame
 quit()
