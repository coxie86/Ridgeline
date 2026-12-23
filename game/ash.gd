extends RefCounted
# Coordinates in battlefield metres, north at negative Z. Broken roads
# terminate at the demolition belt; the bypass skirts the south-east rim.
const EXTENT=Vector2(250,250)
const ROADS=[
 [[-157,-250],[-166,-128],[-173,110],[-180,250]],
 [[-166,-128],[-23,-128]],[[42,-128],[250,-128]],
 [[-110,-250],[-110,-128],[-113,-59]], [[-51,-250],[-51,-128]],
 [[-15,-250],[-15,-143]], [[38,-250],[38,-128]], [[90,-250],[90,-128]],
 [[-161,-218],[-15,-218]], [[-164,-171],[-51,-171]],
 [[190,-128],[190,68]], [[135,-128],[135,-53],[250,-53]],
 [[131,2],[250,2]], [[153,-53],[153,64]],
 [[-173,110],[-53,110]], [[55,115],[116,115],[151,104],[250,48]],
 [[-173,161],[90,161]], [[-178,215],[75,215],[90,199],[90,115]],
 [[-112,110],[-112,215]], [[-58,110],[-58,215]], [[-9,117],[-9,250]],
 [[-173,59],[-112,59],[-112,110]], [[38,115],[38,215]],
 [[161,97],[161,250]], [[200,69],[200,250]], [[90,161],[200,161]],
 [[-110,-128],[-110,-93],[-87,-93]],[[38,-128],[38,-110]], [[-51,-128],[-51,-107]],
 [[-112,59],[-112,12]], [[-58,110],[-58,91]], [[-9,115],[-9,91]],
 [[115,115],[115,73],[154,64]], [[190,-128],[190,-154],[250,-154]],
 [[200,161],[250,161]], [[200,202],[250,202]],[[225,-53],[225,-127]]]
