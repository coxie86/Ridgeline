extends RefCounted

const Air=preload("res://aviation.gd")
signal shot(a,b,gun,source)
signal discharge(p,kind)
signal intercept(unit,source,gun,full)
signal bunker(pos,side)
signal hospital(p)
const REMAINS_LIMIT=160
const REMAINS_AGE=300.0
var retired=0
var remains=[]
func trim_remains():
 while remains.size()>REMAINS_LIMIT or (not remains.is_empty() and clock-remains[0].time>=REMAINS_AGE):
  remains.pop_front()
  retired+=1

func casualty(p,side,angle,kind="",severe=false,rail=false):
 remains.append({"rail":rail,"severe":severe,"serial":retired+remains.size(),"time":clock,"p":p,"side":side,"angle":angle,"kind":kind})
 trim_remains()


var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://balance.json"))
var diagnostics
var army=[]
var points=[]
var walls=[]
var bases=[]
var scores=[0.0,0.0]
var victor=-1
var reason=""
var clock=0.0
var serial=0
var lines=preload("res://supply_lines.gd").new()
var supply=preload("res://supply.gd").new(cfg,army)
var teams=[]
var next_team=0
var rounds=[]
var response=preload("res://response.gd").new()
var intel=preload("res://intelligence.gd").new()
var strikes=preload("res://strikes.gd").new()
var cpu_strikes=preload("res://strikes.gd").new(1)
var smoke=[]
var events={"RAIL":0,"ART":0,"MTR":0,"FRAG":0,"AT":0,"SMOKE":0,"SNP":0}
var visibility_due=0.0
const CROSSINGS=[-200,-88,0,88,200]
var facilities=[]
var lanes=[-88.0,0.0,88.0]

var ash
var wounded=[]
var hospitals=[]
var rescues=[0,0]
const RECOVERY_MP=4
const CLINIC_RADIUS=14.0

func clinic_active(h):
 return not h.has("post") or h.post.hp>0

func near_clinic(side,pos):
 for h in hospitals:
  if h.side==side and clinic_active(h) and h.p.distance_squared_to(pos)<=CLINIC_RADIUS*CLINIC_RADIUS:return true
 return false

var reorg=0.0
var annihilation=false
var extent=Vector2(228,256)
func in_bounds(p,margin=0):
 return abs(p.x)<=extent.x-margin and abs(p.y)<=extent.y-margin

var city=false
var ocean=false
var landing_history=[{},{}]
var next_wave=[0.0,0.0]
var next_ferry=0.0
var next_ship=[0.0,0.0]
const Navy=preload("res://navy.gd")
var base_x=210
func _init(crater=false,size=2,quick=false,hq_only=false,urban=false,sea=false):
 ocean=sea
 city=urban
 if ocean:
  base_x=700
  Navy.setup(self)
 if city:base_x=840
 for side in 2:
  supply.layout(side,Vector2((2*side-1)*base_x,-14 if city else 0),crater and not city and not ocean)
  if not (crater or city or ocean):supply.yards[side][2].p.x=(2*side-1)*170
 annihilation=hq_only
 supply.sectors=points
 if quick:supply.stock=[Vector3(750,1250,500),Vector3(750,1250,500)]
 if ocean or city or crater:
  ash=preload("res://strait.gd").new() if ocean else preload("res://city.gd").new() if city else preload("res://ash.gd").new()
  extent=ash.EXTENT
 for y in lanes:
  points.append({"p":Vector2(0,y),"owner":-1,"cap":0.0,"busy":false})
 if ash:
  points.clear()
  supply.depots.clear()
  for a in ash.PLANTS:supply.depots.append({"p":ash.pos(a),"owner":-1,"cap":0.0,"busy":false,"depot":true})
  for a in ash.NODES:
   var p=ash.pos(a)
   points.append({"p":p,"owner":-1,"cap":0.0,"busy":false})

 for s in 2:
  var d=1-2*s
  bases.append({"p":Vector2(-base_x*d,-14 if city else 0),"hp":float(cfg.hq_health),"side":s})
  if size==0:
   for index in 2:
    var yard=supply.yards[s][index]
    yard.merge({"i":11,"id":-100000-2*index-s,"hp":180.0,"tank":false,"k":"Construction","seen":false},true)
    yard.paid=true
    yard.progress=1
   continue
  for i in 3:
   if size==1:
    spawn(s,i,"RIF",0)
    spawn(s,i,"ENG" if i==1 else "MG",2)
    continue
   if size==3:
    for j in 3:
     var reinforcement=spawn(s,i,["RIF","MG","AT"][j],j)
     reinforcement.p=Vector2(-(base_x+2)*d,lanes[i]+(j-1)*3)
   for j in (0 if ash else 2):
    fort(Vector2(-12*d,lanes[i]+(4 if j else -4)),s)
   var slot=0
   for k in ["RIF","RIF","MG","ENG"]:
    spawn(s,i,k,slot)
    slot+=1
   var extra=spawn(s,i,["RIF","MG","AT"][i],2)
   extra.p=home_position(s,i)
   if ash and i==1:
    var addition=spawn(s,i,"MED",3)
    addition.p=Vector2(-(base_x-6)*d,lanes[i]+4)
 # Settlements beside the main routes are usable from either side.
 if ash:
  for at in ash.lots:
   fort(at,-1)
   if city:
    walls.back().roof=ash.towers[at]
    walls.back().hp=1100
  for warehouse in ash.SHEDS:fort(ash.pos(warehouse),-1)
  for at in [] if city or ocean else [Vector2(-28,-142),Vector2(12,-139),Vector2(-26,124),Vector2(12,128),Vector2(-134,-32),Vector2(148,-34)]:
   fort(at,-1)
 else:
  for d in [-1,1]:
   for y in lanes:fort(Vector2(21*d,y+6*d),-1)
   for y in [-43,43,-140,140]:
    for j in 2:fort(Vector2(d*(66+j*6),y),-1)
 # Two industrial corridors. Keep the main objective and depot indices stable.
 for z in [-178,178]:
  for x in [-63,63]:
   var site={"p":ash.pos(ash.FACILITIES[facilities.size()]) if ash else Vector2(x,z),"owner":-1,"cap":0.0,"busy":false,"depot":true,
    "facility":["Fuel terminal","Power station","Power station","Fuel terminal"][facilities.size()]}
   facilities.append(site)
   supply.depots.append(site)
   if ash:continue
   for offset in [Vector2(-17,7),Vector2(17,-8)]:
    var pos=site.p+offset
    if passable(pos):fort(pos,-1)
 for i in supply.depots.size():
  var site=supply.depots[i]
  site.gate=(ash.GATES[i] if ash else (0 if i<4 else 2) if site.p.y<0 else (2 if i<4 else 0))*PI/2
  site.half_width=8.0 if ash and not city else 12.0
  if city:
   # Reserve the rear warehouse or plant, leaving a clear capture court.
   for dx in [-4,0,4]:
    var q=site.p+Vector2(dx,-8).rotated(-site.gate)
    ash.grid.set_point_solid(ash.cell(q))
 # One medical squad per lane at normal strength, plus a reserve for large armies.
 for side in 2:
  for j in [0,1,3,4][size]:
   var lane=[1,0,2,1][j]
   if ash and size>=2 and j==0:continue
   var team=spawn(side,lane,"MED",3)
   team.p=Vector2((side*2-1)*(base_x-8),lanes[lane]+(8 if j==3 else 3))
 # Keep builders near the production pads as travel distances increase.
 for a in army:
  if a.k=="ENG":
   var pad=supply.yards[a.side][a.lane]
   a.p=pad.p+Vector2(1-2*a.side,0)
 if city:ash.index_doors()
 sight.setup(self)
 lines.setup(self)
 spot()

# Assemble each side in a mirrored formation, with clear access to the pads.
func opening():
 for side in 2:
  var d=1-2*side
  var h=bases[side].p
  var slot=0
  for u in army:
   if u.side!=side:continue
   for attempt in 160:
    var p=h+Vector2(d*(11+floori(slot/7.0)*3.6),[0,-1,1,-2,2,-3,3][slot%7]*3.8)
    slot+=1
    if not in_bounds(p,2) or not passable(p):continue
    if supply.yards[side].any(func(y):return y.p.distance_to(p)<4):continue
    u.p=p
    u.goal=p
    break
  for type in [1,3,10]:
   var offset={1:Vector2(24,10),3:Vector2(26,-14),10:Vector2(-2,10)}[type]
   for j in 60:
    var pos=h+Vector2(offset.x*d,offset.y)+Vector2.from_angle(j*2.4)*sqrt(j)*1.6
    if not passable(pos) or not in_bounds(pos,3):continue
    if supply.yards[side].any(func(a):return supply.footprint(a.p,a.kind).grow(3).has_point(pos)):continue
    if (posts+walls).any(func(a):return a.p.distance_to(pos)<5):continue
    if army.any(func(a):return a.p.distance_to(pos)<3):continue
    var guard=post_data(pos,side,type)
    guard.progress=1.0
    guard.starter=true
    guard.hp=90
    posts.append(guard)
    break
 spot()

func home_position(s,i):
 return Vector2((2*s-1)*(base_x-8),lanes[i]-3)

func fort(p,s):
 walls.append({"p":p,"side":s,"hp":220 if s<0 else 110})
 bunker.emit(p,s)

func spawn(s,i,k,slot,dock_index=6):
 var home=Vector2((2*s-1)*(base_x-30),lanes[i])
 var p=home+Vector2((1-2*s)*(6-slot*1.9),[0,-4,4,7,-7][slot])
 var stats=cfg.units[k]
 serial+=1
 var u={"id":serial,"side":s,"lane":i,"k":k,"stats":stats,"tank":stats.troops==0,"slot":slot,"p":p,"home":home,"hp":100.0,"morale":100.0,"target":null,"cd":0.2*(serial%5),"mg":0.0,"still":0.0,"forced_return":false,"prone":false,"retreat":false,"wall":-1,"covered":false,"task":"Ready","dir":Vector2(1-2*s,0),"work":0.0,"moving":false,"incoming":0.0,"goal":p}
 u.merge({"record":{"kills":0,"dealt":0.0,"taken":0.0},"losses":{},"mg_angle":u.dir.angle(),"pace":0.0,"dig":-1.0,"miss":0.0,"bearing":u.dir.angle(),"fired":-5.0})
 u.merge({"sup":0.0,"frag":0.0,"smoke_at":0.0,"reveal":0.0,"seen":false,"team":0,"sight":SIGHT.get(k,75.0)})
 u.merge({"repair":0,"silent":false,"pursuit":0,"hold":false,"rescue":null,"path":[],"route_to":null,"mark":null,"casualties":0,"focus":null,"pack":0.0,"deployed":false})
 u.merge({"shield":false,"rail":false,"charge":0.0,"absorbed":-100.0})
 u.max_morale=float(stats.get("morale",100))
 u.morale=u.max_morale
 u.pulse=false
 u.gauss=false
 if k=="SNP":u.merge({"cloaked":false,"cloak_ready":0.0})
 if k=="DRN":u.merge({"drone_ready":0.0,"auto_drone":true,"scan_at":0.0})
 u.minigun=false
 u.air=k in ["AH","TH","JET","HKD"]
 if k=="JET":
  var capacity=Air.fuel_capacity(self,stats.speed)
  u.merge({"bombs":3,"missiles":4,"capacity":capacity,"fuel":capacity,"low_fuel":false})
 if k in ["TH","IFV"]:u.merge({"cargo":null,"pickup":0,"doors":[null,null],"door_cd":[0.0,0.0],"door":0})
 if u.air:
  u.merge({"velocity":Vector2.ZERO,"pitch":0.0,"bank":0.0,"lift_time":1.0,"flare_height":Air.HEIGHT})
  u.merge({"altitude":Air.JET_HEIGHT if k=="JET" else Air.HEIGHT,"missiles":Air.MISSILES if k=="AH" else 4 if k=="JET" else 0,"service_at":-1.0,"turnaround":0.0,"departing":false,"gun_target":null,"flares":Air.CAPACITY,"flare_ready":0.0,"flare_time":-10.0,"flare_pos":p,"cargo":null})
  u.sight=260 if k=="JET" else 140
  if k=="JET":u.velocity=u.dir*32.0 # Already airborne unless placed on the runway.
  if k=="HKD":
   u.flares=0
   u.missiles=16
   u.mags=3
   u.rocket_cd=0.0
 if k in Navy.TYPES:Navy.berth(self,u,dock_index)
 if k=="FLK":
  u.microwave=false
  u.heat=0.0
  u.vent_until=0.0
 for tech in supply.unlocked[s]:supply.apply_tech(u,tech)
 army.append(u)
 if diagnostics:diagnostics.event(self,"spawn",{"side":s,"unit":k,"id":u.id})
 enlist(u)
 return u

const SPIN_UP=.6
const SPIN_DOWN=.45
const RESERVES=[
 {"name":"Heavy armour","detail":"Shielded heavy tank • team weapons","units":["HT"]},
 {"name":"Rifle platoon","detail":"3 rifle squads","units":["RIF","RIF","RIF"]},
 {"name":"Anti-armour team","detail":"2 anti-tank squads and 1 rifle squad","units":["AT","AT","RIF"]},
 {"name":"Field support","detail":"1 engineer, 1 medic and 1 MG squad","units":["ENG","MED","MG"]}
]
const CALL_DELAY=90.0
var reserves_ready=0.0
var cpu_reserves_ready=0.0
func reserve_price(index,side=0):
 var cost=Vector3.ZERO
 var pop=0
 for k in RESERVES[index].units:
  cost+=supply.unit_cost(k)
  pop+=cfg.units[k].pop
  if k=="HT":
   if not supply.unlocked[side].has(supply.SHIELD):cost+=Vector3(0,140,160)
 return {"cost":cost,"pop":pop}

func reserve_error(index,side=0):
 if victor>=0 or bases[side].hp<=0:return "Match ended"
 var ready=cpu_reserves_ready if side else reserves_ready
 if clock<ready:return "Ready in %ds"%ceili(ready-clock)
 var price=reserve_price(index,side)
 if supply.pop(side)+price.pop>cfg.population:return "Population limit"
 # Reserve packages are indivisible, including repeated types such as two AT squads.
 var units=RESERVES[index].units
 for k in units:
  var limit=supply.unit_limit(k)
  if limit and supply.committed(side,k)+units.count(k)>limit:
   return "%s limit • need %d slots"%[k,units.count(k)]
 if "HT" in units and supply.hq_tier[side]<3:return "Shielded reserves require HQ Tier 3"
 return supply.shortage(side,price.cost)

func call_reserves(index,lane,side=0):
 var problem=reserve_error(index,side)
 if problem!="":return problem
 var package=RESERVES[index]
 if lane<0:lane=supply.lane_for(side,package.units[0])
 supply.spend(side,reserve_price(index,side).cost)
 if side:cpu_reserves_ready=clock+CALL_DELAY
 else:reserves_ready=clock+CALL_DELAY
 var arrivals=[]
 for i in package.units.size():
  var k=package.units[i]
  var slot={"HT":4,"ENG":3,"MED":3,"MG":2,"AT":2}.get(k,i%2)
  var u=spawn(side,lane,k,slot)
  var entry=bases[side].p+Vector2(12*(1-2*side),(lane-1)*6+(i-1)*3.5)
  u.p=exit_position(u,entry)
  u.goal=u.p
  if k=="HT":
   supply.equip(u,"shield")
  arrivals.append(u)
 return arrivals

func service(u,dt):
 if u.shield and clock-u.absorbed>=6:
  u.charge=minf(supply.SHIELD_HP,u.charge+dt*6)

func absorb(u,damage,source=null,gun=""):
 if not u.get("shield",false) or u.charge<=0:return damage
 var blocked_damage=minf(damage,u.charge)
 u.charge-=blocked_damage
 if blocked_damage>0 and source!=null:intercept.emit(u,source,gun,blocked_damage>=damage)
 u.absorbed=clock
 return damage-blocked_damage

func retreat_to_hq(u):
 if u.tank:
  if u.has("naval"):
   u.erase("screen_goal")
   Navy.release_pair(self,u)
  u.retreat=true
  return
 if u.forced_return:return
 order([u],null)
 u.forced_return=true
 u.retreat=true
 u.prone=false
 u.covered=false
 u.focus=null
 u.deployed=false
 u.pack=0.0
 u.still=0.0
 u.path.clear()
 u.task="Retreat"
 u.goal=bases[u.side].p

func order(group,dest):
 var i=0
 for u in group:
  if u.forced_return:continue
  response.clear(u)
  u.erase("arrival_dir")
  u.erase("fly_through")
  u.erase("screen_goal")
  u.erase("range_lock")
  u.erase("bypass")
  release_build(u)
  u.erase("cross_goal")
  u.erase("raid_site")
  if u.has("salvo"):u.erase("salvo")
  if ocean and (u.has("ferry") or u.has("naval")):Navy.release_pair(self,u)
  u.erase("roof_wall")
  u.erase("mission")
  u.erase("payload")
  u.erase("fire_line")
  if u.has("parked") and dest!=null:
   u.erase("parked")
   u.retreat=true
   u.departing=true
   u.service_at=clock
   u.turnaround=0
  u.erase("charge_target")
  u.erase("manual_until")
  if dest!=null:
   # Give slow vehicles time to complete a cross-map march.
   u.manual_until=clock+45+1.5*u.p.distance_to(dest)/maxf(1,u.stats.speed)
   u.manual_start=clock
  u.erase("ride")
  if u.k in ["TH","IFV"]:
   u.erase("capture_drop")
   u.erase("route_drop")
   u.erase("delivery")
   u.pickup=0
   u.erase("drop")
  u.wall=-1
  u.work=0
  u.mark=null
  u.erase("repair_job")
  u.repair=0
  if dest==null:u.silent=false
  u.pursuit=0
  u.commit_until=0.0
  u.steer_until=0.0
  u.dig=-1.0
  u.hold=false
  u.rescue=null
  if dest==null:
   u.target=null
  else:
   var offset=Vector2((floor(i/4.0)-floor((group.size()-1)/4.0)*0.5)*3.4,((i%4)-(min(4,group.size())-1)*0.5)*3.4)
   u.target=(dest+offset).clamp(-extent,extent)
   u.lane=closest_lane(dest.y)
  i+=1

# Keep the existing formation, pathfinding and replacement-order semantics.
func order_facing(group,dest,direction):
 order(group,dest)
 if direction.is_zero_approx():return
 for u in group:
  if u.forced_return or u.retreat:continue
  u.arrival_dir=direction.normalized()

