extends RefCounted
const Coast=preload("res://strait.gd")
const TYPES=["LST","DDG","CRS","GUN"]
const TITLES=["Transport","Destroyer","Cruiser","Gunboat"]
static func setup(b):
 b.supply.maritime=true
 for i in 3:
  b.cfg.units[TYPES[i]]={"troops":0,"armor":[.88,.68,.55][i],"speed":[16,20,17][i],"range":[0,240,420][i],"damage":[0,32,53][i],"reload":[0,2.1,6][i],"cost":[160,370,540][i],"seconds":[12,24,36][i],"pop":[18,36,55][i],"limit_per_1000":[8,5,4][i]}
 b.cfg.units.GUN={"troops":0,"armor":.82,"speed":24,"range":240,"damage":25,"reload":2.4,"cost":265,"seconds":18,"pop":25,"limit_per_1000":5}
 b.cfg.units.CRS.minimum=0
 for s in 2:
  b.supply.yards[s].append({"p":Vector2((s*2-1)*623,-28),"side":s,"index":6,"kind":6,"progress":1.0,"paid":true,"worker":-1})

static func berth(b,u,site=6):
 var dock=b.supply.yards[u.side][site].p
 var d=signf(dock.x)
 u.p=dock-Vector2(d*33,0)
 for j in 50:
  var z=dock.y+(-10 if dock.y>=0 else 10)*floor(j/5.0)
  var q=Vector2(d*(Coast.coast(z)-30-24*(j%5)),z)
  if not b.army.any(func(a):return a!=u and a.p.distance_to(q)<10):
   u.p=q
   break
 u.sight={"LST":85,"DDG":650,"CRS":220,"GUN":265}[u.k]
 if u.k=="GUN":
  u.deck_gun={"yaw":Vector2(-d,0).angle(),"pitch":0.0,"fired":-1.0}
 u.home=u.p
 u.goal=u.p
 u.manifest=[]
 u.waiting=[]
 u.crossing=null
 u.naval=true
 u.dir=Vector2(-d,0)
 u.sail_speed=0.0
 u.yaw_rate=0.0
 u.wash=[]
 u.sample_at=0.0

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
   v.seen=not v.get("cloaked",false) and b.visible_at(p,1-v.side)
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
  if goal==null and (v.has("operation") or v.has("reserve_at") or v.has("relief") or v.has("guard_site")):continue
  if goal==null and v.has("raid_site"):continue
  if goal==null:goal=v.get("cross_goal")
  if goal==null or v.p.x*goal.x>=0 or Coast.water(goal):continue
  var job={"unit":v,"dest":goal}
  if v.target!=null:demand.push_front(job)
  else:demand.append(job)
 # Send a spare engineer to establish a base after a successful landing.
 if b.supply.auto_build[s] and b.response.enabled[s] and not fleet.is_empty():
  var engineers=b.army.filter(func(v):return b.supply.available(v,s) and not v.has("ferry") and not v.hold and not v.has("build_site"))
  var home=b.bases[s].p
  if engineers.size()>1 and not b.army.any(func(v):return v.k=="ENG" and v.side==s and v.p.x*home.x<0) and not b.army.any(func(a):return a.side==s and a.k=="LST" and (a.manifest+a.waiting).any(func(v):return v.k=="ENG")):
   for site in b.points+e.depots:
    if site.owner!=s or site.busy or site.p.x*home.x>=0:continue
    for eng in engineers:
     if e.yards[s].any(func(a):return a.worker==eng.id) or b.posts.any(func(a):return a.worker==eng.id):continue
     var index=demand.find_custom(func(job):return job.unit.target==null)
     demand.insert(index if index>=0 else demand.size(),{"unit":eng,"dest":site.p})
     break
    break
 # Send one automatic landing craft first. Explicit crossing orders bypass
 # the wave limit. Resume after a foothold, or try again if the wave fails.
 var beach=b.points[4-s]
 var foothold=beach.owner==s or b.points[2-2*s].owner==s
 var wave=b.army.any(func(a):return a.side==s and a.k=="LST" and a.crossing!=null)
 for ship in fleet:
  if demand.is_empty():return
  if b.response.enabled[s] and not foothold and demand[0].unit.target==null:
   if wave or b.clock<b.next_wave[s]:return
   wave=true
   b.next_wave[s]=b.clock+72
  var first=demand[0]
  var manual=first.unit.target!=null
  var route=null
  if first.unit.k!="ENG" and first.unit.target==null and first.unit.p.x*b.bases[s].p.x>0 and b.response.enabled[s]:
   route=landing(b,s)
   if route==null:return
  for job in demand.duplicate():
   if (manual!=(job.unit.target!=null)) or (not manual and (first.unit.k=="ENG")!=(job.unit.k=="ENG")):continue
   if first.unit.p.distance_to(job.unit.p)>140 or (route==null and first.dest.distance_to(job.dest)>200):continue
   if not can_board(ship,job.unit):continue
   pickup(b,ship,job.unit,route.site.p if route!=null else job.dest)
   if route!=null:
    ship.crossing=route.beach
    b.landing_history[s][route.beach.y]=b.clock
   demand.erase(job)
   if used(ship)==CAPACITY:break
 if demand.is_empty() or not e.auto_train[s] or not e.auto_fleet[s]:return
 if b.response.enabled[s] and wave and not foothold and demand[0].unit.target==null:return
 var count=e.committed(s,"LST")
 if count>=AUTO_LIMIT or e.queues[s].any(func(q):return q.k=="LST"):return
 var backlog=0
 for job in demand:backlog+=slots(job.unit)
 if count>0 and (backlog<CAPACITY or b.clock<b.next_ship[s]):return
 if e.recruit(s,"LST",1,true).contains("queued"):b.next_ship[s]=b.clock+45

