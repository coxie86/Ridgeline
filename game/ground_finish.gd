extends RefCounted

# World-space grain prevents tiled pieces of valley floor from having seams.
# Ashfall supplies pavement and grass weights in the second UV channel.
static func material(weather,ash):
 var shader=Shader.new()
 shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform bool detailed;
uniform sampler2D normals : repeat_enable, filter_linear_mipmap;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
uniform bool crater;
uniform float wet;
uniform float frost;
varying vec3 pos;
varying vec3 tint;
varying vec2 weights;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 tint=COLOR.rgb;
 weights=crater ? UV2 : vec2(0.0,1.0);
}
void fragment(){
 vec2 p=pos.xz;
 vec3 broad=texture(field,p*.018).rgb;
 vec3 soil=texture(field,vec2(p.x+p.y,p.y-p.x)*.086).rgb;
 vec3 grain=texture(field,p*.45).rgb;
 float road=weights.x;
 float grass=weights.y;
 float patch=broad.r*.62+soil.r*.38;
 float gravel=grain.g-.5;
 float grass_mask=smoothstep(.24,.76,patch+gravel*.18)*grass;
 vec3 colour=tint*mix(vec3(1.04,.98,.9),vec3(.73,.85,.71),grass_mask);
 colour=mix(colour,tint,road);
 float relief=(patch-.5)*.44+(soil.g-.5)*.14+gravel*.27;
 colour*=1.05+relief*(1.0-.54*road);
 float damp=wet*smoothstep(.22,.72,patch+road*.23);
 colour*=1.0-.23*damp;
 float dust=frost*smoothstep(.33,.67,patch+.12*gravel-.21*road);
 ALBEDO=mix(colour,vec3(.79,.84,.86),dust*.62);
 ROUGHNESS=mix(.95,.39,damp);
 SPECULAR=.19+damp*.21;
 // Small perturbations in world space retain the mesh's crater slopes.
 vec2 bump=(grain.gb-.5)*.23+(soil.gb-.5)*.095;
 if(detailed){
  vec2 micro=texture(finish,p*.21).rg;
  bump+=(texture(normals,p*.21).rg-.5)*.52;
  ROUGHNESS*=mix(1.,micro.g,.6);
  AO=micro.r;
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(bump.x,0.0,bump.y)*(1.0-.67*damp));
}
"""
 var mat=ShaderMaterial.new()
 mat.shader=shader
 if not preload("res://preferences.gd").values[6]:
  var fx=preload("res://visuals.gd")
  fx.maps()
  mat.set_shader_parameter("detailed",true)
  mat.set_shader_parameter("normals",fx.normal_map)
  mat.set_shader_parameter("finish",fx.finish)
 var noise=FastNoiseLite.new()
 noise.seed=621
 noise.frequency=.022
 noise.fractal_octaves=5
 var tile=noise.get_seamless_image(256,256)
 var image=Image.create(256,256,false,Image.FORMAT_RGB8)
 var rng=RandomNumberGenerator.new()
 rng.seed=331
 for y in 256:
  for x in 256:
   image.set_pixel(x,y,Color(tile.get_pixel(x,y).r,rng.randf(),rng.randf()))
 image.generate_mipmaps()
 mat.set_shader_parameter("field",ImageTexture.create_from_image(image))
 mat.set_shader_parameter("crater",ash)
 mat.set_shader_parameter("wet",float(weather==2))
 mat.set_shader_parameter("frost",float(weather==3))
 return mat
