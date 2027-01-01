extends SceneTree
# Run with Godot --headless --script test.gd from this folder.
var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://Valley.tscn").instantiate()
 root.add_child(g)
 await process_frame
 var b=g.sim
 check(b.army.size()==36 and g.actors.size()==36,"3D roster")
 var u=b.army[0]
 # Frame both clicks explicitly at tactical zoom.
 g.focus=g.world(u.p)
 g.aim()
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.position=g.screen(u.p,1)
 click.pressed=true
 g._input(click)
 click.pressed=false
 g._input(click)
 check(g.selected.size()==1 and g.selected[0].id==u.id,"pick squad")
 g.choose(1)
 g.focus=g.world(b.points[0].p)
 g.aim()
 click.position=g.screen(b.points[0].p)
 click.button_index=MOUSE_BUTTON_RIGHT
 click.pressed=true
 g._input(click)
 click.pressed=false
 g._input(click)
 check(g.selected.size()==6 and g.selected.all(func(a):return a.target!=null and a.lane==0),"group attack move")
 g.command(4)
 check(g.selected.all(func(a):return a.target==null),"auto command")
 u.hp=18
 # Include travel from the widened northern flank before refitting.
 for i in 1000:b.think(u,.05)
 check(u.hp==100 and not u.retreat,"withdraw and replenish")
 b.bases[1].hp=1
 u.p=b.bases[1].p-Vector2(6,0)
 b.fire(u,b.bases[1])
 check(b.victor==0,"HQ destruction")
 g.queue_free()
 await process_frame
 var practice=load("res://battle.gd").new()
 var eco=practice.supply
 eco.auto_build[0]=false
 eco.auto_train[0]=false
 eco.build(0,0)
 eco.build(0,1)
 eco.hq_tier[0]=2
 eco.recruit(0,"LT",2)
 check(eco.queues[0].is_empty(),"reject unaffordable tank")
 eco.recruit(0,"RIF",2)
 eco.recruit(0,"MG",0)
 eco.cancel(0)
 check(eco.stock[0].dot(Vector3.ONE)==450 and eco.queues[0].size()==1,"refund and reserved population")
 for i in 760:practice.step(.05)
 check(eco.online(0)==1 and eco.produced[0]==1 and practice.army.any(func(a):return a.side==0 and a.id>30 and a.lane==2),"manual construction and south deployment")
 var depot=eco.depots[0]
 depot.owner=0
 depot.busy=false
 var held=eco.income(0)
 depot.busy=true
 check(held-eco.income(0)==Vector3(0,4,0),"contested depot income suspended")
 var tactics=load("res://battle.gd").new()
 var a=tactics.army[0]
 var foe=tactics.army[15]
 check(not foe.seen and tactics.teams.size()==18,"hidden opponents and opening platoons")
 tactics.army.clear()
 tactics.army.append_array([a,foe])
 a.p=Vector2(-4,0)
 foe.p=Vector2(4,0)
 tactics.spot()
 check(foe.seen,"contact")
 tactics.think(a,.05)
 check(tactics.events.FRAG==1,"frag")
 tactics.think(foe,.05)
 check(foe.task=="Evade","grenade evasion")
 tactics.rounds.clear()
 a.sup=50
 a.incoming=2
 tactics.think(a,.05)
 tactics.clock=tactics.rounds.back().end
 tactics.resolve()
 tactics.spot()
 check(tactics.events.SMOKE==1 and not foe.seen,"smoke blocks contact")
 var field=load("res://battle.gd").new(true)
 var land=field.ash
 check(field.points.size()==5 and field.supply.depots.size()==14,"Ashfall layout")
 var rock=land.rocks[0]
 check(land.occluded(rock-Vector2(4,0),rock+Vector2(4,0)),"rock sightline")
 var runner=field.army[0]
 runner.p=rock-Vector2(4,0)
 for i in 160:
  field.move(runner,rock+Vector2(4,0),.05)
  if not field.passable(runner.p):check(false,"rock clipping")
 check(runner.p.distance_to(rock+Vector2(4,0))<1,"path around rock")
 runner.p=land.CENTER+Vector2(65,65)
 check(field.protection(runner.p,runner)<1,"crater protection")
 var doctor=field.army.filter(func(z):return z.k=="MED")[0]
 doctor.p=Vector2(-201,0)
 runner.p=doctor.p
 runner.hp=100-200.0/9
 field.medical_step(.05)
 for i in 65:field.medic(doctor,.05)
 field.medical_step(.05)
 check(field.wounded.any(func(w):return w.unit==runner.id and w.stable) and is_equal_approx(runner.hp,100-200.0/9),"stabilisation only")
 for i in 130:
  field.medic(doctor,.05)
  field.medical_step(.05)
 check(runner.hp>=77 and field.rescues[0]>0,"on-site recovery")
 var gun=field.spawn(0,2,"ART",3)
 gun.mark=gun.p+Vector2(22,0)
 gun.still=3
 gun.cd=0
 field.think(gun,.05)
 check(field.events.ART==1 and field.rounds.back().p.distance_to(gun.mark)<.05,"manual howitzer target")
 var eng=field.army[3]
 eng.p=Vector2(-186,0)
 field.construct(eng.p,0,1)
 for i in 130:field.work_post(eng,.05)
 check(field.posts.size()==1 and field.posts[0].progress>=1,"engineer emplacement")
 var target=field.army[16]
 target.p=eng.p+Vector2(3,0)
 target.seen=true
 field.fixed_step(.05)
 check(target.hp<100 and target.sup>0,"fixed MG suppresses")
 for kind in [0,1,3,4]:
  var trial=load("res://battle.gd").new(false,0,true)
  var origin=Vector2(-80,12)
  trial.construct(origin,0,kind)
  var weapon=trial.posts[0]
  weapon.progress=1
  var victim=trial.spawn(1,0,"HT" if kind==3 else "RIF",0)
  victim.seen=true
  victim.p=origin+Vector2(trial.REACH[kind]+.1,0)
  trial.fixed_step(.05)
  check(victim.hp==100 and trial.rounds.is_empty(),"outside "+trial.WORKS[kind])
  victim.p.x-=.2
  weapon.cd=0
  trial.fixed_step(.05)
  check(victim.hp<100 or trial.rounds.size()==1,"inside "+trial.WORKS[kind])
 var test=load("res://battle.gd").new()
 var elapsed=0
 while test.victor<0 and elapsed<18000:
  test.step(.05)
  elapsed+=1
 check(test.victor>=0,"autonomous battle completed")
 check(test.supply.produced[0]>0 and test.supply.produced[1]>0,"both sides train reinforcements")
 print(test.events)
 print("Final points ",test.scores,"  Cover positions ",test.walls.size())
 quit(1 if failed else 0)
