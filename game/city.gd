extends RefCounted
# Riverbend. North is -Z. All coordinates are metres from the map centre.
const EXTENT=Vector2(1000,1000)
const NODES=[[0,-400],[-104,-120],[0,400],[-560,80],[560,-80]]
const NAMES=["Civic Exchange","Central Park","South Gate","West Market","Freight Yard"]
const PLANTS=[[-716, -296], [640, -296], [-380, 20], [436, 56], [-640, 348], [596, 228], [-184, -640], [136, -664], [-136, 616], [136, 604]]
const FACILITIES=[[-484, -404], [500, -648], [-700, 400], [788, 468]]
const GATES=[2, 2, 2, 0, 2, -1, 1, 1, -1, 1, 0, 0, -1, 0]
# Preserve the existing procedural street blocks independently of capture sites.
const BLOCK_RESERVES=[[-640,-240],[640,-320],[-400,0],[400,0],[-640,320],[640,240],[-160,-640],[160,-640],[-160,640],[160,640]]
const UTILITY_RESERVES=[[-480,-400],[480,-640],[-720,400],[800,480]]
const RIVER=[[-424,-1000],[-376,-864],[-400,-752],[-568,-640],[-672,-504],[-784,-448],[-896,-368],[-1000,-136]]
const BELT=[[-1000,440],[-862,596],[-760,800],[-580,900],[-120,900],[80,840],[304,568],[560,232],[736,-56],[1000,-488]]
const RAIL=[[1000,-600],[840,-380],[744,-212],[648,0],[520,188],[256,520],[56,784],[-72,1000]]
const BRIDGE=[[-1000,-616],[-712,-464],[-400,-320]]
const TOWERS=[[-280,-280,39],[-120,-360,54],[40,-280,42],[-200,-200,48],[120,-200,36],[-40,-120,60],[-200,-40,36],[40,-40,48],[-280,40,45],[-120,120,39],[120,120,51],[200,40,33]]
const SHEDS=[]
const STEP=4
var grid=AStarGrid2D.new()
var lots=[]
var entrances={}
var blocks={}

# One spatial lookup per cursor ray. Keep the static district meshes batched.
func index_doors():
 if not entrances.is_empty():return
 var used={}
 for lot in lots:used[lot]=true
 for t in structures:
  var p=t[0]
  var door=null
  for normal in [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]:
   var extent=t[3] if normal.y else t[1]
   var q=p+normal*(ceili(extent/8.0)+1)*STEP
   if open(q) and open(q+normal*STEP) and not used.has(q):
    door=q
    break
  if door==null:continue
  used[door]=true
  var data={"facade":p,"height":t[2],"wide":t[4]>0,"p":door,"hp":185.0,"side":-1,"district":true,"occupant":-1,"contested":false}
  entrances[door]=data
  var size=Vector3(t[1],t[2],t[3])
  var box=AABB(Vector3(p.x,0,p.y)-Vector3(size.x,0,size.z)*.5,size)
  var key=Vector2i((p/48).floor())
  if not blocks.has(key):blocks[key]=[]
  blocks[key].append([box,data])

func street_at(origin,ray,ground):
 var key=Vector2i((ground/48).floor())
 var best=INF
 var found=null
 for x in range(key.x-2,key.x+3):
  for y in range(key.y-2,key.y+3):
   var block=blocks.get(Vector2i(x,y))
   if block==null:continue
   for item in block:
    var hit=item[0].intersects_ray(origin,ray)
    if hit==null or item[1].hp<=0:continue
    var d=hit.distance_squared_to(origin)
    if d<best:
     best=d
     found=item[1]
 return found

var shelter={}
var rubble={}
var roads={}
var frontage={}
var towers={}
var structures=[]
var avenues=[]
var water={}
var trees=[]
var skyline={}
static func pos(a):
 return Vector2(a[0],a[1])
static var chart_texture
static func chart(c,o,s):
 if chart_texture==null:chart_texture=load_map("riverbend-chart")
 c.draw_texture_rect(chart_texture,Rect2(o-EXTENT*s,EXTENT*s*2),false)
 for a in TOWERS:c.draw_circle(o+pos(a)*s,maxf(1.5,13*s.x),Color("75e7f7"))