func check_arrival(u,dt):
 if not u.has("arrival_dir"):return
 if u.target==null or u.retreat or u.forced_return:
  if u.k=="MG":u.mark=null
  u.erase("arrival_dir")
  u.erase("fly_through")
  return
 if u.k=="JET" or u.has("naval"):return
 if u.p.distance_to(u.target)>.3 or (u.tank and u.moving):return
 if not u.hold:
  u.hold=true
  u.target=u.p
  u.erase("manual_until")
  u.still=0.0
  u.covered=ash!=null and not u.tank and ash.shelter.has(u.p.round())
  if u.k in ["MG","MTR"]:u.deployed=false
  if u.k=="MG":u.mark=u.p+u.arrival_dir*u.stats.range
 var face=u.arrival_dir
 if not u.tank:
  u.dir=face
 elif u.air:
  Air.steer_heading(u,face,1.6,dt)
 else:
  u.dir=Vector2.from_angle(rotate_toward(u.dir.angle(),face.angle(),DRIVE[u.k].z*dt))

func crossing(y):
 return sign(y)*200 if abs(y)>144 else lanes[closest_lane(y)]

func closest_lane(y):
 return clampi(roundi(y/88.0)+1,0,2)

# Forward acceleration, service braking (m/s²) and low-speed yaw (rad/s).
const DRIVE={
 "HT":Vector3(.95,3.5,.52), "LT":Vector3(1.45,4,.76),
 "UGV":Vector3(2.7,5.2,1.24), "ART":Vector3(1.25,3.7,.61),
 "IFV":Vector3(2.3,5,.93), "RKT":Vector3(1.8,4.4,.82),
 "4WD":Vector3(3.7,6.5,1.2), "FLK":Vector3(2.1,4.8,.91)
}

# Pick a passing side before reaching a stopped hull. Keep the waypoint
# until abreast so a small steering correction cannot swap sides mid-turn.
func vehicle_course(u,delta):
 if u.has("bypass"):
  var leg=u.bypass-u.p
  if clock<u.bypass_until and leg.length()>1.5 and leg.dot(delta)>0:return leg
  u.erase("bypass")
 if clock<u.get("traffic_check",0.0) or delta.length_squared()<36:return delta
 u.traffic_check=clock+.25
 var ahead=delta.normalized()
 var span=minf(delta.length(),15+u.pace*.65)
 var blocker=null
 for v in nearby(u.p,span+5):
  if not v.tank or v.air or v.has("naval") or v.moving or v.id==u.id or v.hp<=0:continue
  var offset=v.p-u.p
  # A detour past the destination cannot open a parking space there.
  if offset.distance_squared_to(delta)<4.7*4.7:continue
  var along=offset.dot(ahead)
  if along<=0 or along>=span or absf(offset.cross(ahead))>=4.9:continue
  span=along
  blocker=v
 if blocker==null:return delta
 var side=ahead.orthogonal()
 if side.dot(blocker.p-u.p)>0:side=-side
 for sign_side in [1,-1]:
  var point=blocker.p+side*sign_side*7.0+ahead*1.5
  if not passable(point,true) or (ash and not ash.clear_run(u.p,point,true)):continue
  if nearby(point,6).any(func(v):return v.tank and not v.air and v.hp>0 and v.p.distance_squared_to(point)<25):continue
  u.bypass=point
  u.bypass_until=clock+6
  return point-u.p
 return delta

func drive(u,delta,limit,dt):
 var spec=DRIVE[u.k]
 if u.task!="Evade" and clock<u.get("steer_until",0.0):
  delta=u.detour*maxf(1,delta.length())
 elif u.task!="Evade" and not delta.is_zero_approx():
  delta=vehicle_course(u,delta)
 else:u.erase("bypass")
 var distance=delta.length()
 var heading=u.dir.angle()
 var error=angle_difference(heading,delta.angle()) if distance>.05 else 0.0
 var rate=spec.z*(1.0-.58*clampf(u.pace/u.stats.speed,0,1))
 var turn=clampf(error*4,-rate,rate)
 u.steering=move_toward(u.get("steering",0.0),turn,spec.z*dt*3.2)
 var step=clampf(u.steering*dt,minf(error,0),maxf(error,0))
 u.dir=Vector2.from_angle(heading+step)
 # Slow before a corner and coast along the hull axis while braking.
 var speed=limit*clampf(1.0-absf(error-step)/.65,0,1)
 var margin=spec.y*dt
 var stop=sqrt(margin*margin+2*spec.y*maxf(0,distance-.08))-margin
 var wanted=minf(speed,stop)
 var previous=u.pace
 u.pace=move_toward(previous,wanted,dt*(spec.y if wanted<previous else spec.x))
 var travel=(previous+u.pace)*.5*dt
 u.moving=false
 if travel<.00001:return
 var next=u.p+u.dir*travel
 if not passable(next,true):
  u.path.clear()
  u.pace=0.0
  return
 u.moving=true
 u.p=next
 u.still=0.0

const CLOAK_DELAY=10.0
const CLOAK_SPEED=.6

const SENSOR_MAST=8
const DECLOAK_RADIUS=55.0

# Proximity sensing works through smoke and terrain without revealing other contacts.
func sensor_covers(side,p,radius):
 for mast in posts:
  if mast.i!=SENSOR_MAST or mast.side!=side or mast.hp<=0 or mast.progress<1 or mast.has("invoice"):continue
  if mast.p.distance_squared_to(p)<=radius*radius:return true
 return false

func toggle_cloak(u):
 if u.k!="SNP" or u.hp<=0 or not army.has(u):return "Select a sniper squad"
 if not supply.unlocked[u.side].has(supply.CLOAK):return "Research Sniper cloak at the armory"
 if not u.cloaked and sensor_covers(1-u.side,u.p,DECLOAK_RADIUS):return "Enemy sensor blocks cloak"
 if clock<u.cloak_ready:return "Cloak ready in %ds"%ceili(u.cloak_ready-clock)
 u.cloaked=not u.cloaked
 if u.cloaked:u.seen=false
 visibility_due=0
 return "Cloaked • 60% speed" if u.cloaked else "Cloak off"

func reveal_sniper(u):
 u.cloaked=false
 u.cloak_ready=clock+CLOAK_DELAY
 u.reveal=clock+2.6
 visibility_due=0

func move(u,g,dt):
 if u.minigun and u.spin>0:dt*=.38
 if u.get("cloaked",false):dt*=CLOAK_SPEED
 # Resist brief reversals among routine AI destinations. Urgent actions
 # and direct orders bypass the commitment window.
 if u.target==null and not u.retreat and u.task in ["Advance","Flank raid","Hold"] and not u.hold:
  if clock<u.get("commit_until",0.0) and u.p.direction_to(g).dot(u.p.direction_to(u.goal))<-.35:
   g=u.goal
  elif g.distance_to(u.goal)>.6 or not u.has("commit_until"):
   u.commit_until=clock+.55
 else:u.commit_until=0.0
 u.goal=g
 var delta=g-u.p
 if delta.length()<0.25:
  if u.tank:
   u.steer_until=0.0
   drive(u,Vector2.ZERO,0.0,dt)
  return
 u.dig=-1.0
 if u.task=="Evade":
  u.deployed=false
  u.pack=0.0
 if u.k in ["MG","MTR"] and u.deployed:
  u.still=0.0
  u.pack=1.25
  u.deployed=false
 if u.pack>0 and u.task!="Evade":
  u.task="Pack %.1f"%u.pack
  return
 if ash:
  g=g.clamp(-extent,extent)
  var next=ash.steer(u,g)
  var climb=ash.height(u.p.move_toward(next,1.0))-ash.height(u.p)
  var pace=(1.14 if ash.roads.has(ash.cell(u.p) if city else u.p.round()) else 1.0)/(1+max(0,climb)*(.65 if u.tank else 1.05))
  if u.tank:
   if ash.rubble.has(u.p.round()):pace*=.85
  elif ash.shelter.has(u.p.round()):pace*=.73
  if u.tank:return drive(u,next-u.p,u.stats.speed*pace*(1-u.sup*.005),dt)
  u.dir=u.p.direction_to(next)
  var step_to=u.p.move_toward(next,dt*u.stats.speed*pace*(1-u.sup*.005))
  if not passable(step_to,u.tank):
   u.path.clear()
   return
  u.p=step_to
  u.moving=true
  u.still=0
  return
 var bridge=crossing(u.p.y)
 var bank=abs(u.p.x)<4.4
 var wet=bank and abs(u.p.y-bridge)>2.4
 if u.p.x*g.x<0 and not bank and abs(u.p.y-bridge)>1.9:
  delta=Vector2(sign(u.p.x)*4.6,bridge)-u.p
 var speed=u.stats.speed*(1.0 if u.retreat or u.task=="Evade" else 1.0-u.sup*.006)*(0.29 if wet else (1.14 if abs(u.p.y-bridge)<1.9 else 1.0))
 if u.tank:return drive(u,delta,speed,dt)
 u.dir=delta.normalized()
 u.p+=u.dir*min(delta.length(),speed*dt)
 u.moving=true
 u.still=0.0

func enterable(w):
 return w.side==-1 or w.get("bunker",false)

func inside(u):
 if u.wall<0 or u.hp<=0 or u.retreat:return false
 var w=walls[u.wall]
 return w.hp>0 and enterable(w) and u.p.distance_to(w.p)<.6

func in_tower(u):
 return city and inside(u) and walls[u.wall].has("roof")

func on_roof(u):
 return city and u.get("roof_wall",-2)==u.wall and in_tower(u)

func roof_order(u):
 if not in_tower(u):return "Garrison a tower first"
 if on_roof(u):
  u.erase("roof_wall")
  return "Inside tower"
 if walls[u.wall].get("contested",false):return "Clear the tower first"
 u.roof_wall=u.wall
 return "On rooftop"

func roof_free(i):
 return i>=0 and i<walls.size() and walls[i].has("roof") and walls[i].hp>0 and not army.any(func(v):return v.wall==i and inside(v))

func drop_order(u,i):
 if u.k!="TH" or u.retreat or u.cargo==null or not roof_free(i):return "Roof unavailable"
 order([u],walls[i].p+Vector2(0,-16))
 u.drop=i
 return "Rooftop insertion"

func finish_drop(u):
 var i=u.drop
 u.erase("drop")
 if not roof_free(i) or u.cargo==null:
  order([u],u.p)
  return
 var v=u.cargo
 u.cargo=u.get("second")
 u.erase("second")
 u.doors=[null,null]
 v.erase("aboard")
 v.p=walls[i].p
 v.lane=closest_lane(v.p.y)
 v.seen=not v.get("cloaked",false) and visible_at(v.p,1-v.side)
 v.moving=false
 v.still=0.0
 v.deployed=false
 army.append(v)
 enlist(v)
 order([v],v.p)
 v.wall=i
 v.roof_wall=i
 v.covered=true
 v.task="Rooftop"

func update_positions(dt):
 for w in walls:
  w.occupant=-1
  w.contested=false
 for u in army:
  if not inside(u):continue
  var w=walls[u.wall]
  if w.occupant>=0 and w.occupant!=u.side:w.contested=true
  w.occupant=u.side
 for u in army:
  if not inside(u):continue
  var w=walls[u.wall]
  if w.contested:
   w.occupant=-1
   continue
  if w.side==-1:
   if u.hp<100:u.hp=max(u.hp,min(aid_limit(u),u.hp+dt*1.25))
  elif w.side!=u.side:
   w.side=u.side
   for a in posts:
    if a.get("wall_index",-1)==u.wall:a.side=u.side

# A projectile or wounded soldier retains only the firing squad's scorecard.
# Mark the source of each lost soldier before another hit can overwrite it.
func hit_unit(target,amount,source):
 if target.hp<=0:return
 if target.get("k") in ["TH","IFV"]:amount*=.75
 if target.get("gunship",false):amount*=.56
 if target.get("k")=="MED":amount*=.65
 var old=target.hp
 target.hp=max(0,old-amount)
 target.record.taken+=old-target.hp
 if source==null:return
 source.dealt+=old-target.hp
 if target.tank:
  if target.hp==0:source.kills+=1
  return
 var count=target.stats.troops
 for loss in range(int((100-old)*count/100)+1,int((100-target.hp)*count/100)+1):
  target.losses[loss]=source

func fight_inside(u):
 if not inside(u):return false
 for other in army:
  if other.get("cloaked",false) or other.side==u.side or other.wall!=u.wall or not inside(other):continue
  u.task="Dislodge"
  u.focus=other.id
  u.dir=Vector2(1-2*u.side,0)
  if u.cd<=0 and not u.silent:
   if u.k=="SNP":reveal_sniper(u)
   u.cd=.8
   var hit=4.0+min(6,ceili(u.hp*u.stats.troops/100))*.8
   hit_unit(other,hit*supply.damage_scale(other)*resistance(other,"RIF"),u.record)
   other.morale-=hit*1.35
   other.incoming=2.2
   if u.side==0 or u.seen:shot.emit(u.p-u.dir*.4,other.p+u.dir*.4,"RIF",u)
  return true
 return false

func position_bonus(u):
 if u.get("tank",false) or not u.has("wall"):return 0
 if u.wall>=0:
  var w=walls[u.wall]
  if w.hp>0 and w.side==-1 and u.p.distance_to(w.p)<.6:return 2
 return 1 if u.dig>=4 else 0

func resistance(t,weapon):
 if t.k=="HVI":
  # Penetration bypasses a share of body armour, never cover.
  var penetration=.75 if weapon=="GAUSS" else .25 if weapon=="HVI" else 0.0
  return lerpf(t.stats.armor,1.0,penetration)
 if not t.tank:return 1.0
 var plate=t.stats.armor
 match weapon:
  "RAIL":return 1.0
  "GAUSS":return minf(.8,(.32 if t.k=="HT" else .52 if t.k=="LT" else .68)*plate)
  "HVI":return minf(.4,(.06 if t.k=="HT" else .16 if t.k=="LT" else .28)*plate)
  "HT","LT","AT":return clampf(.65+.45*plate,.85,1.15)
  "IFV":return min(1.0,.55*plate)
  "MTR","ART":return min(.85,.42*plate)
  "FRAG":return .09*plate
  _:return (.015 if t.k=="HT" else .055 if t.k=="LT" else .14)*plate

func in_range(u,p):
 var distance=u.p.distance_to(p)
 return distance>=u.stats.get("minimum",0) and distance<=u.stats.range

func crew_ready(u):
 if u.k!="MTR":return true
 if u.pack>0:
  u.task="Pack %.1f"%u.pack
  return false
 var wait=(.8 if u.covered else 2.2)-u.still
 if u.moving or wait>.00001:
  u.deployed=false
  u.task="Set %.1f"%maxf(0,wait)
  return false
 u.deployed=true
 return true

const SIGHT={"4WD":215.0,"FLK":165.0,"SNP":195.0,"MG":145.0,"AT":105.0,"HT":160.0,"LT":140.0,"IFV":115.0,"HVI":85.0}
const SECONDARY={"MG":20,"AT":20,"HT":80,"LT":68,"AH":84,"TH":60}
# Each pair is the fraction of reach where accuracy begins dropping and
# the fraction of close-range hits retained at maximum distance.
const CURVES={"FLK":Vector2(.45,.55),"SNP":Vector2(.55,.68),"HT":Vector2(.4,.52),"LT":Vector2(.4,.48),
 "RAIL":Vector2(.55,.7),"GAUSS":Vector2(.45,.58),"PULSE":Vector2(.42,.5),
 "MG":Vector2(.35,.36),"SMG":Vector2(.25,.25),"MINI":Vector2(.3,.32)}

func secondary_range(u):
 return SECONDARY.LT if u.k=="HT" and not u.rail else SECONDARY[u.k]

# Use the weapon's actual reach for firing, but separate the stop and
# restart distances. Remember a settled engagement without retaining a unit.
func firing_position(u,v,reach):
 if u.hold:return u.p
 var gap=u.p.distance_to(v.p)
 var stop=reach*.80
 var settled=u.get("range_lock",null)==v.id and u.get("range_weapon",0)==reach
 if gap<=stop+.25 or (settled and gap<=reach*.93):
  u.range_lock=v.id
  u.range_weapon=reach
  return u.p
 u.erase("range_lock")
 return v.p.move_toward(u.p,stop)

func direct_accuracy(u,bonus,distance,secondary=false):
 var reach=secondary_range(u) if secondary else REACH[u.i] if u.has("i") else u.stats.range
 if reach<=0 or distance>reach:return 0.0
 var kind=u.k
 if secondary:kind="SMG" if u.k in ["MG","AT"] else "PULSE" if u.k=="HT" and u.rail else "MG"
 elif u.get("minigun",false):kind="MINI"
 elif u.get("rail",false):kind="RAIL"
 elif u.get("pulse",false):kind="PULSE"
 elif u.get("gauss",false):kind="GAUSS"
 var curve=CURVES.get(kind,Vector2(.35,.4))
 var base=1.0 if u.tank or u.has("i") else 1.0-miss_rate(u,bonus)
 if u.get("minigun",false):base*=.91
 return base*lerpf(1.0,curve.y*.78,smoothstep(curve.x*.7,1.0,distance/float(reach)))

func dispersion(origin,point,reach,radius,tube=0):
 var fraction=clampf(origin.distance_to(point)/float(reach),0,1)
 var phase=clock*7.13+tube*2.4+origin.x*.17
 return Vector2.from_angle(phase)*radius*fraction*fraction*sqrt(.5+.5*sin(phase*1.73))

func miss_rate(u,bonus):
 return [.14,.07,0.0][bonus] if u.get("pulse",false) else [.24,.12,0.0][bonus]

func first_shooter(u,gun):
 if gun!="SMG":return 0
 if u.k=="MG":return 1
 return 2 if clock<u.get("tube_until",-1) else 0

# Evaluate the attacking platform, independent of temporary range and reload delays.
func check_counter(v,platform):
 if v.tank or v.hp<=0 or v.retreat:return
 if platform in ["JET","AH","TH","HKD"]:
  if v.k!="AT":retreat_to_hq(v)
 elif platform in ["LT","HT","IFV","DDG","GUN","CRS","LST"]:
  if v.k in ["AT","MTR"] or v.gauss:return
  if v.k=="DRN" and v.drone_ready<=clock:return
  retreat_to_hq(v)

