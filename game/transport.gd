extends RefCounted
# A separate grid keeps the road bias out of squad navigation.
var grid=AStarGrid2D.new()
var ash
func _init(terrain):
 ash=terrain
 grid.region=Rect2i(-152,-192,305,385)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for x in range(-152,153):
  for y in range(-192,193):
   var p=Vector2i(x,y)
   if ash:
    if ash.grid.is_point_solid(p):grid.set_point_solid(p)
    elif not road(p):grid.set_point_weight_scale(p,6 if ash.shelter.has(Vector2(p)) else 3.7)
   elif abs(x)<5 and not road(p):grid.set_point_solid(p)
   elif not road(p):grid.set_point_weight_scale(p,3.7)

func road(p):
 if ash:return ash.roads.has(Vector2(p).round())
 return (abs(p.y)<=1 or abs(abs(p.y)-66)<=1 or abs(abs(p.y)-150)<=1) or (abs(abs(p.x)-120)<=1 and abs(p.y)<=150)

func stop(p):
 var cell=Vector2i(p.round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
 if not grid.is_point_solid(cell):return cell
 # A stretcher covers the last few metres for a patient in water or rubble.
 for r in range(1,8):
  for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var q=cell+delta*r
   if grid.is_in_boundsv(q) and not grid.is_point_solid(q):return q
 return cell

func dispatch(start,finish):
 var path=Array(grid.get_id_path(stop(start),stop(finish)))
 path.reverse()
 return path

func advance(v,dest,dt):
 if v.route_to!=dest:
  v.route_to=dest
  v.path=dispatch(v.p,dest)
  v.stop=Vector2(stop(dest))
 while not v.path.is_empty() and v.p.distance_to(Vector2(v.path.back()))<.08:v.path.pop_back()
 var target=Vector2(v.path.back()) if not v.path.is_empty() else v.stop
 if v.p.distance_to(target)>.01:
  v.dir=v.p.direction_to(target)
  v.p=v.p.move_toward(target,dt*(11 if road(v.p) else 6))
 return v.p.distance_to(v.stop)<.5