static func load_map(key):
 var pic=Image.new()
 if pic.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://"+key+".jpg"))!=OK:return null
 pic.generate_mipmaps()
 return ImageTexture.create_from_image(pic)

# Round the bends while keeping the same survey lines for water, roads and navigation.
func bends(route):
 var out=route
 for iteration in 3:
  var result=[out[0]]
  for i in range(1,out.size()):
   for f in [.25,.75]:
    var p=pos(out[i-1]).lerp(pos(out[i]),f)
    result.append([p.x,p.y])
  result.append(out.back())
  out=result
 return out

var river=[]
var belt=[]
var rail=[]
var links=[]
func network():
 river=bends(RIVER)
 belt=bends(BELT)
 rail=bends(RAIL)
 for x in range(-800,801,80):
  var north=-320 if x< -400 else -480 if x< -240 else -800 if x<=240 else -480
  var south=320 if x< -560 else 800 if x<240 else 560 if x<400 else 240 if x<=560 else 0
  if x in [-720,-560,400,640]:north+=80
  if x in [-320,160,480]:south-=80
  if x==-800:north=-240
  if x==-400:north=-320
  if x>560:north=-480
  if x<=560:avenues.append([[x,north],[x,south]])
  else:avenues.append([[x,-480],[x,-320]])
 for z in range(-800,801,80):
  var west=-160 if z< -480 else -400 if z< -320 else -720 if z==-320 else -880 if z<=320 else -560 if z<480 else -400
  var east=240 if z< -480 else 800 if z< -240 else 640 if z<=0 else 560 if z<=240 else 320 if z<=560 else 160
  if z in [-720,-560,160,480,720]:east-=80
  if z==-160:west=-960
  if z==0:west=-960
  if z in [-160,-80]:
   avenues.append([[west,z],[-160,z]])
   avenues.append([[-80,z],[east,z]])
  else:avenues.append([[west,z],[east,z]])
 links=[
  [[-1000,224],[-843,108],[-688,72],[-560,80],[-480,0]],
  [[-960,0],[-945,-135],[-862,-230],[-798,-352],[-650,-416],[-580,-553],[-362,-580],[-252,-870],[-140,-930],[240,-930],[240,-800]],
  [[-400,-480],[-400,-592],[-220,-680],[-160,-800]],
  [[-160,-640],[-140,-528],[-30,-504],[0,-400]],
  [[240,-800],[432,-804],[554,-724],[800,-732],[1000,-870]],
  [[240,-480],[240,-656],[454,-656],[540,-565],[820,-565],[1000,-730]],
  [[240,-400],[355,-504],[624,-516],[800,-480],[934,-512]],
  [[560,-240],[677,-220],[767,-30],[904,0],[1000,0]],
  [[560,0],[652,0],[712,-140],[896,-214],[1000,-218]],
  [[-880,320],[-876,474],[-738,474],[-712,324],[-560,320]],
  [[-720,320],[-714,152],[-560,80]],
  [[-560,320],[-464,408],[-448,681],[-576,808],[-286,848],[-240,800]],
  [[-400,400],[-408,297],[-176,144],[-160,80]],
  [[-240,800],[-284,860],[-470,903]],
  [[0,800],[127,786],[334,499],[408,288],[480,240]],
  [[80,240],[202,199],[337,259],[495,281],[626,458],[838,506]],
  [[-1000,772],[-855,610],[-725,608],[-773,760],[-914,693],[-940,570],[-824,488],[-765,551],[-816,640],[-940,650],[-1000,586]],
  [[0,400],[136,401],[220,307],[280,315],[315,405],[240,480]],
  [[-880,320],[-975,404],[-964,580],[-1000,695]],
  [[400,1000],[404,698],[532,501],[693,506],[778,620],[936,582],[1000,519]]]
 for i in links.size():links[i]=bends(links[i])
 for r in avenues:corridor(r,1)
 for r in links:corridor(r,1)
 corridor(river,9,true)
 corridor(BRIDGE,2)
 corridor(belt,3)
 corridor(rail,2)

