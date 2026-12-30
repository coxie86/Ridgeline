extends SceneTree
func _initialize():run.call_deferred()

func run():
 var scene=load("res://valley.gd")
 scene.size_choice=0
 scene.crater=false
 var g=scene.new()
 root.add_child(g)
 g.set_process(false)
 var b=g.sim
 var e=b.supply
 e.auto_build[0]=false
 e.auto_train=[false,false]
 e.auto_research=[false,false]
 e.auto_hq=[false,false]
 var strip=g.hud.work_strip
 for k in e.TYPES+e.FLEET+e.autonomous:
  assert(strip.icon(strip.UNITS[k][1]).get_width()==48)
 for data in strip.TECH:assert(strip.icon(data[1]).get_width()==48)
 assert(strip.rows(e)==[[],[]])
 e.stock[0]=Vector3.ONE*10000
 for k in ["RIF","MG","RIF"]:assert(e.recruit(0,k).contains("queued"))
 e.upgrade_hq(0)
 e.yards[0][4].progress=1
 e.auto_research[0]=true
 var rows=strip.rows(e)
 assert(rows[0].size()==3 and rows[1].size()==4)
 assert(rows[0][1][3]=="Queued" and rows[1][0][0]=="HQ2")
 assert(rows[0][0][6]!=rows[0][2][6])
 e.research(0,0)
 assert(strip.rows(e)[1][1][3]=="30s")
 e.advance_research(0,30)
 assert(strip.rows(e)[1][1][3]=="Complete")
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(strip.bounds.size()==2)
 e.queues[0].pop_front()
 e.elapsed+=4
 rows=strip.rows(e)
 assert(rows[0][0][0]=="MG" and rows[1].size()==3)
 e.queues[0][0].stalled=true
 assert(strip.rows(e)[0][0][5])
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(g.hud.over_ui(strip.bounds[0].get_center()))
 print("PASS queue strip")
 quit()
