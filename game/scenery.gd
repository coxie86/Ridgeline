extends "res://models.gd"

func beam(a,b,width,color):
 var length=a.distance_to(b)
 if length<.001:return
 var axis=(b-a)/length
 var cross=axis.cross(Vector3.FORWARD if abs(axis.z)<.99 else Vector3.RIGHT).normalized()
 var basis=Basis(cross,axis,cross.cross(axis)) * Basis.from_scale(Vector3(width,length,width))
 if not batches.has(0):batches[0]=[]
 batches[0].append([Transform3D(basis,(a+b)*.5),Color(color).srgb_to_linear()])

func ambulance(node,side):
 var paint="e2e4db"
 var red="bc3027"
 box(0,.48,0,3.9,.32,1.74,INK)
 box(-.63,1.34,0,2.55,1.68,1.86,paint)
 box(1.1,1.08,0,1.08,1.13,1.8,paint)
 box(1.12,1.49,0,1.1,.55,1.82,"203842")
 box(1.1,1.82,0,1.25,.14,1.85,paint)
 box(1.81,.84,0,.54,.55,1.75,paint)
 box(2.1,.77,0,.06,.31,.8,INK)
 box(-.66,2.2,0,1.34,.035,.4,red)
 box(-.66,2.21,0,.4,.035,1.32,red)
 for d in [-1,1]:
  box(-.61,1.42,.94*d,1.1,.31,.04,red)
  box(-.61,1.42,.94*d,.31,1.09,.04,red)
  box(-.65,.74,.94*d,2.6,.12,.04,TEAM[side])
  box(2.1,.87,d*.64,.07,.2,.32,"fff6ab")
  box(-1.94,1.1,d*.74,.09,.28,.16,red)
  box(1.13,1.97,d*.38,.27,.18,.66,"338aff" if d==1 else red)
  for x in [-1.18,1.23]:
   box(x,.41,d*.86,.82,.58,.36,"171e23",0)
   box(x,.43,d*1.05,.4,.36,.08,"586367")
 flush(node)

func fallen(node,side):
 var suit="57634d" if side==0 else "725445"
 box(0,.17,0,.69,.34,.51,suit)
 box(.53,.17,0,.32,.33,.36,"917056")
 box(.65,.18,0,.23,.39,.42,TEAM[side])
 box(-.04,.34,0,.4,.12,.41,INK)
 for d in [-1,1]:
  box(-.76,.12,.18*d,.89,.23,.19,suit,d*.12)
  box(-1.21,.11,.23*d,.25,.22,.22,INK)
  box(.19,.12,.44*d,.61,.18,.16,suit,-d*.64)
 box(-.35,.09,.71,.93,.12,.09,"272628",.21)
 flush(node)

func hull(node,kind):
 if kind=="HT":node.scale=Vector3.ONE*1.23
 box(0,.24,0,3.2,.53,1.93,"282628")
 box(-.14,.73,0,2.93,.52,1.64,"453c32")
 for d in [-1,1]:
  box(-.1,.55,.95*d,3.32,.64,.34,"211f20")
  for i in 7:box(-1.48+i*.46,.87,.95*d,.34,.09,.35,"54463b")
 for i in 8:box(-1+i*.28,.99,.48,.08,.09,.62,"1b1c1e")
 box(.17,1.12,-.48,1.65,.53,1.27,"342f2d",.69)
 beam(Vector3(.37,1.27,-.54),Vector3(2.4 if kind=="ART" else 1.7,.21,-2.15),.21,"232021")
 for i in 6:
  box(2*cos(i*2.4),.12,1.8*sin(i*2.4),.48,.18,.26,"64422e",i)
 flush(node)

func collapse(p):
 for i in 14:
  var a=i*2.4
  var x=p.x+cos(a)*(i%4)*.56
  var z=p.z+sin(a)*(i%4)*.56
  box(x,p.y+.18,z,.88,.28+.22*(i%3),.61,"73645a" if i%2 else "554e49",a)
 for i in 4:
  box(p.x-1.45,p.y+.64,p.z-1.23+i*.64,.36,2.35-i*.53,.62,"877260")
 beam(p+Vector3(-1,1.65,-1),p+Vector3(1.5,.36,1),.22,INK)

func landscape_detail(parent,sim):
 rng.seed=816
 var ash=sim.ash
 var sites=sim.walls+sim.points+sim.supply.depots+sim.bases+sim.supply.yards[0]+sim.supply.yards[1]
 for i in 1650:
  var xy=Vector2(rng.randf_range(-149,149),rng.randf_range(-93,93))
  var road=ash.roads.has(xy.round()) if ash else (abs(xy.y-round(xy.y/66)*66)<3 or abs(abs(xy.x)-120)<3)
  if road or (not ash and abs(xy.x)<5) or not sim.passable(xy):continue
  if sites.any(func(a):return a.p.distance_squared_to(xy)<24):continue
  var pos=parent.world(xy)
  if i%23==0:
   collapse(pos)
   if i%2==0:
    box(pos.x+1,pos.y+1.4,pos.z-1,1.91,2.8,.32,"73695e")
    for j in 3:box(pos.x+.25+j*.6,pos.y+3,pos.z-1,.08,.8,.08,INK)
   continue
  var h=rng.randf_range(1.4,4.8)
  var living=(i%7==0 if ash else i%4!=0)
  if i%3:
   for j in 4:
    var v=pos+Vector3(.45*cos(j*2.4),0,.45*sin(j*2.4))
    part(v+Vector3.UP*.17,Vector3(.6,.48+(j%3)*.2,.64),("80814a" if ash else "466235") if living else "a38451",1,j)
   continue
  var trunk="504334" if living else "44382e"
  var crown=pos+Vector3(.18,h,0)
  beam(pos-Vector3.UP*.16,crown,.21,trunk)
  for j in 4:
   var tip=pos+Vector3(cos(j*2.4)*h*.31,h*(.55+j*.135),sin(j*2.4)*h*.31)
   beam(pos.lerp(crown,.33+.12*j),tip,.115,trunk)
   if living:
    part(tip,Vector3(h*.49,h*.46,h*.49),["52633b","667541","777d46"][j%3],3,j)
   else:beam(tip,tip+Vector3(.22,.52,.1),.075,trunk)
 # Utility poles, hazard stripes and roadside barriers at the settlements.
 for site in sim.walls:
  if site.side!=-1:continue
  var p=parent.world(site.p+Vector2(2.35,1.7))
  box(p.x,p.y+2,p.z,.15,4.2,.15,"504334")
  box(p.x,p.y+3.85,p.z,1.65,.12,.12,INK)
  for j in [-1,0,1]:
   box(p.x+j*.65,p.y+4,p.z,.14,.28,.14,"a3ae99")
   box(p.x+j*.46,p.y+.34,p.z+.66,.45,.68,.34,"cf9947" if j else INK)
 flush(parent)
