extends RefCounted

# Relative capability points. Columns: infantry, armour, air, indirect, naval, defence.
const ROLES={
 "4WD":[0,0,0,0,0,3],
 "FLK":[0,0,23,0,0,6],
 "UGV":[12,1,0,0,0,5],"HKD":[13,2,0,0,0,4],
 "RIF":[10,0,0,0,0,5],"ENG":[6,0,0,0,0,4],"MED":[0,0,0,0,0,1],
 "HVI":[14,2,0,0,0,10],"DRN":[9,0,0,0,0,5],"SNP":[9,0,0,0,0,2],"MG":[17,0,0,0,0,7],
 "AT":[4,19,12,0,7,4],"MTR":[8,2,0,14,0,3],"LT":[9,15,0,0,5,14],
 "HT":[11,24,0,0,9,22],"IFV":[15,6,0,0,3,10],"ART":[11,7,0,21,6,5],
 "RKT":[15,6,0,24,5,4],"AH":[12,17,10,0,9,7],"TH":[5,0,0,0,0,4],
 "JET":[12,8,20,0,6,6],"LST":[0,0,0,0,0,6],"DDG":[0,0,24,0,0,15],
 "GUN":[10,8,0,5,8,12],"CRS":[12,10,0,24,22,20]}
const POSTS={1:[20,0,0,0,0,12],3:[0,22,0,0,8,10],4:[10,9,0,26,5,8],10:[0,0,24,0,0,9]}
const NAMES=["Anti-infantry","Anti-armour","Anti-air","Indirect fire","Naval","Defence"]
var views=[[],[]]
var memory=[{},{}]
var losses=[]
var due=0.0
var next_side=0

func tick(b):
 if b.clock<due:return
 due=b.clock+.5
 observe(b,next_side)
 next_side=1-next_side

func nearest(rows,p):
 var best=INF
 var index=0
 for i in rows.size():
  var gap=rows[i].p.distance_squared_to(p)
  if gap<best:
   best=gap
   index=i
 return index

func profile(u):
 var weights=ROLES[u.k].duplicate()
 var condition=clampf(u.hp*.01,0,1)
 if not u.tank:
  var living=ceili(condition*u.stats.troops)
  condition=(condition+living/float(u.stats.troops))*.5
 if u.gauss:weights[1]+=9
 if u.rail:weights[1]+=10
 if u.pulse or u.minigun or u.gauss or u.rail:weights[0]*=1.25
 if u.shield:weights[5]+=u.charge*.15
 if u.k in ["MG","MTR"] and (not u.deployed or u.moving or u.pack>0):condition*=.3
 if u.k=="TH" and u.cargo==null:weights[0]=0
 if u.k in ["AH","JET"] and u.missiles<=0:
  weights[1]=0
  weights[2]=0
  weights[4]=0
 if u.covered or u.prone or u.dig>=4:weights[5]*=1.45
 condition*=clampf(u.morale/u.max_morale,0,1)*clampf(1-u.sup*.009,0,1)
 if u.retreat:condition=0
 for j in 6:weights[j]*=condition
 return weights

func sector(p,label,value):
 return {"p":p,"label":label,"value":value,"own":[0.,0.,0.,0.,0.,0.],"enemy":[0.,0.,0.,0.,0.,0.],
  "units":0,"incoming":0,"forts":0,"lost":0,"seen":0,"stale":0,"age":INF,"confidence":0.0,
  "direction":Vector2.ZERO,"types":[0.,0.,0.,0.],"hostiles":[0.,0.,0.,0.]}

func add_contact(rows,c,friendly,age,confidence):
 var row=rows[nearest(rows,c.p)]
 if friendly:
  if c.fixed:row.forts+=1
  else:row.units+=1
 else:
  row.age=minf(age,row.age)
  if age==0:row.seen+=1
  else:row.stale+=1
  row.confidence+=confidence
  row.direction+=row.p.direction_to(c.p)*confidence
 var mix=row.types if friendly else row.hostiles
 mix[c.kind]+=confidence
 var ratings=row.own if friendly else row.enemy
 # Discount distant firepower, especially in the large coastal sectors.
 var distance=c.p.distance_to(row.p)
 var reach=clampf(c.reach/maxf(1,distance),.15,1)
 if distance<c.minimum:reach=.15
 for j in 6:ratings[j]+=c.power[j]*confidence*(1.0 if j==5 else reach)
 return row

