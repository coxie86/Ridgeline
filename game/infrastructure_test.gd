extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.ocean=true
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 for s in 2:
  e.auto_train[s]=false
  e.auto_research[s]=false
  e.auto_build[s]=false
  e.stock[s]=Vector3.ONE*10000
 var home=b.bases[0].p
 assert(g.site_at(g.screen(home,5),false)==e.HQ)
 g.inspect_site(e.HQ)
 e.yards[0][1].progress=0
 g.command(-31)
 assert(e.assignments(0)==[e.HQ])
 assert(e.recruit(0,"RIF",1,false,e.HQ)=="Engineers only")
 g.hud.queue_redraw()
 await process_frame
 e.instant_train=true
 e.update(b,.1)
 assert(b.army.back().k=="ENG" and b.army.back().p.distance_to(home)<25)
 e.yards[0][1].progress=1
 print("PASS independent HQ training")
 var start=e.income(0).z
 assert(b.place(Vector2(-960,190),10).begins_with("Placed"))
 assert(e.income(0).z==start)
 e.yards[0].back().progress=1
 assert(e.income(0).z==start+1)
 assert(b.place(Vector2(-960,190),10).contains("lane"))
 print("PASS stacking plant income and spacing")
 assert(b.site_error(Vector2(-920,220),18)!="")
 var coast=Vector2(-618,220)
 assert(b.place(coast,18).begins_with("Placed"))
 var dock=e.yards[0].back()
 assert(dock.p==Vector2(-623,220))
 dock.progress=1
 g.inspect_site(dock.index)
 g.command(-21)
 assert(e.recruit(0,"LST",1,false,6).contains("queued"))
 assert(e.assignments(0)==[dock.index,6])
 e.update(b,.1)
 var ship=b.army.back()
 assert(ship.k=="LST" and b.ash.water(ship.p) and ship.p.distance_to(dock.p)<40)
 g.sync()
 print("PASS shoreline validation and independent shipyards")
 e.instant_train=false
 for s in 2:
  e.auto_build[s]=true
  e.plan(s,b)
  e.yards[s][3].progress=1
  e.plan(s,b)
  assert(e.radar[s]!=null and e.radar[s].paid)
  assert(not e.yards[s][2].paid)
 print("PASS automated radar on both sides")
 e.elapsed=120
 e.hq_tier[0]=2
 for k in ["RIF","RIF","LT","LT"]:
  assert(e.recruit(0,k).contains("queued"))
 e.queues[0][0].stalled=true
 e.expand(0,b)
 e.elapsed+=9
 e.expand(0,b)
 assert(not e.yards[0][2].paid and e.yards[0].back().kind==3)
 e.queues[0][0].stalled=false
 e.expand(0,b)
 e.elapsed+=9
 e.expand(0,b)
 assert(e.yards[0][2].paid)
 e.yards[0][2].progress=1
 e.yards[0].back().progress=1
 e.fill_idle_sites(0)
 assert(e.assignments(0)==[1,2,3,e.yards[0].back().index])
 e.queues[0].clear()
 for i in 2:e.recruit(0,"RIF",1,false,1)
 e.fill_idle_sites(0)
 assert(e.assignments(0)==[1,-1])
 print("PASS flexible and building-specific orders")
 print("PASS sustained recruitment pressure and shortage protection")
 quit()
