extends SceneTree
func _init():
 var b=load("res://battle.gd").new(false,2,true)
 var e=b.supply
 e.auto_research=[false,false]
 e.auto_train=[false,false]
 e.auto_build=[false,false]
 e.stock[1]=Vector3.ONE*10000
 for yard in e.yards[1]:yard.progress=1
 for j in 10:b.spawn(1,j%3,"RIF",0)
 for p in b.points:p.owner=-1
 e.elapsed=100
 e.plan(1,b)
 assert(e.hq_work[1]==null)
 b.points[0].owner=1
 e.plan(1,b)
 assert(e.hq_work[1]!=null)
 e.advance_hq(1,90)
 e.plan(1,b)
 assert(e.hq_work[1]==null)
 e.elapsed+=160
 e.plan(1,b)
 assert(e.hq_work[1]==null)
 b.points[1].owner=1
 e.plan(1,b)
 assert(e.hq_work[1]!=null)
 e.advance_hq(1,150)
 assert(e.hq_tier[1]==3)
 e.research(1,0)
 e.research(1,1)
 assert(e.research(1,0)=="Already queued")
 e.advance_research(1,29)
 assert(e.unlocked[1].is_empty())
 e.yards[1][0].progress=0
 e.advance_research(1,100)
 assert(e.labs[1][0].left==1)
 e.yards[1][0].progress=1
 e.advance_research(1,2)
 assert(e.unlocked[1].has(0) and e.labs[1][0].left==34)
 e.stock[1]=Vector3.ONE*5000
 e.yards[1][0].paid=true
 e.order_radar(1,Vector2(120,40))
 e.radar[1].progress=1
 e.upgrade_radar(1)
 assert(e.upgrade_radar(1).contains("already"))
 e.advance_research(1,34)
 assert(e.unlocked[1].has(1) and e.scans[1].left==11 and e.radar_tier(1)==1)
 e.yards[1][0].progress=0
 e.advance_research(1,20)
 assert(e.scans[1].left==11)
 b.damage_site(e.radar[1],999)
 assert(e.scans[1]==null and e.radar_tier(1)==0)
 for p in b.points:p.owner=-1
 e.elapsed=400
 e.stock[0]=Vector3.ONE*5000
 assert(e.expansion_ready(0,3) and not e.expansion_ready(0,2))
 print("PASS paced expansions and serial research")
 quit()
