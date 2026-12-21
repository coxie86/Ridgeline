extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var menu=load("res://Setup.tscn").instantiate()
 root.add_child(menu)
 current_scene=menu
 await process_frame
 await process_frame
 for w in 5:
  for t in 4:
   menu.action(14+w)
   menu.action(19+t)
   assert(menu.Match.weather==w and menu.Match.time_of_day==t)
 menu.action(1)
 menu.action(2)
 menu.action(16)
 menu.action(8)
 for i in 4:await process_frame
 var g=current_scene
 g.set_process(false)
 var sky=g.conditions
 assert(sky.weather==2 and sky.hour==3 and sky.drops.size()==480)
 var sun=g.find_children("*","DirectionalLight3D",false,false)[0]
 for w in 5:
  for t in 4:
   sky.configure(g.cam,sun,w,t)
   assert(g.cam.environment.fog_enabled==(w!=0 or t!=1))
   assert(sky.drops.is_empty()==(w not in [2,3]))
   assert(sun.rotation_degrees.x<0 and sun.light_energy>0)
 print("PASS conditions from setup, 20 lighting and weather combinations")
 var b=g.sim
 var rifle=b.spawn(0,1,"RIF",0)
 var mg=b.spawn(0,1,"MG",1)
 var mortar=b.spawn(0,1,"MTR",2)
 g.sync()
 var man=g.actors[rifle.id].get_child(0)
 var stand=g.actors[mg.id].get_child(0).get_node("Gun/Stand")
 var plate=g.actors[mortar.id].get_child(0).get_node("Baseplate")
 assert(not plate.visible and stand.rotation.z<-.9)
 rifle.prone=true
 mg.deployed=true
 mortar.deployed=true
 for i in 12:
  b.clock+=.05
  g.sync()
 assert(man.get_node("Spine").rotation.z < -1.25)
 assert(man.get_node("Spine/Head").rotation.z>1)
 assert(plate.visible and abs(stand.rotation.z)<.01)
 rifle.prone=false
 rifle.dig=2
 for i in 12:
  b.clock+=.05
  g.sync()
 assert(is_equal_approx(g.breastworks[rifle.id].scale.y,.5))
 assert(man.get_node("Spine").rotation.z>-.9)
 print("PASS prone, recovery, sandbags, bipod and mortar plate")
 quit()
