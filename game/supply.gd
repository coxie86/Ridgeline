extends RefCounted

const TYPES=["RIF","MG","ENG","LT","HT","SNP","MTR","AT","MED","IFV","ART","HVI","RKT","AH","TH","JET","DRN","FLK","4WD"]
const POSTS=["Power plant","Barracks","Barracks","Vehicle depot","Armory","Airfield"]
const AIRFIELD=5
const FLEET=preload("res://navy.gd").TYPES
const TECH=["Ceramic plates","Thermal sights","Trauma kits","Loader assist","Composite armour","Miniguns","Gauss rifles","Energy shields","Railguns","Pulse rifles","Sniper cloak","Microwave trucks","Cruiser railguns","Seeking AT","Hunter pulse","UGV laser","Gunship laser"]
const BENEFIT=["Infantry take 15% less damage","Infantry sight +4, excluding snipers","Medics stabilise in 2 seconds instead of 3","Vehicle primary reload time −15%","Vehicles take 15% less damage","MG squads • 20 rounds/s after spin-up","Heavy infantry • +35% speed, 19 damage","Ground vehicles • 60 rechargeable HP","Heavy tanks • railgun + heavy pulse gun","RIF • 7.2 damage, 50 m, 86% close","Snipers • 60% speed, 10s lock after firing","Flak trucks • instant microwave beam, short bursts","Cruisers • 76 damage, 460 m, 8s reload","Guided AT rockets against moving targets","Hunter-killer pulse guns","Ground drone Gatling laser","Attack helicopter Gatling laser"]
const PRICE=[260,220,150,330,380,420,820,980,1250,760,650,1100,1400,550,700,960,1100]
const MINIGUN=5
const GAUSS=6
const SHIELD=7
const RAIL=8
const PULSE=9
const CLOAK=10
const NAVAL_RAIL=12
const MICROWAVE=11
const SEEKING=13
const HUNTER_PULSE=14
const UGV_LASER=15
const AH_LASER=16

const SHIELD_HP=60.0
var unlocked=[{},{}]
var auto_research=[true,true]
var elapsed=0.0
var next_ticket=0
var recent_upgrades=[]
func record_upgrade(side,i):
 if side!=0:return
 recent_upgrades.push_front({"tech":i,"time":elapsed})
 if recent_upgrades.size()>12:recent_upgrades.pop_back()
# HQ levels are one-based. Operational radar upgrades are independent.
const TECH_STAGE=[1,1,1,2,2,2,3,3,3,3,3,3,3,2,3,3,3]
const HQ_COST=[Vector3(65,220,150),Vector3(130,440,360)]
const HQ_SECONDS=[90,150]
const TECH_SECONDS=[30,35,25,45,50,55,70,80,90,65,60,85,95,50,60,80,85]
const RADAR_SECONDS=[45,90]
var labs=[[],[]]
var scans=[null,null]
var tier_since=[0.0,0.0]
var hq_tier=[1,1]
var hq_work=[null,null]
var auto_hq=[true,true]

func unit_stage(k):
 if k=="DRN" or k in autonomous:return 3
 if k in ["LT","HT","IFV","SNP","MTR","HVI","ART","RKT","AH","TH","DDG","JET","CRS"]:return 2
 return 1

func upgrade_hq(s):
 var level=hq_tier[s]
 if level>=3:return "HQ at maximum tier"
 if hq_work[s]!=null:return "HQ already upgrading"
 hq_work[s]={"progress":0.0,"stalled":false}
 return "Upgrading HQ to Tier %d"%(level+1)

# Buy only the fraction of work completed, even if one resource runs dry.
func advance_hq(s,dt):
 var job=hq_work[s]
 if job==null:return
 var i=hq_tier[s]-1
 var cost=HQ_COST[i]
 var amount=minf(1.0-job.progress,float(dt)/HQ_SECONDS[i])
 if s==0 and instant_build:amount=1.0-job.progress
 var paid=amount
 if not (s==0 and infinite):
  for j in 3:paid=minf(paid,maxf(0,stock[s][j])/cost[j])
 spend(s,cost*paid)
 stock[s]=stock[s].max(Vector3.ZERO)
 job.stalled=paid+0.000001<amount
 job.progress+=paid
 if job.progress>=.999999:
  hq_tier[s]+=1
  tier_since[s]=elapsed
  hq_work[s]=null

var vehicle_turn=[0,0]
var stock=[Vector3(260,430,160),Vector3(260,430,160)]
var auto_train=[true,true]
var auto_fleet=[true,true]
var maritime=false
var auto_build=[true,true]
var yards=[[],[]]
var queues=[[],[]]
var depots=[]
var sectors=[]
var review=0.0
var cfg
var army
var produced=[0,0]
var turn=[0,0]

func _init(config,forces):
 cfg=config
 for code in cfg.units:
  if cfg.units[code].get("factory","")=="drone":autonomous.append(code)
 army=forces
 for s in 2:
  var d=s*2-1
  for z in [-67,67]:
   depots.append({"p":Vector2(d*108,z),"owner":-1,"cap":0.0,"busy":false,"depot":true})
  for i in POSTS.size():
   yards[s].append({"p":Vector2.ZERO,"index":i,"kind":1 if i==2 else i,"progress":0.0,"paid":false,"worker":-1,"side":s})

