extends SceneTree

const Pref=preload("res://preferences.gd")
func _initialize():run.call_deferred()

func run():
 var menu=load("res://menu.gd").new()
 root.add_child(menu)
 assert(not Pref.dev)
 menu.choose(30)
 for id in [31,32,33]:menu.choose(id)
 await process_frame
 await process_frame
 assert(menu.buttons.has(34))
 menu.queue_free()
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=1
 scene.hq_only=true
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.paused=false
 var b=g.sim
 var e=b.supply
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.auto_research=[false,false]
 e.stock=[Vector3.ZERO,Vector3.ZERO]
 assert(e.afford(0,Vector3.ONE) and not e.afford(1,Vector3.ONE))
 for i in [0,1]:
  e.build(0,i)
  e.build(1,i)
 var post=b.post_data(Vector2.ZERO,0,6)
 b.posts.append(post)
 var n=b.hospitals.size()
 g._process(.051)
 assert(b.hospitals.size()==n+1 and post.progress==1)
 assert(e.ready_site(0,1) and not e.ready_site(1,1))
 e.recruit(0,"RIF")
 g._process(.051)
 assert(e.produced[0]==1 and b.hospitals.size()==n+1)
 g.diagnostics.last-=2100000
 g._process(.051)
 var marker=InputEventKey.new()
 marker.keycode=KEY_F8
 marker.pressed=true
 g._input(marker)
 var path=g.diagnostics.file.get_path()
 g.free()
 var events=[]
 for line in FileAccess.get_file_as_string(path).strip_edges().split("\n"):
  var row=JSON.parse_string(line)
  if row.event=="stats" and not events.has("stats"):
   assert(row.steps==2 and row.syncs==2 and row.phase_total_ms.has("unit_ai_and_motion"))
  events.append(row.event)
 for key in ["start","spawn","marker","stats","end"]:assert(events.has(key))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 var m=load("res://menu.gd").new()
 root.add_child(m)
 m.choose(30)
 m.free()
 assert(not Pref.dev and not Pref.cheats.has(true))
 print("PASS dev toggles, economy, production, hospital, JSONL and marker")
 quit()