# Terrain and mesh share the same grid samples and triangle diagonal.
const RIDGE=Rect2(-1000,-1000,424,368)
const PIT=Rect2(776,328,160,160)
func relief(p):
 if p.x<0:
  var r=((p-Vector2(-794,-830))*Vector2(1,1.22)).length()
  var shelf=1-smoothstep(52,192,r)
  return shelf*(10+1.4*sin(.05*p.x+.03*p.y)+1.6*cos(.075*p.y-.04*p.x))
 var delta=p-Vector2(853,410)
 var r=(delta*Vector2(1,1.12)).length()+2*sin(delta.angle()*5)
 return -4*(1-smoothstep(52,64,r))-6*(1-smoothstep(30,44,r))-5*(1-smoothstep(10,23,r))

func height(p):
 if not RIDGE.has_point(p) and not PIT.has_point(p):return 0.0
 var base=(p/4).floor()*4
 var f=(p-base)/4
 var a=relief(base)
 var b=relief(base+Vector2(4,0))
 var c=relief(base+Vector2(0,4))
 if f.x+f.y<=1:return a+(b-a)*f.x+(c-a)*f.y
 var d=relief(base+Vector2(4,4))
 return d+(c-d)*(1-f.x)+(b-d)*(1-f.y)

func land_mesh(patch):
 # Subdivide only the two relief patches. Flat streets use two triangles per slab.
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var slabs=[Rect2(-576,-1000,1576,368),Rect2(-1000,-632,2000,960),
  Rect2(-1000,328,1776,160),Rect2(936,328,64,160),Rect2(-1000,488,2000,512)]
 if patch!=null:
  slabs.clear()
 for area in [patch] if patch!=null else []:
  for x in range(area.position.x,area.end.x,4):
   for z in range(area.position.y,area.end.y,4):slabs.append(Rect2(x,z,4,4))
 for slab in slabs:
  var a=slab.position
  var b=a+Vector2(slab.size.x,0)
  var c=a+Vector2(0,slab.size.y)
  for p in [a,b,c,b,slab.end,c]:
   mesh.set_uv((p+EXTENT)/(2*EXTENT))
   mesh.add_vertex(Vector3(p.x,height(p),p.y))
 mesh.index()
 mesh.generate_normals()
 return mesh.commit()
func cell(p):return Vector2i((p/STEP).round())
func open(p):
 var v=cell(p)
 return grid.is_in_boundsv(v) and not grid.is_point_solid(v)
func clear_run(a,b,_vehicle):
 # Walk every crossed cell. Fixed-distance samples can miss a building corner.
 var v=cell(a)
 var end=cell(b)
 var delta=b-a
 var step=Vector2i(delta.sign())
 var edge=(Vector2(v)+Vector2(step)*.5)*STEP-a
 var tx=edge.x/delta.x if step.x else INF
 var ty=edge.y/delta.y if step.y else INF
 var dx=STEP/absf(delta.x) if step.x else INF
 var dy=STEP/absf(delta.y) if step.y else INF
 while v!=end:
  if v.y==end.y or (v.x!=end.x and tx<ty):
   v.x+=step.x
   tx+=dx
  else:
   v.y+=step.y
   ty+=dy
  if not grid.is_in_boundsv(v) or grid.is_point_solid(v):return false
 return true
func occluded(a,b):return not clear_run(a,b,false)
func steer(u,g):
 var dest=cell(g)
 if u.p.distance_to(g)<28 and clear_run(u.p,g,false):return g
 if u.route_to!=dest or u.path.is_empty() or u.p.distance_to(Vector2(u.path.front()))>20:
  u.route_to=dest
  u.path=[]
  var start=cell(u.p)
  if grid.is_point_solid(dest):
   for radius in range(1,12):
    for j in 16:
     var near=dest+Vector2i((Vector2.from_angle(j*PI/8)*radius).round())
     if grid.is_in_boundsv(near) and not grid.is_point_solid(near):
      dest=near
      break
    if not grid.is_point_solid(dest):break
  var previous=Vector2(start)*STEP
  for v in grid.get_id_path(start,dest,true):
   if v==start:continue
   var next=Vector2(v)*STEP
   while previous.distance_to(next)>12:
    previous=previous.move_toward(next,10)
    u.path.append(previous)
   u.path.append(next)
   previous=next
 while not u.path.is_empty() and u.p.distance_to(u.path.front())<1.2:u.path.pop_front()
 if u.path.is_empty():return u.p
 for i in range(mini(3,u.path.size()-1),0,-1):
  # Never skip beyond the 20 m stale-route check on the next tick.
  if u.p.distance_squared_to(u.path[i])>16*16:continue
  if clear_run(u.p,u.path[i],false):
   u.path=u.path.slice(i)
   break
 if not clear_run(u.p,u.path.front(),false):
  u.path.clear()
  return Vector2(cell(u.p))*STEP
 return Vector2(u.path.front())

