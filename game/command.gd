extends Node2D
var work_strip=preload("res://queue_hud.gd").new()
var game
const Pref=preload("res://preferences.gd")
var ui_transform=Transform2D.IDENTITY
func anchored(anchor,k):
 var scale_xy=Vector2(k,k)
 return Transform2D(0,scale_xy,0,anchor*(Vector2.ONE-scale_xy))

func mini_transform():
 return anchored(Vector2(1360,800),Pref.values[3]*.01)

func mini_rect():
 if game.radar_level==0:return Rect2()
 return mini_transform()*MINI

func panel_transform():
 return anchored(Vector2(1360,379),minf(Pref.values[3]*.01,1.0))

func strip(bottom):
 var k=Pref.values[3]*.01
 var anchor=Vector2(680,800 if bottom else 0)
 var size=Vector2(minf(1,k),k)
 return Transform2D(0,size,0,anchor*(Vector2.ONE-size))

func section(transform_value=Transform2D.IDENTITY):
 ui_transform=transform_value
 draw_set_transform_matrix(ui_transform)

func over_ui(pos):
 for area in work_strip.bounds:
  if area.has_point(pos):return true
 var k=Pref.values[3]*.01
 if pos.y<72*k or pos.y>800-95*k:return true
 if game.facility>=0 or game.construction:
  if (panel_transform()*Rect2(980,76,368,622)).has_point(pos):return true
 elif mini_rect().has_point(pos):return true
 for rect in buttons.values():
  if rect.has_point(pos):return true
 return false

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
func button(i,x,y,w,label,on=false,height=35):
 var r=Rect2(x,y,w,height)
 buttons[i]=ui_transform*r
 var hot=buttons[i].has_point(game.mouse)
 if i==5 and game.selected.any(func(v):return not v.tank):
  draw_rect(r,Color("d63f43") if hot else Color("a82530"))
  text(Vector2(x+w*.5,y+23),"R  Retreat",14,WHITE,true)
  return
 draw_rect(r,GOLD if on else (Color("42616c") if hot else PANEL))
 text(Vector2(x+w*.5,y+23),label,14,BG if on else WHITE,true)
func ring(p,r,col):
 var last
 for i in 49:
  var xy=game.screen(p+Vector2.from_angle(i*TAU/48)*r,.3)
  if i:draw_line(last,xy,col,2,true)
  last=xy
func facing_preview():
 if game.facing_press_group.is_empty():return
 var anchor=map_xy(game.facing_press_dest) if game.facing_map else game.screen(game.facing_press_dest)
 var delta=game.mouse-game.facing_press_pos
 draw_arc(anchor,9,0,TAU,32,GOLD,2,true)
 if delta.length()<10:return
 var axis=delta.normalized()
 var tip=anchor+axis*clampf(delta.length(),36,125)
 var back=tip-axis*15
 var side=axis.orthogonal()*8
 draw_line(anchor,back,BG,6,true)
 draw_line(anchor,back,GOLD,3,true)
 draw_colored_polygon(PackedVector2Array([tip,back+side,back-side]),GOLD)
 if game.facing_press_group.any(func(u):return u.k=="MG"):
  var direction=map_point(game.mouse)-map_point(game.facing_press_pos) if game.facing_map else game.plane_point(game.mouse)-game.plane_point(game.facing_press_pos)
  for angle in [-.65,.65]:
   var edge=direction.normalized().rotated(angle)
   var projected=edge if game.facing_map else game.screen(game.facing_press_dest+edge)-anchor
   draw_dashed_line(anchor,anchor+projected.normalized()*86,Color(GOLD,.8),2,6)

