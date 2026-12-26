extends SceneTree

func _initialize():
 for side in 2:
  var b=load("res://battle.gd").new(false,0)
  b.posts.clear()
  var mast=b.post_data(Vector2(-110,0),side,b.SENSOR_MAST)
  b.posts.append(mast)
  var sniper=b.spawn(1-side,1,"SNP",0)
  b.supply.unlocked[1-side][b.supply.CLOAK]=true
  sniper.p=mast.p+Vector2(55,0)
  b.toggle_cloak(sniper)
  var mine={"side":1-side,"mine":"armed","p":mast.p+Vector2(220,0),"active":false}
  b.drones.append(mine)
  mast.progress=.99
  b.spot()
  assert(sniper.cloaked and not sniper.seen and not b.drone_visible(mine,false,side))
  mast.progress=1
  sniper.p.x+=.1
  b.spot()
  assert(sniper.cloaked and not sniper.seen and b.drone_visible(mine,true,side))
  assert(mine.mine=="armed")
  mine.p.x+=.1
  assert(not b.drone_visible(mine,false,side))
  mine.p.x-=1
  sniper.p.x-=.1
  b.spot()
  assert(sniper.seen and not sniper.cloaked)
  assert(b.toggle_cloak(sniper).contains("blocks"))
  sniper.p.x+=1
  b.toggle_cloak(sniper)
  assert(sniper.cloaked)
  mast.hp=0
  sniper.p.x-=1
  b.spot()
  assert(sniper.cloaked and not b.drone_visible(mine,true,side))
  mast.hp=100
  mast.side=1-side
  b.spot()
  assert(sniper.cloaked and not b.drone_visible(mine,true,side))
 print("PASS both teams, sensor range edges, unfinished and destroyed masts, cloak lock and recovery")
 quit()
