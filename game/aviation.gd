extends RefCounted

const HEIGHT=13.0
const RADAR_RANGE=250
const RANGE=200
const JET_HEIGHT=52.0
const RETURN_SPEED=.7
const SORTIE_SECONDS=105.0

static func fuel_capacity(b,speed):
 # Allow a round trip across the larger maps plus a reserve for runway traffic.
 return maxf(SORTIE_SECONDS,1.65*b.extent.length()*(1+1/RETURN_SPEED)/speed+40)

static func fly_jet(b,u,dt):
 var previous=u.p
 if u.has("parked"):
  u.task="In hangar"
  u.moving=false
  u.velocity=Vector2.ZERO
  return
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
  if delta.length_squared()>.000001:u.dir=delta.normalized()
  u.velocity=delta/maxf(dt,.001)
 else:u.velocity=Vector2.ZERO
 u.moving=not delta.is_zero_approx()

const CAPACITY=2
const MISSILES=6
const LANDED=1.36
const SERVICE_SECONDS=5.0

static func eligible(u,v):
 return not v.tank and v.side==u.side and not v.retreat and not v.forced_return and v.hp>0 and v.wall<0

static func request_pickup(b,u,v):
 if u.k not in ["TH","IFV"] or u.hp<=0 or u.retreat or u.has("second") or u.pickup or not eligible(u,v) or v.has("aboard") or v.has("ferry") or v.has("ride"):return "Pickup unavailable"
 if b.ocean and not u.air and u.p.x*v.p.x<0:return "Use a sea transport"
 if not u.air and not u.moving and u.p.distance_to(v.p)<8:return cargo_action(b,u,v)
 var meet=u.p.lerp(v.p,.65)
 if not b.passable(meet) or (b.ocean and meet.x*v.p.x<=0):meet=v.p
 b.order([u],meet)
 b.order([v],meet)
 v.ride=u.id
 u.pickup=v.id
 u.timeout=b.clock+30+u.p.distance_to(v.p)/minf(u.stats.speed,v.stats.speed)*2
 return "Rendezvous with "+v.k

static func deliver(b,u,p):
 if u.cargo==null or u.retreat or not b.passable(p) or b.open_water(p) or (b.ocean and not u.air and u.p.x*p.x<0):return "Choose accessible ground"
 b.order([u],p)
 u.delivery=p
 u.timeout=b.clock+40+2*u.p.distance_to(p)/u.stats.speed
 return "Unloading on arrival"

static func shuttle(b,u,dt):
 if u.has("rise"):
  u.altitude=move_toward(u.altitude,HEIGHT,dt*6)
  u.task="Lifting off"
  if u.altitude>=HEIGHT:u.erase("rise")
  return true
 if u.has("ride"):
  if u.hp>=24 and u.morale>12 and not u.retreat and b.army.any(func(t):return t.id==u.ride and t.hp>0 and t.pickup==u.id and not t.retreat):
   u.task="Rendezvous"
   u.moving=false
   u.pack=maxf(0,u.pack-dt)
   u.incoming-=dt
   b.move(u,u.target,dt)
   return true
  u.erase("ride")
 if not u.get("pickup",0) and not u.has("delivery"):return false
 if u.retreat or u.hp<=35 or b.clock>u.timeout:
  u.pickup=0
  u.erase("delivery")
  b.order([u],null)
  return false
 var rider=null
 var goal=u.target
 if u.pickup:
  for v in b.army:
   if v.id==u.pickup and v.get("ride",0)==u.id and eligible(u,v):rider=v
  if rider==null:
   b.order([u],null)
   return false
  if u.p.distance_to(goal)<5:goal=rider.p
  if u.p.distance_to(rider.p)<6:goal=u.p
 u.task="Pickup" if rider!=null else "Deliver"
 u.moving=false
 u.incoming-=dt
 if u.air:travel(b,u,goal,dt)
 elif u.p.distance_to(goal)>3:b.move(u,goal,dt)
 if u.moving or u.p.distance_to(rider.p if rider!=null else goal)>=8:return true
 if u.air:
  if not b.passable(u.p) or b.open_water(u.p):
   if rider==null:
    b.order([u],null)
    return true
   u.target=rider.p
   travel(b,u,rider.p,dt)
   return true
  u.task="Landing"
  u.altitude=move_toward(u.altitude,LANDED,dt*6)
  if u.altitude>LANDED:return true
  u.rise=true
 var onward=u.get("route_drop")
 var result=cargo_action(b,u,rider)
 if rider!=null and rider.has("aboard") and onward!=null:
  deliver(b,u,onward)
  u.capture_drop=onward
 elif rider==null and u.cargo==null:b.order([u],null)
 elif result=="Move over clear ground":u.erase("delivery")
 return true