func fire(u,t,secondary=false):
 if not u.get("air",false) and not t.get("air",false) and u.k not in ["ART","MTR","RKT"] and not u.has("roof_wall") and not t.has("roof_wall") and blocked(u.p,t.p):return
 if u.k=="FLK":
  if not secondary and t.get("air",false):
   if u.microwave:fire_microwave(u,t)
   else:fire_flak(u,t)
  return
 if not secondary and u.get("minigun",false) and u.spin<1:return
 if u.get("k","")=="MTR" and not crew_ready(u):return
 if not secondary and u.stats.has("minimum") and not in_range(u,t.p):return
 var smg=secondary and u.k in ["AT","MG"]
 if smg and (t.get("tank",false) or u.p.distance_to(t.p)>SECONDARY[u.k]):return
 if u.k=="MG" and not secondary and not u.has("i") and not in_range(u,t.p):return
 var gun="SMG" if smg else "MG" if secondary else "SMG" if u.k=="DRN" else u.k
 if u.k=="UGV":gun="IFV"
 if u.k=="HKD":gun="MG"
 if u.get("laser",false) and (secondary or u.k=="UGV"):gun="PULSE"
 if secondary and u.k=="HT" and u.rail:gun="PULSE"
 if not secondary and u.get("rail",false):gun="RAIL"
 if not secondary and u.get("pulse",false):gun="PULSE"
 if not secondary and u.get("gauss",false):gun="GAUSS"
 var bonus=position_bonus(u)
 var direct=gun not in ["ART","MTR","RKT","AT"]
 var accuracy=direct_accuracy(u,bonus,u.p.distance_to(t.p),secondary) if direct else 1.0
 if accuracy<=0:return
 if not secondary and u.has("id"):u.fired=clock
 var power=(.65 if u.k=="TH" else 1.5) if secondary else u.stats.damage
 if smg:
  u.mg=.34
  power=.65*max(0,ceili(u.hp*u.stats.troops/100)-first_shooter(u,gun))
  if power==0:return
 elif secondary:
  u.mg=.55 if gun=="PULSE" else .23
  if gun=="PULSE":power=4.2 if u.k=="AH" else 5.4
 else:u.cd=u.stats.reload*(.85 if u.tank and supply.unlocked[u.side].has(3) else 1.0)
 if gun=="GAUSS" and t.get("tank",false):
  power*=2.5
  u.cd*=1.65
 if gun=="RKT":
  # Account for each tube delay before committing the salvo.
  for j in 4:
   var offset=Vector2.from_angle(clock+j*2.4)*(.85*j)+dispersion(u.p,t.p,u.stats.range,11.4,j)
   launch(u,lead_point(u,t,"ART",j*.21)+offset,"ART",power,j)
   var rocket=rounds.back()
   rocket.salvo=j
   rocket.aim=lead_point(u,t,"ART",.315)
   rocket.time+=j*.21
   rocket.end+=j*.21
  return
 if gun in ["MTR","AT","ART"]:
  var scatter=Vector2.ZERO
  if gun=="AT":u.tube_until=clock+.45
  scatter=dispersion(u.p,t.p,u.stats.range,{"AT":4.5,"MTR":6,"ART":8.5}[gun])
  if gun=="AT" and u.get("guided",false) and t.get("tank",false) and not t.has("i"):
   launch(u,t.p,gun,power,0,t)
   return
  launch(u,lead_point(u,t,gun)+scatter*[1.0,.55,.22][bonus],gun,power,0,null,t.altitude if gun=="AT" and t.get("air",false) else -1.0)
  return
 if gun=="SNP":
  events.SNP+=1
  reveal_sniper(u)
 if u.side==0 or u.seen or gun=="SNP":
  # Only pass the actor ID through the synchronous signal, never retain the target.
  if not u.tank and not t.get("tank",true) and not t.has("i"):u.volley_target=t.get("id",-1)
  shot.emit(u.p,t.p,gun,u)
  u.erase("volley_target")
 if t.has("record"):check_counter(t,u.k)
 # Independent deterministic hit budgets for each mount.
 var key="secondary_miss" if secondary else "miss"
 u[key]=u.get(key,0.0)+1.0-accuracy
 if u[key]>=1-.0000001:
  u[key]=maxf(0,u[key]-1)
  if not t.get("air",false) and open_water(t.p):
   var miss=t.p+u.p.direction_to(t.p).orthogonal()*(3.2 if t.has("naval") else .9)
   if open_water(miss):shot.emit(miss,miss,"splash",{"side":u.side,"k":gun})
  return
 if t.has("i"):
  damage_site(t,power*(1.0 if u.tank else .55))
  return
 if not t.has("k"):
  t.hp=max(0,t.hp-power)
  if t.hp<=0:
   victor=u.side
   reason="Headquarters destroyed"
  return
 var dmg=power*protection(u.p,t)*(.7 if position_bonus(t)==1 else 1.0)*supply.damage_scale(t)
 if t.k=="HVI":dmg*=resistance(t,gun)
 if t.wall>=0 and t.covered:damage_house(walls[t.wall],power*.28)
 if t.tank:
  dmg=absorb(t,dmg*resistance(t,"IFV" if u.get("laser",false) else gun),u,gun)
  if dmg<=0:return
 elif gun in ["LT","HT","RAIL"]:dmg*=0.53
 # A burst uses one accuracy roll, with three independently timed impacts.
 if gun=="PULSE":
  dmg/=3.0
  for j in [1,2]:
   pulse_hits.append({"time":clock+j*.055,"victim":t,"amount":dmg,"source":u.get("record")})
 hit_unit(t,dmg,u.get("record"))
 var burst_weight=.25 if u.get("minigun",false) else 1.0
 t.morale-=dmg*(0.45 if t.tank else (1.65 if t.k=="ENG" else 1.12))+(1.1*burst_weight if gun=="MG" and not t.tank else 0)
 if t.k in ["4WD","MED"]:t.threat=u.p
 t.incoming=2.2
 if not t.tank:
  t.sup=min(100,t.sup+(9*burst_weight if gun=="MG" else 4)*(0.48 if t.covered else 1.0))
  t.morale=max(0,t.morale-dmg*.24*(0.5 if t.covered else 1.0))

# A short, local dash to unoccupied cover. Never abandon an explicit
# hold, a crew emplacement or a rescue to chase a distant position.
func seek_shelter(u,dt):
 if u.tank or u.incoming<=0 or u.hold or u.dig>=0 or u.mark!=null or u.rescue!=null:return false
 if u.deployed or u.sup>=75 or inside(u):return false
 if u.wall>=0 and u.p.distance_to(walls[u.wall].p)<.6:
  u.covered=true
  return false
 if ash and ash.shelter.has(u.p.round()):
  u.covered=true
  return false
 var best=6.01
 var goal=null
 var index=-1
 for i in walls.size():
  var w=walls[i]
  var dist=u.p.distance_to(w.p)
  if w.hp<=0 or dist>=best or (w.side!=u.side and not enterable(w)):continue
  if army.any(func(v):return v.id!=u.id and v.hp>0 and (v.wall==i or v.p.distance_to(w.p)<clearance(u,v))):continue
  if ash and not ash.clear_run(u.p,w.p,false):continue
  best=dist
  goal=w.p
  index=i
 if ash and goal==null and clock>=u.get("scan_cover",0.0):
  for radius in [1,2,3,4,5,6]:
   for j in 16:
    var q=(u.p+Vector2.from_angle(j*PI/8)*radius).round()
    if ash.shelter.has(q) and passable(q) and ash.clear_run(u.p,q,false) and not army.any(func(v):return v.id!=u.id and not v.air and v.p.distance_to(q)<clearance(u,v)):
     goal=q
     break
   if goal!=null:break
  if goal==null:u.scan_cover=clock+.5
 if goal==null:return false
 u.wall=index
 if u.p.distance_to(goal)<.6 and index>=0:
  u.covered=true
  return false
 u.covered=false
 u.task="Take cover"
 move(u,goal,dt)
 return true

func think(u,dt):
 if Air.shuttle(self,u,dt):return
 check_arrival(u,dt)
 if u.has("naval"):
  Navy.update(self,u,dt)
  return
 if u.has("ferry") and Navy.march(self,u,dt):return
 if u.has("manual_until") and not u.hold and u.mark==null and not u.retreat and not inside(u) and not u.has("mission") and not u.get("pickup",0) and not u.has("drop"):
  if u.target!=null and u.p.distance_to(u.target)<2 and not u.pursuit:
   u.manual_until=minf(u.manual_until,clock+25)
  var urgent=false
  if clock-u.manual_start>20:
   urgent=bases[u.side].hp<cfg.hq_health*.4 and army.any(func(v):return v.side!=u.side and v.seen and v.p.distance_to(bases[u.side].p)<30)
   if not u.side and not urgent and not response.enabled[0]:
    for obj in points+supply.depots:
     if priorities.get(obj.p,1)>=4 and obj.owner!=0 and (u.target==null or u.target.distance_to(obj.p)>6):
      urgent=true
      break
  if clock>=u.manual_until or urgent:
   order([u],null)
   if urgent and bases[u.side].hp<cfg.hq_health*.4:
    order([u],bases[u.side].p)
    u.manual_until=clock+25
 u.prone=false
 if not u.tank and u.morale<=0:retreat_to_hq(u)
 think_combat(u,dt)
 if u.tank:return
 if u.morale<=0:retreat_to_hq(u)
 if u.incoming>0 and not u.retreat and not u.moving and not u.covered and u.dig<0 and not inside(u):
  u.prone=true

func think_combat(u,dt):
 if not u.minigun:
  think_unit(u,dt)
  return
 # All early exits (pinning, withdrawal, packing) release the trigger.
 u.trigger=false
 think_unit(u,dt)
 if not u.trigger:u.spin=move_toward(u.spin,0,dt/SPIN_DOWN)
 u.angle=fmod(u.angle+dt*u.spin*41.0,TAU)

func engage_minigun(u,enemy,dt):
 if enemy==null or enemy.hp<=0 or u.pack>0:return
 u.trigger=true
 u.spin=minf(1,u.spin+dt/SPIN_UP+.0000001)
 if u.spin>=1 and u.cd<=0:fire(u,enemy)

