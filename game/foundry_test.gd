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
 var pad={"kind":e.FOUNDRY,"p":b.bases[0].p+Vector2(35,0)}
 assert(b.place(pad.p,20).contains("Tier 2"))
 e.hq_tier[0]=2
 assert(b.auto_pad(0,pad))
 g.strategy=10
 g.command(80)
 g.command(-39)
 assert(g.placing==20)
 g.strategy=0
 var eng=b.spawn(0,1,"ENG",0)
 g.selected=[eng]
 g.command(90)
 g.command(-39)
 assert(g.placing==20 and g.caster==eng)
 e.stock[0]=Vector3.ZERO
 assert(b.engineer_place(eng,pad.p,20)=="Placed Foundry")
 var site=e.foundries[0]
 assert(site.has("invoice") and b.place(pad.p,20).contains("already ordered"))
 e.stock[0]=Vector3.ONE*2000
 e.fund_plans(0)
 assert(e.stock[0]==Vector3.ONE*2000-e.split(300))
 eng.p=site.p
 e.assign(0)
 assert(e.work(eng,20)==site)
 g.sync()
 g.inspect_site(site.index)
 g.strategy=10
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 e.stock[0]=Vector3(100,0,325)
 e.smelt(0,2)
 assert(e.stock[0]==Vector3(100,2,321))
 e.smelt(0,2)
 assert(e.stock[0]==Vector3(100,2.5,320))
 e.smelt(0,10)
 assert(e.stock[0]==Vector3(100,2.5,320))
 e.yards[0][0].progress=0
 e.stock[0].z=400
 e.smelt(0,10)
 assert(e.stock[0].z==400)
 e.hq_tier[1]=2
 e.stock[1]=Vector3.ONE*10000
 for i in 9:e.plan(1,b)
 assert(e.foundries[1]!=null and e.foundries[1].paid)
 print("PASS Foundry")
 quit()