func corridor(route,width,wet=false):
 for i in range(1,route.size()):
  var a=pos(route[i-1])
  var b=pos(route[i])
  for j in ceili(a.distance_to(b)/3.0)+1:
   var center=cell(a.move_toward(b,j*3))
   for x in range(-width,width+1):
    for z in range(-width,width+1):
     var id=center+Vector2i(x,z)
     if x*x+z*z>width*width or not grid.is_in_boundsv(id):continue
     grid.set_point_solid(id,wet)
     if wet:water[id]=true
     else:
      water.erase(id)
      roads[id]=true

func build(p,w,h,d,type):
 if type!=3:
  for a in NODES+BLOCK_RESERVES+UTILITY_RESERVES:
   if p.distance_to(pos(a))<maxf(w,d)*.65+9:return
  if abs(p.x)>770 and abs(p.y)<118:return
  if abs(p.x-388)<64 and abs(p.y+686)<24:return
  if abs(p.x-528)<48 and abs(p.y+691)<28:return
  if abs(p.x-386)<76 and abs(p.y+628)<26:return
  if abs(p.x-698)<95 and abs(p.y+590)<72:return
 var ext=Vector2i(ceili(w/8),ceili(d/8))
 for x in range(-ext.x,ext.x+1):
  for z in range(-ext.y,ext.y+1):
   var v=cell(p)+Vector2i(x,z)
   if roads.has(v) or grid.is_point_solid(v):return
 for x in range(-ext.x,ext.x+1):
  for z in range(-ext.y,ext.y+1):
   var v=cell(p)+Vector2i(x,z)
   grid.set_point_solid(v)
 for side in [-1,1]:
  for j in range(-ext.x,ext.x+1):shelter[p+Vector2(j,side*(ext.y+1))*STEP]=true
 if type==3:
  var door=p+Vector2(0,16)
  lots.append(door)
  towers[door]=h
 else:structures.append([p,w,h,d,type])
 if h>9:
  for x in range(-4,5):
   for y in range(-4,5):
    var id=Vector2i((p/24).round())+Vector2i(x,y)
    var dist=p.distance_to(Vector2(id)*24)
    skyline[id]=maxf(skyline.get(id,0),h+8-maxf(0,dist-40)*.65)