func _draw():
 if game==null:return
 var b=game.sim
 buttons.clear()
 work_strip.bounds.clear()
 section()
 if game.strategy:
  strategic(b)
  facing_preview()
  return
 environment_fx(b)
 if game.fog or game.explore:
  var size_factor=16 if b.ocean else 4 if b.city else 1
  var corner=game.screen(Vector2(-252,-280)*size_factor)
  draw_set_transform_matrix(Transform2D(game.screen(Vector2(-251,-280)*size_factor)-corner,game.screen(Vector2(-252,-279)*size_factor)-corner,corner))
  if game.fog:draw_texture(game.mist,Vector2.ZERO)
  if game.explore:draw_texture(game.shroud,Vector2.ZERO)
  draw_set_transform_matrix(Transform2D.IDENTITY)
 game.damage.draw(self)
 weapon_effects()
 strike_effects(b)
 for r in b.drones:
  if not b.drone_visible(r,game.fog):continue
  var centre=game.screen(r.p,b.drone_height(r))
  draw_arc(centre,9,0,TAU,20,TEAM[r.side],1.5)
  if r.has("mine"):
   if r.mine=="armed":
    ring(r.p,b.MINE_RADIUS,Color(TEAM[r.side],.75 if r.side else .45))
    text(centre+Vector2(0,-12),"MINE DETECTED" if r.side else "Cloaked",13,GOLD if r.side else WHITE,true)
   elif r.mine=="pursuit":
    text(centre+Vector2(0,-12),"MINE",14,GOLD,true)
   elif not r.side:ring(r.goal,b.MINE_RADIUS,GOLD)
   continue
  if not r.side:
   if r.active:
    ring(r.p,b.UAV_RADIUS,Color(TEAM[0],.5))
    text(centre+Vector2(0,-12),"UAV %ds"%ceili(r.until-b.clock),13,WHITE,true)
   elif r.k=="AT":
    ring(r.goal,2,GOLD)
    text(centre+Vector2(0,-12),"AT",13,GOLD,true)
   elif not r.scout:ring(r.goal,b.STRIKE_RADIUS,GOLD)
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
  if not b.ash and not site.busy:text(p+Vector2(0,-19),"+2 MP/s",12,col,true)
  elif b.ash and not site.busy:text(p+Vector2(0,-19),b.ash.NAMES[i]+" +2 MP/s",12,WHITE,true)
  if site.busy:text(p+Vector2(0,-20),"CONTESTED",12,GOLD,true)
 for depot in b.supply.depots:
  var pos=game.screen(depot.p,5)
  if game.cam.size<105:text(pos-Vector2(0,16),depot.get("facility","Supply yard"),13,WHITE,true)
  var col=TEAM[depot.owner] if depot.owner>=0 else GOLD
  ring(depot.p,4.2,Color(col,.7))
  draw_rect(Rect2(pos-Vector2(29,12),Vector2(58,23)),BG)
  text(pos+Vector2(0,4),"BUSY" if depot.busy else b.supply.yield_text(depot),12,col,true)
  bar(pos+Vector2(-29,10),58,abs(depot.cap),TEAM[0 if depot.cap>0 else 1])
 for pair in game.buildings:
  var site=pair[0]
  if pair[1].visible and (site.progress<1 or site.kind>=3 or (not site.side and site.kind==1)):
   var pos=game.screen(site.p,3)
   draw_rect(Rect2(pos-Vector2(39,11),Vector2(78,22)),BG)
   text(pos+Vector2(0,3),"PLANNED" if site.has("invoice") else b.supply.title(site).replace("Vehicle depot","Depot")+(" %d%%"%int(site.progress*100) if site.progress<1 else ""),11,WHITE,true)
   bar(pos+Vector2(-39,8),78,site.progress,TEAM[site.side])
 for base in b.bases:
  var p=game.screen(base.p,6)
  draw_rect(Rect2(p-Vector2(34,13),Vector2(68,26)),BG)
  text(p+Vector2(0,4),"HQ  %d%%"%ceili(base.hp*100/b.cfg.hq_health),12,TEAM[base.side],true)
  bar(p+Vector2(-34,10),68,base.hp/b.cfg.hq_health,TEAM[base.side])
 if game.action>=0 and game.caster!=null:
  var a=game.caster
  var point=game.ground(game.mouse)
  if game.action==66:
   for ally in b.army:
    if not ally.side and not ally.air and ally.tank and ally.hp<100:ring(ally.p,2.2,TEAM[0])
  if game.action in [162,163,b.MINE_ACTION]:
   var reach=b.MINE_RANGE if game.action==b.MINE_ACTION else b.DRONE_RANGE
   ring(a.p,reach,GOLD)
   var radius=b.UAV_RADIUS if game.action==163 else b.STRIKE_RADIUS
   if game.action==b.MINE_ACTION:
    radius=b.MINE_RADIUS
    var error=b.mine_error(0,point)
    text(game.mouse+Vector2(16,-20),error if error!="" else ("Move to place" if a.p.distance_to(point)>reach else "Place mine"),14,GOLD)
   if game.action==162:
    var enemy=game.enemy_at(game.mouse)
    var label="Infantry strike"
    if enemy!=null:
     point=enemy.p
     if not b.drone_target(enemy):label="Invalid target"
     elif enemy.tank:
      radius=2
      label="Anti-vehicle"
    text(game.mouse+Vector2(16,-20),label,14,GOLD)
   ring(point,radius,TEAM[0] if a.p.distance_to(point)<=reach else GOLD)
  elif game.action in [61,62]:
   ring(a.p,10,GOLD)
   ring(point,3.5 if game.action==61 else 3.2,TEAM[0] if a.p.distance_to(point)<=10 else TEAM[1])
  elif game.action==63:
   if a.k=="MG":
    for rot in [-.65,.65]:draw_line(game.screen(a.p),game.screen(a.p+a.p.direction_to(point).rotated(rot)*a.stats.range),GOLD,2)
   else:
    text(Vector2(572,630),"Range %d–%d   /   %.1f"%[a.stats.minimum,a.stats.range,a.p.distance_to(point)],15,GOLD if b.in_range(a,point) else TEAM[1])
    ring(point,6.35 if a.k=="RKT" else 5.5 if a.k=="ART" else 4.2,GOLD)
  elif game.action==60:
   var contact=game.enemy_at(game.mouse)
   if contact!=null:
    ring(contact.p,2.7,TEAM[1])
    if a.k in ["RIF","HVI","SNP","MG","ENG","HT","LT","IFV"] and not contact.get("air",false):
     var distance=a.p.distance_to(contact.p)
     var aim="Beyond range"
     if distance<=a.stats.range:
      aim="Primary accuracy %d%%"%roundi(100*b.direct_accuracy(a,b.position_bonus(a),distance))
      if not b.on_roof(a) and not (contact.has("wall") and b.on_roof(contact)) and b.blocked(a.p,contact.p):aim="Line of fire blocked"
     text(Vector2(680,630),"%.0f m   /   %s"%[distance,aim],15,GOLD,true)
 for zone in b.fires:
  if not game.fog or not zone.side or b.visible_at(zone.p):
   for j in 9:
    var loc=zone.p+Vector2.from_angle(j*2.4)*sqrt(j)*2
    game.damage.burn(self,loc,.25,.9,true,j)
 for u in game.selected:
  var foe=b.contact(u)
  if foe!=null:
   ring(foe.p,2.3,TEAM[1])
   draw_dashed_line(game.screen(u.p,1),game.screen(foe.p,1),TEAM[1],2,6)
  ring(u.p,2.1,TEAM[0])
  if u.target!=null and not u.pursuit and not u.hold:
   draw_dashed_line(game.screen(u.p),game.screen(u.target),GOLD,1.6,7)
   ring(u.target,.6,GOLD)
 for u in b.army:
  if u.side and (u.get("cloaked",false) or (game.fog and not u.seen)):continue
  var pos=game.unit_screen(u)
  if not Rect2(-100,-100,1560,1000).has_point(pos):continue
  if u.air:
   var age=b.clock-u.flare_time
   if age<1.15:
    for j in 7:
     var delta=Vector2.from_angle(j*.91)*(age*4)
     var pt=game.screen(u.flare_pos+delta,u.flare_height-age*3)
     draw_line(pos,pt,Color(1,.66,.33,.35*(1-age/1.15)),2)
     draw_circle(pt,4,Color(1,.79,.37,1-age/1.15))
  var p=pos-Vector2(0,15)
  if b.inside(u) and b.walls[u.wall].get("contested",false):p.x+=19*(2*u.side-1)
  var selected=game.selected.has(u)
  var hover=game.mouse.distance_to(pos)<19
  var col=TEAM[u.side]
  var r=Rect2(p-Vector2(15,10),Vector2(30,20))
  draw_rect(r,col if selected else BG)
  text(p+Vector2(0,3),"PLS" if u.pulse else "MW" if u.get("microwave",false) else "GSS" if u.gauss else "MINI" if u.minigun else u.k,11,BG if selected else col,true)
  bar(p+Vector2(-15,7),30,u.hp/100,col)
  if u.shield:
   bar(p+Vector2(-15,-14),30,u.charge/b.supply.SHIELD_HP,Color("53effa"),3)
  if u.dig>=0:
   var center=p+Vector2(26,0)
   draw_circle(center,11,BG)
   if u.dig<4:
    draw_arc(center,8,-PI/2,-PI/2+TAU*u.dig/4,24,GOLD,2.5,true)
   else:
    var shield=PackedVector2Array()
    for offset in [Vector2(-7,-6),Vector2(7,-6),Vector2(6,3),Vector2(0,9),Vector2(-6,3)]:
     shield.append(center+offset)
    draw_colored_polygon(shield,GOLD)
    draw_line(center+Vector2(-4,-1),center+Vector2(4,-1),BG,2)
  if u.sup>8:bar(p+Vector2(-15,-12),30,u.sup/100,Color("e099ff"),3)
  if u.retreat or selected or hover:
   bar(p+Vector2(-15,11),30,u.morale/u.max_morale,GOLD,2)
   if hover or game.selected.size()==1 and selected:
    draw_rect(Rect2(p-Vector2(40,30),Vector2(80,19)),BG)
    text(p-Vector2(0,16),"Deployed" if u.dig>=4 else "Deploying" if u.dig>=0 else u.task,12,GOLD,true)
 facing_preview()
 if game.dragging:
  var area=Rect2(game.origin,game.mouse-game.origin).abs()
  draw_rect(area,Color("82e4ff30"))
  draw_rect(area,TEAM[0],false,2)
 casualty_markers(b)
 section(strip(false))
 draw_rect(Rect2(0,0,1360,69),BG)
 draw_rect(Rect2(0,67,1360,2),PANEL)
 text(Vector2(23,30),"RIDGELINE   /   3D",18)
 text(Vector2(24,51),("MERIDIAN" if b.ocean else "RIVERBEND" if b.city else "ASHFALL CRATER" if b.ash else "KESTREL VALLEY")+"   /   "+ProjectSettings.get_setting("application/config/version"),12,GREY)
 for s in 2:
  var x=[360,820][s]
  var fraction=b.bases[s].hp/b.cfg.hq_health if b.annihilation else b.scores[s]/b.cfg.victory_points
  var value="HQ %d%%"%ceili(fraction*100) if b.annihilation else "%03d"%int(b.scores[s])
  text(Vector2(x+90,30),["BLUE   ","RED   "][s]+value,19,TEAM[s],true)
  bar(Vector2(x,42),180,fraction,TEAM[s],5)
 text(Vector2(680,27),"%02d : %02d"%[int(b.clock/60),int(b.clock)%60],18,WHITE,true)
 text(Vector2(680,49),"ANNIHILATION   /   DESTROY HQ" if b.annihilation else "%d VP  /  DESTROY HQ"%int(b.cfg.victory_points),12,GREY,true)
 button(-1,1233,17,107,"Menu")
 var used=b.supply.pop(0)
 var cap=b.cfg.population
 text(Vector2(1111,28),"POP  %d / %d"%[used,cap],14,GOLD if used>=cap else WHITE,true)
 bar(Vector2(1053,42),116,float(used)/cap,TEAM[0],5)
 if game.rate!=1:text(Vector2(1190,40),"%d×"%game.rate,15,GOLD)
 if Pref.values[4]:text(Vector2(1005,40),"%d FPS"%Engine.get_frames_per_second(),11,GOLD)
 section(strip(true))
 draw_rect(Rect2(0,706,1360,94),BG)
 if game.selected.size()!=1:text(Vector2(21,732),"BLUE COMMAND",13,TEAM[0])
 var label="%d selected"%game.selected.size()
 if game.selected.size()==1:
  var u=game.selected[0]
  var capacity=133 if u.k in ["TH","IFV"] else 100
  text(Vector2(21,731),"HP %d / %d"%[ceili(u.hp*capacity/100),capacity],14,TEAM[0])
  text(Vector2(132,731),"Morale %d"%clampi(ceili(u.morale),0,int(u.max_morale)),14,GOLD)
  label="%s %02d   /   %s"%[u.k,u.id,"Silent" if u.silent else u.task]
  if u.prone:label=u.k+"   Prone"
  elif b.on_roof(u):label=u.k+"   Rooftop"
  elif b.position_bonus(u)==2:label=u.k+"   Garrisoned"
  elif u.dig>=0:label=u.k+("   Deployed" if u.dig>=4 else "   Deploy %.1fs"%(4-u.dig))
  if u.pulse:label=label.replace("RIF","Pulse")
  if u.get("microwave",false):label=label.replace("FLK","MW")
  if u.gauss:label=label.replace("HVI","Gauss")
  if u.minigun:label=label.replace("MG","MINI")
  bar(Vector2(21,765),103,u.hp/100,TEAM[0])
  bar(Vector2(132,765),90,u.morale/u.max_morale,GOLD)
 text(Vector2(21,759),label,18)
 var single=game.selected[0] if game.selected.size()==1 else null
 var vehicle=single!=null and single.tank
 if not game.selected.is_empty():
  if game.selected.any(func(v):return v.k not in ["MED","LST","4WD"]):button(60,263,723,112,"Target",game.action==60)
  button(4,384,723,102,"F  Auto")
  button(5,495,723,105,"R  Refit")
  if game.selected.all(func(v):return v.k!="MED"):button(65,609,723,100,"Hold",game.selected.all(func(v):return v.hold))
  if game.selected.any(func(v):return not v.tank):
   var command=b.deployment_action(game.selected)
   button(69,982,723,90,command,command=="Undeploy")
  if game.selected.size()==1:
   var u=game.selected[0]
   if u.k=="DRN":
    var cd=ceili(u.drone_ready-b.clock)
    button(162,718,723,91,"Strike" if cd<=0 else "Strike %ds"%cd,game.action==162)
    button(163,814,723,80,"UAV" if cd<=0 else "UAV %ds"%cd,game.action==163)
    button(164,899,723,77,"Auto" if u.auto_drone else "Manual",u.auto_drone)
   elif u.k=="RIF":
    button(61,718,723,118,"Frag  %ds"%ceili(u.frag-b.clock) if u.frag>b.clock else "Frag",game.action==61)
    button(62,845,723,127,"Smoke  %ds"%ceili(u.smoke_at-b.clock) if u.smoke_at>b.clock else "Smoke",game.action==62)
   elif u.k in ["MG","ART","MTR","RKT"]:
    button(63,718,723,184,"Face sector" if u.k=="MG" else "Bombard ground",game.action==63)
   elif u.k=="ENG":
    button(66,718,723,118,"Repair",game.action==66)
    button(90,845,723,127,"Build",game.construction)
   elif u.k=="SNP":
    button(67,718,723,127,"Weapons free" if u.silent else "Hold fire",u.silent)
    if b.supply.unlocked[0].has(b.supply.CLOAK):
     var lock=ceili(u.cloak_ready-b.clock)
     var cloak_label="Cloak %ds"%lock if lock>0 else "Cloak"
     if b.sensor_covers(1-u.side,u.p,b.DECLOAK_RADIUS):cloak_label="Sensor lock"
     button(166,850,723,126,"Decloak" if u.cloaked else cloak_label,u.cloaked)
    else:button(83,850,723,126,"Armory",false)
   elif u.k=="MED":
    button(64,718,723,150,"Treat wounded",game.action==64)
 else:text(Vector2(275,748),"Select a squad or vehicle to see its orders.",17,GREY)
 var cue="Right-drag to move and face" if not game.selected.is_empty() else "Left click or drag to select"
 if b.ash:
  var ground=game.ground(game.mouse)
  if b.in_bounds(ground):
   var kind=("Ocean" if b.ash.water(ground) else "Coast") if b.ocean else "Ash"
   if b.ash.roads.has(b.ash.cell(ground) if b.city else ground.round()):kind="Road"
   if b.ash.shelter.has(ground.round()):kind="Terrain cover"
   if b.ash.rubble.has(ground.round()):kind="Rubble • vehicles only"
   elif not b.ocean and not b.passable(ground):kind="Blocked"
   cue="%s   /   Elevation %+.1f"%[kind,b.ash.height(ground)]
 if single!=null and single.k=="DRN":
  var wait=b.supply.hq_tier[0]<3
  var title="Mine • T3" if wait else "Mine %d/%d"%[b.mine_count(0),b.MINE_LIMIT]
  button(b.MINE_ACTION,1080,723,116,title,game.action==b.MINE_ACTION)
  if b.in_tower(single):button(96,1200,723,130,"Go inside" if b.on_roof(single) else "Go to roof")
  else:text(Vector2(1204,746),"HQ Tier 3" if wait else "%d m trigger"%b.MINE_RADIUS,14,GOLD)
 elif single!=null and b.in_tower(single):
  button(96,1080,723,250,"Return inside" if b.on_roof(single) else "Move to rooftop")
 elif single!=null and single.k=="SNP":
  text(Vector2(1080,745),"Cloaked • 60% speed" if single.cloaked else "Firing locks cloak for 10s" if b.supply.unlocked[0].has(b.supply.CLOAK) else "Tier 3 • Sniper cloak",14,GOLD)
 elif single!=null and single.k=="HVI":
  text(Vector2(726,739),"Gauss rifles" if single.gauss else "Heavy rifles",15,TEAM[0])
  text(Vector2(726,758),"Armour %d%%    Max morale %d"%[roundi(100*(1-single.stats.armor)),single.max_morale],13,GREY)
  if single.gauss:
   text(Vector2(1080,740),"Gauss rifles fitted",16,GOLD)
   text(Vector2(1080,760),"Bypasses 75% of body armour",13,GREY)
  else:
   button(83,1080,723,250,"Armory   /   Gauss rifles")
 elif single!=null and single.k=="MG":
  if single.minigun:
   var state="Firing" if single.trigger and single.spin>=1 else "Spin up" if single.trigger else "Spin down" if single.spin>0 else "Standby"
   text(Vector2(1090,742),"Minigun   /   %s   %d%%"%[state,roundi(single.spin*100)],15,GOLD)
   bar(Vector2(1090,752),230,single.spin,GOLD,5)
  else:
   button(83,1080,723,250,"Armory   /   Miniguns")
 elif vehicle:
  if single.has("naval"):
   var tip="Radar escort    /    Automatic anti-air" if single.k=="DDG" else "Shift + right click on map for a salvo"
   if single.k=="CRS" and single.rail:tip="Railguns   /   Shift + right click for a salvo"
   if single.k=="GUN":tip="Dual-purpose cannon   /   Ships and shore   •   240 m"
   if single.k=="CRS":button(63,718,723,184,"Bombard ground",game.action==63)
   if single.k=="LST":tip="%d/4 spaces  •  %d aboard  •  %d boarding  •  Right click land to unload"%[b.Navy.used(single),single.manifest.size(),single.waiting.size()]
   text(Vector2(919 if single.k=="CRS" else 723,746),tip,15,GOLD)
  elif single.k in ["IFV","TH"]:
   var count=b.supply.passengers(single).size()
   button(36,720,723,190,"Unload here" if count else "Load nearest squad")
   if count:button(236,915,723,160,"Unload at…",game.action==236)
   text(Vector2(1084,746),"%d/2 squads • "%count+single.task,14,GOLD)
   ring(single.p,8,GOLD)
  elif single.k=="HKD":
   text(Vector2(724,746),"Hunter-killer   /   Mini %d/16  •  %d spare mags  •  "%[single.missiles,single.mags]+single.task,15,GOLD)
  elif single.air:
   if single.k=="JET":
    button(160,710,723,110,"Bomb")
    button(161,825,723,118,"Napalm")
   else:
    text(Vector2(726,746),"Missiles   %d / %d"%[single.missiles,b.Air.MISSILES],15,GOLD)
   var wait=maxi(0,ceili(single.flare_ready-b.clock))
   text(Vector2(959,746),"Flares %d/2    "%single.flares+(single.task if single.retreat else "Refit at airfield" if not single.flares else "%ds"%wait if wait else "Auto ready"),15,GOLD)
  elif single.shield:
   text(Vector2(932,740),"Shield %d / 60"%ceili(single.charge),14,TEAM[0])
   bar(Vector2(932,752),150,single.charge/b.supply.SHIELD_HP,Color("53effa"),4)
   if single.rail:text(Vector2(1120,744),"Railgun fitted",15,GOLD)
   elif single.k=="HT":button(83,1100,723,225,"Armory   /   Railguns")
  else:button(83,1080,723,250,"Armory   /   Equipment")
 elif game.selected.size()==1 and game.selected[0].k=="RIF":
  button(68,1080,723,190,"Manual grenades" if b.reserve_grenades else "Auto grenades",b.reserve_grenades)
  text(Vector2(1276,746),"All rifles",14,GREY)
 else:
  text(Vector2(1080,735),cue,14)
  text(Vector2(1080,755),"Right click an enemy to focus fire",14,GREY)
 if game.selected.size()==1:
  unit_stats(game.selected[0],b)
 else:text(Vector2(22,786),"WASD   Pan      •      Wheel   Zoom      •      Q / E   Rotate      •      T / G   Tilt      •      Shift   Add      •      Esc   Clear      •      N   Setup      •      M   Sound      •      F11   Fullscreen",13,GREY)
 section(strip(false))
 if b.victor<0:
  var e=b.supply
  text(Vector2(200,64),"Unlimited" if e.infinite else "MP %d   MAT %d   EN %d"%[e.stock[0].x,e.stock[0].y,e.stock[0].z],11,GOLD)
  button(10,195,16,148,"B   Strategy")
  if b.clock==0:button(49,20,84,150,"Match setup")
  section(anchored(Vector2.ZERO,Pref.values[3]*.01))
  work_strip.draw(self,e,126 if b.clock==0 else 78)
 if game.radar_level>0 and game.facility<0 and not game.construction:
  section(mini_transform())
  draw_mini(b)
 section()
 if game.action==90:
  var point=game.ground(game.mouse)
  var tint=GOLD if b.site_error(point,game.placing)=="" else TEAM[1]
  if game.placing>=10 and game.placing!=15:preview_pad(point,tint,false)
  else:ring(point,3,tint)
  if game.placing==16:ring(b.bases[0].p,95,GOLD)
  if game.placing==6:ring(point,b.CLINIC_RADIUS,TEAM[0])
  if game.placing==15:ring(point,b.Air.RANGE,GOLD)
  if game.placing<10:
   if b.REACH[game.placing]:ring(point,b.REACH[game.placing],GOLD)
   if game.placing==b.SENSOR_MAST:ring(point,b.DECLOAK_RADIUS,Color("cdaaff"))
   if b.MIN_REACH[game.placing]:ring(point,b.MIN_REACH[game.placing],TEAM[1])
 if game.construction:
  section(panel_transform())
  build_panel(b)
 elif game.facility>=0:
  if game.facility==b.supply.HQ:ring(b.bases[0].p,10,GOLD)
  else:ring(b.supply.yards[0][game.facility].p,4,GOLD)
  section(panel_transform())
  panel(b.supply)
 section()
 if b.victor>=0:
  draw_rect(Rect2(455,325,450,147),BG)
  text(Vector2(680,366),"VICTORY" if not b.victor else "DEFEAT",29,TEAM[b.victor],true)
  text(Vector2(680,396),b.reason,16,WHITE,true)
  button(9,595,415,170,"New match",true)
 elif game.age<game.expiry or game.action>=0:
  var msg=game.notice
  draw_rect(Rect2(450,652,460,35),BG)
  text(Vector2(680,675),msg,14,GOLD,true)

 elif show_reports and not b.response.history.is_empty() and b.clock-b.response.history[0].time<3:
  draw_rect(Rect2(450,652,460,35),BG)
  text(Vector2(680,675),b.response.history[0].text,14,GOLD,true)
 if game.action==161 and game.napalm_start!=null:
  var begin=game.napalm_start
  var end=begin+(game.ground(game.mouse)-begin).limit_length(90)
  draw_line(game.screen(begin),game.screen(end),Color(1,.45,.15,.45),maxf(3,game.cam_scale()*22),true)
 if game.zoom_steps>0 and Time.get_ticks_msec()-game.last_limit<1250:
  text(Vector2(680,642),"Keep scrolling out for Strategy  •  %d more"%(5-game.zoom_steps),18,GOLD,true)
 if game.menu_open:
  buttons.clear()
  draw_rect(Rect2(0,0,1360,800),Color(0.02,.05,.07,.64))
  section(anchored(Vector2(680,400),Pref.values[3]*.01))
  draw_rect(Rect2(500,248,360,304),BG)
  draw_rect(Rect2(500,248,360,3),GOLD)
  text(Vector2(680,293),"MATCH MENU",22,WHITE,true)
  button(-1,530,316,300,"Back to battle",true)
  button(-2,530,366,300,"Restart game")
  button(-3,530,411,300,"End game")
  button(-4,530,456,300,"Exit game")
  text(Vector2(680,528),"Esc   /   Close menu",13,GREY,true)
  section()

