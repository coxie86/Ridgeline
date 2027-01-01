extends RefCounted
# Batch each model's parts by primitive. The same soldier mesh is shared by its squad.
var batches={}
var tile_span=32.0
# Index decorative instances by their parent plant's position. Construction
# touches only nearby tiles and leaves the shared terrain meshes intact.
var plant_origin=null
var foliage_tiles={}
const TILE=16.0

func clear_ground(area):
 var first=Vector2i((area.position/TILE).floor())
 var last=Vector2i((area.end/TILE).floor())
 for x in range(first.x,last.x+1):
  for z in range(first.y,last.y+1):
   var tile=foliage_tiles.get(Vector2i(x,z))
   if tile==null:continue
   for i in range(tile.size()-1,-1,-1):
    var item=tile[i]
    if not area.has_point(item[0]):continue
    item[1].set_instance_transform(item[2],Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.DOWN*100))
    tile.remove_at(i)

var painting_armour=false
var finish_texture
var rng=RandomNumberGenerator.new()
const TEAM=["279ad8","db5943"]
const PULSE_TIP=1.18
const HEAVY_TIP=1.28
const GAUSS_TIP=1.49
const INK="273239"
func part(p,size,col,kind=0,rot=0.0):
 if not batches.has(kind):batches[kind]=[]
 batches[kind].append([Transform3D(Basis(Vector3.UP,rot)*Basis.from_scale(size),p),Color(col).srgb_to_linear(),plant_origin])
func box(x,y,z,w,h,d,col,a=0.0):
 part(Vector3(x,y,z),Vector3(w,h,d),col,0,a)
func primitive(k):
 var geo
 if k==0:geo=BoxMesh.new()
 elif k==6:
  geo=PrismMesh.new()
  geo.size=Vector3.ONE
 elif k in [3,4]:
  geo=SphereMesh.new()
  geo.radial_segments=5 if k==4 and tile_span>32 else 7
  geo.rings=2 if k==4 and tile_span>32 else 4
  geo.height=1
  geo.radius=.5
 else:
  geo=CylinderMesh.new()
  geo.radial_segments=7 if k in [1,5] else 20 if tile_span>32 else 12
  geo.rings=0
  geo.height=1
  geo.top_radius=0.05 if k in [1,5] else 0.5
  geo.bottom_radius=0.5
 return geo

# Bake rigid details into one shared mesh per moving part. Preserve the
# independent skeleton, muzzle nodes and upgrade attachments.
var uniform_meshes={}
func uniform_part(parent,key):
 if not uniform_meshes.has(key):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for k in batches:
   var data=primitive(k).get_mesh_arrays()
   var vertices=data[Mesh.ARRAY_VERTEX]
   var normals=data[Mesh.ARRAY_NORMAL]
   for entry in batches[k]:
    var transform=entry[0]
    var normal_basis=transform.basis.inverse().transposed()
    st.set_color(entry[1])
    for idx in data[Mesh.ARRAY_INDEX]:
     st.set_normal((normal_basis*normals[idx]).normalized())
     st.add_vertex(transform*vertices[idx])
  st.index()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=.9
  preload("res://visuals.gd").detail(mat)
  st.set_material(mat)
  uniform_meshes[key]=st.commit()
 var view=MeshInstance3D.new()
 view.mesh=uniform_meshes[key]
 parent.add_child(view)
 batches.clear()

func flush(parent,override=null):
 for k in batches:
  var geo=primitive(k)
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=0.9
  if k in [4,5]:
   mat.albedo_texture=foliage()
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
   mat.alpha_scissor_threshold=.48
   mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   mat.uv1_triplanar=true
   mat.uv1_world_triplanar=true
   mat.uv1_scale=Vector3.ONE*.56
  elif painting_armour:
   mat.albedo_texture=armour_finish()
   mat.uv1_triplanar=true
   mat.uv1_scale=Vector3.ONE*.46
   mat.roughness=.78
  elif not override and batches[k].size()>500:
   mat.albedo_texture=grit()
   mat.uv1_triplanar=true
   mat.uv1_world_triplanar=true
   mat.uv1_scale=Vector3.ONE*.13
  if not override:preload("res://visuals.gd").detail(mat,k in [4,5])
  geo.material=override if override else mat
  # A map-wide MultiMesh has one bounding box. Split static scenery
  # spatially so off-camera tiles can be culled in colour and shadow passes.
  var entries=batches[k]
  if entries.size()>500:
   var tiles={}
   for entry in entries:
    var pos=entry[0].origin
    var cell=Vector2i(floori(pos.x/tile_span),floori(pos.z/tile_span))
    if not tiles.has(cell):tiles[cell]=[]
    tiles[cell].append(entry)
   for tile in tiles.values():emit_instances(parent,geo,tile)
  else:emit_instances(parent,geo,entries)
 batches.clear()

func emit_instances(parent,geo,entries):
 var mesh=MultiMesh.new()
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_colors=true
 mesh.mesh=geo
 mesh.instance_count=entries.size()
 for i in entries.size():
  var entry=entries[i]
  mesh.set_instance_transform(i,entry[0])
  mesh.set_instance_color(i,entry[1])
  if entry.size()>2 and entry[2]!=null:
   var cell=Vector2i((entry[2]/TILE).floor())
   if not foliage_tiles.has(cell):foliage_tiles[cell]=[]
   foliage_tiles[cell].append([entry[2],mesh,i])
 var view=MultiMeshInstance3D.new()
 view.multimesh=mesh
 parent.add_child(view)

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
const TANK_SCALE={"LT":.92,"HT":1.44}
const IFV_MUZZLE=Vector3(2.28,2.12,0)

func gun_truck(root,suit,col):
 # Low loading deck, exposed tracked bogies and a separate cab.
 box(0,.72,0,5.92,.36,1.82,INK)
 box(-.12,1.02,0,5.96,.2,2.46,suit)
 for d in [-1,1]:
  for x in [-1.54,1.47]:
   box(x,.48,d*.98,2.37,.65,.46,"242722")
   for j in 5:
    var hub=x-1.06+j*.53
    shaft(Vector3(hub,.43,d*.73),Vector3(hub,.43,d*1.23),.63,"262724")
    shaft(Vector3(hub,.43,d*1.23),Vector3(hub,.43,d*1.26),.46,suit)
    shaft(Vector3(hub,.43,d*1.26),Vector3(hub,.43,d*1.3),.19,INK)
   for j in 15:
    box(x-1.26+j*.18,.088,d*.99,.168,.14,.55,"393831")
   for signum in [-1,1]:
    slope(Vector3(x+signum*1.27,.46,d*.99),Vector3(.69,.14,.53),signum*1.27,"393831")
   box(x,.89,d*.98,2.89,.13,.59,suit)
  # Rear stabilisers, lockers, ammunition canisters and hazard strips.
  box(-2.04,1.36,d*.76,1.73,.52,.68,suit)
  for j in 3:
   box(-2.57+j*.53,1.64,d*.76,.49,.05,.57,"8a896d")
   box(-2.57+j*.53,1.43,d*1.11,.21,.055,.04,INK)
  box(-2.96,.8,d*.98,.2,.93,.29,INK)
  box(-2.96,.36,d*.98,.52,.13,.52,suit)
  for j in 4:box(-3.068,.58+j*.14,d*.98,.03,.067,.28,"efac42")
  box(-1.25,1.02,d*1.25,.83,.17,.06,col)
  box(1.94,1.56,d*1.06,1.17,.99,.09,suit)
  box(2.03,1.79,d*1.117,.79,.42,.035,"263c46")
  box(1.78,1.46,d*1.122,.24,.046,.031,INK)
  box(2.67,1.7,d*1.23,.1,.33,.18,INK)
  box(2.95,1.19,d*.83,.14,.16,.29,"ffe7af")
  box(2.23,1.04,d*1.27,.57,.12,.07,col)
  shaft(Vector3(1.19,1.01,d*.93),Vector3(1.19,2.36,d*.93),.16,INK)
 box(2.14,1.56,0,1.57,1.07,2.06,suit)
 box(2.91,1.8,0,.07,.48,1.98,"2e4854")
 box(2.95,1.81,0,.05,.5,.09,suit)
 box(2.1,2.11,0,1.72,.14,2.26,"828366")
 box(2.1,2.2,0,.85,.05,.86,suit)
 box(3,.98,0,.2,.22,2.34,"393e36")
 for j in 4:box(2.94,1.14+j*.09,0,.055,.05,1.12,INK)
 part(Vector3(0,1.25,0),Vector3(2.05,.31,2.05),"393e36",2)
 flush(root)
 launcher(root,"ART")
 var mount=Node3D.new()
 mount.name="Turret"
 root.add_child(mount)
 box(-.32,1.63,0,1.48,.59,1.36,INK)
 for d in [-1,1]:
  box(-.19,1.77,d*.59,1.52,.83,.24,suit)
  shaft(Vector3(0,1.88,d*.71),Vector3(0,1.88,d*.81),.49,"90917a")
  box(-.53,2.21,d*.59,.47,.08,.26,col)
 flush(mount)