# Ground footprints in metres, including stairs, loading bays and the runway.
const LANE=6.0
static func model_scale(kind):
 return 1.5 if kind in [-1,0] else 1.0 if kind==6 else 1.25

static func footprint(p,kind):
 var factor=model_scale(kind)
 if kind==5:return Rect2(p-Vector2(17,12)*factor,Vector2(34,18)*factor)
 var half=Vector2(6,5) if kind==-1 else [Vector2(5,4),Vector2(5,4.5),Vector2(5,4.5),Vector2(6,4.5),Vector2(4.5,4),Vector2.ZERO,Vector2(17,5),Vector2(4,4),Vector2(5,4.5),Vector2(5,4.5)][kind]
 half*=factor
 return Rect2(p-half,half*2)

func layout(side,hq,crater):
 # Leave the east-west approach open. Keep Ashfall's northwest fuel terminal clear.
 var offsets=[Vector2(-9,-20),Vector2(12,20),Vector2(34,20),Vector2(14,-20),Vector2(-10,20),Vector2(-6,48) if crater and side==0 else Vector2(5,-40)]
 if crater and side==1:offsets[2]=Vector2(36,-16)
 for i in offsets.size():
  yards[side][i].p=hq+offsets[i]*Vector2(1-2*side,1)

# Components are manpower, materiel and energy, in HUD order.
func split(amount,category="works"):
 var ratios={"works":Vector2(.15,.68),"tech":Vector2(.1,.4),"inf":Vector2(.65,.25),"vehicle":Vector2(.12,.58)}
 var shares=(ratios[category]*amount).round()
 return Vector3(shares.x,shares.y,amount-shares.x-shares.y)

func unit_cost(k):
 return split(cfg.units[k].cost,"vehicle" if vehicle(k) else "inf")

func label(v):
 return "%d / %d / %d"%[v.x,v.y,v.z]

var infinite=false
var instant_train=false
var instant_build=false

func spend(s,cost):
 if not (s==0 and infinite):stock[s]-=cost

func shortage(s,cost):
 if s==0 and infinite:return ""
 for i in 3:
  if stock[s][i]<cost[i]:return "Insufficient "+["manpower","materiel","energy"][i]
 return ""

func afford(s,cost):
 return shortage(s,cost)==""

func asset(p):
 match p.get("facility",""):
  "Fuel terminal":return Vector3(0,5,2)
  "Power station":return Vector3(0,0,7)
 if p.has("depot"):return Vector3(0,cfg.depot_income,0)
 return Vector3(2,0,0)

func yield_text(p):
 var v=asset(p)
 if v.x:return "+2 MP/s"
 if v.y and v.z:return "+5 MAT +2 EN/s"
 return "+%d MAT/s"%v.y if v.y else "+7 EN/s"

func income(s):
 var total=Vector3(1,1,1)*(cfg.base_income/3.0)
 for yard in yards[s]:
  if yard.kind==0 and yard.progress>=1:total.z+=1
 for p in sectors+depots:
  if p.owner==s and not p.busy:total+=asset(p)
 # Route new surplus through logistics. Never draw down saved resources.
 if stock[s].x<180:
  for i in [1,2]:
   if stock[s][i]<[0,500,320][i]:continue
   var redirect=total[i]*.75
   total[i]-=redirect
   total.x+=redirect/3.0
 return total

func passengers(u):
 if u.k=="LST":return u.manifest
 if u.has("second"):return [u.cargo,u.second]
 return [u.cargo] if u.get("cargo")!=null else []

func pop(s):
 var count=0
 for u in army:
  if u.side==s:
   count+=cfg.units[u.k].pop
   for v in passengers(u):count+=cfg.units[v.k].pop
 for q in queues[s]:count+=cfg.units[q.k].pop
 return int(count)

func online(s,kind=1):
 var n=0
 for yard in yards[s]:
  if yard.kind==kind and ready_site(s,yard.index):n+=1
 return n

const FOUNDRY=9
const RESERVE=320
const SMELT_RATE=2.0
var foundries=[null,null]

var converted=[0.0,0.0]
func net_income(s):
 return income(s)+Vector3(0,converted[s]*.5,-converted[s])

func smelt(s,dt):
 converted[s]=0.0
 if dt<=0:return
 var site=foundries[s]
 if site==null or not site.paid or not ready_site(s,site.index):return
 var energy=minf(SMELT_RATE*dt,maxf(0,stock[s].z-RESERVE))
 converted[s]=energy/dt
 stock[s]+=Vector3(0,energy*.5,-energy)

const FACTORY=8
const FACTORY_PRICE=500
var factories=[null,null]
var autonomous=[]

func factory_error(s,kind=FACTORY):
 if kind==FOUNDRY:
  if hq_tier[s]<2:return "Requires HQ Tier 2"
  if foundries[s]!=null and foundries[s].paid:return "Foundry already ordered"
  return "" if yards[s][0].paid else "Order Power plant first"
 if hq_tier[s]<unit_stage("DRN"):return "Requires HQ Tier 3"
 if factories[s]!=null and factories[s].paid:return "Drone Factory already ordered"
 if not yards[s][0].paid:return "Order Power plant first"
 return ""

