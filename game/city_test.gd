extends SceneTree
func _initialize():run.call_deferred()
func run():
 var setup=load("res://setup.gd").new()
 setup.action(23)
 setup.free()
 var scene=load("res://valley.gd")
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 g.fog=false
 g.explore=false
 var b=g.sim
 assert(b.city and b.extent==Vector2(1000,1000))
 assert(b.walls.size()==12 and b.points.size()==5 and b.supply.depots.size()==14)
 assert(b.ash.structures.size()>1000 and b.ash.trees.size()>7500)
 print("Riverbend accessible entrances ",b.ash.entrances.size()," of ",b.ash.structures.size())
 assert(b.ash.entrances.size()>1000)
 assert(b.surface(Vector2(-794,-830))>6 and b.surface(Vector2(853,410))< -12)
 assert(not b.passable(Vector2(853,410)) and not b.passable(Vector2(669,-615)))
 var scout=b.spawn(0,1,"RIF",0)
 scout.p=Vector2(-794,-830)
 g.sync()
 assert(absf(g.actors[scout.id].position.y-b.surface(scout.p))<.01)
 for a in b.points+b.supply.depots+b.walls+b.bases:
  assert(b.passable(a.p))
  assert(g.hud.mini_world(g.hud.mini_xy(a.p)).distance_to(a.p)<.01)
  assert(g.hud.map_point(g.hud.map_xy(a.p)).distance_to(a.p)<.01)
 var w=b.walls[5]
 var center=w.p+Vector2(0,-16)
 g.focus=g.world(center)
 g.cam.size=140
 g.aim()
 var heli=b.spawn(0,1,"TH",4)
 var squad=b.spawn(0,1,"RIF",0)
 heli.p=center+Vector2(112,0)
 squad.p=heli.p
 heli.altitude=b.Air.LANDED
 assert(b.Air.cargo_action(b,heli,squad).begins_with("Boarded"))
 g.selected=[heli]
 g.sync()
 var cursor=g.screen(center,w.roof)
 var order=g.order_at(cursor)
 assert(order[0]=="drop" and order[1]==5)
 print(b.drop_order(heli,5))
 for i in 340:
  b.clock+=.05
  b.think(heli,.05)
  if heli.cargo==null:break
 assert(heli.cargo==null and b.on_roof(squad) and not b.roof_free(5))
 g.sync()
 assert(g.actors[squad.id].position.y>w.roof)
 g.selected=[squad]
 g.command(96)
 assert(b.inside(squad) and not b.on_roof(squad))
 b.order([squad],w.p+Vector2(0,8))
 assert(not b.inside(squad))
 squad.p=w.p+Vector2(0,8)
 assert(g.order_at(cursor)[0]=="garrison")
 b.order([squad],w.p)
 for i in 100:b.think(squad,.05)
 assert(b.in_tower(squad))
 g.command(96)
 assert(b.on_roof(squad))
 for i in 20:b.step(.05)
 assert(b.on_roof(squad))
 g.sync()
 w.hp=0
 assert(not b.on_roof(squad) and not b.roof_free(5))
 var lot=b.ash.blocks.values()[0][0]
 var center3=lot[0].get_center()
 g.focus=center3
 g.cam.size=46
 g.aim()
 g.selected=[scout]
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_RIGHT
 click.pressed=true
 click.position=g.cam.unproject_position(center3)
 var result=g.order_at(click.position)
 assert(result[0]=="garrison" and result[1].has("district"))
 g._input(click)
 assert(scout.wall>=12 and scout.target==result[1].p)
 scout.p=scout.target
 b.think(scout,.05)
 g.sync()
 assert(b.inside(scout) and b.position_bonus(scout)==2)
 print("PASS ordinary district building selection and garrison")
 print("PASS Riverbend, map transforms, rooftop drop, occupancy, street access and destruction")
 quit()
