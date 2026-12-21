extends RefCounted
const ROADS=[[[410,830],[330,-545],[1600,-607],[2708,-607],[3790,-545],[3790,540]],[[930,2520],[520,3580],[1600,3727],[2708,3727],[3850,3540],[3840,2480]],[[1760,0],[1600,-607]],[[2300,3120],[2708,3727]],[[0, 1560], [670, 1450], [1330, 1230], [1910, 1390], [2460, 1420], [3450, 1410], [4320, 1560]], [[330, 0], [410, 830], [670, 1450], [1060, 1830], [930, 2520], [1340, 3120]], [[410, 830], [970, 530], [1870, 470], [2500, 290], [3160, 680], [3790, 540], [4320, 240]], [[1330, 1230], [1680, 840], [1870, 470], [1760, 0]], [[3160, 680], [2710, 950], [2460, 1420], [2090, 2020], [2070, 2600], [2300, 3120]], [[0, 2590], [930, 2520], [1550, 2860], [2070, 2600], [2650, 2390], [3080, 2110], [3450, 1410], [3790, 540]], [[1060, 1830], [1530, 2130], [2090, 2020], [3080, 2110], [3840, 2480], [4320, 2410]], [[3230, 2700], [3080, 2110], [2460, 1420]], [[3230, 2700], [3840, 2480], [4020, 1560], [4320, 940]]]
const PLANTS=[[970, 530], [3160, 680], [1060, 1830], [3450, 1410], [1550, 2860], [3230, 2700], [1680, 840], [2710, 950], [1530, 2130], [2650, 2390]]
const NODES=[[1870,470],[2460,1420],[2070,2600],[1330,1230],[3080,2110]]
const NAMES=["Railhead","Foundry","Dry docks","Viaduct","Silo 9"]
const PITS=[[1100,-235,143],[2260,-880,139],[3210,-135,156],[2870,3320,120],[1480,4000,116],[780,3190,95],[720,2030,146],[2120,890,185],[2850,435,101],[3600,1980,125],[2460,2880,110],[1180,255,98],[2110,1740,295],[1290,2320,167],[2930,1560,160]]
var grid=AStarGrid2D.new()
var heights={}
var roads={}
var shelter={}
var rocks=[]
var rubble={}
var vehicle_grid
func pos(a):
 return Vector2(a[0]/40.0-54,a[1]/43.3333-36)*Vector2(4.5,4.0)
func _init():
 grid.region=Rect2i(-228,-256,457,513)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for line in ROADS:
  for i in range(1,line.size()):
   var a=pos(line[i-1])
   var b=pos(line[i])
   for j in 240:
    var p=a.lerp(b,j/240.0).round()
    for v in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:roads[p+v]=true
 var centers=PITS.map(func(pit):return pos(pit))
 for x in range(-241,242):
  for y in range(-269,270):
   var p=Vector2(x,y)
   var h=(sin(x*.22+y*.14)*1.35+cos(y*.32)*.73+sin(x*.41-y*.24)*.43)*clampf((182-abs(x))*.2,0,1)
   for i in centers.size():
    if abs(x-centers[i].x)>33:continue
    var r=p.distance_to(centers[i])*13.5/PITS[i][2]
    if r>1.45:continue
    h+=max(0,1-abs(r-1)*2.45)*1.36-max(0,1-r*r)*2.2
    if r<.98:shelter[p]=true
   heights[p]=h
   if grid.is_in_bounds(x,y):grid.set_point_weight_scale(Vector2i(p),1 if roads.has(p) else (1.28 if shelter.has(p) else 1.08))
 for p in [Vector2(-26,-57),Vector2(22,-40),Vector2(6,-45),Vector2(-9,41),Vector2(28,56),Vector2(-31,42),Vector2(-32,-9),Vector2(-16,-15),Vector2(-5,6),Vector2(5,13),Vector2(18,-23),Vector2(15,4),Vector2(34,13),Vector2(-19,20),Vector2(6,-19),Vector2(-11,29),Vector2(31,-12),Vector2(-28,28)]:
  p=(p*Vector2(4.5,4.0)).round()
  rocks.append(p)
  for i in range(-2,3):
   for j in range(-2,3):
    var v=p+Vector2(i,j)
    if abs(i)<2 and abs(j)<2:
     grid.set_point_solid(Vector2i(v))
     if rocks.size()%3==0:rubble[v]=true
    else:shelter[v]=true
func height(p):
 var q=p.floor()
 var f=p-q
 # Use the same diagonal and barycentric weights as render().
 var edge=Vector2.RIGHT if f.x>=f.y else Vector2.DOWN
 return heights.get(q,0.0)*(1-maxf(f.x,f.y))+heights.get(q+edge,0.0)*absf(f.x-f.y)+heights.get(q+Vector2.ONE,0.0)*minf(f.x,f.y)
func occluded(a,b):
 if a.distance_squared_to(b)<2:return false
 var n=ceili(a.distance_to(b))
 var start=height(a)+1.35
 var end=height(b)+1.35
 for i in range(1,n):
  var t=float(i)/n
  var q=a.lerp(b,t).round()
  if (grid.is_in_boundsv(Vector2i(q)) and grid.is_point_solid(Vector2i(q))) or heights.get(q,0)>lerpf(start,end,t):return true
 return false
