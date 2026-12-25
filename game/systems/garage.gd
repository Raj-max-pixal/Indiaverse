class_name Garage extends Node3D
## What a vehicle is like and what you can do with it: doors, windows, bonnet, boot, lamps, keys, tyres, dirt, damage, service, insurance, registration.
## The state of each vehicle is a dictionary kept on it; the ones you own are saved.
const PARTS := ["door_fr", "door_fl", "door_rr", "door_rl", "hood", "boot"]
const SAY := {"door_fr": "Driver door", "door_fl": "Left front door", "door_rr": "Right rear door", "door_rl": "Left rear door", "hood": "Bonnet", "boot": "Boot"}
const FRESH := {"engine": 100.0, "body": 100.0, "tyres": [100.0, 100.0, 100.0, 100.0], "dirt": 0.0, "glass": true, "lamps": true, "locked": false, "km": 0.0, "service": 0.0, "insured": 0, "plate": "", "trunk": {}, "clothes": [], "on": true, "tracker": false, "psi": 100.0, "heat": 0.3, "cool": 100.0}
var main: Node
var player: Player
var menu_on := false
var _sig := 0                     # -1 left, 1 right, 2 hazard
var _blink := 0.0
var _was := false
var _sms := 0.0
var _anim := []                   # [node, axis, target, speed]

static func state(v: Vehicle) -> Dictionary:
	if not v.has_meta("st"): var s := FRESH.duplicate(true); s.plate = plate(v); s.dirt = randf() * 0.25; s.km = randf_range(900, 60000); s.service = s.km + randf_range(300, 5000); v.set_meta("st", s)
	return v.get_meta("st")
static func _kit() -> bool:
	if Goods.count("puncture") == 0: return false
	Goods.take("puncture"); return true
static func plate(v: Vehicle) -> String:
	var c: String = {"Tamil Nadu": "TN", "Kerala": "KL", "Karnataka": "KA", "Andhra Pradesh": "AP", "Telangana": "TS", "Puducherry": "PY"}.get(World.P.head.state if World.P else "", "IN"); var h := absi(hash(v.get_instance_id())); return "%s %02d %s%s %04d" % [c, h % 80 + 1, char(65 + h / 80 % 26), char(65 + h / 2080 % 26), h % 9000 + 1000]
static func part(v: Vehicle, n: String) -> Node3D: return v._model.find_child(n, true, false) as Node3D
func has_doors(v: Vehicle) -> bool: return part(v, "door_fr") != null
func open_(v: Vehicle, n: String) -> bool: return v.get_meta("open_" + n, false)
func toggle(v: Vehicle, n: String) -> bool:
	var q := part(v, n); if q == null: return false
	if state(v).locked and not open_(v, n): Sfx.at("click", v.global_position, 0, 0.6); GameState.toast.emit("Locked", "[7] in the vehicle menu unlocks it."); return false
	var on := not open_(v, n); v.set_meta("open_" + n, on); _swing(v, n, on); Sfx.at("hit", v.global_position, -10, 0.6 if on else 0.8); return true
func _swing(v: Vehicle, n: String, on: bool) -> void:
	var q := part(v, n); if n.begins_with("door"):
		var w := part(v, "win" + n.substr(4)); if w and w.get_parent() != q: w.reparent(q, true)
	var to := Vector3.ZERO; if on: to = Vector3(-0.95, 0, 0) if n == "hood" else (Vector3(1.15, 0, 0) if n == "boot" else Vector3(0, (1.0 if n.ends_with("l") else -1.0) * 1.05, 0))
	if n == "hood": to = -to
	var t := q.create_tween(); t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(q, "rotation", to, 0.55)
