extends SceneTree
func _initialize():
 var b=load("res://city.gd").new()
 var lots=[]
 for a in b.structures:lots.append([a[0].x,a[0].y,a[1],a[2],a[3],a[4]])
 var trees=[]
 for p in b.trees:trees.append([p.x,p.y])
 var f=FileAccess.open("/tmp/riverbend.json",FileAccess.WRITE)
 f.store_string(JSON.stringify([b.avenues,b.links,b.river,b.belt,b.rail,b.BRIDGE,lots,trees,b.TOWERS]))
 print(lots.size()," lots ",trees.size()," trees ",b.towers.size()," towers")
 quit()
