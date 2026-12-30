extends Node
# Original, offline-rendered 24 kHz mono clips. Keep movement independent
# of the transient pool so sustained fire cannot steal rotor or engine voices.
const MOTORS={"FLK":"truck","UGV":"track","HKD":"lift","JET":"attack","LT":"track","HT":"heavy","IFV":"truck","ART":"diesel","RKT":"truck","AH":"attack","TH":"lift"}
const REACH={"boots":34,"gear":34,"truck":72,"diesel":84,"track":96,"heavy":108,"lift":140,"attack":140}
const BIG=["splash","SNP","HT","LT","ART","wreck","impact","collapse","RAIL","RKT","SAM"]
var samples={}
var pool=[]
var motion={}
var thresholds={}
var silent=false
var elapsed=0.0
var quiet=false

func voice():
 var player=AudioStreamPlayer2D.new()
 player.max_distance=5000
 player.attenuation=.01
 player.volume_db=-72
 add_child(player)
 return player

func _ready():
 var file=FileAccess.open("res://field_audio.bin",FileAccess.READ)
 if not file:return
 while file.get_position()<file.get_length():
  var key=file.get_buffer(12).get_string_from_ascii()
  var count=file.get_32()
  var clip=AudioStreamWAV.new()
  clip.mix_rate=24000
  clip.format=AudioStreamWAV.FORMAT_16_BITS
  clip.data=file.get_buffer(count)
  samples[key]=clip
  if REACH.has(key):
   clip.loop_end=count/2
   clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
   var player=voice()
   player.stream=clip
   motion[key]=player
 samples["PULSE"]=pulse_burst()
 samples["splash"]=water_sound(true)
 samples["plip"]=water_sound(false)
 for i in 17:pool.append(voice())

# A low impact, filtered spray and scattered rising bubble tones.
func water_sound(heavy):
 var rng=RandomNumberGenerator.new()
 rng.seed=685
 var frames=31200 if heavy else 8400
 var pcm=PackedByteArray()
 pcm.resize(frames*2)
 var low=0.0
 var mid=0.0
 for i in frames:
  var t=float(i)/frames
  var noise=rng.randf_range(-1,1)
  low+=.048*(noise-low)
  mid+=.43*(noise-mid)
  var wash=(low*3+.72*mid)*exp(-4*t)*(1-exp(-95*t))
  var thump=sin(TAU*(16*t+2*(1-exp(-32*t))))*exp(-28*t)
  var bubble=fmod(t,.053)
  var drops=sin(TAU*bubble*(310+530*t+5500*bubble))*exp(-90*bubble)*.13*exp(-3*t)
  pcm.encode_s16(2*i,int(29000*tanh(wash+thump*.73+drops)*(1-smoothstep(.8,1,t))))
 var clip=AudioStreamWAV.new()
 clip.mix_rate=24000
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.data=pcm
 return clip

# Three descending oscillator sweeps over a short mechanical crack and a
# quieter delayed reflection. Synthesised once when the sound bank loads.
func pulse_burst():
 var rng=RandomNumberGenerator.new()
 rng.seed=56
 var pcm=PackedByteArray()
 pcm.resize(2*9600)
 for i in 9600:
  var value=0.0
  for j in 3:
   var t=i/24000.0-j*.055
   if t<0:continue
   var phase=TAU*(138*t+18*(1-exp(-82*t)))
   value+=exp(-31*t)*(sin(phase)+.27*sin(phase*2.04))+.38*exp(-220*t)*rng.randf_range(-1,1)
   value+=.36*sin(TAU*92*t)*exp(-19*t)
   if t>.048:value+=.13*exp(-18*(t-.048))*sin(phase*.78)
  pcm.encode_s16(i*2,int(27000*tanh(value)))
 var clip=AudioStreamWAV.new()
 clip.mix_rate=24000
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.data=pcm
 return clip

func pan_at(g,p):
 var half=get_viewport().get_visible_rect().size*.5
 var side=(p-Vector2(g.focus.x,g.focus.z)).dot(Vector2.from_angle(-g.yaw))
 return half+Vector2(half.x*clampf(side/maxf(14,g.cam.size*.5),-.84,.84),0)

func at(g,key,p):
 if silent or quiet or g.menu_open or g.paused or g.strategy:return
 var dist=p.distance_to(Vector2(g.focus.x,g.focus.z))
 if dist>(175 if key in BIG else 94):return
 play(key,dist,pan_at(g,p))

func play(id,dist,location=null):
 if silent or quiet:return
 var gun="RIF" if id=="ENG" else id
 if not samples.has(gun):return
 var now=Time.get_ticks_msec()
 if now<thresholds.get(gun,0):return
 for player in pool:
  if player==pool.back() and gun!="SNP":continue
  if player.playing:continue
  thresholds[gun]=now+(38 if gun=="MINI" else 80 if gun in BIG else 58)
  player.stream=samples[gun]
  player.position=location if location!=null else get_viewport().get_visible_rect().size*.5
  player.pitch_scale=randf_range(.93,1.07)
  player.volume_db=(-13 if gun in BIG else -20 if gun in ["MINI","MG","SMG"] else -16)-minf(30,dist*(.17 if gun in BIG else .3))
  player.play()
  break

func family(u):
 if u.tank:return MOTORS.get(u.k,"truck")
 return "gear" if u.k in ["HVI","AT","MG","MTR"] else "boots"

func update(g,dt):
 var off=silent or g.paused or g.menu_open or g.strategy!=0 or g.sim.victor>=0 or AudioServer.is_bus_mute(0)
 if off:
  if not quiet:
   for v in pool+motion.values():v.stop()
  quiet=true
  return
 quiet=false
 elapsed+=dt
 if elapsed<.09:return
 elapsed=0.0
 var center=Vector2(g.focus.x,g.focus.z)
 var nearest={}
 var level={}
 for u in g.sim.army:
  if u.hp<=0 or (u.side and (u.get("cloaked",false) or (g.fog and not u.seen))):continue
  if not u.air and not u.moving:continue
  var key=family(u)
  var d=u.p.distance_to(center)
  var weight=1-d/REACH[key]
  if weight<=0:continue
  if weight>level.get(key,0):
   nearest[key]=u
   level[key]=weight
 for key in motion:
  var v=motion[key]
  if not nearest.has(key):
   if v.playing:
    v.volume_db-=8
    if v.volume_db< -55:v.stop()
   continue
  var u=nearest[key]
  var speed=clampf(u.velocity.length()/u.stats.speed,0,1) if u.air else clampf(u.pace/u.stats.speed,0,1) if u.tank and not u.has("naval") else 1.0
  var gain=(-22 if u.air else -25 if u.tank else -22)+linear_to_db(level[key])-(9 if u.air and u.altitude<=g.sim.Air.LANDED else 0)
  var pos=pan_at(g,u.p)
  if not v.playing:
   v.position=pos
   v.volume_db=gain-6
   v.play(fmod(g.sim.clock+u.id*.31,3.99))
  v.volume_db=lerpf(v.volume_db,gain,.52)
  v.pitch_scale=lerpf(v.pitch_scale,.9+.16*speed+.015*(u.id%4),.32)
  v.position=v.position.lerp(pos,.42)
