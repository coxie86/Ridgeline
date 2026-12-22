extends RefCounted
# Riverbend. North is -Z. All coordinates are metres from the map centre.
const EXTENT=Vector2(1000,1000)
const NODES=[[0,-400],[-104,-120],[0,400],[-560,80],[560,-80]]
const NAMES=["Civic Exchange","Central Park","South Gate","West Market","Freight Yard"]
const PLANTS=[[-640,-240],[640,-320],[-400,0],[400,0],[-640,320],[640,240],[-160,-640],[160,-640],[-160,640],[160,640]]
const FACILITIES=[[-480,-400],[480,-640],[-720,400],[800,480]]
const RIVER=[[-424,-1000],[-376,-864],[-400,-752],[-568,-640],[-672,-504],[-784,-448],[-896,-368],[-1000,-136]]
const BELT=[[-1000,440],[-862,596],[-760,800],[-580,900],[-120,900],[80,840],[304,568],[560,232],[736,-56],[1000,-488]]
const RAIL=[[1000,-600],[840,-380],[744,-212],[648,0],[520,188],[256,520],[56,784],[-72,1000]]
const BRIDGE=[[-1000,-616],[-712,-464],[-400,-320]]
const TOWERS=[[-280,-280,39],[-120,-360,54],[40,-280,42],[-200,-200,48],[120,-200,36],[-40,-120,60],[-200,-40,36],[40,-40,48],[-280,40,45],[-120,120,39],[120,120,51],[200,40,33]]
const SHEDS=[]
const STEP=4
var grid=AStarGrid2D.new()
var lots=[]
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
static func line(c,o,s,route,col,width):
 var pts=PackedVector2Array()
 for a in route:pts.append(o+pos(a)*s)
 c.draw_polyline(pts,Color(col),maxf(1,width*s.x))
static func chart(c,o,s):
 c.draw_rect(Rect2(o-EXTENT*s,EXTENT*s*2),Color("425940"))
 c.draw_rect(Rect2(o+Vector2(-880,-800)*s,Vector2(1680,1600)*s),Color("696f64"))
 c.draw_rect(Rect2(o+Vector2(-400,-400)*s,Vector2(640,640)*s),Color("434c51"))
 for i in range(-800,881,80):
  line(c,o,s,[[i,-800 if i>=-240 else -320],[i,800]],"96988b",8)
  line(c,o,s,[[-880 if i>=-320 else -240,i],[800,i]],"96988b",8)
 line(c,o,s,RIVER,"286581",72)
 line(c,o,s,RAIL,"363f40",17)
 for r in [BRIDGE,BELT]:line(c,o,s,r,"d2b481",20)
 c.draw_rect(Rect2(o+Vector2(-144,-200)*s,Vector2(80,160)*s),Color("639654"))
 for a in TOWERS:c.draw_circle(o+pos(a)*s,maxf(1.5,13*s.x),Color("75e7f7"))
 c.draw_circle(o+Vector2(850,422)*s,76*s.x,Color("ab8964"))
 c.draw_circle(o+Vector2(-616,568)*s,51*s.x,Color("7dab63"))

func height(_p):return 0.0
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
 for i in range(-800,881,80):
  avenues.append([[i,-880 if i>=-240 else -320],[i,800 if i<400 else 240]])
  avenues.append([[-880 if i>=-320 else -240,i],[800 if i<=240 else 400,i]])
 for r in avenues:corridor(r,1)
 corridor(RIVER,9,true)
 corridor(BRIDGE,2)
 corridor(BELT,3)
 corridor(RAIL,2)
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
 for j in 7200:
  var p=Vector2(rng.randf_range(-995,995),rng.randf_range(-995,995))
  if (abs(p.x+120)<35 and abs(p.y+120)<75) or not open(p) or roads.has(cell(p)) or p.distance_to(Vector2(850,422))<112 or p.distance_to(Vector2(-616,568))<82:continue
  trees.append(p)

func ribbon(k,route,width,y,col,mark=false):
 for i in range(1,route.size()):
  var a=pos(route[i-1])
  var b=pos(route[i])
  var p=(a+b)*.5
  var angle=-a.angle_to_point(b)
  k.box(p.x,y-.08,p.y,a.distance_to(b)+width*.24,.16,width,col,angle)
  if mark:
   for j in floori(a.distance_to(b)/14):
    var q=a.move_toward(b,j*14+5)
    k.box(q.x,y+.01,q.y,5,.025,.22,"efe0aa",angle)

