extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 for s in 2:
  var b=g.sim if s==0 else load("res://battle.gd").new(false,0)
  b.posts.clear()
  var e=b.supply
  var ai=b.response
  var north=b.points[0]
  var south=b.points[2]
  north.owner=s
  south.owner=s
  var guard=b.spawn(s,2,"RIF",0)
  guard.p=south.p
  var defender=b.spawn(s,0,"RIF",0)
  defender.p=north.p
  var threat=b.spawn(1-s,0,"HT",4)
  threat.p=north.p+Vector2(18,0)
  var spare=b.spawn(s,1,"AT",3)
  spare.p=Vector2((2*s-1)*160,0)
  var manual=b.spawn(s,1,"AT",3)
  manual.p=Vector2(-10,-30)
  b.order([manual],Vector2(45,0))
  b.spot()
  b.intel.observe(b)
  north.owner=-1
  ai.review(b,s)
  assert(not spare.has("relief") and ai.requests[s].is_empty())
  north.owner=s
  ai.review(b,s)
  assert(spare.has("relief") and spare.relief.p==north.p)
  assert(guard.guard_site==south.p and not manual.has("relief"))
  b.think(spare,.05)
  assert(spare.goal==north.p and spare.moving)
  var backup=b.spawn(s,1,"AT",3)
  backup.p=Vector2(14,0)
  ai.review(b,s)
  assert(not backup.has("relief") and ai.requests[s].is_empty())
  b.order([spare],Vector2(-40,0))
  assert(not spare.has("relief"))
  backup.incoming=1
  ai.review(b,s)
  assert(ai.requests[s].k=="AT" and not backup.has("relief"))
  print("PASS guard, counter selection, inbound limit and overrides ",s)
  for k in ["ENG","ENG","RIF"]:b.spawn(s,1,k,0)
  e.auto_build[s]=false
  e.stock[s]=Vector3.ONE*2000
  e.auto_train[s]=false
  e.plan(s,b)
  assert(e.queues[s].is_empty())
  e.auto_train[s]=true
  e.plan(s,b)
  assert(e.queues[s][0].k=="AT" and e.queues[s][0].lane==0)
  assert(ai.training(b,s)==null)
  b.clock=26
  assert(ai.counter(b,s,{"armour":"LT"})=="")
  e.hq_tier[s]=2
  assert(ai.counter(b,s,{"armour":"LT"})=="LT")
  e.yards[s][3].paid=true
  e.yards[s][3].progress=1
  e.vehicle_turn[s]=1
  e.plan(s,b)
  assert(e.queues[s].back().k=="LT" and e.queues[s].back().has("response_task"))
  print("PASS adaptive recruitment and cooldown ",s)
  b.clock=41
  threat.p=Vector2(170,135)
  b.spot()
  b.intel.observe(b)
  ai.review(b,s)
  assert(ai.requests[s].is_empty())
 g.command(59)
 for id in [-73,-74,-75,-76,-73]:
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  assert(g.hud.buttons.has(id))
  g.command(id)
 assert(not g.sim.response.enabled[0] and not g.sim.response.adaptive[0] and not g.hud.show_reports)
 print("PASS independent command settings")
 quit()
