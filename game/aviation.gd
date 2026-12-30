extends RefCounted

const HEIGHT=13.0
const RADAR_RANGE=250
const RANGE=200
const JET_HEIGHT=52.0
const RETURN_SPEED=.7
const SORTIE_SECONDS=150.0

static func fuel_capacity(b,speed):
 # Allow a round trip across the larger maps plus a reserve for runway traffic.
 return maxf(SORTIE_SECONDS,2*b.extent.length()*(1+1/RETURN_SPEED)/speed+40)

static func fly_jet(b,u,dt):
 var previous=u.p
 if u.service_at<0:
  u.fuel=maxf(0,u.fuel-dt)
  var home=b.supply.yards[u.side][b.supply.AIRFIELD].p
  var reserve=maxf(.2*u.capacity,25+u.p.distance_to(home)/(u.stats.speed*RETURN_SPEED))
  if u.fuel<=reserve:
   u.low_fuel=true
   u.retreat=true
   u.erase("payload")
 if u.retreat:
  runway(b,u,dt)
  if u.low_fuel and u.service_at<0:u.task="Low fuel • "+u.task
 else:jet(b,u,dt)
 # Runway entry, takeoff and map-edge clipping can change the true ground track.
 var delta=u.p-previous
 if not delta.is_zero_approx():
  u.dir=delta.normalized()
  u.velocity=delta/maxf(dt,.001)
 u.moving=not delta.is_zero_approx()

const CAPACITY=2
const MISSILES=6
const LANDED=1.36
const SERVICE_SECONDS=5.0

static func eligible(u,v):
 return not v.tank and v.side==u.side and not v.retreat and not v.forced_return and v.hp>0 and v.wall<0

static func request_pickup(b,u,v):
 if u.cargo!=null or u.retreat or not eligible(u,v):return "Pickup unavailable"
 if not u.moving and u.p.distance_to(v.p)<8:return cargo_action(b,u,v)
 b.order([u],v.p)
 u.pickup=v.id
 return "Picking up "+v.k

static func cargo_action(b,u,requested=null):
 if u.k!="TH" or u.hp<=0 or u.retreat:return "Select an available transport"
 if b.city and u.cargo!=null and not u.moving:
  for i in b.walls.size():
   var w=b.walls[i]
   if w.has("roof") and u.p.distance_to(w.p+Vector2(0,-16))<11:return b.drop_order(u,i)
 if u.moving:return "Hover before loading or unloading"
 if requested!=null and u.cargo!=null:return "Transport full"
 if u.cargo==null:
  var nearest=null
  var reach=8.0
  for v in b.army:
   if (requested!=null and requested!=v) or not eligible(u,v):continue
   var d=u.p.distance_to(v.p)
   if d<reach:
    reach=d
    nearest=v
  if nearest==null:return "Hover within 8 of friendly infantry in the open"
  if nearest.minigun:nearest.spin=0.0
  b.order([nearest],null)
  b.disband(nearest)
  b.army.erase(nearest)
  nearest.aboard=true
  b.order([u],u.p)
  u.cargo=nearest
  return "Boarded "+nearest.k
 for j in 16:
  var p=u.p+Vector2.from_angle(j*2.4)*(1+j*.25)
  if not b.in_bounds(p) or not b.passable(p) or (not b.ash and abs(p.x)<5 and abs(p.y-b.crossing(p.y))>2):continue
  if b.army.any(func(v):return not v.air and v.p.distance_to(p)<2.4):continue
  if (b.bases+b.posts+b.walls+b.supply.yards[0]+b.supply.yards[1]).any(func(a):return a.p.distance_to(p)<3):continue
  var v=u.cargo
  u.cargo=null
  u.doors=[null,null]
  u.pursuit=0
  v.p=p
  v.lane=b.closest_lane(p.y)
  v.seen=not v.get("cloaked",false) and b.visible_at(p,1-v.side)
  v.moving=false
  v.still=0
  v.deployed=false
  v.erase("aboard")
  b.army.append(v)
  b.enlist(v)
  b.order([v],p)
  return "Deployed "+v.k
 return "Move over clear ground"