func order_factory(s,p,kind=FACTORY):
 var problem=factory_error(s,kind)
 if problem!="":return problem
 var sites=foundries if kind==FOUNDRY else factories
 var site=sites[s]
 if site==null:
  site={"kind":kind,"index":yards[s].size(),"side":s,"paid":false}
  sites[s]=site
  yards[s].append(site)
 site.merge({"p":p,"progress":0.0,"worker":-1},true)
 build(s,site.index)
 return "Placed "+title(site)

func factory_status(s,kind=FACTORY):
 var tier=2 if kind==FOUNDRY else unit_stage("DRN")
 if hq_tier[s]<tier:return "HQ Tier %d"%tier
 var site=foundries[s] if kind==FOUNDRY else factories[s]
 if site==null or not site.paid:return label(split(price(kind)))
 if site.has("invoice"):return "Awaiting funds"
 if site.progress<1:return "Building %d%%"%int(site.progress*100)
 if kind==FOUNDRY and ready_site(s,site.index):
  return "2 EN → 1 MAT/s" if stock[s].z>RESERVE else "Saving 320 EN"
 return "Online" if ready_site(s,site.index) else "Needs power"

const RADAR=7
const RADAR_PRICE=350
var radar=[null,null]

func radar_tier(side):
 var site=radar[side]
 if site==null or not site.paid or site.progress<1 or site.hp<=0 or site.has("invoice"):return 0
 return site.tier

func order_radar(side,p):
 if not yards[side][0].paid:return "Order Power plant first"
 var site=radar[side]
 if site==null:
  site={"kind":RADAR,"index":yards[side].size(),"side":side,"paid":false}
  radar[side]=site
  yards[side].append(site)
 if site.paid:return "Radar already ordered"
 site.merge({"p":p,"tier":1,"progress":0.0,"worker":-1},true)
 build(side,site.index)
 return "Placed Radar"

func radar_cost(tier):
 return split(600 if tier==2 else 1200,"tech")

func upgrade_radar(side):
 var tier=radar_tier(side)
 if not tier:return "Complete the radar first"
 if tier>=3:return "Radar at maximum tier"
 if scans[side]!=null:return "Radar already upgrading"
 var cost=radar_cost(tier+1)
 if not afford(side,cost):return shortage(side,cost)
 spend(side,cost)
 scans[side]={"tier":tier+1,"left":float(RADAR_SECONDS[tier-1])}
 return "Upgrading radar to Tier %d"%(tier+1)

func lab_position(s,i):
 for j in labs[s].size():
  if labs[s][j].tech==i:return j
 return -1

func advance_research(s,dt):
 var scan=scans[s]
 if scan!=null and radar_tier(s)>0 and ready_site(s,radar[s].index):
  scan.left-=dt
  if scan.left<=.000001:
   radar[s].tier=scan.tier
   record_upgrade(s,-scan.tier)
   scans[s]=null
 if not ready_site(s,4):return
 while not labs[s].is_empty() and dt>0:
  var job=labs[s][0]
  var step=minf(dt,job.left)
  dt-=step
  job.left-=step
  if job.left>.000001:break
  labs[s].pop_front()
  finish_research(s,job.tech)

func title(yard):
 if yard.kind==FOUNDRY:return "Foundry"
 if yard.kind==FACTORY:return "Drone Factory"
 if yard.kind==RADAR:return "Radar T%d"%yard.tier

 var label="Dock" if yard.kind==6 else POSTS[yard.kind]
 if yard.kind in [0,1,3,6]:
  var n=0
  for other in yards[yard.side]:
   if other.kind==yard.kind:n+=1
   if other.index==yard.index:break
  label+=" #%d"%n
 return label

func add_site(s,kind,p):
 for yard in yards[s]:
  if yard.kind==kind and not yard.paid:
   var result=build(s,yard.index)
   if not yard.paid:return result
   yard.p=p
   return "Placed "+title(yard)
 var next=yards[s][kind].duplicate()
 next.merge({"index":yards[s].size(),"progress":0.0,"paid":false,"worker":-1},true)
 yards[s].append(next)
 var result=build(s,next.index)
 if not next.paid:
  yards[s].pop_back()
  return result
 next.p=p
 return "Placed "+title(next)

func price(i):
 if i==FOUNDRY:return 300
 if i==FACTORY:return FACTORY_PRICE
 if i==6:return 400
 if i==RADAR:return RADAR_PRICE
 return [cfg.plant_cost,cfg.barracks_cost,cfg.barracks_cost,cfg.depot_cost,cfg.armory_cost,cfg.airfield_cost][i]

const HQ=1000000 # Dedicated queue outside the dynamic yard indices.
func ready_site(s,i):
 if i==HQ:return true
 if i>=yards[s].size() or yards[s][i].progress<1:return false
 return yards[s][i].kind in [0,6] or yards[s][0].progress>=1 or online(s,0)>0

func vehicle(k):
 return cfg.units[k].troops==0

func tech_count():
 return TECH.size()

