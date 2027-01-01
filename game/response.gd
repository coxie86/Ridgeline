extends RefCounted

# Strategic decisions consume the same last-known reports shown on the map.
const MOBILE=["RIF","HVI","MG","AT","LT","HT","IFV","FLK"]
var fronts=preload("res://fronts.gd").new()
var enabled=[true,true]
var adaptive=[true,true]
var requests=[{},{}]
var next_review=3.0
var history=[]
var last_notice={}

func note(b,s,key,msg):
 if s or b.clock<last_notice.get(key,0):return
 last_notice[key]=b.clock+20
 history.push_front({"time":b.clock,"text":msg})
 if history.size()>6:history.pop_back()

func available(u):
 return u.k in MOBILE and u.hp>=60 and u.morale>=50 and u.sup<25 and u.incoming<=0 and not u.retreat and not u.forced_return and not u.hold and not u.pursuit and u.target==null and u.mark==null and not u.has("mission") and not u.has("manual_until") and not u.has("ferry") and not u.has("aboard")

func clear(u):
 u.erase("operation")
 u.erase("reserve_at")
 u.erase("relief")
 u.erase("guard_site")

func tick(b):
 if b.clock<next_review:return
 next_review=b.clock+3
 for side in 2:review(b,side)

func need(row):
 if row.hostiles[2]>0 and row.own[2]<row.hostiles[2]*12:return "AT"
 if row.hostiles[1]+row.hostiles[3]>0 and row.own[1]<(row.hostiles[1]+row.hostiles[3])*15:return "AT"
 if row.lost>=5 and row.units>=2:return "MED"
 if row.enemy[5]>25 and row.enemy[3]>8:return "MTR"
 if row.hostiles[0]>=1.5:return "MG"
 return "RIF"

func suitability(u,k,row):
 if k=="AT":
  if row.hostiles[2]>0:return 1.5 if u.k=="FLK" else 1.0 if u.k=="AT" else 0.0
  return {"AT":1.0,"HT":1.15,"LT":.85,"HVI":.45 if u.gauss else 0.0}.get(u.k,0.0)
 return {"MG":1.1,"HVI":1.0,"RIF":.9,"IFV":1.1,"LT":.75,"HT":.7}.get(u.k,0.0)