func think_unit(u,dt):
 if u.air:
  Air.update(self,u,dt)
  return
 if u.shield:service(u,dt)
 if not u.moving:u.pace=0.0
 u.pack=max(0,u.pack-dt)
 if u.wall>=0 and walls[u.wall].hp<=0:
  u.wall=-1
  u.erase("roof_wall")
  u.covered=false
 var recovery_dt=dt*lines.recovery(u)
 u.sup=max(0,u.sup-recovery_dt*(9 if u.incoming<=0 else 3))
 u.cd-=dt*(1-u.sup*.005)
 u.mg-=dt
 u.still+=dt
 if u.k=="MTR" and u.pack>0:u.still=0
 u.incoming-=dt
 u.moving=false
 if u.k=="FLK":
  if u.microwave and clock>=u.vent_until:u.heat=0.0
  if u.cd<=0 and not u.retreat:
   if fire_microwave(u) if u.microwave else fire_flak(u):u.task="Intercept"
 var s=u.side
 var d=1-2*s
 var designated=contact(u)
 if u.pursuit:
  if designated==null:
   u.pursuit=0
   u.target=null
  else:u.target=designated.p
 var p=points[u.lane]
 if ash and u.target==null:
  var alt=points[3+s]
  if alt.owner==s:alt=points[4-s]
  if u.lane==1 and (u.slot==1 or p.owner==s) and alt.owner!=s:p=alt
 if ocean and u.target==null:
  var west=u.p.x<0
  p=points[(0 if west else 2) if u.lane==0 else (3 if west else 4)]
 if s==0 and u.target==null:
  var value=1
  for obj in points+supply.depots:
   var priority=priorities.get(obj.p,1)
   if priority>value and ((priority>=4 and not response.enabled[0]) or closest_lane(obj.p.y)==u.lane):
    value=priority
    p=obj
 var h=bases[1-s]
 if u.k=="MG" and u.mark!=null:u.dir=u.p.direction_to(u.mark)
 if u.k=="SNP" and s==1 and not u.cloaked and not u.retreat and clock>=u.cloak_ready and supply.unlocked[s].has(supply.CLOAK):
  toggle_cloak(u)
 if u.k=="SNP" and u.hp<minf(55,aid_limit(u)) and u.task!="Refit":u.retreat=true
 if u.k=="SNP":
  u.sight=SIGHT.SNP
  u.stats=cfg.units.SNP
  for a in posts:
   if a.i==2 and a.side==s and a.progress>=1 and a.hp>0 and a.p.distance_to(u.p)<1.8:
    u.sight=REACH[2]+6.0
    u.stats=cfg.units.SNP.duplicate()
    u.stats.range=REACH[2]
 if u.hp<(32 if u.tank else (46 if u.k=="ENG" else 24)) or u.morale<(12 if s else [24,12,9,6,2][priorities.get(p.p,1)]):u.retreat=true
 if u.retreat:
  if u.has("arrival_dir"):
   u.erase("arrival_dir")
   u.mark=null
  response.clear(u)
  release_build(u)
  u.dig=-1.0
  u.hold=false
  u.wall=-1
  u.erase("roof_wall")
  u.covered=false
  u.work=0
  u.erase("hide_at")
  u.task="Retreat" if u.forced_return else "Rally"
  var rally=bases[s].p+Vector2.from_angle(u.id*2.4)*10
  if not passable(rally,u.tank):rally=bases[s].p
  if u.p.distance_to(bases[s].p)>(18 if u.hp<100 and not u.tank else 14):
   move(u,rally,dt*1.3)
  else:
   u.goal=u.p
   u.pace=0.0
   u.task="Refit"
   u.hp=max(u.hp,min(aid_limit(u),u.hp+dt*9))
   u.morale=min(u.max_morale,u.morale+recovery_dt*12)
   if u.hp>=aid_limit(u) and u.morale>=u.max_morale:
    u.retreat=false
    u.forced_return=false
  return
 if u.k=="4WD":
  if u.incoming>0 and not u.has("escape"):
   var threat=u.get("threat",u.p+Vector2(d,0))
   u.escape=(u.p+threat.direction_to(u.p)*45).clamp(-extent,extent)
   u.hide_until=clock+8
  if u.has("escape"):
   if clock<u.hide_until and u.p.distance_to(u.escape)>3:
    u.task="Break contact"
    move(u,u.escape,dt)
    return
   u.erase("escape")
  if u.target==null:
   var best=INF
   for obj in points+supply.depots:
    if obj.owner==s or open_water(obj.p) or (ocean and obj.p.x*u.p.x<0):continue
    var score=u.p.distance_to(obj.p)/(1+priorities.get(obj.p,1) if s==0 else 2)
    if score<best:
     best=score
     p=obj
  u.task="Scout"
  move(u,u.target if u.target!=null else p.p,dt)
  return
 if u.k=="SNP" and not inside(u):
  if u.seen and clock>=u.get("evade_again",0):
   var threat=null
   var distance=110.0
   for v in nearby(u.p,distance):
    if v.side!=s and v.hp>0 and v.p.distance_to(u.p)<distance:
     threat=v
     distance=v.p.distance_to(u.p)
   if threat!=null:
    var away=threat.p.direction_to(u.p)
    for angle in [0,.7,-.7,1.3,-1.3]:
     var safe=u.p+away.rotated(angle)*clampf(100-distance,12,36)
     if passable(safe):
      u.hide_at=safe
      u.hide_until=clock+9
      u.evade_again=clock+15
      break
  if u.has("hide_at"):
   if clock<u.hide_until and u.p.distance_to(u.hide_at)>2:
    u.task="Disengage"
    move(u,u.hide_at,dt)
    return
   u.erase("hide_at")
 if not in_tower(u) and evade(u,dt):return
 if fight_inside(u):return
 # Directional orders travel to the assigned slot before starting setup.
 if u.has("arrival_dir") and not u.hold and u.target!=null and (u.tank or u.sup<75):
  u.task="Move and face"
  move(u,u.target,dt)
  return
 if u.has("mission") and u.sup<75:
  var job=u.mission
  if job.has("drone_id"):
   var tracked=drone_contact(job.drone_id,u.side)
   if tracked==null:
    order([u],null)
    return
   job.p=tracked.p
   u.target=job.p.move_toward(u.p,job.far-.8)
  var distance=u.p.distance_to(job.p)
  if distance>job.far or distance<job.near:
   var direction=job.p.direction_to(u.p)
   if direction.is_zero_approx():direction=Vector2.RIGHT
   var goal=job.p+direction*(job.near+2 if distance<job.near else job.far-.8)
   u.task="Approach ability"
   move(u,goal.clamp(-extent,extent),dt)
   return
  u.erase("mission")
  if job.action in [162,163,MINE_ACTION]:u.target=u.p
  ability(u,job.action,job.p,job.get("drone_id",0))
  return
 if u.dig>=0 and u.sup<75:u.dig=min(4.0,u.dig+dt)
 if u.k=="MED" and not inside(u) and (u.incoming>0 or u.sup>=35):
  for w in wounded:
   if w.helper==u.id:w.helper=0
  u.task="Evade fire"
  var home=bases[s].p
  var away=u.get("threat",u.p).direction_to(u.p)
  var escape=(away+u.p.direction_to(home)*.5).normalized()
  var fallback=(u.p+escape*9).clamp(-extent,extent)
  move(u,fallback if passable(fallback) else home,dt)
  return
 if not in_tower(u) and seek_shelter(u,dt):return
 if u.k=="MED" and in_tower(u):return
 if u.k=="MED" and not u.hold:
  medic(u,dt)
  return
 if u.has("build_site"):
  var site=u.build_site
  if not unfinished(site) or site.worker!=u.id:release_build(u)
  elif u.incoming<=0 and u.sup<75:
   if site.has("invoice"):
    u.task="Await funds"
    if u.p.distance_to(site.p)>1.35:move(u,site.p,dt)
   elif site.has("index"):
    supply.work(u,dt)
    u.task="Build %d%%"%int(site.progress*100)
    if u.p.distance_to(site.p)>1.35:move(u,site.p,dt)
   else:work_post(u,dt)
   if site.progress>=1:release_build(u)
   return
 if u.k=="ENG" and not u.has("build_site") and u.incoming<=0 and u.sup<75:
  if u.has("repair_job") and u.target==null and (posts+supply.yards[s]).any(func(site):return site.get("worker",-1)==u.id and site.progress<1):
   u.erase("repair_job")
   u.repair=0
  if not u.has("repair_job") and u.target==null and not u.hold and clock>=u.get("inspect_at",0):
   u.inspect_at=clock+1
   var candidate=repair_target(s,u.p,28)
   if candidate!=null and not (posts+supply.yards[s]).any(func(a):return a.get("worker",-1)==u.id and a.progress<1):
    u.repair_job=candidate
    u.repair=candidate.get("id",-99999)
  if u.has("repair_job"):
   var a=u.repair_job
   if repairable(a,s) and (u.target!=null or u.p.distance_to(a.p)<38):
    u.task="Repair"
    if u.p.distance_to(a.p)>3.9:move(u,a.p,dt)
    else:
     a.hp=minf(max_hp(a),a.hp+dt*(8 if a.has("i") or bases.has(a) else 4))
     if a.has("wall_index"):walls[a.wall_index].hp=a.hp
    return
   order([u],null)
 if u.k=="RIF" and u.target==null and u.incoming<=0 and u.work<=0:
  for w in walls:
   if w.hp<=0 and w.side==s and w.p.distance_to(u.p)<2.5:
    w.hp=65
    break
 if (s==1 or not reserve_grenades) and u.k=="RIF" and u.smoke_at<=clock and u.sup>=32 and u.incoming>0:
  var center=u.p+Vector2(2*d,0)
  if not smoke.any(func(cl):return cl.p.distance_to(center)<5) and not rounds.any(func(r):return r.k=="SMOKE" and r.p.distance_to(center)<5):
   launch(u,center,"SMOKE",0)
   for a in army:
    if a.team==u.team:a.smoke_at=clock+36
   visibility_due=0
 if u.sup>=75 and not u.tank:
  u.task="Pinned"
  u.morale=max(0,u.morale-4*dt)
  return
 if u.k=="DRN" and u.auto_drone and u.drone_ready<=clock and u.scan_at<=clock:auto_launch(u,p.p)
 var enemy=null
 var armour=null
 var armour_score=INF
 var soft=null
 var best=INF
 var grenade=null
 var closest=INF
 var candidates=spotted[1-s] if indexed_count and indexed_count==army.size() else army
 if designated!=null and not designated.seen and not designated.has("i") and indexed_count and indexed_count==army.size():
  candidates=candidates+[designated]
 for v in candidates:
  if v.side==s or v.hp<=0 or (v.air and u.k not in ["AT","FLK"]):continue
  if u.k=="FLK" and not v.air:continue
  if not v.seen and (v.id!=u.pursuit or v.get("cloaked",false)):continue
  var r=u.p.distance_to(v.p)
  closest=min(closest,r)
  if r>u.stats.range:continue
  if not v.air and not on_roof(u) and not on_roof(v) and u.k not in ["MTR","ART","RKT"] and blocked(u.p,v.p):continue
  if not u.minigun and u.k in ["AT","MG"] and not v.tank and r<=secondary_range(u) and (soft==null or v==designated or (soft!=designated and r<u.p.distance_to(soft.p))):soft=v
  if u.k=="MG" and u.mark!=null and u.dir.dot(u.p.direction_to(v.p))<cos(.65):continue
  if u.k=="SNP" and (v.tank or u.silent):continue
  if r<u.stats.get("minimum",0):continue
  if u.k=="AT" and not v.tank and not (r>SECONDARY.AT and v.covered and v.wall>=0):continue
  if u.k=="RIF" and not v.tank and not v.retreat and r<=10 and (grenade==null or v.k=="MG"):grenade=v
  if u.k in ["HT","LT"] and not v.tank and r<=secondary_range(u) and (soft==null or v==designated or (soft!=designated and r<u.p.distance_to(soft.p))):soft=v
  var cost=r+(8 if v.retreat else 0)-(11 if u.tank and v.tank else 0)
  if v.k in ["MTR","ART","RKT"]:cost-=80 if u.k in ["ART","RKT","MTR","AT","HT","LT"] else 26
  if u.k in ["LT","HT"] and v.tank:cost-=18
  if u.k in ["SNP","MTR"] and v.k in ["MTR","MG","AT"]:cost-=30
  if u.k=="AT" and v.tank:cost-=50
  if u.k=="MTR" and army.any(func(a):return a.team==u.team and a.k=="MG" and a.focus==v.id):cost-=40
  if v.id==u.focus:cost-=1.75
  if v.id==u.pursuit:cost=-1000
  if v.tank and u.k in ["HT","LT","AT"]:
   var rank=cost-(120 if v.k in ["HT","LT","IFV"] else 0)
   if rank<armour_score:
    armour_score=rank
    armour=v
  if cost<best:
   best=cost
   enemy=v
 if u.k not in ["MED","SNP","FLK"]:
  for a in (targets_sites+[designated] if designated!=null and designated.has("house") else targets_sites):
   if a.side==s or a.hp<=0 or (not targetable(a) and a.id!=u.pursuit):continue
   if not in_range(u,a.p):continue
   if u.k not in ["MTR","ART","RKT"] and blocked(u.p,a.p):continue
   if u.k=="MG" and u.mark!=null and u.dir.dot(u.p.direction_to(a.p))<cos(.65):continue
   var cost=u.p.distance_to(a.p)-(4 if a.progress<1 else 65 if a.i in [3,4] else 8)
   if a.has("house"):cost-=45
   if a.id==u.focus:cost-=1.75
   if a.id==u.pursuit:cost=-1000
   if cost<best:
    best=cost
    enemy=a
 if designated!=null and enemy!=designated and u.k not in ["MTR","ART","RKT"] and u.incoming<=0:
  enemy=null
 if armour!=null and designated==null:enemy=armour
 u.focus=enemy.id if enemy!=null else null
 if u.gauss:
  if enemy==null or not enemy.get("tank",false):u.erase("charge_target")
  elif u.get("charge_target",null)!=enemy.id:
   u.charge_target=enemy.id
   u.charged_at=clock+.75
 if (s==1 or not reserve_grenades) and grenade!=null and u.frag<=clock and (grenade.k=="MG" or not army.any(func(v):return v.side!=s and v.seen and v.k=="MG" and v.p.distance_to(u.p)<16 and not v.retreat)):
  launch(u,grenade.p,"FRAG",48)
  for a in army:
   if a.team==u.team:a.frag=clock+30
 if u.k in ["LT","HT"] and soft!=null:
  u.roof_target=soft.p
  u.roof_time=clock
 if u.k=="AT" and (enemy!=null or (soft==null and in_range(u,h.p))):u.tube_until=clock+.45
 if soft!=null:
  if u.k in ["AT","MG"]:
   if u.mg<=0:fire(u,soft,true)
  else:
   var aim=u.p.angle_to_point(soft.p)
   u.mg_angle=rotate_toward(u.mg_angle,aim,dt*5)
   if u.mg<=0 and abs(angle_difference(u.mg_angle,aim))<.12:fire(u,soft,true)
 if enemy==null and u.k not in ["SNP","FLK"] and in_range(u,h.p):
  if u.k in ["ART","MTR","RKT"]:
   if visible_at(h.p,s):enemy=h
  elif not blocked(u.p,h.p) and (u.k!="MG" or u.mark==null or u.dir.dot(u.p.direction_to(h.p))>=cos(.65)):enemy=h
 # The secondary mount traverses independently.
 var aligned=true
 if u.k in ["LT","HT","IFV","ART","UGV","FLK"]:
  var desired=u.dir.angle()
  if enemy!=null:
   desired=u.p.angle_to_point(enemy.p)
   u.gun_target=enemy.p
   u.gun_time=clock
  if u.k=="ART" and u.mark!=null:desired=u.p.angle_to_point(u.mark)
  u.bearing=rotate_toward(u.bearing,desired,dt*(4.8 if u.k=="FLK" else 1.65 if u.k=="HT" else 2.45))
  aligned=abs(angle_difference(u.bearing,desired))<.09
 if u.k in ["MTR","ART","RKT"]:
  var aim=u.mark if u.mark!=null else enemy.p if enemy!=null else null
  if aim!=null and clock-u.fired>(.78 if u.k=="RKT" else .22):
   var radius=u.p.distance_to(aim)
   var lift=maxf(4,radius*.48) if u.k=="MTR" else maxf(3,radius*.22)
   var height=surface(aim)+.06+4*lift-surface(u.p)-BORES[u.k].x
   var desired=Basis(Vector3.UP,-u.p.angle_to_point(aim))*Basis(Vector3.BACK,atan2(height,radius))
   var current=u.get("aim_frame",Basis(Vector3.UP,-u.bearing))
   u.aim_frame=current.slerp(desired,minf(1,dt*6))
  if in_tower(u) or (u.hold and closest>=u.stats.minimum and u.incoming<=0):
   u.task="Hold"
   if u.tank:move(u,u.p,dt)
   if crew_ready(u) and enemy!=null and u.cd<=0 and (u.k=="MTR" or u.still>1.8):fire(u,enemy)
   return
  if u.mark!=null:
   if in_range(u,u.mark):enemy={"p":u.mark}
   else:enemy=null
  mortar(u,enemy,closest,dt)
  return
 if u.k=="MG" and u.mark!=null:
  u.task="Overwatch"
  var setup=0 if u.minigun else .8 if u.covered else 2.2
  if u.still+.00001>=setup and u.pack<=0:
   u.deployed=not u.minigun
   if u.minigun:engage_minigun(u,enemy,dt)
   elif u.cd<=0 and enemy!=null:fire(u,enemy)
  else:u.task="Set %.1f"%max(0,setup-u.still)
  return
 if u.k=="ENG" and enemy==null and u.incoming<=0 and not in_tower(u):
  for w in walls:
   if w.side==-1 and not w.has("building_id") and w.hp<=0 and w.p.distance_to(u.p)<2.5:
    w.hp=150
    break
  if u.target==null and posts.any(func(a):return a.worker==u.id and a.hp>0 and a.progress<1):
   if work_post(u,dt):return
  var site=supply.work(u,dt)
  if site!=null:
   u.wall=-1
   u.covered=false
   u.work=0
   u.task="Build %d%%"%int(site.progress*100)
   if u.p.distance_to(site.p)>1.35:move(u,site.p,dt)
   return
  if u.target==null and work_post(u,dt):return
 var g=u.target
 var held=p.owner==s and not p.busy
 if g==null:
  g=p.p+Vector2(-d*[1,2,8,6,6][u.slot],[0,1.6,3,-3,-2][u.slot])
  if held and (u.tank or u.slot==1):
   g=h.p
  if u.k=="RIF" and u.slot==1 and u.lane!=1:
   var depot=supply.depots[(s+ (4 if u.lane==2 else 0)) if ash else (s*2+int(u.lane==2))]
   if depot.owner!=s and (u.p.x*d < -14 or depot.busy):g=depot.p
  if u.k=="FLK":
   g=p.p-Vector2(d*32,0)
   u.task="Air defence"
  if u.k=="DRN":g=(p.p+Vector2(-d*90,4)).clamp(-extent,extent)
  if u.k=="SNP":
   g=p.p+Vector2(-d*7,5)
   for a in posts:
    if a.i==2 and a.side==s and a.progress>=1 and a.hp>0 and a.p.distance_to(g)<20:g=a.p
  if u.tank and not held and u.k!="UGV":
   var lead=30-base_x
   for a in army:
    if a.side==s and a.lane==u.lane and a.k=="RIF" and not a.retreat:lead=max(lead,a.p.x*d)
   g.x=min(g.x*d,lead-4)*d
  if u.k=="ENG" and not held:
   for a in army:
    if a.side==s and a.lane==u.lane and a.k=="MG" and a.deployed and not a.covered:
     g=a.p+Vector2(-d,0)
     if g.distance_to(u.p)<1.5 and not walls.any(func(w):return w.hp>0 and w.p.distance_to(g)<3):
      u.work+=dt
      if u.work>=4:
       fort(g,s)
       u.work=0
      return
  if u.k=="RIF" and u.slot==1 and ash and held:
   var near=30
   for depot in supply.depots:
    if depot.owner!=s and u.p.distance_to(depot.p)<near:
     g=depot.p
     near=u.p.distance_to(g)
  if held and u.k=="ENG":
   var post=p.p+Vector2(-7*d,-3)
   if supply.auto_build[s] and not supply.saving(s) and supply.afford(s,supply.split(250)) and not hospitals.any(func(a):return a.side==s and clinic_active(a)) and not posts.any(func(a):return a.side==s and a.i==6 and a.hp>0):
    var clinic=p.p+Vector2(-13*d,0)
    if passable(clinic):
     g=clinic
     if u.p.distance_to(g)<1.4 and u.incoming<=0:
      u.work+=dt
      u.task="Hospital"
      if u.work>=6 or (s==0 and supply.instant_build):
       supply.spend(s,supply.split(250))
       hospitals.append({"p":clinic,"side":s})
       hospital.emit(clinic)
       u.work=0
      return
     move(u,g,dt)
     return
   var exists=false
   for w in walls:
    if w.hp>0 and w.p.distance_to(post)<2:exists=true
   if not exists:
    g=post
    if u.incoming<=0 and u.p.distance_to(post)<0.8:
     u.work+=dt
     u.task="Build %d%%"%int(u.work*20)
     if u.work>=5:
      fort(post,s)
      u.work=0
     return
   else:g=post
 # Commit at most one automatic rifle squad per outer lane to the flank.
 var raid=false
 if u.k=="RIF" and u.target==null and u.lane!=1 and not (s==0 and priorities.get(p.p,1)>1):
  var ahead=0
  for v in army:
   if v.id==u.id or ahead==2:break
   if v.side==s and v.k=="RIF" and v.lane==u.lane and v.target==null and v.hp>0:ahead+=1
  if ahead==1:
   var near=facilities[u.lane+s]
   var far=facilities[u.lane+1-s]
   var site=near if near.owner!=s or near.busy else far
   if (site.owner!=s or site.busy) and (s==1 or priorities.get(site.p,1)>0):
    g=site.p
    raid=true
 if ocean and u.target==null and u.p.x*d>0 and held and u.k in ["HVI","RIF","LT","HT","AT"]:g=h.p
 # Once a lane is secured, send the fighting line through to the HQ.
 if annihilation and not raid and u.target==null and u.k in ["HVI","RIF","MG","AT","IFV","LT","HT"]:
  if held or u.p.x*d>75 or (clock>100 and u.slot in [1,4]):
   g=h.p
 u.task="Flank raid" if raid else ("Advance" if u.p.distance_to(g)>0.4 else "Hold")
 if response.enabled[s] and u.target==null and not u.hold:
  if u.has("relief"):
   g=u.relief.p
   u.task="Reinforce"
  elif u.has("guard_site"):
   g=u.guard_site
   u.task="Guard"
  elif u.has("reserve_at"):
   g=u.reserve_at
   u.task="Reserve"
  elif u.has("operation"):
   g=u.operation
   u.task=response.fronts.attack[s].get("phase","Advance")
 if u.k in ["MG","RIF","AT","ENG","SNP","HVI"] and u.target!=null:
  for i in walls.size():
   if walls[i].hp>0 and walls[i].p.distance_to(u.target)<1.8:
    if army.any(func(other):return other.id!=u.id and other.wall==i and other.hp>0 and (other.side==s or not enterable(walls[i]))):continue
    u.wall=i
    g=walls[i].p
    break
 if u.target==null and u.k in ["RIF","HVI"] and enemy!=null and enemy.has("wall") and inside(enemy) and u.p.distance_to(enemy.p)<6:
  if not army.any(func(a):return a.id!=u.id and a.side==s and a.wall==enemy.wall):u.wall=enemy.wall
 if u.k=="AT" and soft!=null and enemy==null and not u.hold and u.wall<0:
  g=u.p
  u.dir=u.p.direction_to(soft.p)
  u.task="SMG defence"
 elif u.hold:
  g=u.target
  u.task="Hold"
  if enemy!=null and not u.tank:u.dir=u.p.direction_to(enemy.p)
 elif u.wall>=0 and enterable(walls[u.wall]) and u.target!=null and u.target.distance_to(walls[u.wall].p)<1.8:
  g=walls[u.wall].p
  u.task="Garrison" if u.p.distance_to(g)<.6 else "Enter"
  if enemy!=null and not u.tank:u.dir=u.p.direction_to(enemy.p)
 elif u.k=="MG" and u.target!=null and not u.pursuit and u.incoming<=0 and u.p.distance_to(g)>1 and (u.minigun or closest>SECONDARY.MG):
  u.task="Reposition"
 elif enemy!=null and u.k in ["RIF","HVI"] and u.wall<0 and u.incoming<=0 and u.sup<30 and u.morale>55 and u.p.distance_to(enemy.p)>.6*u.stats.range and u.p.distance_to(g)>2:
  # Keep advancing towards the objective while trading distant volleys.
  u.task="Advance firing"
 elif enemy!=null:
  if not u.tank and u.wall<0 and u.incoming<=0:
   var reach=6.0
   for i in walls.size():
    var w=walls[i]
    if w.hp<=0 or w.p.distance_to(u.p)>reach:continue
    if w.p.distance_to(enemy.p)>u.stats.range-0.4 or blocked(w.p,enemy.p):continue
    if army.any(func(a):return a.wall==i and (a.side==s or not enterable(w))):continue
    reach=u.p.distance_to(w.p)
    u.wall=i
  if ash and u.incoming<=0 and u.wall<0 and not u.tank and not ash.shelter.has(u.p.round()):
   for i in 12:
    var q=(u.p+Vector2.from_angle(i*2.4)*(2+i%3)).round()
    if ash.shelter.has(q) and q.distance_to(enemy.p)<u.stats.range and not blocked(q,enemy.p):
     g=q
     break
  if u.wall>=0 and walls[u.wall].p.distance_to(enemy.p)>u.stats.range:u.wall=-1
  if u.k=="ENG" and held and u.incoming<=0 and u.target==null:
   u.wall=-1
  else:
   if u.wall>=0:g=walls[u.wall].p
   elif not ash or not ash.shelter.has(g.round()) or u.p.distance_to(g)>5:g=u.p
  u.task="Cover" if u.wall>=0 else "Engage"
  if not u.tank:u.dir=u.p.direction_to(enemy.p)
 elif u.incoming>0 and not u.tank:
  g=u.p
  u.task="Cover" if u.covered else "Prone"
 elif u.incoming>0:
  u.wall=-1
  g=u.p-Vector2(3*d,0)
  u.task="Fall back"
 else:
  if u.target==null or u.wall<0 or g!=walls[u.wall].p:u.wall=-1
  u.morale=min(u.max_morale,u.morale+recovery_dt*3)
 if enemy==h and not u.hold and u.k in ["LT","HT"] and u.p.distance_to(h.p)>u.stats.range*.6:
  g=h.p.move_toward(u.p,u.stats.range*.6)
 elif u.tank and not u.hold and enemy!=null and enemy.has("wall"):
  # A tank's roof gun must be able to join the fight against infantry.
  # Against armour keep the main gun's stand-off distance.
  var roof=u.k in ["LT","HT"] and not enemy.tank
  g=firing_position(u,enemy,secondary_range(u) if roof else u.stats.range)
  if g!=u.p:
   u.task=("Close for pulse fire" if u.rail else "Close for MG fire") if roof else "Closing"
 elif u.has("range_lock"):
  u.erase("range_lock")
 if ocean and u.target==null:
  if u.has("raid_site") and not u.hold and not u.has("relief") and not u.has("guard_site") and not u.has("reserve_at") and not u.has("operation") and enemy==null:
   g=u.raid_site.p
   u.task="Secure resources"
  u.erase("cross_goal")
  if g.x*u.p.x<0 and not ash.water(g):u.cross_goal=g
  elif not u.has("raid_site") and not u.has("reserve_at") and not u.has("operation") and not u.has("guard_site") and held and u.p.x*d<0 and u.k in ["RIF","AT","HVI","LT","HT","IFV"] and u.slot!=1:
   u.cross_goal=points[4-s].p
 if u.k=="UGV" and enemy==null:g=escort(u,g)
 g=g.clamp(-extent,extent)
 move(u,g,dt)
 u.covered=u.wall>=0 and u.p.distance_to(g)<0.6
 if ash and not u.tank and ash.shelter.has(u.p.round()):u.covered=true
 if u.k=="MG" and not u.minigun and not u.moving and u.pack<=0 and u.still>=(.8 if u.covered else 2.2):u.deployed=true
 if enemy!=null:
  if u.k=="MG" and u.pack>0:
   u.task="Pack %.1f"%u.pack
  elif u.k=="MG" and not u.minigun and u.still<(0.8 if u.covered else 2.2):
   u.task="Set %.1f"%((.8 if u.covered else 2.2)-u.still)
  elif u.minigun:engage_minigun(u,enemy,dt)
  elif u.gauss and enemy.get("tank",false) and u.has("charge_target") and clock<u.charged_at:
   u.task="Charging Gauss"
  elif aligned and u.cd<=0 and enemy.hp>0 and u.pack<=0:
   if u.gauss:u.erase("charge_target")
   if u.k=="MG":u.deployed=true
   fire(u,enemy)

