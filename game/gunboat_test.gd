extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 var menu=load("res://setup.gd").new()
 root.add_child(menu)
 menu.action(28)
 await process_frame
 await process_frame
 assert(scene.ocean)
 menu.queue_free()
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 b.posts.clear() # Test loading and population accounting without coastal fire.
 var e=b.supply
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.auto_research=[false,false]
 e.stock[0]=Vector3.ONE*3000
 g.inspect_site(6)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-27))
 g.command(-27)
 assert(e.queues[0].front().k=="GUN")
 e.update(b,19)
 var boat=b.army.front()
 assert(boat.k=="GUN" and boat.naval and e.pop(0)==25)
 g.command(-26)
 g.selected=[boat]
 boat.p=Vector2(-500,0)
 boat.cd=0
 var ship=b.spawn(1,1,"DDG",0)
 ship.p=Vector2(-370,0)
 var shore=b.spawn(1,1,"RIF",0)
 shore.p=Vector2(-645,15)
 var heli=b.spawn(1,1,"AH",0)
 heli.p=boat.p
 b.spot()
 assert(not b.focus_fire([boat],heli).ok)
 assert(b.focus_fire([boat],shore).ok)
 b.think(boat,.05)
 assert(b.rounds.size()==1 and b.rounds.front().p.distance_to(shore.p)<2)
 g.sync()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.actors[boat.id].has_node("DeckGun/Barrel"))
 b.order([boat],null)
 b.clock+=1.6
 b.resolve()
 assert(ship.hp==100 and shore.hp<100 and heli.hp==100)
 b.think(boat,1.6)
 assert(b.rounds.is_empty())
 b.clock+=.9
 b.think(boat,.9)
 assert(b.rounds.size()==1 and b.rounds.front().p.distance_to(ship.p)<2)
 b.clock+=1.6
 b.resolve()
 assert(ship.hp<100)
 print("PASS one dual-purpose gun, manual shore priority, automatic ship priority and shared reload")
 boat.cd=0
 ship.p=boat.p+Vector2(301,0)
 shore.p=boat.p-Vector2(301,0)
 b.think(boat,.05)
 assert(b.rounds.is_empty())
 assert(b.focus_fire([boat],ship).ok)
 b.think(boat,.05)
 assert(boat.moving and b.ash.water(boat.p))
 b.retreat_to_hq(boat)
 b.rounds.clear()
 boat.cd=0
 b.think(boat,.05)
 assert(b.rounds.is_empty())
 print("PASS range limits, pursuit and retreat")
 g.queue_free()
 await process_frame
 quit()
