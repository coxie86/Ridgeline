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
 var g=load("res://Valley.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 var rifle=b.army[0]
 var other=b.army[1]
 var close=b.army[15]
 var victim=b.army[16]
 rifle.p=Vector2(-45,5)
 close.p=rifle.p+Vector2(4,0)
 victim.p=rifle.p+Vector2(9,0)
 g.cam.size=23
 g.focus=g.world(close.p)
 g.aim()
 b.spot()
 g.selected=[rifle]
 click(g,g.screen(victim.p,1),MOUSE_BUTTON_RIGHT)
 assert(rifle.pursuit==victim.id)
 rifle.cd=0
 rifle.frag=100
 b.think(rifle,.05)
 assert(victim.hp<100 and close.hp==100)
 victim.seen=false
 b.think(rifle,.05)
 assert(rifle.pursuit==0)
 g.command(65)
 assert(rifle.hold)
 g.command(4)
 assert(not rifle.hold and rifle.target==null)
 print("PASS target priority, fog, hold and Auto")
 rifle.frag=0
 g.command(61)
 click(g,g.screen(close.p))
 assert(b.events.FRAG==1 and other.frag==30)
 b.ability(other,61,close.p)
 assert(b.events.FRAG==1)
 b.ability(rifle,62,rifle.p+Vector2(11,0))
 assert(b.smoke.is_empty())
 b.ability(rifle,62,close.p)
 assert(b.smoke.is_empty() and b.rounds.back().k=="SMOKE")
 b.clock=b.rounds.back().end
 b.resolve()
 assert(b.smoke.size()==1 and other.smoke_at==36)
 var engineer=b.army[3]
 var tank=b.spawn(0,1,"HT",4)
 tank.hp=50
 engineer.p=tank.p
 b.ability(engineer,66,tank.p)
 b.think(engineer,.05)
 assert(tank.hp>50)
 var mortar=b.army.filter(func(a):return a.side==0 and a.k=="MTR")[0]
 b.ability(mortar,63,mortar.p+Vector2(20,0))
 assert(mortar.mark!=null)
 print("PASS smoke, frag, cooldowns, repair and bombard")
 g.command(4)
 e.auto_build[0]=false
 e.auto_train[0]=false
 g.paused=false
 var old=g.focus
 g.command(10)
 g._process(.4)
 assert(g.strategy==10 and b.clock>0)
 e.stock[0]=Vector3(750,1250,500)
 g.command(40)
 var site=Vector2(-118,-10)
 click(g,g.hud.map_xy(site))
 assert(e.yards[0][0].paid and e.yards[0][0].p==site and e.stock[0].dot(Vector3.ONE)==2350)
 g.command(41)
 click(g,g.hud.map_xy(site))
 assert(g.placing==11 and e.stock[0].dot(Vector3.ONE)==2350)
 click(g,g.hud.map_xy(Vector2(-112,9)))
 assert(e.yards[0][1].paid and e.stock[0].dot(Vector3.ONE)==2100)
 g.command(20)
 g.command(43)
 click(g,g.hud.map_xy(Vector2(-108,-18)))
 assert(e.yards[0][3].paid)
 e.yards[0][0].progress=1
 e.yards[0][3].progress=1
 e.elapsed=360
 g.command(24)
 assert(e.queues[0].size()==2 and e.queues[0][1].k=="HT")
 g.command(50)
 for index in [7,8,9]:
  g.command(70+index)
  assert(g.strategy==50 and g.placing==index)
 g.command(71)
 click(g,g.hud.map_xy(Vector2(-92,6)))
 assert(b.posts.size()==1)
 e.stock[0]+=Vector3(0,250,100) # Resupply after buying the heavy tank.
 g.command(76)
 click(g,g.hud.map_xy(Vector2(-83,7)))
 assert(b.posts.size()==2)
 for post in b.posts:
  engineer.p=post.p
  for i in 121:b.work_post(engineer,.05)
 assert(b.hospitals.size()==1)
 g.command(15)
 g.command(100+b.teams[0].id)
 click(g,g.hud.map_xy(b.points[0].p))
 assert(b.priorities[b.points[0].p]==2)
 click(g,g.hud.map_xy(Vector2(-30,0)),MOUSE_BUTTON_RIGHT)
 assert(g.selected.all(func(a):return a.target!=null))
 g.command(58)
 assert(g.focus==old and not g.paused and not g.strategy)
 g._process(.1)
 assert(b.clock>0)
 print("PASS live strategy, custom buildings, orders, training, defences, hospital and priority")
 await create_timer(1.4).timeout
 quit()
