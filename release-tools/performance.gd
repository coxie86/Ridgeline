extends SceneTree
# Run with Godot 4.4.1 from game/ using -s ../release-tools/performance.gd
# Add --headless for the simulation workload, or -- low for Performance.
func _initialize():
 run.call_deferred()

func run():
 if DisplayServer.get_name()=="headless":
  var b=load("res://battle.gd").new(true,3,true)
  for u in b.army:
   u.p=Vector2((u.side*2-1)*5,2*(u.id%16)-15)
   u.seen=true
   u.hold=true
   u.target=u.p
  var start=Time.get_ticks_usec()
  for i in 80:b.step(.05)
  var elapsed=Time.get_ticks_usec()-start
  print("combat ms/tick ",elapsed/80000.0," hp ",b.army.reduce(func(sum,u):return sum+u.hp,0.0)," units ",b.army.size())
 else:
  var scene=load("res://valley.gd")
  scene.size_choice=3
  scene.crater=true
  if "low" in OS.get_cmdline_user_args():
   scene.Pref.values[6]=true
   scene.Pref.apply(root)
  var g=scene.new()
  root.add_child(g)
  g.set_process(false)
  g.audio.silent=true
  g.paused=false
  g.sync()
  for i in 6:
   var t=Time.get_ticks_msec()
   await process_frame
   await RenderingServer.frame_post_draw
   if i>0:print("frame ms ",Time.get_ticks_msec()-t," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 quit()