func review(b,s):
 var rows=b.intel.views[s]
 requests[s]={}
 if rows.is_empty():return
 var sites=b.points+b.supply.depots+b.bases
 fronts.trace(b,s)
 var tasks=[]
 var danger={}
 for i in rows.size():
  var r=rows[i]
  var site=sites[i]
  var base=site.has("side")
  var owned=site.side==s if base else site.owner==s
  if base and not owned:continue
  var priority=b.priorities.get(r.p,1) if s==0 else 1
  var level=b.intel.pressure(r)
  var urgent=priority>=3 and not owned
  var relay=owned and fronts.critical[s].has(i)
  if level in [1,2]:danger[i]=true
  # Distant skirmishes are not a reason to strip the capture force.
  var capturing=not base and (site.busy or site.cap*(1-2*s)>0)
  if not urgent and not (relay and (site.get("busy",false) or level==3)) and (level not in [1,2] or (not owned and not capturing)):continue
  if priority==0 and not owned:continue
  var k=need(r)
  # Naval objectives require ships, never dispatch ground squads into water.
  if b.ocean and b.ash.water(r.p):continue
  tasks.append({"index":i,"p":r.p,"k":k,"priority":priority,"score":(100 if base else 0)+priority*10+(12 if relay else 0)+(4 if owned else 0)+(3-level),"reason":"priority" if urgent and level not in [1,2] else "air" if r.hostiles[2]>0 else "armour" if k=="AT" else "pressure"})
 tasks.sort_custom(func(a,c):return a.score>c.score)
 var pool=[]
 var guards={}
 var active={}
 var total=0
 for u in b.army:
  if u.side!=s or u.k not in MOBILE:continue
  u.erase("guard_site")
  if u.has("relief"):
   var job=u.relief
   var quiet=not tasks.any(func(t):return t.index==job.index)
   if not quiet:job.last_needed=b.clock
   if not enabled[s] or b.clock-job.last_needed>=12 or u.retreat or u.hp<=0 or b.clock>=job.until or u.target!=null or u.has("ferry"):
    u.erase("relief")
   else:
    active[job.index]=active.get(job.index,0)+1
    continue
  if fronts.mode[s]==2 and fronts.manual[s].has(u.team):u.erase("operation")
  if not available(u) or u.has("operation"):continue
  var index=b.intel.nearest(rows,u.p)
  var source=sites[index]
  total+=1
  var defend=not tasks.is_empty() or fronts.critical[s].has(index) or (source.get("owner",-1)==s and not b.ocean and b.clock>=45 and rows[index].units>=2)
  if enabled[s] and defend and (source.get("owner",-1)==s or source.get("side",-1)==s) and u.k in ["RIF","HVI","AT","MG"] and u.p.distance_to(source.p)<22 and not guards.has(index):
   guards[index]=u.id
   u.guard_site=source.p
   continue
  if danger.has(index) or b.clock<u.get("reassign_at",0) or u.wall>=0 or u.dig>=0:continue
  pool.append(u)
 fronts.stage(b,s,pool)
 var committed_count=0
 for count in active.values():committed_count+=count
 var budget=mini(3,ceili((total+committed_count)*.25)-committed_count)
 for task in tasks:
  var row=rows[task.index]
  var limit=2 if task.priority>=3 or row.hostiles.max()>=2 else 1
  var committed=active.get(task.index,0)
  # Count actual routes once. A passing rifle cannot cover an anti-air request.
  for u in b.army:
   if u.side!=s or not u.moving or u.retreat or u.has("relief") or u.k not in MOBILE:continue
   var dest=u.target if u.target!=null else u.goal
   if dest.distance_to(task.p)<12 and u.p.distance_to(task.p)>12 and suitability(u,task.k,row)>0:committed+=1
  if committed>=limit:continue
  var chosen=null
  var best=INF
  if enabled[s] and budget>0:
   for u in pool:
    var distance=u.p.distance_to(task.p)
    if u.stats.speed<=0 or distance<18 or (b.ocean and u.p.x*task.p.x<0):continue
    var fit=suitability(u,task.k,row)
    if fit<=0:continue
    var eta=distance/u.stats.speed
    if eta>150:continue
    var cost=(eta+(3 if u.deployed else 0))/fit*((.18 if task.priority>=3 else .95) if u.has("reserve_at") else 1.0)
    if cost<best:
     chosen=u
     best=cost
  if chosen!=null:
   pool.erase(chosen)
   budget-=1
   if chosen.has("reserve_at"):fronts.staged[s]-=1
   fronts.committed[s]+=1
   assign(b,chosen,task)
   committed+=1
  elif enabled[s] and committed==0:
   note(b,s,"short"+str(task.index),row.label+" • no free counterforce")
  if adaptive[s] and requests[s].is_empty() and (committed<limit or task.k in ["MED","MTR"]):
   requests[s]=task

 fronts.coordinate(b,s,pool)

func assign(b,u,task):
 u.erase("reserve_at")
 var duration=30+1.5*u.p.distance_to(task.p)/u.stats.speed
 u.relief={"index":task.index,"p":task.p,"last_needed":b.clock,"until":b.clock+duration}
 u.reassign_at=b.clock+duration+20
 u.commit_until=0.0
 note(b,u.side,"send"+str(u.id),"%s → %s • %s"%[u.k,b.intel.views[u.side][task.index].label,task.reason])

var next_train=[0.0,0.0]
func training(b,s):
 var task=requests[s]
 if task.is_empty():return null
 return task if counter(b,s,{task.k:task.k})!="" else null

# Bias an available production slot. Leave the normal rotation intact
# between responses, and never enqueue duplicates or jump a manual queue.
func counter(b,s,choices):
 var task=requests[s]
 if not adaptive[s] or task.is_empty() or b.clock<next_train[s]:return ""
 var k=choices.get(task.reason,choices.get(task.k,""))
 if k=="":return ""
 var e=b.supply
 if e.unit_stage(k)>e.hq_tier[s] or e.at_limit(s,k) or e.queues[s].any(func(q):return q.k==k):return ""
 if e.pop(s)+b.cfg.units[k].pop>b.cfg.population or not e.afford(s,e.unit_cost(k)+e.split(100)):return ""
 return k

func record_training(b,s):
 var q=b.supply.queues[s].back()
 q.response_task=requests[s]
 next_train[s]=b.clock+25
 note(b,s,"train","Training %s • %s"%[q.k,q.response_task.reason])

# Both armies share the planner but spend from separate stocks. Blue support
# is independent of automatic platoon assignments and recruitment.
const SUPPORT_FLOORS=[Vector3.ZERO,Vector3(40,45,25),Vector3.ONE*100,Vector3.ONE*250,Vector3.ONE*500]
var floor_index=1
var auto_strikes=true
var auto_reserves=true
var targeting=-1
var next_support=45.0

func support(b):
 if b.victor>=0 or b.clock<next_support:return
 next_support=b.clock+6
 if enabled[1]:plan_support(b,1,true,true)
 if auto_reserves or (auto_strikes and targeting<0):
  plan_support(b,0,auto_reserves,auto_strikes and targeting<0)

