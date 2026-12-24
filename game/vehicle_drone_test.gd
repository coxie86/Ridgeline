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
 var team=b.spawn(0,1,"DRN",2)
 var tank=b.spawn(1,1,"HT",0)
 var foe=b.spawn(1,1,"RIF",0)
 team.p=Vector2(-65,0)
 tank.p=Vector2(15,0)
 foe.p=tank.p+Vector2(0,8)
 tank.seen=true
 foe.seen=true
 g.selected=[team]
 g.focus=g.world(tank.p)
 g.cam.size=25
 g.aim()
 g.sync()
 var pos=g.unit_screen(tank)
 for action in [162,60,-1]:
  b.clock+=46
  if action>=0:g.command(action)
  click(g,pos,MOUSE_BUTTON_RIGHT if action<0 else MOUSE_BUTTON_LEFT)
  assert(b.drones.size()==1 and b.drones.front().drone_id==tank.id)
  assert(not b.focus_fire([team],foe).ok)
  assert(b.ability(team,163,foe.p).contains("ready in"))
  tank.p.y+=3
  b.update_drones(.5)
  assert(b.drones.front().goal==tank.p)
  tank.p.y-=3
  b.update_drones(2)
  assert(tank.hp<50 and tank.hp>0 and foe.hp==100)
  tank.hp=100
 print("PASS Strike, Target and right click select a guided vehicle strike with shared cooldown")
 b.clock+=46
 assert(b.focus_fire([team],foe).ok and b.drones.front().k=="FRAG")
 b.update_drones(3)
 assert(foe.hp<50 and tank.hp==100)
 b.clock+=46
 tank.p=Vector2(125,0)
 assert(b.focus_fire([team],tank).ok and team.mission.drone_id==tank.id)
 tank.seen=false
 b.think_unit(team,.05)
 assert(not team.has("mission") and b.drones.is_empty())
 tank.seen=true
 tank.p=Vector2(10,0)
 tank.shield=true
 tank.charge=60
 foe.seen=false
 b.auto_launch(team,tank.p)
 assert(b.drones.front().drone_id==tank.id)
 b.update_drones(3)
 assert(tank.charge<60 and tank.hp>90)
 b.clock+=46
 assert(b.focus_fire([team],tank).ok)
 tank.seen=false
 var before=tank.hp
 b.update_drones(3)
 assert(tank.hp==before)
 var heli=b.spawn(1,1,"AH",0)
 heli.seen=true
 b.clock+=46
 assert(not b.focus_fire([team],heli).ok)
 print("PASS infantry selection, lost contact, shield, automated launch and aircraft exclusion")
 g.queue_free()
 await process_frame
 quit()