static func raid(b,s):
 if not b.response.enabled[s]:return
 for u in b.army:
  if u.k not in ["TH","IFV"] or u.side!=s or u.hp<75 or u.target!=null or u.retreat or u.hold or u.pursuit or u.cargo!=null or u.incoming>0 or u.has("operation") or u.has("relief") or u.has("reserve_at"):continue
  for site in b.supply.depots:
   if site.busy or site.owner==s or site.p.distance_to(u.p)<85 or not b.passable(site.p) or (b.ocean and not u.air and site.p.x*u.p.x<0):continue
   if b.army.any(func(v):return (v.side==s or v.seen) and v.p.distance_to(site.p)<35):continue
   for v in b.army:
    if v.side!=s or v.k not in ["RIF","HVI","AT"] or not b.response.available(v) or v.wall>=0 or v.has("reserve_at") or v.has("operation") or v.has("guard_site") or v.has("relief") or u.p.distance_to(v.p)>85:continue
    request_pickup(b,u,v)
    if not u.pickup and u.cargo==null:continue
    if u.pickup:u.route_drop=site.p
    elif u.cargo!=null:deliver(b,u,site.p)
    u.capture_drop=site.p
    return

static func cargo_action(b,u,requested=null):
 if u.k not in ["TH","IFV"] or u.hp<=0 or u.retreat:return "Select an available transport"
 if requested==null and u.k=="TH" and b.city and u.cargo!=null and not u.moving:
  for i in b.walls.size():
   var w=b.walls[i]
   if w.has("roof") and u.p.distance_to(w.p+Vector2(0,-16))<11:return b.drop_order(u,i)
 if u.air and u.altitude>LANDED and requested==null and u.cargo!=null:return deliver(b,u,u.p)
 if u.moving:return "Stop before loading or unloading"
 if requested!=null and u.has("second"):return "Transport full"
 if u.cargo==null or requested!=null:
  var nearest=null
  var reach=8.0
  for v in b.army:
   if (requested!=null and requested!=v) or not eligible(u,v):continue
   var d=u.p.distance_to(v.p)
   if d<reach:
    reach=d
    nearest=v
  if nearest==null:return "Move within 8 of friendly infantry in the open"
  if u.air and u.altitude>LANDED:return request_pickup(b,u,nearest)
  if nearest.minigun:nearest.spin=0.0
  b.order([nearest],null)
  b.disband(nearest)
  b.army.erase(nearest)
  nearest.aboard=true
  b.order([u],u.p)
  if u.cargo==null:u.cargo=nearest
  else:u.second=nearest
  return "Boarded "+nearest.k
 for j in 16:
  var p=u.p+Vector2.from_angle(j*2.4)*(1+j*.25)
  if not b.in_bounds(p) or not b.passable(p) or b.open_water(p) or (not b.ash and abs(p.x)<5 and abs(p.y-b.crossing(p.y))>2):continue
  if b.army.any(func(v):return not v.air and v.p.distance_to(p)<2.4):continue
  if (b.bases+b.posts+b.walls+b.supply.yards[0]+b.supply.yards[1]).any(func(a):return a.p.distance_to(p)<3):continue
  var v=u.cargo
  u.cargo=u.get("second")
  u.erase("second")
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
  b.order([v],u.get("capture_drop",p))
  if u.cargo!=null:return cargo_action(b,u)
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
  var yaw=1.75 if u.k=="HKD" else 1.6 if u.k=="AH" else 1.54
  var rate=yaw*(1.0-.52*clampf(u.velocity.length()/u.stats.speed,0,1))
  steer_heading(u,face,rate,dt)
 else:u.yaw_rate=0.0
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
 return 2 if u.has("second") else mini(2,ceili(u.cargo.hp*u.cargo.stats.troops/100))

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
 var face=Vector2.ZERO
 if lock!=null and crew(u)>0:
  var bearing=u.p.direction_to(lock.p)
  face=bearing.rotated(-PI/2 if u.dir.cross(bearing)>=0 else PI/2)
  dest=b.firing_position(u,lock,b.SECONDARY.TH)
 travel(b,u,dest,dt,face)
 door_fire(b,u,lock,dt)
 u.task="Flying" if u.moving else "Covering" if u.doors!=[null,null] else "Hover"