const ROOFS := ["sedan", "luxury", "suv"]
## A dark glass panel in the roof that slides back over the rear half. The opening below it is painted dark, not cut out of the body.
func sunroof(v: Vehicle) -> void:
	var r: Node3D = v.get_meta("roof_n") if v.has_meta("roof_n") else null
	if r == null:
		var top := 0.0; for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
			if m.name == "lite" or m.name == "pool" or m.mesh == null: continue
			var t := v._model.global_transform.affine_inverse() * m.global_transform; for p in m.mesh.get_faces(): var q := t * p; if absf(q.x) < 0.45 and absf(q.z + 0.1) < 0.6: top = maxf(top, q.y)
		r = Node3D.new(); v._model.add_child(r); r.position = Vector3(0, top + 0.004, -0.02); v.set_meta("roof_n", r)
		for i in 2: var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.74, 0.012 if i == 0 else 0.02, 0.62); g.mesh = b; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.015, 0.015, 0.018) if i == 0 else Color(0.05, 0.07, 0.09); mt.roughness = 1.0 if i == 0 else 0.05; mt.metallic = 0.0 if i == 0 else 0.4; g.material_override = mt; g.position.y = 0.012 * i; r.add_child(g)
	var on := not bool(v.get_meta("roof", false)); v.set_meta("roof", on); r.get_child(1).create_tween().tween_property(r.get_child(1), "position", Vector3(0, 0.03 if on else 0.012, -0.58 if on else 0.0), 1.2); Sfx.at("swing", v.global_position, -14, 0.4)
func close_all(v: Vehicle) -> void: for n in PARTS: if open_(v, n): v.set_meta("open_" + n, false); _swing(v, n, false)
func window(v: Vehicle, n := "win_fr") -> void:
	var w := part(v, n); if not w: return
	var d := n.replace("win", "door"); var q := part(v, d); if q and w.get_parent() != q: w.reparent(q, true)
	var down: bool = not v.get_meta(n, false); v.set_meta(n, down); w.create_tween().tween_property(w, "position:y", w.get_meta("y0", w.position.y) - (0.36 if down else 0.0), 0.7); if not w.has_meta("y0"): w.set_meta("y0", w.position.y)
	Sfx.at("swing", v.global_position, -14, 0.5)

# --- damage --------------------------------------------------------------------------
func dent(v: Vehicle, n: float) -> void:
	var s := state(v); s.body = maxf(0, s.body - n); s.engine = maxf(0, s.engine - n * 0.6); if n > 9 and randf() < 0.5: s.lamps = false
	if n > 12: s.glass = false
	if n > 7 and randf() < 0.35: flat(v)
	look(v); if s.engine <= 0 and not v.has_meta("burning") and size_big(v): v.set_meta("burning", true); var f: Fire_ = Fire_.new(); f.g = self; v.add_child(f)
func size_big(v: Vehicle) -> bool: return not v is Horse and not v is Boat and not v is Aeroplane
func flat(v: Vehicle, i := -1) -> void: _puncture(v, i if i >= 0 else randi() % 4)
func _puncture(v: Vehicle, i: int) -> void:
	var s := state(v); if s.tyres[i] <= 0: return
	s.tyres[i] = 0.0; Sfx.at("splash", v.global_position, -6, 2.2); if v == player.vehicle: GameState.toast.emit("Puncture", "The vehicle pulls to one side. Use a puncture kit, or call the tyre man for ₹150 in the vehicle menu [U].")
