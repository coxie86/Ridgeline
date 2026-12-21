extends Node
# Short, locally synthesised mono samples. No imported sound banks.
var samples={}
var pool=[]
var silent=false
var thresholds={}
func _ready():
 var noise=RandomNumberGenerator.new()
 noise.seed=830
 for gun in ["RIF","PULSE","HVI","GAUSS","MG","MINI","LT","HT","wreck"]:
  var deep=gun in ["HT","LT","wreck"]
  var length=.46 if gun in ["HVI","GAUSS"] else 0.84 if deep else .092 if gun=="MINI" else 0.26
  var hz={"RIF":162,"PULSE":490,"HVI":104,"GAUSS":630,"MG":217,"MINI":286,"LT":93,"HT":64,"wreck":43}[gun]
  var stream=AudioStreamWAV.new()
  stream.format=AudioStreamWAV.FORMAT_16_BITS
  stream.mix_rate=22050
  var data=PackedByteArray()
  data.resize(2*int(length*22050))
  var low=0.0
  for i in int(data.size()/2):
   var t=i/22050.0
   var w=noise.randf_range(-1,1)
   low=lerpf(low,w,.12 if deep else .52)
   var transient=w*exp(-t*98)
   var tone=sin(TAU*hz*t*(1.15-.47*t/length))
   if gun=="PULSE":
    tone=sin(TAU*t*(1150-1900*t))*1.4
    low*=.44
   if gun=="GAUSS":tone=sin(TAU*t*(960-820*t))+sin(TAU*t*168)*.45
   if gun=="HVI":tone+=sin(TAU*t*71)*.75
   var value=(transient*.58+(low*1.65+tone*.32)*exp(-t*7/length))*min(1,t*1400)
   data.encode_s16(i*2,int(clampf(value,-1,1)*31000))
  stream.data=data
  samples[gun]=stream
 for i in 14:
  var channel=AudioStreamPlayer.new()
  add_child(channel)
  pool.append(channel)
func play(id,dist):
 if silent:return
 var gun={"SMG":"MG","RKT":"HT","IFV":"LT","ART":"HT","ENG":"RIF","SNP":"LT","AT":"HT","MTR":"LT"}.get(id,id)
 var now=Time.get_ticks_msec()
 if now<thresholds.get(gun,0):return
 thresholds[gun]=now+(34 if gun=="MINI" else 65)
 for player in pool:
  if player.playing:continue
  player.stream=samples[gun]
  player.pitch_scale=randf_range(.91,1.09)
  player.volume_db=(-11 if gun in ["HT","LT","wreck"] else -17)-min(20,dist*.38)
  player.play()
  break
