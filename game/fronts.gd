extends RefCounted

const MODES=["Auto","Percent","Manual"]
var mode=[0,0]
var percent=[15,15]
var manual=[{},{}]
var quota=[0,0]
var staged=[0,0]
var committed=[0,0]
var fronts=[[],[]]
var critical=[{},{}]
var attack=[{},{}]
var next_attack=[45.0,45.0]

# Trace the supply graph with one relay removed. Only territory, never hidden
# unit positions, enters the assessment of how many sectors a cut isolates.
func downstream(b,s,skip):
 var net=b.lines
 var root=net.sites.size()-2+s
 var reached={root:true}
 var queue=[root]
 var cursor=0
 while cursor<queue.size():
  var i=queue[cursor]
  cursor+=1
  for j in net.neighbours[i]:
   if j==skip or reached.has(j) or net.levels[s][j]!=0:continue
   reached[j]=true
   queue.append(j)
 return net.levels[s].count(0)-reached.size()-1

func trace(b,s):
 var net=b.lines
 var border={}
 critical[s].clear()
 fronts[s].clear()
 for i in net.sites.size()-2:
  var site=net.sites[i]
  var owner=site.owner
  if owner>=0 and net.levels[owner][i]==0:
   var cut=downstream(b,owner,i)
   if cut>0:critical[s][i]=cut
  if net.levels[s][i]==0:continue
  if net.neighbours[i].any(func(j):return net.levels[s][j]==0):border[i]=true
 # Each connected stretch of the frontier has its own candidate objective.
 while not border.is_empty():
  var group=[border.keys()[0]]
  border.erase(group[0])
  var cursor=0
  while cursor<group.size():
   var i=group[cursor]
   cursor+=1
   for j in net.neighbours[i]:
    if border.erase(j):group.append(j)
  fronts[s].append(group)

func ready(b,u):
 return b.response.available(u) and u.wall<0 and u.dig<0 and not u.has("relief") and not u.has("guard_site") and not u.has("operation")

func safe_point(b,p,fallback):
 for radius in [0,4,9,16,25]:
  for j in (1 if radius==0 else 12):
   var q=p+Vector2.from_angle(j*PI/6)*radius
   if b.in_bounds(q,3) and b.passable(q):return q
 return fallback

func eligible(b,t):
 return t.members.any(func(u):return u.k in b.response.MOBILE and not u.has("naval"))

func stage(b,s,pool):
 var hq=b.bases[s].p
 var total=0
 var designated=0
 var available_ids={}
 for unit in pool:available_ids[unit.id]=true
 staged[s]=0
 committed[s]=0
 for u in b.army:
  if u.side!=s or u.k not in b.response.MOBILE or u.hp<=0:continue
  total+=1
  if manual[s].has(u.team):designated+=1
  if u.has("relief"):committed[s]+=1
  if not available_ids.has(u.id) or not b.response.enabled[s]:u.erase("reserve_at")
 var rate=percent[s]
 if mode[s]==0:
  rate=15
  if fronts[s].size()>2:rate=20
  if total<6:rate=0
 quota[s]=designated if mode[s]==2 else roundi(total*rate*.01)
 if not b.response.enabled[s]:return
 # Keep existing assignments first. Active relief consumes quota once.
 pool.sort_custom(func(a,c):
  if a.has("reserve_at")!=c.has("reserve_at"):return a.has("reserve_at")
  return a.p.distance_squared_to(hq)<c.p.distance_squared_to(hq))
 var left=maxi(0,quota[s]-committed[s])
 for u in pool:
  if mode[s]==2:
   if not manual[s].has(u.team):
    u.erase("reserve_at")
    continue
  elif left<=0:
   u.erase("reserve_at")
   continue
  if b.ocean and u.p.x*hq.x<0:
   u.erase("reserve_at")
   continue
  left-=1
  staged[s]+=1
  if not u.has("reserve_at") or b.supply.yards[s].any(func(a):return a.paid and b.supply.footprint(a.p,a.kind).grow(10).has_point(u.reserve_at)) or b.lines.levels[s][b.intel.nearest(b.lines.sites,u.reserve_at)]>0:
   var point=hq+Vector2((1-2*s)*(36+u.id%4*4),(u.lane-1)*23+u.id%7*2-6)
   # Use a secure friendly rear sector when one lies closer than HQ.
   for i in b.lines.sites.size()-2:
    if b.lines.levels[s][i]!=0 or b.intel.pressure(b.intel.views[s][i]) in [1,2,3]:continue
    var dest=b.lines.sites[i].p
    if b.ocean and dest.x*hq.x<=0:continue
    var rear=dest.move_toward(hq,28)+Vector2(0,(u.id%5-2)*3)
    if u.p.distance_to(rear)<u.p.distance_to(point):point=rear
   for j in 24:
    var candidate=point+Vector2.from_angle(j*2.4)*j*2
    if candidate.distance_to(hq)<28 or not b.passable(candidate,u.tank):continue
    if b.supply.yards[s].any(func(a):return a.paid and b.supply.footprint(a.p,a.kind).grow(12).has_point(candidate)):continue
    point=candidate
    break
   u.reserve_at=safe_point(b,point,hq)

