extends "res://models.gd"

func casualty(side,wounded,severe=false):
 var suit="68745d" if not side else "866c53"
 for d in [-1,1]:
  var knee=Vector3(-.62,.16+(.14 if wounded and d==1 else 0),d*(.15 if wounded else .23))
  var foot=Vector3(-1.04,.114,d*(.18 if wounded else .32))
  var hip=Vector3(-.19,.18,.12*d)
  if severe and d==1:
   var shift=Vector3(-.46,0,.54)
   part(hip,Vector3(.27,.21,.26),"82291e",3)
   hip+=shift
   knee+=shift
   foot+=shift
   part(hip,Vector3(.23,.18,.25),"641e19",3)
  shaft(hip,knee,.216,suit)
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

func fallen(node,side,severe=false):
 bloodstain()
 if severe:
  for i in 15:
   var p=Vector3(cos(i*2.4),0,sin(i*2.4))*sqrt(i+1)*.45
   var radius=.075+(i%4)*.066
   part(p+Vector3.UP*.014,Vector3(radius,.019,radius*.66),"621b1a",2)
  part(Vector3(-.6,.014,.4),Vector3(1.6,.026,.9),"531a16",2)
 casualty(side,false,severe)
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
  if sites.any(func(a):return a.p.distance_squared_to(xy)<(2*a.half_width*a.half_width if a.has("depot") else 24)):continue
  plant_origin=xy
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

# Local +Z is the entrance. Keep the 4.2 m capture circle free of props.
func driveway(node,site,sim):
 var axis=Vector2.DOWN.rotated(-site.gate)
 var curb=site.p+axis*site.half_width
 var end=Vector2(site.p.x,sim.crossing(site.p.y))
 if sim.ash:
  var nearest=INF
  var routes=sim.ash.avenues+sim.ash.links+[sim.ash.belt,sim.ash.BRIDGE] if sim.city else sim.ash.ROADS
  for route in routes:
   for i in range(1,route.size()):
    var a=sim.ash.pos(route[i-1])
    var b=sim.ash.pos(route[i])
    var q=Geometry2D.segment_intersects_segment(curb,curb+axis*46,a,b)
    if q==null:q=Geometry2D.get_closest_point_to_segment(curb,a,b)
    var delta=q-curb
    var score=delta.length_squared()+absf(axis.cross(delta))*90
    if axis.dot(delta)<0 or score>=nearest:continue
    if sim.city and not sim.ash.clear_run(curb,q,false):continue
    nearest=score
    end=q
  if nearest==INF or curb.distance_to(end)>46:return
 var distance=curb.distance_to(end)
 if distance<2:return
 var dir=curb.direction_to(end)
 var length=maxf(.1,distance-(4.8 if sim.city else 1.9))
 var n=ceili(length/1.4) if sim.ash and not sim.city else 1
 for i in n:
  var p=curb+dir*length*(i+.5)/n
  var h=sim.surface(p)-sim.surface(site.p)
  var offset=p-site.p
  box(offset.x,h-.09,offset.y,length/n+.12,.22,4.4,"8a887c",-dir.angle())
  for side in [-1,1]:
   var q=offset+dir.orthogonal()*side*1.93
   box(q.x,h+.03,q.y,length/n,.035,.11,"c8bfa5",-dir.angle())
 flush(node)