func clearance(u,v):
 return (2.35 if u.tank else 1.32)+(2.35 if v.tank else 1.32)

func exit_position(u,exit):
 # Spread departures across the front of crowded yards, leaving room for
 # inbound refits. Mirror forward and lateral preferences for both teams.
 var d=1-2*u.side
 var spacing=5.2 if u.tank else 3.6
 var flank=signi(u.lane-1) if u.lane!=1 else 1-2*(u.id%2)
 for i in 144:
  var p=exit+Vector2.from_angle(i*2.4)*sqrt(i)*2.55
  if i<15:
   var offset=[0,1,-1,2,-2][i%5]
   p=exit+Vector2(d*floori(i/5.0),flank*offset)*spacing
  if not in_bounds(p,2) or not passable(p):continue
  if supply.yards[u.side].any(func(a):return a.paid and supply.footprint(a.p,a.kind).grow(1.5).has_point(p)):continue
  if not army.any(func(v):return not v.air and v.id!=u.id and v.hp>0 and p.distance_to(v.p)<clearance(u,v)+(.65 if i<15 else 0)):return p
 return exit

func yield_space(u,v,step_vec):
 if v.side!=u.side or v.has("naval") or (v.tank and not (u.retreat or v.retreat or v.task=="Refit")) or v.hold or v.deployed or v.dig>=0 or v.covered or v.wall>=0:return false
 if v.task in ["Stabilise","Treat"] or v.rescue!=null or v.work>0 or v.repair or v.focus!=null or v.task.begins_with("Build"):return false
 if v.moving and not u.retreat and not u.tank and v.id<u.id:return false
 var normal=u.p.direction_to(v.p)
 var side=step_vec.normalized().orthogonal()
 if normal.dot(side)<0:side=-side
 for direction in [side,normal+side*.8,normal-side*.8,normal]:
  var p=v.p+direction.normalized()*minf(.16,maxf(.075,step_vec.length()))
  if not passable(p,v.tank) or not in_bounds(p,0):continue
  var ok=true
  for other in nearby(p,8):
   if p.distance_squared_to(other.p)>25 or other.air or other.id==v.id or other.id==u.id or other.hp<=0:continue
   if p.distance_to(other.p)<minf(clearance(v,other),v.p.distance_to(other.p)):
    ok=false
    break
  if ok:
   v.p=p
   v.still=0
   v.moving=true
   return true
 return false

# Reserve each movement against both waiting and already moved units.
# Slide along a neighbour instead of repeatedly pushing it off its goal.
func resolve_motion(u,start):
 var step_vec=u.p-start
 var proposed=u.p
 for v in nearby(start,9):
  if v.air or v.id==u.id or v.hp<=0:continue
  if start.distance_squared_to(v.p)>36:continue
  var radius=clearance(u,v)
  if u.wall>=0 and u.wall==v.wall and enterable(walls[u.wall]):continue
  if u.repair==v.id or v.repair==u.id:radius=2.55
  var gap=start.distance_to(v.p)
  if proposed.distance_to(v.p)>=minf(radius,gap):continue
  proposed=start
  if u.goal.distance_to(start)<radius and v.p.distance_to(u.goal)<radius and not v.moving:break
  # A waypoint inside the blocker would pull us back on the next tick.
  while not u.path.is_empty() and Vector2(u.path[0]).distance_to(v.p)<radius+.35:
   u.path.pop_front()
  var normal=v.p.direction_to(start)
  var tangent=normal.orthogonal()
  var desired=start.direction_to(u.goal)
  if tangent.dot(desired)<-.24:tangent=-tangent
  var near_home=start.distance_to(bases[u.side].p)<35
  if (u.retreat or (near_home and (u.tank or v.retreat))) and yield_space(u,v,step_vec):
   # Infantry can step aside while a tank keeps its heading and momentum.
   var room=maxf(0,start.distance_to(v.p)-radius)
   proposed=start+step_vec.limit_length(room)
   if proposed==start:break
   continue
  var options=[tangent,-tangent]
  if near_home:options.append_array([(normal+tangent).normalized(),(normal-tangent).normalized()])
  for direction in options:
   var slide=start+direction*step_vec.length()*(1.0 if near_home else .85)
   if not passable(slide,u.tank):continue
   var free=true
   for other in nearby(slide,8):
    if slide.distance_squared_to(other.p)>25 or other.air or other.id==u.id or other.hp<=0:continue
    var limit=(2.35 if u.tank else 1.32)+(2.35 if other.tank else 1.32)
    if slide.distance_squared_to(other.p)<minf(limit*limit,start.distance_squared_to(other.p)):
     free=false
     break
   if free:
    if u.tank:
     if clock<u.get("steer_until",0.0):break
     u.erase("bypass")
     u.detour=(direction+normal*.12).normalized()
     u.steer_until=clock+1.65/DRIVE[u.k].z+.65
    else:proposed=slide
    break
  if near_home and proposed==start and u.goal.distance_to(start)>radius:
   yield_space(u,v,step_vec)
  break
 u.p=proposed
 u.moving=u.p!=start

# Per-tick broad phase for crowded city battles. Retain exact range and
# line-of-sight checks. Outside a step, commands always use the live army.
var sector_units={}
var spotted=[[],[]]
var indexed_count=0
var max_sight=0.0

func index_army():
 if not city or army.size()<36:return
 indexed_count=army.size()
 max_sight=0.0
 for u in army:
  var key=Vector2i((u.p/20).floor())
  if not sector_units.has(key):sector_units[key]=[]
  sector_units[key].append(u)
  max_sight=maxf(max_sight,u.sight)

func nearby(p,radius):
 if not indexed_count or army.size()!=indexed_count:return army
 var local=[]
 var first=Vector2i(((p-Vector2.ONE*radius)/20).floor())
 var end=Vector2i(((p+Vector2.ONE*radius)/20).floor())
 if (end.x-first.x+1)*(end.y-first.y+1)>army.size():return army
 for x in range(first.x,end.x+1):
  for y in range(first.y,end.y+1):
   var bucket=sector_units.get(Vector2i(x,y))
   if bucket!=null:local.append_array(bucket)
 return local

func clear_index():
 indexed_count=0
 sector_units.clear()
 for group in spotted:group.clear()

var raid_due=75.0
func step(dt):
 if victor>=0:return
 var stamp=Time.get_ticks_usec() if diagnostics else 0
 clock+=dt
 step_crashes(dt)
 if clock>=raid_due:
  raid_due=clock+90
  for s in 2:Air.raid(self,s)
 update_drones(dt)
 trim_remains()
 if ocean and clock>=next_ferry:
  next_ferry=clock+1
  for side in 2:
   Navy.assign_raids(self,side)
   Navy.dispatch(self,side)
   Navy.screen_convoys(self,side)
 if clock>=lines.next_check:lines.refresh(self)
 supply.update(self,dt)
 if supply.instant_build:
  for a in posts:
   if a.side==0 and a.progress<1 and a.hp>0 and not a.has("invoice"):finish_post(a)
 if clock>=reorg:
  reorg=clock+2
  for side in 2:
   if not supply.auto_build[side] or supply.saving(side) or not supply.afford(side,supply.split(470)) or supply.online(side)<1:continue
   reinforce(side)
  for a in army:
   if a.k!="AT":continue
   var attached=teams.any(func(t):return t.id==a.team and t.role=="Armour")
   if attached!=has_armour(a):
    disband(a)
    enlist(a)
 if diagnostics:stamp=diagnostics.phase("economy_and_orders",stamp)
 strikes.update(self)
 if victor<0:cpu_strikes.update(self)
 if victor>=0:return
 resolve()
 if victor>=0:return
 if diagnostics:stamp=diagnostics.phase("strikes_and_projectiles",stamp)
 response.support(self)
 index_army()
 if clock>=visibility_due:spot()
 intel.tick(self)
 response.tick(self)
 if indexed_count:
  for u in army:
   if u.seen:spotted[u.side].append(u)
 if diagnostics:stamp=diagnostics.phase("visibility_and_intel",stamp)
 fixed_step(dt)
 if diagnostics:stamp=diagnostics.phase("defences",stamp)
 # A transport may board a squad mid-tick. Keep the iteration order stable.
 for u in army.duplicate():
  if u.hp<=0 or u.has("aboard"):continue
  var before=u.p
  var stationary=u.still
  think(u,dt)
  if before!=u.p and not u.air and not u.has("naval"):
   resolve_motion(u,before)
   if not u.moving:u.still=stationary+dt
  if not u.air and not u.has("naval") and dt>0:
   u.travel_velocity=((u.p-before)/dt).limit_length(u.stats.speed*1.4)
  if victor>=0:
   clear_index()
   return
 clear_index()
 if diagnostics:stamp=diagnostics.phase("unit_ai_and_motion",stamp)
 medical_step(dt)
 for u in army.duplicate():
  if u.hp>0:continue
  if u.air:begin_crash(u)
  elif u.tank or u.has("naval"):casualty(u.p,u.side,u.dir.angle(),u.k,false,u.rail)
  if diagnostics:diagnostics.event(self,"loss",{"side":u.side,"unit":u.k,"id":u.id})
  army.erase(u)
  disband(u)
 for p in points+supply.depots:
  var count=[0,0]
  for u in army:
   if ocean and u.has("naval") and p.p==Vector2.ZERO and u.p.length()<60:count[u.side]+=1
   if (not u.tank or u.k=="4WD") and not u.retreat and u.p.distance_to(p.p)<4.2:count[u.side]+=1
  p.busy=count[0]>0 and count[1]>0
  if p.busy:continue
  p.cap=clampf(p.cap+sign(count[0]-count[1])*dt/6,-1,1)
  if abs(p.cap)>=1:p.owner=0 if p.cap>0 else 1
  elif (p.owner==0 and p.cap<=0) or (p.owner==1 and p.cap>=0):p.owner=-1
  if not annihilation and p.owner>=0 and not p.has("depot"):
   scores[p.owner]+=dt
   if scores[p.owner]>=cfg.victory_points:
    victor=p.owner
    reason="Control target reached"
    return

# Platoons keep their identity on redeployment. New squads fill a compatible
# formation at their destination, and depleted formations consolidate.
func has_armour(u):
 return army.any(func(v):return v.side==u.side and v.lane==u.lane and v.k in ["LT","HT","IFV"] and v.hp>0)

func enlist(u):
 var role="Assault"
 if u.air:role="Aviation"
 elif u.k=="AT" and has_armour(u):role="Armour"
 elif u.k in ["MG","MTR","RKT","ART","AT"]:role="Heavy weapons"
 elif u.tank or u.k=="AT":role="Armour"
 elif u.k in ["ENG","MED","DRN"]:role="Support"
 var group=null
 for t in teams:
  if t.side==u.side and t.role==role and t.members.size()<t.limit and t.members[0].lane==u.lane:
   group=t
   break
 if group==null:
  next_team+=1
  group={"id":next_team,"side":u.side,"role":role,"members":[],"limit":7 if role=="Assault" else (3 if role=="Armour" else 5)}
  teams.append(group)
 u.team=group.id
 group.members.append(u)

func disband(u):
 for t in teams.duplicate():
  if t.id!=u.team:continue
  t.members.erase(u)
  if t.members.is_empty():
   response.fronts.manual[u.side].erase(t.id)
   teams.erase(t)
   return
  if (response.fronts.mode[u.side]==2 and response.fronts.manual[u.side].has(t.id)) or t.members.any(func(v):return v.target!=null):return
  for other in teams:
   if response.fronts.mode[u.side]==2 and response.fronts.manual[u.side].has(other.id):continue
   if other.id==t.id or other.role!=t.role or t.side!=other.side:continue
   if other.members.size()+t.members.size()>other.limit:continue
   if other.members[0].lane!=t.members[0].lane or other.members.any(func(v):return v.target!=null):continue
   for a in t.members:
    a.team=other.id
    other.members.append(a)
   teams.erase(t)
   return

var sight=preload("res://sight.gd").new()
func blocked(a,b):
 if clock>=sight.next_refresh:sight.refresh(self)
 if ash and ash.occluded(a,b):return true
 if sight.crosses(a,b):return true
 for cl in smoke:
  if a.distance_squared_to(b)<4:continue
  if Geometry2D.get_closest_point_to_segment(cl.p,a,b).distance_squared_to(cl.p)<10.24:return true
 return false

func post_sight(a):
 if a.i==8:return REACH[8]
 return 65 if a.get("starter",false) else 135

func visible_at(p,s=0,limit=700):
 for drone in drones:
  if drone.side==s and drone.active and drone.p.distance_squared_to(p)<=minf(limit,UAV_RADIUS)**2:return true
 for mast in posts:
  if ocean and mast.side==s and mast.i in [1,3,4] and mast.hp>0 and mast.progress>=1 and mast.p.distance_squared_to(p)<=minf(limit,REACH[mast.i])**2 and ash.water(p) and not blocked(mast.p,p):return true
  if mast.i in [1,3,8] and mast.side==s and mast.hp>0 and mast.progress>=1 and mast.p.distance_to(p)<min(limit,post_sight(mast)) and not blocked(mast.p,p):return true
 var h=bases[s].p
 if p.distance_squared_to(h)<min(12,limit)**2 and not blocked(h,p):return true
 for u in nearby(p,minf(limit,max_sight)+3):
  if u.side!=s or u.hp<=0 or u.retreat:continue
  if u.p.distance_squared_to(p)<min(limit,u.sight)**2 and (on_roof(u) or not blocked(u.p,p)):return true
 return false

func spot():
 visibility_due=clock+.15
 targets_sites=posts.duplicate()
 for side in 2:
  for yard in supply.yards[side]:
   if yard.paid and yard.has("hp"):targets_sites.append(yard)
 for a in targets_sites:
  a.seen=not a.has("invoice") and a.hp>0 and a.i!=0 and (a.progress<1 or a.i in [1,2,3,4,5,6,8,9,10,11] or a.get("kind",-1)==supply.RADAR) and visible_at(a.p,1-a.side)
 for w in walls:
  if w.has("building_id") and w.hp>0 and w.get("occupant",-1)>=0:targets_sites.append(house_target(w))
 for u in army:
  var limit=700
  if u.k=="SNP" and sensor_covers(1-u.side,u.p,DECLOAK_RADIUS):
   u.cloaked=false
   u.seen=true
   continue
  if u.get("cloaked",false):
   u.seen=false
   continue
  if u.k=="SNP":limit=85 if clock<u.reveal else 12
  u.seen=visible_at(u.p,1-u.side,limit) or (u.air and posts.any(func(a):return a.i==10 and a.hp>0 and a.progress>=1 and a.side!=u.side and a.p.distance_to(u.p)<=Air.RADAR_RANGE))

# Flight is evaluated in world space. Only launch, landing and collision
# sample the ground. Time is in simulation seconds, including at fast speed.
func surface(p):
 if ash:return ash.height(p)
 return .26 if abs(p.x)<5 and abs(p.y-crossing(p.y))<2.5 else 0.0

func flight_position(r,elapsed):
 if r.has("chase_pos") and elapsed+r.time>=r.guided_at-.00001:
  return r.chase_pos.move_toward(r.impact,45*maxf(0,elapsed+r.time-r.guided_at))
 var t=clampf(elapsed/r.flight,0,1)
 return r.origin.lerp(r.impact,t)+Vector3.UP*(4*r.lift*t*(1-t))

# Shared point defence: shoot down an enemy projectile before it lands.
func intercept_round(u,limit,gun,cd):
 for r in rounds:
  if r.side==u.side or clock<r.time or r.k in ["SMOKE","FLAK"] or clock>=r.end:continue
  var pos=flight_position(r,clock-r.time)
  var xy=Vector2(pos.x,pos.z)
  if xy.distance_to(u.p)>limit or blocked(u.p,xy):continue
  rounds.erase(r)
  u.cd=cd
  if visible_at(xy):shot.emit(u.p,xy,gun,u)
  return true
 return false

var muzzle_provider=Callable()

# Pivot height and bore length are shared with the model builder.
const BORES={"MTR":Vector2(.14,1.32),"ART":Vector2(1.88,4.86),"RKT":Vector2(2.18,1.8),"Battery":Vector2(2,4.8),"Pod":Vector2(2.22,1.12)}
# Estimate travel time at the predicted range. Only the aim point is
# adjusted for target motion. Unguided rounds never retain a target.
func naval_rail_time(distance):
 return maxf(.06,distance/360.0)