## Dirt and dents on the paint, a cracked screen and dead lamps. A vehicle gets its own paint only once somebody drives or hits it.
const PAINT := "shader_type spatial; uniform vec3 tint : source_color; uniform float dirt; uniform float dent; uniform vec3 part; varying vec3 o; varying vec3 c; float h(vec3 p){ return fract(sin(dot(floor(p),vec3(12.9,78.2,37.7)))*43758.5); } float n(vec3 p){ vec3 f=fract(p); f=f*f*(3.0-2.0*f); float a=mix(mix(h(p),h(p+vec3(1,0,0)),f.x),mix(h(p+vec3(0,1,0)),h(p+vec3(1,1,0)),f.x),f.y); float b=mix(mix(h(p+vec3(0,0,1)),h(p+vec3(1,0,1)),f.x),mix(h(p+vec3(0,1,1)),h(p+vec3(1,1,1)),f.x),f.y); return mix(a,b,f.z); } void vertex(){ o=VERTEX+part; c=COLOR.rgb; float k=n(o*3.1+7.0); VERTEX-=NORMAL*smoothstep(0.55,0.8,k)*dent*0.09; } void fragment(){ vec3 q=pow(c,vec3(2.2))*tint; float d=clamp(dirt*1.5*(n(o*9.0)*0.7+0.5)*smoothstep(1.5,0.1,o.y+n(o*4.0)*0.5),0.0,0.92); float s=smoothstep(0.70,0.74,n(o*vec3(5.0,30.0,3.0)))*dent; ALBEDO=mix(mix(q,vec3(0.16,0.105,0.062),d),vec3(0.35),s); ROUGHNESS=mix(0.34,0.95,max(d,dent*0.4)); METALLIC=0.25*(1.0-d); CLEARCOAT=1.0-d; CLEARCOAT_ROUGHNESS=0.05; }"
const PANE := "shader_type spatial; render_mode cull_disabled, depth_draw_never; uniform float crack; uniform float wet; uniform float ph; uniform float ps; uniform float every; uniform vec4 box=vec4(0.0); varying vec3 o; varying float fr; float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); } const float TOP=1.95; float ang(float x){ return TOP*(0.5-0.5*cos(6.2831*clamp(x,0.0,1.0))); } void vertex(){ o=VERTEX; fr=NORMAL.z; } void fragment(){ float f=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.0); vec2 p=o.xy-vec2(0.2,1.2); float a=atan(p.y,p.x); float r=length(p); float l=smoothstep(0.10,0.0,abs(fract(a*2.2+sin(r*9.0)*0.15)-0.5))+smoothstep(0.08,0.0,abs(fract(r*4.0+sin(a*5.0)*0.12)-0.5))*0.6; l*=crack*smoothstep(0.9,0.1,r); ALBEDO=mix(vec3(0.02,0.028,0.03),vec3(0.8),clamp(l,0.0,1.0)); ROUGHNESS=0.05; SPECULAR=0.75; float al=max(mix(0.42,0.92,f),l*0.8); if(wet>0.01||ph>0.0){ bool front=box.w>0.0&&fr>0.28&&o.y>box.y-0.02; vec2 q0=front?vec2(o.x,(o.y-box.y)/max(box.z-box.y,0.01)*box.w):vec2(o.x+o.z*1.3,o.y); float age=9.0; float blade=0.0; if(front) for(int i=0;i<2;i++){ vec2 q=q0-vec2(i==0?box.x*0.86:-box.x*0.02,-0.03); float len=min(box.w*0.96,box.x*0.92); float qr=length(q); float an=atan(q.y,-q.x)-0.06; if(qr>len*0.16&&qr<len&&an>0.0&&an<TOP){ float u=acos(1.0-2.0*an/TOP)/6.2831; float s1=ph-u; float s2=ph-1.0+u; float best=99.0; if(s1>=0.0) best=min(best,s1); if(s2>=0.0) best=min(best,s2); if(best>90.0) best=ph+every/max(ps,0.01)-(1.0-u); if(ps>0.0) age=min(age,best*ps); } float b=ang(ph)+0.06; vec2 d=vec2(-cos(b),sin(b)); float along=dot(q,d); if(along>0.0&&along<len) blade=max(blade,smoothstep(0.011,0.007,abs(dot(q,vec2(d.y,-d.x)))*(along<len*0.2?1.5:1.0))); } float dens=clamp(age*0.6,0.0,1.0)*wet; float drops=0.0; vec2 nn=vec2(0.0); for(int k=0;k<3;k++){ float n=k==0?34.0:(k==1?62.0:105.0); vec2 g=q0*n; if(k==0) g.y+=TIME*0.9*(0.3+h(vec2(floor(g.x),3.0))); vec2 id=floor(g); vec2 c=fract(g)-0.5-(vec2(h(id+1.7),h(id+9.1))-0.5)*0.5; c.y*=0.85; float rad=0.12+0.22*h(id+5.0); if(h(id+float(k)*17.0)<dens*0.6){ float m=smoothstep(1.0,0.75,length(c)/rad); if(m>drops){ drops=m; nn=c/rad; } } } float rim=smoothstep(0.45,1.0,length(nn)); float hi=smoothstep(0.35,0.0,length(nn-vec2(-0.32,0.38))); float dd=drops*(0.14+0.36*rim+0.6*hi); float film=dens*0.16; vec3 c2=mix(vec3(0.42,0.46,0.5),mix(vec3(0.45,0.5,0.55),vec3(0.05,0.06,0.07),rim)+hi*0.6,drops); ALBEDO=mix(mix(ALBEDO,c2,clamp((dd+film)*1.6,0.0,1.0)),vec3(0.01),blade); al=max(max(al,dd+film+0.3*wet*drops),blade); ROUGHNESS=mix(0.05,0.8,blade); } ALPHA=al; }"
func look(v: Vehicle) -> void:
	var s := state(v); if not v.has_meta("mats"):
		var p := Mats.shader(PAINT, {"tint": Livery.over(v.kind, v.tint)}); var g := Mats.shader(PANE); v.set_meta("mats", [p, g, {}])
		for mi: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i); var n: String = m.resource_name if m else ""
				if n == "paint":
					var o := (v._model.global_transform.affine_inverse() * mi.global_transform).origin; var pm: ShaderMaterial = p; if o.length() > 0.05: pm = p.duplicate(); pm.set_shader_parameter("part", o); v.get_meta("mats")[2][mi] = pm
					mi.set_surface_override_material(i, pm)
				elif n == "glass": mi.set_surface_override_material(i, g)
	var q: Array = v.get_meta("mats"); for m in [q[0]] + q[2].values(): m.set_shader_parameter("tint", Livery.over(v.kind, v.tint)); m.set_shader_parameter("dirt", s.dirt); m.set_shader_parameter("dent", 1.0 - s.body / 100.0)
	q[1].set_shader_parameter("crack", 0.0 if s.glass else 1.0)
