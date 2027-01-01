extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.fog=false
 g.explore=false
 g.paused=false
 var b=g.sim
 g.audio.silent=true
 var e=b.supply
 e.stock[0]=Vector3.ONE*5000
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 for i in [0,3,4]:
  e.build(0,i)
  e.yards[0][i].progress=1
 g.strategy=10
 g.command(85)
 e.advance_research(0,30)
 assert(e.unlocked[0].has(0))
 assert(e.recruit(0,"AH").contains("airfield"))
 assert(e.recruit(0,"TH").contains("airfield"))
 g.command(45)
 assert(g.placing==16)
 assert(b.place(Vector2(-100,0),16).contains("HQ"))
 assert(b.place(Vector2(-205,-40),16).begins_with("Placed"))
 e.yards[0][5].progress=1
 e.hq_tier[0]=2
 g.inspect_site(5)
 assert(g.production_tab==4)
 g.command(33)
 g.command(34)
 assert(e.queues[0][0].k=="AH" and e.queues[0][1].k=="TH")
 assert(e.queues[0].all(func(q):return q.site==5))
 g.command(50)
 g.command(35)
 assert(g.placing==15)
 g.strategy=0
 var engineer=b.spawn(0,1,"ENG",0)
 g.selected=[engineer]
 g.command(90)
 g.command(35)
 assert(g.action==90 and g.placing==15)
 var point=Vector2(-97,0)
 assert(b.engineer_place(engineer,point,15).begins_with("Queued"))
 var sam=b.posts.back()
 assert(sam.i==10 and sam.worker==engineer.id)
 engineer.p=point
 b.work_post(engineer,7)
 var transport=b.spawn(0,1,"TH",4)
 var squad=b.spawn(0,1,"RIF",0)
 transport.p=point+Vector2(0,12)
 squad.p=transport.p
 var used=e.pop(0)
 g.selected=[transport]
 g.sync()
 g.command(36)
 for i in 65:b.think(transport,.1)
 assert(transport.cargo==squad and not b.army.has(squad) and e.pop(0)==used)
 g.sync()
 b.order([transport],Vector2(70,40))
 for i in 150:b.think(transport,.1)
 g.command(36)
 for i in 65:b.think(transport,.1)
 assert(transport.cargo==null and squad.p.distance_to(transport.p)<6 and e.pop(0)==used)
 var gunship=b.spawn(1,1,"AH",4)
 gunship.p=point+Vector2(36,0)
 b.spot()
 assert(gunship.seen)
 b.posts=[sam]
 b.fixed_step(.1)
 assert(b.rounds.size()==1 and b.rounds.back().lock==gunship)
 b.clock+=1
 b.resolve()
 assert(gunship.hp==100 and gunship.flares==1)
 var at=b.spawn(0,1,"AT",3)
 at.p=gunship.p-Vector2(13,0)
 at.cd=0
 g.sync()
 b.think(at,.1)
 assert(not b.rounds.back().has("lock") and b.rounds.back().unguided)
 b.clock+=1
 b.resolve()
 assert(gunship.hp<100 and gunship.flares==1)
 b.clock+=6
 gunship.hp=100
 b.fire(at,gunship)
 b.clock+=1
 b.resolve()
 assert(gunship.flares==1)
 transport.seen=false
 squad.seen=false
 at.seen=false
 sam.seen=false
 gunship.p=b.bases[1].p
 b.think(gunship,.1)
 assert(gunship.flares==1)
 e.yards[1][5].progress=1
 gunship.retreat=true
 for i in 185:
  b.clock+=.1
  b.think(gunship,.1)
 assert(gunship.flares==2 and gunship.hp==100 and not gunship.retreat)
 var tank=b.spawn(1,1,"LT",4)
 tank.p=at.p+Vector2(19,0)
 b.fire(at,tank)
 tank.p.y+=5
 b.clock+=1
 b.resolve()
 assert(tank.hp==100)
 gunship.p=transport.p+Vector2(15,0)
 gunship.cd=0
 b.spot()
 b.think(gunship,.1)
 assert(b.rounds.size()==1 and b.rounds.back().lock==transport and gunship.missiles==5 and gunship.mg>0)
 b.clock+=1
 b.resolve()
 assert(squad.hp<100 and transport.hp==100)
 g.sync()
 for i in 90:b.step(.05)
 g.sync()
 print("PASS aviation and SAM controls, cargo, flares, targeting and unguided AT")
 quit()
