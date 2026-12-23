extends SceneTree
func _initialize():run.call_deferred()
func run():
 for mode in 4:
  var b=load("res://battle.gd").new(mode!=0,3,false,false,mode==2,mode==3)
  b.opening()
  for side in 2:
   var e=b.supply
   var pads=[e.footprint(b.bases[side].p,-1)]
   for yard in e.yards[side].slice(0,6):
    var code=16 if yard.kind==5 else 10+yard.kind
    assert(b.site_error(yard.p,code,side)=="")
    var area=e.footprint(yard.p,yard.kind)
    for other in pads:assert(not area.grow(6).intersects(other))
    pads.append(area)
    yard.paid=true
   assert(b.posts.filter(func(a):return a.side==side).size()==3)
   for x in range(10,42):
    var p=b.bases[side].p+Vector2(x*(1-2*side),0)
    assert(b.passable(p,true) and not pads.any(func(area):return area.has_point(p)))
 print("PASS separated pads and open HQ route, both sides on four maps")
 var scene=load("res://valley.gd")
 scene.crater=false
 scene.size_choice=0
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var sim=g.sim
 var e=sim.supply
 var k=g.kit
 var p=Vector2(-135,30)
 e.stock[0]=Vector3.ZERO
 for offset in [Vector2(8,0),Vector2(14,0)]:
  k.plant_origin=p+offset
  k.box(p.x+offset.x,2,p.y,.5,4,.5,"987654")
 k.plant_origin=null
 var patch=Node3D.new()
 g.add_child(patch)
 k.flush(patch)
 var mesh=patch.get_child(0).multimesh
 assert(sim.place(p,13).begins_with("Placed"))
 assert(sim.site_error(p+Vector2(13,0),11).contains("lane"))
 g.sync()
 var tile=k.foliage_tiles[Vector2i(((p+Vector2(8,0))/k.TILE).floor())]
 assert(tile.filter(func(entry):return entry[1]==mesh).size()==2)
 if DisplayServer.get_name()!="headless":assert(mesh.get_instance_transform(0).origin.y==2)
 e.stock[0]=Vector3.ONE*1000
 e.fund_plans(0)
 g.sync()
 assert(tile.filter(func(entry):return entry[1]==mesh and entry[2]==1).size()==1)
 assert(not tile.any(func(entry):return entry[1]==mesh and entry[2]==0))
 if DisplayServer.get_name()!="headless":
  assert(mesh.get_instance_transform(0).origin.y<0)
  assert(mesh.get_instance_transform(1).origin.y==2)
 var next=e.yards[0][2]
 next.p=p
 assert(sim.auto_pad(0,next) and next.p.distance_to(p)>10)
 print("PASS funded clearing, preserved surroundings and alternative AI site")
 g.queue_free()
 await process_frame
 quit()