## The same dents and cracked glass for the vehicles of other people.
static func scar(model: Node3D, tint: Color, d: float, broken: bool) -> void:
	var p: ShaderMaterial = model.get_meta("scar") if model.has_meta("scar") else null; if p: p.set_shader_parameter("dent", maxf(d, p.get_shader_parameter("dent"))); if broken: model.get_meta("pane").set_shader_parameter("crack", 1.0)
	if p: return
	p = Mats.shader(PAINT, {"tint": tint, "dent": d, "dirt": 0.2}); var g := Mats.shader(PANE); g.set_shader_parameter("crack", 1.0 if broken else 0.0); model.set_meta("scar", p); model.set_meta("pane", g)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i); var n: String = m.resource_name if m else ""
			if n == "paint": mi.set_surface_override_material(i, p)
			elif n == "glass": mi.set_surface_override_material(i, g)
func pull(v: Vehicle) -> float:      # how much a flat tyre turns the wheel
	var t: Array = state(v).tyres; return (0.0 if t[0] > 0 else 0.10) - (0.0 if t[1] > 0 else 0.10) + (0.0 if t[2] > 0 else 0.05) - (0.0 if t[3] > 0 else 0.05)
## How much of its top speed a vehicle reaches here: all of it on a road, less on grass, little in sand.
func soft(v: Vehicle) -> float: return float(Cabin.ground(v, off_road)[1])
func grip(_v: Vehicle) -> float: return 1.0 - 0.28 * Weather.rain - (1.0 - float(Cabin.ground(_v, off_road)[0]) if off_road else 0.0) - (0.10 if float(state(_v).get("psi", 100)) < 55 else 0.0)
var off_road := false
func strength(v: Vehicle) -> float:
	var s := state(v); if not s.on or s.get("hand", false): return 0.0
	var t := 1.0; for q in s.tyres: if q <= 0: t -= 0.17
	return maxf(0.0, float(Cabin.ground(v, off_road)[1]) * t * (0.45 + 0.55 * clampf(s.engine / 70.0, 0, 1) if s.engine > 0 else 0.0) * (0.88 if s.km > s.service else 1.0) * (0.35 if _v_hot(s) else 1.0) * (0.94 if float(s.get("psi", 100)) < 55 else 1.0))
