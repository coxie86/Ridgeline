extends Node2D
const Conditions=preload("res://conditions.gd")
const Pref=preload("res://preferences.gd")
const Match=preload("res://valley.gd")
const Sea=preload("res://strait.gd")
const City=preload("res://city.gd")
const Ash=preload("res://ash.gd")
const INK=Color("101b21")
const PAPER=Color("edf3e9")
const DIM=Color("9cb1b4")
const GOLD=Color("ffcc78")
const BLUE=Color("67d8ff")
var hover=-1
var controls={}
var busy=false
func label(x,y,msg,size=16,color=PAPER):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func option(id,x,y,w,msg,active=false):
 var rect=Rect2(x,y,w,54)
 controls[id]=rect
 draw_rect(rect,GOLD if active else (Color("42585f") if id==hover else Color("23353e")))
 label(x+(11 if w<110 else 18),y+34,msg,16 if w<110 else 18,INK if active else PAPER)
 if id==hover:draw_rect(rect,PAPER,false,2)
func loc(a):
 if Match.ocean:return Vector2(398,430)+Sea.pos(a)*.053
 if Match.city:return Vector2(398,430)+City.pos(a)*.212
 if Match.crater:return Vector2(398,430)+Ash.pos(a)*Vector2(.848,.848)
 return Vector2(84+a[0]*.145,430+(a[1]-1560)*.075)
func layout():
 var k=minf(Pref.values[3]*.01,1.06)
 return Transform2D(0,Vector2.ONE*k,0,Vector2(680,400)*(1-k))
