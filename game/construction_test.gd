extends SceneTree
func _initialize():
 run.call_deferred()

func click(g,p,button=MOUSE_BUTTON_LEFT):
 var e=InputEventMouseButton.new()
 e.button_index=button
 e.position=p
 e.pressed=true
 g._input(e)
 e.pressed=false
 g._input(e)

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 var eng=b.spawn(0,1,"ENG",0)
 var other=b.spawn(0,1,"ENG",1)
 var origin=Vector2(-120,-20)
 eng.p=origin-Vector2(8,0)
 e.stock[0]=Vector3.ONE*5000
 assert(b.place(origin,13).begins_with("Placed"))
 var yard=e.yards[0][3]
 yard.progress=.4
 yard.worker=other.id
 g.selected=[eng]
 g.focus=g.world(origin)
 g.cam.size=35
 g.aim()
 g.sync()
 g.mouse=g.screen(origin,1)
 assert(g.pointer_kind()=="build")
 click(g,g.mouse,MOUSE_BUTTON_RIGHT)
 assert(yard.worker==eng.id and yard.progress==.4)
 e.assign(0)
 b.think(eng,.05)
 assert(eng.moving and yard.worker==eng.id)
 eng.p=origin
 b.think(eng,.1)
 assert(yard.progress>.4)
 var saved=yard.progress
 e.stock[0]=Vector3.ZERO
 var loc=origin+Vector2(30,0)
 assert(b.place(loc,7).begins_with("Queued"))
 var post=b.posts.back()
 g.command(10)
 g.mouse=g.hud.map_xy(loc)
 g.map_order(MOUSE_BUTTON_RIGHT)
 assert(post.worker==eng.id and yard.worker==-1)
 eng.p=loc
 b.think(eng,.05)
 assert(post.progress==0 and eng.task=="Await funds")
 e.stock[0]=post.invoice
 e.fund_plans(0)
 for i in 122:b.think(eng,.05)
 assert(post.progress>=1 and post.has("wall_index") and not eng.has("build_site"))
 assert(yard.progress==saved)
 b.resume_build(eng,yard)
 b.order([eng],origin)
 assert(yard.worker==-1 and not eng.has("build_site"))
 print("PASS tactical and map construction, reassignment, funding, completion and cancellation")
 var tank=b.spawn(0,1,"HT",0)
 var enemy=b.spawn(1,1,"RIF",0)
 enemy.p=tank.p+Vector2(8,0)
 g.sync()
 b.fire(tank,enemy,true)
 assert(g.motion.flashes.back().gun=="MG" and b.pulse_hits.is_empty() and b.secondary_range(tank)==68)
 e.hq_tier=[3,3]
 e.stock[0]=Vector3.ONE*5000
 for i in [0,4]:e.yards[0][i].progress=1
 assert(e.research(0,e.RAIL).ends_with("queued"))
 e.advance_research(0,100)
 g.sync()
 b.fire(tank,enemy,true)
 assert(g.motion.flashes.back().gun=="PULSE" and b.pulse_hits.size()==2 and b.secondary_range(tank)==80)
 print("PASS heavy tank secondary switches with research")
 quit()