# Local +X is the nose, +Z is starboard. Share the pose with the missile pods.
static func frame(u):
 return Basis(Vector3.UP,-u.dir.angle())*Basis(Vector3.BACK,u.pitch)*Basis(Vector3.RIGHT,u.bank)

static func travel(b,u,dest,dt,face=Vector2.ZERO):
 if dt<=0:return
 var offset=dest-u.p
 var distance=offset.length()
 var course=offset.normalized()
 var old=u.velocity
 var brake=9.0 if u.k=="AH" else 8.0
 # Leave braking margin and ease through the last metre to a stable hover.
 var speed=minf(u.stats.speed,minf(sqrt(1.5*brake*distance),distance*3.5))
 var wanted=course*speed
 var limit=6.0 if u.k=="AH" else 5.5
 if old.dot(wanted-old)<0:limit=brake
 u.velocity=old.move_toward(wanted,limit*dt)
 if distance<.08 and u.velocity.length()<.4:
  u.velocity=Vector2.ZERO
  u.p=dest
 else:
  u.p=(u.p+(old+u.velocity)*(.5*dt)).clamp(-b.extent,b.extent)
 if face==Vector2.ZERO and distance>.4 and (distance>12 or u.dir.dot(course)>-.7):
  face=course
 if face!=Vector2.ZERO:
  u.dir=Vector2.from_angle(rotate_toward(u.dir.angle(),face.angle(),dt*1.7))
 var accel=(u.velocity-old)/dt
 var pitch=clampf(-.032*accel.dot(u.dir)-.008*u.velocity.dot(u.dir),-.29,.26)
 var bank=clampf(.04*u.dir.cross(accel)+.012*u.dir.cross(u.velocity),-.30,.30)
 var blend=1.0-exp(-5*dt)
 u.pitch=lerpf(u.pitch,pitch,blend)
 u.bank=lerpf(u.bank,bank,blend)
 u.moving=u.velocity.length()>.1

static func lift(u,target,dt):
 u.lift_time=move_toward(u.lift_time,target,dt/2.6)
 u.altitude=lerpf(LANDED,HEIGHT,smoothstep(0,1,u.lift_time))

# Reserve the pad on approach, keeping it occupied through climb-out.
static func service(b,u,dt):
 var field=b.supply.yards[u.side][b.supply.AIRFIELD]
 if not b.supply.ready_site(u.side,field.index):
  u.task="Await airfield"
  travel(b,u,b.bases[u.side].p,dt)
  return
 if u.departing:
  u.task="Taking off"
  lift(u,1.0,dt)
  if u.altitude>=HEIGHT:
   u.departing=false
   u.service_at=-1.0
   u.retreat=false
   u.turnaround=0.0
   if u.target==null and u.k=="TH":u.target=field.p+Vector2(12*(1-2*u.side),0)
  return
 if u.service_at<0 and u.p.distance_to(field.p)>14:
  u.task="Return to airfield"
  travel(b,u,field.p,dt)
  return
 if u.service_at<0:u.service_at=b.clock
 var ahead=0
 for other in b.army:
  if not other.air or other.k=="JET" or other.side!=u.side or other.hp<=0 or other.service_at<0:continue
  if other.service_at<u.service_at or (other.service_at==u.service_at and other.id<u.id):ahead+=1
 if ahead:
  u.task="Await pad"
  travel(b,u,(field.p+Vector2.from_angle(ahead*2.4)*12).clamp(-b.extent,b.extent),dt)
  return
 if u.p.distance_to(field.p)>.05 or u.velocity!=Vector2.ZERO:
  u.task="Approach"
  travel(b,u,field.p,dt)
  return
 travel(b,u,field.p,dt,Vector2(1-2*u.side,0))
 if u.altitude>LANDED:
  u.task="Landing"
  if u.lift_time>=1:u.pad_entry=u.altitude
  lift(u,0.0,dt)
  u.altitude=lerpf(LANDED,u.get("pad_entry",HEIGHT),smoothstep(0,1,u.lift_time))
  return
 u.task="Repair and reload"
 u.hp=minf(100,u.hp+dt*10)
 u.turnaround+=dt
 if u.turnaround>=SERVICE_SECONDS and u.hp>=100:
  if u.k=="AH":u.missiles=MISSILES
  u.flares=CAPACITY
  u.flare_ready=b.clock
  u.departing=true

