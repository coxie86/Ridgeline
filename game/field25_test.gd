extends SceneTree
func _initialize():run.call_deferred()
func click(g,pos,pressed=true):
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=pressed
 e.position=pos
 g._input(e)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 g.fog=false
 var b=g.sim
 var pos=Vector2(-125,18)
 g.focus=g.world(pos)
 g.cam.size=72
 g.aim()
 for k in ["IFV","TH"]:
  var u=b.spawn(0,1,k,1)
  var rider=b.spawn(0,1,"RIF",0)
  u.p=pos-Vector2(22,0)
  rider.p=u.p+Vector2(3,0)
  b.Air.request_pickup(b,u,rider)
  for i in 150:
   b.clock+=.05
   b.think(u,.05)
   if rider.has("aboard"):break
  assert(u.cargo==rider and (not u.air or u.altitude<=b.Air.LANDED))
  g.selected=[u]
  g.sync()
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  click(g,g.hud.buttons[236].get_center())
  assert(g.action==236)
  click(g,g.screen(pos))
  assert(u.has("delivery"))
  for i in 350:
   b.clock+=.05
   b.think(u,.05)
   if not rider.has("aboard"):break
  assert(u.cargo==null and rider.p.distance_to(pos)<8)
  if u.air:assert(u.altitude<=b.Air.LANDED)
  print("PASS ",k," unload button and touchdown")
  u.p+=Vector2(0,32)
  rider.p=u.p
 var eng=b.spawn(0,0,"ENG",1)
 eng.p=pos
 var yard=b.supply.yards[0][0]
 yard.p=pos+Vector2(8,0)
 yard.hp=80.0
 g.selected=[eng]
 g.sync()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 click(g,g.hud.buttons[66].get_center())
 g.mouse=g.screen(yard.p,2)
 assert(g.pointer_kind()=="repair")
 click(g,g.mouse)
 for i in 100:b.think(eng,.05)
 assert(yard.hp>80 and eng.task=="Repair")
 b.order([eng],null)
 var car=b.spawn(0,1,"4WD",4)
 car.p=eng.p+Vector2(1,0)
 car.hp=70
 b.think(eng,.1)
 assert(car.hp>70)
 g.sync()
 print("PASS manual repair cursor, automatic repair and 4WD model")
 var jet=b.spawn(0,1,"JET",0)
 g.selected=[jet]
 g.command(161)
 click(g,g.screen(pos))
 click(g,g.screen(pos+Vector2(42,0)),false)
 assert(jet.fire_line.distance_to(pos+Vector2(42,0))<1)
 jet.p=pos
 b.think(jet,.05)
 assert(b.rounds.size()>=5 and b.rounds.back().napalm)
 print("PASS dragged incendiary line")
 b.rounds.clear()
 var clinic=b.post_data(pos,1,6)
 b.posts.append(clinic)
 b.finish_post(clinic)
 b.clock+=1
 b.spot()
 assert(b.selectable_enemy(clinic))
 var at=b.spawn(0,1,"AT",3)
 at.p=pos-Vector2(22,0)
 b.launch(at,pos+Vector2(18,0),"AT",160)
 b.clock+=2
 b.resolve()
 assert(clinic.hp==0 and not b.clinic_active(b.hospitals.back()))
 print("PASS intercepted missile destroys hospital")
 quit()
