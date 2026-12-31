extends SceneTree
const Battle=preload("res://battle.gd")
var failures=0
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func click(g,pos,down):
 var e=InputEventMouseButton.new()
 e.position=pos
 e.button_index=MOUSE_BUTTON_RIGHT
 e.pressed=down
 g._input(e)
func tick(b,u,count):
 for i in count:
  b.clock+=.05
  b.think(u,.05)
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
 var b=g.sim
 var mg=b.spawn(0,1,"MG",0)
 mg.p=Vector2(-125,28)
 g.selected=[mg]
 var dest=Vector2(-96,28)
 g.focus=g.world(dest)
 g.yaw=1.24
 g.aim()
 var p=g.screen(dest)
 var end=g.screen(dest+Vector2(0,18))
 check(g.order_at(p)[0]=="move","open ground")
 click(g,p,true)
 var motion=InputEventMouseMotion.new()
 motion.button_mask=MOUSE_BUTTON_MASK_RIGHT
 motion.position=end
 g._input(motion)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 check(mg.target==null and g.facing_press_group.size()==1,"preview pending while held")
 click(g,end,false)
 check(mg.target!=null and mg.target.distance_to(dest)<.01 and mg.get("arrival_dir",Vector2.ZERO).dot(Vector2.DOWN)>.999,"rotated camera, press anchors destination")
 tick(b,mg,10)
 check(mg.mark==null and not mg.deployed and mg.moving,"MG travels before setup")
 for i in 300:
  if mg.hold:break
  tick(b,mg,1)
 check(mg.p.distance_to(dest)<.31 and mg.hold and not mg.deployed,"arrival starts timed setup")
 tick(b,mg,50)
 check(mg.deployed and mg.dir.dot(Vector2.DOWN)>.999 and mg.mark!=null,"MG deployed facing drag")
 var rear=b.spawn(1,1,"RIF",0)
 rear.p=mg.p-Vector2(0,30)
 rear.seen=true
 mg.cd=0
 tick(b,mg,6)
 check(rear.hp==100,"rear excluded from overwatch")
 rear.p=mg.p+Vector2(0,30)
 tick(b,mg,10)
 check(rear.hp<100,"front engaged")
 rear.seen=false
 var next=g.screen(dest+Vector2(-12,0))
 var clicked_ground=g.ground(next)
 click(g,next,true)
 click(g,next+Vector2(3,2),false)
 check(not mg.has("arrival_dir") and mg.mark==null and not mg.hold and mg.target.distance_to(clicked_ground)<.01,"short click replaces facing")
 tick(b,mg,1)
 check(not mg.deployed and mg.pack>0,"deployed MG packs before moving")
 var last=mg.target
 click(g,p,true)
 var esc=InputEventKey.new()
 esc.keycode=KEY_ESCAPE
 esc.pressed=true
 g._input(esc)
 click(g,end,false)
 check(mg.target==last and g.selected.has(mg),"escape cancels without deselecting")
 click(g,p,true)
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 click(g,end,false)
 check(mg.target==last and g.facing_press_group.is_empty(),"focus loss cancels")
 g.command(15)
 var map_pos=g.hud.map_xy(dest)
 click(g,map_pos,true)
 click(g,map_pos+Vector2(-42,0),false)
 check(mg.get("arrival_dir",Vector2.ZERO).dot(Vector2.LEFT)>.999,"strategy map drag")
 g.command(58)
 b=Battle.new(false,0,true)
 var a=b.spawn(0,1,"RIF",0)
 var c=b.spawn(0,1,"MG",1)
 b.order_facing([a,c],dest,Vector2.LEFT)
 check(a.target.distance_to(c.target)>3 and a.arrival_dir==c.arrival_dir,"formation slots")
 b.order([a,c],null)
 check(not a.has("arrival_dir") and not c.has("arrival_dir"),"auto clears queued facing")
 for k in ["RIF","MG","MTR","ART","HT","UGV","HKD","AH","TH"]:
  b=Battle.new(false,0,true)
  var u=b.spawn(0,1,k,0)
  u.p=dest-Vector2(12,0)
  b.order_facing([u],dest,Vector2.UP)
  tick(b,u,360)
  check(u.p.distance_to(dest)<.4 and u.dir.dot(Vector2.UP)>.99 and u.hold and (u.deployed if k in ["MG","MTR"] else true) and b.rounds.is_empty(),k+" arrival "+str(u.p)+" "+str(u.dir))
 b=Battle.new(false,0,true)
 var jet=b.spawn(0,1,"JET",0)
 jet.p=dest-Vector2(12,0)
 b.order_facing([jet],dest,Vector2.DOWN)
 var turned=false
 for i in 80:
  tick(b,jet,1)
  if jet.dir.dot(Vector2.DOWN)>.99:turned=true
 check(turned and not jet.hold,"jet banks through destination")
 b=Battle.new(false,0,false,false,false,true)
 var ship=b.spawn(0,1,"GUN",0)
 ship.p=Vector2.ZERO
 b.order_facing([ship],Vector2(20,0),Vector2.DOWN)
 tick(b,ship,600)
 check(ship.dir.dot(Vector2.DOWN)>.99 and ship.hold,"ship orientation")
 print("FACING failures ",failures)
 quit(1 if failures else 0)