static func crew(u):
 if u.cargo==null:return 0
 return mini(2,ceili(u.cargo.hp*u.cargo.stats.troops/100))

# Door 0 covers port and door 1 starboard. A lone gunner takes the nearer threat.
static func door_fire(b,u,lock,dt):
 u.doors=[null,null]
 var count=crew(u)
 if count==0:return
 var targets=[null,null]
 var scores=[INF,INF]
 for v in b.army:
  if v.side==u.side or v.hp<=0 or (not v.seen and v!=lock) or v.air or v.k in ["LT","HT"]:continue
  var offset=v.p-u.p
  if offset.length_squared()>b.SECONDARY.TH**2:continue
  var across=u.dir.cross(offset)
  if absf(across)<1.4:continue
  var side=1 if across>0 else 0
  var score=offset.length_squared()-(10000 if v==lock else 0)
  if score<scores[side]:
   scores[side]=score
   targets[side]=v
 if count==1:u.door=1 if scores[1]<scores[0] else 0
 for i in 2:
  u.door_cd[i]=maxf(0,u.door_cd[i]-dt)
  if targets[i]==null or (count==1 and i!=u.door):continue
  u.doors[i]=targets[i].p
  if u.door_cd[i]<=0:
   u.door=i
   b.fire(u,targets[i],true)
   u.door_cd[i]=.1

static func transport(b,u,lock,dt):
 var dest=u.target if u.target!=null and not u.hold else u.p
 if u.has("drop"):
  if not b.roof_free(u.drop):
   b.order([u],u.p)
   return
  u.task="Rooftop drop"
  travel(b,u,dest,dt)
  if not u.moving and u.p.distance_to(dest)<.2:
   u.altitude=move_toward(u.altitude,b.walls[u.drop].roof+3,dt*9)
   if absf(u.altitude-b.walls[u.drop].roof-3)<.05:b.finish_drop(u)
  return
 if u.pickup:
  var squad=null
  for v in b.army:
   if v.id==u.pickup and eligible(u,v):squad=v
  if squad==null:
   b.order([u],u.p)
   dest=u.p
  else:
   u.task="Pickup"
   travel(b,u,u.p if u.p.distance_to(squad.p)<6 else squad.p,dt)
   if not u.moving and u.p.distance_to(squad.p)<8:cargo_action(b,u,squad)
   return
 var face=Vector2.ZERO
 if lock!=null and crew(u)>0:
  var bearing=u.p.direction_to(lock.p)
  face=bearing.rotated(-PI/2 if u.dir.cross(bearing)>=0 else PI/2)
  dest=b.firing_position(u,lock,b.SECONDARY.TH)
 travel(b,u,dest,dt,face)
 door_fire(b,u,lock,dt)
 u.task="Flying" if u.moving else "Covering" if u.doors!=[null,null] else "Hover"