func unit_stats(u,b):
 var stats=u.stats
 var people="Jet" if u.k=="JET" else "Gunship" if u.k=="AH" else "Transport" if u.k=="TH" else "Railgun" if u.rail else "Vehicle" if u.tank else "%d / %d troops"%[ceili(u.hp*stats.troops/100),stats.troops]
 if u.k in ["HKD","UGV","FLK"]:people=u.stats.title
 if u.has("naval"):people=b.Navy.TITLES[b.Navy.TYPES.find(u.k)]
 var reach="%d–%d"%[stats.get("minimum",0),stats.range]
 var reload=stats.reload*(.85 if u.tank and b.supply.unlocked[u.side].has(3) else 1.0)
 var weapon="Damage %.1f    Range %s    Reload %.2fs"%[stats.damage,reach,reload]
 if u.get("microwave",false):weapon="3 × 8.5  •  165 m  •  "+("Cooling %.1fs"%u.cd if u.heat>=1 else "Heat %d%%"%roundi(u.heat*100))
 if u.k=="4WD":weapon="Unarmed • 215 m vision • Captures objectives"
 if u.k=="CRS":weapon="%s  •  3 × %d damage  •  %d m  •  %ds"%["Railguns" if u.rail else "Guns",stats.damage,stats.range,stats.reload]
 if u.k=="RIF":weapon="%s   Dmg %.1f   %d m   Hit %d–%d%%"%["Pulse" if u.pulse else "Rifle",stats.damage,stats.range,roundi(100*b.direct_accuracy(u,b.position_bonus(u),0)),roundi(100*b.direct_accuracy(u,b.position_bonus(u),stats.range))]
 if u.minigun:weapon="Damage %.2f    Range %s    20 rounds/s"%[stats.damage,reach]
 if u.k in ["TH","IFV"]:weapon="%d/2 squads  •  Right-click infantry to load"%b.supply.passengers(u).size()
 if u.k=="HT":weapon="%s %d m  /  %s %d m"%["Railgun" if u.rail else "AP cannon",stats.range,"Heavy pulse" if u.rail else "MG",b.secondary_range(u)]
 if u.k=="HKD":weapon=("Pulse" if u.pulse else "Gun")+" • Mini missiles %d/16 • %d spare mags"%[u.missiles,u.mags]
 if u.k=="JET":weapon="Fuel %d%%  •  %d missiles / %d bombs"%[ceili(100*u.fuel/u.capacity),u.missiles,u.bombs]
 if u.k=="AH":weapon=("Laser" if u.get("laser",false) else "MG")+" 84 m   /   Missiles 140 m   /   Damage 32"
 if u.k=="MED":weapon="Stabilise %ds    •    Treat on site 3s"%(2 if b.supply.unlocked[u.side].has(2) else 3)
 text(Vector2(21,788),people,14,WHITE)
 text(Vector2(145,788),"Kills  %d"%u.record.kills,14,GOLD)
 text(Vector2(263,788),"Dealt %.1f    Taken %.1f"%[u.record.dealt,u.record.taken],14,TEAM[0])
 text(Vector2(530,788),weapon,14,WHITE)
 var info="Speed %.1f m/s   Sight %.0f   Suppr. %d%%"%[stats.speed,u.sight,u.sup]
 if u.k=="JET":info="Speed %.1f m/s   Alt %.0f m   %s"%[u.velocity.length(),u.altitude,u.task]
 if not u.air and not u.has("naval"):
  var level=u.get("supply_level",0)
  info+="   •   "+b.lines.STATUS[level]
  if level:info+=" −%d%%"%b.lines.PENALTY[level]
 text(Vector2(918,788),info,14,GREY)

var MINI=Rect2(1172,501,171,192)
var MINI_SCALE=.375
func mini_xy(p):
 return MINI.get_center()+p*MINI_SCALE

func mini_world(pos):
 return (pos-MINI.get_center())/MINI_SCALE

func draw_mini(b):
 draw_rect(MINI.grow(5),BG)
 draw_rect(MINI,Color("654e41" if b.ash else "364c3d"))
 if b.ash:
  b.ash.chart(self,MINI.get_center(),Vector2.ONE*MINI_SCALE)

 else:
  draw_rect(Rect2(MINI.get_center().x-2,MINI.position.y,4,MINI.size.y),Color("47829c"))
  for y in b.CROSSINGS:draw_line(mini_xy(Vector2(-228,y)),mini_xy(Vector2(228,y)),Color("b0a481"),1.4)
  for d in [-1,1]:draw_line(mini_xy(Vector2(180*d,-200)),mini_xy(Vector2(180*d,200)),Color("998c68"),1)
 if game.fog:draw_texture_rect_region(game.mist,MINI,fog_region,Color(1,1,1,.67))
 if game.explore:draw_texture_rect_region(game.shroud,MINI,fog_region)
 for site in b.supply.depots:
  draw_rect(Rect2(mini_xy(site.p)-Vector2.ONE*2,Vector2.ONE*4),TEAM[site.owner if site.owner>=0 else 2])
 for site in b.points:
  var p=mini_xy(site.p)
  draw_circle(p,5,BG)
  draw_circle(p,4,TEAM[site.owner if site.owner>=0 else 2],false,1.8,true)
  if site.busy:draw_circle(p,6,WHITE,false,1,true)
 for base in b.bases:
  var p=mini_xy(base.p)
  draw_rect(Rect2(p-Vector2.ONE*4,Vector2.ONE*8),TEAM[base.side])
  draw_rect(Rect2(p-Vector2.ONE*2,Vector2.ONE*4),BG)
 for u in b.army:
  if u.hp<=0 or (u.side and (u.get("cloaked",false) or (game.fog and not u.seen))):continue
  var p=mini_xy(u.p)
  if game.selected.has(u):draw_circle(p,3.8,WHITE,false,1,true)
  draw_circle(p,2.1 if u.tank else 1.45,TEAM[u.side])
 var corners=PackedVector2Array()
 for pos in [Vector2(0,69),Vector2(1360,69),Vector2(1360,706),Vector2(0,706)]:
  corners.append(mini_xy(game.plane_point(pos)))
 var bounds=PackedVector2Array([MINI.position,Vector2(MINI.end.x,MINI.position.y),MINI.end,Vector2(MINI.position.x,MINI.end.y)])
 for poly in Geometry2D.intersect_polygons(corners,bounds):
  draw_colored_polygon(poly,Color("ffffff12"))
  poly.append(poly[0])
  draw_polyline(poly,Color("ffffffcc"),1.2,true)
 draw_rect(MINI,Color("93aaae"),false,1)
 draw_circle(mini_xy(Vector2(game.focus.x,game.focus.z)),2,WHITE)

const RESEARCH_IDS=[85,86,87,88,89,37,38,93,94,39,-28,-138,-37,-501,-502,-503,-504]
func panel(e):
 draw_rect(Rect2(980,76,368,622),BG)
 var site=game.facility
 text(Vector2(1000,108),"Headquarters" if site==e.HQ else e.title(e.yards[0][site]) if site>=0 else "PRODUCTION",18,WHITE)
 text(Vector2(1280,108),"%d / %d pop"%[e.pop(0),e.cfg.population],14,GOLD,true)
 var rates=e.net_income(0)
 text(Vector2(1000,135),"MP / MAT / EN   + %.1f / %.1f / %.1f per sec"%[rates.x,rates.y,rates.z],14,GREY)
 var sea=game.sim.ocean
 for i in (6 if sea else 5):
  var w=58 if sea else 70
  button(-20 if i==5 else 95 if i==4 else 80+i,991+i*w,151,w-2,(["Base","Inf","Veh","Tech","Air","Dock"] if sea else ["Base","Infantry","Vehicles","Armory","Air"])[i],game.production_tab==i)
 var tab=0 if game.production_tab==6 and site!=e.HQ else game.production_tab
 if tab==7 and site>=0 and site!=e.HQ:
  text(Vector2(998,221),e.factory_status(0),16,GOLD)
  button(12,1165,194,165,"Auto recruit "+("ON" if e.auto_train[0] else "OFF"),e.auto_train[0])
  button(13,997,240,334,"Send to   /   "+["Auto","North","Centre","South"][game.lane+1])
  text(Vector2(1000,445),"Ground gun drone   /   Tracked, 76 m gun",14,GREY)
  text(Vector2(1000,471),"Hunter-killer   /   86 m pulse + AT missiles",14,GREY)
  text(Vector2(1000,501),"Drone teams train at the Barracks.",14,GOLD)
  for j in e.autonomous.size():
   var code=e.autonomous[j]
   var spec=e.cfg.units[code]
   var y=289+60*j
   var cap=e.unit_limit(code)
   var slots="   %d/%d"%[e.committed(0,code),cap] if cap else ""
   button(-400-j,997,y,334,"%s   •   %ds"%[spec.title,spec.seconds]+slots)
   text(Vector2(1000,y+51),e.label(e.unit_cost(code))+"   •   %d pop"%spec.pop,14,GOLD)
 elif tab==6:
  button(-31,997,200,334,"Train engineers   %ds    %d / %d"%[e.cfg.units.ENG.seconds,e.committed(0,"ENG"),e.unit_limit("ENG")])
  text(Vector2(1001,254),e.label(e.unit_cost("ENG"))+"   •   %d pop"%e.cfg.units.ENG.pop,14,GOLD)
  text(Vector2(1001,284),"HQ trains engineers without a barracks.",14,GREY)
  var level=e.hq_tier[0]
  text(Vector2(1000,325),"HEADQUARTERS    /    TIER %d OF 3"%level,16,GOLD)
  if level<3:
   var job=e.hq_work[0]
   var title="Upgrade to Tier %d    •    %ds"%[level+1,e.HQ_SECONDS[level-1]]
   if job!=null:title="Tier %d • %d%%   %s"%[level+1,int(job.progress*100),"Waiting for funds" if job.stalled else "Upgrading"]
   button(-35,997,339,334,title,job!=null)
   text(Vector2(1000,398),"MP / MAT / EN     "+e.label(e.HQ_COST[level-1]),14,GREY)
   button(-36,997,411,334,"Auto HQ upgrades   "+("ON" if e.auto_hq[0] else "OFF"),e.auto_hq[0])
  text(Vector2(1000,473),"T2   Tanks, specialists, jets and cruisers",14,WHITE)
  text(Vector2(1000,495),"T3   Drone teams and advanced weapons",14,WHITE)
  text(Vector2(1000,517),"Research railguns and pulse rifles at Armory.",14,GOLD)
 elif tab==5:
  button(-26,997,498,82,"View")
  button(-33,1083,498,92,"Auto "+("ON" if e.auto_fleet[0] and e.auto_train[0] else "OFF"),e.auto_fleet[0] and e.auto_train[0])
  button(-32,1179,498,152,"Dock "+e.label(e.split(e.price(6))))
  for i in e.FLEET.size():
   var code=e.FLEET[i]
   var spec=e.cfg.units[code]
   var y=192+i*76
   button(-27 if code=="GUN" else -21-i,997,y,334,"%s    %ds     %d / %d"%[game.sim.Navy.TITLES[i],spec.seconds,e.committed(0,code),e.unit_limit(code)])
   text(Vector2(1001,y+50),"Requires HQ Tier %d"%e.unit_stage(code) if e.unit_stage(code)>e.hq_tier[0] else e.label(e.unit_cost(code))+"   •   %d pop"%spec.pop,14,GOLD)
   text(Vector2(1001,y+68),["4 spaces   /   Squad 1   •   Vehicle 2","650 m radar   /   %d m anti-air missiles"%e.cfg.units.DDG.range,"460 m railguns   /   Three-shot salvo" if e.unlocked[0].has(e.NAVAL_RAIL) else "420 m guns   /   Three-shell salvo","240 m cannon   /   Ships and shore"][i],14,GREY)
 elif tab==0:
  button(11,995,201,162,"Auto build "+("ON" if e.auto_build[0] else "OFF"),e.auto_build[0])
  button(12,1165,201,166,"Auto recruit "+("ON" if e.auto_train[0] else "OFF"),e.auto_train[0])
  button(-34,995,235,336,"Headquarters   /   Tier %d   •   Upgrades"%e.hq_tier[0])
  for i in [0,1,3,4,5]:
   var yard=e.yards[0][i]
   var status=e.label(e.split(e.price(i)))
   if i==0:status="%d online  "%e.online(0,0)+status
   if yard.paid and i not in [0,1,3]:
    status="Built" if yard.progress>=1 else ("Waiting for engineer" if yard.worker<0 else "%d%%"%int(yard.progress*100))
   if yard.has("invoice"):status="Awaiting funds"
   button(40+i,995,270+(i-1 if i>2 else i)*35,336,e.POSTS[i]+"    /    "+status,game.placing==(16 if i==5 else 10+i))
  var tier=e.radar_tier(0)
  if tier==0:
   var site_pending=e.radar[0]!=null and e.radar[0].paid
   var radar_status=e.label(e.split(e.RADAR_PRICE)) if not site_pending else ("Awaiting funds" if e.radar[0].has("invoice") else "Building %d%%"%int(e.radar[0].progress*100))
   button(-29,995,445,336,"Radar   /   "+radar_status,game.placing==17)
  elif tier<3:
   var scan=e.scans[0]
   var status="%ds   "%e.RADAR_SECONDS[tier-1]+e.label(e.radar_cost(tier+1))
   if scan!=null:status="%ds left"%ceili(scan.left) if e.ready_site(0,e.radar[0].index) else "Offline"
   button(-30,995,445,336,("T2 Chart map   " if tier==1 else "T3 Lift fog   ")+status)
  else:text(Vector2(999,470),"Radar T3   /   Full map visibility",16,GOLD)
  button(-38,995,480,336,"Drone Factory   /   "+e.factory_status(0),game.placing==19)
  button(-39,995,515,336,"Foundry   /   "+e.factory_status(0,e.FOUNDRY),game.placing==20)
 elif tab==3:
  var ready=e.ready_site(0,4)
  text(Vector2(996,217),"Armory online" if ready else "Needs power + armory",14,WHITE if ready else GOLD)
  button(84,1175,194,155,"Auto research "+("ON" if e.auto_research[0] else "OFF"),e.auto_research[0])
  text(Vector2(998,249),"HQ TIER %d   /   ALL UNITS"%e.hq_tier[0],13,GOLD)
  var detail="Research once per match   •   MP / MAT / EN"
  for i in e.tech_count():
   if i==e.NAVAL_RAIL and not e.maritime:continue
   var owned=e.unlocked[0].has(i)
   var status="Equipped" if owned else e.label(e.split(e.PRICE[i],"tech"))
   var place=e.lab_position(0,i)
   if not owned:status="%ds  "%e.TECH_SECONDS[i]+status
   if place>=0:status="Queued #%d"%(place+1) if place else "%ds left"%ceili(e.labs[0][0].left) if ready else "Offline"
   if e.TECH_STAGE[i]>e.hq_tier[0]:status="HQ Tier %d"%e.TECH_STAGE[i]
   var id=RESEARCH_IDS[i]
   button(id,995,246+i*25,336,("Tank railguns" if i==e.RAIL else e.TECH[i])+"  /  "+status,owned or place>=0,25)
   if buttons[id].has_point(game.mouse):detail=e.BENEFIT[i]
  text(Vector2(997,690),detail,14,WHITE)
  return
 else:
  var aviation=tab==4
  var vehicles=tab==2
  var ready=e.ready_site(0,site) if site>=0 else e.online(0,3)>0 if vehicles else e.online(0)>0
  var status="Vehicle depot online" if vehicles else "%d barracks online"%e.online(0)
  if aviation:
   ready=e.ready_site(0,e.AIRFIELD)
   status="Airfield online"
   text(Vector2(999,394),"Gunships rearm after six missiles.",14,GREY)
   text(Vector2(999,418),"Both types land for repairs at 35% HP.",14,GREY)
  if site>=0:status=e.title(e.yards[0][site])+" online"
  if not ready:status="Build a powered airfield" if aviation else "Build a powered vehicle depot" if vehicles else "Orders wait for powered barracks"
  if site>=0 and not ready:status="Finish construction and power first"
  text(Vector2(998,218),status,15,WHITE if ready else GOLD)
  button(12,995,237,162,"Auto recruit "+("ON" if e.auto_train[0] else "OFF"),e.auto_train[0])
  button(13,1165,237,166,"Send to   /   "+["Auto","North","Centre","South"][game.lane+1])
  var row=0
  for i in e.TYPES.size():
   var k=e.TYPES[i]
   if (k in ["AH","TH","JET"])!=aviation or (not aviation and e.vehicle(k)!=vehicles):continue
   var title=["Rifle","MG","Engineer","Light tank","Heavy tank","Sniper","Mortar","AT","Medic","IFV","Artillery","Heavy inf","Rocket truck","Gunship","Transport","Jet","Drone team","Microwave" if e.unlocked[0].has(e.MICROWAVE) else "Flak truck","4WD"][i]
   var spec=e.cfg.units[k]
   var limit=e.unit_limit(k)
   var label="%s   %ds"%[title,spec.seconds]
   if k=="RIF":label="Rifle  %d  •  %ds"%[e.committed(0,k),spec.seconds]
   var full=false
   if limit:
    var used=e.committed(0,k)
    full=used>=limit
    label="%s  %d/%d  %s"%[title,used,limit,"Full" if full else "%ds"%spec.seconds]
    if ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>157:
     label="%s  %d/%d  %s"%[k,used,limit,"Full" if full else "%ds"%spec.seconds]
   var tier=e.unit_stage(k)
   if tier>e.hq_tier[0]:label="%s • HQ T%d"%[title,tier]
   var spacing=49 if not vehicles and not aviation else 60
   button(-505 if k=="4WD" else -40 if k=="FLK" else -24 if k=="DRN" else 53 if k=="JET" else 20+i,995+(row%2)*171,294+floor(row/2.0)*spacing,165,label,full)
   text(Vector2(1000+(row%2)*171,342+floor(row/2.0)*spacing),e.label(e.unit_cost(k))+"   •   %d pop"%spec.pop,13,GREY)
   row+=1
 var q=[]
 var active=[]
 var all_active=e.assignments(0)
 for index in e.queues[0].size():
  var order=e.queues[0][index]
  if site>=0 and order.site!=site:continue
  q.append(order)
  active.append(all_active[index])
 button(14,1190,551,140,"Refund last")
 text(Vector2(997,570),"QUEUE   /   %d"%q.size(),14,GREY)
 if q.is_empty():text(Vector2(997,614),"No training orders",15,GREY)
 var lines=[]
 for i in q.size():
  if active[i]>=0:lines.append(i)
 for i in q.size():
  if active[i]<0:lines.append(i)
 game.queue_page=clampi(game.queue_page,0,maxi(0,ceili(lines.size()/4.0)-1))
 if lines.size()>4:
  button(91,1127,546,26,"‹")
  button(92,1157,546,26,"›")
 for j in min(4,lines.size()-game.queue_page*4):
  var i=lines[j+game.queue_page*4]
  var item=q[i]
  var facility="HQ" if active[i]==e.HQ else e.title(e.yards[0][active[i]]).replace("Vehicle depot","Depot") if active[i]>=0 else "Waiting"
  text(Vector2(997,606+j*24),"%s    %s    %s"%[facility,item.k,"ABC"[item.lane]],14)
  text(Vector2(1210,606+j*24),"Stalled" if item.stalled and active[i]>=0 else "Auto" if item.auto else "Manual",13,GOLD if item.stalled else GREY)
  text(Vector2(1290,606+j*24),"%ds"%ceili(item.left),14,GOLD)

