extends RefCounted

# Single-stroke insignia on a 24-unit grid, rasterized once per HUD.
const UNITS={
 "4WD":["Armoured 4WD","M2 16V9H5L8 4H16L19 9H22V16ZM5 20H8M16 20H19M9 9H15"],
 "FLK":["Flak truck","M2 16H22V19H2ZM5 22H7M17 22H19M8 15L4 6M12 15V2M16 15L20 6"],
 "RIF":["Rifle squad","M3 20L17 6M14 6L18 10M6 14L10 18M16 7L21 2"],
 "MG":["Machine gun","M2 7H14V12H2ZM14 9H22M10 12L5 21M10 12L16 21"],
 "ENG":["Engineers","M20 8Q21 16 13 13L5 21L2 18L10 10Q7 2 16 3L12 7L16 11Z"],
 "LT":["Light tank","M3 16L12 8L21 16M5 20H19M12 8V2"],
 "HT":["Heavy tank","M2 13L12 5L22 13M2 20L12 12L22 20M12 5V1"],
 "SNP":["Snipers","M12 2V8M12 16V22M2 12H8M16 12H22M4 12A8 8 0 1 0 20 12A8 8 0 1 0 4 12"],
 "MTR":["Mortar","M2 21H20M7 20L15 5L19 7L11 20M12 12L18 21"],
 "AT":["Anti-tank","M3 18L15 6L18 9L6 21ZM14 5L22 2L19 10M4 14L10 20"],
 "MED":["Medics","M9 2H15V9H22V15H15V22H9V15H2V9H9Z"],
 "IFV":["Infantry fighting vehicle","M2 16V7H14L22 13V16ZM5 20H7M11 20H13M17 20H19"],
 "ART":["Mobile artillery","M3 20H19L21 16H3ZM6 15V10H13V15M12 11L22 3"],
 "HVI":["Heavy infantry","M4 3H20V14L12 22L4 14ZM8 12L12 8L16 12"],
 "RKT":["Rocket truck","M2 20H21M5 14L16 3M9 16L20 5M2 10L10 2"],
 "AH":["Attack helicopter","M2 4H22M12 4V9M12 9L8 12V18L12 22L16 18V12ZM2 14H8M16 14H22M3 14V18M21 14V18"],
 "TH":["Transport helicopter","M2 4H22M12 4V9M5 9H19V21H5ZM9 15H15M12 12V18"],
 "JET":["Jet","M12 2L15 10L22 15V17L14 15L16 22L12 20L8 22L10 15L2 17V15L9 10Z"],
 "DRN":["Drone operators","M3 4L21 20M3 20L21 4M1 4H6M18 4H23M1 20H6M18 20H23"],
 "UGV":["Ground gun drone","M2 14H22V20H2ZM7 14V8H16V14M12 8V2M6 17H7M16 17H17"],
 "HKD":["Flying hunter-killer","M1 10A5 5 0 1 0 11 10A5 5 0 1 0 1 10M13 10A5 5 0 1 0 23 10A5 5 0 1 0 13 10M7 15L12 21L17 15"],
 "LST":["Transport ship","M2 14H22L18 20H6ZM6 4H18V14M12 4V14"],
 "DDG":["Destroyer","M2 15H22L18 20H6ZM12 15V7M4 4Q12 15 20 4M9 2L12 5L15 2"],
 "CRS":["Cruiser","M2 15H22L18 20H6ZM6 15V10H18V15M8 10L3 5M16 10L21 5M12 10V2"],
 "GUN":["Gunboat","M2 15H22L18 20H6ZM7 15V9H14V15M14 10L21 6"]
}
const TECH=[
 ["PLT","M4 3H20V14L12 22L4 14ZM4 10H20M12 3V18"],
 ["IR","M2 12Q12 -2 22 12Q12 26 2 12ZM9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12"],
 ["KIT","M2 7H22V21H2ZM8 7V3H16V7M9 14H15M12 11V17"],
 ["LDR","M4 11A8 8 0 1 1 6 18M1 6L4 12L10 8M12 8V13L15 15"],
 ["ARM","M2 7L12 2L22 7L12 12ZM2 12L12 17L22 12M2 17L12 22L22 17"],
 ["MIN","M7 2H17L22 12L17 22H7L2 12ZM8 8H9M15 8H16M8 16H9M15 16H16M12 12H13"],
 ["GAU","M2 12H22M6 5L9 19M11 5L14 19M16 5L19 19"],
 ["SHD","M4 3H20V14L12 22L4 14ZM14 6L10 12H14L11 16"],
 ["RAIL","M2 17L17 2M7 22L22 7M13 3L21 11M3 13L11 21"],
 ["PLS","M2 12H7L10 3L14 21L17 12H22"],
 ["CLK","M2 12Q12 -2 22 12Q12 26 2 12ZM3 21L21 3"],
 ["MW","M3 12H9M10 7Q16 12 10 17M15 3Q25 12 15 21"],
 ["SEA","M2 15H22L18 20H6ZM6 12L16 2M12 12L21 3"],
 ["AT+","M2 20Q3 3 18 5M13 2L20 5L13 9M16 15H22M19 12V18"],
 ["HK+","M2 7H7L10 3L14 21L17 12H22M3 18L10 12"],
 ["GL","M2 19L18 3M9 20L21 8M2 12L12 2M13 18H22"],
 ["AL","M2 4H22M12 4V13M3 19L12 11L21 19M7 22L12 17L17 22"]
]
const HQ="M2 11L12 3L22 11M5 10V21H19V10M12 20V11M9 14L12 11L15 14"
const RADAR="M3 8Q6 22 18 16ZM11 17L8 22H16M11 12L17 6M15 2Q22 2 22 9"
var textures={}
var bounds=[]
var slots={}
var last_time=0