func finish(b,s):
 for u in b.army:
  if u.side==s:u.erase("operation")
 attack[s]={}
 next_attack[s]=b.clock+24

func objective(b,s):
 var best=-INF
 var result=-1
 var net=b.lines
 for group in fronts[s]:
  for i in group:
   var site=net.sites[i]
   var priority=b.priorities.get(site.p,1) if s==0 else 1
   if priority==0 or (b.ocean and b.ash.water(site.p)):continue
   var r=b.intel.views[s][i]
   var reconnect=net.neighbours[i].any(func(j):return net.sites[j].get("owner",-1)==s and net.levels[s][j]>0)
   var score=priority*20+mini(critical[s].get(i,0),4)*4+(12 if reconnect else 0)
   if i<b.points.size():score+=6
   if site.owner==s:score+=6
   score-=r.opposition*.15+r.incoming*2+r.p.distance_to(b.bases[s].p)*.008
   if score>best:
    best=score
    result=i
 return result

func coordinate(b,s,pool):
 if not b.response.enabled[s]:
  if not attack[s].is_empty():finish(b,s)
  return
 var op=attack[s]
 if op.is_empty():
  if b.clock<next_attack[s] or b.bases[s].hp<b.cfg.hq_health*.4:return
  var i=objective(b,s)
  if i<0:return
  var dest=b.lines.sites[i].p
  var candidates=pool.filter(func(u):return ready(b,u) and not u.has("reserve_at") and (not b.ocean or dest.x*u.p.x>0))
  if candidates.size()<4:return
  candidates.sort_custom(func(a,c):return a.p.distance_squared_to(dest)<c.p.distance_squared_to(dest))
  var lead=candidates.filter(func(u):return u.k in ["RIF","HVI"])
  if lead.is_empty():return
  var force=[lead[0]]
  for u in candidates:
   if u.k in ["MG","AT","LT","HT","IFV"]:
    force.append(u)
    break
  for u in candidates:
   if force.size()>=mini(4,ceili(candidates.size()*.5)):break
   if not force.has(u):force.append(u)
  var anchor=lead[0].p if b.ocean else b.bases[s].p
  for j in b.lines.neighbours[i]:
   var pos=b.lines.sites[j].p
   if b.ocean and (b.ash.water(pos) or pos.x*dest.x<0):continue
   if b.lines.levels[s][j]==0 and pos.distance_to(dest)<anchor.distance_to(dest):anchor=pos
  var rally=safe_point(b,dest.move_toward(anchor,minf(85,anchor.distance_to(dest)*.65)),anchor)
  op={"index":i,"p":dest,"rally":rally,"phase":"Gather","start":b.clock,"size":force.size(),"deadline":b.clock+30}
  attack[s]=op
  for u in force:
   u.operation=rally
   op.deadline=maxf(op.deadline,b.clock+20+1.6*u.p.distance_to(rally)/u.stats.speed)
  b.response.note(b,s,"gather","Gather %d → %s"%[force.size(),b.intel.views[s][i].label])
  return
 var site=b.lines.sites[op.index]
 var force=b.army.filter(func(u):return u.side==s and u.has("operation") and not u.retreat and u.hp>0)
 if force.is_empty() or (site.owner==s and not site.busy) or (not s and b.priorities.get(site.p,1)==0):
  finish(b,s)
  return
 var count=force.filter(func(u):return u.p.distance_to(op.rally)<15).size()
 if op.phase=="Regroup":
  if b.clock>=op.deadline or count==force.size():finish(b,s)
  return
 if b.clock>=op.deadline or b.bases[s].hp<b.cfg.hq_health*.4 or force.size()*2<=op.size or force.all(func(u):return u.k not in ["RIF","HVI"]):
  op.phase="Regroup"
  op.deadline=b.clock+24
  for u in force:u.operation=op.rally
  b.response.note(b,s,"regroup","Regroup • "+b.intel.views[s][op.index].label)
 elif op.phase=="Gather" and count>=maxi(2,ceili(force.size()*.75)) and force.any(func(u):return u.k in ["RIF","HVI"] and u.p.distance_to(op.rally)<15):
  op.phase="Attack"
  op.deadline=b.clock+40+op.rally.distance_to(op.p)*.6
  for u in force:u.operation=op.p.move_toward(op.rally,26 if u.k=="MG" or u.tank else 0)
  b.response.note(b,s,"attack","Advance → "+b.intel.views[s][op.index].label)