# Author the gun in hull coordinates, then hinge it at the trunnions.
# Only the sliding assembly recoils. The parent mount traverses in yaw.
func fit_barrel(mount,hinge,tip,recoil):
 var barrel=Node3D.new()
 barrel.name="Barrel"
 mount.add_child(barrel)
 barrel.position=hinge
 var slide=Node3D.new()
 slide.name="Slide"
 barrel.add_child(slide)
 slide.position=-hinge
 flush(slide)
 var muzzle=Marker3D.new()
 muzzle.name="Muzzle"
 slide.add_child(muzzle)
 muzzle.position=tip
 barrel.set_meta("stroke",recoil)

func carrier(root,suit,col):
 # Eight tyres, sloping bow, high troop bay and rear ramp.
 box(0,.82,0,4.73,.59,1.9,INK)
 box(-.31,1.24,0,4.19,.77,2.15,suit)
 box(-.42,1.59,0,3.93,.34,1.94,"797d68")
 slope(Vector3(1.92,1.28,0),Vector3(1.44,.27,2.02),-.58,suit)
 slope(Vector3(2.26,.73,0),Vector3(.71,.22,2.01),.59,"4e5345")
 box(-2.43,1.1,0,.08,1.16,1.66,INK)
 box(-2.49,1.1,0,.06,1.04,1.51,suit)
 for j in 6:box(-2.54,.74+j*.12,0,.04,.046,1.26,"525b4e")
 for d in [-1,1]:
  for x in [-1.82,-.68,.66,1.8]:
   shaft(Vector3(x,.5,d*.81),Vector3(x,.5,d*1.26),.99,"212121")
   shaft(Vector3(x,.5,d*1.26),Vector3(x,.5,d*1.31),.58,"676c5d")
   shaft(Vector3(x,.5,d*1.31),Vector3(x,.5,d*1.34),.26,INK)
  box(-.12,1.04,d*1.115,4.65,.15,.3,"525a49")
  for j in 4:
   var x=-1.96+j*.67
   box(x,1.32,d*1.1,.615,.35,.12,"72765f")
   box(x,1.568,d*1.077,.43,.14,.08,"243b43")
   box(x,1.63,d*1.11,.45,.043,.1,INK)
  box(.92,1.56,d*1.08,.59,.22,.06,"28444c")
  box(-2.44,1.22,d*.97,.1,.19,.11,"e34b2c")
  box(2.31,1.14,d*.86,.16,.11,.24,"ffdf98")
  box(-1.53,1.805,d*.42,1.21,.088,.75,INK)
  box(-1.53,1.864,d*.42,1.12,.05,.67,"8d907b")
  box(-1.54,1.897,d*.42,.13,.03,.67,col)
  box(1.18,1.78,d*.48,.46,.1,.66,INK)
  box(1.38,1.83,d*.48,.09,.08,.61,"638793")
  box(.66,1.34,d*1.121,.29,.36,.065,col)
  beam(Vector3(-2.23,1.7,d*.87),Vector3(-2.41,2.62,d*.87),.026,INK)
 part(Vector3(0,1.82,0),Vector3(1.15,.18,1.15),INK,2)
 flush(root)
 var turret=Node3D.new()
 turret.name="Turret"
 root.add_child(turret)
 box(-.12,2.08,0,1.1,.42,.87,suit)
 box(-.26,2.39,-.2,.42,.25,.3,INK)
 box(-.04,2.39,-.2,.035,.13,.23,"83c2d6")
 flush(turret)
 shaft(Vector3(.31,2.12,0),Vector3(.92,2.12,0),.22,INK)
 shaft(Vector3(.92,2.12,0),IFV_MUZZLE,.108,"393b37")
 shaft(Vector3(2.07,2.12,0),IFV_MUZZLE,.16,INK)
 fit_barrel(turret,Vector3(.4,2.12,0),IFV_MUZZLE,.08)

func flak_mount(root,suit,col,emitter=false):
 var mount=Node3D.new()
 mount.name="Turret"
 root.add_child(mount)
 mount.position.x=-.82
 part(Vector3(0,1.84,0),Vector3(1.68,.25,1.68),INK,2)
 box(0,2.17,0,1.42,.55,1.38,suit)
 for d in [-1,1]:
  box(-.18,2.33,d*.71,.92,.65,.29,"484e45")
  box(-.18,2.43,d*.87,.88,.16,.05,col)
  box(.31,2.57,d*.47,.46,.28,.27,INK)
 box(-.52,2.85,0,.12,.85,.12,INK)
 box(-.52,3.24,0,.22,.62,1.45,"303c40")
 box(-.39,3.24,0,.05,.46,1.33,"637d82")
 flush(mount)
 var hinge=Vector3(.3,2.65,0)
 var tip=Vector3(2.84,2.65,0)
 if emitter:
  root.set_meta("microwave",true)
  box(.54,2.65,0,.86,.68,1.26,suit)
  for j in 5:box(.16+j*.15,2.65,0,.06,.88,1.42,INK)
  box(1.01,2.65,0,.15,.84,1.55,"364655")
  for j in 3:box(1.1,2.43+.22*j,0,.05,.12,1.34,"83eaf8")
  fit_barrel(mount,hinge,Vector3(1.14,2.65,0),0)
  return
 box(.5,2.65,0,.76,.38,.45,suit)
 shaft(hinge,tip,.115,INK)
 shaft(Vector3(.72,2.65,0),Vector3(1.54,2.65,0),.24,"50565b")
 shaft(Vector3(2.55,2.65,0),tip,.19,INK)
 fit_barrel(mount,hinge,tip,.13)

