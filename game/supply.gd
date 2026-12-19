extends RefCounted

const TYPES=["RIF","MG","ENG","LT","HT","SNP","MTR","AT","MED","IFV","ART","HVI","RKT"]
const POSTS=["Power plant","Barracks","Barracks II"]
var cash=[850.0,850.0]
var auto_train=[true,true]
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
 army=forces
 for s in 2:
  var d=s*2-1
  for z in [-50,50]:
   depots.append({"p":Vector2(d*72,z),"owner":-1,"cap":0.0,"busy":false,"depot":true})
  for i in 3:
   yards[s].append({"p":Vector2(d*[144,130,144][i],[-8,8,8][i]),"index":i,"progress":0.0,"paid":false,"worker":-1,"side":s})

func income(s):
 var total=cfg.base_income
 for p in sectors:
  if p.owner==s and not p.busy:total+=2
 for p in depots:
  if p.owner==s and not p.busy:total+=p.get("income",cfg.depot_income)
 return total

func pop(s):
 var count=0
 for u in army:
  if u.side==s:count+=cfg.units[u.k].pop
 for q in queues[s]:count+=cfg.units[q.k].pop
 return int(count)

func online(s):
 var y=yards[s]
 if y[0].progress<1:return 0
 return int(y[1].progress>=1)+int(y[2].progress>=1)

func build(s,i):
 var b=yards[s][i]
 if b.paid:return "Already commissioned"
 if i>0 and not yards[s][i-1].paid:return "Order "+POSTS[i-1]+" first"
 var price=cfg.plant_cost if i==0 else cfg.barracks_cost
 if cash[s]<price:return "Insufficient credits"
 cash[s]-=price
 b.paid=true
 return POSTS[i]+" ordered"

func available(u,s):
 return u.side==s and u.k=="ENG" and not u.retreat and u.target==null and u.hp>=24 and u.morale>=12

func assign(s):
 for b in yards[s]:
  if not b.paid or b.progress>=1:continue
  var chosen=null
  for u in army:
   if not available(u,s):continue
   if u.id==b.worker:
    chosen=u
    break
   if yards[s].any(func(o):return o.worker==u.id):continue
   if chosen==null or u.p.distance_to(b.p)<chosen.p.distance_to(b.p):chosen=u
  b.worker=chosen.id if chosen!=null else -1

func work(u,dt):
 if not available(u,u.side):return null
 for b in yards[u.side]:
  if b.worker!=u.id:continue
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

func recruit(s,k,lane=-1,automatic=false):
 var spec=cfg.units[k]
 if cash[s]<spec.cost:return "Insufficient credits"
 if pop(s)+spec.pop>cfg.population:return "Population limit"
 if lane<0:lane=lane_for(s,k)
 cash[s]-=spec.cost
 var q={"k":k,"lane":lane,"left":spec.seconds,"auto":automatic}
 var pos=queues[s].size()
 if not automatic:
  for i in range(online(s),queues[s].size()):
   if queues[s][i].auto:
    pos=i
    break
 queues[s].insert(pos,q)
 return k+" queued for "+"ABC"[lane]

func cancel(s):
 if queues[s].is_empty():return "Queue empty"
 var q=queues[s].pop_back()
 cash[s]+=cfg.units[q.k].cost
 if q.auto:auto_train[s]=false
 return q.k+" refunded"

func plan(s):
 if auto_build[s]:
  for b in yards[s]:
   if b.paid:continue
   if b.index<2 or (online(s)>0 and cash[s]>=500):build(s,b.index)
   break
 assign(s)
 if not auto_train[s] or online(s)==0:return
 var count={}
 for code in TYPES:count[code]=0
 for u in army:
  if u.side==s:count[u.k]+=1
 for q in queues[s]:count[q.k]+=1
 var mix=["AT","SNP","MTR","HVI","MG","IFV","MED","ART","LT","ENG","RKT","HT","RIF"]
 while queues[s].size()<online(s):
  var k=mix[turn[s]%mix.size()]
  if count.ENG<2:k="ENG"
  elif count.RIF<5:k="RIF"
  elif count.MG<2:k="MG"
  elif count.LT+count.HT<2:k="LT"
  if pop(s)+cfg.units[k].pop>cfg.population:
   k="MG" if pop(s)+10>cfg.population else "RIF"
  if cash[s]<cfg.units[k].cost+100 or pop(s)+cfg.units[k].pop>cfg.population:break
  recruit(s,k,-1,true)
  count[k]+=1
  turn[s]+=1

func update(battle,dt):
 review-=dt
 for s in 2:
  cash[s]+=income(s)*dt
  if review<=0:plan(s)
  var queue=queues[s]
  for i in range(min(online(s),queue.size())-1,-1,-1):
   var q=queue[i]
   q.left-=dt
   if q.left>0:continue
   queue.remove_at(i)
   var slot={"RIF":produced[s]%2,"MG":2,"ENG":3,"LT":4,"HT":4,"SNP":1,"MTR":2,"AT":3,"ART":2,"HVI":0,"RKT":2,"MED":3,"IFV":4}[q.k]
   var u=battle.spawn(s,q.lane,q.k,slot)
   u.p=yards[s][i+1].p+Vector2((1-2*s)*2,0)
   produced[s]+=1
 if review<=0:review=1
