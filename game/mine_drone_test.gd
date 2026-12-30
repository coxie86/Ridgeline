extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 var u=b.spawn(0,1,"DRN",0)
 var p=Vector2(-30,0)
 u.p=p-Vector2(50,0)
 g.selected=[u]
 var action=b.MINE_ACTION
 g.command(action)
 assert(g.action!=action and b.ability(u,action,p).contains("unlock"))
 b.supply.hq_tier=[3,3]
 assert(b.ability(u,action,Vector2(0,13)).contains("ground"))
 g.command(action)
 assert(g.action==action)
 g.focus=g.world(p)
 g.aim()
 g.sync()
 await process_frame
 await process_frame
 assert(g.hud.buttons.has(action))
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.position=g.screen(p,0)
 click.pressed=true
 g._input(click)
 assert(b.mine_count(0)==0 and u.mission.far==3)
 u.p=u.mission.p-Vector2(3.1,0)
 b.think_unit(u,.01)
 assert(b.mine_count(0)==0)
 u.p=u.mission.p-Vector2(3,0)
 b.think_unit(u,.05)
 assert(b.mine_count(0)==1 and b.ability(u,163,p).contains("ready"))
 var r=b.drones.front()
 p=r.goal
 b.update_drones(2)
 assert(r.mine=="armed" and not r.active)
 var friend=b.spawn(0,1,"RIF",0)
 friend.p=p
 var air=b.spawn(1,1,"AH",0)
 air.p=p
 var ship=b.spawn(1,1,"LT",0)
 ship.naval=true
 ship.p=p
 var foe=b.spawn(1,1,"RIF",1)
 foe.p=p+Vector2(19,0)
 b.update_drones(.05)
 assert(r.mine=="armed")
 foe.p=p+Vector2(17,0)
 b.update_drones(.05)
 assert(r.mine=="pursuit" and r.drone_id==foe.id)
 foe.p+=Vector2(3,3)
 b.update_drones(.05)
 assert(r.goal==foe.p and r.p!=p)
 b.update_drones(1)
 assert(foe.hp<20 and friend.hp==100 and air.hp==100 and ship.hp==100 and b.mine_count(0)==0)
 b.army.erase(ship)
 print("PASS unlock, HUD placement, cooldown, exclusions, pursuit and infantry damage")
 u.p=p-Vector2(20,0)
 var cpu=b.spawn(1,1,"DRN",0)
 cpu.p=p+Vector2(2,0)
 friend.p=p+Vector2(15,0)
 b.ability(cpu,action,p)
 b.update_drones(2)
 g.fog=false
 g.sync()
 assert(not g.drone_nodes[0].visible)
 b.update_drones(.05)
 g.sync()
 assert(g.drone_nodes[0].visible)
 b.army.erase(friend)
 b.update_drones(.05)
 assert(b.drones.is_empty())
 var tank=b.spawn(0,1,"HT",2)
 tank.p=p
 tank.shield=true
 tank.charge=60
 b.clock+=46
 b.ability(cpu,action,p)
 b.update_drones(2)
 b.update_drones(.05)
 b.update_drones(.05)
 assert(tank.charge==0 and tank.hp<100 and tank.hp>60 and b.drones.is_empty())
 print("PASS cloak even without fog, reveal, target loss and shield damage")
 cpu.p=p+Vector2(30,0)
 for i in b.MINE_LIMIT:
  var operator=b.spawn(0,1,"DRN",1)
  operator.p=p
  assert(b.ability(operator,action,p).contains("dispatched"))
 assert(b.ability(u,action,p).contains("limit"))
 assert(b.mine_count(1)==0)
 b.update_drones(.05)
 b.clock+=86400
 b.update_drones(.05)
 assert(b.mine_count(0)==b.MINE_LIMIT and b.drones[0].mine=="armed")
 foe.hp=100
 foe.p=p
 b.update_drones(.05)
 assert(b.drones[0].mine=="pursuit")
 print("PASS team cap, indefinite dormancy and approach")
 g.queue_free()
 await process_frame
 quit()
