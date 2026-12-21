extends RefCounted
# Coordinates in battlefield metres, north at negative Z. Broken roads
# terminate at the demolition belt; the bypass skirts the south-east rim.
const ROADS=[
 [[-157,-256],[-166,-128],[-173,110],[-180,256]],
 [[-166,-128],[-23,-128]],[[42,-128],[228,-128]],
 [[-110,-256],[-110,-128],[-113,-59]], [[-51,-256],[-51,-128]],
 [[-15,-256],[-15,-143]], [[38,-256],[38,-128]], [[90,-256],[90,-128]],
 [[-161,-218],[-15,-218]], [[-164,-171],[-51,-171]],
 [[190,-128],[190,68]], [[135,-128],[135,-53],[228,-53]],
 [[131,2],[228,2]], [[153,-53],[153,64]],
 [[-173,110],[-53,110]], [[55,115],[116,115],[151,104],[228,48]],
 [[-173,161],[90,161]], [[-178,215],[75,215],[90,199],[90,115]],
 [[-112,110],[-112,215]], [[-58,110],[-58,215]], [[-9,117],[-9,256]],
 [[-173,59],[-112,59],[-112,110]], [[38,115],[38,215]],
 [[161,97],[161,256]], [[200,69],[200,256]], [[90,161],[200,161]]]
const PLANTS=[[-138,-92],[161,-94],[-138,31],[157,34],[-129,131],[143,131],[-82,-185],[77,-159],[-32,190],[28,186]]
const NODES=[[-15,-128],[10,-14],[-9,115],[-118,-18],[133,-21]]
const NAMES=["North Junction","Ground Zero","South Market","Rail Exchange","East Clinic"]
const FACILITIES=[[-186,-51],[201,-183],[-151,195],[184,196]]
const CENTER=Vector2(10,-14)
const FIELD=Vector2(144,-190)
const PITS=[[10,-14,92]]
const RAIL=[[-176,-256],[-187,-122],[-199,85],[-217,256]]
const BLOCKS=[[-84,-158],[126,68],[-104,-48],[-68,-85],[87,-91],[97,37],[-52,74],[57,80],[-77,48],[62,-69],[-50,-64],[12,63],[73,12],[-55,15],[38,-101],[-25,78],[107,-59],[108,77],[-94,75],[87,91],[-32,-113]]
var grid=AStarGrid2D.new()
var heights={}
var roads={}
var shelter={}
var rocks=[]
var rubble={}
var vehicle_grid
var lots=[]
var ruins=[]
var paving={}
var frontage={}

static func pos(a):
 return Vector2(a[0],a[1])

static func radius(p):
 var offset=p-CENTER
 var a=offset.angle()
 return offset.length()/(1+.035*sin(a*7)+.022*cos(a*13)+.012*sin(a*27))

static func field(p):
 return ((p-FIELD)/Vector2(43,54)).length_squared()<1.0