func research(s,i):
 if i<0 or i>=tech_count() or (i==NAVAL_RAIL and not maritime):return "Requires a naval map"
 if unlocked[s].has(i):return "Already equipped"
 if not ready_site(s,4):return "Complete the armory and power plant first"
 if TECH_STAGE[i]>hq_tier[s]:return "Requires HQ Tier %d"%TECH_STAGE[i]
 if lab_position(s,i)>=0:return "Already queued"
 var cost=split(PRICE[i],"tech")
 if not afford(s,cost):return shortage(s,cost)
 spend(s,cost)
 labs[s].append({"tech":i,"left":float(TECH_SECONDS[i])})
 return TECH[i]+" queued"

func finish_research(s,i):
 unlocked[s][i]=true
 record_upgrade(s,i)
 for u in army:
  if u.side!=s:continue
  apply_tech(u,i)
  for v in passengers(u):apply_tech(v,i)


func apply_tech(u,i):
 match i:
  1:
   if not u.tank and u.k!="SNP":u.sight+=4
  PULSE:
   if u.k=="RIF":equip(u,"pulse")
  MINIGUN:
   if u.k=="MG":equip(u,"minigun")
  GAUSS:
   if u.k=="HVI":equip(u,"gauss")
  SHIELD:
   if u.tank and not u.air:equip(u,"shield")
  NAVAL_RAIL:
   if u.k=="CRS":equip(u,"rail")
  RAIL:
   if u.k=="HT":equip(u,"rail")
  SEEKING:
   if u.k=="AT":u.guided=true
  HUNTER_PULSE:
   if u.k=="HKD":
    u.pulse=true
    u.stats=u.stats.duplicate()
    u.stats.damage=13
  UGV_LASER,AH_LASER:
   if u.k==("UGV" if i==UGV_LASER else "AH"):
    u.laser=true
    if u.k=="UGV":
     u.stats=u.stats.duplicate()
     u.stats.damage=5
     u.stats.reload=.15
  MICROWAVE:
   if u.k=="FLK":equip(u,"microwave")

func equip(u,key):
 if u[key]:return
 u[key]=true
 if key=="pulse":
  u.stats=u.stats.duplicate()
  u.stats.merge({"damage":7.2,"range":50},true)
 elif key=="gauss":
  u.stats=u.stats.duplicate()
  u.stats.merge({"speed":cfg.units.HVI.speed*1.35,"damage":19,"range":68},true)
 elif key=="minigun":
  u.stats=u.stats.duplicate()
  u.stats.range=90
  u.stats.damage=.98
  u.deployed=false
  u.pack=0
  u.stats.reload=.05
  u.merge({"spin":0.0,"angle":0.0,"trigger":false})
 elif key=="shield":u.charge=SHIELD_HP
 elif key=="rail" and u.k=="CRS":
  u.stats=u.stats.duplicate()
  u.stats.merge({"damage":76,"range":460,"reload":8.0},true)
 elif key=="microwave":
  # The emitter trades the flak gun's burst damage for an instant beam, so
  # the truck keeps its own reach and reloads between short bursts.
  u.stats=u.stats.duplicate()
  u.stats.merge({"title":"Microwave truck","damage":8.5,"range":165,"reload":2.2},true)
 else:
  u.stats=u.stats.duplicate()
  u.stats.merge({"range":205,"damage":68,"reload":5.5},true)

func damage_scale(u):
 return .85 if unlocked[u.side].has(4 if u.tank else 0) else 1.0

# Reservations share one purchase list. They occupy the footprint but have
# no builder, hit box or production until the whole invoice clears.
var plans=[[],[]]
func purchase(site,cost):
 site.erase("invoice")
 var side=site.side
 if afford(side,cost):
  spend(side,cost)
  return
 site.invoice=cost
 plans[side].append(site)

func fund_plans(side):
 for site in plans[side].duplicate():
  if not afford(side,site.invoice):continue
  spend(side,site.invoice)
  site.erase("invoice")
  plans[side].erase(site)

func build(s,i):
 var b=yards[s][i]
 if b.paid:return "Already commissioned"
 if b.kind not in [0,6] and not yards[s][0].paid:return "Order Power plant first"
 if i==2 and not yards[s][1].paid:return "Order Barracks first"
 var price=price(b.kind)
 var cost=split(price)
 purchase(b,cost)
 b.merge({"id":-100000-2*i-s,"i":11,"k":"Construction","tank":false,"seen":false,"hp":180.0},true)
 b.paid=true
 return title(b)+" ordered" if b.kind in [6,RADAR,FACTORY,FOUNDRY] else POSTS[b.kind]+" ordered"

func available(u,s):
 return u.side==s and u.k=="ENG" and not u.retreat and u.target==null and u.hp>=24 and u.morale>=12

func assign(s):
 for b in yards[s]:
  if not b.paid or b.has("invoice") or b.progress>=1:continue
  var chosen=null
  for u in army:
   if not available(u,s) or (u.has("build_site") and not is_same(u.build_site,b)):continue
   if maritime and u.p.x*b.p.x<0:continue
   if u.id==b.worker:
    chosen=u
    break
   if yards[s].any(func(o):return o.worker==u.id):continue
   if chosen==null or u.p.distance_to(b.p)<chosen.p.distance_to(b.p):chosen=u
  b.worker=chosen.id if chosen!=null else -1