func lead_point(u,v,k,delay=0.0):
 if not v.get("moving",false):return v.p
 var velocity=v.dir*v.sail_speed if v.has("naval") else v.get("travel_velocity",v.dir*v.stats.speed)
 if v.get("air",false):velocity=v.velocity
 var goal=v.p
 for j in 4:
  var distance=u.p.distance_to(goal)
  var flight=distance/45.0
  if k=="FLAK" or (k=="AT" and v.get("air",false)):flight=Vector2(distance,surface(goal)+v.altitude-surface(u.p)-1.5).length()/(95.0 if k=="FLAK" else 45.0)
  if k=="RAIL":flight=naval_rail_time(distance)
  if k=="ART":flight=sqrt(maxf(3,distance*.22)/3.0)
  if k=="MTR":flight=sqrt(maxf(4,distance*.48)/3.0)
  goal=v.p+velocity*(flight+delay)
 return goal.clamp(-extent,extent)

func launch(u,p,k,power,tube=0,lock=null,burst_height=-1.0):
 var mine=k=="FRAG" and u.get("i",-1)==0
 var dist=u.p.distance_to(p)
 var muzzle={"RAIL":2.26,"AT":2.45 if u.has("i") else 1.02,"ART":2.78 if u.get("k","")=="RKT" else 4.15 if u.has("i") else 1.88,"MTR":1.0,"FRAG":0 if mine else 1.0,"SMOKE":1.0}[k]
 var origin=Vector3(u.p.x,surface(u.p)+muzzle,u.p.y)
 var impact=Vector3(p.x,surface(p)+(.65 if k=="AT" else .06),p.y)
 if u.get("air",false):
  var rack=Air.MISSILES-u.missiles
  var rail=Vector3(.95,-.22,(-1 if rack%2==0 else 1)*(1.23+floori(rack/2.0)*.39))
  origin=Vector3(u.p.x,surface(u.p)+u.altitude,u.p.y)+Air.frame(u)*(Vector3(0,-.4,0) if k=="ART" else rail)
 if u.get("k","")=="CRS":
  var pivot=u.p+u.dir*[-7,3,7][tube]
  var muzzle_xy=pivot+Vector2.from_angle(u.bearing)*3.7
  origin=Vector3(muzzle_xy.x,2.26,muzzle_xy.y)
 if u.get("i",-1)==10:
  var tube_end=u.p+u.p.direction_to(p)*1.17+u.p.direction_to(p).orthogonal()*.76
  origin=Vector3(tube_end.x,surface(u.p)+3.23,tube_end.y)
 if burst_height>=0:impact.y=surface(p)+burst_height
 if lock!=null and lock.air:impact.y=surface(p)+lock.altitude
 # Scaled gravity. Mortars take a steeper arc than guns at equal range.
 var lift=max(1.0,dist*.23)
 if k=="ART":lift=max(3.0,dist*.22)
 if k=="MTR":lift=max(4.0,dist*.48)
 if k=="AT":lift=min(.34,dist*dist*.00035)
 if mine or k=="RAIL":lift=0.0
 var kind={3:"Pod",4:"Battery"}.get(u.get("i",-1),u.get("k",""))
 if BORES.has(kind) and k in ["MTR","ART","AT"]:
  var dims=BORES[kind]
  var base=Vector3(u.p.x,surface(u.p)+dims.x,u.p.y)
  if muzzle_provider.is_valid():base=muzzle_provider.call(u,kind)+Vector3.UP*dims.x
  var offset=Vector3.ZERO
  if kind in ["Pod","RKT"]:
   offset=Vector3(0,.27 if tube>=2 else -.27,.38 if tube%2 else -.38)
  var tangent=impact+Vector3.UP*4*lift-base
  var frame=Basis.IDENTITY
  for iteration in 4:
   frame=Basis(Vector3.UP,-Vector2(tangent.x,tangent.z).angle())*Basis(Vector3.BACK,atan2(tangent.y,Vector2(tangent.x,tangent.z).length()))
   tangent=impact+Vector3.UP*4*lift-base-frame*offset
  if tube>0 and u.has("aim_frame"):frame=u.aim_frame
  origin=base+frame*(offset+Vector3.RIGHT*dims.y)
  if tube==0:u.aim_frame=frame
 elif k=="AT" and kind=="AT" and muzzle_provider.is_valid():
  u.aim_point=impact+Vector3.UP*4*lift
  origin=muzzle_provider.call(u,kind)
 var duration=sqrt(8.0*lift/24.0)
 if k=="AT":duration=max(.09,origin.distance_to(impact)/45.0)
 if k=="RAIL":duration=naval_rail_time(origin.distance_to(impact))
 if mine:duration=.05
 var r={"platform":u.get("k",""),"source":u.get("record"),"rocket":k=="AT" or u.get("k","")=="RKT","start":u.p,"p":p,"k":k,"side":u.side,"power":power,"time":clock,
  "origin":origin,"impact":impact,"flight":duration,"lift":lift,
  "radius":{"RAIL":3.5,"ART":3.8 if u.get("k","")=="RKT" else 8.5 if kind=="ART" else 5.5,"AT":2.6,"MTR":4.2,"FRAG":3.5,"SMOKE":0}[k]}
 if burst_height>=0:
  r.aerial=true
  r.unguided=true
 if lock!=null:
  r.lock=lock
  r.aerial=lock.air
 if ash and not ocean and not mine and not r.get("aerial",false):
  # Truncate the same parabola at first terrain contact, preserving velocity.
  var steps=ceili(dist*4)
  for j in range(1,steps):
   var t=float(j)/steps
   var q=flight_position(r,duration*t)
   var xy=Vector2(q.x,q.z)
   if q.y>surface(xy):continue
   var low=float(j-1)/steps
   for iteration in 9:
    var mid=(low+t)*.5
    var point=flight_position(r,duration*mid)
    if point.y>surface(Vector2(point.x,point.z)):low=mid
    else:t=mid
   r.impact=flight_position(r,duration*t)
   r.p=Vector2(r.impact.x,r.impact.z)
   r.erase("lock")
   r.flight*=t
   r.lift*=t*t
   break
 r.end=clock+(2.8 if k=="FRAG" and not mine else r.flight)
 rounds.append(r)
 if tube==0 and k in ["MTR","ART","AT","RAIL"] and (not u.side or u.get("seen",false)):
  discharge.emit(u.p,"SAM" if u.get("i",-1)==10 else "RKT" if kind=="RKT" else k)
 events[k]+=1

func evade(u,dt):
 if u.tank:return false
 for r in rounds:
  if r.k!="FRAG" or r.side==u.side or u.p.distance_to(r.p)>r.radius+1.1:continue
  var away=r.p.direction_to(u.p)
  if away==Vector2.ZERO:away=Vector2(u.side*2-1,0)
  u.task="Evade"
  u.covered=false
  u.wall=-1
  move(u,(r.p+away*6).clamp(-extent,extent),dt)
  return true
 return false

var pulse_hits=[]
func resolve():
 for i in range(pulse_hits.size()-1,-1,-1):
  var hit=pulse_hits[i]
  if hit.time>clock:continue
  pulse_hits.remove_at(i)
  var v=hit.victim
  if v.hp<=0 or v.has("aboard"):continue
  hit_unit(v,hit.amount,hit.source)
  v.morale=maxf(0,v.morale-hit.amount*(.45 if v.tank else 1.89 if v.k=="ENG" else 1.36))
 for zone in fires.duplicate():
  if clock>=zone.until:
   fires.erase(zone)
  elif clock>=zone.next:
   zone.next=clock+.5
   for v in army:
    if v.side!=zone.side and not v.air and v.p.distance_squared_to(zone.p)<121:
     hit_unit(v,1.3 if v.tank else 7.0,zone.source)
     v.morale=maxf(0,v.morale-4)
     v.incoming=2

 while smoke.size()>0 and smoke[0].until<=clock:smoke.pop_front()
 # A burst may precede the incoming round's impact within the same tick.
 var due=[]
 for r in rounds:
  if r.has("lock"):Air.guide(self,r)
  sight.collide(self,r)
  if clock>=r.end:due.append(r)
 if due.size()>1:due.sort_custom(func(a,b):return a.end<b.end)
 for r in due:
  if r.get("intercepted",false):continue
  rounds.erase(r)
  if r.k=="FLAK":
   burst_flak(r)
   continue
  if r.get("aerial",false):
   if r.get("unguided",false):air_damage(r)
   if r.has("lock") and r.lock.hp>0:
    var victim=r.lock
    hit_unit(victim,r.power*supply.damage_scale(victim),r.source)
    victim.incoming=2
   shot.emit(r.p,r.p,"wreck",r)
   continue
  if r.k=="SMOKE":
   smoke.append({"p":r.p,"until":clock+7})
   visibility_due=0
   continue
  ground_impact(r)
  if victor>=0:return

func open_water(p):
 if ocean:return ash.water(p)
 if city:return ash.water.has(ash.cell(p))
 return not ash and absf(p.x)<4.5 and absf(p.y-crossing(p.y))>2.5

func ground_impact(r):
 var wet=open_water(r.p)
 if not wet and r.get("napalm",false):
  fires.append({"side":r.side,"p":r.p,"next":clock+.5,"until":clock+8,"source":r.source})
 if not wet and r.k not in ["AT","IFV"] and not r.get("deck_shell",false):
  scars.append(r.p)
  if ash:ash.shelter[r.p.round()]=true
 for a in posts+supply.yards[0]+supply.yards[1]:
  if a.has("index") and (not a.paid or not a.has("hp")):continue
  if a.p.distance_to(r.p)<r.radius or a==r.get("building"):damage_site(a,r.power)
 for base in bases:
  if base==r.get("building") and base.p.distance_to(r.p)>=r.radius:
   base.hp=maxf(0,base.hp-r.power)
   if base.hp<=0:
    victor=1-base.side
    reason="Headquarters destroyed"
 for w in walls:
  if w.has("building_id"):continue
  if not w.has("bunker") and w.p.distance_to(r.p)<r.radius:w.hp-=r.power*1.7
 for w in sight.houses.values():
  if w.hp<=0:continue
  var centre=w.get("facade",w.p+Vector2(0,-16) if w.has("roof") else w.p)
  if w==r.get("building") or centre.distance_squared_to(r.p)<r.radius*r.radius or w.p.distance_to(r.p)<r.radius:
   damage_house(w,r.power*1.7)
 shot.emit(r.p,r.p,"wreck",r)
 for v in army:
  if v.air or v.side==r.side:continue
  var d=r.p.distance_to(v.p)
  if d>r.radius:continue
  var f=1.0-.65*d/r.radius
  var dmg=r.power*f*supply.damage_scale(v)*(.68 if v.covered else .85 if v.prone else 1.0)
  if v.k=="HVI":dmg*=resistance(v,r.k)
  dmg*=[1.0,.75,.52][position_bonus(v)]
  if v.tank:
   dmg=absorb(v,dmg*resistance(v,"AT" if r.get("deck_shell",false) and v.has("naval") else r.k),r,r.k)
   if dmg<=0:continue
  var before=v.hp
  hit_unit(v,dmg,r.get("source"))
  check_counter(v,r.get("platform",""))
  if not v.tank and dmg>=26 and r.k in ["FRAG","MTR","ART","RAIL","AT"]:
   if not v.has("blast_losses"):v.blast_losses={}
   for loss in range(int((100-before)*v.stats.troops/100)+1,int((100-v.hp)*v.stats.troops/100)+1):
    v.blast_losses[loss]=true
  v.morale-=f*(7 if v.tank else 40)
  v.sup=min(100,v.sup+f*(0 if v.tank else 50))
  v.incoming=2
  if v.k=="4WD":v.threat=r.get("start",r.p)
 var h=bases[1-r.side]
 if r.k!="FRAG" and r.p.distance_to(h.p)<r.radius:
  h.hp=max(0,h.hp-r.power)
  if h.hp<=0:
   victor=r.side
   reason="Headquarters destroyed"
   return

func mortar(u,enemy,closest,dt):
 var d=1-2*u.side
 var front=30.0-base_x
 for v in army:
  if v.side==u.side and v.lane==u.lane and not v.retreat and v.k in ["RIF","HVI","LT","HT"]:
   front=max(front,v.p.x*d)
 var y=lanes[u.lane]
 if annihilation:y*=clamp(1.0-max(0.0,front)/base_x,0.0,1.0)
 var x=max(14-base_x,front-u.stats.range*.36)
 if u.target!=null:
  x=min(x,d*u.target.x)
  y=u.target.y
 if u.mark!=null and enemy!=null and closest>=u.stats.minimum and u.incoming<=0:
  u.task="Fire mission"
  if u.tank:move(u,u.p,dt)
  else:u.dir=u.p.direction_to(u.mark)
  if crew_ready(u) and (u.k=="MTR" or u.still>1.8) and u.cd<=0:fire(u,enemy)
  return
 if closest<u.stats.minimum or u.incoming>0:
  x=max(2-base_x,u.p.x*d-6)
  u.task="Displace"
 elif enemy!=null and u.p.x*d<=front-8:
  u.task="Reload" if u.cd>0 else "Bombard"
  if u.tank:move(u,u.p,dt)
  else:u.dir=u.p.direction_to(enemy.p)
  if crew_ready(u) and (u.k=="MTR" or u.still>1.8) and u.cd<=0:fire(u,enemy)
  return
 else:u.task="Support"
 move(u,Vector2(x*d,y),dt)
 if u.k=="MTR" and not u.moving:crew_ready(u)

func passable(p,vehicle=false):
 if not in_bounds(p):return false
 if ocean:return in_bounds(p) and not ash.water(p)
 if city:return ash.open(p)
 if ash and vehicle and ash.rubble.has(p.round()):return true
 return not ash or (ash.grid.is_in_boundsv(Vector2i(p.round())) and not ash.grid.is_point_solid(Vector2i(p.round())))
func protection(a,t):
 if position_bonus(t)==2:return .24
 if t.tank:return 1.0
 if t.covered and t.wall>=0:return .4
 if ash:
  var rise=ash.height(t.p)-ash.height(a)
  if ash.shelter.has(t.p.round()):return .58 if rise>-.9 else .8
  if rise>1:return .78
 return .45 if t.covered else .85 if t.get("prone",false) else 1.0

# Stabilisation stops bleeding. Treatment stays with the casualty so a
# replacement medic can finish the work if the first has to retreat.
func medic(u,dt):
 var best=null
 var score=INF
 if u.rescue!=null and not wounded.has(u.rescue):u.rescue=null
 for w in wounded:
  if w.side!=u.side or u.sup>=35 or w.helper not in [0,u.id]:continue
  var pos=w.get("body",w.p)
  if army.any(func(v):return v.hp>0 and v.side!=u.side and v.p.distance_to(pos)<5):continue
  var dist=u.p.distance_to(pos)
  if u.rescue!=null and w==u.rescue:
   best=w
   break
  var priority=dist+(10 if w.stable else w.left*.3)
  if w.helper==u.id and dist<3.1:priority-=30
  if dist<42 and priority<score:
   score=priority
   best=w
 for w in wounded:
  if w.helper==u.id and w!=best:w.helper=0
 if best!=null:
  best.helper=u.id
  var pos=best.get("body",best.p)
  u.task="Rescue"
  if u.p.distance_to(pos)>3:
   move(u,pos if passable(pos) else best.p,dt)
   return
  u.dir=u.p.direction_to(pos)
  if not best.stable:
   u.task="Stabilise"
   best.progress+=dt
   if best.progress+.00001>=(2 if supply.unlocked[u.side].has(2) else 3):best.stable=true
   return
  u.task="Treat"
  var clinic=near_clinic(u.side,pos)
  best.care=minf(1,best.get("care",0.0)+dt*(2 if clinic else 1)/3.0)
  if best.care<.99999:return
  wounded.erase(best)
  u.rescue=null
  best.rescued=true
  rescues[u.side]+=1
  supply.stock[u.side].x+=RECOVERY_MP
  u.task="Evacuated"
  return
 if u.target!=null:
  u.task="Move"
  move(u,u.target,dt)
  return
 var escort=null
 var rank=INF
 for v in army:
  if v.side!=u.side or v.tank or v.k=="MED" or v.hp<=0 or v.retreat:continue
  var value=u.p.distance_to(v.p)+(0 if v.lane==u.lane else 24)
  if v.id==u.get("escort",-1):value-=6
  if v.hp<100:value-=10
  if value<rank:
   rank=value
   escort=v
 u.task="Stand by"
 if escort==null:return
 u.escort=escort.id
 u.task="Escort "+escort.k
 var rear=escort.p.move_toward(bases[u.side].p,4)
 if u.p.distance_to(rear)>1.25:move(u,rear if passable(rear) else escort.p,dt)

# Do not replace dead soldiers or heal through a pending casualty.
func passive_care(dt):
 var treated={}
 for m in army:
  if m.k!="MED" or m.retreat or m.incoming>0 or m.sup>=35 or m.hp<=0 or m.task in ["Treat","Stabilise"]:continue
  for v in nearby(m.p,7):
   if v!=m and v.side==m.side and not v.tank and v.hp<100 and m.p.distance_squared_to(v.p)<=49:treated[v.id]=true
 for v in army:
  if v.tank or v.hp<=0 or v.hp>=100:continue
  var rate=1.0 if treated.has(v.id) else 0.0
  if near_clinic(v.side,v.p):rate+=.5
  if rate<=0:continue
  var limit=minf(aid_limit(v),100.0-100.0*v.casualties/v.stats.troops)
  v.hp=maxf(v.hp,minf(limit,v.hp+rate*dt))

func medical_step(dt):
 for u in army:
  if u.tank:continue
  var fallen=int((100-u.hp)*u.stats.troops/100)
  while u.casualties<fallen:
   u.casualties+=1
   intel.losses.append({"time":clock,"side":u.side,"p":u.p})
   var offset=Vector2.from_angle(u.id+u.casualties*2.4)*(.45+.17*u.casualties)
   var death_pos=u.p+offset
   var source=u.losses.get(u.casualties)
   u.losses.erase(u.casualties)
   var severe=u.get("blast_losses",{}).erase(u.casualties)
   if (u.id+u.casualties)%2:
    if source!=null:source.kills+=1
    casualty(death_pos,u.side,offset.angle(),"",severe)
    continue
   wounded.append({"source":source,"body":death_pos,"side":u.side,"p":u.p,"unit":u.id,"left":40.0,"stable":false,"progress":0.0,"helper":0})
  u.casualties=fallen
 passive_care(dt)
 update_positions(dt)
 for w in wounded.duplicate():
  if not w.stable:
   w.left-=dt
   if w.left<=0:
    if w.get("source")!=null:w.source.kills+=1
    casualty(w.get("body",w.p),w.side,w.unit*2.4)
    wounded.erase(w)
   elif w.helper and not army.any(func(u):return u.id==w.helper and not u.hold and not u.retreat and u.hp>0):w.helper=0
   continue
  if w.helper and not army.any(func(a):return a.id==w.helper and a.hp>0 and not a.hold and not a.retreat):w.helper=0