func tactical(b):
 for a in b.points+b.supply.depots:
  if b.priorities.get(a.p,1)!=1:text(game.screen(a.p,3)+Vector2(28,-15),["LOW","","HIGH","CRIT","MAX"][b.priorities[a.p]],12,GOLD,true)
 for a in b.posts:
  if a.side and a.has("invoice"):continue
  if a.hp<=0 or (game.fog and a.side and (a.i==0 or not b.visible_at(a.p))):continue
  var pt=game.screen(a.p,[.5,2.6,7,3.6,4.5,2.4,3,1,5,3,4][a.i])-Vector2(0,9)
  var hover=game.mouse.distance_to(pt)<25 or game.mouse.distance_to(game.screen(a.p))<24
  if hover and b.REACH[a.i]>0:
   ring(a.p,b.REACH[a.i],GOLD)
   if a.i==b.SENSOR_MAST:ring(a.p,b.DECLOAK_RADIUS,Color("cdaaff"))
   if b.MIN_REACH[a.i]:ring(a.p,b.MIN_REACH[a.i],TEAM[1])
  badge(pt,a,hover,b)
  if not a.has("invoice"):
   bar(pt+Vector2(-19,16),38,clampf(a.hp/(110.0 if a.has("wall_index") else 135.0),0,1),TEAM[a.side],4)
 if game.cam.size<125:
  for w in b.walls:
   if not b.enterable(w) or w.hp<=0:continue
   if not w.get("contested",false) and w.get("occupant",-1)<0 and w.side!=-1:continue
   var pos=game.screen(w.p,3.7)
   if not Rect2(-80,-120,1520,1040).has_point(pos):continue
   var owner=w.get("occupant",-1)
   if w.get("contested",false):
    text(pos-Vector2(0,17),"CONTESTED",12,GOLD,true)
   elif owner>=0 and (owner==0 or not game.fog or b.visible_at(w.p)):
    text(pos-Vector2(0,17),"AID" if w.side==-1 else "HELD",12,TEAM[owner],true)
   if w.side!=-1:continue
   if game.mouse.distance_to(game.screen(w.p,1))<30:
    text(pos,"Garrison  %d%%"%ceili(100*w.hp/220),14,GOLD,true)
   elif game.selected.size()==1 and game.selected[0].k in ["MG","ENG","AT","SNP","RIF","HVI"]:
    text(pos,"⌂",17,GOLD,true)
 for h in b.hospitals:
  if not b.clinic_active(h) or (game.fog and h.side and not b.visible_at(h.p)):continue
  if not h.side and game.selected.any(func(u):return u.k=="MED"):ring(h.p,b.CLINIC_RADIUS,TEAM[0])
  text(game.screen(h.p,3),"+ HOSPITAL",12,TEAM[h.side],true)
 for u in game.selected:
  if u.mark!=null:
   draw_dashed_line(game.screen(u.p),game.screen(u.mark),GOLD,2,6)
   ring(u.mark,2,GOLD)
  if u.k=="MG":
   for angle in [-.65,.65]:draw_line(game.screen(u.p),game.screen(u.p+u.dir.rotated(angle)*u.stats.range),GOLD,1.5)
  if u.k=="GUN":
   ring(u.p,u.stats.range,TEAM[0])
  if u.k=="DDG":
   ring(u.p,u.stats.range,GOLD)
   ring(u.p,u.sight,TEAM[0])
  if u.stats.has("minimum"):
   ring(u.p,u.stats.range,Color(GOLD,.5))
   if u.stats.minimum>0:ring(u.p,u.stats.minimum,TEAM[1])
 for cl in b.smoke:
  if game.fog and not b.visible_at(cl.p) and not b.army.any(func(u):return u.side==0 and cl.p.distance_to(u.p)<14):continue
  game.damage.screen_smoke(self,cl)
 for r in b.rounds:
  if b.clock<r.time:continue
  var elapsed=game.weapons.trail_time(game,r,b.clock-r.time+game.accumulator)
  var pos=b.flight_position(r,elapsed)
  var p=Vector2(pos.x,pos.z)
  var col=TEAM[r.side]
  if not game.fog or b.visible_at(p) or (r.get("aerial",false) and r.side==0):
   var xy=game.cam.unproject_position(pos)
   if masked(pos):continue
   if r.k=="RAIL":
    var last=xy
    for j in range(1,10):
     var trail=b.flight_position(r,elapsed-j*.012)
     if game.fog and r.side and not b.visible_at(Vector2(trail.x,trail.z)):break
     var end=game.cam.unproject_position(trail)
     if masked(trail):
      last=end
      continue
     draw_line(last,end,Color(.13,.62,1.0,(10-j)*.06),6,true)
     draw_line(last,end,Color(.72,.96,1.0,(10-j)*.11),2,true)
     last=end
   if r.k in ["AT","ART","MTR","FLAK"]:
    var rad=game.cam_scale()
    var rocket=r.rocket
    for i in range(1,33):
     var age=i*.020
     if age>elapsed:break
     var trail=b.flight_position(r,elapsed-age)
     var center=game.cam.unproject_position(trail)
     if not Rect2(-120,-120,1600,1040).has_point(center):continue
     if game.fog and not (r.get("aerial",false) and r.side==0) and not b.visible_at(Vector2(trail.x,trail.z)):break
     if masked(trail):continue
     game.damage.cloud(self,center+Vector2(age*rad*.56,age*rad*.17*sin(i)),max(1.4,rad*(.16+age*.83)),Color(.92,.91,.89,(1-age*1.46)*(.83 if rocket else .34)),i)
    var tail=game.cam.unproject_position(b.flight_position(r,elapsed-.035))
    draw_line(tail,xy,Color("ffac44") if rocket else GOLD,3,true)
    draw_circle(xy,max(4,rad*.28),Color("ff8b3655"))
   draw_circle(xy,3.5,Color("56ceff") if r.k=="RAIL" else GOLD)
   draw_circle(xy,1.8,Color.WHITE)
  if r.k not in ["AT","SMOKE","FLAK"] and (not game.fog or r.side==0 or b.visible_at(r.p)):
   if r.has("salvo") and r.salvo!=0:continue
   var aim=r.get("aim",r.p)
   ring(aim,6.35 if r.has("salvo") else r.radius,col)
   var pt=game.screen(aim)+Vector2(0,23)
   draw_rect(Rect2(pt-Vector2(42,14),Vector2(84,20)),BG)
   text(pt,("RKT" if r.rocket else r.k)+" %.1fs"%(r.end-b.clock),13,col,true)
 for spray in game.sprays:water_spray(spray,b.clock-spray.time)
 for hit in game.effects:
  if hit.size()>3 and hit[3]:
   var age=b.clock-hit[1]
   if age<.6:game.damage.puff(self,game.screen(hit[0],hit[4] if hit.size()>4 else b.Air.HEIGHT),maxf(6,game.cam_scale())*(1+age*3),Color(1,.55,.16,1-age/.6))
  elif hit.size()>2 and hit[2]:artillery_blast(hit[0],b.clock-hit[1])
  else:burst(hit[0],b.clock-hit[1])

# Project a spreading surface ring, a foamy column and ballistic droplets.
func water_spray(spray,age):
 var s=spray.size
 var t=age/(1.35*sqrt(s))
 var p=spray.p
 var center=game.screen(p)
 if t>=1 or not Rect2(-300,-300,1960,1400).has_point(center):return
 var px=maxf(2,game.cam_scale())*s
 var fade=1-t
 ring(p,s*(.4+5*sqrt(t)),Color(.68,.94,1,.72*fade))
 game.damage.puff(self,center,px*(1+t*4),Color(.78,.96,1,.82*fade))
 var height=s*4.8*maxf(0,1-pow((t-.28)/.32,2))
 if height>0:
  for j in 6:
   var h=j*.18
   game.damage.cloud(self,game.screen(p,height*h),px*(1.65-h+.5*t),Color(.86,.97,1,.78*fade),j%4)
 for j in (26 if s>=1 else 9):
  var f=t*(1.05+.09*(j%7))
  if f>=1:continue
  var offset=Vector2.from_angle(j*2.4)*s*(1.4+.57*(j%8))
  var rise=s*(8+3*(j%6))
  var prev=maxf(0,f-.045)
  var a=game.screen(p+offset*prev,rise*prev*(1-prev))
  var z=game.screen(p+offset*f,rise*f*(1-f))
  draw_line(a,z,Color(.84,.97,1,.94*fade),clampf(px*.055,1,4),true)

# Ballistic soil jets and chips use simulation time, including during pause.
func artillery_blast(p,t):
 var scale_px=maxf(3.2,game.cam_scale())
 var center=game.screen(p,.18)
 var margin=scale_px*16
 if not Rect2(-margin,-margin,1360+margin*2,800+margin*2).has_point(center):return
 var wet=not game.sim.ash and abs(p.x)<4.5 and abs(p.y-game.sim.crossing(p.y))>2.5
 var soil=Color("c8e8ed") if wet else Color("9e7351" if game.sim.ash else "856446")
 var seed_angle=p.x*.38+p.y*.63
 var full=scale_px>6
 if t<1.6:
  var fade=1-t/1.6
  for i in (42 if full else 18):
   var ray=Vector2.from_angle(seed_angle+i*2.4)
   var pos=p+ray*(1+sqrt(t)*(5.9+.46*(i%5)))
   game.damage.cloud(self,game.screen(pos,.18+t*.5),scale_px*(.94+t*1.46),Color(soil.lightened(.27),.8*fade),i)
 if t<.38:
  var heat=1-t/.38
  game.damage.puff(self,center,scale_px*(6+6*t),Color(1,.49,.1,.94*heat))
  game.damage.puff(self,center,scale_px*3.8*heat,Color(1,.95,.67,heat))
 for i in (34 if full else 14):
  var ray=Vector2.from_angle(seed_angle+i*2.4)
  var drift=Vector2(t*.87,t*.18)
  var pos=p+drift+ray*sqrt(t)*(.5+i%5*.49)
  var h=.35+t*(.75+i%6*.35)
  var tint=soil.lerp(Color("282727"),.38+.13*(i%4)).lightened(.05*t)
  game.damage.cloud(self,game.screen(pos,h),scale_px*(1.26+sqrt(t)*1.67),Color(tint,.92*(1-t/5)),i)
  if t<.56:
   game.damage.cloud(self,game.screen(pos,h),scale_px*(1.7+t),Color(1,.32+.14*(i%4),.08,1-t/.56),i)
 if t>2.3:return
 for i in (75 if full else 25):
  var dir=Vector2.from_angle(seed_angle+i*2.39996)
  var speed=2.2+fmod(i*3.71,7.3)
  var vy=5+fmod(i*7.53,16)
  var height=t*(vy-10*t)
  if height<=0:continue
  var piece=p+dir*speed*t
  var pos=game.screen(piece,height)
  if i%3==0 and t<1.25:
   for j in 5:
    var f=1-j*.17
    game.damage.cloud(self,game.screen(p+dir*speed*t*f,height*f),scale_px*(.34+t*.5+j*.1),Color(soil.darkened(.12*(i%4)),.9*(1-t/1.25)),i+j)
  var end=game.screen(piece-dir*.16,height-(vy-20*t)*.023)
  var col=Color("ffb75c") if i%6==1 and t<.48 else soil.darkened(.22+.14*(i%5))
  draw_line(pos,end,col,clampf(scale_px*(.046+.03*(i%4)),1,6),true)

# The tracer pass is a CanvasItem. Test world samples against the camera
# ray before projecting them, so foreground buildings mask the trail.
func masked(world_pos):
 var direction=game.cam.global_basis.z
 var point=Vector2(world_pos.x,world_pos.z)
 var height=world_pos.y-game.sim.surface(point)
 var length=maxf(0,(85-height)/maxf(.15,direction.y))
 if length==0:return false
 return game.sim.sight.crosses(point,point+Vector2(direction.x,direction.z)*length,direction.y*length,height)

