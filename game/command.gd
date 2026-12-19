extends Node2D
var game
var buttons={}
const BG=Color("101d24f7")
const PANEL=Color("263940")
const GOLD=Color("ffd487")
const WHITE=Color("edf3ee")
const GREY=Color("adc3c3")
const TEAM=[Color("65d7ff"),Color("ff8b72"),Color("ffdc93")]
func text(p,msg,size=14,col=WHITE,center=false):
 var font=ThemeDB.fallback_font
 if center:p.x-=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 draw_string(font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func bar(p,w,percent,col,h=3):
 draw_rect(Rect2(p,Vector2(w,h)),Color("0f191d"))
 draw_rect(Rect2(p,Vector2(w*clampf(percent,0,1),h)),col)
func button(i,x,y,w,label,on=false):
 var r=Rect2(x,y,w,35)
 buttons[i]=r
 var hot=r.has_point(game.mouse)
 draw_rect(r,GOLD if on else (Color("42616c") if hot else PANEL))
 text(Vector2(x+w*.5,y+23),label,14,BG if on else WHITE,true)
func ring(p,r,col):
 var last
 for i in 49:
  var xy=game.screen(p+Vector2.from_angle(i*TAU/48)*r,.3)
  if i:draw_line(last,xy,col,2,true)
  last=xy
func _draw():
 if game==null:return
 var b=game.sim
 buttons.clear()
 if game.fog:
  var corner=game.screen(Vector2(-176,-120))
  draw_set_transform_matrix(Transform2D(game.screen(Vector2(-175,-120))-corner,game.screen(Vector2(-176,-119))-corner,corner))
  draw_texture(game.mist,Vector2.ZERO)
  draw_set_transform_matrix(Transform2D.IDENTITY)
 tactical(b)
 for i in b.points.size():
  var site=b.points[i]
  var col=TEAM[site.owner] if site.owner>=0 else GOLD
  if b.annihilation and site.owner>=0:
   var outline=PackedVector2Array()
   for j in 40:outline.append(game.screen(site.p+Vector2.from_angle(j*TAU/40)*22))
   draw_colored_polygon(outline,Color(col,.09))
  ring(site.p,4.2,col)
  var p=game.screen(site.p,4)
  draw_circle(p,14,BG)
  draw_arc(p,14,-PI/2,-PI/2+TAU*abs(site.cap),40,TEAM[0 if site.cap>0 else 1],3,true)
  text(p+Vector2(0,5),"ABCDE"[i],15,col,true)
  if b.annihilation and not site.busy:text(p+Vector2(0,-19),"SECTOR +2/s",12,col,true)
  elif b.ash and not site.busy:text(p+Vector2(0,-19),b.ash.NAMES[i],12,WHITE,true)
  if site.busy:text(p+Vector2(0,-20),"CONTESTED",12,GOLD,true)
 for depot in b.supply.depots:
  var pos=game.screen(depot.p,3)
  var col=TEAM[depot.owner] if depot.owner>=0 else GOLD
  ring(depot.p,4.2,Color(col,.7))
  draw_rect(Rect2(pos-Vector2(29,12),Vector2(58,23)),BG)
  text(pos+Vector2(0,4),"BUSY" if depot.busy else ("DEPOT" if depot.owner<0 else "+4 / s"),12,col,true)
  bar(pos+Vector2(-29,10),58,abs(depot.cap),TEAM[0 if depot.cap>0 else 1])
 for pair in game.buildings:
  var site=pair[0]
  if pair[1].visible and site.progress<1:
   var pos=game.screen(site.p,3)
   draw_rect(Rect2(pos-Vector2(39,11),Vector2(78,22)),BG)
   text(pos+Vector2(0,3),("Power" if site.index==0 else "Barracks")+" %d%%"%int(site.progress*100),11,WHITE,true)
   bar(pos+Vector2(-39,8),78,site.progress,TEAM[site.side])
 for base in b.bases:
  var p=game.screen(base.p,6)
  draw_rect(Rect2(p-Vector2(34,13),Vector2(68,26)),BG)
  text(p+Vector2(0,4),"HQ  %d%%"%ceili(base.hp*100/b.cfg.hq_health),12,TEAM[base.side],true)
  bar(p+Vector2(-34,10),68,base.hp/b.cfg.hq_health,TEAM[base.side])
 for u in game.selected:
  ring(u.p,2.1,TEAM[0])
  if u.target!=null:
   draw_dashed_line(game.screen(u.p),game.screen(u.target),GOLD,1.6,7)
   ring(u.target,.6,GOLD)
 for u in b.army:
  if game.fog and u.side and not u.seen:continue
  var pos=game.screen(u.p,1)
  var p=pos-Vector2(0,15)
  var selected=game.selected.has(u)
  var hover=game.mouse.distance_to(pos)<19
  var col=TEAM[u.side]
  var r=Rect2(p-Vector2(15,10),Vector2(30,20))
  draw_rect(r,col if selected else BG)
  text(p+Vector2(0,3),u.k,11,BG if selected else col,true)
  bar(p+Vector2(-15,7),30,u.hp/100,col)
  if u.sup>8:bar(p+Vector2(-15,-12),30,u.sup/100,Color("e099ff"),3)
  if u.retreat or selected or hover:
   bar(p+Vector2(-15,11),30,u.morale/100,GOLD,2)
   if hover or game.selected.size()==1 and selected:
    draw_rect(Rect2(p-Vector2(40,30),Vector2(80,19)),BG)
    text(p-Vector2(0,16),u.task,12,GOLD,true)
 if game.dragging:
  var area=Rect2(game.origin,game.mouse-game.origin).abs()
  draw_rect(area,Color("82e4ff30"))
  draw_rect(area,TEAM[0],false,2)
 draw_rect(Rect2(0,0,1360,69),BG)
 draw_rect(Rect2(0,67,1360,2),PANEL)
 text(Vector2(23,30),"RIDGELINE   /   3D",18)
 text(Vector2(24,51),("ASHFALL CRATER" if b.ash else "KESTREL VALLEY")+"   /   0.7.0",12,GREY)
 for s in 2:
  var x=[360,820][s]
  var fraction=b.bases[s].hp/b.cfg.hq_health if b.annihilation else b.scores[s]/b.cfg.victory_points
  var value="HQ %d%%"%ceili(fraction*100) if b.annihilation else "%03d"%int(b.scores[s])
  text(Vector2(x+90,30),["BLUE   ","RED   "][s]+value,19,TEAM[s],true)
  bar(Vector2(x,42),180,fraction,TEAM[s],5)
 text(Vector2(680,27),"%02d : %02d"%[int(b.clock/60),int(b.clock)%60],18,WHITE,true)
 text(Vector2(680,49),"ANNIHILATION   /   DESTROY HQ" if b.annihilation else "%d VP  /  DESTROY HQ"%int(b.cfg.victory_points),12,GREY,true)
 button(8,1080,17,84,"Overview")
 button(7,1172,17,53,"%d×"%game.rate)
 button(6,1233,17,107,"Deploy" if b.clock==0 else ("Resume" if game.paused else "Pause"),game.paused)
 draw_rect(Rect2(0,706,1360,94),BG)
 text(Vector2(21,732),"BLUE COMMAND",13,TEAM[0])
 var label="%d squads selected"%game.selected.size()
 if game.selected.size()==1:
  var u=game.selected[0]
  label="%s %02d   /   %s"%[u.k,u.id,u.task]
 text(Vector2(21,759),label,18)
 for i in 4:button(i,275+107*i,723,99,["1   North","2   Centre","3   South","4   All"][i])
 button(4,730,723,115,"F   Auto")
 button(5,853,723,115,"R   Refit")
 var cue="Left click or drag to select"
 if b.ash:
  var ground=game.ground(game.mouse)
  if abs(ground.x)<152 and abs(ground.y)<96:
   var kind="Ash"
   if b.ash.roads.has(ground.round()):kind="Road"
   if b.ash.shelter.has(ground.round()):kind="Terrain cover"
   if not b.passable(ground):kind="Blocked"
   cue="%s   /   Elevation %+.1f"%[kind,b.ash.height(ground)]
 text(Vector2(995,735),cue,14)
 text(Vector2(995,755),"Right click to advance and engage",14,GREY)
 text(Vector2(22,786),"WASD   Pan      •      Wheel   Zoom      •      Q / E   Rotate      •      T / G   Tilt      •      Space   Pause      •      Shift   Add      •      Esc   Clear      •      N   Setup      •      M   Sound      •      F11   Fullscreen",13,GREY)
 if b.victor<0:
  var e=b.supply
  button(10,195,16,148,"B   Base   %d cr"%int(e.cash[0]),game.economy)
  if b.clock==0:button(49,20,121,178,"Match setup")
  button(15,20,80,132,"P   Platoons",game.roster)
  button(50,20,164,132,"Defences",game.build_menu)
  if game.build_menu:
   for i in 6:button(51+i,20,205+39*i,172,b.WORKS[i]+"   "+str(b.COST[i]))
  if game.economy:panel(e)
  elif game.roster:roster_panel(b)
 if b.victor>=0:
  draw_rect(Rect2(455,325,450,147),BG)
  text(Vector2(680,366),"VICTORY" if not b.victor else "DEFEAT",29,TEAM[b.victor],true)
  text(Vector2(680,396),b.reason,16,WHITE,true)
  button(9,595,415,170,"New match",true)
 elif game.age<game.expiry or game.paused:
  var msg=game.notice if game.age<game.expiry else ("SPACE   /   Deploy forces    •    Squads advance automatically" if b.clock==0 else "PAUSED   /   Give orders, then press Space")
  draw_rect(Rect2(450,652,460,35),BG)
  text(Vector2(680,675),msg,14,GOLD,true)

func panel(e):
 draw_rect(Rect2(980,76,368,622),BG)
 text(Vector2(1000,108),"BASE COMMAND",19,WHITE)
 text(Vector2(1280,108),"+%d cr/s"%int(e.income(0)),15,GOLD,true)
 text(Vector2(1000,135),"%d credits    /    %d of %d population"%[e.cash[0],e.pop(0),e.cfg.population],15,GREY)
 text(Vector2(1000,163),"Hold orange depots for +4 cr/s each.",14)
 button(11,1000,180,156,"Auto build "+("ON" if e.auto_build[0] else "OFF"),e.auto_build[0])
 button(12,1165,180,166,"Auto recruit "+("ON" if e.auto_train[0] else "OFF"),e.auto_train[0])
 text(Vector2(1000,245),"ENGINEERS    /    %d barracks online"%e.online(0),14,GREY)
 for i in 3:
  var site=e.yards[0][i]
  var status=str(int(e.cfg.plant_cost if i==0 else e.cfg.barracks_cost))+" cr"
  if site.paid:
   status="Built" if site.progress>=1 else ("Waiting for engineer" if site.worker<0 else "%d%%"%int(site.progress*100))
  button(40+i,1000,256+i*41,331,e.POSTS[i]+"    /    "+status)
 text(Vector2(1000,405),"RECRUIT",14,GREY)
 button(13,1123,383,208,"Send to   /   "+["Auto","A North","B Centre","C South"][game.lane+1])
 for i in e.TYPES.size():
  var k=e.TYPES[i]
  button(20+i,995+(i%3)*116,428+floor(i/3.0)*41,112,["Rifle","MG","Eng","Light","Heavy","Sniper","Mortar","AT","Medic","IFV","Artillery"][i]+"  "+str(int(e.cfg.units[k].cost)))
 button(14,1190,595,140,"Refund last")
 var q=e.queues[0]
 text(Vector2(1000,618),"TRAINING    /    %d orders"%q.size(),14,GREY)
 if q.is_empty():
  text(Vector2(1000,650),"Ready" if e.online(0)>0 else "Build a plant and barracks to begin.",15)
 for i in min(3,q.size()):
  var item=q[i]
  text(Vector2(1000,648+i*19),"%s   /   %s    →    %s"%[("Auto" if item.auto else "Manual"),item.k,"ABC"[item.lane]],14)
  text(Vector2(1261,648+i*19),"%ds"%ceili(item.left) if i<e.online(0) else "Waiting",14,GOLD)

func tactical(b):
 for a in b.points+b.supply.depots:
  if b.priorities.get(a.p,1)!=1:text(game.screen(a.p,3)+Vector2(28,-15),["LOW","","HIGH","CRIT","MAX"][b.priorities[a.p]],12,GOLD,true)
 for a in b.posts:
  if a.hp<=0 or (game.fog and a.side and (a.i==0 or not b.visible_at(a.p))):continue
  var pt=game.screen(a.p,2)
  if game.mouse.distance_to(pt)<24:
   text(pt,b.WORKS[a.i],13,GOLD,true)
   ring(a.p,b.REACH[a.i],GOLD)
 for w in b.wounded:
  if w.side and game.fog:continue
  var pos=game.screen(w.p,1.6)
  text(pos,"+" if w.stable else "+%d"%ceili(w.left),14,Color("72f5bc") if w.stable else GOLD,true)
 for v in b.vans:
  if game.van_models.has(v.id) and game.van_models[v.id].visible:
   var pos=game.screen(v.p,3.3)
   if game.cam.size>75 or game.mouse.distance_to(pos)<30:
    draw_circle(pos,8,BG)
    text(pos+Vector2(0,5),"+",16,Color("82f6bd"),true)
   if game.mouse.distance_to(pos)<30:text(pos-Vector2(0,13),"Returning" if v.loaded else "Collecting",12,WHITE,true)
 if game.cam.size<125:
  for w in b.walls:
   if w.side!=-1 or w.hp<=0:continue
   var pos=game.screen(w.p,3.7)
   if game.mouse.distance_to(game.screen(w.p,1))<30:
    text(pos,"Garrison  %d%%"%ceili(100*w.hp/220),14,GOLD,true)
   elif game.selected.size()==1 and game.selected[0].k in ["MG","ENG","AT","SNP","RIF"]:
    text(pos,"⌂",17,GOLD,true)
 for h in b.hospitals:
  if game.fog and h.side and not b.visible_at(h.p):continue
  text(game.screen(h.p,3),"+ HOSPITAL",12,TEAM[h.side],true)
 for u in game.selected:
  if u.mark!=null:
   draw_dashed_line(game.screen(u.p),game.screen(u.mark),GOLD,2,6)
   ring(u.mark,2,GOLD)
  if u.k=="MG":
   for angle in [-.65,.65]:draw_line(game.screen(u.p),game.screen(u.p+u.dir.rotated(angle)*u.stats.range),GOLD,1.5)
  if u.k in ["ART","MTR"]:ring(u.p,u.stats.range,Color(GOLD,.5))
 for cl in b.smoke:
  if game.fog and not b.visible_at(cl.p) and not b.army.any(func(u):return u.side==0 and cl.p.distance_to(u.p)<14):continue
  for i in 16:
   var r=Vector2.from_angle(i*2.4+b.clock*.23)*(i%5)*.58
   draw_circle(game.screen(cl.p+r,.75+i%3*.34),game.cam_scale()*1.25,Color("dae2e55a"))
 for r in b.rounds:
  var t=clampf((b.clock-r.time)/(r.end-r.time),0,1)
  var p=r.start.lerp(r.p,t)
  var alt=1+sin(t*PI)*{"ART":13.0,"FRAG":3.0,"AT":.24,"MTR":10.0}[r.k]
  var col=TEAM[r.side]
  if not game.fog or b.visible_at(p):
   var xy=game.screen(p,alt)
   if r.k!="FRAG":
    var arc={"ART":13.0,"MTR":10.0,"AT":.24}[r.k]
    var rad=game.cam_scale()
    for i in range(1,33):
     var age=i*.020
     var f=t-age/(r.end-r.time)
     if f<0:break
     var trail=r.start.lerp(r.p,f)
     if game.fog and i%4==3 and not b.visible_at(trail):break
     var center=game.screen(trail+Vector2(.45*age,0),1+sin(f*PI)*arc+age*.7)
     draw_circle(center,max(1.4,rad*(.12+age*.46)),Color(.88,.85,.78,(1-age*1.46)*.51))
    draw_circle(xy,max(4,rad*.38),Color("ff8b3655"))
   draw_circle(xy,3.5,GOLD)
   draw_circle(xy,1.8,Color.WHITE)
  if r.k!="AT" and (not game.fog or r.side==0 or b.visible_at(r.p)):
   ring(r.p,r.radius,col)
   var pt=game.screen(r.p)+Vector2(0,23)
   draw_rect(Rect2(pt-Vector2(42,14),Vector2(84,20)),BG)
   text(pt,r.k+" %.1fs"%(r.end-b.clock),13,col,true)
 for hit in game.effects:
  burst(hit[0],b.clock-hit[1])

func burst(p,t):
 var size=game.cam_scale()
 var origin=game.screen(p,.25)
 var seed_angle=p.x+p.y*3
 if t<.48:
  var fade=1-t/.48
  draw_circle(origin,size*(1+t*7),Color(1,.42,.08,fade*.36))
  draw_arc(origin,size*(.35+t*8),0,TAU,32,Color(1,.78,.45,fade*.85),2,true)
 for i in 15:
  var direction=Vector2.from_angle(seed_angle+i*2.4)
  var dt=max(0,t-(i%4)*.036)
  var wind=Vector2(dt*.83,dt*.17)
  var loc=p+direction*(.28+sqrt(dt)*(.6+i%4*.37))+wind
  var smoke=game.screen(loc,.5+dt*(1.1+i%3*.66))
  var shade=.17+.042*(i%5)+dt*.065
  draw_circle(smoke,size*(.33+.68*sqrt(dt)),Color(shade,shade*.96,shade*.9,(1-t/2.6)*.45))
  if t<.38:
   var heat=1-t/.38
   draw_circle(smoke,size*(.32+heat*.48),Color(1,.26+.52*heat,.08,heat))
  var h=(5.4+i%6)*t-10*t*t
  if h>0:
   var piece=p+direction*t*(3+i%5)
   var pos=game.screen(piece,h)
   var tail=game.screen(piece-direction*.23,h-(5.4+i%6-20*t)*.044)
   draw_line(tail,pos,Color("ffd37a" if i%3==0 else "352b26"),clampf(.13*size,1,4),true)
 if t<.22:draw_circle(origin,size*(1-t/.22),Color("fff9cd"))

func roster_panel(b):
 var groups=b.teams.filter(func(t):return t.side==0)
 var pages=max(1,ceili(groups.size()/10.0))
 game.page=mini(game.page,pages-1)
 draw_rect(Rect2(980,76,368,622),BG)
 text(Vector2(999,108),"PLATOONS    /    %d"%groups.size(),19)
 text(Vector2(999,132),"Select a formation to give group orders.",14,GREY)
 for i in 10:
  var j=game.page*10+i
  if j>=groups.size():break
  var t=groups[j]
  var codes=[]
  for u in t.members:codes.append(u.k)
  var lane="ABC"[t.members[0].lane]
  if t.members.any(func(u):return u.lane!=t.members[0].lane):lane="*"
  button(100+t.id,994,147+i*41,338,"%s %02d   %s   /   %s"%[lane,t.id,t.role," ".join(codes)],t.members.all(func(u):return game.selected.has(u)))
 button(16,994,561,80,"Prev")
 text(Vector2(1160,583),"%d / %d"%[game.page+1,pages],14,GREY,true)
 button(17,1250,561,82,"Next")
 text(Vector2(1000,620),"MAP VISIBILITY    /    player view only",13,GREY)
 button(18,994,636,152,"Fog "+("ON" if game.fog else "OFF"),game.fog)
 button(19,1155,636,177,"Exploration "+("ON" if game.explore else "OFF"),game.explore)
