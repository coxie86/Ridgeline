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
 g.audio.silent=true
 g.fog=false
 g.explore=false
 g.paused=false
 var b=g.sim
 var u=b.spawn(0,1,"TH",4)
 u.p=Vector2(-120,80)
 u.dir=Vector2.RIGHT
 var squad=b.spawn(0,1,"RIF",0)
 squad.p=u.p+Vector2(30,0)
 var nearby=b.spawn(0,1,"ENG",0)
 nearby.p=u.p
 g.focus=g.world(u.p+Vector2(15,0))
 g.cam.size=80
 g.aim()
 g.sync()
 var plane=g.screen(u.p,u.altitude)
 g.selected=[squad]
 assert(g.order_at(plane)[0]=="load")
 g.selected=[u]
 var event=InputEventMouseButton.new()
 event.pressed=true
 event.button_index=MOUSE_BUTTON_RIGHT
 event.position=g.screen(squad.p,1)
 g.mouse=event.position
 assert(g.pointer_kind()=="load")
 var pop=b.supply.pop(0)
 g._input(event)
 assert(u.pickup==squad.id)
 for i in 130:
  b.clock+=.05
  b.think(u,.05)
 assert(squad.has("aboard") and u.cargo==squad and b.army.has(nearby) and b.supply.pop(0)==pop)
 assert(b.Air.request_pickup(b,u,nearby)=="Pickup unavailable")
 var left=b.spawn(1,1,"RIF",0)
 var right=b.spawn(1,1,"RIF",1)
 left.p=u.p+Vector2(0,-8)
 right.p=u.p+Vector2(0,8)
 left.seen=true
 right.seen=true
 g.sync()
 b.think(u,.05)
 g.sync()
 assert(left.hp<100 and right.hp<100 and u.doors==[left.p,right.p])
 var actor=g.actors[u.id]
 assert(actor.get_node("Crew0").visible and actor.get_node("Crew1").visible)
 assert(g.motion.flashes.back().gun=="MINI")
 squad.hp=1
 b.think(u,.1)
 g.sync()
 assert(u.doors.count(null)==1 and actor.get_node("Crew0").visible!=actor.get_node("Crew1").visible)
 event.position=g.screen(u.p,u.altitude)
 g.mouse=event.position
 assert(g.pointer_kind()=="unload")
 g._input(event)
 assert(not squad.has("aboard") and u.cargo==null and b.army.has(squad) and b.supply.pop(0)==pop)
 var health=left.hp+right.hp
 for i in 10:b.think(u,.1)
 g.sync()
 assert(left.hp+right.hp==health and not actor.get_node("Crew0").visible and not actor.get_node("Crew1").visible)
 print("PASS contextual pickup, exact squad, dual guns, lone gunner, unload and empty transport")
 quit()
