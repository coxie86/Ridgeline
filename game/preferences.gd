extends RefCounted

const PATH="user://preferences.cfg"
const KEYS=["fullscreen","fps","vsync","scale","counter","sound","performance"]
const VALUES=[[false,true],[0,30,45,60,90,120,144,165,240],[false,true],[80,90,100,110],[false,true],[false,true],[false,true]]
const DEFAULTS=[false,0,true,100,false,true,false]
static var values=DEFAULTS.duplicate()

static func read_settings(path=PATH):
 var cfg=ConfigFile.new()
 cfg.load(path)
 for i in KEYS.size():
  var value=cfg.get_value("display",KEYS[i],DEFAULTS[i])
  values[i]=value if typeof(value)==typeof(DEFAULTS[i]) and value in VALUES[i] else DEFAULTS[i]

static func save_settings(path=PATH):
 var cfg=ConfigFile.new()
 for i in KEYS.size():cfg.set_value("display",KEYS[i],values[i])
 return cfg.save(path)

static func apply(win):
 Engine.max_fps=values[1]
 win.msaa_3d=Viewport.MSAA_DISABLED if values[6] else Viewport.MSAA_4X
 win.scaling_3d_scale=.75 if values[6] else 1.0
 AudioServer.set_bus_mute(0,not values[5])
 if DisplayServer.get_name()=="headless":return
 var mode=Window.MODE_FULLSCREEN if values[0] else Window.MODE_WINDOWED
 if win.mode!=mode:win.mode=mode
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[2] else DisplayServer.VSYNC_DISABLED)

static func toggle(win,i):
 values[i]=not values[i]
 apply(win)
 return save_settings()

# Session only. Never write gameplay overrides to preferences.cfg.
static var dev=false
static var cheats=[false,false,false]