func shell_wake(f,age,scale_px):
 var rail=f.gun=="RAIL"
 var life=1.36 if rail else .91
 if age>=life:return
 var fade=1-age/life
 var a=game.cam.unproject_position(f.p)
 var b=game.cam.unproject_position(f.end)
 if not Rect2(a,b-a).abs().grow(70).intersects(Rect2(0,0,1360,800)):return
 var count=clampi(int(a.distance_to(b)/6),6,84)
 var previous=a
 for i in range(1,count+1):
  var fraction=float(i)/count
  var drift=Vector3(.6,.54+.24*sin(i*.41+age*4),.31*cos(i*.32))*age
  var sample=f.p.lerp(f.end,fraction)+drift
  var spot=game.cam.unproject_position(sample)
  if masked(sample):
   previous=spot
   continue
  var tint=Color("96e8ff") if rail else Color("e1d5c1")
  game.damage.cloud(self,spot,maxf(2,scale_px*(.14+age*.59)),Color(tint,.62*fade),i)
  if rail or age<.21:draw_line(previous,spot,Color(tint,fade*fade*.68),1.6 if rail else 1.0,true)
  previous=spot
 if age<.38:
  for j in 11:
   var v=Vector3(cos(j*2.4),.42+(j%4)*.42,sin(j*2.4))*(3+j%5)
   var spot=f.end+v*age-Vector3.UP*age*age*10
   draw_line(game.cam.unproject_position(spot-v*.03),game.cam.unproject_position(spot),Color(1,.76,.36,1-age/.38),1.7,true)

func burst(p,t):
 var size=maxf(3.1,game.cam_scale())
 var origin=game.screen(p,.25)
 if not Rect2(0,0,1360,800).grow(size*12).has_point(origin):return
 var seed_angle=p.x+p.y*3
 if t<.48:
  var fade=1-t/.48
  game.damage.puff(self,origin,size*(2+t*6),Color(1,.42,.08,fade*.74))
  for j in 14:
   var edge=game.screen(p+Vector2.from_angle(j*TAU/14)*(sqrt(t)*4.85),.22)
   game.damage.cloud(self,edge,size*(.83+1.4*t),Color(.78,.64,.46,.73*fade),j)
 for i in 15:
  var direction=Vector2.from_angle(seed_angle+i*2.4)
  var dt=max(0,t-(i%4)*.036)
  var wind=Vector2(dt*.83,dt*.17)
  var loc=p+direction*(.28+sqrt(dt)*(.6+i%4*.37))+wind
  var smoke=game.screen(loc,.5+dt*(1.1+i%3*.66))
  var shade=.17+.042*(i%5)+dt*.065
  game.damage.cloud(self,smoke,size*(.78+1.38*sqrt(dt)),Color(shade,shade*.95,shade*.88,(1-t/2.6)*.94),i)
  if t<.38:
   var heat=1-t/.38
   game.damage.cloud(self,smoke,size*(.71+heat*.63),Color(1,.26+.52*heat,.08,heat),i)
  var h=(5.4+i%6)*t-10*t*t
  if h>0:
   var piece=p+direction*t*(3+i%5)
   var pos=game.screen(piece,h)
   var tail=game.screen(piece-direction*.23,h-(5.4+i%6-20*t)*.044)
   draw_line(tail,pos,Color("ffd37a" if i%3==0 else "352b26"),clampf(.13*size,1,4),true)
 if t<.22:game.damage.puff(self,origin,size*2*(1-t/.22),Color("fff9cd"))

var fronts_open=false
var front_page=0
func roster_panel(b):
 if fronts_open:
  front_panel(b)
  return
 var groups=b.teams.filter(func(t):return t.side==0)
 var pages=max(1,ceili(groups.size()/10.0))
 game.page=mini(game.page,pages-1)
 draw_rect(Rect2(980,76,368,622),BG)
 text(Vector2(999,108),"PLATOONS    /    %d"%groups.size(),19)
 button(-90,1165,91,165,"Fronts & reserves")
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
 if not Pref.dev:
  text(Vector2(1000,639),"Radar tier %d / 3"%game.radar_level,15,GOLD)
  text(Vector2(1000,664),"Build or upgrade radar under Base.",14,GREY)
  return
 text(Vector2(1000,620),"MAP VISIBILITY    /    player view only",13,GREY)
 button(18,994,636,152,"Fog "+("ON" if game.fog else "OFF"),game.fog)
 button(19,1155,636,177,"Explored map "+("OFF" if game.explore else "ON"),not game.explore)

var MAP_SCALE=Vector2(2,1.125)
var MAP=Rect2(31,112,912,576)
const PRIORITY=["Low","Normal","High","Critical","Absolute"]
var fog_region=Rect2(24,24,456,512)
var harbour=true
var magnified=false
func set_extent(extent):
 MAP=Rect2(31,112,912,576)
 if game.sim.ash:
  MAP=Rect2(199,112,576,576)
  MINI=Rect2(1156,505,187.5,187.5)
 if magnified:MAP=MAP.grow_individual(MAP.size.x*.042,24,MAP.size.x*.042,24)
 MAP_SCALE=MAP.size/(extent*2)
 MINI_SCALE=MINI.size.x/(extent.x*2)
 if game.sim.ocean and harbour:MAP_SCALE=MAP.size/2000.0
 var span=extent/16 if game.sim.ocean else extent/4 if game.sim.city else extent
 fog_region=Rect2(Vector2(252,280)-span,span*2)

func map_xy(p):
 return MAP.get_center()+p*MAP_SCALE
func map_point(pos):
 return (pos-MAP.get_center())/MAP_SCALE

func map_ring(center,r,color):
 var line=PackedVector2Array()
 for i in 49:line.append(center+Vector2.from_angle(i*TAU/48)*MAP_SCALE*r)
 draw_polyline(line,color,1.5,true)

func support_controls(b):
 var ai=b.response
 draw_line(Vector2(998,588),Vector2(1330,588),PANEL,2)
 button(-61,997,598,145,"Auto strikes "+("ON" if ai.auto_strikes else "OFF"),ai.auto_strikes)
 button(-62,1148,598,183,"Auto reinforcements "+("ON" if ai.auto_reserves else "OFF"),ai.auto_reserves)
 text(Vector2(998,655),"Keep for other orders   •   MP / MAT / EN",14,GREY)
 button(-63,997,660,45,"−")
 text(Vector2(1164,683),b.supply.label(ai.SUPPORT_FLOORS[ai.floor_index]),15,GOLD,true)
 button(-64,1286,660,45,"+")

func reserve_panel(b):
 var e=b.supply
 draw_rect(Rect2(980,76,368,622),BG)
 text(Vector2(999,111),"REINFORCEMENTS",19,GOLD)
 text(Vector2(999,139),"Arrive at HQ and deploy to your chosen lane.",14,GREY)
 for i in 4:button(54+i,998+i*84,158,79,["Any lane","North","Centre","South"][i],game.reserve_lane==i-1)
 var wait=maxi(0,ceili(b.reserves_ready-b.clock))
 text(Vector2(999,212),"Ready in %ds"%wait if wait else "Ready   /   90s shared cooldown",15,GOLD if wait else TEAM[0])
 text(Vector2(999,233),"MP / MAT / EN                 %d / %d pop"%[e.pop(0),e.cfg.population],14,GREY)
 for i in b.RESERVES.size():
  var spec=b.RESERVES[i]
  var price=b.reserve_price(i)
  var y=242+86*i
  var reason=b.reserve_error(i)
  var id=96+i
  button(id,997,y,334,"Call in   •   "+spec.name)
  if reason!="":
   buttons.erase(id)
   draw_rect(Rect2(997,y,334,35),PANEL)
   text(Vector2(1010,y+23),spec.name,14,GREY)
   text(Vector2(1155,y+23),reason,12,GOLD)
  text(Vector2(1000,y+51),spec.detail,14,WHITE)
  text(Vector2(1000,y+69),"%s     •     %d pop"%[e.label(price.cost),price.pop],14,TEAM[0])
  bar(Vector2(998,y+78),332,1-maxf(0,b.reserves_ready-b.clock)/b.CALL_DELAY,TEAM[0],2)

 support_controls(b)

func strategic(b):
 var e=b.supply
 draw_rect(Rect2(0,0,1360,800),Color("101a21"))
 text(Vector2(29,42),"STRATEGY",24,GOLD)
 text(Vector2(186,39),"%02d:%02d"%[int(b.clock/60),int(b.clock)%60],16,WHITE)


 text(Vector2(417,24),"MP / MAT / EN",12,GREY)
 text(Vector2(417,43),"Unlimited" if e.infinite else e.label(e.stock[0]),12,GOLD)
 for tab in [[15,550,104,"P  Platoons"],[10,660,113,"Production"],[50,779,83,"Build"],[51,868,149,"Reinforcements"],[52,1023,86,"Strikes"],[59,1115,77,"Stats"],[58,1198,132,"B  Battle"]]:
  button(tab[0],tab[1],16,tab[2],tab[3],game.strategy==tab[0])
 draw_rect(MAP,Color("604a3e" if b.ash else "304a3e"))
 if b.ash:
  if b.ocean and harbour:
   b.ash.chart(self,MAP.get_center(),MAP_SCALE,1000)
  else:b.ash.chart(self,MAP.get_center(),MAP_SCALE)
  if b.ocean:button(-25,28,535,151,"Full ocean" if harbour else "Port view")
  text(Vector2(35,150),"MERIDIAN" if b.ocean else "RIVERBEND" if b.city else "ASHFALL",22,GOLD)
  text(Vector2(35,177),("Port view" if harbour else "8 × 8 km") if b.ocean else "2 × 2 km" if b.city else "500 × 500 m",16,WHITE)
  text(Vector2(35,205),"Naval theatre" if b.ocean else "Cyan  /  Roof" if b.city else "Grid  /  50 m",14,GREY)
  for i in 5:
   var pt=b.points[i]
   text(Vector2(35,264+i*38),"ABCDE"[i]+"   "+b.ash.NAMES[i],14,TEAM[pt.owner] if pt.owner>=0 else WHITE)
  text(Vector2(35,479),"$   Materiel depot",14,GOLD)
  text(Vector2(35,509),"F   Fuel or power",14,GOLD)
  text(Vector2(35,632),("400 m" if harbour else "1.6 km") if b.ocean else "400 m" if b.city else "100 m",14,GREY)
  draw_line(Vector2(35,647),Vector2(150.2,647),WHITE,3)
  text(Vector2(801,150),"FACILITIES",16,GOLD)
  for i in b.facilities.size():
   var site=b.facilities[i]
   text(Vector2(801,192+i*76),["W","NE","SW","SE"][i]+"   "+site.facility,14,TEAM[site.owner] if site.owner>=0 else WHITE)
   text(Vector2(801,213+i*76),"Contested" if site.busy else e.yield_text(site),13,GREY)

 else:
  draw_rect(Rect2(479,MAP.position.y,16,MAP.size.y),Color("377895"))
  for y in b.CROSSINGS:
   draw_line(map_xy(Vector2(-228,y)),map_xy(Vector2(228,y)),Color("ac9775"),7)
   draw_line(map_xy(Vector2(-5,y)),map_xy(Vector2(5,y)),WHITE,9)
  for d in [-1,1]:draw_line(map_xy(Vector2(d*180,-200)),map_xy(Vector2(d*180,200)),Color("ac9775"),4)
 for i in (10 if b.ash else 19):
  var x=MAP.position.x+i*(57.6 if b.ash else 48)
  draw_line(Vector2(x,112),Vector2(x,688),Color("dee8ef18"))
 for i in (10 if b.ash else 12):
  var y=112+i*(57.6 if b.ash else 48)
  draw_line(Vector2(MAP.position.x,y),Vector2(MAP.end.x,y),Color("dee8ef18"))
 if game.fog:
  draw_texture_rect_region(game.mist,MAP,Rect2(189.5,217.5,125,125) if b.ocean and harbour else fog_region,Color(1,1,1,.72))
 if game.explore:draw_texture_rect_region(game.shroud,MAP,Rect2(189.5,217.5,125,125) if b.ocean and harbour else fog_region)
 if layer==0:draw_territory(b)
 else:draw_layer(b)
 for a in b.bases:
  var p=map_xy(a.p)
  if b.ocean and not MAP.has_point(p):continue
  draw_rect(Rect2(p-Vector2(16,12),Vector2(32,24)),TEAM[a.side])
  text(p+Vector2(0,5),"HQ",14,BG,true)
 for a in b.points+e.depots:
  var p=map_xy(a.p)
  if b.ocean and not MAP.has_point(p):continue
  var col=TEAM[a.owner] if a.owner>=0 else GOLD
  draw_circle(p,14,BG)
  draw_circle(p,14,col,false,2,true)
  text(p+Vector2(0,5),"F" if a.has("facility") else "$" if a.has("depot") else "ABCDE"[b.points.find(a)],14,col,true)
  if layer==0 and (not b.ash or a.busy or game.mouse.distance_to(p)<18):
   text(p+Vector2(0,30),a.get("facility","")+" "+e.yield_text(a) if not a.busy else "Contested",13,WHITE,true)
  if a.busy:draw_arc(p,17,0,TAU,32,GOLD,2,true)
  var priority=b.priorities.get(a.p,1)
  if priority!=1:text(p+Vector2(0,-20),PRIORITY[priority],13,GOLD,true)
 for mine in b.drones:
  if mine.get("mine","")!="armed" or not b.drone_visible(mine,game.fog):continue
  var marker=map_xy(mine.p)
  if not MAP.has_point(marker):continue
  draw_circle(marker,6,BG)
  draw_circle(marker,5,TEAM[mine.side],false,2)
  if game.mouse.distance_to(marker)<10:
   map_ring(marker,b.MINE_RADIUS,TEAM[mine.side])
   text(marker-Vector2(0,12),"Detected mine" if mine.side else "Cloaked mine",13,WHITE,true)
 for a in e.yards[0]+b.posts+b.hospitals:
  if not b.clinic_active(a) or a.side or not a.get("paid",true) or a.get("hp",1)<=0:continue
  var p=map_xy(a.p)
  if b.ocean and not MAP.has_point(p):continue
  if a.has("i") and not a.has("index"):
   var hover=game.mouse.distance_to(p)<16
   if hover and layer!=5 and b.REACH[a.i]>0:
    map_ring(p,b.REACH[a.i],GOLD)
    if a.i==b.SENSOR_MAST:map_ring(p,b.DECLOAK_RADIUS,Color("cdaaff"))
    if b.MIN_REACH[a.i]:map_ring(p,b.MIN_REACH[a.i],TEAM[1])
   badge(p,a,hover,b)
   continue
  draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),TEAM[0],a.get("progress",1)>=1)
  if game.mouse.distance_to(p)<10:
   var title=e.title(a) if a.has("index") else (b.WORKS[a.i] if a.has("i") else "Hospital")
   text(p-Vector2(0,14),title,14,WHITE,true)
 for a in b.army:
  if a.side and (a.get("cloaked",false) or (game.fog and not a.seen)):continue
  var p=map_xy(a.p)
  if b.ocean and not MAP.has_point(p):continue
  if game.mouse.distance_to(p)<5:text(p+Vector2(0,-13),a.k+" "+str(a.id),13,WHITE,true)
  if game.selected.has(a):
   if a.target!=null and (not a.pursuit or b.contact(a)!=null):draw_dashed_line(p,map_xy(a.target),Color(GOLD,.62),1,5)
   draw_circle(p,7,WHITE,false,1.6,true)
  draw_circle(p,4 if a.tank else 3,TEAM[a.side])
 draw_rect(MAP,Color("849898"),false,1)
 if b.ocean and game.selected.size()==1 and game.selected[0].has("naval"):
  var vessel=game.selected[0]
  if vessel.k=="CRS":text(Vector2(28,602),"Shift + RMB  /  Salvo",13,GOLD)
  if vessel.k=="GUN":text(Vector2(28,602),"Deck gun   /   240 m",13,GOLD)
  if vessel.k=="DDG":text(Vector2(28,602),"Radar   /   650 m",13,GOLD)
  if MAP.has_point(game.mouse):
   var distance=vessel.p.distance_to(map_point(game.mouse))
   text(game.mouse+Vector2(14,-14),"%d m"%distance,14,GOLD if distance<=vessel.stats.range else WHITE)
 if game.placing>=0 and MAP.has_point(game.mouse):
  var problem=b.site_error(map_point(game.mouse),game.placing)
  var color=TEAM[1] if problem!="" else GOLD
  if game.placing>=10 and game.placing!=15:preview_pad(map_point(game.mouse),color,true)
  else:draw_circle(game.mouse,10,color,false,2,true)
  if game.placing==16:map_ring(map_xy(b.bases[0].p),95,GOLD)
  if game.placing==15:map_ring(game.mouse,b.Air.RANGE,Color(color,.65))
  if game.placing==b.SENSOR_MAST:map_ring(game.mouse,b.DECLOAK_RADIUS,Color("cdaaff"))
  if game.placing<10 and b.REACH[game.placing]>0:map_ring(game.mouse,b.REACH[game.placing],Color(color,.65))
  if game.placing<10 and b.MIN_REACH[game.placing]:map_ring(game.mouse,b.MIN_REACH[game.placing],TEAM[1])
  if problem!="":text(game.mouse+Vector2(14,-10),problem,13,TEAM[1])
 strike_map(b)
 if game.strategy==10:panel(e)
 elif game.strategy==15:roster_panel(b)
 elif game.strategy==51:reserve_panel(b)
 elif game.strategy==52:strike_panel(b)
 elif game.strategy==59:stats_panel(b)
 else:build_panel(b)
 section(strip(true))
 draw_rect(Rect2(0,706,1360,94),BG)
 text(Vector2(28,743),"%d selected"%game.selected.size(),17,TEAM[0])
 for i in 4:button(i,164+i*111,720,103,["1   North","2   Centre","3   South","4   All"][i])
 button(4,623,720,112,"F   Auto")
 button(5,745,720,112,"R   Refit")
 if game.strategy==52 and game.strike_choice>=0:
  text(Vector2(28,783),"Click to set flight direction    /    Right click or Esc to cancel" if game.strike_origin!=null else "Click a target on the map    /    Right click or Esc to cancel",15,GOLD)
 else:
  for i in LAYERS.size():button(-80-i,28+i*113,759,108,LAYERS[i],layer==i)
  text(Vector2(941,782),"L   Cycle layers     /     Hover map for details",14,GREY)
 if game.age<game.expiry:text(Vector2(884,743),game.notice,15,GOLD)
 elif game.placing>=0:text(Vector2(884,743),"Place on map    /    Esc cancels",15,GOLD)
 else:
  var blue=b.bases[0].hp/b.cfg.hq_health
  var red=b.bases[1].hp/b.cfg.hq_health
  var score="HQ    %d%%  /  %d%%"%[ceili(100*blue),ceili(100*red)] if b.annihilation else "VP    %d  /  %d"%[b.scores[0],b.scores[1]]
  text(Vector2(887,743),score,15,WHITE)
  text(Vector2(1105,743),"PAUSED" if game.paused else "LIVE    /    %d×"%game.rate,15,GOLD if game.paused else TEAM[0])