# Seconds to flank speed, braking time and maximum rudder turn (degrees/s).
const HANDLING={"GUN":Vector3(3.5,2.8,48),"LST":Vector3(5,3.6,34),
 "DDG":Vector3(6,4.6,27),"CRS":Vector3(8,6,19)}

static func sail(u,dt):
 var spec=HANDLING[u.k]
 var top=float(u.stats.speed)
 var brake=top/spec.y
 var goal=u.p
 var route=u.get("screen_goal",u.target)
 if route!=null:
  var width=Coast.coast(route.y)-6
  goal=Vector2(clampf(route.x,-width,width),route.y)
 var gap=u.p.distance_to(goal)
 var steering=route!=null and gap>.28
 var error=angle_difference(u.dir.angle(),(goal-u.p).angle()) if steering else 0.0
 if u.has("arrival_dir") and not steering and u.sail_speed<.1 and not u.retreat:
  error=angle_difference(u.dir.angle(),u.arrival_dir.angle())
  u.hold=true
 var limit=deg_to_rad(spec.z)*(1.0-.38*u.sail_speed/top)
 var desired=clampf(error*2.4,-limit,limit)
 u.yaw_rate=move_toward(u.yaw_rate,desired,deg_to_rad(spec.z)*1.65*dt)
 u.dir=Vector2.from_angle(u.dir.angle()+u.yaw_rate*dt)
 # Slow before a turn and start braking one stopping distance out.
 var ahead=maxf(0,cos(error))
 # On final approach turn into the berth before applying thrust.
 var cruise=top*pow(ahead,2.0+8.0*clampf(1-gap/30,0,1))
 var margin=brake*dt
 var stopping_speed=sqrt(margin*margin+2*brake*maxf(0,gap-.12))-margin
 var target_speed=minf(cruise,stopping_speed) if steering else 0.0
 var previous=u.sail_speed
 u.sail_speed=move_toward(previous,target_speed,dt*(top/spec.x if target_speed>previous else brake))
 var travel=(previous+u.sail_speed)*.5*dt
 var q=u.p+u.dir*travel
 # Allow the hull to slide along the coast while rounding headlands.
 var edge=Coast.coast(q.y)-6
 q.x=clampf(q.x,-edge,edge)
 if travel>.001 and q.distance_to(u.p)<travel*.25:u.sail_speed*=.7
 u.p=q
 # Loading and landing require arrival, including when turning in place.
 u.moving=steering or u.sail_speed>.01
 if u.moving:u.task="Under way"

static func sample_wake(b,u):
 while not u.wash.is_empty() and b.clock-u.wash.front().time>=Coast.FADE:u.wash.pop_front()
 if b.clock<u.sample_at or u.sail_speed<.6:return
 u.sample_at=b.clock+.085
 u.wash.append({"time":b.clock,"p":u.p,"dir":u.dir,"speed":u.sail_speed/u.stats.speed})