func unit(u):
 if u.k=="4WD":
  var scout=Node3D.new()
  box(0,.76,0,3.8,.68,1.83,"515b47")
  box(-.28,1.38,0,2.42,.73,1.69,"65735a")
  box(-.28,1.78,0,2.48,.12,1.8,TEAM[u.side])
  box(.95,1.45,0,.1,.41,1.54,"243946")
  box(-.9,2.2,.44,.04,.92,.04,INK)
  for d in [-1,1]:
   box(1.92,.88,.65*d,.08,.19,.31,"ffecaf")
   for x in [-1.22,1.22]:
    shaft(Vector3(x,.51,.76*d),Vector3(x,.51,1.13*d),.98,INK)
    shaft(Vector3(x,.51,1.13*d),Vector3(x,.51,1.16*d),.46,"747765")
    box(x*.46-.23,1.46,.86*d,.96,.4,.05,"243946")
  flush(scout)
  return scout
 if u.k in ["UGV","HKD"]:
  painting_armour=true
  var drone_model=ground_drone(u.side) if u.k=="UGV" else hunter_drone(u.side)
  painting_armour=false
  return drone_model
 if u.k=="JET":return strike_aircraft(u.side)
 var root=Node3D.new()
 var col="4184a5" if not u.side else "bd5541"
 var suit="68745d" if not u.side else "866c53"
 painting_armour=u.tank
 if u.get("air",false):
  helicopter(root,u.k=="TH",suit,col)
  painting_armour=false
  return root
 if u.k in ["RKT","FLK"]:
  box(0,.72,0,4.9,.53,1.85,suit)
  box(1.7,1.3,0,1.35,1.34,1.94,suit)
  box(1.81,1.64,0,1.21,.51,1.99,"233849")
  box(1.68,1.99,0,1.5,.14,2,suit)
  for d in [-1,1]:
   for x in [-1.9,-.93,.25,1.7]:
    shaft(Vector3(x,.44,d*.77),Vector3(x,.44,d*1.19),.91,"22211f")
    shaft(Vector3(x,.44,d*1.18),Vector3(x,.44,d*1.22),.52,"676658")
   box(2.4,1,d*.69,.1,.24,.34,"ffea9d")
   box(-.85,1.37,.84*d,2.87,.75,.17,suit)
  flush(root)
  if u.k=="RKT":launcher(root,"RKT")
  else:flak_mount(root,suit,col,u.get("microwave",false))
  painting_armour=false
  return root
 if u.k in ["ART","IFV"]:
  if u.k=="ART":gun_truck(root,suit,col)
  else:carrier(root,suit,col)
  painting_armour=false
  return root
 if u.tank:
  root.scale=Vector3.ONE*TANK_SCALE[u.k]
  box(0,.69,0,3.39,.69,1.76,suit)
  # Raked glacis, belly plate, forward tow lugs.
  slope(Vector3(1.61,.85,0),Vector3(1.15,.26,1.85),-.53,suit)
  slope(Vector3(1.84,.4,0),Vector3(.59,.19,1.79),.66,"484d41")
  for d in [-1,1]:
   box(0,.46,d*.929,3.27,.58,.38,"242622")
   for j in 8:
    var x=-1.56+j*.446
    var y=.319 if j in [1,2,3,4,5,6] else .455
    shaft(Vector3(x,y,d*.735),Vector3(x,y,d*1.132),.531,"292926")
    shaft(Vector3(x,y,d*1.13),Vector3(x,y,d*1.163),.393,suit)
    shaft(Vector3(x,y,d*1.162),Vector3(x,y,d*1.202),.183,"4a4e40")
   for j in 19:
    var x=-1.62+j*.18
    box(x,.066,d*.942,.169,.118,.44,"38352f")
    box(x,.76,d*.942,.169,.076,.44,"39382f")
   for end in [-1,1]:
    for j in 6:
     var angle=(j-2.5)*.51
     slope(Vector3(end*(1.56+.357*cos(angle)),.432+.35*sin(angle),d*.94),Vector3(.17,.09,.45),end*(angle+PI*.5),"393931")
   box(0,.897,d*.943,3.84,.156,.54,suit)
   for j in 7:
    var x=-1.532+j*.51
    box(x,.779,d*1.17,.486,.412,.14,suit if j%2 else "686a53")
    box(x,.942,d*1.247,.395,.038,.022,"a59c7c")
    for dx in [-.16,.16]:box(x+dx,.69,d*1.248,.046,.049,.023,INK)
   box(.97,.79,d*1.25,.18,.324,.022,col)
   box(1.75,1.01,d*.912,.262,.162,.287,INK)
   box(1.89,1.02,d*.912,.027,.086,.193,"ffe8a9")
   box(-1.804,.991,d*1.007,.056,.083,.159,"ab442d")
   box(-1.3,1.055,d*.553,.722,.126,.451,INK)
   for j in 10:box(-1.61+j*.068,1.12,d*.558,.028,.037,.437,"777865")
   for x in [-1.48,1.53]:box(x,1.017,d*1.095,.21,.075,.085,"959079")
  box(0,1.046,0,2.85,.186,1.48,suit)
  part(Vector3(0,1.152,0),Vector3(1.845,.16,1.65),"353831",2)
  flush(root)
  var turret=Node3D.new()
  turret.name="Turret"
  root.add_child(turret)
  for d in [-1,1]:
   for j in 3:
    box(-.76+j*.54,1.45,d*.69,.48,.46,.18,suit,d*.09)
   box(.69,1.53,d*.49,.6,.48,.33,suit,d*.46)
   box(-1.32,1.35,.54*d,.39,.37,.36,"48493b")
  for i in 4:box(-.83+i*.18,1.81,.46,.11,.14,.16,"202a2b")
  box(.36,1.9,-.36,.28,.26,.33,INK)
  box(.51,1.93,-.36,.04,.11,.23,"85bfc9")
  box(-.25,1.42,0,1.76,.53,1.35,suit)
  for d in [-1,1]:
   slope(Vector3(.64,1.493,d*.378),Vector3(.86,.345,.64),-.37,suit)
   box(-.72,1.437,d*.825,.19,.29,.027,col)
   for i in 4:
    var start=Vector3(-.135+i*.112,1.61,d*.699)
    shaft(start,start+Vector3(.08,.198,d*.121),.092,"2c332d")
   beam(Vector3(-1.2,1.74,.49*d),Vector3(-1.07,2.66,.515*d),.019,INK)
  box(-.25,1.72,0,1.53,.1,1.22,suit)
  if u.k=="HT":
   for d in [-1,1]:
    for j in 5:
     box(-.96+j*.365,1.52,d*.892,.33,.38,.165,"686c57")
    box(-1.28,1.57,d*.47,.32,.43,.77,suit)
    box(-1.29,1.81,d*.47,.18,.045,.72,col)
  # Rear basket, rolled tarp, tie downs and periscope ring.
  for d in [-1,1]:
   for y in [1.32,1.54]:
    box(-1.59,y,d*.38,.036,.034,.76,INK)
    box(-1.36,y,d*.76,.49,.034,.038,INK)
   for x in [-1.59,-1.17]:box(x,1.46,d*.76,.04,.35,.04,INK)
   for j in 4:
    var theta=(j+.5)*PI/4
    box(.12+.265*cos(theta),1.91,-.21+d*.265*sin(theta),.055,.083,.116,"1b333c",-d*theta)
  shaft(Vector3(-1.43,1.52,-.63),Vector3(-1.43,1.52,.63),.255,"877c5b")
  for z in [-.43,.43]:shaft(Vector3(-1.43,1.52,z),Vector3(-1.43,1.52,z+.054),.265,INK)
  flush(turret)
  var muzzle=3.22
  shaft(Vector3(.34,1.48,0),Vector3(muzzle,1.48,0),.167 if u.k=="HT" else .118,"514e43")
  for segment in [[.67,1.25,.285],[1.3,1.67,.22],[muzzle-.26,muzzle,.191]]:
   shaft(Vector3(segment[0],1.48,0),Vector3(segment[1],1.48,0),segment[2],suit)
  shaft(Vector3(muzzle,1.48,0),Vector3(muzzle+.014,1.48,0),.11,"141919")
  fit_barrel(turret,Vector3(.73,1.48,0),Vector3(muzzle+.014,1.48,0),.18)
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
   box(0,1.96,0,.44,.26,.26,INK)
   box(-.03,1.98,.24,.29,.25,.17,"56573a")
   flush(roof)
   shaft(Vector3(.1,2.05,0),Vector3(1.05,2.05,0),.071,INK)
   fit_barrel(roof,Vector3(.16,2.05,0),Vector3(1.05,2.05,0),.035)
  painting_armour=false
 else:
  var sample=Node3D.new()
  soldier(sample,u,col,suit)
  for i in int(u.stats.troops):
   var man=sample.duplicate() if u.k in ["MG","AT","DRN"] or i>0 else sample
   if u.k=="DRN":
    if i==0:
     box(-.41,.32,0,.22,.57,.58,"394343")
     for y in [.11,.31,.51]:box(-.53,y,0,.03,.055,.52,"c49949")
    else:
     shaft(Vector3(-.29,.47,.19),Vector3(-.29,1.14,.19),.029,INK)
     box(.34,.39,-.13,.08,.22,.32,INK)
     box(.386,.39,-.13,.015,.17,.26,"55d3dc")
    flush(man.get_node("Body"))
   if u.k=="AT" and i<2:
    shaft(Vector3(-.57,.55,.245),Vector3(.89,.55,.245),.165,"545935")
    for x in [-.57,-.36,.55,.86]:shaft(Vector3(x,.55,.245),Vector3(x+.064,.55,.245),.199,INK)
    var tube=Node3D.new()
    tube.name="Tube"
    man.get_node("Body").add_child(tube)
    flush(tube)
   if u.k=="MG" and i==0:
    var weapon=Node3D.new()
    weapon.name="Gun"
    man.add_child(weapon)
    shaft(Vector3(.32,1.24,.14),Vector3(1.41,1.24,.14),.092,INK)
    box(.52,1.13,.15,.24,.28,.24,"1a2528")
    for j in 7:box(.44+j*.044,1.245,.288,.031,.05,.13,"be9956")
    box(.61,1.322,.14,.39,.067,.117,"465150")
    shaft(Vector3(.85,1.24,.14),Vector3(1.19,1.24,.14),.118,"394344")
    flush(weapon)
    var stand=Node3D.new()
    stand.name="Stand"
    weapon.add_child(stand)
    stand.position=Vector3(.95,1.21,.14)
    for d in [-1,1]:
     beam(Vector3.ZERO,Vector3(.12,-1.18,d*.32),.052,INK)
     box(.12,-1.18,d*.32,.134,.037,.084,"484d42")
    flush(stand)
   man.get_node("Body").scale=Vector3.ONE*(.97+.016*(i%4))
   man.get_node("Spine").scale=man.get_node("Body").scale
   man.position=Vector3(-floor(i/3.0)*.94+.68,0,(i%3-1)*.96)
   root.add_child(man)
  if u.k=="MTR":launcher(root.get_child(0),"MTR")
  if u.k in ["MG","AT","DRN"]:sample.free()
 return root