func compound(node,site):
 var w=site.half_width
 var compact=w<10
 var rear=-w+3.15
 node.rotation.y=site.gate
 box(0,-.11,0,w*2,.32,w*2,"89867b")
 for j in range(-int(w)+4,int(w),4):
  box(0,.056,j,w*2,.012,.042,"514f48")
  box(j,.056,0,.042,.012,w*2,"514f48")
 for j in 40:
  var a=j*PI/20
  box(4.2*cos(a),.076,4.2*sin(a),.27,.035,.55,"f8d47c",-a)
 for d in [-1,1]:
  # Open side gates and split perimeter runs.
  for end in [-1,1]:
   var length=w-2.9
   var mid=(w+2.2)*.5
   for h in [.28,1.05,1.8]:
    box(d*(w-.4),h,end*mid,.08,.075,length,"555e59")
    box(d*mid,h,end*(w-.4),length,.075,.08,"555e59")
   for j in range(0,int(length*2)+1):
    var t=2.55+j*.5
    var post=.13 if j%5==0 else .035
    box(d*(w-.4),.98,end*t,post,1.92,post,"414b49")
    box(d*t,.98,end*(w-.4),post,1.92,post,"414b49")
  box(d*2.65,1.18,w-.4,.32,2.36,.32,"454d4f")
  box(d*2.65,2.41,w-.4,.41,.18,.41,"ffc263")
  for j in 4:box(d*2.65,.31+j*.49,w-.4,.35,.18,.35,"e2b14b")
  box(d*(w-1),2.54,-w+1,.14,5,.14,"404746")
  box(d*(w-1),5,-w+1,1.18,.4,.42,"e8dfbf")
 var kind=site.get("facility","")
 if kind=="":
  var length=8.5 if compact else 15.0
  var depth=2.6 if compact else 5.1
  if compact:rear=-5.8
  box(0,2.1,rear,length,4.2,depth,"938e7c")
  part(Vector3(0,4.7,rear),Vector3(depth+.5,1.15,length+.6),"526269",6,PI/2)
  for d in [-1,1]:
   var bay=d*length*.24
   box(bay,1.6,rear+depth*.5,3.3,3.2,.18,"434b4d")
   for j in 8:box(bay,.3+j*.38,rear+depth*.5+.12,3.16,.29,.1,"727978")
   box(bay,3.55,rear+depth*.5+.42,3.8,.15,1.24,"e8b751")
  for i in (2 if compact else 4):
   var x=w-1.9
   var z=-2+i*2.45
   box(x,.24,z,2.5,.32,2.15,"654b36")
   for j in 1+i%2:
    box(x,1+j*1.27,z,2.25,1.2,1.94,"aa8552")
    for d in [-1,1]:box(x+d*.7,1+j*1.27,z,.1,1.25,2.02,"51493e")
  if not compact:
   for i in 2:
    box(-9,1.4,-1+i*6,2.6,2.7,5.8,"7b4840" if i else "495f6a")
    for j in 12:box(-7.66,1.4,-3.6+i*6+j*.47,.08,2.62,.1,"39444b")
 elif kind=="Fuel terminal":
  var diameter=3.4 if compact else 5.5
  rear=-5.8 if compact else -8.1
  for x in [-1,1]:
   var at_x=x*diameter*.67
   part(Vector3(at_x,2.65,rear),Vector3(diameter,5.2,diameter),"bcbcb1",2)
   for y in [.4,3.96,5.2]:
    part(Vector3(at_x,y,rear),Vector3(diameter+.1,.3,diameter+.1),"b34d35" if y>3 else "606967",2)
   for i in 12:box(at_x,.42+i*.4,rear+diameter*.5,.66,.055,.14,"d9a747")
   part(Vector3(at_x,5.43,rear),Vector3(1,.26,1),"535b59",2)
  for d in [-1,1]:
   shaft(Vector3(d*(w-1.5),1.4,rear),Vector3(d*(w-1.5),1.4,3.3),.31,"a9a69e")
   box(d*(w-1.5),1,3.3,1.13,2,1.36,"994c36")
   box(d*(w-1.5),1.4,3.3,1.17,.45,1.41,"252e30")
 else:
  var plant=Node3D.new()
  flush(node)
  node.add_child(plant)
  industry(plant,kind)
  plant.position.z=-5.85 if compact else -8.0
  plant.scale=Vector3(1.45,1.4,.65) if compact else Vector3(2,1.65,1.14)
  for d in [-1,1]:
   var x=d*(w-1.75)
   box(x,1.25,0,2.1,2.4,4.8,"506665")
   for i in 10:box(x,1.3,-2+i*.44,2.48,2,.12,"879392")
   for z in [-1,0,1]:
    for j in 5:part(Vector3(x,2.63+j*.16,z),Vector3(.38,.14,.38),"664332",2)
    shaft(Vector3(x,3.4,z),Vector3(x,4,-w+2),.048,INK)
 if not compact:
  # A staffed gatehouse and striped vehicle lane next to the open court.
  box(7,1.46,8.1,4.2,2.84,3.82,"b2ab97")
  box(7,2.03,8.1,4.28,.85,3.91,"2a4045")
  box(7,3,8.1,4.78,.34,4.35,"546467")
  box(4.82,1.16,8, .15,2.21,1.18,INK)
  for j in 4:
   box(7.6+j*.65,.085,5.28,.3,.04,1.24,"e7ba55",-.34)
  for d in [-1,1]:
   box(d*2,.085,8,.11,.035,6,"f0dcab")
   for z in [6,8,10]:
    part(Vector3(d*3.2,.56,z),Vector3(.24,1,.24),"e2ae39",2)
    part(Vector3(d*3.2,.78,z),Vector3(.26,.19,.26),INK,2)
  if kind=="Power station":
   for d in [-1,1]:
    for z in [-4,4]:
     box(d*10,3.12,z,.19,6.24,.19,"525957")
     box(d*10,6.2,z,3,.17,.18,"525957")
     for x in [-1,0,1]:
      part(Vector3(d*10+x,5.85,z),Vector3(.28,.6,.28),"604632",2)
    for x in [-1,0,1]:
     for z in [-4,4]:shaft(Vector3(d*10+x,5.63,z),Vector3(d*10+x,5.2,0),.045,INK)
  if kind=="Fuel terminal":
   for x in [-6,6]:
    box(x,1,-4,1.8,2,1.52,"625c4c")
    shaft(Vector3(x,1.46,-4),Vector3(x,1.46,-6.5),.32,"a5937c")
    part(Vector3(x,2.2,-4),Vector3(.76,.1,.76),"ba542e",2)
   box(0,5.48,rear,12,.14,1.12,"6f7067")
   for side in [-1,1]:
    box(0,6.48,rear+side*.55,12,.06,.06,"e8ad4d")
    for x in range(-6,7,2):box(x,5.99,rear+side*.55,.07,1,.07,"d4aa5a")
 for i in 3:
  var x=-w+1.2+i*.79
  part(Vector3(x,.64,w-1.72),Vector3(.73,1.1,.73),"ac5137" if kind=="Fuel terminal" else "647369",2)
  for h in [.35,.9]:part(Vector3(x,h,w-1.72),Vector3(.77,.06,.77),INK,2)
 flush(node)

