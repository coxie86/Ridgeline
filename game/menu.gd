extends Node2D

const Pref=preload("res://preferences.gd")
const WHITE=Color("f6f2dd")
const GOLD=Color("ffca72")
const DIM=Color("aec3bd")
const INK=Color("0b1b22")
const LABELS=["Display mode","Frame limit","Vertical sync","Interface scale","Show FPS","Sound","Graphics"]
var options=false
var pending=[]
var buttons={}
var hover=-1
var error=false
var landscape=Node2D.new()

func _ready():
 Pref.read_settings()
 Pref.apply(get_window())
 add_child(landscape)
 landscape.show_behind_parent=true
 landscape.draw.connect(paint)

func paint():
 var rand=RandomNumberGenerator.new()
 rand.seed=27
 for i in 160:
  landscape.draw_rect(Rect2(0,i*5,1360,5),Color("345963").lerp(Color("ffc281"),minf(1,i/83.0)))
 for r in range(190,69,-5):
  landscape.draw_circle(Vector2(1050,255),r,Color("ffe39206"))
 landscape.draw_circle(Vector2(1050,255),70,Color("ffe6a7"))
 for i in 50:
  var p=Vector2(rand.randf_range(350,1340),rand.randf_range(120,360))
  landscape.draw_line(p,p+Vector2(rand.randf_range(48,284),-6),Color("ffecd51f"),rand.randf_range(1,7))
 for layer in 6:
  var points=PackedVector2Array([Vector2(0,800)])
  var color=Color(["998d75","706f62","465854","2d4542","1b3334","102529"][layer])
  for i in 341:
   var x=i*4
   var y=326+layer*69+sin(x*.008+layer*3.3)*55+cos(x*.019+layer*6.7)*16+sin(x*.037+layer)*7+rand.randf_range(-4,4)
   points.append(Vector2(x,y))
   if layer>=3 and rand.randf()<.65:
    var h=rand.randf_range(6,14)*pow(layer-2,1.65)
    var top=Vector2(x,y-h)
    for j in 4:
     var d=Vector2((.07+j*.033)*h,0)
     var base=top+Vector2(0,h*(.44+j*.19))
     landscape.draw_colored_polygon(PackedVector2Array([top+Vector2(0,j*h*.18),base-d,base+d]),color)
  points.append(Vector2(1360,800))
  landscape.draw_colored_polygon(points,color)
 for i in 156:
  landscape.draw_rect(Rect2(i*6,0,6,800),Color(.03,.09,.12,clampf(1.42-i*.009,0,1)))
 for i in 18:
  landscape.draw_line(Vector2(0,i*48),Vector2(1360,i*48),Color("f4f7e207"))
 for i in 29:
  landscape.draw_line(Vector2(i*48,0),Vector2(i*48,800),Color("f4f7e207"))

func text_at(x,y,msg,size,col=WHITE):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func button(id,x,y,w,msg,primary=false):
 var rect=Rect2(x,y,w,54)
 buttons[id]=rect
 var bright=hover==id or primary
 draw_rect(rect,Color("ffdb98") if hover==id else GOLD if primary else Color("20373df5"))
 text_at(x+18,y+34,msg,18,INK if bright else WHITE)

func switch_row(id,x,y,label,on):
 buttons[id]=Rect2(x,y,320,46)
 draw_rect(buttons[id],Color("395258") if hover==id else Color("20373df5"))
 text_at(x+15,y+30,label,17)
 text_at(x+212,y+29,"ON" if on else "OFF",14,GOLD if on else DIM)
 var c=Vector2(x+267,y+23)
 draw_line(c,c+Vector2(24,0),GOLD if on else DIM,22)
 for dx in [0,24]:draw_circle(c+Vector2(dx,0),11,GOLD if on else DIM)
 draw_circle(c+Vector2(24 if on else 0,0),8,INK)