func _v_hot(s: Dictionary) -> bool: return s.get("boil", false)
## Tyres lose air with the kilometres, and an engine that works hard on a hot day needs water in the radiator.
func _wear(v: Vehicle, s: Dictionary, dt: float) -> void:
	var psi: float = float(s.get("psi", 100.0)); s["psi"] = maxf(20.0, psi - absf(v.speed) * dt / 1000.0 * 1.2); if psi >= 55 and s.psi < 55: GameState.toast.emit("The tyres are soft", "Fill air at a fuel station or a workshop. It is free.")
	if v.spec.engine == "": return
	var day := clampf(1.0 - absf(GameState.hour - 14.0) / 6.0, 0, 1) * (1.0 - Weather.rain); var cool: float = s.get("cool", 100.0); var want: float = 0.42 + 0.34 * absf(GameInput.throttle()) * clampf(absf(v.speed) / v.spec.top, 0.25, 1.0) + 0.12 * day + 0.30 * (1.0 - s.engine / 100.0) + 0.42 * (1.0 - cool / 100.0) + (0.10 if s.km > s.service else 0.0)
	var h: float = s.get("heat", 0.3); h = move_toward(h, want, dt * (0.012 if want > h else 0.03)); s["heat"] = h; if h > 0.75: s["cool"] = maxf(0.0, cool - dt * 0.12)
	if h > 1.0 and not s.get("boil", false): s["boil"] = true; GameState.toast.emit("The engine is boiling", "Stop and let it cool, or pour water into the radiator [U].")
	elif h < 0.72 and s.get("boil", false): s["boil"] = false
	if s.get("boil", false) and Engine.get_physics_frames() % 9 == 0: main.arms.puff(v.to_global(Vector3(0, 0.9, v.size.z * 0.42)), Color(0.9, 0.9, 0.92), 0.6)
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_sms -= dt; _blink = fposmod(_blink + dt * 1.6, 1.0); var v := player.vehicle
	if v != null and size_big(v):
		var s := state(v); s.km += absf(v.speed) * dt / 1000.0; _wear(v, s, dt); if Engine.get_physics_frames() % 20 == 0:
			var b := World.P.nearest(v.global_position, 9, 2); off_road = b[0] < 0 or b[2] > World.P.ewidth(b[0]) / 2 + 1.0; if absf(v.speed) > 3: s.dirt = clampf(s.dirt + (0.010 if off_road else 0.0008) * (1.0 + 2.0 * Weather.rain), 0, 1) if off_road or Weather.rain < 0.2 else maxf(0.12, s.dirt - 0.004); look(v)
			if absf(v.speed) > 9 and randf() < (0.0012 if off_road else 0.00005): _puncture(v, randi() % 4)
		if not _was: _was = true; close_all(v)
		if GameInput.just("left_sig"): _sig = 0 if _sig == -1 else -1; Sfx.play("click", -14)
		if GameInput.just("right_sig"): _sig = 0 if _sig == 1 else 1; Sfx.play("click", -14)
		if GameInput.just("hazard"): _sig = 0 if _sig == 2 else 2; Sfx.play("click", -14)
	else: _was = false; if _sig != 2: _sig = 0
	_lamps(v)
	if GameInput.just("doors") and not menu_on and not main.life.asking() and not main.partner and not main.life.room: open_menu(near())
var _ind: Array[OmniLight3D] = []
func _lamps(v: Vehicle) -> void:
	if _ind.is_empty(): for i in 2: var l := OmniLight3D.new(); l.light_color = Color(1, 0.55, 0.1); l.omni_range = 3.5; l.light_energy = 0; add_child(l); _ind.append(l)
	for i in 2: var sd := -1 if i == 0 else 1; var on := v != null and _blink < 0.5 and (_sig == 2 or _sig == sd); _ind[i].light_energy = 2.5 if on else 0.0; if on: _ind[i].global_position = v.to_global(Vector3(-sd * v.size.x * 0.5, 0.75, v.size.z * 0.48))
	if v and v.has_meta("lamps_on"): v._lamp.visible = v.get_meta("lamps_on") and state(v).lamps
	elif v and not state(v).lamps: v._lamp.visible = false