func _draw():
 draw_rect(Rect2(0,0,1360,800),INK)
 draw_set_transform_matrix(layout())
 draw_rect(Rect2(0,0,1360,800),INK)
 for i in 35:draw_line(Vector2(i*40,0),Vector2(i*40,800),Color("19272d"))
 label(65,67,"RIDGELINE    /    3D",23,GOLD)
 option(13,942,25,195,"‹   Main menu")
 label(1175,67,"V  "+ProjectSettings.get_setting("application/config/version"),16,DIM)
 draw_line(Vector2(65,95),Vector2(1290,95),Color("42545d"))
 var layout_map=Sea if Match.ocean else City if Match.city else Ash
 label(65,162,"Meridian Strait" if Match.ocean else "Riverbend" if Match.city else "Ashfall Crater" if Match.crater else "Kestrel Valley",42)
 label(66,197,"8 × 8 km    /    05 OBJECTIVES    /    02 DOCKS    /    10 RESOURCE SITES" if Match.ocean else ("2 × 2 km" if Match.city else "500 × 500 m")+"    /    05   OBJECTIVES    /    10   DEPOTS    /    04   FACILITIES" if Match.crater else "03   OBJECTIVES     /     04   DEPOTS    /    04   FACILITIES",15,DIM)
 draw_rect(Rect2(65,218,666,424),Color("18272e" if Match.crater else "30493d"))
 var rng=RandomNumberGenerator.new()
 rng.seed=791
 for i in (0 if Match.crater else 186):
  var p=Vector2(rng.randf_range(95,700),rng.randf_range(248,610))
  draw_circle(p,rng.randf_range(5,30),Color("c1986620" if Match.crater else "70ab8521"))
 if Match.crater:
  layout_map.chart(self,Vector2(398,430),Vector2.ONE*(.053 if Match.ocean else .212 if Match.city else .848))
  label(83,254,"NORTH  ↑",14,GOLD)
  label(83,568,"1.6 km" if Match.ocean else "400 m" if Match.city else "100 m",14,DIM)
  draw_line(Vector2(83,580),Vector2(167.8,580),PAPER,3)
  for i in 5:
   label(621,273+61*i,"ABCDE"[i],16,GOLD)
   label(621,293+61*i,layout_map.NAMES[i],13,PAPER)
  label(82,326,"DEPOT",13,GOLD)
  label(82,347,"Materiel",14,PAPER)
  label(82,406,"FACILITY",13,GOLD)
  label(82,427,"Fuel or power",13,PAPER)
 else:
  draw_rect(Rect2(375,218,46,424),Color("356b80"))
  for y in [265,357,430,503,595]:
   draw_line(Vector2(84,y),Vector2(710,y),Color("9b957b"),7)
   draw_line(Vector2(370,y),Vector2(426,y),PAPER,10)
 for i in (0 if Match.crater else 16):draw_line(Vector2(96+i*40,218),Vector2(96+i*40,642),Color("e4efe918"))
 for i in (0 if Match.crater else 10):draw_line(Vector2(65,250+i*40),Vector2(731,250+i*40),Color("e4efe918"))
 if Match.ocean:
  for side in 2:
   var x=398+(side*2-1)*37
   draw_circle(Vector2(x,430),7,BLUE if side==0 else Color("ff8767"))
   label(x+(-73 if not side else 14),435,"PORT",15)
 else:
  for a in (layout_map.PLANTS if Match.crater else [[1200,830],[1200,2290],[3120,830],[3120,2290]]):
   draw_rect(Rect2(loc(a)-Vector2(6,6),Vector2(12,12)),GOLD)
  if Match.crater:
   for a in layout_map.FACILITIES:
    var f=loc(a)
    draw_circle(f,13,INK)
    label(f.x-5,f.y+5,"F",15,GOLD)
  for x in ([] if Match.crater else [316,478]):
   for y in [283,577]:
    draw_circle(Vector2(x,y),13,INK)
    label(x-5,y+5,"F",15,GOLD)
  var pts=layout_map.NODES if Match.crater else [[2160,610],[2160,1560],[2160,2510]]
  for i in pts.size():
   var p=loc(pts[i])
   draw_circle(p,17,INK)
   draw_circle(p,17,PAPER,false,2,true)
   label(p.x-6,p.y+6,"ABCDE"[i],17)
  for side in 2:
   var x=loc([(-210+side*420)*(4 if Match.city else 1),0]).x-21.5 if Match.crater else 103+side*546
   draw_rect(Rect2(x,411,43,36),BLUE if side==0 else Color("ff8767"))
   label(x+8,435,"HQ",16,INK)
 label(65,677,"WEATHER",15,GOLD)
 label(65,741,"TIME OF DAY",15,GOLD)
 for i in Conditions.WEATHER.size():option(14+i,182+i*111,644,105,Conditions.WEATHER[i],Match.weather==i)
 for i in Conditions.TIMES.size():option(19+i,182+i*139,708,133,Conditions.TIMES[i],Match.time_of_day==i)
 label(794,130,"01    BATTLEFIELD",16,GOLD)
 for j in 4:
  option([0,1,23,28][j],794+j*126,144,121,["Ashfall","Kestrel","Riverbend","Meridian"][j],[Match.crater and not Match.city and not Match.ocean,not Match.crater,Match.city,Match.ocean][j])
 label(794,229,"02    STARTING ARMY",16,GOLD)
 for i in 4:option(2+i,794+i*126,243,116,["None","Small","Normal","Large"][i],Match.size_choice==i)
 label(794,331,"Population per side",15,GOLD)
 for i in Match.CAPS.size():
  var x=967+i*82
  var rect=Rect2(x,302,77,36)
  controls[24+i]=rect
  var chosen=Match.cap==Match.CAPS[i]
  draw_rect(rect,GOLD if chosen else Color("42585f" if hover==24+i else "23353e"))
  label(x+15,326,str(Match.CAPS[i]),16,INK if chosen else PAPER)
 label(794,350,"03    STARTING MANPOWER  /  MATERIEL  /  ENERGY",16,GOLD)
 option(6,794,365,242,"Normal    260 / 430 / 160",not Match.quick)
 option(7,1047,365,242,"Quick    750 / 1250 / 500",Match.quick)
 label(794,449,"04    VICTORY CONDITION",16,GOLD)
 option(9,794,464,242,"Victory Points",not Match.hq_only)
 option(10,1047,464,242,"Annihilation",Match.hq_only)
 label(794,542,"Destroy the enemy HQ. Sectors earn +2 manpower/s." if Match.hq_only else "Reach 500 points or destroy the enemy HQ.",16,DIM)
 label(794,575,"05    VISIBILITY",16,GOLD)
 option(11,794,589,242,"Fog of war    "+("ON" if Match.start_fog else "OFF"),Match.start_fog)
 option(12,1047,589,242,"Explored map    "+("ON" if Match.start_explored else "OFF"),Match.start_explored)
 label(794,666,("Enemies need spotting" if Match.start_fog else "All enemies visible")+"   /   "+("Terrain revealed" if Match.start_explored else "Scout to reveal terrain"),15,DIM)
 option(8,794,682,495,"Preparing terrain..." if busy else "Start match                                      ENTER",true)
 label(794,766,"1,500+ population can slow large battles" if Match.cap>1000 else "N    Return to setup during a match",16,GOLD if Match.cap>1000 else DIM)
func action(id):
 if busy:return
 if id==13:get_tree().change_scene_to_file("res://Menu.tscn")
 elif id in [0,1,23,28]:
  Match.ocean=id==28
  Match.crater=id!=1
  Match.city=id==23
 elif id>=2 and id<=5:Match.size_choice=id-2
 elif id in [6,7]:Match.quick=id==7
 elif id in [9,10]:Match.hq_only=id==10
 elif id==11:Match.start_fog=not Match.start_fog
 elif id==12:Match.start_explored=not Match.start_explored
 elif id>=14 and id<19:Match.weather=id-14
 elif id>=19 and id<23:Match.time_of_day=id-19
 elif id>=24 and id<28:Match.cap=Match.CAPS[id-24]
 elif id==8:
  busy=true
  queue_redraw()
  await get_tree().process_frame
  get_tree().change_scene_to_file("res://Valley.tscn")
 queue_redraw()
func _input(e):
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ENTER:action(8)
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:action(13)
  elif e.keycode==KEY_F11:Pref.toggle(get_window(),0)
 if e is InputEventMouse:
  hover=-1
  for id in controls:
   if controls[id].has_point(layout().affine_inverse()*e.position):hover=id
  queue_redraw()
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:action(hover)