func observe(b,only=-1):
 while losses.size() and b.clock-losses.front().time>=30:losses.pop_front()
 for side in 2:
  if only>=0 and side!=only:continue
  var rows=[]
  for i in b.points.size():
   rows.append(sector(b.points[i].p,"Objective %d"%(i+1),"+2 MP/s" if b.annihilation else "1 VP/s"))
  for i in b.supply.depots.size():
   var depot=b.supply.depots[i]
   rows.append(sector(depot.p,depot.get("facility","Depot")+" %d"%(i+1),b.supply.yield_text(depot)))
  for base in b.bases:rows.append(sector(base.p,"Friendly HQ" if base.side==side else "Enemy HQ","Base"))
  views[side]=rows
  for loss in losses:
   if loss.side==side:rows[nearest(rows,loss.p)].lost+=1
  var contacts=memory[side]
  var scouts=b.army.filter(func(v):return v.side==side and v.k in ["SNP","DDG"] and not v.retreat and v.hp>0)
  for u in b.army:
   var friendly=u.side==side
   if not friendly and not u.seen:continue
   if u.hp<=0 or u.has("aboard"):continue
   var entry={"p":u.p,"time":b.clock,"fixed":false,"power":profile(u),"reach":75 if u.k=="TH" else u.stats.range,
    "minimum":u.stats.get("minimum",0),"kind":3 if u.has("naval") else 2 if u.air else 1 if u.tank else 0}
   if friendly:
    var local=add_contact(rows,entry,true,0,1)
    if u.moving and not u.retreat:
     var destination=nearest(rows,u.target if u.target!=null else u.get("goal",u.p))
     if not is_same(rows[destination],local):rows[destination].incoming+=1
   else:
    # Store a value snapshot only. A hidden actor cannot refresh it.
    entry.quality=.8
    for scout in scouts:
     if scout.p.distance_to(u.p)<=scout.sight and not b.blocked(scout.p,u.p):
      entry.quality=1.0
      break
    contacts[u.id]=entry
  for post in b.posts:
   if post.side!=side and not post.seen:continue
   if post.hp<=0 or post.progress<1 or post.has("invoice"):continue
   var entry={"p":post.p,"time":b.clock,"fixed":true,"power":POSTS.get(post.i,[0,0,0,0,0,4]),
    "reach":b.REACH[post.i],"minimum":b.MIN_REACH[post.i],"kind":1,"quality":1.0}
   if post.side==side:add_contact(rows,entry,true,0,1)
   else:contacts[post.id]=entry
  for id in contacts.keys():
   var c=contacts[id]
   var age=b.clock-c.time
   if age>0 and ((not c.fixed and age>=120) or b.visible_at(c.p,side)):
    contacts.erase(id)
    continue
   var confidence=c.quality*(1.0 if age==0 else .8 if age<10 else .6 if age<30 else .35 if age<60 else .15)
   add_contact(rows,c,false,age,confidence)
  for row in rows:
   row.confidence/=maxi(1,row.seen+row.stale)
   row.balance=effectiveness(row.own,row.hostiles)
   row.opposition=effectiveness(row.enemy,row.types)

func effectiveness(ratings,mix):
 var total=mix[0]+mix[1]+mix[2]+mix[3]
 if total==0:return 0.0
 return (ratings[0]*mix[0]+ratings[1]*mix[1]+ratings[2]*mix[2]+ratings[4]*mix[3])/total

# Compare firepower against the observed mix. Defence moderates the ratio,
# but cannot give an unarmed sector an offensive capability.
func pressure(row):
 if row.age>=30 or row.confidence<.25:return 0
 if row.units+row.forts==0:return 1
 if row.balance<=0 and row.opposition<=0:return 0
 # Stored scores are confidence-weighted. Age alone must not turn a
 # threatened sector green while its last sighting fades.
 var ratio=row.balance/maxf(.001,row.opposition/row.confidence)
 ratio*=sqrt((20.0+row.own[5])/(20.0+row.enemy[5]/row.confidence))
 if ratio<.5:return 1
 if ratio<.8:return 2
 if ratio<1.25:return 3
 if ratio<=1.75:return 4
 return 5