# Only allocate the second route grid once vehicles enter the match.
func vehicle_routes():
 if vehicle_grid!=null:return vehicle_grid
 vehicle_grid=AStarGrid2D.new()
 vehicle_grid.region=grid.region
 vehicle_grid.diagonal_mode=grid.diagonal_mode
 vehicle_grid.update()
 for p in roads:
  if vehicle_grid.is_in_boundsv(Vector2i(p)):vehicle_grid.set_point_weight_scale(Vector2i(p),.96)
 for rock in rocks:
  if rubble.has(rock):continue
  for x in range(-1,2):
   for y in range(-1,2):vehicle_grid.set_point_solid(Vector2i(rock)+Vector2i(x,y))
 return vehicle_grid

# Each hard rock occupies a 3x3 block. Test the entire segment before
# skipping grid turns, including the inside corners of diagonal approaches.
func clear_run(a,b,vehicle):
 for rock in rocks:
  if vehicle and rubble.has(rock):continue
  if rock.distance_squared_to(Geometry2D.get_closest_point_to_segment(rock,a,b))>5:continue
  if AABB(Vector3(rock.x-1.501,-1,rock.y-1.501),Vector3(3.002,2,3.002)).intersects_segment(Vector3(a.x,0,a.y),Vector3(b.x,0,b.y))!=null:return false
 return true

func steer(u,g):
 var routes=vehicle_routes() if u.tank else grid
 var dest=Vector2i(g.round().clamp(Vector2(-228,-256),Vector2(228,256)))
 # A collision slide may invalidate the old approach to a waypoint.
 if u.route_to!=dest or u.path.is_empty() or u.p.distance_squared_to(u.get("route_anchor",u.p))>16:
  var replan=u.route_to!=dest or u.path.is_empty() or u.p.distance_to(Vector2(u.path.front()))>18
  u.route_to=dest
  u.route_anchor=u.p
  if clear_run(u.p,g,u.tank):
   u.path=[g]
  else:
   if replan or not clear_run(u.p,Vector2(u.path.front()),u.tank):
    u.path=Array(routes.get_id_path(Vector2i(u.p.round()),dest,true))
    if u.path.size()>1:u.path.pop_front()
   for i in range(mini(14,u.path.size()-1),0,-1):
    if clear_run(u.p,Vector2(u.path[i]),u.tank):
     u.path=u.path.slice(i)
     break
 if u.path.size()==1 and not routes.is_point_solid(dest) and Vector2(u.path[0]).round()==Vector2(dest):return g
 while not u.path.is_empty() and u.p.distance_to(Vector2(u.path[0]))<.33:u.path.pop_front()
 if not u.path.is_empty():return Vector2(u.path[0])
 return u.p if routes.is_point_solid(dest) else g
func render(parent,kit):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=724
 for x in range(-238,238):
  for y in range(-266,266):
   var p=Vector2(x,y)
   var c=Color("b18863").lerp(Color("70554a"),clampf(.47+.19*sin(x*.15+sin(y*.18)*2)+.18*cos(x*.063-y*.17)+.12*sin(y*.82+x*.24),0,1))
   if shelter.has(p):c=Color("62504a")

   c=c.lightened(rng.randf_range(-.05,.05))

   for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
    var a=p+v
    var tint=c
    if roads.has(a):tint=Color("49484b").lightened(.038*sin(a.x*.87+a.y*.49))
    elif heights[a]>1.25:tint=tint.lerp(Color("b39b84"),.29)
    elif heights[a]<-1.4:tint=tint.lerp(Color("43362f"),.28)
    st.set_color(tint.srgb_to_linear())
    st.set_uv(a*.085)
    st.add_vertex(Vector3(a.x,heights[a],a.y))
 st.generate_normals()
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.albedo_texture=kit.grit()
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.material_override=mat
 parent.add_child(node)
 for p in rocks:
  for i in 7:
   var v=p+Vector2.from_angle(i*2.4)*.95
   var h=rng.randf_range(2.6,4.8)
   if rubble.has(p):h*=.12
   kit.part(Vector3(v.x,height(v)+h*.83,v.y),Vector3(1.7,h*.56,1.65),"6a584c",1,i*.45)
   kit.box(v.x,height(v)+h*.4,v.y,1.35,h,1.4,"493f3d" if i%2 else "685953",i*.45)
 # Wreckage around the crater lips, clear of the road network.
 for pit in PITS:
  for i in 58:
   var v=pos(pit)+Vector2.from_angle(i*2.4)*pit[2]/13.5*rng.randf_range(.85,1.28)
   if roads.has(v.round()):continue
   var r=rng.randf_range(.12,.67)
   kit.part(Vector3(v.x,height(v)+.05,v.y),Vector3(r*1.6,r,r),["4f4540","8a6c59","6c5546"][i%3],1,i)
 for i in 18600:
  var v=Vector2(rng.randf_range(-234,234),rng.randf_range(-264,264))
  if roads.has(v.round()):continue
  var size=rng.randf_range(.09,.58)
  kit.box(v.x,height(v),v.y,size,size*.85,size*.63,"564641" if i%3 else "b69872",i*.85)
 kit.flush(parent)