func render(parent,k):
 k.box(0,-.3,0,2000,.6,2000,"63724c")
 k.box(-80,.001,-80,640,.012,640,"928e82")
 k.box(-120,.01,-120,66,.03,146,"688442")
 for r in avenues:ribbon(k,r,10,.04,"494d4e",true)
 ribbon(k,RIVER,78,.075,"335969")
 ribbon(k,RIVER,62,.08,"30546a")
 ribbon(k,BRIDGE,16,.11,"696868",true)
 ribbon(k,BELT,23,.09,"545759",true)
 ribbon(k,RAIL,14,.12,"716558")
 for j in range(1,RAIL.size()):
  var a=pos(RAIL[j-1])
  var b=pos(RAIL[j])
  var p=(a+b)*.5
  for d in [-4,-2,2,4]:
   var q=p+a.direction_to(b).orthogonal()*d
   k.box(q.x,.16,q.y,a.distance_to(b),.13,.22,"b4ad9b",-a.angle_to_point(b))
 # Athletics oval, terraced quarry and northern refinery tanks.
 for i in 6:
  k.part(Vector3(850,.1+i*.08,422),Vector3(194-23*i,.25,214-25*i),["97816a","796659"][i%2],2)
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
  var w=t[1]
  var h=t[2]
  var d=t[3]
  var n=absi(hash(p))
  k.box(p.x,.01,p.y,w+5,.1,d+5,"999688")
  k.box(p.x,h*.5,p.y,w,h,d,["b09f85","b8b4a5","a38c73","949896"][n%4])
  var roof=["75544a","535860","8e7662","6a665e","a49278"][n%5] if t[4]==0 else "999994"
  k.box(p.x,h+.13,p.y,w+.7,.36,d+.7,roof)
  if t[4]>0:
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
   k.box(p.x-3,h+.84,p.y-2,1,.99,1,"6b5551")
  for side in [-1,1]:
   for level in range(2,h,3):
    k.box(p.x,level,p.y+side*d*.5,w*.78,1.1,.15,"33444b")
    if t[4]==1:k.box(p.x+side*w*.5,level,p.y,.16,1.2,d*.9,"384951")
   k.box(p.x-w*.27,1.25,p.y+side*d*.5,1.6,2.5,.25,"514d46")
 # Crosswalks, curbside parking and the paths through Central Park.
 for x in range(-320,241,80):
  for z in range(-320,241,80):
   for d in [-1,1]:
    for j in range(-4,5,2):
     k.box(x+j,.069,z+d*7,1,.035,2.5,"c7c1af")
     k.box(x+d*7,.069,z+j,2.5,.035,1,"c7c1af")
    for j in 4:
     var q=Vector2(x+14+j*13,z+d*8)
     if not open(q) or int(q.x+q.y)%3==0:continue
     k.box(q.x,.66,q.y,4.5,1.1,2,["a6a59b","353b42","7c4540","536672"][absi(hash(q))%4])
     k.box(q.x,1.39,q.y,2.6,.62,1.85,"303b40")
     k.box(q.x,1.74,q.y,2.22,.08,1.88,"878985")
 for d in [-1,1]:
  k.box(-120,.062,-120,3,.06,150,"c6b792",d*.39)
  for j in 11:
   k.box(-120+d*28,.94,-185+j*13,.7,1.8,.7,"584534")
   k.part(Vector3(-120+d*28,4,-185+j*13),Vector3(6,7,6),"465d2f",3)
 k.part(Vector3(-120,.35,-120),Vector3(18,.64,18),"cec6af",2)
 k.part(Vector3(-120,.7,-120),Vector3(16,.08,16),"428494",2)
 for p in trees:
  var h=4+fmod(abs(p.x+p.y),5)
  k.box(p.x,h*.25,p.y,.53,h*.5,.53,"554437")
  k.part(Vector3(p.x,h*.78,p.y),Vector3(h*.65,h*.84,h*.65),["395634","556633","496039"][int(h)%3],3)
 k.flush(parent)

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
