extends SceneTree
func _initialize():run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 AudioServer.set_bus_mute(0,false)
 g.paused=false
 var a=g.audio
 assert(a.samples.size()==30 and a.motion.size()==8)
 var b=g.sim
 for k in b.supply.TYPES:
  var u=b.spawn(0,1,k,0)
  u.moving=true
  u.p=Vector2(g.focus.x,g.focus.z)+Vector2(2,0)
  assert(a.motion.has(a.family(u)))
 a.update(g,.1)
 for v in a.motion.values():assert(v.playing)
 assert(a.pan_at(g,Vector2(g.focus.x+8,0)).x>a.pan_at(g,Vector2(g.focus.x-8,0)).x)
 var mortar=b.army[6]
 b.launch(mortar,mortar.p+Vector2(20,0),"MTR",20)
 assert(a.pool.any(func(p):return p.playing and p.stream==a.samples.MTR))
 for u in b.army:
  u.side=1
  u.seen=false
 g.fog=true
 for i in 10:a.update(g,.1)
 assert(a.motion.values().all(func(v):return not v.playing))
 g.paused=true
 a.update(g,.1)
 assert(a.pool.all(func(v):return not v.playing))
 print("PASS sound bank, all recruitable movement types, stereo, launches, fog and pause")
 quit()