func landscape(parent,lanes):
 rng.seed=402
 box(0,-2,0,512,3,556,"61684e")
 for side in [-1,1]:
  box(side*130,-1,0,252,2,556,"909b60")
 flush(parent,preload("res://ground_finish.gd").material(parent.weather,false))
 for side in [-1,1]:
  box(side*4.16,-.18,0,.68,.27,556,"b4aa78")
 box(0,-.31,0,8,.18,556,"387f91")
 for i in 240:
  box(rng.randf_range(-3.7,3.7),-.212,rng.randf_range(-260,260),.06,.01,rng.randf_range(.25,2),"68abb1")
 flush(parent)
 # Short tufts follow patches of tall meadow grass, clear of the crossings.
 var meadow=RandomNumberGenerator.new()
 meadow.seed=1289
 for j in 7200:
  var x=meadow.randf_range(6,228)*(-1 if j%2 else 1)
  var z=meadow.randf_range(-254,254)
  if absf(absf(x)-180)<2 or lanes.any(func(y):return absf(y-z)<2.8):continue
  var foot=Vector3(x,0,z)
  for k in 4:
   var h=meadow.randf_range(.12,.34)
   var spread=Vector3(cos(j+k*2.4),0,sin(j+k*2.4))
   beam(foot+spread*.08,foot+spread*.24+Vector3.UP*h,.049,["847344","817c42","63763f","9e914d"][(j+k)%4])
 # Verge tufts and seed heads in scattered clumps on the river banks.
 for j in 820:
  var z=rng.randf_range(-255,255)
  if lanes.any(func(y):return absf(y-z)<3.1):continue
  var x=(1 if j%2 else -1)*rng.randf_range(4.57,5.85)
  for k in 5:
   var foot=Vector3(x+.11*cos(k*2.4),0,z+.24*sin(k*2.4))
   var stem=foot+Vector3(.13*cos(k),rng.randf_range(.23,.76),.1*sin(j))
   beam(foot,stem,.034,"85854a")
   if k<2:beam(stem,stem+Vector3.UP*.13,.061,"967247")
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
  if parent.sim.supply.depots.any(func(site):return maxf(absf(site.p.x-x),absf(site.p.y-z))<14):continue
  if abs(x)<5 or abs(z)<5 or abs(abs(z)-200)<5 or abs(abs(z)-88)<5 or abs(abs(x)-180)<4:continue
  if abs(z)<260 and abs(x)<230 and sin(x*.38+z*.22)<.68:continue
  var h=rng.randf_range(1.6,4.4)
  plant_origin=Vector2(x,z)
  box(x,h*.43,z,.14,h*.86,.14,"584334")
  part(Vector3(x,h*.5,z),Vector3(h*.46,h*.84,h*.46),"465338",1,i)
  for j in 4:
   var spread=h*(.71-j*.125)
   part(Vector3(x+.06*cos(i+j),h*(.35+j*.19),z+.06*sin(i+j)),Vector3(spread,h*.41,spread),["41583e","556944","62784d","798456","838d60"][i%2+j],5,i+j)
 plant_origin=null
 flush(parent)

func supply_site(parent,index,side):
 var trim=TEAM[side] if side>=0 else "e8ab44"
 if index==5:
  box(0,.03,0,12,.22,12,"505b5b")
  for d in [-1,1]:
   box(d*1.04,.16,0,.44,.034,3.8,"fff4cb")
   box(d*5.65,.16,0,.18,.04,11.6,trim)
   for j in 6:
    box(d*5.65,.24,-5+j*2,.21,.16,.26,"ffe194")
  box(0,.16,0,2.1,.04,.42,"fff4cb")
  for j in 40:
   var angle=TAU*j/40
   box(4.18*cos(angle),.16,4.18*sin(angle),.23,.04,.64,"efc665",-angle)
  # Short takeoff strip beside the helicopter pad.
  box(0,.045,-9,34,.13,5.6,"38434a")
  for j in 11:box(-15+3*j,.12,-9,1.55,.03,.13,"fff5d5")
  for d in [-1,1]:
   box(0,.12,-9+d*2.55,33,.03,.09,"eeeacf")
   for j in 6:box(15*d,.13,-11+j*.78,2.3,.03,.29,"eeeacf")
   for j in 12:box(-16+j*2.9,.18,-9+d*2.73,.15,.13,.15,"8fdcff")
  box(-11,2,0,9,4,10,"65737a")
  box(-11,4.14,0,9.4,.33,10.3,"97a4a7")
  box(-11,1.83,-5.05,8,3.6,.18,INK)
  box(-11,3.82,-5.14,8,.24,.16,trim)
  for j in 8:box(-15+j*1.14,4.35,0,.1,.11,10,"526169")
  # Low fuel station and operations hut clear of the rotor disc.
  box(4.45,1.1,5.24,3.2,2,1.64,"89938a")
  box(4.45,1.65,5.24,3.25,.51,1.69,"233743")
  box(4.45,2.21,5.24,3.48,.22,1.89,trim)
  shaft(Vector3(5,2.3,5),Vector3(5,4.4,5),.085,INK)
  box(5,4.4,5,.17,.18,.17,"ff5435")
  for j in 3:
   var x=-5.1+j*.96
   shaft(Vector3(x,.14,5.32),Vector3(x,1.63,5.32),.85,"a39a78")
   shaft(Vector3(x,1.21,5.32),Vector3(x,1.44,5.32),.88,trim)
  flush(parent)
  return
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
 batches[0].append([Transform3D(basis,(a+b)*.5),Color(color).srgb_to_linear(),plant_origin])