func plan_support(b,s,reinforce,strike):
 var reserve=SUPPORT_FLOORS[1 if s else floor_index]
 if s==0 and targeting>=0:reserve+=b.strikes.SPECS[targeting].cost
 for q in b.supply.queues[s]:reserve+=q.cost-q.spent
 var task=requests[s]
 var ready=b.cpu_reserves_ready if s else b.reserves_ready
 if reinforce and b.clock>=ready and not b.intel.views[s].is_empty():
  if task.is_empty():
   var sites=b.points+b.supply.depots+b.bases
   var priority=0.0
   for i in sites.size():
    var site=sites[i]
    if site.get("owner",site.get("side",-1))!=s and not site.get("busy",false):continue
    var row=b.intel.views[s][i]
    if row.seen==0 or row.opposition<=row.balance*.85:continue
    var score=row.opposition-row.balance*.85+(100 if site.has("side") else 0)
    if score>priority:
     priority=score
     task={"index":i,"k":need(row),"p":site.p,"reason":"pressure"}
  if not task.is_empty() and (not b.ocean or task.p.x*b.bases[s].p.x>0):
   var choice={"AT":2,"MED":3,"MTR":0,"MG":0}.get(task.k,1)
   if choice==0 and b.supply.hq_tier[s]<3:choice=1
   if b.reserve_error(choice,s)=="" and b.supply.afford(s,b.reserve_price(choice,s).cost+reserve):
    var group=b.call_reserves(choice,b.closest_lane(task.p.y),s)
    if group is Array:
     for u in group:
      if u.k in MOBILE:assign(b,u,task)
     note(b,s,"auto_reserves","Called "+b.RESERVES[choice].name)
     if b.diagnostics:b.diagnostics.event(b,"cpu_reserves" if s else "auto_reserves",{"side":s,"package":choice,"site":task.index})
 if not strike:return
 var ops=b.cpu_strikes if s else b.strikes
 if b.clock<ops.shared_ready or b.supply.hq_tier[s]<2:return
 # Bucket fresh contacts once. Never use hidden positions or old sightings
 # for targeting. Reject a footprint that would hit our own ground troops.
 var groups={}
 var friendly=[]
 for u in b.army+b.posts:
  if u.hp<=0 or u.get("air",false) or u.has("invoice"):continue
  if u.side==s:
   friendly.append(u.p)
   continue
  if not u.seen or u.get("cloaked",false) or u.has("i") and u.i not in [1,3,4,10]:continue
  var cell=Vector2i((u.p/28).round())
  if not groups.has(cell):groups[cell]=[]
  groups[cell].append(u)
 var best=0
 var plan=null
 for group in groups.values():
  if group.size()<2:continue
  var centre=Vector2.ZERO
  var hard=0
  for u in group:
   centre+=u.p
   if u.tank or u.has("i") or u.k in ["MTR","MG"]:hard+=1
  var score=group.size()+hard
  if score<3 or score<=best:continue
  centre/=group.size()
  var axis=Vector2.LEFT
  var spread=0.0
  for u in group:
   if centre.distance_to(u.p)>spread:
    spread=centre.distance_to(u.p)
    axis=centre.direction_to(u.p)
  var choices=[ops.AIR,ops.BARRAGE]
  if spread<9 and hard:choices.push_front(ops.LASER)
  if spread>9 and group.size()>=4:choices.reverse()
  # Precision support can cover a contested point beside friendly troops.
  var mobile=group.filter(func(u):return not u.has("i") and not u.has("naval") and not u.has("aboard"))
  if mobile.size()>=2:
   if mobile.size()>=4 and mobile.any(func(u):return u.tank) and mobile.any(func(u):return not u.tank):choices.push_front(ops.GUNSHIP)
   else:choices.append(ops.GUNSHIP)
  for i in choices:
   if not b.supply.afford(s,ops.SPECS[i].cost+reserve) or ops.problem(b,i,centre)!="":continue
   var radius=[10,37,27,0][i]
   if friendly.any(func(p):return p.distance_to(centre)<radius):continue
   plan={"kind":i,"p":centre,"dir":axis}
   best=score
   break
 if plan!=null and ops.request(b,plan.kind,plan.p,plan.dir)=="":
  note(b,s,"auto_strike","Called "+ops.SPECS[plan.kind].title)
  if b.diagnostics:b.diagnostics.event(b,"cpu_strike" if s else "auto_strike",{"side":s,"kind":plan.kind,"x":plan.p.x,"z":plan.p.y})
