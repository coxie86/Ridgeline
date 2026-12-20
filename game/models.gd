extends RefCounted
# Batch each model's parts by primitive. The same soldier mesh is shared by its squad.
var batches={}
var rng=RandomNumberGenerator.new()
const TEAM=["279ad8","db5943"]
const INK="273239"
func part(p,size,col,kind=0,rot=0.0):
 if not batches.has(kind):batches[kind]=[]
 batches[kind].append([Transform3D(Basis(Vector3.UP,rot)*Basis.from_scale(size),p),Color(col).srgb_to_linear()])
func box(x,y,z,w,h,d,col,a=0.0):
 part(Vector3(x,y,z),Vector3(w,h,d),col,0,a)
func flush(parent):
 for k in batches:
  var geo
  if k==0:geo=BoxMesh.new()
  elif k==3:
   geo=SphereMesh.new()
   geo.radial_segments=7
   geo.rings=4
   geo.height=1
   geo.radius=.5
  else:
   geo=CylinderMesh.new()
   geo.radial_segments=7 if k==1 else 12
   geo.rings=0
   geo.height=1
   geo.top_radius=0.05 if k==1 else 0.5
   geo.bottom_radius=0.5
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=0.9
  if batches[k].size()>500:
   mat.albedo_texture=grit()
   mat.uv1_triplanar=true
   mat.uv1_world_triplanar=true
   mat.uv1_scale=Vector3.ONE*.13
  geo.material=mat
  var mesh=MultiMesh.new()
  mesh.transform_format=MultiMesh.TRANSFORM_3D
  mesh.use_colors=true
  mesh.mesh=geo
  mesh.instance_count=batches[k].size()
  for i in mesh.instance_count:
   mesh.set_instance_transform(i,batches[k][i][0])
   mesh.set_instance_color(i,batches[k][i][1])
  var view=MultiMeshInstance3D.new()
  view.multimesh=mesh
  parent.add_child(view)
 batches.clear()
func wall(parent):
 for i in 3:
  box(0,.37,i*.92-.92,.65,.74,.88,"a8a291")
  box(0,.8,i*.92-.92,.74,.14,.88,"c4bea2")
 for z in [-1.38,1.38]:box(0,.44,z,.48,.88,.16,INK)
 flush(parent)
func headquarters(parent,s):
 var col=TEAM[s]
 box(0,.1,0,7,.2,8,"525b59")
 box(0,1.1,0,4,2.1,5,"a5a894")
 box(0,1.75,0,4.1,.5,5.1,INK)
 box(0,2.18,0,4.4,.28,5.4,col)
 box(0,2.5,0,2,.38,2,"606b65")
 for z in [-3.2,3.2]:
  box(0,.86,z,5,1.6,1.3,"647265")
  for x in 8:box(x*.6-2.1,1.7,z,.16,.12,1.4,"a6ada0")
 for y in [3,4,5]:
  box(-1.6,y,2,.11,2,.11,INK)
  box(-1.6,y,2,.4,.09,.4,"efc369")
 for i in 6:
  box(.48,2.74,-.72+i*.26,.76,.16,.1,INK)
  box(2.22,.26+i*.19,0,.14,.055,1.85,"85918a")
 for side in [-1,1]:
  for i in 5:box(side*2.1,1.76,i*.91-1.84,.12,.55,.075,"a3aca0")
  box(2.26,1.32,side*.87,.22,.18,.23,"ffd783")
 # Antenna array, cable drums and roof vents.
 for d in [-1,1]:
  for j in 4:
   box(-1.8+j*.43,2.38,d*1.58,.31,.17,.66,"55605b")
  beam(Vector3(-1.6,4.9,2),Vector3(-1.6+d*1.5,2.37,1.56),.044,"393d3e")
  box(2.12,.64,d*1.87,.38,1.22,.81,"49504c")
  for j in 4:box(2.33,.31+j*.19,d*1.87,.055,.074,.62,INK)
  for j in 3:part(Vector3(-2.76,.56,d*(1.95+j*.67)),Vector3(.57,.92,.57),"80653d" if j else INK,2)
 for j in 6:
  box(2.61,.22,j*.49-1.3,.49,.07,.2,"e6c163",-.33)
 box(-.58,5.6,2,2,1,.08,col)
 box(2.08,.7,0,.2,1.4,2,INK)
 flush(parent)
