extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 scene.start_fog=true
 scene.start_explored=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 var h=g.hud
 var p=Vector2(-95,30)
 assert(not h.mini_rect().has_area() and not h.over_ui(h.MINI.get_center()))
 g.command(80)
 await process_frame
 await process_frame
 assert(h.buttons.has(-29))
 g.command(-29)
 assert(g.placing==17)
 e.stock[0]=Vector3.ZERO
 assert(b.place(p,17).begins_with("Placed"))
 var site=e.radar[0]
 g.sync()
 assert(site.has("invoice") and not h.mini_rect().has_area())
 e.stock[0]=Vector3.ONE*5000
 e.fund_plans(0)
 var eng=b.spawn(0,1,"ENG",0)
 eng.p=p
 e.assign(0)
 e.work(eng,20)
 g.sync()
 assert(g.radar_level==1 and h.mini_rect().has_area() and g.explore and g.fog)
 g.inspect_site(site.index)
 h.queue_redraw()
 await process_frame
 await process_frame
 assert(h.buttons.has(-30))
 e.stock[0]=Vector3.ZERO
 g.command(-30)
 assert(g.radar_level==1)
 e.stock[0]=Vector3.ONE*5000
 g.command(-30)
 assert(e.scans[0]!=null and e.radar_tier(0)==1)
 e.advance_research(0,45)
 g.sync_radar()
 assert(g.radar_level==2 and g.fog and not g.explore and g.explored.get_pixel(0,0).a==0)
 g.command(-30)
 assert(e.radar_tier(0)==2)
 e.advance_research(0,90)
 g.sync_radar()
 assert(g.radar_level==3 and not g.fog and not b.command_fog)
 var sniper=b.spawn(1,1,"SNP",0)
 sniper.cloaked=true
 g.sync()
 assert(not g.actors[sniper.id].visible and not b.selectable_enemy(sniper))
 b.spot()
 assert(b.targets_sites.has(site))
 b.damage_site(site,999)
 g.sync()
 assert(g.fog and b.command_fog and not g.explore and not h.mini_rect().has_area())
 assert(b.place(p,17).begins_with("Placed") and site.tier==1)
 print("PASS radar planning, construction, minimap, upgrade cost, shroud, fog, cloak, loss and rebuild")
 g.queue_free()
 await process_frame
 quit()
