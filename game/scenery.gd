extends "res://models.gd"

func casualty(side,wounded):
 var suit="68745d" if not side else "866c53"
 for d in [-1,1]:
  var knee=Vector3(-.62,.16+(.14 if wounded and d==1 else 0),d*(.15 if wounded else .23))
  var foot=Vector3(-1.04,.114,d*(.18 if wounded else .32))
  shaft(Vector3(-.19,.18,.12*d),knee,.216,suit)
  shaft(knee,foot,.187,suit)
  part(knee,Vector3(.25,.225,.21),"555441",3)
  box(foot.x,.162,foot.z,.19,.286,.157,"352e26",d*.15)
  box(foot.x-.09,.162,foot.z,.04,.29,.16,INK)
 if wounded:part(Vector3(-.54,.409,.15),Vector3(.206,.04,.119),"78201b",3)

func casualty_chest(side,wounded):
 var suit="68745d" if not side else "866c53"
 part(Vector3(0,.218,0),Vector3(.85,.39,.494),suit,3)
 box(.04,.358,0,.487,.14,.39,"494d3d")
 for d in [-1,0,1]:box(-.083,.442,.113*d,.18,.08,.094,"85775a")
 part(Vector3(.487,.22,0),Vector3(.351,.365,.315),"af805e",3)
 part(Vector3(.59,.21,0),Vector3(.29,.408,.401),suit,3)
 box(.511,.389,0,.083,.061,.271,INK)
 box(.582,.411,0,.055,.026,.139,TEAM[side])
 for d in [-1,1]:
  var elbow=Vector3(-.052,.247,d*.32) if wounded else Vector3(.07,.132,.56*d)
  var hand=Vector3(-.25,.44,.094) if wounded and d==1 else elbow+Vector3(-.299,.004,-.032)
  if not wounded and d==1:hand=Vector3(.339,.11,.746)
  shaft(Vector3(.282,.24,d*.215),elbow,.157,suit)
  shaft(elbow,hand,.132,suit)
  part(hand,Vector3(.176,.127,.122),"3e382b",3)
 if not wounded:part(Vector3(.16,.434,.066),Vector3(.21,.035,.162),"702b21",3)

func fallen(node,side):
 bloodstain()
 casualty(side,false)
 casualty_chest(side,false)
 box(-.35,.09,.71,.93,.12,.09,"272628",.21)
 flush(node)

