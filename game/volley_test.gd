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
 var rifle=b.spawn(0,1,"RIF",0)
 var mg=b.spawn(0,1,"MG",1)
 var at=b.spawn(0,1,"AT",2)
 var enemy=b.spawn(1,1,"RIF",0)
 for u in [rifle,mg,at]:u.p=Vector2(-100,10)
 enemy.p=rifle.p+Vector2(7,0)
 enemy.seen=true
 g.sync()
 b.fire(rifle,enemy)
 assert(g.motion.flashes.size()==1 and g.pending_fire.size()==rifle.stats.troops-1)
 for i in 6:
  b.clock+=.05
  g.sync()
  if i==1:assert(g.motion.flashes.size()>1 and g.motion.flashes.size()<rifle.stats.troops)
 assert(g.motion.flashes.size()==rifle.stats.troops)
 var origins={}
 for f in g.motion.flashes:origins[f.p]=true
 assert(origins.size()==rifle.stats.troops)
 g.motion.flashes.clear()
 # Conventional MG escorts use their SMGs before the upgrade.
 mg.mg=0
 b.think(mg,.05)
 b.clock+=.2
 g.sync()
 assert(g.motion.flashes.size()==mg.stats.troops-1 and g.motion.flashes.back().gun=="SMG")
 b.supply.equip(mg,"minigun")
 g.sync()
 mg.spin=1
 mg.deployed=true
 mg.moving=false
 g.actors[mg.id].get_child(0).position.x=400
 b.fire(mg,enemy)
 var flash=g.motion.flashes.back()
 assert(flash.gun=="MINI" and flash.p.distance_to(flash.end)<12)
 enemy.p.x+=mg.stats.range
 b.fire(mg,enemy)
 assert(g.motion.flashes.back()==flash)
 enemy.p.x-=mg.stats.range
 # Let the remaining minigun operators finish their staggered volley.
 b.clock+=.35
 g.sync()
 g.motion.flashes.clear()
 at.mg=0
 at.cd=0
 b.think(at,.05)
 b.clock+=.2
 g.sync()
 assert(g.motion.flashes.size()==at.stats.troops and b.rounds.is_empty())
 assert(g.actors[at.id].get_child(0).get_node("Body/Tube").rotation.z>1)
 print("PASS individual volleys, MG escorts, separated gunner and AT sling")
 b.supply.stock[1]=Vector3.ONE*5000
 b.army.erase(enemy)
 var site=rifle.p+Vector2(7,0)
 b.construct(site,1,1)
 var post=b.posts.back()
 b.spot()
 assert(b.targetable(post))
 rifle.cd=0
 b.think(rifle,.05)
 assert(post.hp<135)
 b.damage_site(post,999)
 assert(post.hp>0)
 for j in 3:b.damage_site(post,999)
 assert(post.hp==0 and not b.targetable(post))
 b.supply.add_site(1,3,site)
 var yard=b.supply.yards[1][3]
 b.spot()
 assert(b.targetable(yard))
 for j in 4:b.damage_site(yard,999)
 assert(not yard.paid and yard.worker==-1)
 b.points[0].owner=1
 for i in 3:
  b.reinforce(1)
  b.posts.back().progress=1
 assert(b.posts.size()==10)
 print("PASS vulnerable construction, initial protection, site loss and layered defences")
 quit()
