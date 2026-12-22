extends SceneTree
func _initialize():run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.city=true
 scene.size_choice=0
 var t=Time.get_ticks_msec()
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 g.fog=false
 g.explore=false
 g.hud.hide()
 print("init ",Time.get_ticks_msec()-t," ms ",g.sim.ash.structures.size()," buildings ",g.sim.ash.trees.size()," trees")
 for q in [["downtown",-138,-119,171],["houses",-524,157,142],["river",-676,-488,180],["industry",458,-643,180],["base",-815,0,124],["ridge",-790,-830,180],["quarry",853,410,180],["aerial",0,0,2070]]:
  g.cam.size=q[3]
  g.pitch=1.56 if q[0]=="aerial" else .85
  g.yaw=0 if q[0]=="aerial" else .36
  g.focus=g.world(Vector2(q[1],q[2]))
  g.aim()
  if q[0]=="aerial":
   g.cam.position=Vector3(0,1500,10)
   g.cam.far=3000
   g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
  await process_frame
  await RenderingServer.frame_post_draw
  print(q[0]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  root.get_texture().get_image().save_jpg(OS.get_user_data_dir()+"/"+q[0]+".jpg",.92)
 quit()
