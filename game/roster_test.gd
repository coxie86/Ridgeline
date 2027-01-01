extends SceneTree

func _init():
 var battle=load("res://battle.gd")
 var expected={"4WD":6,"FLK":4,"RIF":0,"MG":8,"ENG":5,"LT":3,"HT":2,"SNP":2,"MTR":3,"AT":6,"MED":6,"IFV":3,"ART":2,"HVI":8,"RKT":1,"AH":2,"TH":2,"JET":2,"DRN":2}
 for scale in [1,2,4]:
  for k in expected:
   var b=battle.new(false,0,true)
   var e=b.supply
   e.hq_tier=[3,3]
   assert(e.TYPES.size()==expected.size() and k in e.TYPES)
   b.cfg.population=1000*scale
   var n=expected[k]*scale
   assert(e.unit_limit(k)==n)
   e.yards[0][3].progress=1
   e.yards[0][5].progress=1
   e.stock[0]=Vector3.ONE*100000
   for i in n:
    assert(e.recruit(0,k).contains("queued"))
   if k=="RIF":
    for i in 20:assert(e.recruit(0,k).contains("queued"))
    continue
   var paid=e.stock[0]
   assert(e.recruit(0,k).contains("limit") and e.stock[0]==paid)
   assert(not e.at_limit(1,k))
   e.cancel(0)
   assert(e.recruit(0,k).contains("queued"))
 print("PASS all 18 standard recruitment types at 1000, 2000 and 4000 population")
 for size in 4:
  var field=battle.new(false,size,true)
  for side in 2:
   for k in expected:
    if expected[k]:assert(field.supply.committed(side,k)<=expected[k])
 for pair in [[0,"HT"],[2,"AT"],[3,"ENG"],[3,"MED"],[3,"MG"]]:
  var b=battle.new(false,0,true)
  var e=b.supply
  e.hq_tier=[3,3]
  var k=pair[1]
  e.yards[0][3].progress=1
  e.stock[0]=Vector3.ONE*100000
  for i in e.unit_limit(k)-b.RESERVES[pair[0]].units.count(k)+1:
   assert(e.recruit(0,k).contains("queued"))
  var paid=e.stock[0]
  assert(b.call_reserves(pair[0],1).contains("limit"))
  assert(b.army.is_empty() and b.reserves_ready==0 and e.stock[0]==paid)
  e.cancel(0)
  assert(b.call_reserves(pair[0],1) is Array and e.at_limit(0,k))
 print("PASS starting forces and atomic reserve packages")
 quit()
