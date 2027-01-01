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

func setup(b):
 if b.city:
  for t in b.ash.structures:
   var size=Vector2(t[1],t[3])
   add(static_cells,Rect2(t[0]-size*.5,size),t[2])
 for w in b.walls:
  if w.side!=-1:continue
  if w.has("roof"):add(static_cells,Rect2(w.p-Vector2(11,27),Vector2(22,22)),w.roof,w)
  else:add(static_cells,Rect2(w.p-Vector2(3,3),Vector2(6,6)),5,w)
 if b.ash:
  for t in b.ash.SHEDS:
   var size=Vector2(t[2],t[3])
   add(static_cells,Rect2(b.ash.pos(t)-size*.5,size),7)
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

func crosses(a,z,climb=0.0):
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
     if entry>=0 and entry<1 and entry<=leave and entry*climb+1<block[1]:return true
 return false
