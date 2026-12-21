extends RefCounted

const HEIGHT=6.5
const RANGE=46
const CAPACITY=2

static func cargo_action(b,u):
 if u.k!="TH" or u.hp<=0 or u.retreat:return "Select an available transport"
 if u.moving:return "Hover before loading or unloading"
 if u.cargo==null:
  var nearest=null
  var reach=8.0
  for v in b.army:
   if v.module!="" or v.tank or v.side!=u.side or v.retreat or v.hp<=0 or v.wall>=0:continue
   var d=u.p.distance_to(v.p)
   if d<reach:
    reach=d
    nearest=v
  if nearest==null:return "Hover within 8 of friendly infantry in the open"
  if nearest.minigun:nearest.spin=0.0
  b.order([nearest],null)
  b.disband(nearest)
  b.army.erase(nearest)
  u.cargo=nearest
  return "Boarded "+nearest.k
 for j in 16:
  var p=u.p+Vector2.from_angle(j*2.4)*(1+j*.25)
  if abs(p.x)>228 or abs(p.y)>256 or not b.passable(p) or (not b.ash and abs(p.x)<5 and abs(p.y-b.crossing(p.y))>2):continue
  if b.army.any(func(v):return not v.air and v.p.distance_to(p)<2.4):continue
  if (b.bases+b.posts+b.walls+b.supply.yards[0]+b.supply.yards[1]).any(func(a):return a.p.distance_to(p)<3):continue
  var v=u.cargo
  u.cargo=null
  v.p=p
  v.lane=b.closest_lane(p.y)
  v.seen=b.visible_at(p,1-v.side)
  v.moving=false
  v.still=0
  v.deployed=false
  b.army.append(v)
  b.enlist(v)
  b.order([v],p)
  return "Deployed "+v.k
 return "Move over clear ground"

static func update(b,u,dt):
 var home=b.bases[u.side].p
 u.cd-=dt
 u.moving=false
 if u.hp<30:u.retreat=true
 if u.p.distance_to(home)<10:
  u.hp=min(100,u.hp+dt*8)
  u.flares=CAPACITY
  if u.hp>=100:u.retreat=false
 var dest=u.target
 var lock=b.contact(u)
 if u.pursuit and lock==null:u.pursuit=0
 if lock!=null:dest=lock.p
 if u.retreat:dest=home
 elif u.hold:dest=u.p
 elif dest==null:
  dest=b.points[u.lane].p if u.k=="AH" else u.p
 u.task="Refit" if u.retreat else "Hover"
 if u.k=="AH" and not u.retreat:
  var victim=null
  var best=INF
  for v in b.army+b.posts:
   if v.side==u.side or v.hp<=0 or not v.seen or v.get("air",false):continue
   if v.has("i") and (v.i not in [1,2,3,4,10] or v.progress<1):continue
   var distance=u.p.distance_to(v.p)
   if distance>u.stats.range:continue
   var priority=distance-(100 if v==lock else 10 if v.tank else 0)
   if priority<best:
    victim=v
    best=priority
  if victim!=null:
   if u.target==null or lock==victim:dest=u.p
   u.dir=u.p.direction_to(victim.p)
   u.task="Strike"
   if u.cd<=0:
    b.launch(u,victim.p,"AT",u.stats.damage,0,victim if victim.tank else null)
    u.cd=u.stats.reload*(.85 if b.supply.unlocked[u.side].has(3) else 1.0)
    u.fired=b.clock
 if u.p.distance_to(dest)>.2:
  if u.task!="Strike":u.dir=u.p.direction_to(dest)
  u.p=u.p.move_toward(dest,u.stats.speed*dt)
  u.moving=true
  if not u.retreat:u.task="Flying"

static func guide(b,r):
 var v=r.lock
 if v.hp<=0 or not b.army.has(v):
  r.erase("lock")
  return
 var point=Vector3(v.p.x,b.surface(v.p)+(HEIGHT if v.air else .85),v.p.y)
 if v.air and v.flares>0 and b.clock>=v.flare_ready and r.end-b.clock<=.38:
  v.flares-=1
  v.flare_ready=b.clock+6
  v.flare_time=b.clock
  v.flare_pos=v.p
  point+=Vector3(-v.dir.x*4,-2,-v.dir.y*4)
  r.decoy=true
  r.erase("lock")
 r.impact=point
 r.p=Vector2(point.x,point.z)
