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
 g.fog=false
 g.paused=false
 g.focus=Vector3.ZERO
 g.aim()
 var b=g.sim
 var shell={"p":Vector2.ZERO,"radius":6.0,"k":"ART","side":0,"power":30,"source":null,"napalm":true}
 b.ground_impact(shell)
 assert(b.scars.is_empty() and not b.ash.shelter.has(Vector2.ZERO) and b.fires.is_empty())
 assert(g.sprays.size()==1 and g.effects.is_empty())
 assert(g.audio.pool.any(func(v):return v.stream==g.audio.samples.splash))
 b.clock+=.35
 g.hud.queue_redraw()
 await process_frame
 shell.p=Vector2(-950,150)
 b.ground_impact(shell)
 assert(b.scars==[shell.p] and b.ash.shelter.has(shell.p) and b.fires.size()==1)
 var valley=load("res://battle.gd").new(false,0)
 assert(valley.open_water(Vector2(0,25)) and not valley.open_water(Vector2.ZERO))
 print("PASS water spray and sound, no underwater cover, scars or fires, land and bridge controls")
 var ships=[]
 for kind in b.Navy.TYPES:
  var u=b.spawn(0,1,kind,0)
  ships.append(u)
 g.sync()
 for u in ships:u.hp=0
 b.step(.05)
 g.sync()
 assert(g.visible_remains.size()==4 and g.damage.wrecks.is_empty())
 for u in ships:assert(not b.army.has(u) and not g.actors.has(u.id))
 b.clock+=4
 g.sync()
 for hull in g.visible_remains:
  assert(hull.position.y<0 and absf(hull.rotation.x)>.1 and not hull.has_node("Wake"))
 b.clock+=10
 g.sync()
 for hull in g.visible_remains:
  assert(hull.position.y<=-10)
  var shadow=hull.get_node("Submerged")
  assert(shadow.global_position.y<.03 and shadow.global_position.y>0 and shadow.material_override.get_shader_parameter("opacity")==1.0)
 b.clock=b.remains.front().time+b.REMAINS_AGE-2
 g.sync()
 for hull in g.visible_remains:assert(hull.get_node("Submerged").material_override.get_shader_parameter("opacity")<.5)
 assert(g.sprays.is_empty())
 b.clock+=3
 g.sync()
 assert(g.visible_remains.is_empty() and b.remains.is_empty())
 print("PASS all ship losses leave play, list, settle and retire on vehicle schedule")
 b.casualty(Vector2.ZERO,0,0,"DDG")
 g.details()
 for i in b.REMAINS_LIMIT:b.casualty(Vector2(-700,i),0,0)
 g.details()
 assert(g.visible_remains.size()==b.REMAINS_LIMIT)
 assert(not g.visible_remains.any(func(n):return n.has_meta("ship")))
 print("PASS mixed casualties retire the oldest ship at the shared limit")
 quit()
