extends RefCounted
# Static neighbourhoods are indexed once, production sites independently.
const CELL=32.0
var static_cells={}
var live_cells={}
var next_refresh=-1.0

func add(table,area,height,site=null):
 var lo=Vector2i((area.position/CELL).floor())
 var hi=Vector2i((area.end/CELL).floor())
 var block=[area,height,site]
 for x in range(lo.x,hi.x+1):
  for y in range(lo.y,hi.y+1):
   var key=Vector2i(x,y)
   if not table.has(key):table[key]=[]
   table[key].append(block)

var houses={}
var flattened=[]
var serial=-500000
func register_house(w):
 if w.has("building_id"):return
 serial-=1
 w.building_id=serial
 houses[serial]=w

func setup(b):
 var blocks={}
 if b.city:
  for house in b.ash.entrances.values():blocks[house.facade]=house
 if b.city:
  for t in b.ash.structures:
   var size=Vector2(t[1],t[3])
   var house=blocks.get(t[0],{"facade":t[0],"p":t[0],"hp":185.0,"side":-1})
   house.size=size
   register_house(house)
   add(static_cells,Rect2(t[0]-size*.5,size),t[2],house)
 for w in b.walls:
  if w.side!=-1:continue
  register_house(w)
  if w.has("roof"):add(static_cells,Rect2(w.p-Vector2(11,27),Vector2(22,22)),w.roof,w)
  else:add(static_cells,Rect2(w.p-Vector2(3,3),Vector2(6,6)),5,w)
 if b.ash:
  for t in b.ash.SHEDS:
   var size=Vector2(t[2],t[3])
   for w in b.walls:
    if w.p==b.ash.pos(t):add(static_cells,Rect2(w.p-size*.5,size),7,w)
 for base in b.bases:add(static_cells,b.supply.footprint(base.p,-1),9,base)

func refresh(b):
 next_refresh=b.clock+.25
 live_cells.clear()
 for s in 2:
  for a in b.supply.yards[s]:
   if not a.paid or a.progress<.45 or a.get("hp",1)<=0:continue
   var area=b.supply.footprint(a.p,a.kind)
   if a.kind==5:area=Rect2(a.p-Vector2(5,4),Vector2(10,8))
   add(live_cells,area,6,a)
 for a in b.posts:
  if a.i in [5,6] and a.progress>=1 and a.hp>0:add(live_cells,Rect2(a.p-Vector2(2,2),Vector2(4,4)),4,a)

func crosses(a,z,climb=0.0,eye=1.0):
 var d=z-a
 if d.length_squared()<1:return false
 var inv=Vector2(1/d.x if d.x!=0 else 1e10,1/d.y if d.y!=0 else 1e10)
 var lo=Vector2i((a.min(z)/CELL).floor())
 var hi=Vector2i((a.max(z)/CELL).floor())
 for x in range(lo.x,hi.x+1):
  for y in range(lo.y,hi.y+1):
   var key=Vector2i(x,y)
   for table in [static_cells,live_cells]:
    if not table.has(key):continue
    for block in table[key]:
     var area=block[0]
     if area.has_point(a) or (climb==0 and area.has_point(z)):continue
     if block[2]!=null and block[2].get("hp",1)<=0:continue
     var near=(area.position-a)*inv
     var far=(area.end-a)*inv
     var entry=maxf(minf(near.x,far.x),minf(near.y,far.y))
     var leave=minf(maxf(near.x,far.x),maxf(near.y,far.y))
     if entry>=0 and entry<1 and entry<=leave and entry*climb+eye<block[1]:return true
 return false

# Sample only the cells touched by each flight step, including guided turns.
func at_point(p,height) -> Variant:
 var key=Vector2i((p/CELL).floor())
 for table in [static_cells,live_cells]:
  if not table.has(key):continue
  for block in table[key]:
   var site=block[2]
   if site!=null and site.get("hp",1)>0 and height<=block[1] and block[0].has_point(p):return block
 return null

func collide(b,r):
 if r.k in ["SMOKE","FRAG","FLAK"] or b.clock<r.time:return
 var end=b.flight_position(r,minf(r.flight,b.clock-r.time))
 var start=r.get("tested",r.origin)
 var n=ceili(start.distance_to(end))
 for j in n:
  var q=start.lerp(end,float(j+1)/n)
  var xy=Vector2(q.x,q.z)
  var block:Variant=at_point(xy,q.y-b.surface(xy))
  if block==null or block[0].has_point(r.start):continue
  r.building=block[2]
  r.impact=q
  r.p=xy
  r.end=b.clock
  r.erase("lock")
  r.erase("aerial")
  return
 r.tested=end