func near() -> Vehicle:
	if player.vehicle: return player.vehicle
	var b: Vehicle = null; var bd := 2.4; for v in main.vehicles: if is_instance_valid(v) and size_big(v): var d: float = main._gap(v, player.global_position); if d < bd: bd = d; b = v
	return b
func mine(v: Vehicle) -> bool: return not v.stolen
## Everything by hand, in a list: [U] beside or inside a vehicle.
func open_menu(v: Vehicle) -> void:
	if not v: GameState.toast.emit("No vehicle here", "Stand beside one."); return
	var s := state(v); var L: Life = main.life; var o := []
	if has_doors(v):
		o.append(["Doors, bonnet and boot", func(): L._list(v.spec.name, "Which one?", PARTS.map(func(n): return [("Close: " if open_(v, n) else "Open: ") + SAY[n], func(): toggle(v, n)]))])
		o.append(["Windows up or down", func(): for n in ["win_fr", "win_fl", "win_rr", "win_rl"]: window(v, n)])
	o.append(["Turn the key: engine off" if s.on else "Turn the key: engine on", func(): main.cabin.key(v)])
	o.append_array(main.cabin.rows(v))
	if v.spec.engine != "": o.append(["Pour water into the radiator" + ("" if s.get("heat", 0.3) < 0.9 else " (hot!)"), func(): L._do("wipe", 2.5, func(): s["cool"] = 100.0; s["heat"] = minf(s.get("heat", 0.3), 0.55); s["boil"] = false; GameState.toast.emit("Cooled down", "The needle goes back to the middle."), Vector3.INF, INF, "Filling water")])
	if v.kind in ROOFS: o.append(["Close the sunroof" if v.get_meta("roof", false) else "Open the sunroof", sunroof.bind(v)])
	if v.spec.engine != "": o.append(["Rear-view mirror: " + ("switch off" if main.mirror.on() else "switch on"), func(): GameState.more["mirror"] = not main.mirror.on(); GameState.toast.emit("Rear-view mirror", "It costs some graphics power; switch it off if the game gets slow." if main.mirror.on() else "Off.")])
	o.append(["Unlock" if s.locked else "Lock", func(): s.locked = not s.locked; close_all(v); Sfx.at("lock", v.global_position, 2); _sig = 2; get_tree().create_timer(1.3, false).timeout.connect(func(): _sig = 0)])
	o.append(["Look it over", func(): L.ask(s.plate, report(v), [["Close", L.close]])])
	if v.size.x > 0.9: o.append(["Luggage: put away or take out", trunk.bind(v)])
	if s.tyres.any(func(t): return t <= 0): o.append(["Mend the tyre yourself (puncture kit)" if Goods.count("puncture") > 0 else "Call the tyre man · ₹150", func(): if _kit() or L.pay(150, "Tyre man"): L._do("kneel", 4.0, func(): s.tyres = [100.0, 100.0, 100.0, 100.0]; GameState.toast.emit("Tyre mended", "All four hold air again."), Vector3.INF, INF, "Mending the tyre")])
	o.append(["Wash it with a bucket · free", func(): L._do("wipe", 3.5, func(): s.dirt = 0.0; look(v); GameState.toast.emit("Clean", "It shines again."), Vector3.INF, INF, "Washing")])
	L._list(v.spec.name + "  " + s.plate, "%d km on the clock." % s.km, o)
func report(v: Vehicle) -> String:
	var s := state(v); var f: int = s.tyres.filter(func(t): return t <= 0).size(); return "Engine %d%%, body %d%%, %s, %d psi. Lamps %s, windscreen %s. %s%s" % [s.engine, s.body, "%d flat tyre%s" % [f, "" if f == 1 else "s"] if f > 0 else "tyres good", 32 * float(s.get("psi", 100.0)) / 100.0, "work" if s.lamps else "broken", "whole" if s.glass else "cracked", Cabin.papers(v) + "Service is due. " if s.km > s.service else "Next service in %d km. " % (s.service - s.km), "Insured until day %d." % (int(s.insured) + 1) if s.insured > GameState.day else "Not insured."]