func base_site(root,kind,side):
 var shell=Node3D.new()
 root.add_child(shell)
 var trim=TEAM[side]
 if kind==9:
  box(0,.14,0,10,.28,9,"6c6864")
  box(-1,2,0,7,3.6,8,"804e36")
  box(-1,3.8,0,7.3,.32,8.3,trim)
  for z in [-2,2]:
   box(2.6,1.6,z,.3,2.7,3,INK)
   for j in 4:box(2.79,.65+j*.45,z,.1,.22,2.6,"ff942c")
   box(3.7,.45,z,2,.32,2.8,"483c36")
   box(-2,5,z,1.2,4,1.2,"37393b")
   for y in [5.6,6.6]:box(-2,y,z,1.3,.31,1.3,"c47940")
   for j in 6:box(.5,4.14,z-1+j*.4,2,.38,.22,"50555a")
  flush(root)
 elif kind==8:
  box(0,.14,0,10,.28,9,"747872")
  box(-.8,1.86,0,7.5,3.25,7.6,"737f83")
  box(-.8,2.84,0,7.64,.72,7.72,"223640")
  box(-.8,3.52,0,7.86,.28,7.92,trim)
  for z in [-2,2]:
   box(2.98,1.53,z,.2,2.55,3.1,INK)
   for j in 6:box(3.1,1.1+j*.28,z,.14,.23,2.8,"a4ada9")
   for d in [-1,1]:box(3.97,.31,z+d*1.35,1.86,.07,.18,"eaba68")
   box(-3.44,3.96,z,1.5,.64,2.6,"454e56")
   for j in 6:box(-3.44,4.32,z-1+j*.4,1.3,.09,.14,"829194")
   box(.6,3.71,z,3.4,.1,3.4,"243139")
   for d in [-1,1]:box(.6,3.79,z+d*1.45,3,.06,.12,trim)
  flush(root)
  for z in [-2,2]:
   var craft=drone()
   root.add_child(craft)
   craft.position=Vector3(.6,4.06,z)
   craft.scale=Vector3.ONE*1.85
 elif kind==7:
  box(0,.18,0,7.8,.36,7.8,"646c65")
  box(0,1.65,0,6.6,2.7,5.8,"898e82")
  box(0,2.5,0,6.7,.45,5.9,"233946")
  box(0,3,0,7,.24,6.2,trim)
  box(0,1.15,2.98,1.4,2,.2,INK)
  shaft(Vector3(0,3,0),Vector3(0,5,0),.43,INK)
  part(Vector3(0,5,0),Vector3(5,.65,5),"bfc8c2",3)
  for i in 12:
   var arm=Vector3(cos(i*PI/6),0,sin(i*PI/6))
   shaft(Vector3(0,5,0),arm*2.7+Vector3.UP*5.95,.09,"dae1db")
   if i%4==0:shaft(arm*2.7+Vector3.UP*5.95,Vector3.UP*7,.06,INK)
  part(Vector3.UP*7,Vector3.ONE*.55,trim,3)
 elif kind==-1:
  headquarters(shell,side)
  shell.scale=Vector3(1.64,1.66,1.33)
  # Roof command room with observation glazing and satellite terminal.
  box(-.35,4.46,-.18,4.3,1.6,3.5,"737e76")
  box(-.35,4.83,-.18,4.38,.52,3.59,"213843")
  box(-.35,5.25,-.18,4.65,.23,3.85,trim)
  for z in [-1,1]:
   for i in 5:box(-2.12+i*.9,4.81,-.18+z*1.8,.08,.64,.11,"bec0ae")
  shaft(Vector3(1,5,0),Vector3(1,6.38,0),.16,INK)
  part(Vector3(1,6.32,0),Vector3(2.3,.48,2.3),"c4c5b5",3)
  box(4.48,.22,0,2.34,.43,3.78,"6c736b")
  for i in 6:box(5.48-i*.29,.3+i*.17,0,.31,.25,3.1,"999b8e")
  for z in [-1,1]:
   box(5,1.44,z*1.69,.14,2.88,.14,"454d4e")
  box(4.4,2.99,0,2.33,.25,3.8,trim)
 else:
  supply_site(shell,kind,side)
  shell.scale=[Vector3(1.64,1.53,1.52),Vector3(1.77,1.64,1.53),Vector3.ONE,Vector3(1.9,1.72,1.8),Vector3(1.53,1.61,1.55),Vector3.ONE][kind]
  if kind==5:
   for i in 8:
    box(-5.15+i*1.45,.19,-5.6,.7,.08,.21,"e5cf8e")
   shaft(Vector3(-5,0,-5),Vector3(-5,4.4,-5),.09,INK)
   for i in 5:box(-5+i*.33,4.27-i*.05,-5,.34,.31-i*.035,.31-i*.035,"de6c33" if i%2==0 else "efede3")
  elif kind==3:
   for d in [-1,1]:
    box(d*4.8,1.88,0,.22,3.74,5.45,"232b2c")
    for i in 9:box(d*4.95,3.72-i*.17,0,.12,.13,5.28,"818981")
    for z in [-1,1]:
     box(d*5.25,1.7,z*2.88,.4,3.4,.4,"ba8d3a")
     for j in 4:box(d*5.25,.52+j*.71,z*2.88,.42,.25,.42,INK)
    box(d*5.15,4,0,1.2,.22,6.3,trim)
  elif kind==0:
   for z in [-1,1]:
    for j in 5:box(1.12,1.5,z*(2.79+j*.2),3,2.28,.11,"566669")
    box(-1.57,5.7,z*1.53,1.26,.16,1.25,INK)
  elif kind==4:
   for d in [-1,1]:
    for i in 5:box(d*3.58,.74,-2+i,1.05,1.43,.93,"707560")
    box(d*3.5,2.34,0,.26,.36,2,trim)
  else:
   for z in [-1,1]:
    box(0,1.54,z*3.16,2.2,2.9,.2,"354144")
    box(0,2.8,z*3.62,3,.16,1.2,trim)
    for x in [-1,1]:box(x*1.29,1.4,z*4,.1,2.8,.1,"656c65")
    for i in 3:box(0,.15+i*.12,z*(4.08-i*.3),2.42,.15,.33,"a3a493")
 flush(root)

