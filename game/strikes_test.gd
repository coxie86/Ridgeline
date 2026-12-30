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
 e.hq_tier=[3,3]
 var ops=b.strikes
 g.fog=true
 var center=Vector2(-75,0)
 var spotter=b.spawn(0,1,"SNP",1)
 var enemy=b.spawn(1,1,"HT",4)
 spotter.p=center-Vector2(15,0)
 enemy.p=center
 g.sync()
 e.stock[0]=Vector3.ZERO
 assert(ops.request(b,0,center).contains("Insufficient") and ops.active==null)
 var funds=Vector3.ONE*3000
 e.stock[0]=funds
 g.command(52)
 g.command(45)
 g.mouse=g.hud.map_xy(Vector2(160,35))
 g.map_order(MOUSE_BUTTON_LEFT)
 assert(ops.active==null and e.stock[0]==funds)
 g.mouse=g.hud.map_xy(center)
 g.map_order(MOUSE_BUTTON_LEFT)
 assert(ops.active.kind==0 and e.stock[0]==funds-ops.SPECS[0].cost)
 var paid=e.stock[0]
 assert(ops.request(b,1,center).contains("60s") and paid==e.stock[0])
 b.clock=3.95
 ops.update(b)
 assert(enemy.hp==100)
 b.clock=4
 ops.update(b)
 assert(enemy.hp==0 and b.scars.size()==1)
 ops.update(b)
 assert(b.scars.size()==1 and ops.wait_time(b,0)==236)
 print("PASS strategy targeting, visibility, resources, shared lock, delayed laser and single payment")
 b.clock=60
 ops.update(b)
 assert(ops.wait_time(b,0)==180 and ops.wait_time(b,1)==0)
 g.command(46)
 g.map_order(MOUSE_BUTTON_LEFT)
 g.map_order(MOUSE_BUTTON_RIGHT)
 assert(g.strike_choice==-1 and e.stock[0]==paid)
 g.command(46)
 g.map_order(MOUSE_BUTTON_LEFT)
 g.mouse=g.hud.map_xy(center+Vector2(0,22))
 g.map_order(MOUSE_BUTTON_LEFT)
 assert(ops.active.dir.is_equal_approx(Vector2.DOWN) and ops.active.hits.size()==43)
 g.sync()
 assert(g.strike_jet!=null)
 var target=b.spawn(1,1,"RIF",0)
 target.p=center+Vector2(0,12)
 b.clock=66
 ops.update(b)
 assert(target.hp<100 and b.scars.size()==31 and ops.wait_time(b,1)==174)
 b.clock=120
 ops.update(b)
 g.sync()
 assert(g.strike_jet==null)
 print("PASS cancel, directed strafe and bomb run, aircraft cleanup")
 g.command(47)
 g.mouse=g.hud.map_xy(center)
 g.map_order(MOUSE_BUTTON_LEFT)
 assert(ops.active.hits.size()==24 and ops.wait_time(b,2)==150)
 b.clock=124
 ops.update(b)
 assert(b.scars.size()==33)
 b.clock=137
 ops.update(b)
 assert(b.scars.size()==55 and ops.active==null)
 assert(e.stock[0]==funds-ops.SPECS[0].cost-ops.SPECS[1].cost-ops.SPECS[2].cost)
 print("PASS staggered barrage and cooldowns")
 b.clock=300
 e.stock[1]=funds
 assert(ops.request(b,1,center,Vector2.RIGHT,false)=="")
 assert(b.cpu_strikes.request(b,1,center+Vector2(20,0),Vector2.LEFT,false)=="")
 g.sync()
 assert(g.strike_jet!=null and g.cpu_strike_jet!=null and g.strike_jet!=g.cpu_strike_jet)
 for mode in [0,52]:
  g.strategy=mode
  g.hud.queue_redraw()
  await process_frame
  await process_frame
 b.clock+=10
 ops.update(b)
 b.cpu_strikes.update(b)
 g.sync()
 assert(g.strike_jet==null and g.cpu_strike_jet==null)
 print("PASS simultaneous aircraft runs, strategic and tactical warnings, cleanup")
 quit()