const WORKS=["Mine","Heavy MG","Tower","Missile pod","Battery","Bunker","Field hospital","","Sensor mast","Point defence","SAM battery"]
const COST=[45,220,150,320,480,200,250,95,180,350,390]
const MIN_REACH=[0,0,0,6,20,0,0,0,0,0,0]
const REACH=[3,115,145,150,265,0,0,0,220,25,Air.RANGE]
var fires=[]
var posts=[]
var targets_sites=[]

func damage_house(w,power):
 if w.hp<=0:return
 w.hp=maxf(0,w.hp-power)
 if w.hp>0:return
 if w.has("facade"):sight.flattened.append(w.facade)
 if city:
  var centre=w.get("facade",w.p+Vector2(0,-16))
  var extent_cells=Vector2i((w.get("size",Vector2(22,22))/8).ceil())
  for x in range(-extent_cells.x,extent_cells.x+1):
   for y in range(-extent_cells.y,extent_cells.y+1):
    var cell=ash.cell(centre)+Vector2i(x,y)
    if ash.grid.is_in_boundsv(cell) and not ash.water.has(cell):ash.grid.set_point_solid(cell,false)
 visibility_due=0

func house_target(w):
 var side=w.get("occupant",-1)
 return {"house":w,"side":side,"p":w.p,"hp":w.hp,"id":w.building_id,"i":11,"k":"Building","tank":false,"seen":visible_at(w.p,1-side if side>=0 else 0),"progress":1.0}

func targetable(a):
 if a.has("house"):return a.side>=0 and a.seen and a.house.hp>0
 return a.hp>0 and a.seen and a.i!=0 and (a.progress<1 or a.i in [1,2,3,4,5,6,8,9,10,11] or a.get("kind",-1)==supply.RADAR)

func damage_site(a,amount):
 if a.has("house"):
  damage_house(a.house,amount)
  a.hp=a.house.hp
  return
 if a.has("invoice"):return
 # Low foundations expose less surface. Even late builds survive one full hit.
 if a.progress<1:amount=minf(52,amount*lerpf(.32,1.0,a.progress))
 a.hp=maxf(0,a.hp-amount)
 if a.has("wall_index"):walls[a.wall_index].hp=a.hp
 if a.hp<=0 and a.has("index"):
  if a.kind==supply.RADAR:supply.scans[a.side]=null
  a.paid=false
  a.progress=0.0
  a.worker=-1
  a.seen=false

var scars=[]
var priorities={}
var reserve_grenades=false
func reinforce(side):
 if ocean:Navy.outpost(self,side)
 var friendly=posts.filter(func(a):return a.side==side and a.hp>0)
 if friendly.filter(func(a):return a.progress<1).size()>=2:return
 # Spread the first line across held objectives before adding a second layer.
 for layer in 3:
  for site in points:
   if site.owner!=side or site.busy:continue
   if ocean and (ash.water(site.p) or not army.any(func(v):return v.k=="ENG" and v.side==side and v.hp>0 and v.p.x*site.p.x>0)):continue
   var local=friendly.filter(func(a):return a.p.distance_to(site.p)<13)
   if local.size()!=layer:continue
   var type=[1,3,1,4][(points.find(site)+side)%4]
   if layer==1:type=5
   if layer==2:type=[4,2,9,8][(points.find(site)+side)%4]
   if army.any(func(v):return v.air and v.side!=side) and not friendly.any(func(a):return a.i==10):type=10
   for j in 8:
    var pos=site.p+Vector2(1-2*side,0).rotated((j+layer*3)*PI/4)*10
    if (posts+walls+bases).any(func(a):return a.get("hp",1)>0 and a.p.distance_to(pos)<5):continue
    if construct(pos,side,type).begins_with("Queued"):return

func construct(p,s,i):
 if i==7:return "Unavailable"
 if not passable(p) or not in_bounds(p,1):return "Outside build area"
 var cost=supply.split(COST[i])
 for a in points+supply.depots+posts:
  if a.get("hp",1)<=0:continue
  if a.p.distance_to(p)<(4.5 if a.has("cap") else 2):return "Choose open ground"
 var post=post_data(p,s,i)
 supply.purchase(post,cost)
 posts.append(post)
 return "Queued "+WORKS[i]+(" • awaiting funds" if post.has("invoice") else "")

func post_data(p,s,i):
 return {"id":-1-posts.size(),"side":s,"p":p,"i":i,"hp":135,"progress":0.0,"cd":0.0,"worker":0,"k":"MG","stats":cfg.units.MG,"tank":false,"seen":false}

func unfinished(site):
 return site.side==0 and site.get("paid",true) and site.get("hp",0)>0 and site.progress<1

func release_build(u):
 if not u.has("build_site"):return
 var site=u.build_site
 if site.worker==u.id:site.worker=-1 if site.has("index") else 0
 u.erase("build_site")

func resume_build(u,site):
 if u.side or u.k!="ENG" or u.hp<=0 or u.retreat or u.forced_return:return "Choose an available engineer"
 if not unfinished(site):return "Choose unfinished friendly construction"
 order([u],null)
 for yard in supply.yards[0]:
  if yard.worker==u.id:yard.worker=-1
 for post in posts:
  if post.worker==u.id:post.worker=0
 site.worker=u.id
 u.build_site=site
 return "Assigned • awaiting funds" if site.has("invoice") else "Construction assigned"

func engineer_place(u,p,code):
 if u.k!="ENG" or u.side or u.retreat or u.hp<=0:return "Choose an available engineer"
 var result=place(p,code)
 if code==18 and ocean:p=dock_point(p)
 if not (result.begins_with("Queued") or result.begins_with("Placed")):return result
 if code<10 or code==15:resume_build(u,posts.back())
 else:
  for yard in supply.yards[0]:
   if yard.paid and yard.p==p:resume_build(u,yard)
 return result

func work_post(u,dt):
 var assigned=posts.filter(func(a):return a.worker==u.id and a.hp>0 and a.progress<1)
 for a in (posts if assigned.is_empty() else assigned):
  if a.has("invoice") or a.hp<=0 or a.side!=u.side or a.progress>=1 or a.worker not in [0,u.id]:continue
  if ocean and a.p.x*u.p.x<0:continue
  a.worker=u.id
  u.task=WORKS[a.i]
  if u.p.distance_to(a.p)>1.6:move(u,a.p,dt)
  else:
   a.progress+=dt/6
   if a.progress>=1:finish_post(a)
  return true
 return false

func finish_post(a):
 a.progress=1.0
 if a.i==5:
  fort(a.p,a.side)
  a.wall_index=walls.size()-1
  if a.i==5:walls.back().bunker=true
  walls.back().hp*=a.hp/135.0
 if a.i==6:
  hospitals.append({"p":a.p,"side":a.side,"post":a})
  hospital.emit(a.p)

func fixed_step(dt):
 for a in posts:
  if a.hp<=0 and not a.has("wall_index"):continue
  if a.progress<1:
   if a.worker and not army.any(func(u):return u.id==a.worker and u.hp>0 and not u.retreat and u.target==null):a.worker=0
   continue
  if a.has("wall_index"):a.hp=walls[a.wall_index].hp
  if a.i in [2,5,6,8]:continue
  a.cd-=dt
  if a.cd>0:continue
  if a.i==10:
   var nearest=null
   var limit=Air.RANGE
   for v in army:
    if not v.air or v.hp<=0 or v.side==a.side:continue
    var dist=a.p.distance_to(v.p)
    if dist<=limit:
     nearest=v
     limit=dist
   if nearest!=null:
    a.heading=-a.p.angle_to_point(nearest.p)
    launch(a,nearest.p,"AT",56,0,nearest)
    a.cd=3.4
   else:intercept_round(a,Air.RANGE,"SAM",3.4)
   continue
  if a.i==9:
   for r in rounds:
    if r.side==a.side or clock<r.time or clock>=r.end or not r.rocket:continue
    var pos=flight_position(r,clock-r.time)
    var xy=Vector2(pos.x,pos.z)
    if xy.distance_to(a.p)>REACH[9] or blocked(a.p,xy):continue
    rounds.erase(r)
    a.cd=4.0
    if visible_at(xy):shot.emit(a.p,xy,"MG",a)
    break
   if a.cd<=0:intercept_round(a,REACH[9],"MG",4.0)
   continue
  a.cd=.3
  a.seen=visible_at(a.p,1-a.side)
  var targets=[]
  for v in army:
   if v.air or v.side==a.side or v.hp<=0:continue
   var r=a.p.distance_to(v.p)
   if r<MIN_REACH[a.i] or r>REACH[a.i]:continue
   if v.has("naval"):
    if a.i not in [1,3,4] or not v.seen:continue
   elif a.i!=0 and not v.seen:continue
   if a.i in [1,3] and blocked(a.p,v.p):continue
   if v.k in ["MTR","ART","RKT"] or (v.has("naval") and a.i in [3,4]):targets.push_front(v)
   else:targets.append(v)
  if a.i==4:
   for other in posts:
    if other.side==a.side or other.hp<=0 or other.i not in [3,4] or not other.seen or other.progress<1:continue
    var distance=a.p.distance_to(other.p)
    if distance>=MIN_REACH[4] and distance<=REACH[4]:targets.push_front(other)
  for v in targets:
   if a.i==0:
    a.hp=0
    launch(a,a.p,"FRAG",85)
   elif a.i==1:fire(a,v)
   elif a.i==3:
    if not v.tank:continue
    launch(a,lead_point(a,v,"AT")+dispersion(a.p,v.p,REACH[3],3),"AT",60)
    a.cd=6
   elif a.i==4:
    launch(a,lead_point(a,v,"ART")+dispersion(a.p,v.p,REACH[4],7),"ART",65)
    a.cd=16
   break

func aid_limit(u):
 if u.tank:return 100
 var missing=0
 for w in wounded:
  if w.unit==u.id:missing+=1
 return max(1,100-100.0*missing/u.stats.troops)

# Fog is a player display option. A manual order against an exposed model
# must survive the next spotting tick without granting the CPU extra sight.
var command_fog=true
func selectable_enemy(v):
 if v!=null and v.has("house"):return v.house.hp>0 and v.side!=0 and (v.seen or not command_fog)
 if v==null or v.hp<=0 or v.side!=1 or v.get("cloaked",false) or (command_fog and not v.seen):return false
 if v.has("i"):return not v.has("invoice") and v.i!=0 and (v.progress<1 or v.i in [1,2,3,4,5,6,8,9,10,11] or v.get("kind",-1)==supply.RADAR)
 return true

func contact(u):
 if u.pursuit:
  if sight.houses.has(u.pursuit):
   var target=house_target(sight.houses[u.pursuit])
   return target if selectable_enemy(target) else null
  for enemy in (targets_sites if u.pursuit<0 else army):
   if enemy.id!=u.pursuit:continue
   if not u.side:return enemy if selectable_enemy(enemy) else null
   if enemy.hp>0 and enemy.seen and enemy.side!=u.side:return enemy
 return null

func focus_fire(group,enemy):
 if not selectable_enemy(enemy):return {"ok":false,"message":"Choose a visible enemy"}
 var count=0
 var feedback=""
 for u in group:
  if u.forced_return:continue
  if u.k=="4WD":continue
  if u.k=="DRN":
   if not drone_target(enemy):
    feedback="Select infantry or a ground vehicle"
    continue
   feedback=ability(u,162,enemy.p,enemy.id)
   if feedback.contains("launched") or feedback=="Moving into range":count+=1
   continue
  if u.has("naval"):
   if u.k!="LST" and enemy.get("air",false)==(u.k=="DDG"):
    u.erase("screen_goal")
    u.pursuit=enemy.id
    count+=1
   continue
  if u.k in ["JET","FLK"] and not enemy.get("air",false):continue
  if u.k=="TH" and (u.cargo==null or enemy.has("i") or enemy.k in ["LT","HT"]):continue
  if (enemy.get("air",false) and u.k not in ["AT","AH","JET","FLK","HKD"]) or u.k=="MED" or (u.k=="SNP" and (enemy.tank or enemy.has("i"))):continue
  order([u],enemy.p)
  u.silent=false
  u.pursuit=enemy.id
  count+=1
 if feedback!="" and (not count or group.size()==1):return {"ok":count>0,"message":feedback}
 if not count:return {"ok":false,"message":"Selected units cannot engage this target"}
 return {"ok":true,"message":"%d assigned to %s %02d"%[count,enemy.k,enemy.id]}

func deployment_action(group):
 for u in group:
  if not u.tank and u.dig>=0:return "Undeploy"
 return "Deploy"

func approach(u,action,p,near_range,far_range):
 order([u],p)
 u.mission={"action":action,"p":p,"near":near_range,"far":far_range}
 return "Moving into range"

func max_hp(a):
 if a.has("index"):return 180
 if a.has("wall_index"):return 110
 if a.has("i"):return 135
 return 100 if a.has("tank") else cfg.hq_health

func repairable(a,s):
 if a.side!=s or a.get("hp",0)<=0 or a.hp>=max_hp(a) or a.has("invoice") or a.has("aboard"):return false
 if a.has("i"):return a.progress>=1 and a.i!=0
 return not a.has("tank") or (a.tank and not a.air)

func repair_target(s,p,reach):
 var best=null
 for a in bases+posts+supply.yards[s]+nearby(p,reach):
  if repairable(a,s) and a.p.distance_to(p)<reach:
   reach=a.p.distance_to(p)
   best=a
 return best

func ability(u,action,p,drone_id=0):
 if u.k=="CRS" and action==63:
  if u.retreat or not in_bounds(p) or not in_range(u,p):return "Sail within %d m of the target"%u.stats.range
  u.salvo=p
  return "Broadside ordered"
 if u.forced_return:return "Retreating to HQ"
 if action==69 and u.dig>=0:
  order([u],null)
  u.task="Auto"
  return "Undeployed • automatic movement restored"
 if u.retreat or u.sup>=75:return "Unavailable while pinned or retreating"
 var dist=u.p.distance_to(p)
 if action in [162,163,MINE_ACTION]:
  if u.k!="DRN" or u.hp<=0 or not army.has(u) or not in_bounds(p):return "Invalid launch"
  if u.drone_ready>clock:return "Drone ready in %ds"%ceili(u.drone_ready-clock)
  if action==MINE_ACTION:
   var error=mine_error(u.side,p)
   if error!="":return error
  u.auto_drone=false
  var reach=MINE_RANGE if action==MINE_ACTION else DRONE_RANGE
  if dist>reach:
   var result=approach(u,action,p,0,reach)
   if drone_id:u.mission.drone_id=drone_id
   u.target=p.move_toward(u.p,reach-.8)
   return result
  u.erase("mission")
  if action==MINE_ACTION:
   deploy_mine(u,p)
   return "Mine drone dispatched"
  launch_drone(u,p,action==163,drone_id)
  if drones.back().k=="AT":return "Anti-vehicle drone launched"
  return "Surveillance UAV launched" if action==163 else "Strike drone launched"
 if action in [160,161] and u.k=="JET":
  if u.bombs<=0:return "Returning to rearm"
  order([u],p)
  u.payload=action
  return "Napalm run" if action==161 else "Bomb run"
 if action==69 and not u.tank:
  if position_bonus(u)==2:return "Already garrisoned"
  order([u],u.p)
  u.hold=true
  u.dig=0.0
  return "Deployment ordered"
 if action in [61,62] and u.k=="RIF":
  u.erase("mission")
  if clock<(u.frag if action==61 else u.smoke_at):return "Grenade recharging"
  if dist>10:return approach(u,action,p,0,10)
  if action==61:
   if clock<u.frag:return "Frag recharging"
   launch(u,p,"FRAG",48)
   for a in army:
    if a.team==u.team:a.frag=clock+30
   return "Frag thrown"
  if clock<u.smoke_at:return "Smoke recharging"
  launch(u,p,"SMOKE",0)
  visibility_due=0
  for a in army:
   if a.team==u.team:a.smoke_at=clock+36
  return "Smoke thrown"
 if action==63 and u.k in ["MG","MTR","RKT","ART"]:
  if not in_range(u,p):return approach(u,action,p,u.stats.get("minimum",0),u.stats.range)
  order([u],u.p)
  u.mark=p
  return "Overwatch set" if u.k=="MG" else "Fire mission set"
 if action==66 and u.k=="ENG":
  var best=repair_target(u.side,p,4)
  if best==null:return "Choose a damaged vehicle or building"
  order([u],best.p)
  u.repair_job=best
  u.repair=best.get("id",-99999)
  return "Repair assigned"
 if action==64 and u.k=="MED":
  var candidate=null
  for w in wounded:
   if w.side==u.side and w.helper in [0,u.id] and w.get("body",w.p).distance_to(p)<3:
    if candidate==null or w.get("body",w.p).distance_to(p)<candidate.get("body",candidate.p).distance_to(p):candidate=w
  if candidate==null:return "Choose an available friendly casualty"
  order([u],null)
  u.rescue=candidate
  return "Rescue prioritised when safe"
 return "No compatible ability"

# A custom building can occupy a future automation slot. Find another
# serviced location before spending anything, keeping the original if free.
func auto_pad(side,yard):
 var code=20 if yard.kind==supply.FOUNDRY else 19 if yard.kind==supply.FACTORY else 16 if yard.kind==5 else 10+yard.kind
 for j in 161:
  var p=yard.p+Vector2.from_angle(j*2.4)*sqrt(j)*3.6
  if site_error(p,code,side)!="":continue
  yard.p=p
  return true
 return false

# Code 15 is reserved for the SAM battery. 16 places a single base airfield.
func dock_point(p):
 return Vector2(signf(p.x)*(ash.coast(p.y)+3),p.y)