# Orient the long axis of a round mesh between two points.
func shaft(a,b,width,color,kind=2):
 var axis=a.direction_to(b)
 var right=axis.cross(Vector3.FORWARD if abs(axis.z)<.99 else Vector3.RIGHT).normalized()
 var frame=Basis(right,axis,right.cross(axis))*Basis.from_scale(Vector3(width,a.distance_to(b),width))
 if not batches.has(kind):batches[kind]=[]
 batches[kind].append([Transform3D(frame,(a+b)*.5),Color(color).srgb_to_linear(),plant_origin])

func soldier(sample,u,col,suit):
 var cloth="777959" if not u.side else "88735c"
 var web="918363"
 var plate="474e40" if not u.side else "594d40"
 var heavy=u.k=="HVI"
 for d in [-1,1]:
  var leg=Node3D.new()
  leg.position=Vector3(0,.8,d*.124)
  sample.add_child(leg)
  shaft(Vector3(0,.08,0),Vector3(.07,-.46,0),.235,suit,3)
  box(.02,-.21,d*.097,.16,.16,.078,cloth)
  box(.114,-.363,0,.107,.158,.166,plate)
  uniform_part(leg,suit+"leg"+str(d))
  var shin=Node3D.new()
  shin.name="Shin"
  shin.position=Vector3(.067,-.37,0)
  leg.add_child(shin)
  shaft(Vector3(0,.09,0),Vector3(-.09,-.356,0),.186,cloth,3)
  shaft(Vector3(-.06,-.222,0),Vector3(-.083,-.38,0),.15,"44382b")
  box(-.025,-.355,0,.263,.109,.155,"42392d")
  box(-.016,-.411,0,.29,.041,.163,"262622")
  box(.041,-.114,0,.059,.17,.16,plate)
  for j in 3:box(.019,-.246-j*.032,0,.025,.016,.116,"736756")
  uniform_part(shin,cloth+"shin")
 var body=Node3D.new()
 body.name="Body"
 body.position.y=.8
 sample.add_child(body)
 # Pelvis, fatigues, armour carrier, webbing and radio.
 part(Vector3(0,.015,0),Vector3(.32,.29,.407),suit,3)
 part(Vector3(.023,.285,0),Vector3(.362,.606,.48),cloth,3)
 box(.012,.267,0,.319,.41,.405,plate)
 box(.018,.07,0,.35,.08,.435,"343930")
 box(-.196,.302,0,.18,.414,.367,suit)
 box(-.291,.32,0,.07,.263,.32,cloth)
 box(-.246,.554,-.129,.095,.165,.09,INK)
 shaft(Vector3(-.24,.6,-.13),Vector3(-.3,.965,-.13),.012,INK)
 for d in [-1,1]:
  box(-.322,.318,d*.096,.028,.345,.035,plate)
  beam(Vector3(.186,.27,d*.145),Vector3(.104,.533,d*.144),.049,web)
  box(-.05,.077,d*.24,.17,.175,.084,suit)
  box(-.2,.46,d*.19,.1,.055,.028,col)
 for j in 4:
  box(.196,.188,(j-1.5)*.087,.08,.165,.079,suit)
  box(.235,.248,(j-1.5)*.087,.018,.056,.08,web)
 # Role equipment on the pack and utility belt.
 for d in [-1,1]:
  box(-.343,.417,d*.099,.026,.052,.054,"b4a583")
  box(-.175,.304,d*.211,.119,.191,.081,"4b503c")
  box(-.175,.379,d*.211,.132,.037,.089,web)
 if u.k=="ENG":
  beam(Vector3(-.36,.06,-.18),Vector3(-.36,.57,.16),.042,"9e8059")
  box(-.368,.075,-.165,.043,.182,.151,INK)
 elif u.k=="SNP":
  for j in 9:box(-.33,.443-.047*(j%3),-.2+.05*j,.074,.179,.054,[cloth,plate,suit][j%3])
 elif u.k in ["MTR","MG"]:
  for j in 3:box(-.355,.287,(j-1)*.128,.105,.297,.109,"615a3c")
 elif u.k!="MED":
  shaft(Vector3(-.195,.528,-.22),Vector3(-.195,.528,.22),.132,"978463")
  for z in [-.15,.11]:shaft(Vector3(-.195,.528,z),Vector3(-.195,.528,z+.04),.139,plate)
 var spine=Node3D.new()
 spine.name="Spine"
 sample.add_child(spine)
 uniform_part(spine,suit+u.k+"spine")
 # Supporting hand reaches across to the handguard.
 for d in [-1,1]:
  var shoulder=Vector3(.025,.409,d*.221)
  var elbow=Vector3(.193 if d<0 else .065,.187,d*.305)
  var palm=Vector3(.55 if d<0 else .318,.366,.115)
  shaft(shoulder+(shoulder-elbow)*.33,elbow+(elbow-shoulder)*.26,.189,cloth,3)
  shaft(elbow-(palm-elbow)*.18,palm,.148,suit,3)
  part(palm,Vector3(.134,.118,.106),"504532",3)
  part(shoulder,Vector3(.241,.195,.194),plate if heavy else suit,3)
  box(.08,.36,d*.303,.135,.087,.021,col)
  if heavy:box(.065,.442,d*.287,.227,.155,.08,plate)
 var arms=batches
 batches={}
 # Helmet rim, comms, goggles and chin guard.
 shaft(Vector3(.04,.45,0),Vector3(.092,.6,0),.18,cloth)
 part(Vector3(.102,.642,0),Vector3(.27,.322,.241),"b88966",3)
 part(Vector3(.163,.58,0),Vector3(.197,.137,.232),plate,3)
 box(.218,.687,0,.072,.07,.255,"232f30")
 for d in [-1,1]:
  box(.257,.699,d*.062,.013,.035,.101,"557477")
  part(Vector3(.069,.644,d*.13),Vector3(.106,.138,.049),INK,3)
 part(Vector3(.07,.768,0),Vector3(.359,.24,.335),suit if u.k!="ENG" else "b78a3e",3)
 part(Vector3(.073,.742,0),Vector3(.362,.048,.34),plate,2)
 box(.044,.882,0,.066,.018,.166,col)
 box(.238,.794,0,.073,.083,.111,INK)
 if u.k=="MED":
  box(-.329,.32,0,.03,.209,.229,"e1ddca")
  box(-.35,.32,0,.018,.16,.047,"a1372b")
  box(-.35,.32,0,.018,.05,.164,"a1372b")
  box(.07,.883,0,.192,.02,.192,"e4e5d9")
  for d in [Vector3(.15,.024,.046),Vector3(.046,.024,.15)]:part(Vector3(.07,.897,0),d,"b43323")
 for d in [-1,1]:
  box(.08,.763,d*.166,.147,.045,.026,INK)
  box(.276,.799,d*.035,.042,.041,.043,"7199a9")
 beam(Vector3(.095,.621,.154),Vector3(.232,.57,.092),.014,INK)
 var head=Node3D.new()
 head.name="Head"
 spine.add_child(head)
 uniform_part(head,suit+u.k+"head")
 batches=arms
 var length=.78 if u.k in ["MG","AT","MED"] else 1.42 if u.k=="SNP" else 1.07
 box(.23,.448,.137,.31,.083,.071,"3b3e35")
 box(.475,.444,.137,.373,.099,.077,INK)
 box(.425,.345,.137,.087,.154,.063,"202728")
 shaft(Vector3(.58,.453,.137),Vector3(length,.453,.137),.041,"242622")
 shaft(Vector3(length-.14,.453,.137),Vector3(length,.453,.137),.062,INK)
 box(.454,.52,.137,.276 if u.k=="SNP" else .119,.061,.055,"171f21")
 for j in 4:box(.55+j*.045,.463,.137,.026,.064,.087,"444838")
 if u.k=="SNP":
  shaft(Vector3(.291,.54,.137),Vector3(.625,.54,.137),.086,INK)
  box(.63,.54,.137,.014,.061,.061,"699692")
  for d in [-1,1]:beam(Vector3(.82,.45,.137),Vector3(1.1,.367,.137+d*.063),.026,plate)
 if heavy:
  box(.204,.321,0,.076,.163,.376,plate)
  for side in [-1,1]:
   box(.034,.502,side*.28,.32,.14,.12,plate)
   box(.07,.575,side*.28,.16,.02,.105,col)
  box(.691,.453,.137,.424,.14,.127,INK)
  shaft(Vector3(.88,.453,.137),Vector3(HEAVY_TIP,.453,.137),.076,"384044")
  shaft(Vector3(1.15,.453,.137),Vector3(HEAVY_TIP,.453,.137),.115,INK)
  box(.531,.37,.202,.167,.168,.13,"514d37")
 # Body coordinates are relative to the hips.
 uniform_part(body,suit+u.k+"body")

