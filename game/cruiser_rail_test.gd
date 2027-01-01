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
 g.audio.silent=true
 var b=g.sim
 var e=b.supply
 e.yards[0][4].progress=1
 e.stock[0]=Vector3.ONE*5000
 assert(e.recruit(0,"CRS").contains("Tier 2"))
 e.hq_tier[0]=2
 assert(e.recruit(0,"CRS").contains("queued"))
 assert(e.research(0,e.NAVAL_RAIL).contains("Tier 3"))
 var ship=b.spawn(0,1,"CRS",0)
 var foe=b.spawn(1,1,"CRS",0)
 ship.p=Vector2(-120,0)
 foe.p=Vector2(120,0)
 g.sync()
 assert(not ship.rail and not g.actors[ship.id].has_meta("rail"))
 check_range(b,ship,foe,420)
 b.Navy.barrage(b,ship,foe.p)
 assert(b.rounds.size()==3 and b.rounds[0].k=="ART")
 var duration=b.rounds[0].flight
 e.hq_tier[0]=3
 g.strategy=10
 g.inspect_site(4)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 var id=g.hud.RESEARCH_IDS[e.NAVAL_RAIL]
 assert(g.hud.buttons.has(id))
 var before=e.stock[0]
 g.command(id)
 e.advance_research(0,100)
 g.sync()
 assert(g.actors[ship.id].has_meta("rail"))
 assert(ship.rail and ship.stats.damage==76 and ship.stats.range==460)
 assert(not foe.rail and foe.stats.damage==53)
 assert(e.stock[0]==before-e.split(1400,"tech"))
 assert(e.research(0,e.NAVAL_RAIL)=="Already equipped")
 assert(b.spawn(0,1,"CRS",0).rail and not b.spawn(0,1,"HT",4).rail)
 assert(b.rounds[0].k=="ART" and b.rounds[0].power==53)
 b.rounds.clear()
 check_range(b,ship,foe,460)
 ship.cd=0
 assert(b.ability(ship,63,foe.p)=="Broadside ordered")
 b.Navy.update(b,ship,.05)
 assert(b.rounds.size()==3 and ship.cd==8)
 for r in b.rounds:
  assert(r.k=="RAIL" and r.flight<duration and r.lift==0 and r.radius==3.5 and r.power==76)
  assert(is_equal_approx(r.origin.y,2.26))
 g.strategy=0
 g.fog=false
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 b.ground_impact(b.rounds[1])
 assert(foe.hp<60)
 foe.moving=true
 foe.dir=Vector2.DOWN
 foe.sail_speed=10
 assert(b.lead_point(ship,foe,"RAIL").y<b.lead_point(ship,foe,"ART").y)
 var land=load("res://battle.gd").new(false,0).supply
 assert(land.tech_count()==e.TECH.size() and land.research(0,e.NAVAL_RAIL).contains("naval"))
 print("PASS cruiser tier, Armory, visuals, fleet upgrade, salvo, penetration, lead and land map exclusion")
 quit()

func check_range(b,ship,foe,reach):
 var saved=foe.p
 foe.seen=true
 ship.cd=0
 foe.p=ship.p+Vector2(reach+1,0)
 assert(b.ability(ship,63,foe.p).contains("%d m"%reach))
 b.Navy.update(b,ship,.05)
 assert(b.rounds.is_empty())
 foe.p.x-=1
 assert(b.ability(ship,63,foe.p)=="Broadside ordered")
 ship.erase("salvo")
 b.Navy.update(b,ship,.05)
 assert(b.rounds.size()==3 and b.rounds[0].power==ship.stats.damage)
 b.rounds.clear()
 foe.p=saved
