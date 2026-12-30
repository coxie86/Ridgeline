extends SceneTree
func _init():
 for losses in [false,true]:
  var b=load("res://battle.gd").new(false,0)
  var e=b.supply
  e.hq_tier[0]=2
  e.auto_build=[false,false]
  e.auto_research=[false,false]
  e.stock[0]=Vector3.ONE*50000
  var recruits={}
  for i in 40:
   e.plan(0,b)
   assert(not e.queues[0].is_empty())
   var q=e.queues[0].pop_front()
   recruits[q.k]=recruits.get(q.k,0)+1
   b.spawn(0,1,q.k,0)
   if losses and i%3==2:
    for v in b.army:
     if v.k=="RIF":
      b.army.erase(v)
      break
  assert(recruits.RIF>0 and recruits.RIF<=(14 if losses else 10))
  assert(recruits.HVI>0)
  for extra in 3:b.spawn(0,1,"RIF",0)
  assert(e.recruit(0,"RIF").contains("queued"))
  print("Losses ",losses," ",recruits)
 quit()