func site_error(p,code,side=0):
 if code==7:return "Unavailable"
 if code in [19,20]:
  var reason=supply.factory_error(side,code-11)
  if reason!="":return reason
 if code==18:
  if not ocean or absf(absf(p.x)-ash.coast(p.y))>12:return "Place a dock on the shoreline"
  p=dock_point(p)
 if not in_bounds(p,4) or not passable(p):return "Outside build area"
 if not ash and abs(p.x)<5:return "Keep river crossings clear"
 if code==16:
  if p.distance_to(bases[side].p)>95:return "Place within 95 m of HQ"
  for x in [-17,-8,0,8,17]:
   for y in [-12,-9,-6]:
    var edge=p+Vector2(x,y)*supply.model_scale(5)
    if not in_bounds(edge,1) or not passable(edge) or absf(surface(edge)-surface(p))>.75:return "Allow space for a level runway"
  if not in_bounds(p,9):return "Allow space around the helipad"
  for i in 8:
   var edge=p+Vector2.from_angle(i*PI/4)*6*supply.model_scale(5)
   if not passable(edge) or absf(surface(edge)-surface(p))>.75:return "Choose open, level terrain"
 var radius=7.0 if code==16 else 3.0 if code>=10 else 1.6
 var index=code-11 if code in [19,20] else 6 if code==18 else supply.AIRFIELD if code==16 else code-10
 var building=code>=10 and code!=15
 var area=supply.footprint(p,index) if building else Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2)
 if building:
  if not in_bounds(area.position,1) or not in_bounds(area.end,1):return "Keep the entire building on the map"
  if code!=18:
   for x in range(floori(area.position.x),ceili(area.end.x)+1):
    for y in range(floori(area.position.y),ceili(area.end.y)+1):
     var q=Vector2(x,y)
     if open_water(q) or (not ash and absf(x)<5):return "Keep foundations on dry ground"
     if not passable(q,true) or absf(surface(q)-surface(p))>1.8 or absf(surface(q)-surface(q+Vector2.RIGHT))>.65 or absf(surface(q)-surface(q+Vector2.DOWN))>.65:return "Choose open, level terrain"
  for base in bases:
   if area.grow(supply.LANE).intersects(supply.footprint(base.p,-1)):return "Leave a 6 m lane around HQ"
 for a in points+supply.depots+bases+posts+walls+hospitals:
  if a.get("hp",1)<=0:continue
  if building and area.grow(a.half_width if a.has("depot") else 3).has_point(a.p):return "Choose open ground"
  if a.p.distance_to(p)<radius+(a.half_width if a.has("depot") else 4.2 if a.has("cap") or bases.has(a) else 1.5):return "Choose open ground"
 for s in 2:
  for yard in supply.yards[s]:
   if building and code not in [17,19,20] and s==side and yard.index==index and code not in [10,11,13,18]:continue
   if yard.paid and area.grow(supply.LANE if building else 1).intersects(supply.footprint(yard.p,yard.kind)):
    return "Leave a 6 m lane between buildings" if building else "Too close to another building"
 if building:
  if code in [19,20]:return ""
  if code==17:
   if supply.radar[side]!=null and supply.radar[side].paid:return "Radar already ordered"
   return "" if supply.yards[side][0].paid else "Order Power plant first"
  var yard=supply.yards[side][index]
  if code not in [10,11,13,18] and yard.progress>0:return "Construction already started"
  if code in [11,13] and not passable(p+Vector2((1-2*side)*(11 if code==13 else 9),0)):return "Keep the deployment exit clear"
 return ""

func place(p,code):
 var error=site_error(p,code)
 if error!="":return error
 if code in [19,20]:return supply.order_factory(0,p,code-11)
 if code==17:return supply.order_radar(0,p)
 if code==15:return construct(p,0,10)
 if code<10:return construct(p,0,code)
 var index=code-11 if code in [19,20] else 6 if code==18 else supply.AIRFIELD if code==16 else code-10
 if code==18:p=dock_point(p)
 if index in [0,1,3,6]:return supply.add_site(0,index,p)
 var yard=supply.yards[0][index]
 if not yard.paid:
  var result=supply.build(0,index)
  if not yard.paid:return result
 yard.p=p
 yard.worker=-1
 return "Placed "+supply.POSTS[index]

const DRONE_RANGE=155.0
const UAV_RADIUS=65.0
const STRIKE_RADIUS=5.0
const DRONE_RELOAD=45.0
var drones=[]
const MINE_ACTION=165
const MINE_LIMIT=3
const MINE_RADIUS=18.0
const MINE_RANGE=3.0
const MINE_SPEED=64.0

func mine_count(side):
 var count=0
 for r in drones:
  if r.side==side and r.has("mine"):count+=1
 return count

func mine_error(side,p):
 if supply.hq_tier[side]<3:return "Mine drones unlock at HQ Tier 3"
 if mine_count(side)>=MINE_LIMIT:return "Mine drone limit reached"
 if not passable(p) or (not ash and abs(p.x)<4.4 and abs(p.y-crossing(p.y))>2.4):
  return "Choose open ground"
 return ""

func deploy_mine(u,p):
 if u.p.distance_to(p)>MINE_RANGE:return
 launch_drone(u,p,false)
 var r=drones.back()
 r.mine="deploying"
 if diagnostics:diagnostics.event(self,"mine_launch",{"side":u.side,"x":p.x,"z":p.y})

func drone_visible(r,fog,viewer=0):
 if r.side==viewer:return true
 if r.get("mine","")=="armed":return sensor_covers(viewer,r.p,REACH[SENSOR_MAST])
 return not fog or visible_at(r.p,viewer)

func mine_target(r,v):
 return v.side!=r.side and v.hp>0 and drone_target(v) and not v.has("aboard")

# Return true when the mine has expired, lost its lock or detonated.
func update_mine(r,dt):
 if r.mine=="deploying":
  r.p=r.p.move_toward(r.goal,48*dt)
  if r.p==r.goal:
   r.mine="armed"
  return false
 if r.mine=="pursuit" and clock>=r.until:return true
 if r.mine=="armed":
  var nearest=MINE_RADIUS*MINE_RADIUS
  var trigger=null
  for v in army:
   var distance=r.p.distance_squared_to(v.p)
   if distance>nearest or not mine_target(r,v):continue
   nearest=distance
   trigger=v
  if trigger!=null:
   r.mine="pursuit"
   r.drone_id=trigger.id
   r.goal=trigger.p
   r.bearing=r.p.direction_to(r.goal).angle()
   r.until=clock+4
   if diagnostics:diagnostics.event(self,"mine_trigger",{"side":r.side,"target":trigger.id})
  return false
 for v in army:
  if v.id!=r.drone_id:continue
  if not mine_target(r,v):return true
  r.goal=v.p
  r.bearing=r.p.direction_to(r.goal).angle()
  r.p=r.p.move_toward(r.goal,MINE_SPEED*dt)
  if r.p!=r.goal:return false
  if v.tank:
   var damage=absorb(v,85*resistance(v,"AT")*supply.damage_scale(v),r,"AT")
   if damage>0:
    hit_unit(v,damage,r.source)
    v.incoming=2
  drone_blast(r,100)
  if diagnostics:diagnostics.event(self,"mine_hit",{"side":r.side,"target":v.id})
  return true
 return true


func drone_target(v):
 return not v.has("i") and not v.has("naval") and not v.air

func drone_contact(id,side,seeker=null):
 for v in army:
  if v.id==id and v.side!=side and v.hp>0 and drone_target(v):
   if v.get("cloaked",false):return null
   if v.seen or (side==0 and not command_fog):return v
   if seeker!=null and seeker.distance_to(v.p)<=48 and not blocked(seeker,v.p):return v
   break
 return null

func launch_drone(u,p,scout,drone_id=0):
 var contact_unit=drone_contact(drone_id,u.side) if drone_id else null
 u.drone_ready=clock+DRONE_RELOAD
 drones.append({"side":u.side,"p":u.p,"goal":p,"scout":scout,"active":false,
  "bearing":u.p.direction_to(p).angle(),"until":0.0,"source":u.record,"drone_id":drone_id,"k":"AT" if contact_unit!=null and contact_unit.tank else "FRAG"})

func auto_launch(u,objective):
 u.scan_at=clock+2
 var nearest=DRONE_RANGE
 var target=null
 for v in army:
  if v.side==u.side or v.hp<=0 or not drone_target(v) or not v.seen:continue
  var dist=u.p.distance_to(v.p)
  if dist>nearest:continue
  if drones.any(func(r):return r.side==u.side and not r.has("mine") and not r.scout and (r.drone_id==v.id or (not v.tank and r.k=="FRAG" and r.goal.distance_to(v.p)<STRIKE_RADIUS))):continue
  nearest=dist
  target=v
 if target!=null:
  launch_drone(u,target.p,false,target.id)
 elif u.p.distance_to(objective)<=DRONE_RANGE and not visible_at(objective,u.side):
  if not drones.any(func(r):return r.side==u.side and r.scout and r.goal.distance_to(objective)<UAV_RADIUS):
   launch_drone(u,objective,true)
 elif u.side==1 and supply.hq_tier[u.side]==3 and u.p.distance_to(objective)<=MINE_RANGE:
  if mine_error(u.side,objective)=="" and not drones.any(func(r):return r.side==u.side and r.has("mine") and r.goal.distance_to(objective)<MINE_RADIUS):
   deploy_mine(u,objective)

func update_drones(dt):
 for i in range(drones.size()-1,-1,-1):
  var r=drones[i]
  if r.has("mine"):
   if update_mine(r,dt):drones.remove_at(i)
   continue
  if r.active:
   if clock>=r.until:
    drones.remove_at(i)
    visibility_due=0
   continue
  var tracked=null
  if r.drone_id:
   tracked=drone_contact(r.drone_id,r.side,r.p)
   if tracked!=null:
    r.goal=tracked.p
    r.bearing=r.p.direction_to(r.goal).angle()
  r.p=r.p.move_toward(r.goal,dt*48)
  if r.p!=r.goal:continue
  if r.scout:
   r.active=true
   r.until=clock+18
   visibility_due=0
   continue
  drones.remove_at(i)
  if r.k=="AT":
   if tracked!=null:
    var damage=65*resistance(tracked,"AT")*supply.damage_scale(tracked)
    damage=absorb(tracked,damage,r,"AT")
    if damage<=0:continue
    hit_unit(tracked,damage,r.source)
    tracked.incoming=2
   shot.emit(r.p,r.p,"wreck",r)
   continue
  drone_blast(r,85)

func drone_blast(r,power_base):
 shot.emit(r.p,r.p,"wreck",r)
 for v in army:
  if v.tank or v.side==r.side or v.hp<=0:continue
  var distance=v.p.distance_to(r.p)
  if distance>STRIKE_RADIUS:continue
  var power=power_base*(1-.7*distance/STRIKE_RADIUS)*supply.damage_scale(v)
  power*=[1.0,.75,.52][position_bonus(v)]
  if v.covered:power*=.65
  elif v.prone:power*=.85
  if v.k=="HVI":power*=resistance(v,"FRAG")
  hit_unit(v,power,r.source)
  v.sup=minf(100,v.sup+30)
  v.incoming=2

func drone_height(r):
 if r.get("mine","")=="armed":return .32
 if r.get("mine","")=="pursuit":return 1.6
 return 12+.18*sin(clock*3) if r.scout else minf(7,r.p.distance_to(r.goal)*.6)

var crashes=[]
func begin_crash(u):
 var crash = {
  "k": u.k,
  "side": u.side,
  "id": u.id,
  "dir": u.dir,
  "altitude": u.altitude,
  "p": u.p,
  "velocity": u.velocity,
  "rail": u.rail,
  "air":true,"tank":true,"height":surface(u.p)+u.altitude,"fall":0.0,
  "pitch": u.pitch,
  "bank": u.bank
 }
 crashes.append(crash)

func step_crashes(dt):
 var gravity = 20.0
 for crash in crashes.duplicate():
  crash.velocity*=exp(-.38*dt)
  crash.p=(crash.p+crash.velocity*dt).clamp(-extent,extent)
  crash.height-=(crash.fall+.5*gravity*dt)*dt
  crash.fall+=gravity*dt
  crash.altitude=crash.height-surface(crash.p)
  crash.pitch=move_toward(crash.pitch,-1.1,dt*.95)
  crash.bank+=dt*(1.8 if crash.id%2 else -1.8)
  if crash.altitude<=0:
   casualty(crash.p,crash.side,crash.dir.angle(),crash.k,false,crash.rail)
   crashes.erase(crash)

# Three pulses share one capacitor even when switching between targets.
func escort(u,fallback):
 if u.target!=null or u.hold or u.pursuit:return fallback
 if clock>=u.get("guard_check",0):
  u.guard_check=clock+1
  u.erase("guard_id")
  u.erase("intercept_id")
  var closest=140.0
  var best=150
  for v in nearby(u.p,150):
   if v.side!=u.side:
    if v.hp>0 and v.seen and (u.air or not v.air) and u.p.distance_to(v.p)<closest:
     closest=u.p.distance_to(v.p)
     u.intercept_id=v.id
    continue
   if v.tank or v.hp<=0 or v.retreat:continue
   var rank=u.p.distance_to(v.p)-(65 if v.incoming>0 else 0)
   if rank<best:
    best=rank
    u.guard_id=v.id
 if u.has("intercept_id"):
  for v in nearby(u.p,155):
   if v.id==u.intercept_id and v.hp>0 and v.seen:return v.p
 if u.has("guard_id"):
  for v in nearby(u.p,165):
   if v.id==u.guard_id and not v.retreat and v.hp>0:return v.p+Vector2(1-2*u.side,0)*9
 return fallback

func fire_microwave(u,target=null):
 if not u.microwave or u.cd>0 or u.retreat or u.hp<=0:return false
 if clock>=u.vent_until:u.heat=0.0
 if u.heat>=1.0:return false
 var origin=Vector3(u.p.x,surface(u.p)+2.65,u.p.y)
 var end=Vector3.ZERO
 if target!=null:
  if not target.get("air",false) or target.hp<=0 or target.side==u.side or u.p.distance_to(target.p)>u.stats.range:return false
  end=Vector3(target.p.x,surface(target.p)+target.altitude,target.p.y)
  hit_unit(target,u.stats.damage*supply.damage_scale(target),u.record)
  target.incoming=2
 else:
  for drone in drones:
   if drone.side==u.side or (drone.has("mine") and not drone.get("active",false)) or u.p.distance_to(drone.p)>u.stats.range:continue
   end=Vector3(drone.p.x,surface(drone.p)+drone_height(drone),drone.p.y)
   drone.hp=drone.get("hp",14.0)-u.stats.damage
   if drone.hp<=0:drones.erase(drone)
   break
  var victim=null
  for r in rounds:
   if end!=Vector3.ZERO:break
   if r.side==u.side or r.k in ["SMOKE","FLAK"] or r.get("intercepted",false):continue
   if clock<r.time or clock>=r.end:continue
   var pos=flight_position(r,clock-r.time)
   if pos.distance_to(origin)>u.stats.range*.70:continue
   if victim==null or r.end<victim.end:
    victim=r
    end=pos
  if victim==null and end==Vector3.ZERO:return false
  if victim!=null:
   victim.intercepted=true
   rounds.erase(victim)
 u.heat=minf(1.0,u.heat+1.0/3.0)
 u.cd=u.stats.reload if u.heat>=1.0 else .18
 u.vent_until=clock+u.stats.reload
 u.fired=clock
 u.gun_time=clock
 u.gun_target=Vector2(end.x,end.z)
 u.beam_end=end
 shot.emit(u.p,u.gun_target,"MICROWAVE",u)
 return true

func fire_flak(u, target = null):
 if u.cd > 0:
  return false
 var aim = Vector3.ZERO
 var radius = 6.5
 var speed = 95.0
 var origin = Vector3(u.p.x, surface(u.p) + 2, u.p.y)
 if target != null and target.get("air", false):
  if u.p.distance_to(target.p)>u.stats.range:return false
  var p = target.get("prediction",lead_point(u, target, "FLAK"))
  aim = Vector3(p.x, surface(p) + target.altitude, p.y)
 else:
  var best = null
  var best_t = INF
  for r in rounds:
   if r.side == u.side:
    continue
   if r.k == "SMOKE" or r.k == "FLAK":
    continue
   if clock < r.time or clock >= r.end:
    continue
   var elapsed = clock - r.time
   var pos = flight_position(r, elapsed)
   var to_now = Vector2(pos.x - u.p.x, pos.z - u.p.y)
   if to_now.length() > u.stats.range*.70:
    continue
   if blocked(u.p, Vector2(pos.x, pos.z)):
    continue
   var t = origin.distance_to(pos)/speed
   for i in 6:
    t = .5*(t+origin.distance_to(flight_position(r,elapsed+t))/speed)
   if t<.18 or clock+t>=r.end:
    continue
   var vel = (flight_position(r, elapsed + 0.01) - pos) / 0.01
   var dot = to_now.normalized().dot(Vector2(vel.x, vel.z))
   if dot >= 0.0:
    continue
   if t < best_t:
    best_t = t
    best = flight_position(r,elapsed+t)
  if best == null:
   return false
  aim=best
 var spread=dispersion(u.p,Vector2(aim.x,aim.z),u.stats.range,6.0 if target!=null else 22.0)
 aim+=Vector3(spread.x,0,spread.y)
 var flight=maxf(.08,origin.distance_to(aim)/speed)
 var xy=Vector2(aim.x,aim.z)
 rounds.append({"k":"FLAK","side":u.side,"source":u.record,"platform":"FLK","aerial":true,"rocket":false,
  "start":u.p,"origin":origin,"impact":aim,"lift":0.0,"p":xy,"power":u.stats.damage,"radius":radius,
  "flight":flight,"time":clock,"end":clock+flight})
 u.cd=u.stats.reload
 u.fired=clock
 return true

func air_damage(r):
 var ops=strikes if r.side else cpu_strikes
 var victims=army
 if ops.active!=null and ops.active.has("airframe"):victims=army+[ops.active.airframe]
 for u in victims:
  if not u.air or u.side==r.side or u.hp<=0:continue
  var pos=Vector3(u.p.x,surface(u.p)+u.altitude,u.p.y)
  var d=pos.distance_to(r.impact)
  if d>=r.radius:continue
  hit_unit(u,r.power*(1.0-.75*d/r.radius)*supply.damage_scale(u),r.source)
  u.incoming=2

func burst_flak(r):
 air_damage(r)
 for proj in rounds.duplicate():
  if proj.side==r.side or proj.k in ["SMOKE","FLAK"]:continue
  if r.end<proj.time or r.end>=proj.end:continue
  var pos=flight_position(proj,r.end-proj.time)
  if pos.distance_to(r.impact)<=2.6:
   proj.intercepted=true
   rounds.erase(proj)
 shot.emit(r.p,r.p,"wreck",r)
