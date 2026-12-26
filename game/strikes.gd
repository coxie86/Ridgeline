extends RefCounted

const LASER=0
const AIR=1
const BARRAGE=2
const SHARED=60
const REACH=30.0
const SPECS=[
 {"title":"Orbital laser","cost":Vector3(0,440,920),"cool":240,"delay":4.0,"radius":10.0,"detail":"Sustained beam • 4 seconds"},
 {"title":"Strafe and bomb","cost":Vector3(60,360,200),"cool":180,"delay":3.0,"radius":6.5,"detail":"60 m pass • twin rows of 11 bombs"},
 {"title":"Artillery barrage","cost":Vector3(40,450,100),"cool":150,"delay":3.5,"radius":27.0,"detail":"24 heavy shells • 11 seconds"}
]
var ready=[0.0,0.0,0.0]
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
 var shortage=b.supply.shortage(team,SPECS[i].cost)
 if shortage!="":return shortage
 var tier=[3,2,1][i]
 if b.supply.wait_for(tier):return b.supply.STAGES[tier]+" %ds"%b.supply.wait_for(tier)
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
 var hits=[]
 match i:
  LASER:
   for j in 9:hits.append(impact(first+j*.5,p,10,180 if j==0 else 32,"RAIL"))
  AIR:
   for j in 21:
    var pos=p+dir*(j*3-REACH)
    hits.append(impact(first+j*.1,pos,3.5,25,"IFV"))
    if j%2==0:
     for side in [-1,1]:hits.append(impact(first+j*.1+.4,pos+dir.orthogonal()*5*side,spec.radius,95,"ART"))
  BARRAGE:
   for j in 24:
    var pos=p+Vector2.from_angle(j*2.4)*sqrt(j/23.0)*19
    hits.append(impact(first+j*.47,pos,8,115,"ART"))
 b.supply.spend(team,spec.cost)
 ready[i]=b.clock+spec.cool
 shared_ready=b.clock+SHARED
 var elevation=10.0
 if i==AIR:
  for j in range(-140,101,8):
   var q=p+dir*j
   elevation=maxf(elevation,b.surface(q)+10)
   if b.city:elevation=maxf(elevation,b.ash.skyline.get(Vector2i((q/24).round()),0))
 active={"height":elevation,"kind":i,"p":p,"dir":dir,"first":first,"hits":hits,"until":hits.back().end+1.4}
 return ""

func impact(time,p,radius,power,weapon):
 return {"end":time,"p":p,"radius":radius,"power":power,"k":weapon,"side":team,"done":false}

func jet_position(m,now):
 return m.p+m.dir*((now-m.first)*30-REACH+6)

func update(b):
 if active==null:return
 for hit in active.hits:
  if hit.done or hit.end>b.clock:continue
  hit.done=true
  if b.in_bounds(hit.p):
   b.ground_impact(hit)
   if b.victor>=0:return
 if b.clock>=active.until:active=null