func work(u,dt):
 if not available(u,u.side):return null
 for b in yards[u.side]:
  if b.has("invoice") or b.worker!=u.id:continue
  if u.p.distance_to(b.p)<1.4:
   b.progress=min(1.0,b.progress+dt/cfg.build_seconds)
   if b.progress>=1:b.worker=-1
  return b
 return null

func lane_for(s,k):
 var weights=[0,0,0]
 for u in army:
  if u.side==s:weights[u.lane]+=4 if u.k==k else 1
 for q in queues[s]:weights[q.lane]+=4 if q.k==k else 1
 return weights.find(weights.min())

# Scale by the match ceiling. Casualties elsewhere do not revoke existing slots.
func unit_limit(k):
 var rate=cfg.units[k].get("limit_per_1000",0)
 return maxi(1,floori(rate*cfg.population/1000.0)) if rate>0 else 0

func committed(s,k):
 var total=0
 for u in army:
  if u.side!=s or u.hp<=0:continue
  if u.k==k:total+=1
  for v in passengers(u):
   if v.k==k:total+=1
 for q in queues[s]:
  if q.k==k:total+=1
 return total

func at_limit(s,k):
 var limit=unit_limit(k)
 return limit>0 and committed(s,k)>=limit

func recruit(s,k,lane=-1,automatic=false,site=-1):
 if k in autonomous:
  if hq_tier[s]<unit_stage(k):return "Requires HQ Tier 3"
  if online(s,FACTORY)==0:return "Complete the Drone Factory and power first"
 var kind=FACTORY if k in autonomous else 6 if k in FLEET else AIRFIELD if k in ["AH","TH","JET"] else 3 if vehicle(k) else 1
 if kind==6 and online(s,6)==0:return "Dock required"
 if kind==AIRFIELD and not ready_site(s,AIRFIELD):return "Complete the airfield and power first"
 if site==HQ and k!="ENG":return "Engineers only"
 if site>=0 and site!=HQ and (site>=yards[s].size() or yards[s][site].kind!=kind or not ready_site(s,site)):return "Choose a compatible powered building"
 if kind==3 and online(s,3)==0:return "Complete the vehicle depot and power first"
 if at_limit(s,k):
  var cap=unit_limit(k)
  return "%s limit %d/%d including queued units"%[k,cap,cap]
 var tier=unit_stage(k)
 if tier>hq_tier[s]:return "Requires HQ Tier %d"%tier
 var spec=cfg.units[k]
 var cost=unit_cost(k)
 if pop(s)+spec.pop>cfg.population:return "Population limit"
 if lane<0:lane=lane_for(s,k)
 var flexible=site<0
 if flexible:
  site=kind
  var best=INF
  for yard in yards[s]:
   if yard.kind!=kind or not ready_site(s,yard.index):continue
   var wait=0.0
   for item in queues[s]:
    if item.site==yard.index:wait+=item.left
   if wait<best:
    site=yard.index
    best=wait
 var q={"flexible":flexible,"spent":Vector3.ZERO,"cost":cost,"stalled":false,"site":site,"k":k,"lane":lane,"left":spec.seconds,"auto":automatic}
 var pos=queues[s].size()
 if not automatic:
  var active=assignments(s)
  for i in queues[s].size():
   if queues[s][i].site==site and active[i]<0 and queues[s][i].auto:
    pos=i
    break
 next_ticket+=1
 q.ticket=next_ticket
 queues[s].insert(pos,q)
 return k+" queued for "+"ABC"[lane]

func cancel(s,site=-1):
 var index=queues[s].size()-1
 while index>=0 and site>=0 and queues[s][index].site!=site:index-=1
 if index<0:return "Queue empty"
 var q=queues[s].pop_at(index)
 stock[s]+=q.spent
 if q.auto and q.k in FLEET:auto_fleet[s]=false
 elif q.auto:auto_train[s]=false
 return q.k+" refunded"

# Each active order occupies one appropriate production building.
func assignments(s):
 var occupied={}
 var result=[]
 for q in queues[s]:
  var active=ready_site(s,q.site) and not occupied.has(q.site)
  result.append(q.site if active else -1)
  occupied[q.site]=true
 return result

func saving(s):
 return hq_tier[s]>=2 and auto_train[s] and vehicle_turn[s]==0 and yards[s][3].paid and not queues[s].any(func(q):return vehicle(q.k)) and not army.any(func(u):return u.side==s and u.tank)

# Weight squads rather than soldiers. Include queued and embarked units.
# Only automatic barracks orders participate in the replacement interval.
const MIX={"RIF":20,"HVI":17,"MG":15,"AT":13,"MED":13,"ENG":12,"MTR":6,"SNP":4,"DRN":4}
var last_rifle=[-5,-5]

func rifle_due(s,count):
 if count.RIF+count.HVI<2:return true
 var infantry=0
 for k in MIX:infantry+=count[k]
 return turn[s]-last_rifle[s]>=5 and count.RIF*5<infantry+1