# Clip the map to the half-plane nearer each objective than its neighbour.
# The visible boundaries and territory meter use the same polygons.
var sectors=[]
var shares=[]
func prepare_sectors(points):
 sectors.clear()
 shares.clear()
 for site in points:
  var poly=sector_polygon(site,points)
  var twice_area=0.0
  for i in poly.size():twice_area+=poly[i].cross(poly[(i+1)%poly.size()])
  shares.append(abs(twice_area)*.5/MAP.get_area())
  sectors.append(poly)

func sector_polygon(site,points):
 var poly=PackedVector2Array([MAP.position,Vector2(MAP.end.x,MAP.position.y),MAP.end,Vector2(MAP.position.x,MAP.end.y)])
 var origin=map_xy(site.p)
 for other in points:
  if other.p==site.p:continue
  var normal=map_xy(other.p)-origin
  var midpoint=origin+normal*.5
  normal.y*=pow(MAP_SCALE.x/MAP_SCALE.y,2)
  var clipped=PackedVector2Array()
  for i in poly.size():
   var a=poly[i]
   var b=poly[(i+1)%poly.size()]
   var da=normal.dot(a-midpoint)
   var db=normal.dot(b-midpoint)
   if da<=0:clipped.append(a)
   if (da<=0)!=(db<=0):clipped.append(a.lerp(b,da/(da-db)))
  poly=clipped
 return poly

func territory(points):
 if sectors.size()!=points.size():prepare_sectors(points)
 var totals=[0.0,0.0,0.0]
 for i in points.size():
  var owner=points[i].owner
  totals[owner if owner>=0 else 2]+=shares[i]
 return totals

func draw_territory(b):
 var totals=territory(b.points)
 var neutral=Color("7b858b")
 for i in sectors.size():
  var site=b.points[i]
  var poly=sectors[i]
  var col=TEAM[site.owner] if site.owner>=0 else neutral
  draw_colored_polygon(poly,Color(col,.25 if site.owner>=0 else .075))
  var outline=poly.duplicate()
  outline.append(poly[0])
  draw_polyline(outline,Color(GOLD if site.busy else col,.85),2 if site.busy else 1.2,true)
 var lead="Even"
 if abs(totals[0]-totals[1])>.0001:lead="Blue leads" if totals[0]>totals[1] else "Red leads"
 text(Vector2(31,78),"BLUE   %.1f%%"%(totals[0]*100),15,TEAM[0])
 text(Vector2(487,78),"TERRITORY    /    %s    •    %.1f%% neutral"%[lead,totals[2]*100],14,WHITE,true)
 text(Vector2(839,78),"RED   %.1f%%"%(totals[1]*100),15,TEAM[1])
 draw_rect(Rect2(31,87,912,12),neutral)
 draw_rect(Rect2(31,87,912*totals[0],12),TEAM[0])
 draw_rect(Rect2(943-912*totals[1],87,912*totals[1],12),TEAM[1])

func badge(p,a,hover,b):
 var title=["MIN","HMG","OBS","POD","BAT","BNK","MED","","RAD","PDS","SAM"][a.i]
 if hover:
  title=b.WORKS[a.i]
  if a.i==2:title="Sniper tower"
  if a.i==9 and a.cd>0:title+="  %.1fs"%a.cd
  if b.REACH[a.i]>0:title+="  /  "+(str(b.MIN_REACH[a.i])+"–" if b.MIN_REACH[a.i] else "")+str(b.REACH[a.i])
  if a.i==b.SENSOR_MAST:title="Sensor mast • Mines %dm / Snipers %dm"%[b.REACH[a.i],b.DECLOAK_RADIUS]
 if a.has("invoice"):title="Planned" if not hover else "Awaiting "+b.supply.label(a.invoice)
 var w=ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+12
 var rect=Rect2(p-Vector2(w/2,10),Vector2(w,20))
 draw_rect(rect,BG)
 draw_rect(rect,GOLD if hover else TEAM[a.side],false,1.5)
 text(p+Vector2(0,4),title,12,TEAM[a.side],true)
 if a.progress<1:bar(p+Vector2(-w/2,10),w,a.progress,GOLD)

# Sample a world-anchored patch around the camera so the wind continues
# across pans. Keep the work bounded independently of map dimensions.
func environment_fx(b):
 var scale_px=game.cam_scale()
 if scale_px<6:return
 var center=Vector2(game.focus.x,game.focus.z)
 var patch=Vector2i((center/12).floor())
 var t=b.clock
 for x in range(patch.x-6,patch.x+7):
  for y in range(patch.y-6,patch.y+7):
   var seed_angle=sin(x*73.1+y*27.81)*531.37
   var phase=fposmod(t*.128+seed_angle,1)
   var p=Vector2(x,y)*12+Vector2(phase*14,6+sin(seed_angle)*6+sin(t+seed_angle))
   if not b.in_bounds(p):continue
   var pos=game.screen(p,.3+phase*.62)
   if not Rect2(-70,-70,1500,940).has_point(pos):continue
   var fade=sin(phase*PI)
   if not b.ash and abs(p.x)<4.4 and abs(p.y-b.crossing(p.y))>2.7:
    for j in 6:
     var q=p+Vector2(cos(j*2.4)*.4,j*.38)
     var length=.18+.15*sin(t*3+j)
     draw_line(game.screen(q,.04),game.screen(q+Vector2(length,0),.04),Color(.77,.94,1,.58*fade),1.3,true)
   elif b.ash:
    for j in 4:
     game.damage.cloud(self,pos+Vector2(j*scale_px*.84,0),scale_px*2.1,Color(.88,.7,.48,fade*.125),j)
   elif scale_px>14:
    for j in 4:
     var leaf=pos+Vector2(j*scale_px,sin(t*2+j)*scale_px*.26)
     var axis=Vector2.from_angle(t*4+seed_angle+j)*minf(3,scale_px*.062)
     draw_line(leaf-axis,leaf+axis,Color(.84,.71,.36,fade*.7),1.3,true)

func weapon_effects():
 var scale_px=game.cam_scale()
 var now=game.sim.clock
 if scale_px>5:
  for puff in game.motion.dust:
   var age=now-puff.time
   if not Rect2(-140,-140,1640,1080).has_point(game.screen(puff.p)):continue
   var drift=Vector2(age*.48,sin(puff.time*12)*age*.24)
   var center=game.screen(puff.p+drift,.25+age*.37)
   game.damage.cloud(self,center,scale_px*(.49+age*.89),Color(.78,.68,.51,.38*(1-age/1.5)),int(puff.time*10))
 for f in game.motion.flashes:
  var age=now-f.time
  var pos=game.cam.unproject_position(f.p)
  var visible_box=Rect2(-260,-260,1880,1320)
  if not visible_box.has_point(pos) and not visible_box.intersects(Rect2(pos,game.cam.unproject_position(f.end)-pos).abs().grow(1)):continue
  if age<.32 and (masked(f.p) or masked(f.end) or masked(f.p.lerp(f.end,.5))):continue
  if f.gun=="MICROWAVE":
   if age<.21:
    var tip=game.cam.unproject_position(f.end)
    var normal=pos.direction_to(tip).orthogonal()
    var fade=1.0-age/.21
    draw_line(pos,tip,Color(.48,.84,1,.18*fade),8,true)
    draw_line(pos,tip,Color(.92,1,1,.96*fade),1.8,true)
    for side in [-1,1]:
     var wave=PackedVector2Array()
     for j in 41:
      var t=j/40.0
      var ripple=sin(t*34-age*57)*2.5+side*(3+age*23)
      wave.append(pos.lerp(tip,t)+normal*ripple*sin(PI*t))
     draw_polyline(wave,Color(1,.74,.42,.62*fade),1.6,true)
   continue
  if f.gun in ["HT","LT","RAIL","IFV"]:shell_wake(f,age,scale_px)
  var heavy=f.gun in ["HT","LT","ART","MTR","AT","RAIL"]
  var size=clampf(scale_px*(.38 if heavy else .14),3.6 if heavy else 2.2,19)
  if heavy and age<.68 and scale_px>6:
   var center=Vector2(f.p.x,f.p.z)
   for j in 10:
    var radial=Vector2.from_angle(j*2.4)
    var loc=game.screen(center+radial*sqrt(age)*2.9,.16+age*.39)
    game.damage.cloud(self,loc,scale_px*(.46+age),Color(.76,.63,.47,.48*(1-age/.68)),j)
  if game.weapons.ENERGY.has(f.gun) and age<.22:
   var tint=game.weapons.ENERGY[f.gun]
   var strength=1-age/.22
   game.damage.puff(self,pos,size*6.0,Color(tint,.64*strength))
   if f.gun!="PULSE":
    var tip=game.cam.unproject_position(f.end)
    for layer in [1,2,3]:
     draw_line(pos,tip,Color(tint,.34*strength/layer),layer*size*.92,true)
    game.damage.puff(self,tip,size*4,Color(tint,strength))
    draw_line(pos,tip,Color(.87,1,1,strength),maxf(1.4,size*.2),true)
    continue
  if f.gun=="PULSE":
   var elapsed=age+game.accumulator
   if elapsed>.30:continue
   var end=game.cam.unproject_position(f.end)
   # Three bolts share one burst damage calculation.
   for j in 3:
    var t=(elapsed-j*.055)/.16
    if t<0 or t>1:continue
    if masked(f.p.lerp(f.end,t)):continue
    var head=pos.lerp(end,minf(1,t+.11))
    var tail=pos.lerp(end,maxf(0,t-.12))
    var w=clampf(scale_px*.045,1.6,4.0)
    draw_line(tail,head,Color(.58,.12,1,.35),w*3.4,true)
    draw_line(tail,head,Color(.82,.46,1,.95),w*1.7,true)
    draw_line(tail,head,Color(.99,.91,1),w*.68,true)
    game.damage.puff(self,head,w*5,Color(.64,.25,1,.55))
    game.damage.puff(self,head,w*2,Color(.89,.52,1,.75))
    if t<.38:game.damage.puff(self,pos,size*2.4,Color(.77,.44,1,.82))
   continue
  if f.gun=="MINI" and age<.15:
   var t=clampf((age+game.accumulator)/.15,0,1)
   var end=game.cam.unproject_position(f.end+Vector3(0,.22*sin(f.time*113),.26*cos(f.time*137)))
   if masked(f.p.lerp(f.end,t)):continue
   var head=pos.lerp(end,minf(1,t+.12))
   var tail=pos.lerp(end,maxf(0,t-.065))
   draw_line(tail,head,Color(1,.43,.08,.58),3,true)
   draw_line(tail,head,Color("fff6ac"),1.4,true)
  if age<(.047 if f.gun=="MINI" else .13):
   var tip=game.cam.unproject_position(f.p+f.dir*(1.4 if heavy else .52))
   game.damage.puff(self,pos,size*3,Color(1,.43,.08,.81))
   for j in 6:
    var t=j/6.0
    var spark=pos.lerp(tip,t)
    game.damage.cloud(self,spark,size*(1.58-t),Color(1,.49,.09,.91-t*.52),j)
    game.damage.puff(self,spark,size*(.65-t*.64),Color(1,.95,.71,.97))
   game.damage.puff(self,pos,size*1.42,Color("fff7bb"))
  if scale_px<4 and not heavy:continue
  var life=1.05 if heavy or f.gun=="SNP" else .43
  if age>=life:continue
  var alpha=(1-age/life)*.28
  var amount=10 if f.gun=="SNP" else (6 if heavy else 3)
  for i in amount:
   var drift=Vector3(age*.55,age*(.65+i*.055),sin(i*4.5)*age*.22)
   var dist=i*(.74 if f.gun=="SNP" else .19)+age*.48
   if masked(f.p+f.dir*dist+drift):continue
   var center=game.cam.unproject_position(f.p+f.dir*dist+drift)
   var radius=scale_px*(.09+age*(.47 if heavy else .24))*(1+.18*sin(i*4))
   game.damage.cloud(self,center,maxf(1.4,radius*1.83),Color(.94,.93,.87,alpha*1.63),i)

