extends RefCounted
const Coast=preload("res://strait.gd")
const TYPES=["LST","DDG","CRS"]
const TITLES=["Transport","Destroyer","Cruiser"]
static func setup(b):
 for i in 3:
  b.cfg.units[TYPES[i]]={"troops":0,"armor":[.88,.68,.55][i],"speed":[24,32,21][i],"range":[0,380,550][i],"damage":[0,42,56][i],"reload":[0,2.1,6][i],"cost":[160,370,540][i],"seconds":[12,24,36][i],"pop":[18,36,55][i],"limit_per_1000":[8,5,4][i]}
 b.cfg.units.CRS.minimum=0
 for s in 2:
  b.supply.yards[s].append({"p":Vector2((s*2-1)*623,-28),"side":s,"index":6,"kind":6,"progress":1.0,"paid":true,"worker":-1})

static func berth(b,u):
 var d=2*u.side-1
 u.p=Vector2(d*590,-28)
 for j in 50:
  var q=Vector2(d*(590-24*(j%5)),-28-10*floor(j/5.0))
  if not b.army.any(func(a):return a!=u and a.p.distance_to(q)<10):
   u.p=q
   break
 u.sight={"LST":85,"DDG":650,"CRS":220}[u.k]
 u.home=u.p
 u.goal=u.p
 u.manifest=[]
 u.waiting=[]
 u.crossing=null
 u.naval=true
 u.dir=Vector2(-d,0)

static func shore(p,offset):
 var z=clampf(p.y,-3980,3980)
 return Vector2(signf(p.x)*(Coast.coast(z)+offset),z)

static func valid(v):
 return not v.air and not v.has("naval") and not v.retreat and not v.forced_return and v.hp>0 and not v.has("aboard")

const CAPACITY=4
const AUTO_LIMIT=3

static func slots(v):
 return 2 if v.tank else 1

static func used(ship):
 var total=0
 for v in ship.manifest:total+=slots(v)
 for v in ship.waiting:total+=slots(v)
 return total

static func can_board(ship,v):
 return ship.k=="LST" and not ship.retreat and ship.hp>0 and valid(v) and v.side==ship.side and used(ship)+slots(v)<=CAPACITY and not v.has("ferry") and (ship.waiting.is_empty() or ship.waiting[0].p.x*v.p.x>0)

# A manual pickup remains at the beach until the player chooses a landing.
static func pickup(b,u,v,destination=null):
 if not can_board(u,v):return "Pickup unavailable"
 if u.waiting.is_empty():
  b.order([u],null)
  var p=v.p
  if absf(p.y+28)<17:p.y=-10
  u.target=shore(p,-6)
  u.crossing=destination
  u.first_board=-1.0
  u.last_progress=b.clock
  u.pickup_distance=INF
 elif (destination==null)!=(u.crossing==null):return "Already on a crossing"
 b.order([v],null)
 v.ferry=u.id
 v.beach=shore(u.target,3)
 v.beach.y+=[0,4,-4,8][u.waiting.size()]
 v.beach=shore(v.beach,3)
 v.after_landing=destination
 u.waiting.append(v)
 return "Shore pickup   /   %d of 4 spaces reserved"%used(u)

static func release_pair(b,u):
 if u.has("ferry"):
  for ship in b.army:
   if ship.id==u.ferry:ship.waiting.erase(u)
  u.erase("ferry")
  u.erase("after_landing")
 if u.k!="LST":return
 for v in u.waiting:
  v.erase("ferry")
  if v.get("after_landing")!=null:v.target=v.after_landing
  v.erase("after_landing")
 u.waiting.clear()
 u.crossing=null
 for v in u.manifest:v.erase("after_landing")

static func march(b,v,dt):
 if v.retreat or v.hp<24 or v.morale<=0 or not b.army.any(func(a):return a.id==v.ferry and a.hp>0 and a.waiting.has(v)):
  var goal=v.get("after_landing")
  release_pair(b,v)
  if goal!=null:v.target=goal
  return false
 v.task="Boarding"
 v.moving=false
 if v.p.distance_to(v.beach)>1.5:b.move(v,v.beach,dt)
 return true

static func land(b,u):
 for v in u.manifest.duplicate():
  for j in 64:
   var p=shore(u.target,3)+Vector2(signf(u.target.x)*floor(j/8.0)*3,(j%8-3)*3)
   if not b.passable(p,v.tank) or b.army.any(func(a):return a.p.distance_to(p)<2.5):continue
   if (b.posts+b.walls+b.supply.yards[0]+b.supply.yards[1]).any(func(a):return a.p.distance_to(p)<5):continue
   u.manifest.erase(v)
   v.erase("aboard")
   v.p=p
   v.home=p
   v.seen=b.visible_at(p,1-v.side)
   v.still=0
   v.moving=false
   v.goal=p
   v.path.clear()
   b.army.append(v)
   b.enlist(v)
   var goal=v.get("after_landing",p+Vector2(signf(p.x)*6,0))
   v.erase("after_landing")
   b.order([v],goal if goal!=null else p+Vector2(signf(p.x)*6,0))
   break
 if u.manifest.is_empty():
  u.target=null
  u.crossing=null
  u.task="Landed"
 else:u.task="Beach blocked"

