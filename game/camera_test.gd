extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://Valley.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 var before=g.focus
 var center=g.screen(Vector2.ZERO)
 for i in 600:g._process(1.0/60)
 print("10s idle: focus ",g.focus," screen displacement ",g.screen(Vector2.ZERO)-center)
 if before!=g.focus:
  quit(1)
  return
 var key=InputEventKey.new()
 key.keycode=KEY_W
 key.pressed=true
 g._input(key)
 g._process(.1)
 assert(g.focus.length()>1 and g.focus.y==0)
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 var still=g.focus
 for i in 120:g._process(.05)
 assert(g.focus==still)
 g.command(8)
 var wheel=InputEventMouseButton.new()
 wheel.position=Vector2(800,390)
 wheel.pressed=true
 wheel.button_index=MOUSE_BUTTON_WHEEL_UP
 var anchor=g.plane_point(wheel.position)
 g._input(wheel)
 assert(g.cam.size<145 and g.plane_point(wheel.position).distance_to(anchor)<.01)
 assert(g.focus.y==0)
 var drag=InputEventMouseMotion.new()
 drag.position=wheel.position
 drag.relative=Vector2(35,6)
 drag.button_mask=MOUSE_BUTTON_MASK_MIDDLE
 wheel.button_index=MOUSE_BUTTON_MIDDLE
 g._input(wheel)
 still=g.focus
 g._input(drag)
 assert(g.focus!=still and g.focus.y==0)
 g.command(8)
 g._input(drag)
 assert(g.focus==Vector3.ZERO)
 g.paused=false
 for i in 100:g._process(.05)
 assert(g.focus==Vector3.ZERO and g.sim.clock>4)
 print("PASS pan, focus loss, cursor zoom, drag, Home, active match")
 quit()