func casualty_label(w):
 if w.side or not game.selected.any(func(u):return u.side==0 and u.k=="MED" and u.hp>0):return ""
 if w.stable:return "+"
 return "+%ds"%ceili(w.left)

func casualty_markers(b):
 var used=[]
 for w in b.wounded:
  if w.side:continue
  var origin=game.screen(w.get("body",w.p),.35)
  if not Rect2(-30,0,1420,800).has_point(origin):continue
  var pos=origin+Vector2(0,-clampf(game.cam_scale()*.98,13,30))
  var label=casualty_label(w)
  if label=="":continue
  var size=Vector2(22 if label=="+" else 44,19)
  var rect=Rect2(pos-size*.5,size)
  for step in 3:
   if not used.any(func(box):return box.intersects(rect)):break
   pos.y-=21
   rect.position.y-=21
  used.append(rect)
  var tint=Color("72f5bc") if w.stable else Color("ffac7d")
  draw_line(origin,pos,Color(tint,.65),1,true)
  draw_rect(rect,BG)
  draw_rect(rect,tint,false,1)
  text(pos+Vector2(0,4),label,12,tint,true)
  if w.stable:bar(rect.position+Vector2(0,19),rect.size.x,w.get("care",0.0),tint)
  elif w.helper:bar(rect.position+Vector2(0,19),rect.size.x,w.progress/(2.0 if b.supply.unlocked[0].has(2) else 3.0),tint)

func strike_panel(b):
 var ops=b.strikes
 draw_rect(Rect2(980,76,368,622),BG)
 text(Vector2(998,110),"STRIKE SUPPORT",20,WHITE)
 text(Vector2(998,137),"Costs in manpower / materiel / energy",14,GREY)
 var wait_left=ceili(ops.shared_ready-b.clock)
 text(Vector2(998,165),"All strikes locked for %ds"%wait_left if wait_left>0 else "Shared cooldown   /   60s",15,GOLD)
 for i in ops.SPECS.size():
  var spec=ops.SPECS[i]
  var y=174+i*96
  var error=ops.problem(b,i)
  var status=error if error!="" else "Targeting" if game.strike_choice==i else "Ready"
  button(45+i,997,y,334,spec.title+"   /   "+status,game.strike_choice==i)
  text(Vector2(1000,y+53),spec.detail,14,WHITE)
  text(Vector2(1000,y+73),b.supply.label(spec.cost)+"    •    %ds cooldown"%spec.cool,14,GREY)
  bar(Vector2(998,y+82),331,1.0-float(ops.wait_time(b,i))/spec.cool,TEAM[0],3)
 text(Vector2(998,571),"Pick a visible target. Two clicks for bombing." if game.fog else "Pick a target. Two clicks for bombing.",14,GREY)
 support_controls(b)

func strike_outline(ops,i,p,axis,tint):
 var center=map_xy(p)
 var radius=ops.SPECS[i].radius
 if i==ops.AIR:
  var wing=axis.orthogonal()*(radius+5)
  var half=axis*ops.REACH
  for d in [-1,1]:
   draw_line(map_xy(p-half+wing*d),map_xy(p+half+wing*d),tint,2)
   map_ring(map_xy(p+half*d),radius,tint)
   draw_line(map_xy(p+half),map_xy(p+half-axis*5+wing*d),tint,2)
  draw_dashed_line(map_xy(p-half),map_xy(p+half),tint,1,4)
 else:map_ring(center,radius,tint)
 draw_circle(center,3,tint)

func strike_map(b):
 var ops=b.strikes
 for support in [ops,b.cpu_strikes]:
  var m=support.active
  if m==null:continue
  var colour=TEAM[1] if support.team else GOLD
  strike_outline(ops,m.kind,m.p,m.dir,colour)
  if m.kind==ops.GUNSHIP:
   if b.in_bounds(m.pos):draw_circle(map_xy(m.pos),5,colour)
   var phase="Inbound %.1fs"%(m.first-b.clock) if b.clock<m.first else "On station %.1fs"%(m.exit-b.clock) if b.clock<m.exit else "Departing"
   text(map_xy(m.p)+Vector2(0,-22),("Enemy " if support.team else "")+"Gunship • "+phase,14,colour,true)
   continue
  var left=m.first-b.clock
  text(map_xy(m.p)+Vector2(0,-22),("Enemy " if support.team else "")+ops.SPECS[m.kind].title+("  %.1fs"%left if left>0 else "  •  Active"),14,colour,true)
  if m.kind==ops.AIR:draw_circle(map_xy(ops.jet_position(m,b.clock)),4,WHITE)
 if game.strategy!=52 or game.strike_choice<0 or not MAP.has_point(game.mouse):return
 var cursor=map_point(game.mouse)
 var p=game.strike_origin if game.strike_origin!=null else cursor
 var axis=p.direction_to(cursor) if p.distance_to(cursor)>.001 else Vector2.RIGHT
 var error=ops.problem(b,game.strike_choice,p,game.fog)
 var tint=TEAM[1] if error!="" else GOLD
 strike_outline(ops,game.strike_choice,p,axis,tint)
 var hint=error if error!="" else "Confirm direction" if game.strike_origin!=null else "Set centre" if game.strike_choice==ops.AIR else "Confirm strike"
 text(Vector2(clampf(game.mouse.x,138,820),game.mouse.y-23),hint,14,tint,true)

func strike_effects(b):
 for ops in [b.strikes,b.cpu_strikes]:draw_strike(b,ops)

func draw_strike(b,ops):
 var m=ops.active
 if m==null:return
 var now=b.clock
 var elapsed=now-m.first
 var center=game.screen(m.p,.1)
 if elapsed<0:
  var tint=TEAM[1] if ops.team else GOLD
  ring(m.p,ops.SPECS[m.kind].radius,tint)
  if m.kind==ops.AIR:
   for sign_y in [-1,1]:
    var mid=m.p+m.dir.orthogonal()*sign_y*11
    draw_line(game.screen(mid-m.dir*ops.REACH),game.screen(mid+m.dir*ops.REACH),tint,2)
  text(center+Vector2(0,-28),("Enemy " if ops.team else "")+ops.SPECS[m.kind].title+"   %.1fs"%(-elapsed),15,tint,true)
 if m.kind==ops.GUNSHIP:
  if elapsed>=0 and now<m.exit:
   var tint=TEAM[1] if ops.team else GOLD
   ring(m.p,ops.SPECS[m.kind].radius,Color(tint,.55))
   bar(game.screen(m.pos,m.airframe.altitude)-Vector2(32,18),64,m.airframe.hp/420,TEAM[ops.team])
   text(center+Vector2(0,-28),"Gunship   %.1fs"%(m.exit-now),14,tint,true)
  return
 if m.kind==ops.LASER:
  var top=game.screen(m.p,1800)
  var strength=clampf(1.0-maxf(0,elapsed-4)/1.1,0,1)
  var w=clampf(game.cam_scale()*.6,5,32)*strength
  if elapsed<0:
   draw_line(top,center,Color(1,.25,.1,.7),2,true)
   ring(m.p,-elapsed*1.25,Color("ff7452"))
  elif strength>0:
   draw_line(top,center,Color(1,.1,.03,.28*strength),w*4,true)
   draw_line(top,center,Color(1,.4,.08,.9),w*1.7,true)
   draw_line(top,center,Color(1,1,.91),w*.76,true)
   game.damage.puff(self,center,w*4,Color(1,.78,.32,strength))
  return
 for hit in m.hits:
  var remaining=hit.end-now
  if remaining<=0:continue
  var end=game.screen(hit.p,.1)
  if m.kind==ops.BARRAGE:
   if remaining>1.3:continue
   var start=game.screen(hit.p+Vector2(-9,-5),26)
   var t=remaining/1.3
   var tip=end.lerp(start,t)
   draw_line(tip,end.lerp(start,t+.15),Color(1,.81,.53,.75),2,true)
   draw_circle(tip,3,GOLD)
  elif hit.k=="IFV":
   if remaining<.1:draw_line(game.screen(ops.jet_position(m,now),m.height-b.surface(ops.jet_position(m,now))),end,Color("ffdc83"),2,true)
  elif remaining<.6:
   var t=remaining/.6
   var q=hit.p-m.dir*remaining*30
   var tip=game.screen(q,lerpf(b.surface(hit.p),m.height,2*t-t*t)-b.surface(q))
   draw_circle(tip,4,BG)
   draw_circle(tip,2,GOLD)

const BUILD_GROUPS=[[10,11,13,14,16,17,20,19],[5,2,6,8],[0,1,3,4,9,15]]

func build_panel(b):
 var group=game.build_group
 var e=b.supply
 draw_rect(Rect2(980,76,368,526),BG)
 text(Vector2(998,111),"CONSTRUCTION",19,WHITE)
 for j in 3:
  button(-10-j,997+j*113,132,109,["Base","Fortifications","Weapons"][j],group==j)
 text(Vector2(998,185),"STRUCTURE",12,GREY)
 text(Vector2(1188,185),"MP  /  MAT  /  EN",12,GREY)
 var row=0
 for i in BUILD_GROUPS[group]+([18] if group==0 and b.ocean else []):
  var kind=i-11 if i in [19,20] else 6 if i==18 else 5 if i==16 else i-10
  var work=10 if i==15 else i
  var title="Foundry" if i==20 else "Drone Factory" if i==19 else "Dock" if i==18 else "Radar" if i==17 else e.POSTS[kind] if group==0 else b.WORKS[work]
  var cost=e.price(kind) if group==0 else b.COST[work]
  var price=e.label(e.split(cost))
  if i in [14,16] and e.yards[0][kind].paid:
   price="Built" if e.yards[0][kind].progress>=1 else "Ordered"
  if i==17 and e.radar[0]!=null and e.radar[0].paid:price="Built" if e.radar_tier(0) else "Ordered"
  if i in [19,20]:price=e.factory_status(0,kind)
  var id=-39 if i==20 else -38 if i==19 else -32 if i==18 else -29 if i==17 else 45 if i==16 else 35 if i==15 else i+70 if i<10 else i+30
  var y=190+row*35
  var active=game.placing==i and game.strategy!=0
  button(id,997,y,334,"",active)
  var ink=BG if active else WHITE
  text(Vector2(1009,y+23),title,14,ink)
  text(Vector2(1240,y+23),price,14,ink if active else GOLD,true)
  row+=1
 text(Vector2(998,528),["Airfields require a site within 95 m of HQ.","Hospitals boost healing within 14 m.","Check the range ring before placing."][group],14,WHITE)
 text(Vector2(998,550),"Unfunded plans wait for supplies.",14,GREY)
 text(Vector2(998,577),"Right click to cancel placement.",14,GREY)

var response_open=false
var show_reports=true
func response_panel(b):
 var ai=b.response
 draw_rect(Rect2(980,76,368,622),BG)
 button(-73,996,89,125,"Back to stats")
 text(Vector2(1140,113),"ARMY COMMAND",16,GOLD)
 button(-74,996,146,335,"Automatic reinforcement   "+("ON" if ai.enabled[0] else "OFF"),ai.enabled[0])
 button(-75,996,191,335,"Adaptive recruitment   "+("ON" if ai.adaptive[0] else "OFF"),ai.adaptive[0])
 button(-76,996,236,335,"Battle reports   "+("ON" if show_reports else "OFF"),show_reports)
 text(Vector2(997,299),"Auto recruit is off in Production." if not b.supply.auto_train[0] else "Manual orders and queues take priority.",14,GREY)
 var active=0
 var guards=0
 for u in b.army:
  if u.side:continue
  if u.has("relief"):active+=1
  if u.has("guard_site"):guards+=1
 text(Vector2(997,333),"%d reinforcing    /    %d guarding"%[active,guards],16,WHITE)
 text(Vector2(997,377),"RECENT DECISIONS",14,GOLD)
 if ai.history.is_empty():text(Vector2(997,417),"No dispatches yet.",14,GREY)
 for j in ai.history.size():
  var item=ai.history[j]
  var y=416+43*j
  text(Vector2(997,y),"%02d:%02d"%[int(item.time/60),int(item.time)%60],12,GREY)
  text(Vector2(1045,y),item.text,13,WHITE)

func stats_panel(b):
 if response_open:
  response_panel(b)
  return
 if intel_open:
  intel_panel(b)
  return
 var e=b.supply
 var queued=0
 for q in e.queues[0]:queued+=b.cfg.units[q.k].pop
 var totals=[0,0,0,0]
 for u in b.army:
  if u.side:continue
  totals[3 if u.has("naval") else 2 if u.air else 1 if u.tank else 0]+=1
  for v in e.passengers(u):totals[1 if v.tank else 0]+=1
 var used=e.pop(0)
 draw_rect(Rect2(980,76,368,622),BG)
 button(-70,996,89,173,"Sector intelligence")
 button(-73,1178,89,151,"Army command")
 bar(Vector2(1000,133),326,float(used)/b.cfg.population,TEAM[0],6)
 var rows=[
  ["Deployed population",used-queued],["Reserved in queues",queued],["Available population",b.cfg.population-used],
  ["Infantry squads",totals[0]],["Ground / Ships","%d / %d"%[totals[1],totals[3]]],["Aircraft",totals[2]],
  ["Awaiting rescue",b.wounded.filter(func(w):return not w.side).size()],["Soldiers rescued",b.rescues[0]],["Manpower recovered",b.rescues[0]*b.RECOVERY_MP],
  ["Control points held",b.points.filter(func(o):return o.owner==0).size()],["Resource sites held",e.depots.filter(func(o):return o.owner==0).size()],["Unfunded plans",e.plans[0].size()]]
 for j in rows.size():
  var y=173+j*30+floori(j/3.0)*14
  if j%3==0 and j>0:draw_line(Vector2(1000,y-26),Vector2(1326,y-26),PANEL,2)
  text(Vector2(1000,y),rows[j][0],15,GREY)
  text(Vector2(1287,y),str(rows[j][1]),16,WHITE,true)
 text(Vector2(1000,589),"RESOURCES",13,GOLD)
 text(Vector2(1150,589),"STOCK",13,GREY)
 text(Vector2(1240,589),"INCOME / S",13,GREY)
 var income=e.net_income(0)
 for j in 3:
  var y=618+j*30
  text(Vector2(1000,y),["Manpower","Materiel","Energy"][j],15)
  text(Vector2(1170,y),"∞" if e.infinite else str(int(e.stock[0][j])),15,WHITE,true)
  text(Vector2(1287,y),"%+.1f"%income[j],15,GOLD,true)

