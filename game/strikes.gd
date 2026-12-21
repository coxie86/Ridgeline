extends RefCounted

const LASER=0
const AIR=1
const BARRAGE=2
const SHARED=60
const REACH=18.0
const SPECS=[
 {"title":"Orbital laser","cost":Vector3(0,200,600),"cool":240,"delay":4.0,"radius":5.0,"detail":"Precision beam • armour and strongpoints"},
 {"title":"Strafe and bomb","cost":Vector3(60,360,200),"cool":180,"delay":3.0,"radius":4.2,"detail":"36-unit pass • cannon and seven bombs"},
 {"title":"Artillery barrage","cost":Vector3(40,450,100),"cool":150,"delay":3.5,"radius":15.0,"detail":"Twelve shells • wide area suppression"}
]
var ready=[0.0,0.0,0.0]
var shared_ready=0.0
var active=null

func wait_time(b,i):
 return maxi(0,ceili(maxf(shared_ready,ready[i])-b.clock))

func problem(b,i,p=null,fog=true):
 if b.victor>=0 or b.bases[0].hp<=0:return "Match ended"
 if i<0 or i>=SPECS.size():return "Choose a strike"
 var delay=wait_time(b,i)
 if delay:return "Ready in %ds"%delay
 var shortage=b.supply.shortage(0,SPECS[i].cost)
 if shortage!="":return shortage
 if p!=null:
  if not p.is_finite() or abs(p.x)>228 or abs(p.y)>256:return "Outside battlefield"
  if fog and not b.visible_at(p):return "Need sight of the target"
 return ""

func request(b,i,p,axis=Vector2.RIGHT,fog=true):
 var error=problem(b,i,p,fog)
 if error!="":return error
 if i==AIR and (not axis.is_finite() or axis.length()<.001):return "Choose a flight direction"
 var spec=SPECS[i]
 var dir=axis.normalized()
 var first=b.clock+spec.delay
 var hits=[]
 match i:
  LASER:
   hits.append(impact(first,p,5,165,"RAIL"))
  AIR:
   for j in 13:
    var pos=p+dir*(j*3-REACH)
    hits.append(impact(first+j*.1,pos,2.4,15,"IFV"))
    if j%2==0:hits.append(impact(first+j*.1+.4,pos,spec.radius,62,"ART"))
  BARRAGE:
   for j in 12:
    var pos=p+Vector2.from_angle(j*2.4)*sqrt(j/11.0)*10
    hits.append(impact(first+j*.43,pos,5,66,"ART"))
 b.supply.stock[0]-=spec.cost
 ready[i]=b.clock+spec.cool
 shared_ready=b.clock+SHARED
 active={"kind":i,"p":p,"dir":dir,"first":first,"hits":hits,"until":hits.back().end+1.4}
 return ""

func impact(time,p,radius,power,weapon):
 return {"end":time,"p":p,"radius":radius,"power":power,"k":weapon,"side":0,"done":false}

func jet_position(m,now):
 return m.p+m.dir*((now-m.first)*30-REACH+6)

func update(b):
 if active==null:return
 for hit in active.hits:
  if hit.done or hit.end>b.clock:continue
  hit.done=true
  if abs(hit.p.x)<=228 and abs(hit.p.y)<=256:
   b.ground_impact(hit)
   if b.victor>=0:return
 if b.clock>=active.until:active=null