func hull(node,kind):
 part(Vector3(0,.012,0),Vector3(5.3,.032,3.7),"302723",2)
 for j in 9:
  var a=j*2.4
  box(2.26*cos(a),.13,1.92*sin(a),.24,.19,.36,INK,a)
 if TANK_SCALE.has(kind):node.scale=Vector3.ONE*TANK_SCALE[kind]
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
 if ash:ashfall_town(parent,ash)
 var sites=sim.walls+sim.points+sim.supply.depots+sim.bases+sim.supply.yards[0]+sim.supply.yards[1]
 for i in 5350:
  var xy=Vector2(rng.randf_range(-249,249),rng.randf_range(-249,249)) if ash else Vector2(rng.randf_range(-225,225),rng.randf_range(-253,253))
  var road=ash.roads.has(xy.round()) if ash else (abs(xy.y-sim.crossing(xy.y))<3 or abs(abs(xy.x)-180)<3)
  if ash and (ash.SHEDS.any(func(h):return abs(xy.x-h[0])<h[2]*.5+1 and abs(xy.y-h[1])<h[3]*.5+1) or ash.paving.has(xy.round()) or ash.radius(xy)<122 or ash.field(xy) or abs(xy.x+194+xy.y*.081)<4):continue
  if road or (not ash and abs(xy.x)<5) or not sim.passable(xy):continue
  if sites.any(func(a):return a.p.distance_squared_to(xy)<24):continue
  plant_origin=xy if absf(xy.x)>155 and absf(xy.y)<54 else null
  var pos=parent.world(xy)
  if i%23==0 and not ash:
   collapse(pos)
   if i%2==0:
    box(pos.x+1,pos.y+1.4,pos.z-1,1.91,2.8,.32,"73695e")
    for j in 3:box(pos.x+.25+j*.6,pos.y+3,pos.z-1,.08,.8,.08,INK)
   continue
  var h=rng.randf_range(3.4,8.2) if ash else rng.randf_range(1.4,4.8)
  var living=(ash.radius(xy)>144 and i%8!=0 if ash else i%4!=0)
  if i%3 and not (ash and xy.x< -210):
   for j in 4:
    var v=pos+Vector3(.45*cos(j*2.4),0,.45*sin(j*2.4))
    part(v+Vector3.UP*.17,Vector3(.6,.48+(j%3)*.2,.64),("80814a" if ash else "466235") if living else "a38451",5,j)
   continue
  var trunk="504334" if living else "44382e"
  var crown=pos+Vector3(.18,h,0)
  beam(pos-Vector3.UP*.16,crown,.21,trunk)
  for j in 4:
   var tip=pos+Vector3(cos(j*2.4)*h*.31,h*(.55+j*.135),sin(j*2.4)*h*.31)
   beam(pos.lerp(crown,.33+.12*j),tip,.115,trunk)
   if living:
    var shades=["394628","52612f","6e713b","44512d","786d3d"] if ash else ["52633b","667541","777d46"]
    var canopy=h*(.75 if ash else .49)
    var shade=shades[(i+j)%shades.size()]
    part(tip,Vector3(canopy*.82,h*.49 if ash else h*.39,canopy*.94),shade,4,j)
    # Smaller sprays break up the crown and catch angled sunlight.
    for k in 3:
     var angle=j*2.4+k*2.09+i
     var spray=tip+Vector3(cos(angle)*.38,.05+.105*k,sin(angle)*.38)*canopy
     part(spray,Vector3(.51,.39,.45)*canopy,shades[(i+j+k+1)%shades.size()],4,angle)
     if k==0:beam(tip,spray,.055,trunk)
   else:beam(tip,tip+Vector3(.22,.52,.1),.075,trunk)
 plant_origin=null
 # Worn centre lines and paired reflectors follow the actual road grades.
 if ash:
  for route in ash.ROADS:
   for j in range(1,route.size()):
    var a=ash.pos(route[j-1])
    var b=ash.pos(route[j])
    var dir=a.direction_to(b)
    for step in range(2,int(a.distance_to(b))-1,4):
     var xy=a+dir*step
     if step%12!=2:
      beam(parent.world(xy)+Vector3.UP*.06,parent.world(xy+dir*1.35)+Vector3.UP*.06,.095,"cfb58a")
     else:
      for side in [-1,1]:
       var p=parent.world(xy+dir.orthogonal()*side*2.18)
       box(p.x,p.y+.29,p.z,.13,.76,.13,"5e5549")
       box(p.x,p.y+.61,p.z,.15,.14,.15,"e3bb6d")
 else:
  # Reeds along the river and steel trusses at the crossings.
  for d in [-1,1]:
   for z in range(-256,257):
    if abs(z)<4 or abs(z-sim.crossing(z))<4:continue
    if sin(z*.54+d)<0:continue
    for j in 6:
     var p=Vector3(d*(3.91+.29*sin(j*z)),-.23,z+j*.17)
     beam(p,p+Vector3(.13*sin(j),.72+.29*cos(j*z),.12),.065,"86843e" if j%2 else "65703d")
   for lane in sim.CROSSINGS:
    var z=lane+d*2.48
    box(0,1.33,z,9.3,.12,.14,INK)
    for j in 10:
     var x=-4.6+.92*j
     beam(Vector3(x,.54 if j%2 else 1.33,z),Vector3(x+.92,1.33 if j%2 else .54,z),.11,"785445")
    for x in [-4.6,4.6]:box(x,1.28,z,.38,.19,.38,"ffca65")
 # Burnt residential blocks framing each industrial site.
 for site in ([] if ash else sim.facilities):
  for d in [-1,1]:
   for j in 3:
    var xy=site.p+Vector2((j-1)*9+3*d,d*(15+4*(j%2)))
    if not sim.passable(xy) or (ash and ash.roads.has(xy.round())):continue
    var o=parent.world(xy)
    collapse(o)
    box(o.x,o.y-.16,o.z,6,.48,4.6,"494440")
    for k in 5:
     var x=o.x-2.5+k*1.24
     var h=1.4+((k+j*2)%4)*.91
     box(x,o.y+h*.5,o.z+1.95,.32,h,.44,"847669")
     box(x+.46,o.y+.33,o.z+1.95,.79,.69,.36,"685449")
     if h>2:box(x+.42,o.y+1.99,o.z+1.95,1.17,.32,.44,"766557")
     beam(Vector3(x,o.y+h,o.z+1.95),Vector3(x+.15,o.y+h+.54,o.z+2),.065,INK)
    box(o.x-2.5,o.y+.64,o.z,.38,1.58,4.1,"765b4a")
    beam(o+Vector3(-2,3,1.8),o+Vector3(1,.1,-2),.24,INK)
 # Road shoulders, patched asphalt and fragments of boundary fencing.
 rng.seed=65037
 for i in 820:
  var xy=Vector2(rng.randf_range(-226,226),rng.randf_range(-254,254))
  var lane=sim.crossing(xy.y)
  if not ash:
   xy.y=lane+rng.randf_range(-1.55,1.55)
   if abs(xy.x)<6:continue
  elif not ash.roads.has(xy.round()):continue
  var curb=parent.world(xy)
  if not ash:curb.y=.094
  else:curb.y+=.046
  for j in 3:
   var end=curb+Vector3(rng.randf_range(.09,.34),0,rng.randf_range(-.26,.26))
   if ash:end.y=ash.height(Vector2(end.x,end.z))+.045
   beam(curb,end,.032,"383335")
   curb=end
  if not ash and i%3==0:
   var edge=Vector3(xy.x,.055,lane+(-1 if i%2 else 1)*2.15)
   for j in 4:part(edge+Vector3(j*.23,0,.15*sin(j)),Vector3(.31,.22,.27),"827563",3,j)
 if ash:
  for pit in ash.PITS:
   for j in 22:
    var p=ash.pos(pit)+Vector2.from_angle(2.4*j)*pit[2]*(1.03+.17*sin(j))
    if ash.roads.has(p.round()):continue
    var o=parent.world(p)
    for k in 4:
     beam(o,o+Vector3(.26*cos(k*2),.43+.2*sin(k+j),.3*sin(k*2)),.057,"b29a64")
 else:
  for j in 420:
   var z=rng.randf_range(-253,253)
   if abs(z-sim.crossing(z))<4:continue
   var side=1 if j%2 else -1
   for k in 4:
    box(side*(3.46-k*.26),-.21,z+.34*sin(k),.08,.022,.63+.43*sin(j+k),"86b8aa" if k==0 else "559497",sin(j)*.2)
 for site in sim.walls:
  if site.side!=-1:continue
  for j in 6:
   var pos=site.p+Vector2(-3.4,j*.92-2.35)
   if ash and ash.roads.has(pos.round()):continue
   var foot=parent.world(pos)
   box(foot.x,foot.y+.4,foot.z,.11,1,.11,"624b38")
   if j in [1,2,4,5]:
    var before=parent.world(pos-Vector2(0,.92))
    for h in [.32,.73]:beam(before+Vector3.UP*h,foot+Vector3.UP*h,.068,"8c775d")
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

