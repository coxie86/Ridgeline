extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.ocean=true
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.focus=Vector3.ZERO
 g.aim()
 var v=g.visuals
 var mat=StandardMaterial3D.new()
 v.detail(mat,true)
 if RenderingServer.get_rendering_device():
  assert(mat.subsurf_scatter_enabled and g.cam.environment.volumetric_fog_enabled and g.cam.environment.ssao_enabled)
 var patch=MeshInstance3D.new()
 patch.mesh=PlaneMesh.new()
 patch.position.y=1
 patch.material_override=preload("res://ground_finish.gd").material(2,false)
 g.add_child(patch)
 assert(mat.normal_enabled and mat.ao_enabled and mat.roughness_texture==mat.ao_texture)
 assert(g.cam.environment.sky.sky_material.panorama.get_width()==512)
 assert(v.sparks.size()==8)
 for i in 12:v.burst(Vector3.ZERO)
 assert(v.next_burst==4)
 for i in 4:await process_frame
 assert(v.eye.position.is_equal_approx(g.cam.position.bounce(Vector3.UP)))
 assert(v.eye.get_world_3d()==g.cam.get_world_3d())
 assert(v.eye.cull_mask==1 and v.eye.size==g.cam.size)
 print("PASS shared maps, HDR panorama, bounded particles and ocean camera")
 quit()