func unit(u):
 var root=Node3D.new()
 var col=TEAM[u.side]
 var suit="53634f" if not u.side else "715848"
 if u.k=="RKT":
  box(0,.72,0,4.9,.53,1.85,suit)
  box(1.7,1.3,0,1.35,1.34,1.94,suit)
  box(1.81,1.64,0,1.21,.51,1.99,"233849")
  box(1.68,1.99,0,1.5,.14,2,col)
  for d in [-1,1]:
   for x in [-1.9,-.93,.25,1.7]:
    part(Vector3(x,.44,d*.99),Vector3(.91,.91,.48),"182124",3)
    box(x,.44,d*1.21,.36,.36,.1,"55594f")
   box(2.4,1,d*.69,.1,.24,.34,"ffea9d")
   box(-.85,1.37,.84*d,2.87,.75,.17,col)
   for j in 2:
    var offset=Vector3(0,j*.54,d*.37)
    beam(Vector3(-2.34,1.16,0)+offset,Vector3(.7,2.56,0)+offset,.61,suit)
    beam(Vector3(.7,2.56,0)+offset,Vector3(.81,2.61,0)+offset,.47,INK)
  flush(root)
  return root
 if u.tank:
  for d in [-1,1]:
   for j in 5:
    box(-1.22+j*.61,.81,1.06*d,.56,.45,.14,suit if j!=1 else col)
  if u.k=="HT":root.scale=Vector3.ONE*1.24
  for d in [-1,1]:
   for j in 6:
    box(-1.25+j*.5,.4,d*1.09,.21,.19,.04,"252b29")
    box(-1.25+j*.5,.4,d*1.125,.085,.085,.04,"9c9b88")
   for j in 4:box(-1.49,1.29,d*(.18+j*.18),.39,.2,.13,"3f473f")
   box(-1.63,.84,.43*d,.18,.29,.38,"65583c")
   box(1.45,1.23,d*.48,.27,.09,.22,"454b42")
  for z in [-.81,.81]:
   box(0,.42,z,3.25,.81,.45,"192126")
   for i in 8:box(-1.45+i*.41,.84,z,.31,.07,.45,"495152")
  box(0,.78,0,3.15,.78,1.49,suit)
  box(.9,1.19,0,.48,.06,1.48,col)
  for side in [-1,1]:
   for x in 6:
    box(x*.5-1.25,.42,side*1.04,.36,.38,.07,"4a504c")
   box(1.59,.94,side*.52,.12,.16,.22,"ffe6a3")
   box(-1.58,.94,side*.51,.1,.14,.24,"f66444")
  flush(root)
  var turret=Node3D.new()
  turret.name="Turret"
  root.add_child(turret)
  if u.k=="ART":
   box(2.15,1.88,0,5,.33,.33,"414144")
   box(4.55,1.88,0,.62,.46,.46,INK)
   box(-.7,1.57,0,1.74,.97,1.57,suit)
  for d in [-1,1]:
   for j in 3:
    box(-.76+j*.54,1.45,d*.69,.48,.46,.18,suit,d*.09)
   box(.69,1.53,d*.49,.6,.48,.33,suit,d*.46)
   box(-1.32,1.35,.54*d,.39,.37,.36,"48493b")
  for i in 4:box(-.83+i*.18,1.81,.46,.11,.14,.16,"202a2b")
  box(.36,1.9,-.36,.28,.26,.33,INK)
  box(.51,1.93,-.36,.04,.11,.23,"85bfc9")
  if u.k=="IFV":box(-1.1,1.6,0,1,.5,1.7,col)
  box(-.25,1.39,0,1.76,.62,1.35,col)
  box(-.25,1.72,0,1.53,.1,1.22,suit)
  if u.k!="ART":
   var length=1.65 if u.k=="IFV" else 2.7
   box(.35+length/2,1.48,0,length,.18,.18,INK)
   box(.35+length,1.48,0,.44,.27,.27,"11191f")
  box(-.83,2.13,-.5,.038,1.16,.038,INK)
  part(Vector3(.12,1.81,-.21),Vector3(.65,.13,.65),"363e3c",2)
  for i in 4:box(-1.45+i*.12,1.2,0,.07,.07,1.1,INK)
  for d in [-1,1]:
   for j in 3:
    beam(Vector3(.11+j*.16,1.54,d*.63),Vector3(.28+j*.16,1.76,d*.93),.105,"42483e")
   box(-.72,1.69,.74*d,.5,.28,.21,"76704d")
   for j in 2:box(-.88+j*.27,1.7,.74*d,.045,.3,.24,INK)
  box(.06,1.92,-.21,.26,.06,.05,"8d948a")
  flush(turret)
  if u.k in ["LT","HT"]:
   var roof=Node3D.new()
   roof.name="RoofMG"
   root.add_child(roof)
   box(0,1.96,0,.49,.34,.38,INK)
   box(.58,2.05,0,.94,.09,.1,INK)
   box(-.03,1.98,.24,.29,.25,.17,"56573a")
   flush(roof)
 else:
  var sample=Node3D.new()
  for z in [-.12,.12]:
   var leg=Node3D.new()
   leg.position=Vector3(0,.44,z)
   sample.add_child(leg)
   box(0,-.22,0,.22,.44,.18,INK)
   box(.04,-.35,0,.32,.17,.2,"282722")
   box(.12,-.12,0,.08,.17,.17,suit)
   if u.k=="HVI":box(.16,-.18,0,.1,.32,.19,suit)
   flush(leg)
  for z in [-.12,.12]:
   box(.18,.69,z*2,.41,.17,.14,suit)
  box(0,.63,0,.38,.52,.42,suit)
  box(-.24,.63,0,.16,.47,.39,col)
  box(.05,.99,0,.32,.31,.33,"be9570")
  box(.18,1.02,0,.13,.11,.35,INK)
  part(Vector3(0,1.14,0),Vector3(.49,.36,.49),"ffc052" if u.k=="ENG" else col,3)
  box(.17,1.12,0,.24,.055,.44,suit)
  box(-.32,.64,0,.15,.4,.32,"494c3c")
  for d in [-1,1]:
   box(.2,.56,.115*d,.11,.19,.17,"353c32")
   box(.04,.79,.235*d,.19,.16,.09,col)
  box(-.41,.65,0,.07,.23,.36,"78704a")
  for d in [-1,1]:
   box(-.36,.73,d*.11,.14,.41,.044,INK)
   box(.025,1.025,.192*d,.17,.18,.074,"393f36")
   box(.15,.53,.19*d,.18,.17,.13,"687055")
   box(.31,.72,d*.21,.16,.13,.13,"443d30")
  box(.15,1.17,0,.19,.13,.15,"3c473d")
  box(.26,1.18,0,.04,.065,.094,"7ba3aa")
  box(.53,.68,.16,.13,.21,.09,INK)
  box(.58,.89,.16,.19,.09,.08,INK)
  box(.55,.79,.16,.55 if u.k in ["MG","AT"] else .85,.11,.11,INK)
  if u.k=="HVI":
   box(.11,.69,0,.41,.56,.56,INK)
   box(.2,1.02,0,.19,.19,.43,"192930")
   for d in [-1,1]:
    box(.06,.84,d*.34,.38,.29,.21,col)
   box(.72,.79,.21,.85,.16,.17,INK)
  if u.k=="MED":box(0,1.32,0,.42,.07,.42,"ffffff")
  if u.k=="SNP":
   box(.95,.79,.16,1.15,.085,.085,INK)
   box(.44,.92,.16,.4,.12,.12,"11171a")
  if u.k=="MTR":
   part(Vector3(.46,.45,-.25),Vector3(.29,1.0,.29),"222933",2)
   box(.46,.12,-.25,.68,.16,.59,INK)
  flush(sample)
  for i in int(u.stats.troops):
   var man=sample.duplicate() if u.k in ["MG","AT"] or i>0 else sample
   if u.k=="AT" and i<2:
    box(.32,1.02,.29,1.36,.26,.24,"484c29")
    flush(man)
   if u.k=="MG" and i==0:
    var weapon=Node3D.new()
    weapon.name="Gun"
    man.add_child(weapon)
    box(.72,.79,.16,1.32,.13,.13,INK)
    box(.52,.65,.15,.24,.28,.24,"1a2528")
    flush(weapon)
    var stand=Node3D.new()
    stand.name="Stand"
    weapon.add_child(stand)
    for d in [-1,1]:box(.95,.4,.16+d*.16,.07,.77,.07,INK)
    flush(stand)
   man.position=Vector3(-floor(i/3.0)*.94+.68,0,(i%3-1)*.96)
   root.add_child(man)
  if u.k in ["MG","AT"]:sample.free()
 return root