func defence(node,i,side):
 var paint=TEAM[side]
 var steel="626c65"
 var stone="979383"
 node.rotation.y=PI*side
 if i==7:
  box(0,.035,0,1.95,.09,5.5,"34271e")
  for j in 13:box(0,.11,j*.41-2.46,1.44,.09,.33,"685647" if j%2 else "83694e")
  for d in [-1,1]:
   for j in 9:
    var z=j*.62-2.48
    part(Vector3(1.21*d,.16,z),Vector3(1.28,1.02,.96),"745337",3,j)
    box(.83*d,.39,z,.19,.76,.57,"544332")
    box(d,.78,z,.62,.25,.59,"aa956e" if j%2 else "98825c")
   box(.82*d,.91,0,.22,.12,1.13,paint)
 elif i==8:
  part(Vector3(0,.34,0),Vector3(2.1,.75,2.1),steel,2)
  box(0,2.22,0,.24,4.3,.24,INK)
  for d in [-1,1]:
   beam(Vector3(d,0,0),Vector3(0,3,0),.09,steel)
   box(d*.72,3.8,0,.15,1.6,.15,paint)
  box(0,4.15,0,2.5,.86,.3,steel)
  box(0,4.16,.17,2.22,.59,.08,paint)
  part(Vector3(0,4.82,0),Vector3(.44,.44,.44),"ffc564",3)
 elif i==10:
  part(Vector3(0,.52,0),Vector3(3.4,1.1,3.4),steel,2)
  box(0,1.39,0,1.55,1.21,1.56,paint)
  for d in [-1,1]:
   for j in 2:
    var z=d*(.76+j*.55)
    shaft(Vector3(-1,1.34,z),Vector3(1.15,3.21,z),.55,INK)
    shaft(Vector3(.89,2.98,z),Vector3(1.17,3.23,z),.56,paint)
  box(-.6,2.6,0,.16,2,.16,steel)
  box(-.6,3.59,0,.24,.82,2.25,"c4ccc0")
 elif i==9:
  part(Vector3(0,.6,0),Vector3(2.6,1.4,2.6),steel,2)
  part(Vector3(0,1.29,0),Vector3(2.48,.25,2.48),paint,2)
  box(0,1.82,0,1.38,.9,1.57,INK)
  part(Vector3(-.23,2.44,0),Vector3(1.26,1.32,1.26),"e1ded0",3)
  for d in [-1,1]:
   for j in 3:beam(Vector3(.35,1.62+j*.18,d*.6),Vector3(1.79,2.21+j*.18,d*.6),.13,steel)
 elif i==0:
  part(Vector3(0,.09,0),Vector3(1.15,.22,1.15),INK,2)
  part(Vector3(0,.22,0),Vector3(.85,.1,.85),"edaf37",2)
  for j in 3:box(0,.31,0,.94,.08,.12,INK,j*PI/3)
 elif i==2:
  for d in [-1,1]:
   for e in [-1,1]:
    box(d*.87,2,e*.87,.2,4.6,.2,steel)
    beam(Vector3(d*.87,0,e*.87),Vector3(-d*.87,3.9,e*.87),.13,INK)
   box(d*.34,2,1,.08,4,.08,INK)
  for j in 12:box(0,j*.32,1,.7,.07,.1,steel)
  box(0,4,0,2.7,.22,2.7,paint)
  box(0,4.55,0,2.2,.9,2.2,steel)
  box(0,5.2,0,2,.4,2,"152632")
  box(0,5.5,0,2.6,.22,2.6,stone)
  box(-.87,6.2,.87,.08,1.6,.08,INK)
  box(-.48,6.7,.87,.8,.46,.08,paint)
 elif i in [5,6]:
  box(0,.58,0,3,1.5,2.35,stone)
  box(0,1.48,0,2.86,.31,2.18,INK)
  box(0,1.8,0,3.4,.38,2.7,steel)
  for d in [-1,1]:box(d*1.4,1.12,0,.28,1.8,2.7,stone)
  for d in [-1,1]:box(0,2,d*.83,2.88,.08,.24,paint)
  for j in 5:box(-.46+j*.23,2,0,.14,.1,.77,INK)
 else:
  part(Vector3.ZERO,Vector3(3.7,.55,3.7),stone,2)
  for j in 14:
   var angle=j*TAU/14
   for layer in 2:
    var t=angle+layer*.21
    box(1.6*cos(t),.39+.27*layer,1.6*sin(t),.47,.29,.69,"988564" if j%2 else "b39f78",-t)
  part(Vector3(0,.76,0),Vector3(1.55,1,1.55),steel,2)
  part(Vector3(0,1.22,0),Vector3(1.78,.24,1.78),paint,2)
  if i==1:
   box(0,1.65,0,1.35,.51,.45,INK)
   box(.56,1.73,0,.15,.95,1.55,steel)
   box(1.5,1.72,0,2,.16,.16,INK)
   box(-.32,1.56,.47,.65,.61,.51,"706f40")
   for j in 5:box(-.56+.11*j,1.9,.38,.08,.09,.44,"b08d51")
  elif i==3:
   for d in [-1,1]:
    box(0,1.74,d*.71,.28,1.2,.2,steel)
  else:
   box(-.29,1.75,0,2.1,1.05,1.68,steel)
   for d in [-1,1]:box(.38,2,d*.76,1.56,1,.34,paint)
 flush(node)
 if i in [3,4]:launcher(node,"Pod" if i==3 else "Battery")