func icon(path):
 if not textures.has(path):
  var img=Image.new()
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><path d="%s" fill="none" stroke="white" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/></svg>'%path
  img.load_svg_from_string(svg,2)
  textures[path]=ImageTexture.create_from_image(img)
 return textures[path]

func rows(e):
 var troops=[]
 var tech=[]
 var active=e.assignments(0)
 for i in active.size():
  var q=e.queues[0][i]
  var data=UNITS[q.k]
  var version={"MG":5,"HVI":6,"RIF":9,"FLK":11,"HT":8,"CRS":12,"AT":13,"HKD":14,"UGV":15,"AH":16}.get(q.k,-1)
  if e.unlocked[0].has(version):data=[e.TECH[version]+" • "+data[0],TECH[version][1]]
  var ready=e.ready_site(0,q.site)
  var state="Offline" if not ready else "Queued" if active[i]<0 else "Needs supplies" if q.stalled else "%ds"%ceili(q.left)
  troops.append([TECH[version][0] if e.unlocked[0].has(version) else q.k,data[1],data[0],state,1.0-float(q.left)/e.cfg.units[q.k].seconds,not ready or (active[i]>=0 and q.stalled),q.ticket])
 # HQ upgrades share the research row while training continues independently.
 var job=e.hq_work[0]
 if job!=null:
  var code="HQ%d"%(e.hq_tier[0]+1)
  tech.append([code,HQ,"HQ Tier %d"%(e.hq_tier[0]+1),"Needs supplies" if job.stalled else "%d%%"%int(job.progress*100),job.progress,job.stalled,code])
 var scan=e.scans[0]
 if scan!=null:
  var offline=not e.ready_site(0,e.radar[0].index)
  var code="R%d"%scan.tier
  tech.append([code,RADAR,"Radar Tier %d"%scan.tier,"Offline" if offline else "%ds"%ceili(scan.left),1.0-scan.left/e.RADAR_SECONDS[scan.tier-2],offline,code])
 for j in e.labs[0].size():
  var work=e.labs[0][j]
  var i=work.tech
  var offline=not e.ready_site(0,4)
  var state="Offline" if offline else "Queued" if j else "%ds"%ceili(work.left)
  tech.append([TECH[i][0],TECH[i][1],e.TECH[i],state,1.0-work.left/e.TECH_SECONDS[i],offline,TECH[i][0]])
 for event in e.recent_upgrades:
  if e.elapsed-event.time>=3:continue
  var i=event.tech
  if i<0:
   var code="R%d"%(-i)
   tech.append([code,RADAR,"Radar Tier %d"%(-i),"Complete",1,false,code])
  else:tech.append([TECH[i][0],TECH[i][1],e.TECH[i],"Complete",1,false,TECH[i][0]])
 if e.auto_research[0] and e.ready_site(0,4):
  for i in e.tech_count():
   if i==e.NAVAL_RAIL and not e.maritime:continue
   if e.lab_position(0,i)>=0 or e.unlocked[0].has(i) or e.TECH_STAGE[i]>e.hq_tier[0]:continue
   tech.append([TECH[i][0],TECH[i][1],e.TECH[i],"Planned",0,false,TECH[i][0]])
 return [troops,tech]

func draw(h,e,y):
 var now=Time.get_ticks_msec()
 var step=clampf((now-last_time)*.012,0,1)
 last_time=now
 var next={}
 var tip=""
 var mouse=h.ui_transform.affine_inverse()*h.game.mouse
 for row in rows(e):
  if row.is_empty():continue
  var training=row[0][6] is int
  var tint=h.TEAM[0] if training else h.GOLD
  var count=mini(12,row.size())
  var area=Rect2(18,y,72+48*count+(46 if row.size()>count else 0),52)
  bounds.append(h.ui_transform*area)
  h.draw_rect(area,h.BG)
  h.draw_rect(Rect2(18,y,3,52),tint)
  h.text(Vector2(54,y+21),"TRAIN" if training else "TECH",12,tint,true)
  h.text(Vector2(54,y+39),str(row.size()),14,h.WHITE,true)
  for i in count:
   var item=row[i]
   var key=item[6]
   var x=90+i*48
   var p=Vector2(lerpf(maxf(x,slots.get(key,x)),float(x),step),y+4)
   next[key]=p.x
   var rect=Rect2(p,Vector2(44,44))
   var ink=h.TEAM[1] if item[5] else h.GREY if item[3] in ["Queued","Planned"] else tint
   var hot=rect.has_point(mouse)
   h.draw_rect(rect,h.PANEL)
   h.draw_rect(rect,h.WHITE if hot else ink,false,1)
   h.draw_texture_rect(icon(item[1]),Rect2(p+Vector2(10,2),Vector2(24,24)),false,ink)
   h.text(p+Vector2(22,38),item[0],11,h.WHITE,true)
   h.bar(p+Vector2(1,40),42,item[4],ink,3)
   if item[5]:h.text(p+Vector2(37,13),"!",13,ink,true)
   if item[3]=="Complete":h.text(p+Vector2(36,13),"✓",12,ink,true)
   if hot:tip=item[2]+"   /   "+item[3]
  if row.size()>count:
   h.text(Vector2(area.end.x-25,y+31),"+%d"%(row.size()-count),14,tint,true)
   if mouse.x>area.end.x-46 and area.has_point(mouse):tip="More orders in Strategy › Production"
  y+=56
 slots=next
 if tip!="":
  h.draw_rect(Rect2(18,y,320,30),h.BG)
  h.text(Vector2(29,y+20),tip,14,h.WHITE)
