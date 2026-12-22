extends RefCounted

const HEIGHT=6.5
const RANGE=46
const CAPACITY=2
const MISSILES=6
const LANDED=1.36
const SERVICE_SECONDS=5.0

static func cargo_action(b,u):
 if u.k!="TH" or u.hp<=0 or u.retreat:return "Select an available transport"
 if u.moving:return "Hover before loading or unloading"
 if u.cargo==null:
  var nearest=null
  var reach=8.0
  for v in b.army:
   if v.tank or v.side!=u.side or v.retreat or v.hp<=0 or v.wall>=0:continue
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
  if not b.in_bounds(p) or not b.passable(p) or (not b.ash and abs(p.x)<5 and abs(p.y-b.crossing(p.y))>2):continue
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

static func travel(u,dest,dt):
 if u.p.distance_to(dest)<=.05:return
 u.dir=u.p.direction_to(dest)
 u.p=u.p.move_toward(dest,u.stats.speed*dt)
 u.moving=true

# Reserve the pad on approach, keeping it occupied through climb-out.
static func service(b,u,dt):
 var field=b.supply.yards[u.side][b.supply.AIRFIELD]
 if not b.supply.ready_site(u.side,field.index):
  u.task="Await airfield"
  travel(u,b.bases[u.side].p,dt)
  return
 if u.departing:
  u.task="Taking off"
  u.altitude=move_toward(u.altitude,HEIGHT,dt*2.5)
  if u.altitude>=HEIGHT:
   u.departing=false
   u.service_at=-1.0
   u.retreat=false
   u.turnaround=0.0
   if u.target==null and u.k=="TH":u.target=field.p+Vector2(12*(1-2*u.side),0)
  return
 if u.service_at<0 and u.p.distance_to(field.p)>14:
  u.task="Return to airfield"
  travel(u,field.p,dt)
  return
 if u.service_at<0:u.service_at=b.clock
 var ahead=0
 for other in b.army:
  if not other.air or other.side!=u.side or other.hp<=0 or other.service_at<0:continue
  if other.service_at<u.service_at or (other.service_at==u.service_at and other.id<u.id):ahead+=1
 if ahead:
  u.task="Await pad"
  travel(u,(field.p+Vector2.from_angle(ahead*2.4)*12).clamp(-b.extent,b.extent),dt)
  return
 if u.p.distance_to(field.p)>.05:
  u.task="Approach"
  travel(u,field.p,dt)
  return
 u.p=field.p
 u.dir=Vector2(1-2*u.side,0)
 if u.altitude>LANDED:
  u.task="Landing"
  u.altitude=move_toward(u.altitude,LANDED,dt*2.5)
  return
 u.task="Repair and reload"
 u.hp=minf(100,u.hp+dt*10)
 u.turnaround+=dt
 if u.turnaround>=SERVICE_SECONDS and u.hp>=100:
  if u.k=="AH":u.missiles=MISSILES
  u.flares=CAPACITY
  u.flare_ready=b.clock
  u.departing=true

static func update(b,u,dt):
 u.cd-=dt
 u.mg-=dt
 u.moving=false
 u.gun_target=null
 if u.hp<=35 or (u.k=="AH" and u.missiles==0):u.retreat=true
 if u.retreat:
  service(b,u,dt)
  return
 var lock=b.contact(u)
 if u.pursuit and lock==null:u.pursuit=0
 var dest=lock.p if lock!=null else u.target
 if u.hold:dest=u.p
 elif dest==null:dest=b.points[u.lane].p if u.k=="AH" else u.p
 var missile=null
 var soft=null
 var best=INF
 var nearest=INF
 for v in b.army+b.posts:
  if v.side==u.side or v.hp<=0 or not v.seen or v.get("air",false):continue
  if v.has("i") and (v.i not in [1,2,3,4,10] or v.progress<1):continue
  var distance=u.p.distance_to(v.p)
  var priority=distance-(100 if v==lock else 0)
  if not v.has("i") and v.k not in ["HT","LT"] and distance<=(18 if u.k=="AH" else 12) and priority<nearest:
   soft=v
   nearest=priority
  if u.k=="AH" and (v.tank or v.has("i")) and distance<=u.stats.range and priority<best:
   missile=v
   best=priority
 var victim=missile if missile!=null else soft
 if lock!=null and (lock==missile or lock==soft):victim=lock
 u.task="Hover"
 if victim!=null:
  if (u.k=="AH" and u.target==null) or lock==victim:dest=u.p
  u.task="Strike"
  u.dir=u.p.direction_to(victim.p)
 if missile!=null and u.cd<=0:
  b.launch(u,missile.p,"AT",u.stats.damage,0,missile if not missile.has("i") else null)
  u.missiles-=1
  u.cd=u.stats.reload*(.85 if b.supply.unlocked[u.side].has(3) else 1.0)
  u.fired=b.clock
  if u.missiles==0:u.retreat=true
 if soft!=null:
  u.gun_target=soft.p
  if u.mg<=0:
   b.fire(u,soft,true)
   u.mg=.14 if u.k=="AH" else .24
 if u.p.distance_to(dest)>.2:
  if victim==null:u.dir=u.p.direction_to(dest)
  u.p=u.p.move_toward(dest,u.stats.speed*dt)
  u.moving=true
  u.task="Flying"

static func guide(b,r):
 var v=r.lock
 if v.hp<=0 or not b.army.has(v):
  r.erase("lock")
  return
 var point=Vector3(v.p.x,b.surface(v.p)+(v.altitude if v.air else .85),v.p.y)
 if v.air and v.altitude>LANDED and v.flares>0 and b.clock>=v.flare_ready and r.end-b.clock<=.38:
  v.flares-=1
  v.flare_ready=b.clock+6
  v.flare_time=b.clock
  v.flare_pos=v.p
  point+=Vector3(-v.dir.x*4,-2,-v.dir.y*4)
  r.decoy=true
  r.erase("lock")
 r.impact=point
 r.p=Vector2(point.x,point.z)