func trunk(v: Vehicle) -> void:
	var s := state(v); if part(v, "boot") and not open_(v, "boot") and player.vehicle == null: toggle(v, "boot")
	var o := []; for id in s.trunk: o.append(["Take out: %s × %d" % [Goods.info(id).n, s.trunk[id]], func(): GameState.bag[id] = Goods.count(id) + int(s.trunk[id]); s.trunk.erase(id); trunk(v)])
	for id in GameState.bag: if Goods.count(id) > 0: o.append(["Put in: %s × %d" % [Goods.info(id).n, Goods.count(id)], func(): s.trunk[id] = int(s.trunk.get(id, 0)) + Goods.count(id); GameState.bag.erase(id); if main.arms.id == id: main.arms.take(""); trunk(v)])
	for i in s.clothes: o.append(["Change into: " + Goods.OUTFITS[int(i)][0], func(): main.life.wear(int(i)); GameState.toast.emit("Changed", "Different clothes from the bag in the vehicle.")])
	if not GameState.outfit in s.clothes: o.append(["Leave a set of these clothes here", func(): s.clothes.append(GameState.outfit); trunk(v)])
	main.life._list("Luggage", "What goes where?", o)
## At a fuel station or the workshop.
func service(v: Vehicle) -> void:
	var s := state(v); var L: Life = main.life; var fix := int((100 - s.engine) * 22 + (100 - s.body) * 14 + (0 if s.glass else 900) + (0 if s.lamps else 350)); var ins := maxi(300, int(v.size.x * v.size.z * 130))
	L._list("Workshop", report(v), main.cabin.pump(v) + [["Fill air in all tyres · free", func(): s["psi"] = 100.0; Sfx.play("splash", -14, 2.5); GameState.toast.emit("Air is right", "All tyres at full pressure.")], ["Repair everything · ₹%d" % fix, func(): if fix == 0 or L.pay(fix, "Repairs"): s.engine = 100.0; s.body = 100.0; s.glass = true; s.lamps = true; s.tyres = [100.0, 100.0, 100.0, 100.0]; look(v); L.skip(1.5); GameState.toast.emit("Like new", "Engine, body, glass and lamps are done.")], ["Service and oil · ₹650", func(): if L.pay(650, "Service"): s.service = s.km + 5000; s.engine = maxf(s.engine, 90); L.skip(1.0)], ["Insurance for 30 days · ₹%d" % ins, func(): if L.pay(ins, "Vehicle insurance"): s.insured = GameState.day + 30; GameState.toast.emit("Insured", "If it is stolen or burnt, you get money back.")], ["Theft tracker · ₹1200", func(): if L.pay(1200, "Theft tracker"): s.tracker = true; GameState.toast.emit("Tracker fitted", "The phone shows where it is.")], ["Machine wash · ₹120", func(): if L.pay(120, "Wash"): s.dirt = 0.0; look(v)]])
func burnt(v: Vehicle) -> void:
	var s := state(v); var at := v.global_position; Sfx.at("cracker", at, 8, 0.6); main.arms.flash(at + Vector3.UP); main.force.burn(at, 1.3); if player.vehicle == v: player.leave_vehicle(); player.damage(45)
	if s.insured > GameState.day and mine(v): var n := int(v.size.x * v.size.z * 2600); GameState.bank.balance += n; Phone.msg("Insurance", "We are sorry about your %s. ₹%s was paid into your bank." % [v.spec.name, Store.money(n)])
	main.vehicles.erase(v); for n in main.traffic.people: if n.global_position.distance_to(at) < 5 and n.named == "": n._fall((n.global_position - at).normalized() * 3, 8)
	v.queue_free()
class Fire_ extends Node3D:      # smoke first, then flames; whoever is inside has ten seconds
	var g: Garage; var t := 10.0
	func _physics_process(dt: float) -> void:
		t -= dt; if Engine.get_physics_frames() % 5 == 0: g.main.arms.puff(global_position + Vector3(0, 1.0, 1.2).rotated(Vector3.UP, global_rotation.y), Color(0.12, 0.12, 0.12) if t > 4 else Color(1, 0.5, 0.1), 0.9)
		if t <= 0: set_physics_process(false); g.burnt(get_parent())
