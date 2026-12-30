extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 e.auto_build[0]=false
 e.auto_train=[false,false]
 e.auto_research=[false,false]
 e.auto_hq=[false,false]
 var pad={"kind":e.FACTORY,"p":b.bases[0].p+Vector2(35,0)}
 for tier in [1,2]:
  e.hq_tier[0]=tier
  for k in ["UGV","HKD"]:assert(e.recruit(0,k).contains("Tier 3"))
  assert(b.place(pad.p,19).contains("Tier 3"))
  assert(e.factories[0]==null)
 e.hq_tier[0]=3
 assert(b.auto_pad(0,pad))
 g.strategy=10
 g.command(80)
 g.command(-38)
 assert(g.placing==19)
 g.placing=-1
 g.strategy=0
 var eng=b.spawn(0,1,"ENG",0)
 g.selected=[eng]
 g.command(90)
 g.command(-38)
 assert(g.placing==19 and g.caster==eng)
 e.stock[0]=Vector3.ZERO
 assert(b.engineer_place(eng,pad.p,19).begins_with("Placed"))
 var site=e.factories[0]
 assert(site.has("invoice") and e.factory_status(0)=="Awaiting funds")
 assert(b.place(pad.p,19).contains("already ordered"))
 e.stock[0]=Vector3.ONE*2000
 e.fund_plans(0)
 assert(e.stock[0]==Vector3.ONE*2000-e.split(e.FACTORY_PRICE))
 eng.p=site.p
 e.assign(0)
 assert(e.work(eng,20)==site and e.online(0,e.FACTORY)==1)
 g.sync()
 g.inspect_site(site.index)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.production_tab==7 and g.facility==site.index)
 assert(e.recruit(0,"DRN",0,false,site.index).contains("compatible"))
 assert(e.recruit(0,"DRN",0,false,1).contains("queued"))
 e.hq_tier[1]=3
 e.stock[1]=Vector3.ONE*10000
 for i in 9:e.plan(1,b)
 assert(e.factories[1]!=null and e.factories[1].paid)
 assert(e.autonomous==["UGV","HKD"])
 assert(e.recruit(0,"UGV",0,false,1).contains("compatible"))
 assert(e.recruit(0,"HKD",0,false,1).contains("compatible"))
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(-400) and g.hud.buttons.has(-401))
 g.command(-400)
 assert(e.assignments(0)==[1,site.index])
 e.yards[0][0].progress=0
 assert(e.assignments(0)==[-1,-1])
 e.yards[0][0].progress=1
 assert(e.cancel(0,site.index).contains("refunded"))
 g.command(-400)
 g.command(-401)
 e.update(b,18)
 e.update(b,26)
 var ground=b.army.filter(func(u):return u.k=="UGV")[0]
 var hunter=b.army.filter(func(u):return u.k=="HKD")[0]
 assert(ground.home==site.p and hunter.p==site.p and hunter.air and not ground.air)
 assert(e.committed(0,"DRN")==1)
 print("PASS placement, funding, manual production, power, refund and independent Barracks")
 e.factories[1].progress=1
 e.auto_train[1]=true
 for i in 2:
  e.plan(1,b)
  assert(e.queues[1].any(func(q):return q.auto and q.site==e.factories[1].index))
  e.update(b,30)
 assert(e.committed(1,"UGV")>0 and e.committed(1,"HKD")>0)
 e.auto_train[1]=false
 e.auto_build[1]=false
 g.facility=-1
 g.construction=false
 g.placing=-1
 g.action=-1
 g.fog=false
 g.focus=Vector3(-80,0,0)
 g.aim()
 ground.p=Vector2(-90,0)
 hunter.p=Vector2(-90,5)
 var victim=b.spawn(1,1,"RIF",0)
 victim.p=Vector2(-81,2)
 victim.seen=true
 hunter.cd=0
 ground.cd=0
 g.sync()
 assert(g.actors[ground.id].has_node("Turret/Barrel/Slide/Muzzle"))
 assert(g.actors[hunter.id].has_node("Fan1") and g.actors[hunter.id].has_node("Fan-1"))
 for unit in [ground,hunter]:
  g.selected=[unit]
  unit.target=unit.p
  unit.hold=true
  var hp=victim.hp
  for i in 10:
   b.think(unit,.05)
   g.sync()
   if victim.hp<hp:break
  assert(victim.hp<hp)
  g.hud.queue_redraw()
  await process_frame
  await process_frame
 hunter.hp=30
 hunter.hold=false
 for i in 600:
  b.think(hunter,.05)
  if hunter.hp==100:break
 assert(hunter.hp==100 and not hunter.retreat and hunter.p.distance_to(site.p)<2)
 for i in 100:
  b.step(.05)
  if i%5==0:g.sync()
 assert(e.unit_limit("UGV")==8 and e.unit_limit("HKD")==4)
 print("PASS CPU production, drone models, turret and airborne fire, repair and redeployment")
 quit()