func _init():
 grid.region=Rect2i(-228,-256,457,513)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for line in ROADS:
  for i in range(1,line.size()):
   var a=pos(line[i-1])
   var b=pos(line[i])
   var steps=ceili(a.distance_to(b)*2)
   for j in steps+1:
    var p=a.lerp(b,float(j)/steps).round()
    for dx in range(-2,3):
     for dy in range(-2,3):roads[p+Vector2(dx,dy)]=true
 for x in range(-241,242):
  for y in range(-269,270):
   var p=Vector2(x,y)
   var r=radius(p)
   var a=(p-CENTER).angle()
   var noise=sin(.37*x+.21*y)*cos(.29*y)+.47*sin(x*.84-y*.41)
   var h=(.48*sin(x*.048)+.42*cos(y*.037)+.17*sin((x+y)*.077))*clampf((183-abs(x))*.05,0,1)
   if field(p):h=0
   if r<129:
    # Four breached approaches, with fluted ejecta between them.
    var lip=smoothstep(.04,.42,abs(sin(a*2+.12)))
    var ridge=1-smoothstep(0,21,abs(r-92))
    var basin=-27*(1-smoothstep(16,96,r))
    var texture=(noise*.62+1.28*sin(39*a+r*.08)+.62*cos(71*a))*smoothstep(16,74,r)*(1-smoothstep(91,129,r))
    h=basin+ridge*(1+lip*(7+sin(5*a)))+texture*(.25+.75*lip)+h*smoothstep(95,129,r)
    if (r>75 and r<105 and lip>.38) or (r>45 and noise<-.82):shelter[p]=true
   heights[p]=h
   if grid.is_in_bounds(x,y):grid.set_point_weight_scale(Vector2i(p),1 if roads.has(p) else (1.28 if shelter.has(p) else 1.08))
 for block in BLOCKS:
  var p=pos(block)
  rocks.append(p)
  for i in range(-2,3):
   for j in range(-2,3):
    var v=p+Vector2(i,j)
    if abs(i)<2 and abs(j)<2:
     grid.set_point_solid(Vector2i(v))
     if rocks.size()%3==0:rubble[v]=true
    else:shelter[v]=true
 # Street frontage parcels. Intact homes are usable garrisons.
 for x in [-145,-122,-97,-68,-36,1,23,55,74,114,142,174,214]:
  for y in range(-244,246,24):
   var p=Vector2(x,y)
   if field(p) or radius(p)<101 or abs(x)>165 and abs(y)<104:continue
   if (PLANTS+NODES+FACILITIES+BLOCKS).any(func(site):return pos(site).distance_to(p)<14):continue
   if [Vector2.ZERO,Vector2(5,0),Vector2(-5,0),Vector2(0,5),Vector2(0,-5)].any(func(d):return roads.has(p+d)):continue
   if radius(p)<143 or (x+y)%7==0:ruins.append(p)
   else:lots.append(p)
 # Driveways run to a real street edge and follow the ground triangles.
 for p in lots+ruins:
  var nearest=INF
  var curb=p
  for line in ROADS:
   for i in range(1,line.size()):
    var q=Geometry2D.get_closest_point_to_segment(p,pos(line[i-1]),pos(line[i]))
    if p.distance_to(q)<nearest:
     nearest=p.distance_to(q)
     curb=q
  var axis=p.direction_to(curb)
  frontage[p]=axis
  if nearest>29:continue
  for j in ceili(nearest*2):
   var q=p+axis*j*.5
   for k in [-1,0,1]:paving[(q+axis.orthogonal()*k).round()]=true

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
   var r=radius(p)
   var grit=.12*sin(x*.48+y*.21)*cos(y*.35)+.08*sin(x*.17-y*.25)
   var c=Color("56504d").lerp(Color("a37c5e"),clampf(r/111.0+grit,0,1))
   var green=Color("6d713e").lerp(Color("a39863"),.42+.33*sin(y*.056+x*.031)+grit)
   c=c.lerp(green,smoothstep(92,166,r+grit*48))
   if field(p):c=Color("647a41").lightened(.05 if floori(y/6.0)%2 else .0)
   if shelter.has(p):c=c.darkened(.16)

   c=c.lightened(rng.randf_range(-.05,.05))

   for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
    var a=p+v
    var tint=c
    if roads.has(a):tint=Color("686663").lightened(.038*sin(a.x*.87+a.y*.49))
    elif paving.has(a):tint=Color("938978")
    elif heights[a]>1.25:tint=tint.lerp(Color("c29d76"),.34)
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
  for i in 1300:
   var v=pos(pit)+Vector2.from_angle(i*2.4)*pit[2]*rng.randf_range(.68,1.36)
   if roads.has(v.round()):continue
   var r=rng.randf_range(.12,.67)
   kit.part(Vector3(v.x,height(v)+.05,v.y),Vector3(r*1.6,r,r),["4f4540","8a6c59","6c5546"][i%3],1,i)
 for i in 18600:
  var v=Vector2(rng.randf_range(-234,234),rng.randf_range(-264,264))
  if roads.has(v.round()) or radius(v)>142 or field(v):continue
  var size=rng.randf_range(.09,.58)
  kit.box(v.x,height(v),v.y,size,size*.85,size*.63,"564641" if i%3 else "b69872",i*.85)
 kit.flush(parent)

static func chart(canvas,origin,scale_xy):
 var small=scale_xy.x<1
 canvas.draw_rect(Rect2(origin-Vector2(228,256)*scale_xy,Vector2(456,512)*scale_xy),Color("555b40"))
 for ring in [[138,"716450"],[113,"85684e"],[95,"ab8763"],[88,"604b3c"],[71,"493b36"],[46,"342f30"]]:
  var edge=PackedVector2Array()
  for j in 96:
   var v=Vector2.from_angle(j*TAU/96)
   edge.append(origin+(CENTER+v*ring[0]/radius(CENTER+v))*scale_xy)
  canvas.draw_colored_polygon(edge,Color(ring[1]))
 var oval=PackedVector2Array()
 for j in 48:oval.append(origin+(FIELD+Vector2.from_angle(j*TAU/48)*Vector2(43,54))*scale_xy)
 canvas.draw_colored_polygon(oval,Color("77905a"))
 for line in ROADS+[RAIL]:
  for i in range(1,line.size()):
   var a=origin+pos(line[i-1])*scale_xy
   var b=origin+pos(line[i])*scale_xy
   if line==RAIL:canvas.draw_dashed_line(a,b,Color("252a26"),2 if small else 5,4)
   else:canvas.draw_line(a,b,Color("bbb299"),1 if small else 3,true)