func infantry_choice(s,count):
 var remaining=cfg.population-pop(s)
 var best=""
 var score=INF
 for k in MIX:
  if unit_stage(k)>hq_tier[s]:continue
  if k=="RIF" and not rifle_due(s,count):continue
  if cfg.units[k].pop>remaining or at_limit(s,k) or not afford(s,unit_cost(k)+split(100)):continue
  var weight=(count[k]+.5)/float(MIX[k])
  if k=="ENG" and count.ENG<2:weight=-4
  elif k=="RIF" and count.RIF+count.HVI<2:weight=-3
  elif k=="MED" and count.MED<2:weight=-2
  elif k=="MG" and count.MG<1:weight=-1
  if weight<score:
   best=k
   score=weight
 return best

# Observe real queue pressure. A long single job or an unfunded order
# cannot justify another factory. Auto recruitment refills one slot at a time.
var pressure=[{},{}]
func expand(s,battle):
 if battle==null or not auto_build[s] or elapsed<60 or saving(s) or pop(s)>=cfg.population:
  pressure[s].clear()
  return
 var reserve=unit_cost("ENG")
 for q in queues[s]:reserve+=q.cost-q.spent
 for kind in [1,3]:
  var factory=yards[s][kind]
  var jobs=queues[s].filter(func(q):return q.site==kind)
  if not ready_site(s,kind) or yards[s].any(func(a):return a.kind==kind and a.paid and a.index!=kind) or jobs.is_empty() or jobs.any(func(q):return q.stalled) or not afford(s,reserve+split(price(kind))):
   pressure[s].erase(kind)
   continue
  var backlog=jobs.size()>1
  if not backlog and not (auto_train[s] and jobs[0].auto):
   pressure[s].erase(kind)
   continue
  if not pressure[s].has(kind) or pressure[s][kind].backlog!=backlog:
   pressure[s][kind]={"since":elapsed,"first":jobs[0],"backlog":backlog}
  var sample=pressure[s][kind]
  if elapsed-sample.since<(8 if backlog else 30):continue
  if not backlog and is_same(sample.first,jobs[0]):continue
  var pad={"kind":kind,"p":factory.p+Vector2(0,22)}
  if battle.auto_pad(s,pad):
   add_site(s,kind,pad.p)
   pressure[s].erase(kind)
   break

# Only fielded forces count. A contested map must not permanently lock a team out.
func field_strength(s):
 var n=0
 for u in army:
  if u.side==s and u.hp>0 and u.k not in ["ENG","MED"] and u.k not in FLEET:n+=1
 return n

func expansion_ready(s,force):
 var tier=hq_tier[s]
 if tier>=3:return false
 var age=elapsed-tier_since[s]
 if age<(90 if tier==1 else 150):return false
 var recovery=age>=(240 if tier==1 else 360)
 if force<(3 if recovery else 6 if tier==1 else 10):return false
 var held=0
 for p in sectors:
  if p.owner==s and not p.busy:held+=1
 if not recovery and held<tier:return false
 if auto_train[s] and queues[s].any(func(q):return q.stalled):return false
 return afford(s,unit_cost("RIF")+HQ_COST[tier-1]*.25)