# The strip is aligned with world X on both teams. Use a separate landing
# queue so a helicopter parked on the pad cannot hold up a jet on final.
static func runway(b,u,dt):
 var pad=b.supply.yards[u.side][b.supply.AIRFIELD]
 var centre=pad.p+Vector2(0,-9)*b.supply.model_scale(5)
 var axis=Vector2(1-2*u.side,0)
 var inbound=axis if b.in_bounds(centre-axis*36,1) else -axis
 if not b.supply.ready_site(u.side,pad.index):
  u.task="Await airfield"
  travel(b,u,b.bases[u.side].p,dt)
  return
 if u.service_at<0:
  var occupied=b.army.any(func(v):return v.side==u.side and v.k=="JET" and v.id!=u.id and v.service_at>=0 and v.hp>0)
  var final=centre-inbound*36
  u.task="Await runway" if occupied else "Final approach"
  var approach=final+Vector2(0,15) if occupied else final
  var speed=u.stats.speed*(RETURN_SPEED if u.low_fuel else 1.0)
  u.p=u.p.move_toward(approach.clamp(-b.extent,b.extent),speed*dt)
  u.pitch=move_toward(u.pitch,0,dt)
  u.bank=move_toward(u.bank,0,dt)
  if occupied or u.p.distance_to(final)>.01:return
  u.service_at=b.clock
  u.turnaround=0
  u.dir=axis
  u.velocity=Vector2.ZERO
  u.entry_height=u.altitude
 u.bank=0.0
 u.dir=axis
 var previous=u.p
 if u.departing:
  u.task="Takeoff"
  u.turnaround+=dt
  var t=clampf(u.turnaround/2.6,0,1)
  u.p=centre+axis*42*t*t
  u.pitch=.23*sin(t*PI)
  u.altitude=lerpf(LANDED,JET_HEIGHT,smoothstep(.4,1,t))
  if t>=1:
   u.retreat=false
   u.departing=false
   u.service_at=-1
   u.turnaround=0
 elif b.clock-u.service_at<3:
  u.task="Landing"
  var t=(b.clock-u.service_at)/3.0
  u.dir=inbound
  u.p=centre-inbound*36*(1-t)
  u.altitude=lerpf(u.entry_height,LANDED,smoothstep(0,.74,t))
  u.pitch=-.16*sin(t*PI)
 else:
  u.p=centre
  u.pitch=0
  u.altitude=LANDED
  u.task="Repair and reload"
  u.turnaround+=dt
  u.hp=minf(100,u.hp+dt*10)
  if u.turnaround>=SERVICE_SECONDS and u.hp>=100:
   u.fuel=u.capacity
   u.low_fuel=false
   u.missiles=4
   u.bombs=3
   u.flares=CAPACITY
   u.flare_ready=b.clock
   u.turnaround=0
   u.departing=true
 u.p=u.p.clamp(-b.extent,b.extent)
 u.velocity=(u.p-previous)/maxf(.001,dt)
 u.moving=u.velocity.length()>.1

static func jet(b,u,dt):
 var lock=b.contact(u)
 var dest=u.target if u.target!=null else b.points[u.lane].p
 var victim=null
 var best=INF
 var ground=null
 for v in b.army:
  if v.side==u.side or (not v.seen and v!=lock) or v.hp<=0:continue
  var r=u.p.distance_to(v.p)
  if v.air and r<=u.stats.range and (r<best or v==lock):
   victim=v
   best=-1 if v==lock else r
  elif not v.air and r<18 and (ground==null or v.tank):ground=v
 if victim!=null and u.missiles>0 and u.cd<=0:
  b.launch(u,victim.p,"AT",u.stats.damage,0,victim)
  u.cd=u.stats.reload
  u.missiles-=1
  u.fired=b.clock
 if lock!=null:dest=lock.p
 elif u.pursuit:u.pursuit=0
 if u.target==null and ground!=null and u.bombs>0:dest=ground.p
 var attack=u.has("payload") or (u.target==null and ground!=null)
 var distance=u.p.distance_to(dest)
 if attack and distance<=15 and u.bombs>0 and u.mg<=0:
  var incendiary=u.get("payload",160)==161
  b.launch(u,dest,"ART",34 if incendiary else 110)
  var bomb=b.rounds.back()
  bomb.radius=7.0
  bomb.napalm=incendiary
  u.bombs-=1
  u.mg=4.5
  u.erase("payload")
  u.target=null
  u.task="Release"
 elif attack:u.task="Attack run"
 else:u.task="Air patrol"
 # A moving orbit keeps the aircraft flying through the patrol point.
 var desired=u.p.direction_to(dest)
 if distance<28 and not attack:desired=desired.rotated(1.28)
 var heading=u.dir.angle()
 var turn=angle_difference(heading,desired.angle())
 u.dir=Vector2.from_angle(rotate_toward(heading,desired.angle(),dt*2.25))
 u.bank=move_toward(u.bank,clampf(turn,-.68,.68),dt*2.8)
 u.velocity=u.dir*u.stats.speed*(.47 if attack and distance<52 else 1.0)
 u.p=(u.p+u.velocity*dt).clamp(-b.extent,b.extent)
 u.moving=true
 if u.bombs<=0 or u.missiles<=0:u.retreat=true