# The entrance stays open between two low revetments. Pieces are batched
# together and created only while the position is occupied.
func garrison(node,side,height,wide):
 var paint=TEAM[side]
 var span=3 if wide else 2
 for sign_x in [-1,1]:
  for row in 3:
   for i in span:
    var x=sign_x*(1+i*.66+row%2*.18)
    part(Vector3(x,.155+.237*row,.83),Vector3(.84,.33,.55),"b59e75" if (i+row)%2 else "96855f",3)
  box(sign_x*1.16,.9,.83,.68,.19,.42,paint)
  if wide:
   for i in 3:box(sign_x*(2.25+i*.89),.48,1.52,.077,.96,.077,"4b4a42")
   for j in 16:
    var start=sign_x*(2.25+j*.11)
    var end=start+sign_x*.11
    for y in [.37,.75]:
     shaft(Vector3(start,y,1.52),Vector3(end,y,1.52),.035,INK)
     if j%2==0:shaft(Vector3(start-.07,y-.095,1.52),Vector3(start+.07,y+.095,1.52),.026,INK)
 box(-1.8,height*.5,0,.092,height,.092,"494847")
 box(-.67,height-.63,0,2.28,1.17,.09,paint)
 box(-.91,height-.63,0,.21,.74,.13,"f7f2dd")
 box(-.43,height-.63,0,.21,.74,.13,"f7f2dd")
 flush(node)
