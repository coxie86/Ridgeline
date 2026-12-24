extends RefCounted

# Keep the sector order shared with intelligence and the strategy map.
const STATUS=["Supplied","Extended","Strained","Isolated"]
const PENALTY=[0,2,4,6]
var sites=[]
var neighbours=[]
var levels=[[],[]]
var next_check=0.0

func setup(b):
 sites=b.points+b.supply.depots+b.bases
 neighbours.clear()
 for i in sites.size():neighbours.append([])
 # Nearby sectors share a route unless a third site lies inside the
 # circle with that route as its diameter (Gabriel graph).
 for i in sites.size():
  for j in i:
   var a=sites[i].p
   var z=sites[j].p
   if b.ocean and a.x*z.x<0:continue
   var clear=true
   for site in sites:
    if (site.p-a).dot(site.p-z)<0:
     clear=false
     break
   if clear:
    neighbours[i].append(j)
    neighbours[j].append(i)
 refresh(b)

func refresh(b):
 next_check=b.clock+.5
 for side in 2:
  var root=sites.size()-2+side
  var state=levels[side]
  state.resize(sites.size())
  state.fill(3)
  state[root]=0
  var network=[root]
  var cursor=0
  while cursor<network.size():
   var current=network[cursor]
   cursor+=1
   for j in neighbours[current]:
    if state[j]==0 or j>=sites.size()-2:continue
    if sites[j].owner==side and not sites[j].busy:
     state[j]=0
     network.append(j)
  # Count sectors beyond the last working relay. No stacking per route.
  for depth in [1,2]:
   for i in sites.size():
    if state[i]!=depth-1:continue
    for j in neighbours[i]:state[j]=mini(state[j],depth)
 for u in b.army:
  if u.air or u.has("naval"):continue
  u.supply_level=levels[u.side][b.intel.nearest(sites,u.p)]

func recovery(u):
 return 1.0-PENALTY[u.get("supply_level",0)]*.01