# Guidance uses world elevation. Keep altitude above the local ground for
# aiming, hit detection, aircraft selection and the existing landing routines.
static func cruise_height(b,p,jet):
 if jet:return 76.0 if b.city else JET_HEIGHT
 if not b.city:return 17.0 if b.ash and not b.ocean else HEIGHT
 var y=HEIGHT
 # A continuous approach slope avoids jumps at skyline grid boundaries.
 for tower in b.ash.TOWERS:
  var gap=maxf(0,p.distance_to(Vector2(tower[0],tower[1]))-32)
  y=maxf(y,tower[2]+8-gap*.26)
 return y

static func update(b,u,dt):
 var previous=b.surface(u.p)+u.altitude
 var dropping=u.has("drop") and u.target!=null and u.p.distance_to(u.target)<.2 and not u.moving
 var taking_off=u.departing
 advance(b,u,dt)
 var jet=u.k=="JET"
 # Runway and pad animations own vertical motion until lift-off.
 if dropping or taking_off or (u.service_at>=0 and (jet or u.lift_time<1)):return
 var ground=b.surface(u.p)
 var target=cruise_height(b,u.p,jet)
 # Sample ahead so ridges prompt a climb while craters never pull us down.
 if not jet and b.ash and not b.ocean:
  for i in 5:
   var p=u.p+u.velocity*(i*.55)
   var floor_y=b.surface(p)+7
   if b.city:floor_y=maxf(floor_y,b.ash.skyline.get(Vector2i((p/24).round()),0))
   target=maxf(target,floor_y)
 var rate=12.0 if jet or target>previous else 4.0
 u.altitude=maxf(4.0,move_toward(previous,target,rate*dt)-ground)