func landscape(parent,lanes):
 rng.seed=402
 box(0,-2,0,512,3,556,"61684e")
 for side in [-1,1]:
  box(side*130,-1,0,252,2,556,"909b60")
  box(side*4.16,-.18,0,.68,.27,556,"b4aa78")
 box(0,-.31,0,8,.18,556,"387f91")
 for i in 240:
  box(rng.randf_range(-3.7,3.7),-.212,rng.randf_range(-260,260),.06,.01,rng.randf_range(.25,2),"68abb1")
 for i in 12000:
  var x=rng.randf_range(7,234)*(-1 if i%2 else 1)
  var z=rng.randf_range(-264,264)
  part(Vector3(x,.002,z),Vector3(rng.randf_range(2,6),.005,rng.randf_range(1,4)),["899957","96a266","94a262","8b995e"][i%4],2,rng.randf()*3)
 for i in 23000:
  var x=rng.randf_range(5,234)*(-1 if i%2 else 1)
  var z=rng.randf_range(-264,264)
  box(x,.005,z,rng.randf_range(.3,2),.01,rng.randf_range(.15,.55),["849355","a4a86c","74864f"][i%3],rng.randf())
 for y in lanes:
  box(0,.03,y,480,.065,4.3,"ac996f")
  box(0,.07,y,479,.03,3.4,"77796b")
  for x in range(-238,239,3):box(x,.09,y,1.38,.02,.085,"e1cf9a")
  box(0,.13,y,10,.2,5,"464e4e")
  for j in 19:box(j*.51-4.58,.245,y,.47,.04,4.9,"928979")
  for d in [-1,1]:
   box(0,.45,y+d*2.48,10,.4,.18,"c6bc9c")
   for x in [-4.6,4.6]:box(x,.68,y+d*2.48,.52,1,.48,INK)
  box(0,2,y-2.67,.1,4,.1,INK)
 for d in [-1,1]:
  box(180*d,.023,0,3,.04,400,"b29e73")
 for j in 2:
  var d=1-2*j
  for i in 150:
   var z=rng.randf_range(-266,266)
   if abs(z)<3 or abs(abs(z)-200)<3 or abs(abs(z)-88)<3:continue
   var p=Vector3(d*rng.randf_range(3.6,4.9),-.03,z)
   part(p,Vector3(.68,.5,.78),["888571","acaa91","666955"][i%3],1,i)
 for i in 90:
  var edge=i%2
  var x=rng.randf_range(-228,228) if edge else rng.randf_range(242,256)*(-1 if i%4 else 1)
  var z=rng.randf_range(269,279)*(-1 if i%4==1 else 1) if edge else rng.randf_range(-264,264)
  var h=rng.randf_range(5,20)
  part(Vector3(x,h*.45,z),Vector3(23,h,21),["576859","667665","4a5e54"][i%3],1,i)
  if h>14:part(Vector3(x,h*.81,z),Vector3(8,h*.31,7),"bdc5b8",1,i)
 for i in 13500:
  var x=rng.randf_range(-236,236)
  var z=rng.randf_range(-262,262)
  if abs(x)<5 or abs(z)<5 or abs(abs(z)-200)<5 or abs(abs(z)-88)<5 or abs(abs(x)-180)<4:continue
  if abs(z)<260 and abs(x)<230 and sin(x*.38+z*.22)<.68:continue
  var h=rng.randf_range(1.6,4.4)
  box(x,.43,z,.22,.86,.22,"584334")
  for j in 2:
   part(Vector3(x,h*(.49+j*.27),z),Vector3(h*.57,h*.7,h*.57),["24483b","355f43","4c7347"][i%2+j],1,i)
 flush(parent)