static func transport(b,u):
 if u.retreat:return
 if not u.waiting.is_empty():
  u.task="Rendezvous"
  var distance=u.p.distance_to(u.target)
  for v in u.waiting.duplicate():
   if not valid(v) or v.hp<24 or v.get("ferry",0)!=u.id:
    release_pair(b,v)
    continue
   distance+=v.p.distance_to(v.beach)
   if u.moving or v.p.distance_to(v.beach)>3:continue
   u.waiting.erase(v)
   v.erase("ferry")
   v.aboard=true
   b.disband(v)
   b.army.erase(v)
   u.manifest.append(v)
   if u.first_board<0:u.first_board=b.clock
  if distance<u.pickup_distance-.5:
   u.pickup_distance=distance
   u.last_progress=b.clock
  if b.clock-u.last_progress>20 or (u.first_board>=0 and b.clock-u.first_board>14):
   for v in u.waiting.duplicate():
    var goal=v.get("after_landing")
    release_pair(b,v)
    if goal!=null:b.order([v],goal)
  if not u.waiting.is_empty():return
 if u.manifest.is_empty():
  if not u.moving and not u.hold:u.target=null
  u.crossing=null
  return
 u.task="Carrying %d"%u.manifest.size()
 if u.crossing!=null and u.target!=u.crossing:
  u.target=u.crossing
  return
 if not u.moving and u.target!=null and not Coast.water(u.target):land(b,u)

# Meridian has two connected land regions. Batch compatible journeys once per second.
static func dispatch(b,s):
 var demand=[]
 var fleet=[]
 var e=b.supply
 for v in b.army:
  if v.side!=s or v.hp<=0:continue
  if v.k=="LST":
   if not v.retreat and not v.hold and v.manifest.is_empty() and v.waiting.is_empty() and v.target==null:fleet.append(v)
   continue
  if not valid(v) or v.has("ferry") or v.hold or v.hp<24 or v.wall>=0 or v.dig>=0:continue
  var goal=v.target
  if goal==null:goal=v.get("cross_goal")
  if goal==null or v.p.x*goal.x>=0 or Coast.water(goal):continue
  var job={"unit":v,"dest":goal}
  if v.target!=null:demand.push_front(job)
  else:demand.append(job)
 for ship in fleet:
  if demand.is_empty():return
  var first=demand[0]
  for job in demand.duplicate():
   if first.unit.p.distance_to(job.unit.p)>140 or first.dest.distance_to(job.dest)>200:continue
   if not can_board(ship,job.unit):continue
   pickup(b,ship,job.unit,job.dest)
   demand.erase(job)
   if used(ship)==CAPACITY:break
 if demand.is_empty() or not e.auto_train[s]:return
 var count=e.committed(s,"LST")
 if count>=AUTO_LIMIT or e.queues[s].any(func(q):return q.k=="LST"):return
 var backlog=0
 for job in demand:backlog+=slots(job.unit)
 if count>0 and (backlog<CAPACITY or b.clock<b.next_ship[s]):return
 if e.recruit(s,"LST",1,true,6).contains("queued"):b.next_ship[s]=b.clock+45

static func sail(u,dt):
 u.moving=false
 if u.target==null:return
 var p=u.target
 var width=Coast.coast(p.y)-6
 var goal=Vector2(clampf(p.x,-width,width),p.y)
 if u.p.distance_to(goal)<.2:return
 # Follow the coastline without cutting across a projecting headland.
 var q=u.p.move_toward(goal,dt*u.stats.speed)
 if absf(q.x)>Coast.coast(q.y)-5:q.x=signf(q.x)*(Coast.coast(q.y)-6)
 u.dir=u.p.direction_to(q)
 u.p=q
 u.moving=true
 u.task="Under way"

static func update(b,u,dt):
 u.cd-=dt
 u.incoming-=dt
 if u.retreat:
  u.erase("salvo")
  u.target=u.home
  if u.p.distance_to(u.home)<2:
   u.hp=minf(100,u.hp+dt*8)
   if u.hp>=100:
    u.retreat=false
    u.forced_return=false
    u.target=null
 u.task="On station"
 sail(u,dt)
 if u.k=="LST":
  transport(b,u)
  return
 if u.side and u.target==null:u.target=Vector2(-230,0) if u.k=="CRS" else Vector2(0,-48)
 if u.cd>0:return
 if u.has("salvo"):
  var point=u.salvo
  u.erase("salvo")
  if b.in_range(u,point):
   barrage(b,u,point)
   return
 var victim=null
 var best=INF
 for v in b.army:
  if v.side==u.side or v.hp<=0 or (not v.seen and (v.id!=u.pursuit or not b.selectable_enemy(v))) or v.air!=(u.k=="DDG"):continue
  var dist=u.p.distance_to(v.p)
  if dist>u.stats.range:continue
  var rank=dist-(2000 if u.pursuit==v.id else 400 if v.has("naval") else 0)
  if rank<best:
   best=rank
   victim=v
 if victim==null:return
 u.bearing=u.p.direction_to(victim.p).angle()
 u.cd=u.stats.reload
 if u.k=="DDG":b.launch(u,victim.p,"AT",u.stats.damage,0,victim)
 else:
  barrage(b,u,victim.p)

static func barrage(b,u,point):
 u.bearing=u.p.direction_to(point).angle()
 u.cd=u.stats.reload
 u.fired=b.clock
 var across=Vector2.from_angle(u.bearing).orthogonal()
 for j in 3:b.launch(u,point+across*((j-1)*4)+b.dispersion(u.p,point,u.stats.range,10,j),"ART",u.stats.damage,j)