func industry(node,title):
 box(0,-.16,0,6.3,.62,5.8,"534f49")
 for d in [-1,1]:
  for j in 6:box(-2.5+j,.22,d*2.72,.68,.16,.22,"eab552" if j%2 else INK)
  if title=="Fuel terminal":
   part(Vector3(d*1.41,1.66,0),Vector3(2.48,3.1,2.48),"a8997c",2)
   for y in [.53,2.5,3.22]:part(Vector3(d*1.41,y,0),Vector3(2.55,.18,2.55),"a14b32",2)
   box(d*1.41,3.43,0,.65,.32,.65,INK)
   box(d*1.41,1.28,1.48,.24,2.35,.33,"d69739")
  else:
   box(0,1,0,4.4,2,2.7,"735444")
   part(Vector3(1.39*d,3.52,-.9),Vector3(.89,6,.89),"99958b",2)
   for y in [5,6]:part(Vector3(1.39*d,y,-.9),Vector3(.96,.45,.96),"b45134",2)
   for j in 5:box(d*(.24+j*.41),1.01,1.52,.22,1.43,.4,INK)
 box(0,.74,1.77,4,.24,.28,"dfa447")
 flush(node)

func bloodstain():
 for i in 8:
  var r=.47 if i==0 else .1+.066*(i%3)
  var q=Vector2.from_angle(2.4*i)*i*.087
  part(Vector3(q.x,.013,q.y),Vector3(r*1.7,.022,r),"67221d" if i%2 else "501915",2,i*.76)

