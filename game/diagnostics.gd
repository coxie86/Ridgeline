extends RefCounted

const DIR="user://diagnostics/"
var file
var start=Time.get_ticks_usec()
var last=start
var previous=start
var frames=0
var peak=0.0
var steps=0
var syncs=0
var step_ms=0.0
var sync_ms=0.0
var max_step=0.0
var max_sync=0.0
var owners=[]
var finished=false
var phases={}

func phase(name,t):
 var now=Time.get_ticks_usec()
 phases[name]=phases.get(name,0.0)+(now-t)*.001
 return now

func begin(g):
 if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))!=OK:return false
 var stamp=Time.get_datetime_string_from_system().replace(":","-")
 file=FileAccess.open(DIR+"match-%s-%d.jsonl"%[stamp,start],FileAccess.WRITE)
 if not file:return false
 var e=g.sim.supply
 event(g.sim,"start",{"version":ProjectSettings.get_setting("application/config/version"),"platform":OS.get_name(),"map":"Meridian" if g.ocean else "Riverbend" if g.city else "Ashfall" if g.crater else "Kestrel","population_limit":g.cap,"army":g.size_choice,"weather":g.weather,"time_of_day":g.time_of_day,"infinite":e.infinite,"instant_build":e.instant_build,"instant_train":e.instant_train})
 for p in g.sim.points+e.depots:owners.append(p.owner)
 file.flush()
 return true

func event(b,kind,data={}):
 if not file:return
 var row={"event":kind,"elapsed_ms":int((Time.get_ticks_usec()-start)/1000),"game_s":snappedf(b.clock,.001)}
 row.merge(data)
 file.store_line(JSON.stringify(row))

func timing(t,scene):
 var ms=(Time.get_ticks_usec()-t)*.001
 if scene:
  syncs+=1
  sync_ms+=ms
  max_sync=maxf(max_sync,ms)
 else:
  steps+=1
  step_ms+=ms
  max_step=maxf(max_step,ms)

func frame(g):
 var now=Time.get_ticks_usec()
 if frames>0 or last!=start:peak=maxf(peak,(now-previous)*.001)
 previous=now
 frames+=1
 if g.sim.victor>=0 and not finished:
  finished=true
  event(g.sim,"victory",{"side":g.sim.victor,"reason":g.sim.reason})
  sample(g)
 elif now-last>=2000000:sample(g)

func sample(g):
 var b=g.sim
 var e=b.supply
 var now=Time.get_ticks_usec()
 var sites=b.points+e.depots
 for i in mini(owners.size(),sites.size()):
  if sites[i].owner!=owners[i]:
   owners[i]=sites[i].owner
   event(b,"ownership",{"site":i,"owner":owners[i]})
 var teams=[]
 for s in 2:
  var v=e.stock[s]
  teams.append({"pop":e.pop(s),"trained":e.produced[s],"queue":e.queues[s].size(),"plans":e.plans[s].size(),"resources":[v.x,v.y,v.z],"score":b.scores[s]})
 event(b,"stats",{"fps":frames*1000000.0/maxi(1,now-last),"frame_peak_ms":peak,
  "phase_total_ms":phases,"steps":steps,"step_avg_ms":step_ms/maxi(1,steps),"step_peak_ms":max_step,
  "syncs":syncs,"sync_avg_ms":sync_ms/maxi(1,syncs),"sync_peak_ms":max_sync,
  "units":b.army.size(),"projectiles":b.rounds.size(),"remains":b.remains.size(),"teams":teams,
  "draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
  "nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),
  "focus":[g.focus.x,g.focus.z],"zoom":g.cam.size,"strategy":g.strategy,"paused":g.paused or g.menu_open,"speed":g.rate})
 file.flush()
 phases.clear()
 last=now
 frames=0
 peak=0
 steps=0
 syncs=0
 step_ms=0
 sync_ms=0
 max_step=0
 max_sync=0

func close(g):
 sample(g)
 event(g.sim,"end")
 file.close()
 file=null
