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
 var b=g.sim
 var m=b.spawn(0,1,"MED",0)
 var r=b.spawn(0,1,"RIF",0)
 m.p=Vector2(-110,0)
 r.p=Vector2(-95,0)
 r.hp=94
 b.think(m,.05)
 assert(m.task=="Escort RIF" and m.goal.x<r.p.x and m.p.x>-110)
 m.p=r.p-Vector2(4,0)
 b.passive_care(1)
 assert(r.hp==95)
 m.incoming=2
 m.threat=r.p
 b.think(m,.05)
 assert(m.task=="Evade fire" and m.p.x<-99)
 var post={"hp":30}
 b.hospitals=[{"p":r.p,"side":0,"post":post},{"p":r.p,"side":0,"post":post}]
 b.passive_care(1)
 assert(r.hp==95.5)
 post.hp=0
 b.passive_care(1)
 assert(r.hp==95.5)
 print("PASS escort, evade, non-stacking hospital care and destroyed clinic")
 m.incoming=0
 m.p=r.p
 r.hp=80
 b.medical_step(.05)
 var w=b.wounded[0]
 g.sync()
 var patient=g.damage.patients[w.body]
 for i in 121:b.medic(m,.05)
 g.sync()
 assert(b.rescues==[1,0] and w.rescued and is_instance_valid(patient))
 await create_timer(1.4).timeout
 assert(not is_instance_valid(patient))
 print("PASS rescue fade and removal")
 for id in [59,50,-11,-12]:
  g.command(id)
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  assert(g.hud.buttons.has({59:59,50:45,-11:76,-12:35}[id]))
 print("PASS strategy stats and construction submenus")
 g.queue_free()
 await process_frame
 quit()