func injured(node,side):
 var suit="546140" if side==0 else "705040"
 var stain=Node3D.new()
 stain.name="Stain"
 node.add_child(stain)
 bloodstain()
 flush(stain)
 casualty(side,true)
 flush(node)
 var chest=Node3D.new()
 chest.name="Torso"
 node.add_child(chest)
 casualty_chest(side,true)
 flush(chest)
 var wrap=Node3D.new()
 wrap.name="Dressing"
 node.add_child(wrap)
 shaft(Vector3(-.641,.287,.15),Vector3(-.455,.247,.14),.31,"e8e3c5")
 part(Vector3(-.56,.424,.15),Vector3(.105,.025,.077),"92392a",3)
 flush(wrap)

func sandbags(game,node,u):
 # Two curved parapets with access gaps, fitted to the terrain.
 for side in [0,PI]:
  for layer in 2:
   for i in 8-layer:
    var angle=side+(i-3.5+layer*.5)*.31
    var offset=Vector2.from_angle(angle)*2.32
    var y=game.ground_level(u.p+offset)-node.position.y+.14+layer*.24
    var color=["a69268","c0ac80","b09a6e"][(i+layer)%3]
    part(Vector3(offset.x,y,offset.y),Vector3(.57,.36,.84),color,3,-angle)
 flush(node)