func slope(pos,size,angle,col):
 if not batches.has(0):batches[0]=[]
 batches[0].append([Transform3D(Basis(Vector3.BACK,angle)*Basis.from_scale(size),pos),Color(col).srgb_to_linear(),plant_origin])

func armour_finish():
 if finish_texture:return finish_texture
 var noise=FastNoiseLite.new()
 noise.seed=823
 noise.frequency=.031
 noise.fractal_octaves=4
 var tile=noise.get_seamless_image(256,256)
 var image=Image.create(256,256,false,Image.FORMAT_RGB8)
 var random=RandomNumberGenerator.new()
 random.seed=320
 for y in 256:
  for x in 256:
   var t=tile.get_pixel(x,y).r
   var tone=(.62 if t<.37 else .845 if t<.61 else .99)+random.randf_range(-.084,.084)
   image.set_pixel(x,y,Color(tone,tone*.985,tone*.93))
 image.generate_mipmaps()
 finish_texture=ImageTexture.create_from_image(image)
 return finish_texture

var leaf_texture
func foliage():
 if leaf_texture:return leaf_texture
 var noise=FastNoiseLite.new()
 noise.seed=94
 noise.frequency=.105
 var tile=noise.get_seamless_image(128,128)
 var img=Image.create(128,128,false,Image.FORMAT_RGBA8)
 for y in 128:
  for x in 128:
   var v=tile.get_pixel(x,y).r
   var tint=.42+v*.83
   img.set_pixel(x,y,Color(tint,tint,tint*.93,smoothstep(.31,.62,v)))
 img.generate_mipmaps()
 leaf_texture=ImageTexture.create_from_image(img)
 return leaf_texture

func rail_turret(turret):
 var roof=turret.get_parent().get_node("RoofMG")
 roof.get_node("Barrel").free()
 box(.58,2.05,0,.87,.17,.21,"363e49")
 for j in 5:box(.32+j*.135,2.05,0,.046,.19,.24,"cc84ff")
 box(1.0,2.05,0,.10,.12,.16,"f2cdff")
 fit_barrel(roof,Vector3(.16,2.05,0),Vector3(1.05,2.05,0),.035)
 turret.get_node("Barrel").free()
 for child in turret.get_children():
  child.visible=false
 box(-.28,1.49,0,2.5,.61,1.64,"404e52")
 box(-.44,1.82,0,1.84,.1,1.32,"637373")
 for d in [-1,1]:
  for j in 5:box(-1.14+j*.226,1.59,d*.86,.105,.14,.052,"62c8dc")
 flush(turret)
 for d in [-1,1]:
  box(2.42,1.48,d*.18,3.66,.24,.17,"293439")
  box(2.48,1.61,d*.155,3.4,.04,.06,"82e8ff")
  for j in 5:
   box(.92+j*.25,1.48,d*.27,.15,.45,.21,"718082")
 fit_barrel(turret,Vector3(.83,1.48,0),Vector3(4.25,1.48,0),.11)

func launcher(parent,kind):
 var dims=preload("res://battle.gd").BORES[kind]
 var pivot=Node3D.new()
 pivot.name="Launcher"
 parent.add_child(pivot)
 pivot.position.y=dims.x
 pivot.rotation.z=1.1 if kind=="MTR" else .44
 var length=dims.y
 if kind in ["RKT","Pod"]:
  for d in [-1,1]:
   for h in [-1,1]:
    var off=Vector3(0,h*.27,d*.38)
    beam(off-Vector3.RIGHT*length*.68,off+Vector3.RIGHT*(length-.1),.5,"545c4c")
    beam(off+Vector3.RIGHT*(length-.1),off+Vector3.RIGHT*length,.4,INK)
 else:
  var width=.17 if kind=="MTR" else .32
  shaft(Vector3.ZERO,Vector3.RIGHT*length,width,INK)
  shaft(Vector3.ZERO,Vector3.RIGHT*length*.46,width*1.48,"636955")
  shaft(Vector3.RIGHT*(length-.2),Vector3.RIGHT*length,width*1.29,"383c39")
  if kind=="MTR":
   for d in [-1,1]:shaft(Vector3(.75,0,0),Vector3(.16,-.59,d*.4),.05,INK)
   shaft(Vector3(.69,0,0),Vector3(.81,0,0),.24,"776e53")
 flush(pivot)
 if kind=="MTR":
  var plate=Node3D.new()
  plate.name="Baseplate"
  parent.add_child(plate)
  part(Vector3.ZERO,Vector3(.67,.085,.67),"474d40",2)
  part(Vector3.ZERO,Vector3(.31,.19,.31),INK,2)
  flush(plate)