func preview_pad(point,tint,strategic_view):
 var economy=game.sim.supply
 if game.placing==18:point=game.sim.dock_point(point)
 var area=economy.footprint(point,game.placing-11 if game.placing in [19,20] else 6 if game.placing==18 else 5 if game.placing==16 else game.placing-10)
 for border in [economy.LANE,0.0]:
  var rect=area.grow(border)
  var line=PackedVector2Array()
  for p in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y),rect.position]:
   line.append(map_xy(p) if strategic_view else game.screen(p,.2))
  draw_polyline(line,Color(tint,.52 if border else 1.0),1.4 if border else 2.5,true)

var intel_open=false
var sector_index=0
func intel_panel(b):
 draw_rect(Rect2(980,76,368,622),BG)
 button(-70,996,89,118,"Back to stats")
 text(Vector2(1132,112),"INTEL   /   DEBUG",16,GOLD)
 var rows=b.intel.views[0]
 if rows.is_empty():
  text(Vector2(1000,165),"Start the match to sample sectors.",15)
  return
 sector_index=wrapi(sector_index,0,rows.size())
 var row=rows[sector_index]
 var point=map_xy(row.p)
 if MAP.has_point(point):
  draw_circle(point,19,GOLD,false,2,true)
  draw_circle(point,23,Color(GOLD,.6),false,1,true)
 button(-71,996,143,46,"<")
 button(-72,1284,143,46,">")
 text(Vector2(1163,166),row.label,16,WHITE,true)
 text(Vector2(1163,199),"%d / %d    •    %s"%[sector_index+1,rows.size(),row.value],14,GREY,true)
 text(Vector2(1000,232),"CAPABILITY",13,GREY)
 text(Vector2(1198,232),"BLUE",13,TEAM[0],true)
 text(Vector2(1285,232),"EST. RED",13,TEAM[1],true)
 var known=row.seen+row.stale>0
 for j in 6:
  var y=261+29*j
  text(Vector2(1000,y),b.intel.NAMES[j],15)
  text(Vector2(1198,y),"%.1f"%row.own[j],15,TEAM[0],true)
  text(Vector2(1285,y),"%.1f"%row.enemy[j] if known else "?",15,TEAM[1],true)
 draw_line(Vector2(1000,422),Vector2(1328,422),PANEL,2)
 text(Vector2(1000,447),"Vs opposing mix",14)
 text(Vector2(1198,447),"%.1f"%row.balance if known else "?",14,TEAM[0],true)
 text(Vector2(1285,447),"%.1f"%row.opposition if row.units+row.forts>0 and known else "?",14,TEAM[1],true)
 text(Vector2(1000,481),"%d friendly units   /   %d inbound   /   %d posts"%[row.units,row.incoming,row.forts],14)
 text(Vector2(1000,509),"Infantry casualties in last 30 s     %d"%row.lost,14)
 text(Vector2(1000,546),"CONTACTS     %d current    /    %d last known"%[row.seen,row.stale],14,GOLD)
 if known:
  var compass=["E","SE","S","SW","W","NW","N","NE"]
  var bearing="—" if row.direction.length()<.05 else compass[posmod(roundi(row.direction.angle()*4/PI),8)]
  text(Vector2(1000,574),"Latest  %ds    /    Confidence  %d%%    /    %s"%[int(row.age),roundi(100*row.confidence),bearing],14)
 else:text(Vector2(1000,574),"No intelligence. Enemy strength unknown.",14,GREY)
 text(Vector2(1000,618),"Relative scores near the sector centre.",14,GREY)
 text(Vector2(1000,643),"Estimates fade as sightings age.",14,GREY)
 text(Vector2(1000,668),"Monitoring only   •   No orders issued",14,GOLD)

const LAYERS=["Territory","Strength","Pressure","Intelligence","Economy","Defences","Logistics","Supply"]
const PRESSURE=["Unknown","Critical","Threatened","Contested","Advantage","Dominant"]
const HEAT=[Color("8596a4"),Color("ff515b"),Color("ff9948"),Color("f6d468"),Color("8bda90"),Color("22c7ab")]
const LEGENDS=["","Blue / estimated Red   •   combined capability points","Critical   /   Threatened   /   Contested   /   Advantage   /   Dominant   •   Grey = unknown",
 "Red = current    /    Amber = last known    /    Grey = old    •    Hollow markers show previous positions",
 "Potential income per second   •   Team colour shows control   /   Contested income stops",
 "Friendly reach   •   Gold = ground    /    Cyan = air    /    Violet = sensors    /    Red = minimum",
 "Inbound units   •   Cyan = movement   /   Gold = transports   /   Green = retreat",
 "Green = connected to HQ    /    Dashed = possible route    /    Capture uncontested sites to reconnect"]
var layer=0
var layer_polys=[]
var layer_scale=Vector2.ZERO

func layer_value(b,row,index):
 var known=row.seen+row.stale>0
 match layer:
  1:
   var blue=0.0
   var red=0.0
   for j in 6:
    blue+=row.own[j]
    red+=row.enemy[j]
   return ["%d / %s"%[roundi(blue),str(roundi(red)) if known else "?"],HEAT[0] if not known else TEAM[0] if blue>=red else TEAM[1]]
  2:
   var level=b.intel.pressure(row)
   return [PRESSURE[level],HEAT[level]]
  3:
   if not known:return ["Unknown",HEAT[0]]
   return ["Live" if row.seen else "%ds ago"%int(row.age),TEAM[1] if row.seen else GOLD if row.age<30 else HEAT[0]]
  4:
   var site=b.points[index] if index<b.points.size() else b.supply.depots[index-b.points.size()] if index<b.points.size()+b.supply.depots.size() else null
   if site==null:return ["",HEAT[0]]
   if site.busy:return ["Paused",GOLD]
   return [row.value,TEAM[site.owner] if site.owner>=0 else HEAT[0]]
  7:
   var level=b.lines.levels[0][index]
   return [b.lines.STATUS[level],[HEAT[5],HEAT[3],HEAT[2],HEAT[1]][level]]
  5:return ["%d posts"%row.forts,TEAM[0] if row.forts else HEAT[0]]
  _:return ["+%d inbound"%row.incoming,TEAM[0] if row.incoming else HEAT[0]]

func draw_layer(b):
 var rows=b.intel.views[0]
 if rows.is_empty():
  text(Vector2(487,82),"Start the match to collect sector reports",15,GOLD,true)
  return
 if layer_scale!=MAP_SCALE or layer_polys.size()!=rows.size():
  layer_polys.clear()
  layer_scale=MAP_SCALE
  for row in rows:layer_polys.append(sector_polygon(row,rows))
 var hover=b.intel.nearest(rows,map_point(game.mouse)) if MAP.has_point(game.mouse) else -1
 var labels=[]
 var occupied=[]
 for i in rows.size():
  var row=rows[i]
  var poly=layer_polys[i]
  if poly.size()<3:continue
  var value=layer_value(b,row,i)
  var tint=value[1]
  draw_colored_polygon(poly,Color(tint,.38 if i==hover else .27 if layer==2 else .16))
  var outline=poly.duplicate()
  outline.append(poly[0])
  draw_polyline(outline,Color(WHITE if i==hover else tint,.8),2 if i==hover else 1,true)
  var pos=map_xy(row.p)
  if not MAP.has_point(pos) or value[0]=="":continue
  var width=ThemeDB.fallback_font.get_string_size(value[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+12
  var rect=Rect2(pos+Vector2(-width*.5,18),Vector2(width,20))
  if not MAP.encloses(rect) or occupied.any(func(r):return r.intersects(rect)):continue
  occupied.append(rect)
  labels.append([rect,value])
 if layer==3:
  for c in b.intel.memory[0].values():
   var p=map_xy(c.p)
   var age=b.clock-c.time
   if age<1 or not MAP.has_point(p):continue
   var tint=GOLD if age<30 else GREY
   if c.fixed:draw_rect(Rect2(p-Vector2.ONE*6,Vector2.ONE*12),tint,false,2)
   else:draw_circle(p,6,tint,false,1.5,true)
 elif layer==5:
  for a in b.posts:
   if a.side or a.hp<=0 or a.progress<1 or a.has("invoice") or a.i not in [0,1,3,4,8,9,10]:continue
   var tint=TEAM[0] if a.i in [9,10] else Color("cdaaff") if a.i==8 else GOLD
   coverage(map_xy(a.p),b.REACH[a.i],tint)
   if a.i==b.SENSOR_MAST:coverage(map_xy(a.p),b.DECLOAK_RADIUS,GOLD)
   if b.MIN_REACH[a.i]>0:coverage(map_xy(a.p),b.MIN_REACH[a.i],TEAM[1])
 elif layer==7:
  for i in rows.size()-1:
   var start=map_xy(rows[i].p)
   for j in b.lines.neighbours[i]:
    if j>=i:continue
    var end=map_xy(rows[j].p)
    if not MAP.has_point(start) or not MAP.has_point(end):continue
    if b.lines.levels[0][i]==0 and b.lines.levels[0][j]==0:
     draw_line(start,end,HEAT[5],3,true)
    else:draw_dashed_line(start,end,Color(WHITE,.48),1.5,6)
 elif layer==6:
  for u in b.army:
   if u.side or not u.moving or u.hp<=0:continue
   var p=map_xy(u.p)
   var goal=u.target if u.target!=null else u.get("goal",u.p)
   if u.pursuit or not MAP.has_point(p):continue
   var end=map_xy(goal)
   if not MAP.has_point(end) or p.distance_to(end)<8:continue
   var tint=HEAT[4] if u.retreat else GOLD if u.k in ["LST","TH"] else TEAM[0]
   draw_line(p,end,Color(tint,.65),1.4)
   for angle in [-.5,.5]:draw_line(end,end+end.direction_to(p).rotated(angle)*7,tint,1.5)
 for label in labels:
  draw_rect(label[0],BG)
  text(label[0].get_center()+Vector2(0,4),label[1][0],12,label[1][1],true)
 text(Vector2(31,76),LAYERS[layer].to_upper(),14,GOLD)
 if layer==2:
  for i in 6:
   var x=155+i*129
   draw_circle(Vector2(x,71),5,HEAT[i])
   text(Vector2(x+10,76),PRESSURE[i],13,WHITE)
 else:text(Vector2(154,76),LEGENDS[layer],13,WHITE)
 if hover>=0:
  var r=rows[hover]
  var status=layer_value(b,r,hover)[0]
  if layer==7:
   var penalty=b.lines.PENALTY[b.lines.levels[0][hover]]
   var detail="Full recovery" if penalty==0 else "Morale and suppression recovery −%d%%"%penalty
   text(Vector2(31,99),"%s    •    %s    |    %s"%[r.label,status,detail],14,WHITE)
   return
  var report="No contacts" if r.seen+r.stale==0 else "%d current   /   %d historical   /   %d%% confidence"%[r.seen,r.stale,roundi(r.confidence*100)]
  text(Vector2(31,99),"%s    •    %s     |     %d friendly    +%d inbound     |     %s"%[r.label,status,r.units,r.incoming,report],14,WHITE)
 else:text(Vector2(31,99),"Hover a sector to inspect it. Click a point to change its priority.",13,GREY)

func coverage(center,radius,tint):
 var line=PackedVector2Array()
 for i in 65:
  var p=center+Vector2.from_angle(i*TAU/64)*MAP_SCALE*radius
  if MAP.has_point(p):line.append(p)
  elif not line.is_empty():
   if line.size()>1:draw_polyline(line,Color(tint,.75),1.4,true)
   line.clear()
 if line.size()>1:draw_polyline(line,Color(tint,.75),1.4,true)

func front_panel(b):
 var f=b.response.fronts
 var mode=f.mode[0]
 draw_rect(Rect2(980,76,368,622),BG)
 button(-90,995,88,117,"‹ Platoons")
 text(Vector2(1125,111),"FRONTS & RESERVES",16,GOLD)
 for i in 3:button(-91-i,995+114*i,144,108,f.MODES[i],mode==i)
 if mode==1:
  button(-94,995,191,64,"− 5")
  button(-95,1265,191,64,"+ 5")
  text(Vector2(1161,215),"%d%% of combat units"%f.percent[0],14,WHITE,true)
 else:
  text(Vector2(996,213),"Select platoons to hold in reserve." if mode==2 else "15% normally • 20% across 3+ fronts",14,WHITE)
 text(Vector2(995,251),"%d staged   /   %d committed   /   %d target"%[f.staged[0],f.committed[0],f.quota[0]],15,GOLD)
 text(Vector2(995,275),"Reinforcement off • reserves inactive" if not b.response.enabled[0] else "Direct orders and last guards take priority.",14,GREY)
 var op=f.attack[0]
 var status="Monitoring" if op.is_empty() else op.phase+" → "+b.intel.views[0][op.index].label
 text(Vector2(995,311),"%d fronts   •   %s"%[f.fronts[0].size(),status],15,WHITE)
 if mode==2:
  var groups=b.teams.filter(func(t):return not t.side and f.eligible(b,t))
  var pages=maxi(1,ceili(groups.size()/7.0))
  front_page=clampi(front_page,0,pages-1)
  for j in 7:
   var index=front_page*7+j
   if index>=groups.size():break
   var t=groups[index]
   var kinds=t.members.filter(func(u):return u.k in b.response.MOBILE).map(func(u):return u.k)
   button(-1000-t.id,995,330+41*j,336,"%02d   %s   •   %s"%[t.id,t.role," ".join(kinds)],f.manual[0].has(t.id))
  button(-96,995,639,82,"Prev")
  text(Vector2(1161,662),"%d / %d"%[front_page+1,pages],14,WHITE,true)
  button(-97,1249,639,82,"Next")
 else:
  text(Vector2(995,358),"FRONTIER SECTORS",14,GOLD)
  for j in mini(6,f.fronts[0].size()):
   var group=f.fronts[0][j]
   var first=b.intel.views[0][group[0]].label
   text(Vector2(995,390+32*j),"%02d    %s   +%d"%[j+1,first,group.size()-1],14,WHITE)
  text(Vector2(995,587),"Numbers identify connected front sectors.",14,GREY)
  text(Vector2(995,612),"Green circles mark staged reserves.",14,GREY)
  text(Vector2(995,637),"Gold shows the current rally and objective.",14,GREY)
 for j in f.fronts[0].size():
  var group=f.fronts[0][j]
  for i in group:
   var pos=map_xy(b.lines.sites[i].p)
   var badge=pos+Vector2(18,-16)
   if not MAP.encloses(Rect2(badge-Vector2.ONE*10,Vector2.ONE*20)):continue
   draw_circle(badge,10,BG)
   text(badge+Vector2(0,4),str(j+1),12,WHITE,true)
 for u in b.army:
  if not u.side and u.has("reserve_at") and MAP.has_point(map_xy(u.p)):draw_circle(map_xy(u.p),7,HEAT[5],false,2)
 if not op.is_empty():
  var start=map_xy(op.rally)
  var end=map_xy(op.p)
  if MAP.has_point(start) and MAP.has_point(end):
   draw_circle(start,9,GOLD,false,2)
   draw_dashed_line(start,end,GOLD,2,6)
   draw_circle(end,21,GOLD,false,2)
