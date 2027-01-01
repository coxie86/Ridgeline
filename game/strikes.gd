extends RefCounted

const LASER=0
const AIR=1
const BARRAGE=2
const GUNSHIP=3
const ORBIT=108.0
const PERIOD=24.0
const STATION=24.0
const SHARED=60
const REACH=30.0
const SPECS=[
 {"title":"Orbital laser","cost":Vector3(0,440,920),"cool":240,"delay":4.0,"radius":10.0,"detail":"Sustained beam • 4 seconds"},
 {"title":"Strafe and bomb","cost":Vector3(60,360,200),"cool":180,"delay":3.0,"radius":6.5,"detail":"60 m pass • twin rows of 11 bombs"},
 {"title":"Artillery barrage","cost":Vector3(40,450,100),"cool":150,"delay":3.5,"radius":27.0,"detail":"24 heavy shells • 11 seconds"},
 {"title":"Gunship orbit","cost":Vector3(90,550,320),"cool":210,"delay":0.0,"radius":46.0,"detail":"24s patrol • dual guns • ground units"}
]
var ready=[0.0,0.0,0.0,0.0]
var shared_ready=0.0
var active=null
var team=0

func _init(side=0):
 team=side

func wait_time(b,i):
 return maxi(0,ceili(maxf(shared_ready,ready[i])-b.clock))

func problem(b,i,p=null,fog=true):
 if b.victor>=0 or b.bases[team].hp<=0:return "Match ended"
 if i<0 or i>=SPECS.size():return "Choose a strike"
 var delay=wait_time(b,i)
 if delay:return "Ready in %ds"%delay
 var tier=[3,3,2,3][i]
 if b.supply.hq_tier[team]<tier:return "Requires HQ Tier %d"%tier
 var shortage=b.supply.shortage(team,SPECS[i].cost)
 if shortage!="":return shortage

 if p!=null:
  if not p.is_finite() or not b.in_bounds(p):return "Outside battlefield"
  if fog and not b.visible_at(p,team):return "Need sight of the target"
 return ""

func request(b,i,p,axis=Vector2.RIGHT,fog=true):
 var error=problem(b,i,p,fog)
 if error!="":return error
 if i==AIR and (not axis.is_finite() or axis.length()<.001):return "Choose a flight direction"
 var spec=SPECS[i]
 var dir=axis.normalized()
 var first=b.clock+spec.delay
 var edge=INF
 if i==AIR:
  for j in 2:
   if absf(dir[j])>.00001:edge=minf(edge,(b.extent[j]+p[j]*signf(dir[j]))/absf(dir[j]))
  first=b.clock+maxf(3,edge/200)
 var hits=[]
 match i:
  LASER:
   for j in 9:hits.append(impact(first+j*.5,p,10,180 if j==0 else 32,"RAIL"))
  AIR:
   for j in 21:
    var pos=p+dir*(j*3-REACH)
    hits.append(impact(first+j*.1,pos,4.8,44,"IFV"))
    if j%2==0:
     for side in [-1,1]:hits.append(impact(first+j*.1+.4,pos+dir.orthogonal()*5*side,spec.radius,145,"ART"))
  BARRAGE:
   for j in 24:
    var pos=p+Vector2.from_angle(j*2.4)*sqrt(j/23.0)*19
    hits.append(impact(first+j*.47,pos,8,115,"ART"))
 b.supply.spend(team,spec.cost)
 ready[i]=b.clock+spec.cool
 shared_ready=b.clock+SHARED
 if i==GUNSHIP:
  dispatch(b,p)
  return ""
 var elevation=65.0
 if i==AIR:
  for j in range(-140,101,8):
   var q=p+dir*j
   elevation=maxf(elevation,b.surface(q)+10)
   if b.city:elevation=maxf(elevation,b.ash.skyline.get(Vector2i((q/24).round()),0))
 active={"edge":edge,"start":b.clock,"height":elevation,"kind":i,"p":p,"dir":dir,"first":first,"hits":hits,"until":hits.back().end+1.4}
 return ""

func impact(time,p,radius,power,weapon):
 return {"end":time,"p":p,"radius":radius,"power":power,"k":weapon,"side":team,"done":false}

func jet_position(m,now):
 var seconds=m.first-now
 if seconds>0:
  var t=clampf(seconds/(m.first-m.start),0,1)
  var span=m.edge-REACH+6
  var tangent=clampf(30*(m.first-m.start),0,maxf(0,span)*2)
  return m.p-m.dir*(REACH-6+tangent*t+(span-tangent)*t*t)
 return m.p+m.dir*((now-m.first)*30-REACH+6)