# Ease into turns. An order directly astern must not flip the nose in a frame.
static func steer_heading(u,face,rate,dt):
 var error=angle_difference(u.dir.angle(),face.angle())
 var wanted=clampf(error*6,-rate,rate)
 u.yaw_rate=move_toward(u.get("yaw_rate",0.0),wanted,rate*dt*6)
 var angle=clampf(u.yaw_rate*dt,minf(0,error),maxf(0,error))
 u.dir=u.dir.rotated(angle).normalized()

static func jet_leg(b,u,course,cruise,dt,arrive=-1.0):
 var speed=u.velocity.length()
 var turn=angle_difference(u.dir.angle(),course.angle())
 var rate=lerpf(1.35,.78,clampf(speed/u.stats.speed,0,1))
 steer_heading(u,course,rate,dt)
 var wanted=cruise*lerpf(1,.53,smoothstep(.2,1.7,absf(turn)))
 if arrive>=0:
  wanted=minf(wanted,sqrt(28*maxf(0,arrive-.02))*maxf(0,cos(turn)))
 var pace=move_toward(speed,wanted,dt*(18 if speed>wanted else 12))
 u.bank=move_toward(u.bank,clampf(u.yaw_rate*.72,-.68,.68),dt*1.8)
 var length=pace*dt
 # Clip the length along the nose instead of snapping onto a boundary tangent.
 for j in 2:
  if absf(u.dir[j])>.00001:
   length=minf(length,(b.extent[j]*signf(u.dir[j])-u.p[j])/u.dir[j])
 u.p+=u.dir*maxf(0,length)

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
  approach=approach.clamp(-b.extent,b.extent)
  var gap=u.p.distance_to(approach)
  u.pitch=move_toward(u.pitch,0,dt)
  if gap>.04 or u.velocity.length()>1.3:
   jet_leg(b,u,u.p.direction_to(approach),speed,dt,gap)
   return
  u.velocity=Vector2.ZERO
  u.bank=move_toward(u.bank,0,dt*1.8)
  steer_heading(u,inbound,1.2,dt)
  if occupied or absf(angle_difference(u.dir.angle(),inbound.angle()))>.005:return
  u.service_at=b.clock
  u.turnaround=0
  u.entry_height=u.altitude
  u.final_start=u.p
 u.bank=0.0
 var previous=u.p
 if u.departing:
  u.task="Takeoff"
  u.dir=axis
  u.turnaround+=dt
  var t=clampf(u.turnaround/2.6,0,1)
  u.p=centre+axis*42*t*t
  u.pitch=.23*sin(t*PI)
  u.altitude=lerpf(LANDED,JET_HEIGHT,smoothstep(.4,1,t))
  if t>=.999999:
   u.retreat=false
   u.departing=false
   u.service_at=-1
   u.turnaround=0
 elif b.clock-u.service_at<3:
  u.task="Landing"
  var t=(b.clock-u.service_at)/3.0
  u.dir=inbound
  u.p=u.final_start.lerp(centre,smoothstep(0,1,t))
  u.altitude=lerpf(u.entry_height,LANDED,smoothstep(0,.74,t))
  u.pitch=-.16*sin(t*PI)
 else:
  u.p=centre
  steer_heading(u,axis,.9,dt)
  u.pitch=0
  u.altitude=LANDED
  u.task="Repair and reload"
  u.turnaround+=dt
  u.hp=minf(100,u.hp+dt*10)
  if u.turnaround>=SERVICE_SECONDS and u.hp>=100 and u.dir.dot(axis)>.99999:
   u.fuel=u.capacity
   u.low_fuel=false
   u.missiles=4
   u.bombs=3
   u.flares=CAPACITY
   u.flare_ready=b.clock
   u.turnaround=0
   if u.has("park_after"):
    u.erase("park_after")
    u.parked=true
    u.retreat=false
    u.service_at=-1
    u.target=null
    u.p=pad.p+Vector2(-11,0)*b.supply.model_scale(5)
   else:u.departing=true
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
  bomb.radius=11.0 if incendiary else 7.0
  if incendiary and u.has("fire_line"):
   var delta=u.fire_line-dest
   var n=ceili(delta.length()/9)
   for j in range(1,n+1):
    var point=dest+delta*j/n
    b.launch(u,point,"ART",25)
    var extra=b.rounds.back()
    extra.radius=11
    extra.napalm=true
    extra.time+=j*.14
    extra.end+=j*.14
   u.erase("fire_line")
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
 if not attack and u.has("arrival_dir"):
  # A jet flies through a waypoint instead of turning in place.
  if distance<15 or u.get("fly_through",false):
   desired=u.arrival_dir
   u.fly_through=true
   if distance>45 or u.dir.dot(desired)>.995:
    u.erase("arrival_dir")
    u.erase("fly_through")
 elif not attack and distance<58:desired=desired.rotated(1.28)
 # Begin banking before the map boundary, while there is room to turn.
 var ahead=u.p+u.dir*maxf(25,u.velocity.length()*1.55)
 if not b.in_bounds(ahead) and (not attack or distance>52):
  desired=u.p.direction_to(Vector2.ZERO)
 var cruise=u.stats.speed
 if attack:cruise*=lerpf(.47,1,smoothstep(28,110,distance))
 elif distance<85:cruise*=lerpf(.55,1,smoothstep(40,85,distance))
 jet_leg(b,u,desired,cruise,dt)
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
 if u.has("parked") or dropping or taking_off or (u.service_at>=0 and (jet or u.lift_time<1)):return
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
  if not v.has("i") and not v.air and (u.get("laser",false) or v.k not in ["HT","LT"]) and distance<=b.SECONDARY.AH and gun_priority<nearest:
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
   u.mg=.09 if u.get("laser",false) else .14
 travel(b,u,dest,dt,u.p.direction_to(victim.p) if victim!=null else Vector2.ZERO)
 if u.moving:u.task="Flying"

