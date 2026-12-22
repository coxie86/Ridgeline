extends SceneTree

func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.city=true
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 g.audio.silent=true
 var b=g.sim
 b.supply.auto_train=[false,false]
 b.supply.auto_build=[false,false]
 for s in 2:
  for j in 100:
   var u=b.spawn(s,j%3,"RIF",j%4)
   u.p=b.bases[s].p+Vector2((1-2*s)*(15+j%10*5),j/10*5)
  assert(b.supply.pop(s)==1000)
 var lead=b.army[0]
 var start=lead.p
 for center in [Vector2.ZERO,Vector2(-805,6)]:
  g.focus=g.world(center)
  g.aim()
  g.sync()
  var sim=0
  var draw=0
  for i in 30:
   var begin=Time.get_ticks_usec()
   b.step(.05)
   var mid=Time.get_ticks_usec()
   g.sync()
   if i>=10:
    sim+=mid-begin
    draw+=Time.get_ticks_usec()-mid
   assert(b.sector_units.is_empty())
   for u in b.army:
    if not u.path.is_empty():assert(u.p.distance_to(u.path.front())<20)
  print(center," simulation ms ",sim/20000.0," scene sync ms ",draw/20000.0)
  assert(g.actors[lead.id].has_meta("posed")==bool(center.x))
 assert(lead.p.distance_to(start)>1)
 print("PASS Riverbend routes, full population and camera re-entry")
 quit()