func _init():
 grid.region=Rect2i(-250,-250,501,501)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.jumping_enabled=true
 grid.update()
 network()
 for a in TOWERS:build(pos(a),22,a[2],22,3)
 var rng=RandomNumberGenerator.new()
 rng.seed=510
 for x in range(-840,881,80):
  for z in range(-840,881,80):
   var p=Vector2(x,z)
   if (x< -240 and z< -320) or (x>480 and z>240) or (abs(x)>720 and abs(z)<160):continue
   if abs(x+120)<42 and abs(z+120)<100 or p.distance_to(Vector2(-616,568))<108:continue
   if towers.has(p+Vector2(0,16)):continue
   if x>=-360 and x<=200 and z>=-360 and z<=200:
    if (x+z)%240==0:
     for d in [-1,1]:build(p+Vector2(16*d,0),20,rng.randi_range(3,7)*3,40,1)
    else:build(p+Vector2(rng.randi_range(-2,2),rng.randi_range(-2,2))*4,rng.randi_range(6,10)*4,rng.randi_range(3,7)*3,rng.randi_range(6,10)*4,1)
   elif (x>240 and z< -320) or (x< -480 and z>240) or z>720:
    build(p,40,8,28,2)
   else:
    for dx in [-16,16]:
     for dz in [-16,16]:
      if rng.randf()>.14:build(p+Vector2(dx,dz),12,rng.randi_range(1,2)*3,10,0)
 # Infill on the winding streets and narrow lanes.
 for z in range(-864,825,24):
  for x in range(-904,821,24):
   var p=Vector2(x,z)
   if abs(x+80)<320 and abs(z+80)<320:continue
   if p.distance_to(Vector2(-616,568))<115 or p.distance_to(Vector2(-234,525))<68:continue
   if x>300 and z< -360 or (x>440 and z>220) or (x< -520 and z>200):continue
   if rng.randf()<.24:continue
   for v in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
    if roads.has(cell(p)+v*5) or roads.has(cell(p)+v*6):
     build(p,12,3 if rng.randf()<.72 else 6,10,0)
     break
 # Keep large fixed industrial structures and deep water impassable.
 for obstacle in [[Vector2(-234,525),39],[Vector2(853,410),66],[Vector2(669,-615),20],[Vector2(725,-615),20],[Vector2(669,-565),20],[Vector2(725,-565),20],[Vector2(342,-686),11],[Vector2(368,-686),11],[Vector2(394,-686),11],[Vector2(420,-686),11]]:
  var c=cell(obstacle[0])
  var radius=ceili(obstacle[1]/4.0)
  for x in range(-radius,radius+1):
   for z in range(-radius,radius+1):
    if x*x+z*z<=radius*radius:grid.set_point_solid(c+Vector2i(x,z))
 for j in 23500:
  var p=Vector2(rng.randf_range(-995,995),rng.randf_range(-995,995))
  if (abs(p.x+120)<35 and abs(p.y+120)<75) or not open(p) or roads.has(cell(p)) or p.distance_to(Vector2(850,422))<112 or p.distance_to(Vector2(-616,568))<82:continue
  if abs(p.x-388)<65 and abs(p.y+686)<26 or abs(p.x-698)<95 and abs(p.y+590)<72:continue
  if abs(p.x)>768 and abs(p.y)<110:continue
  if p.distance_to(Vector2(-234,525))<52:continue
  var rural=(p.x< -300 and p.y< -380) or p.x< -888 or p.y>875 or p.y< -888
  if not rural and rng.randf()>.48:continue
  if p.x>400 and (p.y< -480 or p.y>364) and rng.randf()>.09:continue
  trees.append(p)

func vehicle(k,p,yaw,n):
 var paint=["b4b5aa","424a51","924e45","4e6672","a7a196","363639"][n%6]
 k.box(p.x,.62,p.y,4.55,.95,1.9,paint,yaw)
 k.box(p.x,1.25,p.y,2.87,.61,1.8,"273339",yaw)
 k.box(p.x,1.59,p.y,2.29,.12,1.74,paint,yaw)
 for d in [-1,1]:
  var q=p+Vector2.from_angle(-yaw)*d*1.45
  k.box(q.x,.37,q.y,.77,.73,2.02,"272627",yaw)

