extends SceneTree
func _initialize():
 run.call_deferred()

func click(g,id):
 var e=InputEventMouseButton.new()
 e.pressed=true
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=g.hud.buttons[id].get_center()
 g._input(e)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 change_scene_to_file("res://Valley.tscn")
 await process_frame
 await process_frame
 var g=current_scene
 g.set_process(false)
 await process_frame
 await process_frame
 assert(g.cam.size==68 and g.focus.x==g.sim.bases[0].p.x+20)
 var wheel=InputEventMouseButton.new()
 wheel.pressed=true
 wheel.position=Vector2(660,410)
 wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
 for i in 12:g._input(wheel)
 assert(g.cam.size==180 and g.strategy==10)
 wheel.button_index=MOUSE_BUTTON_WHEEL_UP
 var span=g.hud.MAP.size.x
 g._input(wheel)
 assert(g.hud.magnified and g.hud.MAP.size.x>span)
 var anchor=g.hud.map_point(wheel.position)
 g._input(wheel)
 assert(not g.strategy and g.hud.MAP.size.x==span and Vector2(g.focus.x,g.focus.z).distance_to(anchor)<.1)
 assert(not g.hud.buttons.has(8) and not g.hud.buttons.has(7) and not g.hud.buttons.has(6))
 g.paused=false
 click(g,-1)
 g._process(.15)
 assert(g.menu_open and g.sim.clock==0)
 await process_frame
 await process_frame
 assert(g.hud.buttons.size()==4)
 click(g,-1)
 g._process(.15)
 assert(not g.menu_open and g.sim.clock>0)
 g.command(-1)
 await process_frame
 await process_frame
 click(g,-2)
 await process_frame
 await process_frame
 g=current_scene
 assert(g.sim.clock==0 and g.paused and not g.menu_open and g.sim.army.is_empty())
 g.command(-1)
 await process_frame
 await process_frame
 click(g,-3)
 await process_frame
 await process_frame
 assert(current_scene.scene_file_path=="res://Setup.tscn")
 print("PASS menu, simulation suspension, zoom, restart and end match")
 quit()