func helicopter(root,transport,suit,col):
 var width=1.12 if transport else .74
 var length=4.1 if transport else 3.1
 part(Vector3.ZERO,Vector3(length,1.58,width*2),suit,3)
 box(-.32,0,0,length-.72,1.24,width*1.74,suit)
 part(Vector3(length*.35,.04,0),Vector3(2.1,1.39,1.68*width),"203949",3)
 box(length*.35,.68,0,.88,.11,width,suit)
 shaft(Vector3(-1,0,0),Vector3(-5,.54,0),.41,suit)
 shaft(Vector3(-4.7,.51,0),Vector3(-5,1.52,0),.33,suit)
 box(-4.45,.58,0,.59,.12,2,col)
 box(-5,1.4,0,.38,.22,.37,col)
 for d in [-1,1]:
  shaft(Vector3(-1.42,.65,d*.44),Vector3(.32,.65,d*.44),.54,"474c45")
  box(-.6,.02,width*d,.45,1.13,.08,col)
  if transport:
   for j in 4:box(-1.48+j*.61,.24,width*d,.44,.37,.1,"192f3b")
   box(-.62,-.52,width*d,1.81,.09,.19,INK)
  else:
   box(.1,0,d*1.34,1.06,.16,1.62,suit)
   for z in [1.23,1.62,2.01]:
    shaft(Vector3(-.78,-.22,d*z),Vector3(.88,-.22,d*z),.38,INK)
    shaft(Vector3(.88,-.22,d*z),Vector3(.95,-.22,d*z),.34,col)
  for x in [-1.18,1.14]:
   shaft(Vector3(x,-.42,width*d*.55),Vector3(x,-1,width*d),.11,INK)
   shaft(Vector3(x,-1,width*d*.85),Vector3(x,-1,width*d*1.14),.42,INK)
 shaft(Vector3(0,.66,0),Vector3(0,1.42,0),.2,INK)
 flush(root)
 if transport:
  for i in 2:
   var side=2*i-1
   var seat=Node3D.new()
   seat.name="Crew"+str(i)
   root.add_child(seat)
   seat.position=Vector3(-.55,0,1.22*side)
   box(0,.02,0,.52,.64,.32,suit)
   part(Vector3(0,.45,.06*side),Vector3(.34,.36,.34),"ad8260",3)
   part(Vector3(0,.56,.06*side),Vector3(.44,.26,.43),suit,3)
   box(0,.46,.23*side,.29,.09,.06,INK)
   for arm in [-1,1]:shaft(Vector3(.24*arm,.22,0),Vector3(.14*arm,.04,.31*side),.14,suit)
   flush(seat)
   seat.visible=false
   var mount=Node3D.new()
   mount.name="Door"+str(i)
   root.add_child(mount)
   mount.position=Vector3(-.55,.02,1.57*side)
   mount.rotation.y=-side*PI/2
   box(0,0,0,.42,.32,.34,INK)
   box(-.1,-.18,.22,.35,.37,.19,"676750")
   flush(mount)
   for j in 6:
    var offset=Vector3(0,sin(j*PI/3),cos(j*PI/3))*.096
    shaft(offset,offset+Vector3.RIGHT*1.26,.056,INK)
   for x in [.32,1.06]:shaft(Vector3.RIGHT*x,Vector3.RIGHT*(x+.1),.29,"596364")
   fit_barrel(mount,Vector3.ZERO,Vector3.RIGHT*1.26,0)
 else:
  var chin=Node3D.new()
  chin.name="RoofMG"
  root.add_child(chin)
  chin.position=Vector3(1.44 if transport else 1.12,-.63,0)
  part(Vector3.ZERO,Vector3(.54,.48,.5),INK,3)
  flush(chin)
  shaft(Vector3.ZERO,Vector3(1.18,0,0),.084,INK)
  shaft(Vector3(.93,0,0),Vector3(1.18,0,0),.119,"474c45")
  fit_barrel(chin,Vector3.ZERO,Vector3(1.18,0,0),.045)
 for tail in [false,true]:
  var rotor=Node3D.new()
  rotor.name="Tail" if tail else "Rotor"
  root.add_child(rotor)
  rotor.position=Vector3(-4.94,1,.28) if tail else Vector3(0,1.39,0)
  var radius=.76 if tail else 4.78
  for j in 4:
   var dir=Vector3.RIGHT.rotated(Vector3.UP,j*PI/2)
   shaft(dir*.1,dir*radius,.09 if tail else .135,INK)
   shaft(dir*radius*.92,dir*radius,.1 if tail else .15,"e1b754")
  flush(rotor)
  var blur=MeshInstance3D.new()
  var disc=CylinderMesh.new()
  disc.top_radius=radius
  disc.bottom_radius=radius
  disc.height=.012
  var film=StandardMaterial3D.new()
  film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  film.albedo_color=Color(.19,.23,.26,.16)
  blur.mesh=disc
  blur.material_override=film
  blur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  rotor.add_child(blur)

func rotary(weapon):
 # The original barrel becomes the central axle.
 shaft(Vector3(.18,1.24,.14),Vector3(.73,1.24,.14),.4,INK)
 box(.4,1.17,.4,.45,.39,.26,"786840")
 flush(weapon)
 var cluster=Node3D.new()
 cluster.name="Barrels"
 weapon.add_child(cluster)
 cluster.position=Vector3(0,1.24,.14)
 for j in 6:
  var offset=Vector3.UP.rotated(Vector3.RIGHT,j*TAU/6)*.118
  shaft(offset+Vector3.RIGHT*.64,offset+Vector3.RIGHT*1.67,.072,"a59662" if j==0 else "41494a")
 for x in [.76,1.18,1.53]:
  shaft(Vector3.RIGHT*x,Vector3.RIGHT*(x+.068),.34,INK)
 flush(cluster)

func fit_gauss(actor):
 # Shared coil assembly pivots with each soldier's rifle.
 var assembly=Node3D.new()
 assembly.name="Coils"
 for d in [-1,1]:
  box(1.09,.453,.137+d*.078,.72,.115,.044,INK)
  for i in 5:box(.84+.115*i,.453,.137+d*.104,.066,.079,.019,"68edff")
 box(1.41,.453,.137,.16,.155,.192,"45565d")
 box(GAUSS_TIP,.453,.137,.009,.071,.094,"82faff")
 flush(assembly)
 for man in actor.get_children():
  man.get_node("Body").add_child(assembly.duplicate())
  for side in [-1,1]:
   box(-.21,.38,.24*side,.18,.82,.13,"36424a")
   box(-.11,.63,.33*side,.47,.21,.2,"697884")
   box(-.12,.73,.33*side,.21,.03,.16,"64dbff")
   box(-.06,-.39,.17*side,.15,.66,.12,"46535a")
  flush(man.get_node("Body"))
 assembly.free()

func fit_pulse(actor):
 var receiver=Node3D.new()
 receiver.name="Pulse"
 box(.83,.453,.137,.52,.135,.128,"393f52")
 box(1.12,.453,.137,.12,.102,.107,INK)
 for side in [-1,1]:
  box(.82,.475,.137+side*.068,.32,.035,.012,"cf84ff")
  box(.61,.387,.137+side*.071,.11,.126,.018,"716581")
 box(.88,.524,.137,.17,.012,.05,"e5baff")
 flush(receiver)
 for man in actor.get_children():
  man.get_node("Body").add_child(receiver.duplicate())
 receiver.free()

func strike_aircraft(side=0):
 var jet=Node3D.new()
 part(Vector3.ZERO,Vector3(8,.95,1.42),"606e75",3)
 part(Vector3(1.55,.4,0),Vector3(2,.67,.92),"1c3447",3)
 for d in [-1,1]:
  box(-.42,0,d*2.03,1.85,.17,4.4,"59666b",-d*.49)
  box(-1.72,.02,d*3.88,.61,.14,.46,TEAM[side])
  box(-3,.23,d*.94,1.12,.17,1.74,"485a60",-d*.38)
  box(-3.03,.64,d*.56,.96,1.21,.11,"46555a")
  shaft(Vector3(-3.58,0,d*.48),Vector3(-.55,0,d*.48),.73,INK)
  shaft(Vector3(-3.72,0,d*.48),Vector3(-3.57,0,d*.48),.53,"ff974b")
  for j in 2:
   var z=d*(1.2+j*.74)
   shaft(Vector3(-1.23,-.25,z),Vector3(.22,-.25,z),.29,"353e3e")
 flush(jet)
 return jet

func drone():
 var craft=Node3D.new()
 box(0,0,0,.55,.2,.32,"293235")
 box(.26,-.065,0,.13,.14,.2,"72cbd4")
 box(0,.11,0,.33,.06,.26,"b99755")
 for x in [-.39,.39]:
  for z in [-.35,.35]:
   beam(Vector3.ZERO,Vector3(x,0,z),.063,"363b38")
   box(x,.04,z,.1,.14,.1,"1c2426")
 flush(craft)
 for x in [-.39,.39]:
  for z in [-.35,.35]:
   var rotor=Node3D.new()
   rotor.position=Vector3(x,.13,z)
   rotor.set_meta("rotor",true)
   craft.add_child(rotor)
   box(0,0,0,.57,.018,.055,"939892")
   flush(rotor)
 return craft