func _draw():
 buttons.clear()
 var k=Pref.values[3]*.01
 draw_set_transform(Vector2(100,400)*(1-k),0,Vector2.ONE*k)
 if not options:
  text_at(100,181,"F I E L D    C O M M A N D      /      "+ProjectSettings.get_setting("application/config/version"),15,GOLD)
  text_at(93,280,"RIDGELINE",84)
  draw_line(Vector2(100,311),Vector2(188,311),GOLD,4)
  button(10,100,378,320,"New match                         ›",true)
  button(11,100,444,320,"Options")
  button(12,100,510,320,"Quit")
  switch_row(30,100,582,"Dev mode",Pref.dev)
  if Pref.dev:
   draw_rect(Rect2(463,358,368,300),Color("0e2028f5"))
   text_at(487,395,"PLAYER ONLY   /   THIS SESSION",15,GOLD)
   for i in 3:
    switch_row(31+i,487,408+i*50,["Infinite resources","Instant recruitment","Instant construction"][i],Pref.cheats[i])
   text_at(487,581,"Match logging on   •   F8 marks an event",15,DIM)
   button(34,487,593,320,"Open diagnostics folder")
  text_at(100,686,"ENTER    New match          O    Options",15,DIM)
 else:
  draw_rect(Rect2(66,74,684,650),Color("0e2028f5"))
  text_at(104,139,"Options",37)
  text_at(104,173,"Display and audio",17,GOLD)
  for i in LABELS.size():
   var y=185+i*57
   text_at(105,y+34,LABELS[i],18)
   var value="On" if pending[i] else "Off"
   if i==0:value="Fullscreen" if pending[i] else "Windowed"
   if i==1:value="%d FPS"%pending[i] if pending[i] else "Unlimited"
   if i==6:value="Performance" if pending[i] else "Standard"
   if i==3:value="%d%%"%pending[i]
   button(i*2,395,y,52,"‹")
   button(i*2+1,453,y,253,value)
   text_at(678,y+34,"›",19,INK if hover==i*2+1 else WHITE)
  text_at(105,609,"Could not save preferences." if error else "Performance uses 75% 3D resolution, no sun shadows or MSAA.",15,GOLD if error else DIM)
  button(20,105,634,196,"Apply and save",true)
  button(21,315,634,174,"Defaults")
  draw_rect(Rect2(758,161,476,184),Color("0e2028f5"))
  button(23,780,185,438,"Restart in Compatibility" if RenderingServer.get_rendering_device() else "Restart in Forward+")
  text_at(780,261,"Forward+ requires modern graphics hardware.",16,WHITE)
  text_at(780,289,"Use Standard for volumetric light and SSAO.",16,WHITE)
  text_at(780,317,"One session only. Apply settings first.",16,GOLD)
  button(22,503,634,203,"Back")

func choose(id):
 if options:
  if id==20:
   var old=Pref.values
   Pref.values=pending.duplicate()
   error=Pref.save_settings()!=OK
   if error:Pref.values=old
   else:
    Pref.apply(get_window())
    options=false
  elif id==23:
   var args=["--rendering-method","gl_compatibility" if RenderingServer.get_rendering_device() else "forward_plus"]
   if OS.has_feature("editor"):args.append_array(["--path",ProjectSettings.globalize_path("res://")])
   if OS.create_process(OS.get_executable_path(),args)>0:get_tree().quit()
   else:error=true
  elif id==21:pending=Pref.DEFAULTS.duplicate()
  elif id==22:options=false
  elif id>=0 and id<LABELS.size()*2:
   var i=id>>1
   var choices=Pref.VALUES[i]
   pending[i]=choices[posmod(choices.find(pending[i])+(1 if id%2 else -1),choices.size())]
 elif id==10:get_tree().change_scene_to_file("res://Setup.tscn")
 elif id==11:
  pending=Pref.values.duplicate()
  options=true
  error=false
 elif id==12:get_tree().quit()
 elif id==30:
  Pref.dev=not Pref.dev
  if not Pref.dev:Pref.cheats.fill(false)
 elif Pref.dev and id in [31,32,33]:Pref.cheats[id-31]=not Pref.cheats[id-31]
 elif Pref.dev and id==34:
  var folder=ProjectSettings.globalize_path("user://diagnostics")
  DirAccess.make_dir_recursive_absolute(folder)
  OS.shell_open(folder)
 hover=-1
 queue_redraw()

func _input(e):
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ENTER:choose(20 if options else 10)
  elif e.keycode==KEY_ESCAPE and options:choose(22)
  elif e.keycode==KEY_O and not options:choose(11)
 if e is InputEventMouse:
  var anchor=Vector2(100,400)
  var p=anchor+(e.position-anchor)/(Pref.values[3]*.01)
  hover=-1
  for id in buttons:
   if buttons[id].has_point(p):hover=id
  queue_redraw()
  if hover>=0 and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:choose(hover)