func districts(k):
 # Guardrails and concrete abutments on the river crossing.
 for i in range(1,BRIDGE.size()):
  var a=pos(BRIDGE[i-1])
  var b=pos(BRIDGE[i])
  var dir=a.direction_to(b)
  for side in [-1,1]:
   var mid=(a+b)*.5+dir.orthogonal()*side*6.7
   k.box(mid.x,.67,mid.y,a.distance_to(b),.37,.39,"aba89d",-dir.angle())
   for j in int(a.distance_to(b)/7):
    var p=a+dir*(j*7)+dir.orthogonal()*side*6.7
    k.box(p.x,.46,p.y,.28,.92,.28,"726f64")
 # Freight terminal with container stacks and a gantry.
 for row in 4:
  for j in 7:
   var x=778+row*9
   var z=-138+j*14
   for level in 1+(row+j)%3:
    k.box(x,level*2.7+1.35,z,2.6,2.65,12,["934e36","415e67","727768","bc9759"][(j+level)%4])
    k.box(x,level*2.7+2.71,z,2.5,.1,11.9,"949187")
 for x in [768,816]:
  for z in [-122,-98]:k.box(x,7,z,1.1,14,1.1,"bd853b")
  k.box(x,14,-110,2,1,26,"b87e32")
 for z in [-121,-99]:k.box(792,15,z,55,2,1.3,"d29c50")
 # Circular settling tanks, walkways and pipe galleries.
 for x in [669,725]:
  for z in [-615,-565]:
   k.part(Vector3(x,2,z),Vector3(43,4,43),"aba89b",2)
   k.part(Vector3(x,4.06,z),Vector3(40,.17,40),"32515a",2)
   k.box(x,4.45,z,43,.57,1.5,"c3bdae",.38)
   k.part(Vector3(x,4.65,z),Vector3(4,1,4),"968a74",2)
 for i in 3:k.box(395,2.4,-669+i*1.5,145,.92,.86,"b2ad9e")
 for i in 13:k.box(329+i*11,1,-668,1,2,6,"726e64")
 for i in 4:
  var x=342+26*i
  k.part(Vector3(x,10.38,-686),Vector3(19,.35,19),"dfdbcc",2)
  for j in 4:k.part(Vector3(x,2+j*2,-686),Vector3(21.3,.18,21.3),"94958f",2)
 # Service compound just beyond each build pad.
 for side in [-1,1]:
  for sign_z in [-1,1]:
   for i in 9:
    var x=side*(810+i*8)
    k.box(x,.84,(39 if sign_z>0 else -70),7.8,1.68,.26,"969182")
    k.box(x,1,(39 if sign_z>0 else -70),.24,2,.36,"534f48")
    if i%4==0:
     k.box(x,3,(39 if sign_z>0 else -70),.2,6,.2,"545556")
     k.box(x,6,(39 if sign_z>0 else -70),1,.3,1,"d6cf9c")
   for i in 5:vehicle(k,Vector2(side*(852+i*5),(31 if sign_z>0 else -76)),PI*.5,i)
   for j in 10:
    var x=side*(772+13*j)
    var z=sign_z*((50 if sign_z>0 else 82)+sin(j)*6)
    k.plant_origin=Vector2(x,z)
    k.box(x,2,z,.4,4,.4,"6a5141")
    k.part(Vector3(x,6,z),Vector3(7,8,7),"72824a",4)
    k.plant_origin=null
 for i in 5:
  var x=508+i*10
  k.part(Vector3(x,9,-691),Vector3(6,18,6),"adb2a8",2)
  k.part(Vector3(x,18,-691),Vector3(6,.8,6),"777f80",2)
  k.box(x,14,-685,1,1,11,"c2b7a3")
 k.box(528,14,-679,43,.65,1,"b0a389")
 for j in 9:
  var x=338+12*j
  k.box(x,1.5,-628,6,3,11,["95785c","7c8891","99593d"][j%3])
  k.box(x,3,-628,6.4,.24,11.5,"b8afa0")
 # Stadium floodlights, terraced seating and two goals.
 for x in [-663,-569]:
  for z in [515,621]:
   k.box(x,9,z,.6,18,.6,"95968b")
   k.box(x,18,z,6,2,.65,"bcc1b4")
 for d in [-1,1]:
  k.box(-616,3,568+d*50,7,.2,.2,"e5dab1")
  for x in [-619,-613]:k.box(x,3.5,568+d*50,.17,7,.17,"e5dab1")
 # Street lights, verge planting and recessed storefronts.
 for x in range(-320,241,80):
  for z in range(-320,241,80):
   for side in [-1,1]:
    var px=x+side*10
    var pz=z+side*9
    k.box(px,3.4,pz,.17,6.8,.17,"494d4c")
    k.box(px,6.8,pz-side*.86,.4,.22,2.1,"8f9696")
    for j in 3:
     var tree=Vector2(x+side*11,z+18+j*19)
     if not open(tree) or roads.has(cell(tree)):continue
     k.plant_origin=tree
     k.box(tree.x,1.9,tree.y,.29,3.8,.29,"635241")
     k.part(Vector3(tree.x,4.6,tree.y),Vector3(4.4,5.4,4.4),"64793b",4)
     k.plant_origin=null

