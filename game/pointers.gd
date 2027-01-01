extends RefCounted

var current=""
var textures={}

func icon(kind,scale_factor):
 var img=Image.create(36,36,false,Image.FORMAT_RGBA8)
 var tint={"repair":"61e7bd","build":"ffcb51","load":"5de7ff","unload":"ffbf54","move":"75fa8b","garrison":"ffdb50","attack":"ff4741","blocked":"c0c9ca","aid":"6fffe3","aim":"ffbc5b"}[kind]
 var arrow=PackedVector2Array([Vector2(2,2),Vector2(29,13),Vector2(18,17),Vector2(13,29)])
 for x in 36:
  for y in 36:
   var pt=Vector2(x,y)
   var d=(pt-Vector2(18,18)).abs()
   var fill=false
   match kind:
    "build":fill=(y>=5 and y<=13 and x>=6 and x<=29) or (d.x<=2 and y>=13 and y<=31)
    "move":fill=Geometry2D.is_point_in_polygon(pt,arrow)
    "attack","aim":fill=absf(d.length()-10)<1.65 or (minf(d.x,d.y)<=1 and (maxf(d.x,d.y)>=6 or d.length()<2) and maxf(d.x,d.y)<=15)
    "garrison":fill=(absf(y-4-d.x)<2 and d.x<=13) or (y>=14 and y<=29 and d.x<=10 and (d.x>=5 or y<=18))
    "load","unload":
     var row=y if kind=="load" else 36-y
     fill=(d.x<=11 and row<=6 and row>=4) or (d.x<=2 and row>=10 and row<=31) or (d.x<=10 and absf(row-10-d.x)<2.5)
    "repair":fill=(abs(x+y-36)<4 and x>4 and x<25) or (pt.distance_to(Vector2(25,11))<9 and (x<25 or y>11))
    "aid":fill=minf(d.x,d.y)<4 and maxf(d.x,d.y)<13
    "blocked":fill=absf(d.length()-11)<1.7 or (abs(x-y)<3 and d.length()<11)
   if fill:
    for i in range(-2,3):
     for j in range(-2,3):
      if Rect2i(0,0,36,36).has_point(Vector2i(x+i,y+j)) and img.get_pixel(x+i,y+j).a==0:img.set_pixel(x+i,y+j,Color("0b171def"))
    img.set_pixel(x,y,Color(tint))
 var size=roundi(36*scale_factor)
 img.resize(size,size,Image.INTERPOLATE_BILINEAR)
 return ImageTexture.create_from_image(img)

func show(kind,scale_factor=1.0):
 if current==kind:return
 current=kind
 if DisplayServer.get_name()=="headless":return
 if kind=="":
  Input.set_custom_mouse_cursor(null)
  return
 if not textures.has(kind):textures[kind]=icon(kind,scale_factor)
 var hotspot=Vector2.ONE*roundi((2 if kind=="move" else 18)*scale_factor)
 Input.set_custom_mouse_cursor(textures[kind],Input.CURSOR_ARROW,hotspot)
