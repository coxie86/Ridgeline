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
 var b=g.sim
 b.supply.yards[0][0].paid=true
 b.supply.order_radar(0,Vector2(-95,30))
 b.supply.radar[0].progress=1
 g.sync()
 var hud=g.hud
 var shooter=b.spawn(0,1,"RIF",0)
 var enemy=b.spawn(1,1,"RIF",0)
 g.selected=[shooter]
 for p in [Vector2(-228,-256),Vector2(228,256),Vector2(198,231),Vector2.ZERO]:
  assert(hud.mini_world(hud.mini_xy(p)).is_equal_approx(p))
  assert(hud.map_point(hud.map_xy(p)).is_equal_approx(p))
 var click=InputEventMouseButton.new()
 click.position=hud.mini_xy(Vector2(198,231))
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 g._input(click)
 click.pressed=false
 g._input(click)
 assert(g.focus==Vector3(198,0,231) and g.selected==[shooter] and shooter.target==null)
 print("PASS minimap navigation and world transforms")
 b.hit_unit(enemy,20,shooter.record)
 b.medical_step(.05)
 assert(shooter.record.kills==1 and shooter.record.dealt==20 and enemy.record.taken==20)
 g.fog=false
 assert(hud.casualty_label(b.wounded[0])=="")
 b.medical_step(41)
 assert(shooter.record.kills==2)
 var vehicle=b.spawn(1,1,"LT",0)
 vehicle.hp=5
 vehicle.p=shooter.p+Vector2(12,0)
 b.launch(shooter,vehicle.p,"AT",50)
 b.clock+=2
 b.resolve()
 assert(shooter.record.kills==3 and shooter.record.dealt==25 and vehicle.record.taken==5)
 b.hit_unit(vehicle,10,shooter.record)
 assert(shooter.record.kills==3)
 print("PASS hidden enemy markers, bleed-out, projectiles and capped damage credit")
 g.sync()
 for k in b.supply.TYPES:
  g.selected=[b.spawn(0,0,k,0)]
  hud.queue_redraw()
  await process_frame
 g.queue_free()
 await process_frame
 quit()