const PLANTS=[[-125, -96], [177, -94], [-157, 30], [166, 19], [-125, 131], [148, 130], [-82, -184], [77, -158], [-22, 190], [38, 228]]
const FACILITIES=[[-204, -48], [201, -167], [-151, 202], [187, 196]]
const GATES=[1, 1, -1, -1, 1, 1, 0, 1, 1, 2, 1, 0, 0, 1]
# Preserve the existing procedural street blocks independently of capture sites.
const BLOCK_RESERVES=[[-138,-92],[161,-94],[-138,31],[157,34],[-129,131],[143,131],[-82,-185],[77,-159],[-32,190],[28,186]]
const NODES=[[-15,-128],[10,-14],[-9,115],[-118,-18],[133,-21]]
const NAMES=["North Junction","Ground Zero","South Market","Rail Exchange","East Clinic"]
const UTILITY_RESERVES=[[-186,-51],[201,-183],[-151,195],[184,196]]
const CENTER=Vector2(10,-14)
const FIELD=Vector2(144,-190)
const PITS=[[10,-14,92]]
const RAIL=[[-176,-250],[-187,-122],[-199,85],[-217,250]]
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
const SHEDS=[[-149,-101,25,11],[-146,-30,22,13],[-185,67,10,39],[221,-183,16,35],[8,193,16,23],[62,191,21,19],[216,-75,12,21]]
var paving={}
var verge={}
var debris={}
var tone={}
var scatter=FastNoiseLite.new()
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
 scatter.seed=2773
 scatter.frequency=.069
 scatter.fractal_octaves=5
 scatter.fractal_gain=.61
 grid.region=Rect2i(Vector2i(-EXTENT),Vector2i(EXTENT*2)+Vector2i.ONE)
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
 for p in roads:
  for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
   if not roads.has(p+d):verge[p+d]=true
 for x in range(-266,267):
  for y in range(-266,267):
   var p=Vector2(x,y)
   var rough=scatter.get_noise_2d(x,y)
   var patch=scatter.get_noise_2d(x*.32-130,y*.32)
   var r=radius(p)+rough*5+patch*4
   var a=(p-CENTER).angle()
   tone[p]=Vector2(rough,patch)
   var noise=sin(.37*x+.21*y)*cos(.29*y)+.47*sin(x*.84-y*.41)
   var h=(.48*sin(x*.048)+.42*cos(y*.037)+.17*sin((x+y)*.077))*clampf((183-abs(x))*.05,0,1)
   if field(p):h=0
   if r<129:
    # Four breached approaches, with fluted ejecta between them.
    var lip=smoothstep(.04,.42,abs(sin(a*2+.12)))
    var ridge=1-smoothstep(0,19+5*patch,abs(r-92))
    var basin=-27*(1-smoothstep(16,96,r))
    var cuts=abs(sin(23*a+patch*4+rough*1.6))*cos(54*a+patch*3)
    var texture=(noise*.48+cuts*1.74+rough*4.2+patch*2.1)*smoothstep(8,74,r)*(1-smoothstep(91,129,r))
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
 var parcel_rng=RandomNumberGenerator.new()
 parcel_rng.seed=8123
 for x in [-146,-121,-96,-67,-36,1,23,55,75,111,127,145,173,205,236]:
  for y in range(-239,245,16):
   var p=Vector2(x+parcel_rng.randi_range(-2,2),y+parcel_rng.randi_range(-1,1))
   if SHEDS.any(func(h):return abs(p.x-h[0])<h[2]*.5+7 and abs(p.y-h[1])<h[3]*.5+7):continue
   if [Vector2(-28,-142),Vector2(12,-139),Vector2(-26,124),Vector2(12,128),Vector2(-134,-32),Vector2(148,-34)].any(func(q):return p.distance_to(q)<11):continue
   if field(p) or radius(p)<101 or (abs(x)>165 and abs(y)<104 and abs(y)>72) or (abs(x)>165 and abs(y)<27):continue
   if (BLOCK_RESERVES+NODES+UTILITY_RESERVES+BLOCKS).any(func(site):return pos(site).distance_to(p)<14):continue
   if [Vector2.ZERO,Vector2(5,0),Vector2(-5,0),Vector2(0,5),Vector2(0,-5)].any(func(d):return roads.has(p+d)):continue
   if radius(p)+parcel_rng.randf_range(-22,22)<137 or (x+y)%11==0:ruins.append(p)
   else:lots.append(p)
 # Reserve the eastern HQ runway before generating rubble and obstacles.
 for parcels in [lots,ruins]:
  for parcel in parcels.duplicate():
   if absf(parcel.x-208)<24 and absf(parcel.y-37)<16:parcels.erase(parcel)
 # Blasted foundations on the outer lip follow the old street alignments.
 for i in 64:
  var q=(CENTER+Vector2.from_angle(i*2.4)*parcel_rng.randf_range(95,122)).round()
  if not roads.has(q) and not field(q) and not (lots+ruins).any(func(v):return q.distance_to(v)<12) and not (BLOCK_RESERVES+NODES+BLOCKS).any(func(v):return q.distance_to(pos(v))<12):
   ruins.append(q)
 for q in ruins:
  for dx in range(-9,10):
   for dy in range(-8,9):
    var v=q+Vector2(dx,dy)
    if v.distance_to(q)<7+parcel_rng.randf_range(-2,2):debris[v]=true
 for h in SHEDS:
  for dx in range(-int(h[2]*.5)-3,int(h[2]*.5)+4):
   for dz in range(-int(h[3]*.5)-4,int(h[3]*.5)+5):paving[pos(h)+Vector2(dx,dz)]=true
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

 # Level compact industrial lots, feathering the perimeter into the terrain.
 for a in PLANTS+FACILITIES:
  var center=pos(a)
  for x in range(-11,12):
   for y in range(-11,12):
    var q=center+Vector2(x,y)
    heights[q]=lerpf(heights[center],heights[q],smoothstep(8,11,maxi(abs(x),abs(y))))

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
 var dest=Vector2i(g.round().clamp(-EXTENT,EXTENT))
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
 # 14 x 14 individually culled tiles. Duplicate only border vertices,
 # sampling their attributes once so light and material match across seams.
 const WIDTH=38
 const COUNT=14
 var tiles=[]
 for i in COUNT*COUNT:
  var tile=SurfaceTool.new()
  tile.begin(Mesh.PRIMITIVE_TRIANGLES)
  tiles.append(tile)
 var rng=RandomNumberGenerator.new()
 rng.seed=724
 # Share colour, normals and pavement masks along every triangle edge.
 for x in range(-266,267):
  for y in range(-266,267):
   var p=Vector2(x,y)
   var r=radius(p)
   var n=tone[p]
   var band=r+12*n.x+18*n.y
   var c=Color("37383a").lerp(Color("83786b"),smoothstep(18,83,band))
   var lip=smoothstep(75,91,band)*(1-smoothstep(93,118,band))
   c=c.lerp(Color("c5ab85"),lip*.78)
   c=c.lerp(Color("706354"),smoothstep(99,123,band))
   var green=Color("535d34").lerp(Color("af9b6f"),clampf(.48+n.y*.98+n.x*.4,0,1))
   c=c.lerp(green,smoothstep(106,175,band))
   if field(p):c=Color("738447").lightened(.05 if floori(y/6.0)%2 else .0)
   if debris.has(p):c=c.lerp(Color("544b42"),.72)
   c=c.lightened(clampf(n.x*.095+rng.randf_range(-.014,.014),-.18,.18))

   var tint=c
   if roads.has(p):tint=Color("686663").lightened(.038*sin(x*.87+y*.49))
   elif verge.has(p):tint=Color("938978")
   elif paving.has(p):tint=Color("938978")
   elif heights[p]>1.25:tint=tint.lerp(Color("c29d76"),.34)
   elif heights[p]<-1.4:tint=tint.lerp(Color("3d3d40"),.16)
   var paved=roads.has(p) or paving.has(p) or verge.has(p)
   var weights=Vector2(float(paved),0.0 if paved else smoothstep(113,165,band))
   var dx=heights.get(p-Vector2.RIGHT,heights[p])-heights.get(p+Vector2.RIGHT,heights[p])
   var dz=heights.get(p-Vector2.DOWN,heights[p])-heights.get(p+Vector2.DOWN,heights[p])
   var normal=Vector3(dx,2,dz).normalized()
   var colour=tint.srgb_to_linear()
   for tx in range(maxi(0,floori((x+265)/float(WIDTH))),mini(COUNT,floori((x+266)/float(WIDTH))+1)):
    for ty in range(maxi(0,floori((y+265)/float(WIDTH))),mini(COUNT,floori((y+266)/float(WIDTH))+1)):
     var st=tiles[tx*COUNT+ty]
     st.set_color(colour)
     st.set_uv2(weights)
     st.set_normal(normal)
     st.add_vertex(Vector3(x,heights[p],y))
 var ground=preload("res://ground_finish.gd").material(parent.weather,true)
 for tile in tiles:
  for x in WIDTH:
   for y in WIDTH:
    var i=x*(WIDTH+1)+y
    for offset in [0,WIDTH+1,WIDTH+2,0,WIDTH+2,1]:tile.add_index(i+offset)
  var node=MeshInstance3D.new()
  node.mesh=tile.commit()
  node.material_override=ground
  parent.add_child(node)
 tiles.clear()
 for p in rocks:
  for i in 7:
   var v=p+Vector2.from_angle(i*2.4)*.95
   var h=rng.randf_range(2.6,4.8)
   if rubble.has(p):h*=.12
   kit.part(Vector3(v.x,height(v)+h*.83,v.y),Vector3(1.7,h*.56,1.65),"6a584c",1,i*.45)
   kit.box(v.x,height(v)+h*.4,v.y,1.35,h,1.4,"493f3d" if i%2 else "685953",i*.45)
 # Wreckage around the crater lips, clear of the road network.
 for pit in PITS:
  for i in 2350:
   var v=pos(pit)+Vector2.from_angle(i*2.4)*pit[2]*rng.randf_range(.68,1.36)
   if roads.has(v.round()):continue
   var r=rng.randf_range(.15,1.16)
   kit.part(Vector3(v.x,height(v)+.05,v.y),Vector3(r*1.6,r,r),["4f4540","8a6c59","6c5546"][i%3],1,i)
 for i in 24000:
  var v=Vector2(rng.randf_range(-234,234),rng.randf_range(-264,264))
  if roads.has(v.round()) or radius(v)>142 or field(v):continue
  var size=rng.randf_range(.09,.58)
  kit.box(v.x,height(v),v.y,size,size*.85,size*.63,"564641" if i%3 else "b69872",i*.85)
 kit.flush(parent)

# North-up orthographic render of this terrain, covering exactly +/-250 m.
# Read the JPEG directly so the portable PCK needs no editor import cache.
static var aerial
static func chart(canvas,origin,scale_xy):
 if aerial==null:
  var picture=Image.new()
  if picture.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://ashfall.jpg"))!=OK:return
  picture.generate_mipmaps()
  aerial=ImageTexture.create_from_image(picture)
 var rect=Rect2(origin-EXTENT*scale_xy,EXTENT*2*scale_xy)
 canvas.draw_texture_rect(aerial,rect,false)
