extends SceneTree

func _init():
 var b=load("res://battle.gd").new(false,0)
 var unit={"side":0,"p":Vector2(-50,12)}
 var times={}
 for k in ["ART","MTR","AT","FRAG","SMOKE"]:
  var distance=10 if k in ["FRAG","SMOKE"] else 24
  for d in [distance*.5,distance]:
   b.launch(unit,unit.p+Vector2(d,0),k,40)
   var r=b.rounds.pop_back()
   assert(b.flight_position(r,0).is_equal_approx(r.origin))
   assert(b.flight_position(r,r.flight).is_equal_approx(r.impact))
   var mid=b.flight_position(r,r.flight*.5)
   assert(is_equal_approx(mid.x,unit.p.x+d*.5))
   assert(is_equal_approx(mid.y,(r.origin.y+r.impact.y)*.5+r.lift))
   assert(r.flight>times.get(k,0))
   times[k]=r.flight
   if k=="FRAG":
    assert(r.end==2.8 and b.flight_position(r,2).is_equal_approx(r.impact))
 assert(times.MTR>times.ART and times.ART>times.AT)
 print("PASS weapon flight profiles, endpoints and grenade fuse ",times)
 b=load("res://battle.gd").new(true,0)
 for x in range(-51,-24):
  for y in [12,13]:b.ash.heights[Vector2(x,y)]=4 if x==-38 else 0
 for k in ["MTR","ART","AT"]:
  b.launch(unit,Vector2(-26,12),k,40)
  var r=b.rounds.pop_back()
  if k=="AT":
   assert(r.p.x< -38 and abs(r.impact.y-b.surface(r.p))<.01)
  else:
   assert(r.p.x==-26 and b.flight_position(r,r.flight*.5).y>4)
 print("PASS rocket intercepted by ridge, indirect fire clears ridge")
 quit()