func supply_site(parent,index,side):
 var trim=TEAM[side] if side>=0 else "e8ab44"
 box(0,.10,0,5,.2,4.5,"454d4e")
 if index<0:
  for edge in [-1,1]:
   box(2.1*edge,1.4,1.8,.1,2.8,.1,INK)
   box(2.1*edge,2.8,1.8,.36,.18,.32,"ffe5ad")
   for i in 5:box(edge*1.55,.5,-1.6+i*.79,.25,.7,.26,"d7aa4e")
  for z in [-1,0,1]:
   box(0,.76,z,3.8,1.15,.95,"ab642f" if z else "eac277")
   for i in 7:box(i*.53-1.6,1.38,z,.09,.1,.93,"764832")
  box(0,1.46,0,1.2,.06,3.1,trim)
 elif index==0:
  box(.75,.99,0,2.6,1.8,3.5,"535f5e")
  for z in [-1,1]:
   part(Vector3(-1,1.85,z),Vector3(1.35,3.4,1.35),"8c979d",2)
   part(Vector3(-1,3,z),Vector3(1.4,.46,1.4),trim,2)
   part(Vector3(-1,3.58,z),Vector3(1,.08,1),INK,2)
  for j in 6:box(.85,1.98,j*.48-1.2,2.25,.22,.26,"efba5c")
 elif index==3:
  box(0,1.37,0,4.9,2.6,4.35,"606e70")
  box(0,2.8,0,5.3,.3,4.7,trim)
  for d in [-1,1]:
   box(d*2.47,1.24,0,.1,2.22,3.25,INK)
   for j in 6:box(d*2.54,2.42,j*.55-1.4,.15,.22,.42,"f6b94a" if j%2 else INK)
   box(0,3,d*1.23,4.25,.19,.57,INK)
   for i in 7:box(-1.83+i*.61,3.12,d*1.23,.45,.1,.47,"98a3a2")
  box(0,3.12,0,1.82,.28,1.58,"404f49")
  box(1.17,3.28,0,2.25,.17,.18,INK)
 elif index==4:
  box(0,1,0,4.3,2,3.9,"82735d")
  box(0,2.1,0,4.6,.25,4.2,INK)
  for d in [-1,1]:
   box(0,1.63,d*2,4.45,.34,.17,trim)
   box(d*2.19,.99,0,.15,1.91,1.24,"41484a")
   box(0,2.29,0,3.4,.1,.33,"f4be5b",d*.76)
   for i in 3:box(d*1.8,2.42,i*.76-.76,.62,.39,.63,"69734f")
 else:
  box(0,.9,0,4,1.6,3.8,"8b907d")
  box(0,1.8,0,4.4,.26,4.1,trim)
  for i in [-1,1]:
   box(i*2,.8,0,.12,1.48,2.3,INK)
   box(i,2,0,.6,.2,3.68,"38474c")
 if index>=0:
  var depth=2.25 if index==3 else 2.0
  for side_dir in [-1,1]:
   for j in 6:
    var x=-1.8+j*.72
    box(x,.44,depth*side_dir,.61,.54,.19,"66665c" if j%2 else "75756a")
    if index!=0:
     box(x,1.32,depth*side_dir,.54,.34,.11,"26343a")
     box(x,1.29,depth*side_dir,.06,.38,.14,"929384")
     box(x,1.1,depth*side_dir,.59,.08,.19,"a5a28f")
   for j in 3:
    box(2.18*side_dir,.24,j*.48-1.69,.57,.37,.43,"ad864b" if j%2 else "69563d")
   box(2.21*side_dir,1.68,1.43,.29,.12,.28,"ffce77")
  if index==3:
   for j in 7:box(2.51,2.17-j*.12,0,.09,.085,3.14,"777f7b")
   for d in [-1,1]:box(2.78,.14,d*1.56,.56,.1,.09,"ffd680")
  elif index in [1,2]:
   for j in 7:box(-.37,2.02,j*.5-1.5,.65,.18,.38,"515b5e")
   box(-1.77,2.84,1.36,.048,2,.048,INK)
   for j in 3:box(-1.77,3.78-j*.21,1.36,.79-j*.15,.048,.048,INK)
 flush(parent)

var grain
func grit():
 if grain:return grain
 var noise=FastNoiseLite.new()
 noise.seed=391
 noise.frequency=.044
 noise.fractal_octaves=5
 var tile=noise.get_seamless_image(256,256)
 var img=Image.create(256,256,false,Image.FORMAT_RGB8)
 var rand=RandomNumberGenerator.new()
 rand.seed=82
 for y in 256:
  for x in 256:
   var value=.56+tile.get_pixel(x,y).r*.51+rand.randf_range(-.16,.16)
   img.set_pixel(x,y,Color(value,value,value))
 img.generate_mipmaps()
 grain=ImageTexture.create_from_image(img)
 return grain

func beam(a,b,width,color):
 var length=a.distance_to(b)
 if length<.001:return
 var axis=(b-a)/length
 var cross=axis.cross(Vector3.FORWARD if abs(axis.z)<.99 else Vector3.RIGHT).normalized()
 var basis=Basis(cross,axis,cross.cross(axis)) * Basis.from_scale(Vector3(width,length,width))
 if not batches.has(0):batches[0]=[]
 batches[0].append([Transform3D(basis,(a+b)*.5),Color(color).srgb_to_linear()])
