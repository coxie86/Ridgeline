extends Node
const Pref=preload("res://preferences.gd")
static var normal_map
static var finish
var mirror
var eye
var game
var sparks=[]
var next_burst=0

static func enhanced():
 return RenderingServer.get_rendering_device()!=null and not Pref.values[6]

# Shared seamless linear data. Red holds cavity visibility and green roughness.
static func maps():
 if normal_map:return
 var noise=FastNoiseLite.new()
 noise.frequency=.092
 noise.seed=378
 var height=noise.get_seamless_image(256,256)
 var orm=Image.create(256,256,false,Image.FORMAT_RGB8)
 for y in 256:
  for x in 256:
   var h=height.get_pixel(x,y).r
   orm.set_pixel(x,y,Color(.64+.36*h,.64+.35*h,0))
 height.convert(Image.FORMAT_RGB8)
 height.bump_map_to_normal_map(1.3)
 height.generate_mipmaps()
 orm.generate_mipmaps()
 normal_map=ImageTexture.create_from_image(height)
 finish=ImageTexture.create_from_image(orm)

static func detail(mat,leaves=false):
 if Pref.values[6]:return
 maps()
 if not mat.uv1_triplanar:
  mat.uv1_triplanar=true
  mat.uv1_scale=Vector3.ONE*.72
 mat.normal_enabled=true
 mat.normal_texture=normal_map
 mat.normal_scale=.32
 mat.roughness_texture=finish
 mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 mat.ao_enabled=true
 mat.ao_texture=finish
 mat.ao_light_affect=.24
 if leaves and enhanced():
  mat.subsurf_scatter_enabled=true
  mat.subsurf_scatter_strength=.24
  mat.subsurf_scatter_transmittance_enabled=true
  mat.subsurf_scatter_transmittance_color=Color(.52,.69,.29)

func panorama(env,sun,conditions):
 var img=Image.create(512,256,false,Image.FORMAT_RGBAH)
 var clouds=FastNoiseLite.new()
 clouds.frequency=.035
 var cover=[.08,.8,.92,.73,.59][conditions.weather]
 var horizon=env.background_color.srgb_to_linear()
 var zenith=Color(.085,.25,.51).lerp(Color(.27,.33,.39),cover)*env.fog_light_energy
 var beam=sun.light_color.srgb_to_linear()*sun.light_energy
 for y in 256:
  var angle=PI*(y+.5)/256
  var up=cos(angle)
  var sky=horizon.lerp(zenith,sqrt(maxf(up,0)))
  for x in 512:
   var a=TAU*(x+.5)/512
   var d=Vector3(sin(a)*sin(angle),up,-cos(a)*sin(angle))
   var alignment=maxf(0,d.dot(sun.basis.z))
   var cloud=smoothstep(.19,.61,clouds.get_noise_3dv(d*214)+cover*.64)
   var c=sky.lerp(horizon*1.24,cloud*smoothstep(0,.22,up))
   c+=beam*(.48*pow(alignment,12)+18*pow(alignment,3500))*(1-.92*cover)
   c.a=1
   img.set_pixel(x,y,c)
 var material=PanoramaSkyMaterial.new()
 material.panorama=ImageTexture.create_from_image(img)
 env.sky=Sky.new()
 env.sky.radiance_size=Sky.RADIANCE_SIZE_128
 env.sky.sky_material=material
 env.background_mode=Environment.BG_SKY
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_sky_contribution=.26

func setup(g):
 game=g
 g.add_child(self)
 if Pref.values[6]:return
 var env=g.cam.environment
 panorama(env,g.sun,g.conditions)
 g.sun.shadow_blur=1.55
 if enhanced():
  g.sun.light_angular_distance=.55
  env.ssao_enabled=true
  env.ssao_radius=1.45
  env.ssao_intensity=1.3
  env.volumetric_fog_enabled=true
  env.volumetric_fog_density=[.065,.15,.21,.18,.29][g.conditions.weather]/300.
  env.volumetric_fog_anisotropy=.52
  env.volumetric_fog_ambient_inject=.28
  env.volumetric_fog_sky_affect=0
 for i in 8:
  var p=CPUParticles3D.new()
  p.emitting=false
  p.one_shot=true
  p.explosiveness=.94
  p.lifetime=.72
  p.amount=24
  p.direction=Vector3.UP
  p.spread=67
  p.initial_velocity_min=3
  p.initial_velocity_max=11
  p.gravity=Vector3.DOWN*18
  p.mesh=BoxMesh.new()
  p.mesh.size=Vector3(.067,.16,.067)
  var m=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  p.mesh.material=m
  p.color_ramp=Gradient.new()
  p.color_ramp.colors=PackedColorArray([Color("ffdd86"),Color("56301b")])
  add_child(p)
  sparks.append(p)

func burst(pos):
 if sparks.is_empty() or not Rect2(-80,-80,1520,960).has_point(game.cam.unproject_position(pos)):return
 var p=sparks[next_burst]
 next_burst=(next_burst+1)%sparks.size()
 p.position=pos
 p.restart()
 p.emitting=true

func ocean(surface,mat):
 if Pref.values[6]:return
 surface.layers=2
 mirror=SubViewport.new()
 mirror.size=Vector2i(408,240)
 mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
 mirror.canvas_cull_mask=0
 add_child(mirror)
 eye=Camera3D.new()
 eye.cull_mask=1
 eye.projection=Camera3D.PROJECTION_ORTHOGONAL
 eye.environment=game.cam.environment.duplicate()
 eye.environment.ssao_enabled=false
 eye.environment.volumetric_fog_enabled=false
 mirror.add_child(eye)
 mat.set_shader_parameter("reflection",mirror.get_texture())
 mat.set_shader_parameter("reflecting",true)

func _process(_dt):
 for p in sparks:p.speed_scale=0 if game.paused else 1
 if enhanced():
  game.cam.environment.volumetric_fog_length=game.sun.directional_shadow_max_distance
 if not mirror:return
 if game.cam.cull_mask==0 or absf(game.focus.x)>absf(game.sim.ash.coast(game.focus.z))+game.cam.size*2.5:return
 var cam=game.cam
 # Reflect both axes across sea level. Rebuilding a right-handed basis
 # reverses screen X, compensated when sampling the water texture.
 eye.position=cam.position.bounce(Vector3.UP)
 eye.look_at(eye.position-cam.basis.z.bounce(Vector3.UP),cam.basis.y.bounce(Vector3.UP))
 eye.size=cam.size
 eye.far=cam.far
 eye.environment.fog_depth_begin=cam.environment.fog_depth_begin
 eye.environment.fog_depth_end=cam.environment.fog_depth_end
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