func render(parent,k):
 # One mipmapped ground surface replaces thousands of road and marking meshes.
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=load_map("riverbend")
 mat.albedo_color=Color("999a99")
 mat.roughness=.94
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 for patch in [null,RIDGE,PIT]:
  var ground=MeshInstance3D.new()
  var plane=land_mesh(patch)
  plane.surface_set_material(0,mat)
  ground.mesh=plane
  ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(ground)
 var span=k.tile_span
 k.tile_span=48.0
 districts(k)
 # Athletics oval, terraced quarry and northern refinery tanks.
 for j in 95:
  var q=Vector2(853,410)+Vector2.from_angle(j*2.4)*(83+12*sin(j*.84))
  k.part(Vector3(q.x,.6,q.y),Vector3(7+sin(j)*4,2+cos(j),6),"9f917e",3)
 for i in 3:
  k.box(751+i*9,2,416,6,4,13,"b8893e")
  k.box(751+i*9,4.3,419,5,1.6,6,"605c4e")
 k.part(Vector3(-616,.14,568),Vector3(104,.1,142),"a35f4a",2)
 k.part(Vector3(-616,.21,568),Vector3(84,.1,122),"628c45",2)
 for i in 11:k.box(-616,.28,518+i*10,42,.04,.24,"d6dabc")
 for d in [-1,1]:
  for j in 5:k.box(-616+d*(55+j*2),1+j*.6,568,2.4,2+j*1.2,70,"9faaa6")
 for j in 4:
  k.part(Vector3(342+26*j,5,-686),Vector3(21,10,21),"d6d1bf",2)
  k.part(Vector3(342+26*j,10,-686),Vector3(22,.45,22),"918f85",2)
 for t in structures:
  var p=t[0]
  k.plant_origin=p+Vector2(10000,10000)
  var w=t[1]
  var h=t[2]
  var d=t[3]
  var n=absi(hash(p))
  k.box(p.x,.055,p.y,w+.7,.26,d+.7,"77736c")
  k.box(p.x,h*.5,p.y,w,h,d,["b09f85","b8b4a5","a38c73","949896"][n%4])
  var roof=["75544a","535860","8e7662","6a665e","a49278"][n%5] if t[4]==0 else "999994"
  if t[4]>0:k.box(p.x,h+.13,p.y,w+.7,.36,d+.7,roof)
  if t[4]>0:
   if t[4]==2:
    for bay in [-1,0,1]:
     k.box(p.x+bay*8,2.35,p.y+d*.5+.19,5,4.7,.22,"666c68")
     k.box(p.x+bay*8,4.9,p.y+d*.5+.74,5.6,.32,1.9,"d0c7ab")
     for marker in [-1,1]:k.box(p.x+bay*8+marker*2.7,.65,p.y+d*.5+.8,.26,1.3,.29,"e1ad43")
   for j in 1+n%4:
    k.box(p.x+w*.18,h+.8,p.y+j*3-6,5,1.4,2.4,"bbbdb6")
    k.box(p.x+w*.18,h+1.55,p.y+j*3-6,4.4,.12,1.92,"464e50")
   k.box(p.x-w*.26,h+1.35,p.y+d*.18,6,2.7,6,"827e77")
   for side in [-1,1]:
    k.box(p.x,h+.4,p.y+side*d*.5,w,.72,.35,"cec8b7")
    k.box(p.x+side*w*.5,h+.4,p.y,.35,.72,d,"cec8b7")
    k.box(p.x,3,p.y+side*(d*.5+1),w*.8,.32,2.2,["865148","36535b","b7864f"][n%3])
    for x in range(2,w,4):k.box(p.x+x-w*.5,h*.5,p.y+side*d*.5,.4,h,.42,"d1c5b3")
  else:
   var rise=1.9+(n%3)*.38
   k.part(Vector3(p.x,h+rise*.5,p.y),Vector3(d+1.25,rise,w+1.3),roof,6,PI*.5)
   k.box(p.x-3,h+rise*.59,p.y-2,.81,rise*1.5,.94,"79564a")
   k.box(p.x,h+rise,p.y,w+1.25,.26,.34,"61534c")
   var side=1 if n%2 else -1
   k.box(p.x,1.28,p.y+side*6,4,2.56,2.3,"a4957c")
   k.box(p.x,2.64,p.y+side*6,4.5,.24,2.9,roof)
   k.box(p.x,1.1,p.y+side*7.2,1.2,2.2,.22,"524035")
   if n%3 and not (PLANTS+FACILITIES).any(func(a):return pos(a).distance_squared_to(p)<484):
    var park=p+Vector2(4,side*9)
    if open(park) and not roads.has(cell(park)):vehicle(k,park,PI/2,n)
   if n%4!=0:k.box(p.x-9*side,.85,p.y,.81,1.7,13+n%6,"49572f")
   if n%3==0:k.box(p.x+3,1.2,p.y-side*7,5,2.4,4,"868778")
  for side in [-1,1]:
   for level in range(2,h,3):
    k.box(p.x,level,p.y+side*d*.5,w*.78,1.25,.15,["354952","475659","334047"][(n+level)%3])
    if t[4]==0:
     for j in [-1,1]:k.box(p.x+j*3,level,p.y+side*d*.5,1.48,1.35,.22,"b3a892")
    if t[4]==1:k.box(p.x+side*w*.5,level,p.y,.16,1.2,d*.9,"384951")
   k.box(p.x-w*.27,1.25,p.y+side*d*.5,1.6,2.5,.25,"514d46")
 k.plant_origin=null
 # Crosswalks, curbside parking and the paths through Central Park.
 for x in range(-320,241,80):
  for z in range(-320,241,80):
   for d in [-1,1]:
    for j in range(-4,5,2):
     k.box(x+j,.069,z+d*7,1,.035,2.5,"c7c1af")
     k.box(x+d*7,.069,z+j,2.5,.035,1,"c7c1af")
    for j in 4:
     var q=Vector2(x+14+j*13,z+d*8)
     if (PLANTS+FACILITIES).any(func(a):return pos(a).distance_squared_to(q)<220):continue
     if not open(q) or int(q.x+q.y)%3==0 or (abs(q.x+120)<40 and abs(q.y+120)<80):continue
     vehicle(k,q,0,absi(hash(q)))
 for d in [-1,1]:
  k.box(-120,.062,-120,3,.06,150,"c6b792",d*.39)
  for j in 11:
   k.plant_origin=Vector2(-120+d*28,-185+j*13)
   k.box(-120+d*28,.94,-185+j*13,.7,1.8,.7,"584534")
   k.part(Vector3(-120+d*28,4,-185+j*13),Vector3(6,7,6),"465d2f",3)
   k.plant_origin=null
 k.part(Vector3(-120,.35,-120),Vector3(18,.64,18),"cec6af",2)
 k.part(Vector3(-120,.7,-120),Vector3(16,.08,16),"428494",2)
 for p in trees:
  if (PLANTS+FACILITIES).any(func(a):return pos(a).distance_squared_to(p)<361):continue
  var n=absi(hash(p))
  var h=4.8+(n%77)*.09
  var shade=["657a49","82944c","748a48","52663d","98a25b","708944"][n%6]
  k.plant_origin=p
  var ground_y=height(p)
  k.box(p.x,ground_y+h*.26,p.y,.43,h*.52,.43,"554437")
  k.part(Vector3(p.x,ground_y+h*.74,p.y),Vector3(h*.76,h*.86,h*.76),shade,5 if n%5==0 else 4)
  if n%5 in [1,3]:
   k.part(Vector3(p.x+sin(n)*h*.27,ground_y+h*.61,p.y+cos(n)*h*.27),Vector3.ONE*h*.57,shade,4)
  k.plant_origin=null
 k.flush(parent)
 k.tile_span=span