# Local X is the nose. Build the eye as a thin diamond and a recessed pupil.
func machine_eye(center,across,normal):
 var up=Vector3.UP*.082
 for d in [-1,1]:
  for j in [-1,1]:beam(center+across*.157*d,center+up*j,.027,"eee8c9")
 shaft(center,center+normal*.026,.086,"eee8c9")
 shaft(center+normal*.026,center+normal*.035,.042,"183454")

func ground_drone(side):
 var body=Node3D.new()
 var olive="666d46"
 box(0,.48,0,2.55,.47,1.43,olive)
 box(0,.77,0,2.62,.15,1.86,"77794f")
 box(1.289,.59,0,.04,.083,1.38,"f5a52a")
 for d in [-1,1]:
  var z=d*.81
  box(0,.34,z,2.41,.55,.41,"181e20")
  for x in [-.87,-.29,.29,.87]:
   shaft(Vector3(x,.335,z),Vector3(x,.335,d*1.022),.535,"2d3333")
   shaft(Vector3(x,.335,d*1.02),Vector3(x,.335,d*1.04),.395,olive)
   shaft(Vector3(x,.335,d*1.04),Vector3(x,.335,d*1.06),.16,"353d39")
  for j in 18:
   for y in [.047,.634]:box(-1.19+.14*j,y,z,.127,.088,.49,"252827")
  for x in [-1.23,1.23]:box(x,.34,z,.09,.56,.49,"282c29")
  box(.6,.785,d*.97,.62,.255,.11,"404933")
  machine_eye(Vector3(.6,.785,d*1.034),Vector3.RIGHT,Vector3.BACK*d)
  box(-.87,.856,d*.54,.53,.035,.43,TEAM[side])
 for j in 6:box(-1.1+j*.089,.86,0,.051,.036,.55,INK)
 part(Vector3(0,.94,0),Vector3(.83,.19,.83),"242c32",2)
 flush(body)
 var mount=Node3D.new()
 mount.name="Turret"
 mount.position.y=1.21
 body.add_child(mount)
 box(0,0,0,1.19,.36,1.09,olive)
 box(-.05,.2,0,.98,.08,.96,"80815c")
 box(.08,.33,-.28,.37,.23,.32,"293039")
 box(.276,.33,-.28,.042,.17,.25,"143765")
 box(.3,.365,-.29,.014,.035,.18,"689ab7")
 flush(mount)
 box(.63,0,0,.31,.24,.26,"404b44")
 shaft(Vector3(.72,0,0),Vector3(1.92,0,0),.128,"30363b")
 shaft(Vector3(1.76,0,0),Vector3(1.95,0,0),.176,"1c232b")
 fit_barrel(mount,Vector3(.58,0,0),Vector3(1.95,0,0),.095)
 return body

func hunter_drone(side):
 var body=Node3D.new()
 var slate="596678"
 var dark="252b36"
 # Graduated plates taper the centre body towards the leading edge.
 for j in 7:
  box(-.83+j*.32,.015*j,0,.33,.53-.043*j,1.02-.081*j,slate if j<5 else dark)
 box(.99,-.09,0,.55,.24,.51,"102439")
 box(1.276,-.09,0,.025,.12,.34,"214368")
 machine_eye(Vector3(1.264,.115,0),Vector3.BACK,Vector3.RIGHT)
 box(-.48,.285,0,.32,.04,.56,TEAM[side])
 for d in [-1,1]:
  box(.07,.05,d*.56,.78,.23,.61,dark,-d*.42)
  box(-.15,-.31,d*.51,1.26,.34,.36,dark)
  slope(Vector3(.5,-.31,d*.51),Vector3(.28,.27,.35),-.42,slate)
  box(-1.18,.1,d*.51,1.04,.11,.25,slate,d*.42)
  var center=Vector3(-.12,.08,d*1.55)
  for j in 24:
   var a=j*TAU/24
   var pos=center+Vector3(cos(a),0,sin(a))*.82
   box(pos.x,pos.y,pos.z,.158,.28,.225,slate,-a)
   if j in [1,23]:box(pos.x,.23,pos.z,.16,.032,.098,"f5a52a",-a)
  part(center,Vector3(.28,.28,.28),dark,2)
  for j in 3:
   var a=j*TAU/3
   beam(center-Vector3.UP*.085,center+Vector3(cos(a)*.77,-.085,sin(a)*.77),.05,slate)
 flush(body)
 for d in [-1,1]:
  var fan=Node3D.new()
  fan.name="Fan"+str(d)
  fan.position=Vector3(-.12,.115,d*1.55)
  body.add_child(fan)
  for j in 8:
   var a=j*TAU/8
   box(cos(a)*.425,0,sin(a)*.425,.59,.035,.136,"11171e",-a+.1)
  flush(fan)
 var gun=Node3D.new()
 gun.name="RoofMG"
 gun.position=Vector3(.53,-.325,0)
 body.add_child(gun)
 box(.15,0,0,.46,.18,.2,dark)
 box(.39,0,0,.06,.092,.12,"ac75e6")
 fit_barrel(gun,Vector3.ZERO,Vector3(.42,0,0),.04)
 return body

func orbit_gunship(side):
 var craft=Node3D.new()
 craft.name="OrbitGunship"
 var stripe="499ce1" if not side else "e36345"
 var skin="65747b"
 part(Vector3.ZERO,Vector3(23,3.4,3.6),skin,3)
 part(Vector3(7.6,.91,0),Vector3(5.1,1.65,2.96),"213848",3)
 box(-5,.12,0,8,2.18,2.55,skin)
 box(-9.5,2.1,0,2.6,5.7,.4,skin)
 box(-9.5,4.3,0,2.7,.58,.45,stripe)
 for d in [-1,1]:
  box(.8,1.23,d*7.4,4.15,.46,14.7,skin,-d*.1)
  box(.15,1.24,d*14,4.08,.5,.78,stripe,-d*.1)
  box(-9,2,d*3.22,2.4,.3,6.7,"4c5961",-d*.23)
  for z in [4.5,10]:
   var x=1.4-z*.1
   shaft(Vector3(x-1.5,.25,z*d),Vector3(x+2,.25,z*d),1.67,"414d53")
   shaft(Vector3(x+2,.25,z*d),Vector3(x+2.15,.25,z*d),1.48,INK)
   shaft(Vector3(x+2.15,.25,z*d),Vector3(x+2.42,.25,z*d),.56,"9da6a9")
  for j in 6:box(5-j*1.55,.45,d*1.65,.59,.45,.23,INK)
  box(-4.9,0,d*1.47,.65,1.9,.22,stripe)
 flush(craft)
 for heavy in [false,true]:
  var gun=Node3D.new()
  craft.add_child(gun)
  gun.name="Cannon" if heavy else "Rapid"
  gun.position=Vector3(-3.2 if heavy else 3.7,-1.14,1.2)
  gun.rotation.y=-PI*.5
  part(Vector3.ZERO,Vector3(1.65,1.5,1.65),INK,3)
  flush(gun)
  var tip=Vector3(4.2 if heavy else 2.95,0,0)
  shaft(Vector3.ZERO,tip,.39 if heavy else .23,"343b41")
  shaft(Vector3.ZERO,tip*.54,.72 if heavy else .5,"899599")
  shaft(tip-Vector3.RIGHT*.45,tip,.52 if heavy else .35,INK)
  fit_barrel(gun,Vector3.ZERO,tip,.17)
 return craft
