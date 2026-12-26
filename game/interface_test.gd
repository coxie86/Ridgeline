extends SceneTree
const Pref=preload("res://preferences.gd")
func _initialize():
 run.call_deferred()

func run():
 var file="user://test-options-%d.cfg"%OS.get_process_id()
 var desired=[true,45,false,90,true,false,true]
 Pref.values=desired.duplicate()
 assert(Pref.save_settings(file)==OK)
 Pref.values=Pref.DEFAULTS.duplicate()
 Pref.read_settings(file)
 assert(Pref.values==desired)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
 Pref.read_settings(file)
 assert(Pref.values==Pref.DEFAULTS)
 print("PASS preferences round trip and missing file defaults")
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
 var squad=b.spawn(0,1,"RIF",0)
 var enemy=b.spawn(1,1,"RIF",0)
 var w=b.walls.filter(func(site):return site.side==-1)[0]
 squad.p=w.p+Vector2(-6,0)
 enemy.p=w.p+Vector2(9,0)
 g.focus=g.world(w.p)
 g.cam.size=36
 g.aim()
 g.sync()
 g.selected=[squad]
 for size in Pref.VALUES[3]:
  Pref.values[3]=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  for kind in ["move","garrison","attack","aim","blocked","aid"]:
   var texture=g.pointers.icon(kind,size*.01)
   assert(texture.get_width()==roundi(36*size*.01))
  g.mouse=g.hud.buttons[60].get_center()
  assert(g.pointer_kind()=="")
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.position=g.mouse
  click.pressed=true
  g._input(click)
  assert(g.action==60)
  g.action=-1
  click.position=g.hud.mini_transform()*g.hud.mini_xy(w.p)
  g._input(click)
  assert(Vector2(g.focus.x,g.focus.z).distance_to(w.p)<.01)
  g.mouse=g.screen(enemy.p,1)
  enemy.seen=false
  assert(g.pointer_kind()=="move")
  enemy.seen=true
  assert(g.pointer_kind()=="attack")
  click.button_index=MOUSE_BUTTON_RIGHT
  click.position=g.mouse
  g._input(click)
  assert(squad.pursuit==enemy.id)
  g.mouse=g.screen(w.p,1.65)
  assert(g.pointer_kind()=="garrison")
  click.position=g.mouse
  g._input(click)
  assert(squad.target==w.p)
  g.selected=[]
  assert(g.pointer_kind()=="")
  g.selected=[squad]
 print("PASS six cursor images, fog, right-click orders, HUD and minimap across four scales")
 quit()