func tower(node,k,h):
 # Wall anchor is the street entrance, 16 m south of the roof centre.
 k.box(0,h*.5,-16,22,h,22,"37525f")
 for d in [-1,1]:
  for floor_y in range(1,h,3):
   k.box(0,floor_y,-16+d*11,22.5,.47,.4,"a3a5a0")
   k.box(d*11,floor_y,-16,.4,.47,22.5,"a3a5a0")
  for j in range(-10,11,4):
   k.box(j,h*.5,-16+d*11,.31,h,.5,"838f90")
   k.box(d*11,h*.5,j-16,.5,h,.31,"838f90")
  k.box(d*11,h+.45,-16,.36,.9,22,"a5aba8")
  k.box(0,h+.45,-16+d*11,22,.9,.36,"a5aba8")
  k.box(2*d,h+.07,-16,.85,.13,7,"ffeeb8")
  for z in [-26,-6]:k.box(10*d,h+.87,z,.5,.75,.5,"f58e48")
 k.box(0,2,-4,6,4,2,"1a282d")
 k.box(0,4,-3,8,.42,5,"b4b5b1")
 k.box(0,h-.12,-16,22,.25,22,"626c6c")
 k.box(0,h+.07,-16,4,.13,.85,"ffeeb8")
 for i in 32:
  var a=i*TAU/32
  k.box(6*sin(a),h+.07,-16+6*cos(a),1.23,.13,.32,"ffc75c",a)
 k.box(-8,h+1.4,-24,4,2.8,3,"afada0")
 for i in 3:k.box(8,h+.62,-23+i*2,2,1.2,1.6,"90999a")
 k.flush(node)