func plan(s,battle=null):
 var force=field_strength(s)
 var opening=auto_train[s] and (elapsed<60 or (force<6 and elapsed<180))
 if auto_hq[s] and hq_work[s]==null and expansion_ready(s,force):
  if hq_tier[s]==1 and online(s)>0 and army.any(func(u):return u.side==s and u.k=="ENG" and u.hp>0):
   upgrade_hq(s)
  elif hq_tier[s]==2 and online(s,3)>0 and ready_site(s,4):
   upgrade_hq(s)
 if auto_build[s]:
  # An empty start needs a builder before optional sites can be constructed.
  var builder_reserve=Vector3.ZERO
  if auto_train[s] and not army.any(func(u):return u.side==s and u.k=="ENG" and u.hp>0):
   builder_reserve=unit_cost("ENG")
  for i in [0,1,3,RADAR,4,FACTORY,FOUNDRY,AIRFIELD]:
   if opening and i not in [0,1] and hq_tier[s]==1:break
   if i in [FACTORY,FOUNDRY]:
    if i==FOUNDRY and (saving(s) or stock[s].z<RESERVE+price(i)*.17+80):continue
    if battle==null or factory_error(s,i)!="" or not online(s,0) or not afford(s,split(price(i))+unit_cost("ENG")):continue
    var location={"kind":i,"p":battle.bases[s].p+Vector2((1-2*s)*32,4)}
    if not battle.auto_pad(s,location):continue
    order_factory(s,location.p,i)
    break
   if i==RADAR:
    if battle==null or (radar[s]!=null and radar[s].paid) or saving(s) or not online(s) or not afford(s,split(RADAR_PRICE)+unit_cost("ENG")):continue
    var pad={"kind":RADAR,"p":battle.bases[s].p+Vector2((1-2*s)*30,-20)}
    if not battle.auto_pad(s,pad):continue
    order_radar(s,pad.p)
    break
   if yards[s][i].paid:continue
   if i==AIRFIELD and (saving(s) or (auto_research[s] and unlocked[s].is_empty())):break
   if i==4 and saving(s) and not afford(s,split(price(i))+unit_cost("LT")):break
   if i<2 or (online(s)>0 and afford(s,split(price(i))+builder_reserve)):
    if battle==null or battle.auto_pad(s,yards[s][i]):build(s,i)
   break
 assign(s)
 if auto_research[s] and labs[s].is_empty() and ready_site(s,4) and not opening and not saving(s):
  for i in tech_count():
   if i==NAVAL_RAIL and not maritime:continue
   if unlocked[s].has(i) or TECH_STAGE[i]>hq_tier[s]:continue
   if afford(s,split(PRICE[i],"tech")+unit_cost("RIF")):research(s,i)
   break
 if not auto_train[s]:
  expand(s,battle)
  return
 var count={}
 for code in TYPES+FLEET+autonomous:count[code]=0
 for u in army:
  if u.side==s and u.hp>0:
   count[u.k]+=1
   for v in passengers(u):count[v.k]+=1
 var pending=0
 var armour=0
 for q in queues[s]:
  count[q.k]+=1
  if q.site in [HQ,AIRFIELD] or q.k in FLEET or q.k in autonomous:continue
  if vehicle(q.k):armour+=1
  else:pending+=1
 if online(s,FACTORY) and not queues[s].any(func(q):return q.k in autonomous):
  var choice=""
  for code in autonomous:
   if at_limit(s,code) or not afford(s,unit_cost(code)+unit_cost("ENG")):continue
   if pop(s)+cfg.units[code].pop>cfg.population:continue
   if choice=="" or count[code]<count[choice]:choice=code
  if choice!="":recruit(s,choice,-1,true,factories[s].index)
 # Leave the next armory affordable after the first tank. Without this
 # a depot can spend every incoming shipment on another vehicle.
 var reserve_armory=auto_build[s] and auto_hq[s] and hq_tier[s]==2 and vehicle_turn[s]>0 and not yards[s][4].paid
 if not reserve_armory and auto_fleet[s] and online(s,6) and not queues[s].any(func(q):return q.k in FLEET):
  for ship in ["GUN","DDG","CRS"]:
   if count[ship]>0 or unit_stage(ship)>hq_tier[s]:continue
   if afford(s,unit_cost(ship)+unit_cost("ENG")):recruit(s,ship,1,true)
   break
 # Respond only to reported air threats. Keep the depot free otherwise.
 if battle!=null and armour<online(s,3) and battle.response.counter(battle,s,{"air":"FLK"})=="FLK":
  var lane=battle.closest_lane(battle.response.requests[s].p.y)
  if recruit(s,"FLK",lane,true).contains("queued"):
   battle.response.record_training(battle,s)
   armour+=1
 while hq_tier[s]>=2 and not reserve_armory and armour<online(s,3) and count.ENG>0 and count.RIF+count.HVI>=2:
  var types=["LT","IFV","ART","HT","RKT"]
  # Skip saturated types even when several depots order in the same tick.
  var k=types[vehicle_turn[s]%types.size()]
  var skipped=0
  while (at_limit(s,k) or unit_stage(k)>hq_tier[s]) and skipped<types.size():
   skipped+=1
   vehicle_turn[s]+=1
   k=types[vehicle_turn[s]%types.size()]
  if skipped==types.size():break
  var counter=battle.response.counter(battle,s,{"armour":"LT","MG":"IFV","MTR":"ART"}) if battle!=null else ""
  if counter!="":
   var task=battle.response.requests[s]
   if recruit(s,counter,battle.closest_lane(task.p.y),true).contains("queued"):
    battle.response.record_training(battle,s)
    vehicle_turn[s]+=1
    armour+=1
    continue
  if afford(s,unit_cost(k)+split(100)) and pop(s)+cfg.units[k].pop<=cfg.population:
   recruit(s,k,-1,true)
   vehicle_turn[s]+=1
   armour+=1
  else:break
 if hq_tier[s]>=2 and ready_site(s,AIRFIELD) and count.ENG>0 and count.RIF+count.HVI>=2 and not queues[s].any(func(q):return q.site==AIRFIELD):
  var air_type="JET" if count.AH>count.JET else "AH"
  var counter=battle.response.counter(battle,s,{"air":"JET"}) if battle!=null else ""
  if counter!="" and recruit(s,counter,battle.closest_lane(battle.response.requests[s].p.y),true,AIRFIELD).contains("queued"):
   battle.response.record_training(battle,s)
  elif afford(s,unit_cost(air_type)+split(100)):recruit(s,air_type,-1,true,AIRFIELD)
 while pending<online(s):
  if not opening and count.ENG>0 and count.RIF+count.HVI>=2:
   if saving(s) and pop(s)+cfg.units.LT.pop<=cfg.population:break
   if hq_tier[s]>=2 and auto_build[s] and not yards[s][4].paid and yards[s][3].paid:break

  var task=null
  if battle!=null and count.ENG>=2 and count.RIF+count.HVI>=2:
   task=battle.response.training(battle,s)
   if task!=null and task.k=="RIF" and not rifle_due(s,count):task=null
  var k=task.k if task!=null else infantry_choice(s,count)
  if k=="":break
  var lane=battle.closest_lane(task.p.y) if task!=null else -1
  if lane<0 and s==1 and battle!=null and not battle.ocean and k in ["RIF","HVI","AT","MG"] and sectors.size()>=3:
   var loads=[0,0,0]
   for u in army:
    if u.side==s:loads[u.lane]+=1
   for order in queues[s]:loads[order.lane]+=1
   for j in 3:
    if sectors[j].owner!=s:loads[j]-=3 if sectors[j].owner<0 else 1
   lane=loads.find(loads.min())
  if not recruit(s,k,lane,true).contains("queued"):break
  if task!=null:battle.response.record_training(battle,s)
  if k=="RIF":last_rifle[s]=turn[s]
  count[k]+=1
  pending+=1
  turn[s]+=1
 expand(s,battle)