static func update(b,u,dt):
 sample_wake(b,u)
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
 if u.k=="GUN":
  gunboat(b,u,dt)
  return
 sail(u,dt)
 if u.k=="LST":
  transport(b,u)
  return
 if (u.side or u.get("patrol",false)) and u.target==null and not u.hold:u.target=Vector2((1-2*u.side)*230,0) if u.k=="CRS" else Vector2(0,-48)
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
  var rank=dist-(600 if u.has("screen_goal") and u.has("landing") and v.p.distance_to(u.landing)<100 else 0)-(2000 if u.pursuit==v.id else 400 if v.has("naval") else 0)
  if rank<best:
   best=rank
   victim=v
 if victim==null:return
 u.bearing=u.p.direction_to(victim.p).angle()
 u.cd=u.stats.reload
 if u.k=="DDG":b.launch(u,victim.p,"AT",u.stats.damage,0,victim)
 else:
  barrage(b,u,b.lead_point(u,victim,"RAIL" if u.rail else "ART"))

static func barrage(b,u,point):
 u.bearing=u.p.direction_to(point).angle()
 u.cd=u.stats.reload
 u.fired=b.clock
 var across=Vector2.from_angle(u.bearing).orthogonal()
 var spacing=2.5 if u.rail else 4.0
 for j in 3:
  var scatter=b.dispersion(u.p,point,u.stats.range,5 if u.rail else 10,j)
  b.launch(u,point+across*((j-1)*spacing)+scatter,"RAIL" if u.rail else "ART",u.stats.damage,j)

static func gunboat(b,u,dt):
 if u.retreat:
  sail(u,dt)
  return
 var focus=b.contact(u)
 if u.pursuit and focus==null:
  u.pursuit=0
  u.target=null
 if focus!=null:
  var goal=b.firing_position(u,focus,u.stats.range)
  u.target=goal if goal!=u.p else null
 elif (u.side or u.get("patrol",false)) and u.target==null and not u.hold:
  u.target=Vector2((1-2*u.side)*490,60)
 sail(u,dt)
 if u.cd>0:return
 var victim=null
 var best=INF
 for v in b.army+b.targets_sites:
  if v.side==u.side or v.hp<=0 or v.get("air",false) or (not v.seen and v!=focus):continue
  var distance=u.p.distance_to(v.p)
  if distance>u.stats.range:continue
  if v==focus:
   victim=v
   break
  var rank=distance if v.has("naval") else distance+u.stats.range+1
  if rank<best:
   victim=v
   best=rank
 if victim!=null:
  fire_deck_gun(b,u,victim)
  u.cd=u.stats.reload

static func fire_deck_gun(b,u,v):
 var gun=u.deck_gun
 var pivot=u.p+u.dir*Coast.GUN_X
 var speed=115.0
 var target=v.p
 if v.get("moving",false):
  # Predict the intercept once. A change of course can dodge the shell.
  for j in 3:target=v.p+v.dir*v.get("sail_speed",v.stats.speed)*pivot.distance_to(target)/speed
 target+=b.dispersion(pivot,target,u.stats.range,3.0)
 var duration=maxf(.12,(pivot.distance_to(target)-Coast.BARREL)/speed)
 var lift=duration*duration*1.8
 gun.yaw=pivot.direction_to(target).angle()
 gun.pitch=atan2(4*lift-1.9,maxf(1,pivot.distance_to(target)))
 gun.fired=b.clock
 var xy=pivot+Vector2.from_angle(gun.yaw)*Coast.BARREL*cos(gun.pitch)
 var origin=Vector3(xy.x,1.9+Coast.BARREL*sin(gun.pitch),xy.y)
 b.rounds.append({"k":"ART","deck_shell":true,"platform":u.k,"source":u.record,"side":u.side,
  "power":u.stats.damage,"radius":4.0,
  "origin":origin,"impact":Vector3(target.x,0,target.y),"p":target,"start":u.p,
  "time":b.clock,"flight":duration,"end":b.clock+duration,"lift":lift,"rocket":false})
 if not u.side or u.seen:b.discharge.emit(xy,"LT")

# A naval screen is a temporary sailing goal. Never overwrite a player route.
static func screen_convoys(b,s):
 var convoy=[]
 var escorts=[]
 var batteries=[]
 for u in b.army:
  if u.side!=s or not u.has("naval"):continue
  u.erase("screen_goal")
  u.erase("landing")
  if not b.response.enabled[s] or u.retreat or u.hp<=0:continue
  if u.k=="LST":
   if not u.manifest.is_empty() and u.target!=null and not Coast.water(u.target):convoy.append(u)
  elif not u.hold and not u.pursuit and not u.has("manual_until") and not u.has("salvo") and (s or u.target==null or u.get("patrol",false)):
   if u.k=="GUN":escorts.append(u)
   elif u.k=="CRS":batteries.append(u)
 for ship in convoy:
  var ahead=ship.p.direction_to(ship.target)
  for gun in [true,false]:
   var group=escorts if gun else batteries
   if group.is_empty() or (not gun and ship.crossing==null):continue
   group.sort_custom(func(a,c):return a.p.distance_squared_to(ship.p)<c.p.distance_squared_to(ship.p))
   var escort=group.pop_front()
   escort.screen_goal=ship.p+ahead*(48 if gun else -130)+ahead.orthogonal()*(18 if gun else -32)
   escort.screen_goal.y=clampf(escort.screen_goal.y,-3980,3980)
   if not gun:escort.landing=ship.target
 # Idle gunboats secure the central supply link when no crossing needs cover.
 if b.response.enabled[s] and not escorts.is_empty() and b.points[1].owner!=s:
  escorts[0].screen_goal=Vector2(0,24*(1-2*s))

