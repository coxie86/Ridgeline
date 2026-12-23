extends SceneTree

func _initialize():
 run.call_deferred()

func click(g,pos):
 var event=InputEventMouseButton.new()
 event.position=pos
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=true
 g._input(event)
 event.pressed=false
 g._input(event)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 scene.quick=true
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 for k in ["AT","MTR","ART","RKT"]:
  var gun=b.spawn(0,1,k,0)
  gun.p=Vector2(-110,15)
  for dist in [gun.stats.minimum-.1,gun.stats.minimum,gun.stats.range,gun.stats.range+.1]:
   var valid=dist>=gun.stats.minimum and dist<=gun.stats.range
   var p=gun.p+Vector2(dist,0)
   if k!="AT":assert(b.ability(gun,63,p).begins_with("Fire mission")==valid)
   gun.still=3
   b.fire(gun,{"p":p})
   assert((not b.rounds.is_empty())==valid)
   b.rounds.clear()
 b.army.clear()
 print("PASS mobile weapon limits and manual bombardment")
 b.posts.clear()
 var foe=b.spawn(1,1,"HT",0)
 foe.seen=true
 for i in [3,4]:
  b.construct(Vector2(-80,4),0,i)
  var a=b.posts.back()
  a.progress=1
  foe.p=a.p+Vector2(b.MIN_REACH[i]-1,0)
  b.fixed_step(.05)
  assert(b.rounds.is_empty())
  foe.p.x+=2
  a.cd=0
  b.fixed_step(.05)
  assert(b.rounds.size()==1)
  b.posts.clear()
  b.rounds.clear()
 print("PASS minimum ranges for batteries and missile pods")
 var tank=b.spawn(0,1,"HT",0)
 tank.p=Vector2(-80,0)
 foe.p=tank.p+Vector2(5,0)
 var gun=b.spawn(1,1,"ART",0)
 gun.p=tank.p+Vector2(12,0)
 b.spot()
 b.think(tank,.05)
 assert(tank.focus==foe.id)
 foe.hp=0
 b.think(tank,.05)
 assert(tank.focus==gun.id)
 gun.hp=0
 b.construct(tank.p+Vector2(14,0),1,4)
 var battery=b.posts.back()
 battery.progress=1
 b.spot()
 b.think(tank,.05)
 assert(tank.focus==battery.id)
 b.focus_fire([tank],battery)
 assert(b.contact(tank)==battery)
 for i in 4:b.fire(tank,battery)
 assert(battery.hp==0 and b.victor==-1)
 print("PASS mobile and fixed support targeting")
 e.stock[0]=Vector3(50,600,600)
 assert(e.income(0).x>1 and e.income(0).z<2)
 e.stock[0]=Vector3.ONE*3000
 e.yards[0][2].paid=true
 e.yards[0][2].progress=1
 g.focus=g.world(e.yards[0][2].p)
 g.cam.size=38
 g.aim()
 g.sync()
 click(g,g.screen(e.yards[0][2].p,1.7))
 assert(g.facility==2)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(20))
 g.command(20)
 g.command(21)
 g.inspect_site(1)
 g.command(22)
 assert(e.assignments(0)==[2,-1,1])
 g.inspect_site(2)
 g.command(14)
 assert(e.queues[0].size()==2 and e.assignments(0)==[2,1])
 print("PASS barracks selection, independent queues and scoped refunds")
 var eng=b.spawn(0,1,"ENG",0)
 g.facility=-1
 g.selected=[eng]
 g.command(90)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-11) and g.hud.buttons.has(41) and not g.hud.buttons.has(77))
 g.command(-11)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(77))
 g.command(77)
 assert(g.action==90)
 click(g,g.screen(Vector2(-159,17)))
 assert(b.posts.back().worker==eng.id and b.posts.back().i==7)
 print("PASS engineer placement and assignment")
 await create_timer(1.4).timeout
 quit()