static func guide(b,r):
 var v=r.lock
 if v.hp<=0 or (not v.has("gunship") and not b.army.has(v)):
  r.erase("lock")
  return
 var point=Vector3(v.p.x,b.surface(v.p)+(v.altitude if v.air else .85),v.p.y)
 if v.air:
  # Pursue at finite speed. The fuel deadline never moves with the target.
  if not r.has("chase_pos"):
   r.chase_pos=r.origin
   r.deadline=r.time+1.4*r.flight+.45
   r.guided_at=r.time
  var dt=maxf(0,minf(b.clock,r.deadline)-r.guided_at)
  r.guided_at=b.clock
  r.chase_pos=r.chase_pos.move_toward(point,(80 if v.has("gunship") else 45)*dt)
  var remaining=r.chase_pos.distance_to(point)
  if remaining>.001 and b.clock>=r.deadline:
   r.erase("lock")
   point=r.chase_pos
   r.end=b.clock
  else:
   r.end=b.clock+remaining/45.0
   if v.altitude>LANDED and v.flares>0 and b.clock>=v.flare_ready and r.end-b.clock<=.38:
    v.flares-=1
    v.flare_ready=b.clock+6
    v.flare_time=b.clock
    v.flare_height=v.altitude
    v.flare_pos=v.p
    point+=Vector3(-v.dir.x*4,-2,-v.dir.y*4)
    r.decoy=true
    r.erase("lock")
  r.flight=maxf(.001,r.end-r.time)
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
    u.missiles=16
    u.mags=3
    u.erase("reload_at")
  return
 u.rocket_cd-=dt
 if u.missiles==0 and u.mags>0 and b.clock>=u.get("reload_at",INF):
  u.missiles=16
  u.mags-=1
  u.erase("reload_at")
 var lock=b.contact(u)
 if lock==null:u.pursuit=0
 var goal=lock.p if lock!=null else u.target
 if goal==null:goal=b.escort(u,b.points[u.lane].p)
 var victim=null
 var best=INF
 for v in b.army+b.targets_sites:
  if v.side==u.side or v.hp<=0 or (not v.seen and v!=lock):continue
  if v.has("i") and not b.targetable(v):continue
  var dist=u.p.distance_to(v.p)
  if dist>u.stats.range:continue
  var rank=dist+(45 if v.tank else 0)-(180 if v==lock else 0)
  if rank<best:
   best=rank
   victim=v
 var engage=lock if lock!=null else victim
 if u.hold:goal=u.p
 elif u.has("arrival_dir"):goal=u.target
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
  u.task="Pulse" if u.pulse else "Gun"
  if u.cd<=0:b.fire(u,victim)
  if u.missiles>0 and u.rocket_cd<=0:
   var guided=randf()<.7
   var aim=victim.p if guided else victim.p+Vector2.from_angle(randf()*TAU)*randf_range(4,11)
   b.launch(u,aim,"AT",14.4,0,victim if guided and not victim.has("i") else null,victim.altitude if not guided and victim.get("air",false) else -1.0)
   b.rounds.back().mini=true
   u.rocket_cd=.48
   u.missiles-=1
   if not u.missiles:u.reload_at=b.clock+6
 travel(b,u,goal,dt,face)