func ashfall_town(parent,ash):
 # Ball ground with a white boundary, wicket, pavilion and light towers.
 var pitch=ash.FIELD
 for j in 128:
  var a=pitch+Vector2.from_angle(j*TAU/128)*Vector2(39,49)
  var b=pitch+Vector2.from_angle((j+1)*TAU/128)*Vector2(39,49)
  beam(parent.world(a,.08),parent.world(b,.08),.24,"e3dcb7")
 box(pitch.x,.03,pitch.y,7,.05,22,"ad935d")
 for d in [-1,1]:
  box(pitch.x,.08,pitch.y+9*d,8,.045,.18,"e9e3c2")
  for j in [-1,0,1]:box(pitch.x+j*.19,.48,pitch.y+10*d,.09,.85,.09,"e4d4aa")
  for signum in [-1,1]:
   var p=pitch+Vector2(32*d,33*signum)
   box(p.x,6,p.y,.24,12,.24,"505556")
   box(p.x,12,p.y,3.4,1,.34,"343937")
   for k in 5:box(p.x-1.28+k*.64,12,p.y-.22,.5,.65,.17,"e9e5c8")
 for j in 6:
  box(100+j*.9,.38+(5-j)*.53,-190,.98,.74+(5-j)*1.06,21,"938d7a")
  box(100+j*.9,.83+(5-j)*.53,-190,.48,.2,20,"3e5455")
 # Western rail corridor with sleepers, freight wagons and industrial sidings.
 for i in range(1,ash.RAIL.size()):
  var a=ash.pos(ash.RAIL[i-1])
  var b=ash.pos(ash.RAIL[i])
  var axis=a.direction_to(b)
  var across=axis.orthogonal()
  for j in ceili(a.distance_to(b)):
   var p=a+axis*j
   var q=parent.world(p)
   box(q.x,q.y+.04,q.z,4,.13,1.12,"594d43",across.angle()*-1)
   box(q.x,q.y+.14,q.z,2.6,.14,.24,"423831",-across.angle())
   for d in [-.77,.77]:
    beam(parent.world(p+across*d,.26),parent.world(p+axis+across*d,.26),.12,"a9a596")
   if i==2 and j in [16,30,44,178,192]:
    box(q.x,q.y+1.63,q.z,2.85,2.68,12,"8a503a" if j%3 else "62665d",-across.angle())
    for k in [-4,4]:
     box(q.x+axis.x*k,q.y+.56,q.z+axis.y*k,3,.65,2.5,"242528",-across.angle())
 for v in [Vector2(-221,-39),Vector2(-212,-39),Vector2(-221,-49),Vector2(-212,-49),Vector2(-221,-59),Vector2(-212,-59)]:
  var p=parent.world(v)
  part(p+Vector3.UP*4,Vector3(7,8,7),"c1b6a4",2)
  part(p+Vector3.UP*8,Vector3(7,2,7),"aaa18f",3)
  for h in [2,6]:part(p+Vector3.UP*h,Vector3(7.2,.25,7.2),"705145",2)
 # Concrete aprons and stacked freight at the western goods sidings.
 for i in 15:
  var p=parent.world(Vector2(-183+i%3*3,-96+floori(i/3.0)*9))
  var col=["9b4f36","54656c","868471","574a43"][i%4]
  box(p.x,p.y+1.3,p.z,2.46,2.58,7.8,col)
  for j in 10:box(p.x,p.y+2.62,p.z-3.5+j*.77,2.36,.06,.12,"ada290")
  box(p.x,p.y+1.34,p.z+3.94,.08,2.46,.1,INK)
 # Broken and abandoned homes still have their old driveways.
 # Stagger the garden boundaries and weathered sheds behind each frontage.
 for xy in ash.lots:
  var inward=-ash.frontage[xy]
  var side=inward.orthogonal()
  var seed_value=absi(int(xy.x*7+xy.y*11))
  var base=xy+inward*7
  if ash.field(base) or ash.roads.has(base.round()):continue
  for j in range(-4,5):
   var p=base+side*j*2
   if ash.roads.has(p.round()):continue
   var foot=parent.world(p)
   box(p.x,foot.y+.59,p.y,.13,1.22,.13,"71634f")
   if j<4:
    for h in [.41,.91]:beam(parent.world(p,h),parent.world(p+side*2,h),.115,"8d795d")
  var yard=xy+side*6+inward*3
  if ash.roads.has(yard.round()) or ash.field(yard):continue
  var q=parent.world(yard)
  if seed_value%3:
   box(q.x,q.y+.82,q.z,3.8,2.15,3,"716755",-side.angle())
   box(q.x,q.y+1.98,q.z,4.1,.19,3.4,"9f9a8e",-side.angle())
  else:
   for j in 4:
    var t=parent.world(yard+side*j*.9)
    part(t+Vector3.UP*.69,Vector3(1.62,1.7,1.4),"505927",3)
  var car=parent.world(xy-inward*6+side*2)
  if seed_value%5<2 and not ash.roads.has(Vector2(car.x,car.z).round()):
   var yaw=-inward.angle()
   box(car.x,car.y+.53,car.z,3.75,.64,1.73,"776353" if seed_value%2 else "9a9b96",yaw)
   box(car.x,car.y+1.04,car.z,2.06,.54,1.56,"383f3d",yaw)
   box(car.x,car.y+1.34,car.z,1.86,.08,1.48,"aaa899",yaw)
   for k in [-1,1]:
    for d in [-1,1]:
     var wheel=car+Vector3(inward.x,0,inward.y)*1.2*k+Vector3(side.x,0,side.y)*.8*d
     part(wheel+Vector3.UP*.33,Vector3(.65,.65,.28),"242425",3,yaw)
 # Buildings nearest the impact are stripped to foundations, joists and brick.
 for xy in ash.ruins:
  var p=parent.world(xy)
  for j in 26:
   var v=xy+Vector2.from_angle(j*2.4)*rng.randf_range(1.6,8.1)
   var q=parent.world(v)
   var length=rng.randf_range(.35,2.45)
   box(q.x,q.y+.16,q.z,length,rng.randf_range(.14,.82),rng.randf_range(.3,1.5),["8d8175","5f5047","383431","806451"][j%4],j*1.73)
  box(p.x,p.y-.19,p.z,9,.54,7,"57514b")
  for side in [-1,1]:
   collapse(p+Vector3(side*2.4,0,side*1.4))
   var h=1.3+fmod(absf(xy.x+xy.y*side),3.0)
   box(p.x+side*4,p.y+h*.42,p.z,.35,h,5.7,"896653")
   for j in 6:
    box(p.x+j*side*.69,p.y+.5,p.z+side*2.85,.58,1.1,.4,"7b6251")
   beam(p+Vector3(side*4,h,-2),p+Vector3(-side,.22,2),.24,"352f2c")
 for i in 260:
  var angle=i*2.4
  var xy=ash.CENTER+Vector2.from_angle(angle)*(100+float((i*37)%290)*.13)
  if ash.roads.has(xy.round()) or ash.field(xy):continue
  var p=parent.world(xy)
  for j in 5:
   box(p.x+j*.42,p.y+.23,p.z+sin(j*angle),.85,.28+(j%3)*.25,.7,"88644e" if j%2 else "514740",angle)
  if i%3==0:
   var tip=p+Vector3(cos(angle)*2.4,2.7,sin(angle)*2.4)
   beam(p,tip,.26,"39332f")
   beam(tip,tip+Vector3(1,.4,.8),.15,"3c332c")

func warehouse(node,h,index):
 var length=maxf(h[2],h[3])
 var width=minf(h[2],h[3])
 if h[3]>h[2]:node.rotation.y=PI/2
 var roof=["b9b4a6","aaaeb0","8f9089"][index%3]
 box(0,2.12,0,length,5.13,width,"867d70")
 for d in [-1,1]:
  for i in int(length/4):
   var x=2-length*.5+i*4
   box(x,3.6,d*width*.5,3.4,.87,.16,"364043")
   box(x-1.87,2.35,d*width*.5,.22,4.7,.24,"c5bdb2")
  box(d*length*.5,1.95,0,.28,3.9,4.5,"393b38")
  for i in 10:box(d*(length*.5+.16),.38+i*.31,0,.12,.21,4.4,"625d56")
  # Corrugated half roofs, ridge cap and glazed skylights.
  for i in 10:
   var k=(i+.5)/10.0
   box(0,5.7-k,d*width*.25*2*k,length+.65,.24,width*.055,roof)
  for i in int(length/6):
   box(i*6-length*.5+3,5.4,d*width*.22,2.3,.23,1.5,"728085")
 box(0,5.76,0,length+.76,.21,.48,"cec7ba")
 flush(node)
