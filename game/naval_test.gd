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
 e.hq_tier[0]=3
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.auto_research=[false,false]
 e.stock[0]=Vector3.ONE*3000
 assert(b.extent==Vector2(4000,4000) and not b.passable(Vector2.ZERO))
 g.inspect_site(6)
 for id in [-21,-22,-23]:g.command(id)
 assert(e.queues[0].size()==3)
 for j in 3:e.update(b,38)
 assert(b.army.size()==3)
 var ship=b.army[0]
 var escort=b.army[1]
 var gun=b.army[2]
 g.sync()
 print("PASS dock production and water spawn")
 for kind in ["RIF","HT"]:
  var v=b.spawn(0,1,kind,0)
  v.p=Vector2(-680 if kind=="RIF" else 680,32)
  var total=e.pop(0)
  g.selected=[ship]
  assert(g.transport_at(g.unit_screen(v),ship)[0]=="load")
  b.Navy.pickup(b,ship,v)
  for i in 1900:
   b.step(.05)
   if not ship.manifest.is_empty():break
  print(kind," boarding ",v.p,ship.p,ship.task)
  assert(ship.manifest.has(v) and not b.army.has(v) and e.pop(0)==total)
  var land=Vector2(-sign(v.p.x)*720,16)
  b.order([ship],land)
  for i in 1900:
   b.step(.05)
   assert(b.ash.water(ship.p))
   if ship.manifest.is_empty():break
  assert(b.army.has(v) and b.passable(v.p) and v.p.x*land.x>0 and e.pop(0)==total)
  print("PASS shoreline pickup and delivery ",kind)
 var air=b.spawn(1,1,"AH",0)
 assert(ship.stats.speed==16 and air.stats.speed==36)
 assert(escort.stats.range==240 and escort.sight==650)
 air.p=escort.p+Vector2(250,0)
 b.spot()
 assert(air.seen)
 escort.cd=0
 b.think(escort,.05)
 assert(not b.rounds.any(func(r):return r.get("aerial",false)))
 air.p=escort.p+Vector2(escort.stats.range-20,0)
 var enemy=b.spawn(1,1,"LT",0)
 enemy.p=gun.p+Vector2(gun.stats.range-40,0)
 b.spot()
 assert(air.seen and enemy.seen)
 b.think(escort,.05)
 b.think(gun,.05)
 assert(b.rounds.any(func(r):return r.get("aerial",false) and r.power==32))
 assert(b.rounds.filter(func(r):return r.k=="ART").size()==3)
 print("PASS naval radar, AA lock and long range salvo")
 b.rounds.clear()
 gun.cd=0
 g.selected=[gun]
 g.facility=-1
 g.command(63)
 g.sync()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(63))
 var aim=gun.p+Vector2(150,44)
 b.ability(gun,63,aim)
 b.think(gun,.05)
 assert(b.rounds.size()==3 and b.rounds[1].p.distance_to(aim)<1)
 for i in [10,-20,-25,-25]:
  g.command(i)
  g.hud.queue_redraw()
  await process_frame
  await process_frame
 assert(g.hud.buttons.has(-21) and g.hud.harbour)
 g.command(-26)
 assert(not g.strategy and g.focus.x<0)
 g.command(10)
 g.mouse=g.hud.map_xy(gun.p)
 g.map_order(MOUSE_BUTTON_LEFT)
 assert(g.selected==[gun])
 print("PASS naval setup, manual barrage and dock menu")
 g.command(58)
 var riders=[]
 for i in 5:
  var squad=b.spawn(0,1,"RIF",0)
  squad.p=Vector2(-640,35+4*i)
  riders.append(squad)
 g.selected=riders
 assert(g.order_at(g.unit_screen(ship))[0]=="load")
 g.board_group(ship)
 assert(ship.waiting.size()==4 and not riders[4].has("ferry"))
 for j in 450:
  b.step(.05)
  if ship.manifest.size()==4:break
 assert(ship.manifest.size()==4 and b.Navy.used(ship)==4)
 print("PASS manual group loading and overflow")
 g.queue_free()
 await process_frame
 quit()