# Scale this tick's work to the scarcest material. Use cumulative targets
# to avoid rounding drift and share a shortage across parallel factories.
func pay_training(s,active,dt):
 var demand=Vector3.ZERO
 for i in active.size():
  if active[i]<0:continue
  var q=queues[s][i]
  q.advance=q.left if s==0 and instant_train else minf(dt,q.left)
  q.due=(q.cost-q.spent)*(q.advance/q.left)
  demand+=q.due
 var ratios=Vector3.ONE
 for j in 3:
  if demand[j]>0 and not (s==0 and infinite):ratios[j]=minf(1,stock[s][j]/demand[j])
 for i in active.size():
  if active[i]<0:continue
  var q=queues[s][i]
  var fraction=1.0
  for j in 3:
   if q.due[j]>0:fraction=minf(fraction,ratios[j])
  q.stalled=fraction<.99999
  var debit=q.due*fraction
  if s==0 and infinite:debit=Vector3.ZERO
  q.spent+=debit
  stock[s]=(stock[s]-debit).max(Vector3.ZERO)
  q.left=maxf(0,q.left-q.advance*fraction)

# Move only unstarted general orders. A click on a particular factory
# promises the player that the unit will deploy at that location.
func fill_idle_sites(s):
 var occupied={}
 for q in queues[s]:occupied[q.site]=true
 var seen={}
 for q in queues[s]:
  if seen.has(q.site) and q.get("flexible",false) and q.spent==Vector3.ZERO:
   for yard in yards[s]:
    if yard.kind==yards[s][q.site].kind and not occupied.has(yard.index) and ready_site(s,yard.index):
     q.site=yard.index
     occupied[q.site]=true
     break
  seen[q.site]=true

func update(battle,dt):
 elapsed+=dt
 review-=dt
 for s in 2:
  stock[s]+=income(s)*dt
  advance_research(s,dt)
  fund_plans(s)
  if s==0 and instant_build:
   for yard in yards[s]:
    if yard.paid and not yard.has("invoice") and yard.progress<1:
     yard.worker=-1
     yard.progress=1.0
  var queue=queues[s]
  if review<=0 and queue.size()>1:fill_idle_sites(s)
  var active=assignments(s)
  pay_training(s,active,dt)
  advance_hq(s,dt)
  smelt(s,dt)
  for i in range(queue.size()-1,-1,-1):
   if active[i]<0:continue
   var q=queue[i]
   if q.left>.000001:continue
   queue.remove_at(i)
   var slot=0 if q.k in FLEET or q.k in autonomous else {"RIF":produced[s]%2,"MG":2,"ENG":3,"LT":4,"HT":4,"SNP":1,"MTR":2,"AT":3,"ART":2,"HVI":0,"RKT":2,"MED":3,"4WD":4,"FLK":4,"IFV":4,"AH":4,"TH":4,"JET":4,"DRN":2}[q.k]
   var u=battle.spawn(s,q.lane,q.k,slot,q.site) if q.k in FLEET else battle.spawn(s,q.lane,q.k,slot)
   if q.k in FLEET:u.patrol=q.auto
   elif q.site==HQ:u.p=battle.exit_position(u,battle.bases[s].p+Vector2((1-2*s)*12,0))
   elif q.k in autonomous:
    var origin=yards[s][q.site].p
    u.home=origin
    u.p=origin if u.air else battle.exit_position(u,origin+Vector2((1-2*s)*10,0))
    u.goal=u.p
   elif u.air:
    u.p=yards[s][AIRFIELD].p+Vector2(0,-10)
    if u.k=="JET":
     u.p=yards[s][AIRFIELD].p+Vector2(0,-9)*model_scale(AIRFIELD)
     u.altitude=1.36
     u.velocity=Vector2.ZERO
     u.departing=true
     u.retreat=true
     u.service_at=battle.clock
    if u.k=="TH":u.target=u.p+Vector2(11*(1-2*s),0)
   else:u.p=battle.exit_position(u,yards[s][active[i]].p+Vector2((1-2*s)*(11 if vehicle(q.k) else 9),0))
   if q.has("response_task") and battle.response.enabled[s] and battle.response.adaptive[s] and q.k in battle.response.MOBILE:
    var task=battle.response.requests[s]
    if task.get("index",-1)==q.response_task.index and task.k==q.response_task.k and (not battle.ocean or task.p.x*u.p.x>0):battle.response.assign(battle,u,task)
   produced[s]+=1
  if review<=0:plan(s,battle)
 if review<=0:review=1
