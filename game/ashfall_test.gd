extends SceneTree
func _init():
 var b=load("res://battle.gd").new(true,0)
 var a=b.ash
 assert(absf(a.height(a.CENTER)+27)<.01)
 assert(a.height(a.CENTER+Vector2(65,65))>5)
 assert(a.lots.size()>=35 and a.ruins.size()>=12)
 assert(a.occluded(a.CENTER,a.CENTER+Vector2(100,100)))
 print("PASS bowl and rim, ",a.lots.size()," lots, ",a.ruins.size()," ruins")
 assert(b.points.size()==5 and b.supply.depots.size()==14 and b.facilities.size()==4)
 var all_sites=b.points+b.supply.depots
 for site in all_sites:
  assert(b.passable(site.p) and b.passable(site.p,true))
  for other in all_sites:
   if site!=other:assert(site.p.distance_to(other.p)>10)
  for base in b.bases:
   for grid in [a.grid,a.vehicle_routes()]:
    var path=grid.get_id_path(Vector2i(base.p),Vector2i(site.p))
    assert(not path.is_empty() and path[-1]==Vector2i(site.p))
 print("PASS all 19 objectives reachable from both HQs for infantry and armour")
 for s in 2:
  for site in b.points:
   var u=b.spawn(s,1,"RIF",0)
   u.p=b.bases[s].p
   u.target=site.p
   for i in 2400:
    b.move(u,site.p,.05)
    if u.p.distance_to(site.p)<1:break
   assert(u.p.distance_to(site.p)<1)
 print("PASS both factions reach all five objectives with live movement")
 quit()