# Use only contacts available to this side. Remembered mobile threats
# lose weight much faster than emplacements.
static func danger(b,s,point):
 var risk=0.0
 for c in b.intel.memory[s].values():
  var d=c.p.distance_to(point)
  if d>c.reach+35 or d<c.minimum:continue
  var confidence=c.quality/(1.0+(b.clock-c.time)/(75 if c.fixed else 18))
  risk+=confidence*(c.power[0]+c.power[1]+c.power[3]+c.power[4])*(1 if d<c.reach else .4)
 return risk

static func landing(b,s):
 var best=-INF
 var choice=null
 var sign_x=1-2*s
 for y in [-310,-185,-95,0,95,185,310]:
  var beach=Vector2(sign_x*(Coast.coast(y)+4),y)
  var risk=danger(b,s,beach)+danger(b,s,beach-Vector2(sign_x*110,0))*.5
  var recent=b.clock-b.landing_history[s].get(float(y),-200)
  var cost=risk+maxf(0,1-recent/165.0)*34
  for site in b.points+b.supply.depots+[b.bases[1-s]]:
   if site.p.x*sign_x<=0 or site.p.distance_to(beach)>480:continue
   if site.get("owner",-1)==s and not site.get("busy",false):continue
   var priority=b.priorities.get(site.p,1) if s==0 else 1
   if priority==0:continue
   var score=priority*24-cost-site.p.distance_to(beach)*.07-danger(b,s,site.p)*.55
   if site.has("hp"):score-=25
   elif not site.has("depot"):score+=6
   if score>best:
    best=score
    choice={"site":site,"beach":beach}
 return choice

# Reserve most infantry for the main front and keep raids committed.
static func assign_raids(b,s):
 var pool=[]
 var taken={}
 for v in b.army:
  if v.side!=s or v.k not in ["RIF","HVI","AT"]:continue
  if not b.response.enabled[s] or not b.response.available(v) or v.has("operation") or v.has("reserve_at") or v.has("relief") or v.has("guard_site"):
   v.erase("raid_site")
   continue
  if v.has("raid_site"):
   if v.raid_site.owner!=s and b.clock<v.raid_until and (s or b.priorities.get(v.raid_site.p,1)>0):
    taken[v.raid_site.p]=true
    continue
   v.erase("raid_site")
  pool.append(v)
 var limit=mini(3,floori((pool.size()+taken.size())/3.0))
 while taken.size()<limit:
  var best=-INF
  var unit=null
  var objective=null
  for site in b.supply.depots:
   if site.owner==s or taken.has(site.p):continue
   var priority=b.priorities.get(site.p,1) if s==0 else 1
   if not priority:continue
   var value=priority*24-danger(b,s,site.p)
   for v in pool:
    var d=v.p.distance_to(site.p)
    if d>460 or v.p.x*site.p.x<0:continue
    var score=value-d*.05
    if score<=best or score<0:continue
    unit=v
    objective=site
    best=score
  if unit==null:break
  unit.raid_site=objective
  unit.raid_until=b.clock+120
  taken[objective.p]=true
  pool.erase(unit)

static func outpost(b,s):
 var e=b.supply
 if not b.response.enabled[s] or not e.auto_build[s]:return
 var home=b.bases[s].p
 var cost=e.split(e.price(1))
 if not e.afford(s,cost+e.unit_cost("ENG")):return
 if e.yards[s].any(func(a):return a.kind==1 and a.paid and a.p.x*home.x<0):return
 for site in b.points+e.depots:
  if site.p.x*home.x>=0 or site.owner!=s or site.busy:continue
  if not b.army.any(func(v):return e.available(v,s) and not v.hold and not v.has("build_site") and v.p.distance_to(site.p)<90):continue
  var pad={"kind":1,"p":site.p+Vector2(0,22)}
  if b.auto_pad(s,pad):
   e.add_site(s,1,pad.p)
   return
