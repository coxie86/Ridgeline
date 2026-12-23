extends RefCounted
const Coast=preload("res://strait.gd")
const TYPES=["LST","DDG","CRS"]
const TITLES=["Transport","Destroyer","Cruiser"]
static func setup(b):
 for i in 3:
  b.cfg.units[TYPES[i]]={"troops":0,"armor":[.88,.68,.55][i],"speed":[24,32,21][i],"range":[0,380,950][i],"damage":[0,42,56][i],"reload":[0,2.1,6][i],"cost":[160,370,540][i],"seconds":[12,24,36][i],"pop":[18,36,55][i],"limit_per_1000":[8,5,4][i]}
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
 u.cargo=null
 u.pickup=0
 u.naval=true
 u.dir=Vector2(-d,0)

static func shore(p,offset):
 var z=clampf(p.y,-7980,7980)
 return Vector2(signf(p.x)*(Coast.coast(z)+offset),z)

static func valid(v):
 return not v.air and not v.has("naval") and not v.retreat and not v.forced_return and v.hp>0 and not v.has("aboard")

static func pickup(b,u,v):
 if u.k!="LST" or u.cargo!=null or not valid(v) or v.side!=u.side:return "Pickup unavailable"
 b.order([u],null)
 b.order([v],null)
 var p=v.p
 if absf(p.y+28)<17:p.y=-10
 u.pickup=v.id
 v.ferry=u.id
 v.beach=shore(p,2.5)
 u.target=shore(p,-6)
 return "Meet at the shoreline"

static func release_pair(b,u):
 var other=u.get("pickup",u.get("ferry",0))
 if other:
  for v in b.army:
   if v.id==other:
    if v.has("naval"):
     v.pickup=0
     v.target=null
    else:v.erase("ferry")
    break
 u.erase("ferry")
 if u.has("naval"):u.pickup=0

static func march(b,v,dt):
 if v.retreat or v.hp<24 or not b.army.any(func(a):return a.id==v.ferry and a.hp>0 and a.pickup==v.id):
  release_pair(b,v)
  return false
 v.task="Boarding"
 v.moving=false
 if v.p.distance_to(v.beach)>1.5:b.move(v,v.beach,dt)
 return true

static func land(b,u):
 var v=u.cargo
 for j in 25:
  var p=shore(u.target,3)+Vector2(signf(u.target.x)*floor(j/5.0)*3,(j%5-2)*3)
  if not b.passable(p,v.tank) or b.army.any(func(a):return a.p.distance_to(p)<2.5):continue
  if (b.posts+b.walls+b.supply.yards[0]+b.supply.yards[1]).any(func(a):return a.p.distance_to(p)<5):continue
  u.cargo=null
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
  b.order([v],null if v.side else p+Vector2(signf(p.x)*6,0))
  u.target=null
  u.task="Landed"
  return
 u.task="Beach blocked"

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
  if u.cargo!=null:u.task="Carrying "+u.cargo.k
  if u.pickup:
   for v in b.army:
    if v.id!=u.pickup:continue
    if not valid(v) or v.get("ferry",0)!=u.id:break
    u.task="Rendezvous"
    if not u.moving and v.p.distance_to(v.beach)<3:
     release_pair(b,u)
     b.order([v],null)
     v.aboard=true
     b.disband(v)
     b.army.erase(v)
     u.cargo=v
     u.target=null
    return
   u.pickup=0
  elif u.cargo!=null and not u.moving and u.target!=null and not Coast.water(u.target):
   land(b,u)
  elif u.side and not u.retreat:
   if u.cargo!=null:u.target=Vector2(-640,55)
   else:
    for v in b.army:
     if v.side==u.side and valid(v) and v.p.x>620 and v.k in ["RIF","HVI","LT","HT","AT"] and not v.has("ferry"):
      pickup(b,u,v)
      break
  return
 if u.side and u.target==null:u.target=Vector2(0,0 if u.k=="CRS" else -48)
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
  if v.side==u.side or v.hp<=0 or not v.seen or v.air!=(u.k=="DDG"):continue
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
 for j in 3:b.launch(u,point+across*((j-1)*4),"ART",u.stats.damage,j)