# Join and leave on the same tangent after one circuit. Cruise faster
# on large maps without changing speed abruptly at the orbit boundary.
func dispatch(b,p):
 var origin=Vector2((team*2-1)*(b.extent.x+ORBIT+12),randf_range(-b.extent.y,b.extent.y))
 var approach=origin.direction_to(p)
 var heading=approach.rotated(-asin(ORBIT/origin.distance_to(p)))
 var entry=p+heading.orthogonal()*ORBIT
 var distance=origin.distance_to(entry)
 var span=b.extent+Vector2.ONE*(ORBIT+16)
 var outbound=INF
 for j in 2:
  if absf(heading[j])>.00001:
   outbound=minf(outbound,(span[j]*signf(heading[j])-entry[j])/heading[j])
 var speed=TAU*ORBIT/PERIOD
 var first=b.clock+maxf(3.0,distance/150.0)
 var exit=first+STATION
 var duration=maxf(.1,outbound/150.0)
 active={"kind":GUNSHIP,"p":p,"start":b.clock,"entry":entry,"heading":heading,"dir":heading,
  "pos":origin,"height":165.0 if b.city else 145.0,"first":first,"exit":exit,"until":exit+duration,
  "inbound":distance,"outbound":outbound,"speed":speed,"hits":[],"bank":0.0,
  "next":[first,first],"bursts":[null,null],"targets":[-1,-1]}
 active.airframe={"gunship":true,"k":"GUNSHIP","air":true,"tank":true,"side":team,"hp":420.0,
  "p":origin,"altitude":active.height,"flares":0,"record":{"taken":0.0},"incoming":0.0}
 shared_ready=maxf(shared_ready,active.until)

func fly(m,now):
 var t=now-m.first
 if t<0 or now>=m.exit:
  var inbound=t<0
  var span=m.first-m.start if inbound else m.until-m.exit
  var travel=m.inbound if inbound else m.outbound
  var seconds=clampf(-t if inbound else now-m.exit,0,span)
  var along=m.speed*seconds+(travel-m.speed*span)*pow(seconds/span,2)
  m.dir=m.heading
  m.pos=m.entry+m.dir*along*(-1 if inbound else 1)
  m.bank=.38*(1-smoothstep(0,1.5,seconds))
 else:
  m.dir=m.heading.rotated(TAU*t/PERIOD)
  m.pos=m.p+m.dir.orthogonal()*ORBIT
  m.bank=.38

func patrol(b,m):
 fly(m,b.clock)
 var plane=m.airframe
 plane.p=m.pos
 plane.altitude=m.height-b.surface(m.pos)
 if plane.hp<=0:
  active=null
  return
 if b.in_bounds(m.pos):
  for gun in b.posts:
   if gun.i!=10 or gun.side==team or gun.hp<=0 or gun.progress<1 or gun.cd>0 or gun.p.distance_to(m.pos)>b.Air.RANGE:continue
   gun.heading=-gun.p.angle_to_point(m.pos)
   b.launch(gun,m.pos,"AT",56,0,plane)
   gun.cd=3.4
  for gun in b.army:
   if gun.side==team or gun.k not in ["DDG","FLK"] or gun.hp<=0 or gun.retreat or gun.cd>0 or gun.p.distance_to(m.pos)>gun.stats.range:continue
   gun.bearing=gun.p.angle_to_point(m.pos)
   if gun.k=="DDG":
    b.launch(gun,m.pos,"AT",gun.stats.damage,0,plane)
    gun.cd=gun.stats.reload
   elif gun.microwave:b.fire_microwave(gun,plane)
   else:
    var seconds=Vector2(gun.p.distance_to(m.pos),plane.altitude).length()/95
    plane.prediction=m.p+(m.pos-m.p).rotated(TAU*seconds/PERIOD) if b.clock>=m.first and b.clock<m.exit else m.pos+m.dir*seconds*m.speed
    b.fire_flak(gun,plane)
 if b.clock<m.first or b.clock>=m.exit:return
 if b.clock<m.next[0] and b.clock<m.next[1]:return
 var picks=[null,null]
 var scores=[INF,INF]
 for u in b.army:
  if u.side==team or u.hp<=0 or u.air or u.has("naval") or u.has("aboard") or u.get("cloaked",false):continue
  var range_sq=m.p.distance_squared_to(u.p)
  if range_sq>SPECS[GUNSHIP].radius**2:continue
  var j=1 if u.tank and u.k not in ["FLK","RKT"] else 0
  if b.clock<m.next[j]:continue
  var score=range_sq if u.id!=m.targets[j] else -1.0
  if score<scores[j]:
   scores[j]=score
   picks[j]=u
 for j in 2:
  if b.clock<m.next[j]:continue
  var victim=picks[j]
  if victim==null:
   m.next[j]=b.clock+.2
   continue
  var weapon="HT" if j else "MG"
  var interval=2.6 if j else .16
  m.next[j]=maxf(m.next[j]+interval,b.clock+.001)
  m.targets[j]=victim.id
  m.bursts[j]={"time":b.clock,"p":victim.p,"gun":weapon,"hidden":victim.side==1 and not victim.seen}
  var power=(54.0 if j else 5.0)*b.supply.damage_scale(victim)
  if j:power*=b.resistance(victim,weapon)
  elif not victim.tank:power*=b.protection(m.p,victim)*b.resistance(victim,weapon)
  power=b.absorb(victim,power,{"p":m.pos,"radius":1.0},weapon)
  if power>0:
   b.hit_unit(victim,power,null)
   victim.incoming=maxf(victim.incoming,.8)
   victim.morale=maxf(0,victim.morale-power*.55)

func update(b):
 if active==null:return
 if active.kind==GUNSHIP:
  if b.clock>=active.until:
   active.airframe.hp=0
   active=null
  else:patrol(b,active)
  return
 for hit in active.hits:
  if hit.done or hit.end>b.clock:continue
  hit.done=true
  if b.in_bounds(hit.p):
   b.ground_impact(hit)
   if b.victor>=0:return
 if b.clock>=active.until:active=null