static func advance(b,u,dt):
 u.cd-=dt
 u.mg-=dt
 u.moving=false
 u.gun_target=null
 if u.k=="HKD":
  hunter(b,u,dt)
  return
 if u.hp<=35 or (u.k=="AH" and u.missiles==0):u.retreat=true
 if u.k=="JET":
  fly_jet(b,u,dt)
  return
 if u.retreat:
  u.erase("drop")
  if u.k=="TH":
   u.pickup=0
   u.doors=[null,null]
  service(b,u,dt)
  return
 var lock=b.contact(u)
 if u.pursuit and lock==null:u.pursuit=0
 if u.k=="TH":
  transport(b,u,lock,dt)
  return
 var dest=lock.p if lock!=null else u.target
 if u.hold:dest=u.p
 elif dest==null:dest=b.points[u.lane].p if u.k=="AH" else u.p
 var missile=null
 var soft=null
 var best=INF
 var nearest=INF
 var approach=null
 var near_gap=INF
 for v in b.army+b.targets_sites:
  if v.side==u.side or v.hp<=0 or (not v.seen and v!=lock):continue
  if v.has("i") and not b.targetable(v) and v!=lock:continue
  var distance=u.p.distance_to(v.p)
  var priority=distance-(100 if v==lock else 0)-(65 if v.get("air",false) else 30 if v.tank else 0)
  var gun_priority=distance+(25 if v.tank else 0)-(100 if v==lock else 0)
  if not v.has("i") and not v.tank and distance<=u.stats.range and distance<near_gap:
   approach=v
   near_gap=distance
  if not v.has("i") and not v.air and v.k not in ["HT","LT"] and distance<=b.SECONDARY.AH and gun_priority<nearest:
   soft=v
   nearest=gun_priority
  if u.k=="AH" and (v.tank or v.has("i")) and distance<=u.stats.range and priority<best:
   missile=v
   best=priority
 if missile==null and soft!=null and not soft.tank and soft.k in ["MG","MTR","AT","HVI"]:missile=soft
 var victim=missile if missile!=null else soft
 if lock!=null and (lock==missile or lock==soft):victim=lock
 u.task="Hover"
 # Aim for the firing position before arriving so the flight controller
 # has room to brake. A waypoint remains a fly-through order.
 var engage=lock if lock!=null else victim if victim!=null else approach
 if not u.hold and engage!=null and (lock!=null or u.target==null):
  var reach=u.stats.range if engage.tank or engage.has("i") else b.SECONDARY.AH
  dest=b.firing_position(u,engage,reach)
 else:u.erase("range_lock")
 if victim!=null:u.task="Strike"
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
   u.mg=.14
 travel(b,u,dest,dt,u.p.direction_to(victim.p) if victim!=null else Vector2.ZERO)
 if u.moving:u.task="Flying"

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
  v.flare_height=v.altitude
  v.flare_pos=v.p
  point+=Vector3(-v.dir.x*4,-2,-v.dir.y*4)
  r.decoy=true
  r.erase("lock")
 r.impact=point
 r.p=Vector2(point.x,point.z)

# Hunter-killers share helicopter flight smoothing, but use the factory
# repair pad and carry neither passengers nor airfield ordnance.
static func hunter(b,u,dt):
 if u.hp<=35:
  u.retreat=true
  u.hold=false
 if u.retreat:
  var factory=b.supply.factories[u.side]
  var home=factory.p if factory!=null and b.supply.ready_site(u.side,factory.index) else b.bases[u.side].p
  travel(b,u,home,dt)
  u.task="Returning for repair"
  if u.p.distance_to(home)<2:
   u.task="Repairing"
   u.hp=minf(100,u.hp+dt*7)
   if u.hp>=100:
    u.retreat=false
    u.forced_return=false
    u.target=null
    u.pursuit=0
  return
 var lock=b.contact(u)
 if lock==null:u.pursuit=0
 var goal=lock.p if lock!=null else u.target
 if goal==null:goal=b.points[u.lane].p
 var victim=null
 var best=INF
 for v in b.army+b.targets_sites:
  if v.side==u.side or v.hp<=0 or v.get("air",false) or (not v.seen and v!=lock):continue
  if v.has("i") and not b.targetable(v):continue
  var dist=u.p.distance_to(v.p)
  if dist>u.stats.range:continue
  var rank=dist+(45 if v.tank else 0)-(180 if v==lock else 0)
  if rank<best:
   best=rank
   victim=v
 var engage=lock if lock!=null else victim
 if u.hold:goal=u.p
 elif engage!=null:goal=b.firing_position(u,engage,u.stats.range)
 else:u.erase("range_lock")
 var face=Vector2.ZERO
 u.task="Patrol"
 if victim!=null:
  face=u.p.direction_to(victim.p)
  u.gun_target=victim.p
  u.gun_time=b.clock
  u.bearing=face.angle()
  u.task="Engaging"
  if u.cd<=0:b.fire(u,victim)
 travel(b,u,goal,dt,face)
