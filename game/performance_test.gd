extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var pref=scene.Pref
 var old=ConfigFile.new()
 var path="user://old-%d.cfg"%OS.get_process_id()
 old.set_value("display","fps",45)
 old.save(path)
 pref.read_settings(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 assert(pref.values[1]==45 and not pref.values[6])
 pref.values[6]=true
 pref.apply(root)
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 assert(not g.sun.shadow_enabled and root.msaa_3d==Viewport.MSAA_DISABLED)
 assert(is_equal_approx(root.scaling_3d_scale,.75))
 g.paused=false
 g.command(10)
 g._process(.06)
 assert(g.cam.cull_mask==0 and g.sim.clock>0)
 g.command(58)
 g._process(.01)
 assert(g.cam.cull_mask!=0)
 var first=g.sim.spawn(0,1,"RIF",0)
 var second=g.sim.spawn(0,1,"RIF",1)
 g.sync()
 var mesh=g.actors[first.id].get_child(0).get_node("Body").get_child(0).mesh
 assert(mesh.get_surface_count()==1 and mesh.get_aabb().size.x>1)
 assert(mesh==g.actors[second.id].get_child(0).get_node("Body").get_child(0).mesh)
 var before=g.get_child_count()
 for i in 300:g.sim.scars.append(Vector2(10+i%10,12))
 g.sync()
 assert(g.get_child_count()==before+3 and g.scar_tiles[Vector2i.ZERO].visible_instance_count==44)
 print("PASS settings migration, low graphics, live strategy and shared infantry meshes")
 quit()
