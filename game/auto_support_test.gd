extends SceneTree
func _initialize():run.call_deferred()

func click(g,id):
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=g.hud.buttons[id].get_center()
 event.pressed=true
 g._input(event)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var ai=b.response
 var e=b.supply
 assert(ai.auto_reserves and ai.auto_strikes)
 for tab in [51,52]:
  g.command(tab)
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  for id in [-61,-62,-63,-64]:assert(g.hud.buttons.has(id))
  click(g,-61)
  assert(not ai.auto_strikes and ai.auto_reserves)
  click(g,-62)
  assert(not ai.auto_reserves)
  click(g,-61)
  assert(ai.auto_strikes and not ai.auto_reserves)
  click(g,-62)
  click(g,-64)
  assert(ai.floor_index==2)
  click(g,-63)
  assert(ai.floor_index==1)
 print("PASS both panels, default settings and independent clicks")
 b.clock=100
 e.hq_tier=[2,2]
 b.posts.clear() # Isolate support decisions from starter defenses.
 var home=b.bases[0].p
 var tank=b.spawn(1,1,"HT",0)
 tank.p=home+Vector2(5,0)
 b.spot()
 b.intel.observe(b)
 ai.review(b,0)
 e.stock[0]=Vector3.ONE*5000
 var red=e.stock[1]
 click(g,-61)
 ai.support(b)
 assert(e.committed(0,"AT")==2 and b.reserves_ready==190 and b.cpu_reserves_ready==0 and e.stock[1]==red)
 print("PASS blue reserves respond to an HQ threat independently")
 var scout=b.spawn(0,1,"SNP",0)
 scout.p=Vector2(-65,0)
 for j in 3:b.spawn(1,1,"RIF",0).p=Vector2(j*2,0)
 b.spot()
 var cost=b.strikes.SPECS[2].cost
 e.stock[0]=cost+Vector3.ONE*60
 click(g,-62)
 b.clock+=6
 ai.support(b)
 assert(b.strikes.active==null)
 click(g,-61)
 click(g,-64)
 b.clock+=6
 ai.support(b)
 assert(b.strikes.active==null)
 click(g,-63)
 ai.targeting=2
 b.clock+=6
 ai.support(b)
 assert(b.strikes.active==null)
 ai.targeting=-1
 b.clock+=6
 ai.support(b)
 assert(b.strikes.active.kind==2 and e.stock[0]==Vector3.ONE*60 and b.cpu_strikes.active==null)
 print("PASS strike switch, savings threshold, targeting and exact payment")
 click(g,-61)
 b.clock+=200
 b.strikes.update(b)
 e.stock[0]=Vector3.ONE*5000
 assert(not ai.auto_strikes and not ai.auto_reserves)
 assert(b.strikes.request(b,2,Vector2.ZERO,Vector2.RIGHT,false)=="")
 assert(b.call_reserves(1,1) is Array)
 print("PASS both manual orders still work with automation disabled")
 quit()
