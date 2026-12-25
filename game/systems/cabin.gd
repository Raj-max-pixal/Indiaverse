class_name Cabin extends CanvasLayer
## Sitting in a vehicle: the key and the starter, fuel, battery, seat belt, lamps low and high, wipers, horns, seat, the panel in front of the driver,
## help on the road, and what happens when somebody takes your vehicle. The values live in the vehicle's own state (Garage.state).
const TANK := 60.0                 # kilometres on a full tank
const LITRES := {"raja": 45.0, "rani": 50.0, "kutti": 28.0, "jeep": 50.0, "vandi": 7.0, "bus": 160.0, "coach": 200.0, "lorry": 160.0, "tipper": 160.0, "fire_engine": 120.0, "suv": 55.0, "luxury": 60.0, "sport": 55.0, "auto": 9.0, "bike": 12.0, "scooter": 5.0, "moped": 6.0}
const HORNS := {"": ["The one it came with", 0], "horn_car": ["Two-tone car horn", 250], "horn_air": ["Air horn", 900], "horn_tune": ["Lorry tune, eight notes", 700], "horn_beep": ["Electric beep", 200], "horn_bell": ["Bell", 80]}
const NEW := {"fuel": 1.0, "bat": 100.0, "belt": false, "beam": 1, "wipe": 0, "horn": "", "puc": 0, "seat_z": 0.0, "seat_y": 0.0, "hand": false, "inside": false}
const WIPE := ["off", "now and then", "slow", "fast"]
var main: Node
var player: Player
var last: Vehicle = null
var crank := 0.0                   # the starter is turning
var tries := 0
var belt_beep := 0.0
var _w := 0.0                      # place of the wiper in its round
var _say := {}                     # what was already told about this vehicle
var _dial := Control.new()
var _rpm := 0.0
var help: Responder = null
var towed: Vehicle = null

static func st(v: Vehicle) -> Dictionary:
	var s := Garage.state(v); if not s.has("fuel"):
		var h := absi(hash(s.plate)); for k in NEW: s[k] = NEW[k]
		if not v.has_meta("own"): s.fuel = 0.35 + 0.6 * float(h % 97) / 97.0; s.puc = GameState.day + h % 60
		else: s.puc = GameState.day + 30
	return s
static func runs(v: Vehicle) -> bool: return v.spec.engine != "" and not v is Boat and not v is Aeroplane
static func electric(v: Vehicle) -> bool: return v.kind == "escooter"
static func litres(v: Vehicle) -> float: return LITRES.get(v.kind, 40.0 if v.size.x > 1.0 else 11.0)
## Why it will not go, or "".
static func fault(v: Vehicle) -> String:
	var s := st(v); if float(s.fuel) <= 0.0: return "The battery is empty" if electric(v) else "The tank is empty"
	if float(s.bat) < 12.0: return "The battery is dead"
	if s.engine <= 0: return "The engine is broken"
	return ""
func _ready() -> void:
	layer = 1; _dial.set_anchors_preset(Control.PRESET_FULL_RECT); _dial.mouse_filter = Control.MOUSE_FILTER_IGNORE; _dial.draw.connect(_draw_dial); add_child(_dial)
# --- the key ---------------------------------------------------------------------------
func key(v: Vehicle) -> void:
	var s := st(v)
	if s.on: s.on = false; crank = 0.0; Sfx.at("engine_off", v.global_position, -8); return
	start(v)
func start(v: Vehicle) -> void:
	var s := st(v); s.on = false; crank = 0.45; tries += 1; Sfx.at("click", v.global_position, -8, 0.8)
	if electric(v): return
	if v.size.x < 1.0 and s.bat < 12.0: s.bat = 14.0; Sfx.at("step1", v.global_position, 0, 0.5); GameState.toast.emit("Kick start", "The battery is weak, so you kick the lever."); return
	if s.bat < 12.0: Sfx.at("click", v.global_position, -4, 0.5); return
	s.bat = maxf(0.0, s.bat - 1.2); Sfx.at("starter", v.global_position, -9, 0.7 + 0.3 * s.bat / 100.0)
func _turned(v: Vehicle) -> void:      # the starter has done its work: does it catch?
	var s := st(v); var f := fault(v)
	if f != "": s.on = false; tell(v, "dead", f, "Press [U]: road help brings what is missing." if v.size.x > 1.0 or not f.contains("battery") else "Kick it again."); return
	var hard: float = clampf((55.0 - s.engine) / 90.0, 0, 0.5) + clampf((30.0 - s.bat) / 60.0, 0, 0.3) + (0.12 if Weather.rain > 0.6 and s.engine < 80 else 0.0)
	if tries < 3 and randf() < hard: start(v); return
	s.on = true; tries = 0; Sfx.at("reload", v.global_position, -18, 0.5)
func tell(v: Vehicle, k: String, a: String, b: String) -> void:
	var id := "%s%d" % [k, v.get_instance_id()]; if Time.get_ticks_msec() - int(_say.get(id, -99999)) < 9000: return
	_say[id] = Time.get_ticks_msec(); GameState.toast.emit(a, b)
static func lit(v: Vehicle) -> bool: return bool(v.get_meta("lamps_on", World.night > 0.35)) and (not v.has_meta("st") or bool(v.get_meta("st").get("lamps", true)))
## How much a seat belt takes off a crash.
static func soft(v: Vehicle) -> float: return 0.40 if v.size.x > 1.0 and v.has_meta("st") and v.get_meta("st").get("belt", false) else 1.0
static func horn(v: Vehicle) -> String:
	var h: String = v.get_meta("st").get("horn", "") if v.has_meta("st") else ""; if h != "": return h
	if v.kind == "cycle": return "horn_bell"
	if v is Horse: return "neigh"
	if v.kind == "escooter": return "horn_beep"
	return v.spec.horn if v.size.x > 2.2 or v.kind in ["auto", "bike", "scooter", "moped", "vandi", "racer", "streetbike", "cruiser"] or v is Boat or v is Aeroplane else "horn_car"
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: _dial.visible = false; return
	var v := player.vehicle; if v and not runs(v): v = null
	if v != last:
		if last and is_instance_valid(last): st(last).belt = false; st(last)["inside"] = false; if st(last).on: Sfx.at("engine_off", last.global_position, -10); st(last)["left"] = _now()
		last = v; tries = 0; _w = 0.0; if v: _enter(v)
	_dial.visible = v != null and main.hud.visible; if v: _drive(v, st(v), dt); _dial.queue_redraw()
	_wash(v, dt); _towing(); _tried(v, dt)
static func _now() -> float: return GameState.day * 24.0 + GameState.hour
func _enter(v: Vehicle) -> void:
	var s := st(v); var away: float = _now() - float(s.get("left", _now())); s.bat = maxf(0.0, s.bat - away * (4.0 if v.get_meta("lamps_on", false) and s.beam > 0 and v.has_meta("lamps_on") else 0.05)); s.hand = false; start(v)
	if v.size.x > 1.0 and v.kind != "tractor": tell(v, "belt", "Seat belt", "[%s] fastens it. It takes away more than half of a crash." % GameInput.key_name(GameInput.key_of("belt")))
func _drive(v: Vehicle, s: Dictionary, dt: float) -> void:
	if crank > 0.0: crank -= dt; if crank <= 0.0: _turned(v)
	var pull := absf(GameInput.throttle()); var km := absf(v.speed) * dt / 1000.0
	if s.on:
		s.fuel = maxf(0.0, s.fuel - (km * (0.75 + 0.5 * pull) + dt * 0.0002) / TANK * (1.25 if s.engine < 50 else 1.0)); s.bat = minf(100.0, s.bat + dt * 0.25)
		if s.fuel <= 0.0: s.on = false; Sfx.at("engine_off", v.global_position, -4); tell(v, "dry", fault(v), "Let it roll to the side. [U] calls road help.")
		elif s.fuel < 0.12: if not _say.has("low%d" % v.get_instance_id()): tell(v, "low", "Fuel is low", "About %d km left. The map shows fuel stations." % int(s.fuel * TANK + 0.5))
		elif _say.has("low%d" % v.get_instance_id()) and s.fuel > 0.2: _say.erase("low%d" % v.get_instance_id())
		var red: float = 0.12 + 0.88 * fposmod(absf(v.speed) / v.spec.top * _gears(v), 1.0) if absf(v.speed) > 1.0 else 0.12 + 0.25 * pull; _rpm = lerpf(_rpm, red, 1 - exp(-6 * dt))
	else:
		_rpm = lerpf(_rpm, 0.0, 1 - exp(-5 * dt)); if v._lamp.visible: s.bat = maxf(0.0, s.bat - dt * 0.15)
		if pull > 0.3 and crank <= 0.0: tell(v, "off", fault(v) if fault(v) != "" else "The engine is off", "[%s] turns the key." % GameInput.key_name(GameInput.key_of("engine")))
	if GameInput.just("engine") and crank <= 0.0: tries = 0; key(v)
	if v.size.x > 1.0 and v.kind != "tractor":
		if GameInput.just("belt"): s.belt = not s.belt; Sfx.play("lock" if s.belt else "click", -10, 1.6)
		belt_beep -= dt; if not s.belt and v.speed > 8.0 and belt_beep <= 0.0 and int(s.get("beeps", 0)) < 3: belt_beep = 1.6; s["beeps"] = int(s.get("beeps", 0)) + 1; Sfx.play("beep", -20, 1.3)
	if v.roofed() and GameInput.just("wipers"): s.wipe = (int(s.wipe) + 1) % 4; Sfx.play("click", -14); GameState.toast.emit("Wipers", WIPE[s.wipe])
	if GameInput.just("lights"): _beam(v, s)
	_shine(v, s)
	if s.hand and pull > 0.3: tell(v, "hand", "The parking brake is on", "[U] and release it.")
func _beam(v: Vehicle, s: Dictionary) -> void:      # off, low, high
	var on: bool = v.get_meta("lamps_on", World.night > 0.35); if not on: v.set_meta("lamps_on", true); s.beam = 1
	elif int(s.beam) == 1: v.set_meta("lamps_on", true); s.beam = 2
	else: v.set_meta("lamps_on", false); s.beam = 1
	Sfx.play("click", -14)
func _shine(v: Vehicle, s: Dictionary) -> void:
	var hi: bool = int(s.beam) == 2; v._lamp.spot_range = 58.0 if hi else 26.0; v._lamp.light_energy = 9.0 if hi else 5.0; v._lamp.spot_angle = 26.0 if hi else 36.0; v._lamp.rotation.x = -0.035 if hi else -0.14
	if s.bat < 30 and v._lamp.visible: v._lamp.light_energy *= 0.35 + 0.65 * s.bat / 30.0
	if hi and v._lamp.visible and World.night > 0.4 and Engine.get_physics_frames() % 40 == 0:      # they are dazzled and flash back
		var f := Vector3(sin(v.rotation.y), 0, cos(v.rotation.y)); for c in main.traffic.cars: var d: Vector3 = c.global_position - v.global_position; if d.length() < 32 and d.normalized().dot(f) > 0.85 and Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)).dot(f) < -0.6: tell(v, "glare", "High beam", "The oncoming driver is dazzled and hoots."); Sfx.at("horn_car", c.global_position, -4); break
static func _gears(v: Vehicle) -> float: return 3.0 if v.kind in ["auto", "tractor"] else (1.0 if electric(v) or v.kind in ["scooter", "moped"] else (6.0 if v.size.x > 2.2 else 5.0))
static func gear(v: Vehicle) -> String:
	if v.speed < -0.3: return "R"
	if absf(v.speed) < 0.4: return "N"
	return str(clampi(int(absf(v.speed) / v.spec.top * _gears(v)) + 1, 1, int(_gears(v))))
func reversing() -> bool: return last != null and is_instance_valid(last) and last.speed < -0.3 and last.kind in ["suv", "sedan", "luxury", "sport", "car", "hatch", "police"]
## How the ground slows it: soft sand and mud hold the wheels, gravel only lets them slip. Returns [grip, pull].
static func ground(v: Vehicle, off: bool) -> Array:
	if not off: return [1.0, 1.0, "road"]
	var P := World.P; var l := P.land_at(v.global_position.x, v.global_position.z); var big: bool = v.kind in ["suv", "tractor", "digger", "tipper", "police"]
	if Sea.kind > 0 and absf(Sea.shore(v.global_position)) < 70.0: return [0.72, 0.62 if big else (0.30 if v.size.x < 1.0 else 0.40), "sand"]
	if Weather.rain > 0.3: return [0.66, 0.68 if big else 0.44, "mud"]
	return [0.80, 0.82 if big else 0.60, "grass"] if l in [1, 2, 4, 9] else [0.84, 0.88 if big else 0.70, "earth"]
# --- rain on the glass -----------------------------------------------------------------
## The windscreen of a model: half its width, where it begins and ends, and how long it is along the slope.
static func screen(v: Vehicle) -> Vector4:
	if v.has_meta("screen"): return v.get_meta("screen")
	var x := 0.0; var lo := 9.0; var hi := -9.0; var zl := 0.0; var zh := 0.0; for mi: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i); if m == null or m.resource_name != "glass": continue
			var A := mi.mesh.surface_get_arrays(i); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
			for j in V.size():
				if N[j].z < 0.28 or V[j].y < v.size.y * 0.56: continue      # headlamps have glass too
				x = maxf(x, absf(V[j].x)); if V[j].y < lo: lo = V[j].y; zl = V[j].z
				if V[j].y > hi: hi = V[j].y; zh = V[j].z
	var r := Vector4(x, lo, hi, Vector2(hi - lo, zh - zl).length()) if hi > lo else Vector4.ZERO; v.set_meta("screen", r); return r
func _wash(v: Vehicle, dt: float) -> void:
	if v == null or not v.roofed(): return
	var s := st(v); var wet := 0.0 if DayNight.indoors else clampf(Weather.rain * 1.4, 0, 1); var mode: int = s.wipe; var per: float = [1.5, 1.5, 1.5, 0.8][mode]; var gap: float = [0.0, 3.0, 0.0, 0.0][mode]
	if mode > 0 and s.on or _w > 0.0:      # out and back, then a pause: the blades always finish their round
		var was := _w; _w += dt / per; if was < 0.02 and _w >= 0.02 and main.cam.view == 2: Sfx.play("wiper", -16)
		if _w >= 1.0 + gap / per: _w = 0.0001 if mode > 0 and s.on else 0.0
	if wet < 0.01 and _w == 0.0 and not v.has_meta("washed"): return
	if not v.has_meta("mats"): main.garage.look(v)
	var m: ShaderMaterial = v.get_meta("mats")[1]; v.set_meta("washed", true); m.set_shader_parameter("wet", wet); m.set_shader_parameter("ph", _w); m.set_shader_parameter("ps", per if _w > 0.0 else 0.0); m.set_shader_parameter("every", per + gap); m.set_shader_parameter("box", screen(v))
# --- the panel -------------------------------------------------------------------------
func _draw_dial() -> void:
	var v := last; if v == null or not is_instance_valid(v): return
	var s := st(v); var z := _dial.size; var f := Style.font(false, 700); var red := Style.VERM; var w := 236.0; var x := z.x - w - 22.0; var y := z.y - 168.0; var eyes: bool = main.cam.view == 2
	_dial.draw_rect(Rect2(x, y, w, 70), Color(Style.INK, 0.72))
	for q in [["CHARGE" if electric(v) else "FUEL", s.fuel, 0.12], ["ENGINE", s.engine / 100.0, 0.3], ["TYRES", s.tyres.reduce(func(a, b): return a + b, 0.0) / 400.0 * float(s.get("psi", 100)) / 100.0, 0.76]]:
		var i := 0 if q[0] in ["FUEL", "CHARGE"] else (1 if q[0] == "ENGINE" else 2); var bx := x + 10 + i * 74.0; var low: bool = q[1] <= q[2]
		_dial.draw_string(f, Vector2(bx, y + 16), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, red if low else Style.CREAM); _dial.draw_rect(Rect2(bx, y + 21, 66, 8), Color(Style.INK, 0.9)); _dial.draw_rect(Rect2(bx + 1, y + 22, 64 * clampf(q[1], 0, 1), 6), red if low else Style.TEAL.lightened(0.2))
	var bx := x + 10.0; for q in [["BELT", not s.belt and v.size.x > 1.0 and v.kind != "tractor", red], ["HIGH" if int(s.beam) == 2 else "LIGHT", v._lamp.visible, Color(0.35, 0.6, 1.0) if int(s.beam) == 2 else Color(0.4, 0.9, 0.5)], ["BATT", s.bat < 25 or not s.on, red], ["HOT", float(s.get("heat", 0.3)) > 0.85, red], ["WIPE", int(s.wipe) > 0, Color(0.4, 0.9, 0.5)]]:
		_dial.draw_string(f, Vector2(bx, y + 46), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, q[2] if q[1] else Color(Style.CREAM, 0.25)); bx += 45.0
	var G: Garage = main.garage; var blink: bool = G._blink < 0.5; for q in [[-1, x + 16.0, -1.0], [1, x + w - 16.0, 1.0]]:
		var lit: bool = blink and (G._sig == 2 or G._sig == q[0]); _dial.draw_colored_polygon(PackedVector2Array([Vector2(q[1] - 5 * q[2], y + 53), Vector2(q[1] - 5 * q[2], y + 65), Vector2(q[1] + 7 * q[2], y + 59)]), Color(0.3, 1.0, 0.4) if lit else Color(Style.CREAM, 0.2))
	_dial.draw_string(f, Vector2(x + 34, y + 64), "%s   %d km   %s" % [gear(v), int(s.km), s.plate], HORIZONTAL_ALIGNMENT_LEFT, w - 66, 13, Style.CREAM)
	if eyes and v.size.x > 1.0:      # two round clocks low in the middle, where the driver looks
		var c := Vector2(z.x * 0.5, z.y - 64.0); for q in [[-118.0, absf(v.speed) / (v.spec.top * 1.2), "%d" % roundi(absf(v.speed) * 3.6), "km/h"], [118.0, _rpm, gear(v), "x1000"]]:
			var o := c + Vector2(q[0], 0); _dial.draw_circle(o, 52, Color(0.02, 0.022, 0.028, 0.92)); _dial.draw_arc(o, 50, 0, TAU, 48, Color(0.5, 0.5, 0.52), 1.5, true)
			for i in 11: var a := PI * 0.75 + PI * 1.5 * i / 10.0; var d := Vector2(cos(a), sin(a)); _dial.draw_line(o + d * 41, o + d * 47, red if i > 8 and q[0] > 0 else Style.CREAM, 1.6, true)
			var a2: float = PI * 0.75 + PI * 1.5 * clampf(q[1], 0, 1); _dial.draw_line(o, o + Vector2(cos(a2), sin(a2)) * 39, Style.VERM, 3.0, true); _dial.draw_circle(o, 5, Color(0.6, 0.6, 0.6)); _dial.draw_string(f, o + Vector2(-26, 28), q[2], HORIZONTAL_ALIGNMENT_CENTER, 52, 20, Style.CREAM); _dial.draw_string(f, o + Vector2(-26, 41), q[3], HORIZONTAL_ALIGNMENT_CENTER, 52, 10, Color(Style.CREAM, 0.6))
# --- the list of the vehicle -------------------------------------------------------------
func rows(v: Vehicle) -> Array:
	if not runs(v): return []
	var s := st(v); var L: Life = main.life; var o := []; var f := fault(v)
	if f != "" or s.tyres.any(func(t): return t <= 0) or s.get("boil", false): o.append(["Call road help · ₹450", road_help.bind(v)])
	elif v.size.x > 1.0: o.append(["Tow it to the workshop · ₹900", tow.bind(v)])
	if float(s.bat) < 12.0 and v.size.x > 1.0: o.append(["Ask people to push it", push.bind(v)])
	o.append(["Parking brake: " + ("release" if s.hand else "pull"), func(): s.hand = not s.hand; Sfx.at("click", v.global_position, -2, 0.7)])
	if shuts(v) and v == player.vehicle: o.append(["Doors from inside: " + ("open the lock" if s.inside else "lock them"), bolt.bind(v)])
	if v.size.x > 1.0 and v.kind != "tractor": o.append(["Seat belt: " + ("open it" if s.belt else "fasten it"), func(): s.belt = not s.belt; Sfx.play("lock", -8, 1.6)])
	if v.roofed(): o.append(["Wipers: " + WIPE[int(s.wipe)] + ", change", func(): s.wipe = (int(s.wipe) + 1) % 4; GameState.toast.emit("Wipers", WIPE[int(s.wipe)])])
	if v.size.x > 1.0: o.append(["Move the seat", seat.bind(v)])
	o.append(["Horn", horns.bind(v)]); return o
func seat(v: Vehicle) -> void:
	var s := st(v); var go := func(k: String, d: float) -> void: s[k] = clampf(float(s[k]) + d, -0.12, 0.12); Sfx.play("click", -12, 0.7); seat(v)
	main.life._list("Your seat", "Forward %d cm, height %d cm. You see it through the driver's eyes." % [roundi(s.seat_z * 100), roundi(s.seat_y * 100)], [["Forward", go.bind("seat_z", 0.04)], ["Back", go.bind("seat_z", -0.04)], ["Higher", go.bind("seat_y", 0.04)], ["Lower", go.bind("seat_y", -0.04)]])
func horns(v: Vehicle) -> void:
	var s := st(v); var o := []; for k in HORNS:
		o.append([HORNS[k][0] + ("  (fitted)" if s.horn == k else (" · ₹%d" % HORNS[k][1] if HORNS[k][1] > 0 else "")), func(): if s.horn == k or HORNS[k][1] == 0 or main.life.pay(HORNS[k][1], "Horn"): s.horn = k; Sfx.play(horn(v), -8)])
	main.life._list("Horns", "It is fitted at once and sounds with [%s]." % GameInput.key_name(GameInput.key_of("horn")), o)
func push(v: Vehicle) -> void:
	var near: Array = main.traffic.people.filter(func(n): return not n.dead and n.global_position.distance_to(v.global_position) < 25.0); if near.is_empty(): GameState.toast.emit("Nobody is near", "Wait until somebody walks past, or call road help."); return
	st(v).bat = 22.0; main.life._do("kneel", 3.0, func(): GameState.toast.emit("Push, push!", "%s and others push. In second gear it catches." % near[0].brain.name); v.speed = maxf(v.speed, 2.5); start(v), Vector3.INF, INF, "People push")
## A pickup with a warning lamp drives here through the streets and puts it right.
func road_help(v: Vehicle) -> void:
	if help and is_instance_valid(help): GameState.toast.emit("Road help", "They are already on the way."); return
	if not main.life.pay(450, "Road help"): return
	help = main.force.send("towing", v.global_position); towed = v; if help == null: _mend(v); GameState.toast.emit("Road help", "A mechanic from the next street was here at once."); return
	GameState.toast.emit("Road help is coming", "A yellow lamp. Wait beside the vehicle.")
func _towing() -> void:
	if towed == null: return
	if not is_instance_valid(towed) or not is_instance_valid(help): towed = null; help = null; return
	if help.there and float(help.job.get("t", 0.0)) > 8.0: _mend(towed); GameState.toast.emit("It runs again", "Fuel for some kilometres, a charged battery, air in the tyres."); towed = null; help = null
	elif help.life > 150.0: _mend(towed); towed = null; help = null      # stuck in a jam: they come on foot
func _mend(v: Vehicle) -> void:
	var s := st(v); s.fuel = maxf(s.fuel, 0.25); s.bat = maxf(s.bat, 80.0); s.engine = maxf(s.engine, 45.0); s["cool"] = 100.0; s["heat"] = 0.4; s["boil"] = false; s["psi"] = 100.0; for i in 4: s.tyres[i] = 100.0
func tow(v: Vehicle) -> void:
	var L: Life = main.life; var w: Array = L.facilities("workshop") + L.facilities("fuel"); if w.is_empty(): GameState.toast.emit("No workshop here", "Road help can come to you."); return
	w.sort_custom(func(a, b): return Vector2(a.p[0] - v.global_position.x, a.p[2] - v.global_position.z).length() < Vector2(b.p[0] - v.global_position.x, b.p[2] - v.global_position.z).length())
	if not L.pay(900, "Towing"): return
	if player.vehicle == v: player.leave_vehicle()
	var P := World.P; var at := Life.front(w[0]); var b := P.nearest(at, 8, 4); if b[0] < 0: return
	var q := P.along(b[0], b[1]); var t: Vector3 = q[1]; var p: Vector3 = q[0] + Vector3.UP.cross(t).normalized() * maxf(0, P.ewidth(b[0]) / 2 - v.size.x / 2 - 0.35); p.y = World.ground(p) + 0.1;
	v.global_position = p; v.rotation.y = atan2(t.x, t.z); v.speed = 0.0; player.teleport(p + Vector3.UP.cross(t).normalized() * (v.size.x / 2 + 1.0) + Vector3.UP * 0.1, v.rotation.y); L.skip(0.5)
	GameState.toast.emit("At the workshop", "Unloaded in front of %s." % Life.title(w[0]))
## At the pump and the workshop.
func pump(v: Vehicle) -> Array:
	if not runs(v): return []
	var s := st(v); var o := []; var n: float = litres(v) * (1.0 - s.fuel); var word := "Charge it" if electric(v) else "Fill the tank"; var rate := 14.0 if electric(v) else 103.0; var cost := int(ceil(n * rate / 10.0))
	if n > 0.2: o.append(["%s · ₹%d" % [word, cost], func(): if main.life.pay(cost, "Fuel"): main.life._do("stand", 3.0, func(): s.fuel = 1.0; Sfx.play("splash", -14, 0.8); GameState.toast.emit("Full", "Enough for about %d km." % int(TANK)), Vector3.INF, INF, "At the pump")])
	if s.bat < 95: o.append(["New battery · ₹380", func(): if main.life.pay(380, "Battery"): s.bat = 100.0])
	if not electric(v): o.append(["Pollution test · ₹100", _smoke.bind(s)])
	return o
func _smoke(s: Dictionary) -> void:
	if not main.life.pay(100, "Pollution test"): return
	if s.engine < 55: GameState.toast.emit("Too much smoke", "Have the engine repaired first."); return
	s.puc = GameState.day + 60; GameState.toast.emit("Passed", "The paper is good until day %d." % (int(s.puc) + 1))
static func papers(v: Vehicle) -> String: var s := st(v); return "" if electric(v) or not runs(v) else ("Pollution paper until day %d. " % (int(s.puc) + 1) if int(s.puc) > GameState.day else "The pollution paper has run out. ")
# --- somebody took it ------------------------------------------------------------------
func morning() -> void:
	for i in range(GameState.garage.size() - 1, -1, -1):
		var g: Dictionary = GameState.garage[i]
		if g.has("gone"): _search(i, g); continue
		for v in main.vehicles.duplicate():
			if not is_instance_valid(v) or v.get_meta("own", -1) != i or v == player.vehicle or v.global_position.distance_to(player.global_position) < 70: continue
			if not st(v).locked and randf() < 0.22: taken(i, v)
func taken(i: int, v: Vehicle) -> void:
	var g: Dictionary = GameState.garage[i]; g["gone"] = {"day": GameState.day, "told": false}; main.vehicles.erase(v); v.queue_free(); Phone.msg("A neighbour", "Is your %s with you? It is not where you left it last night. It was not locked. Tell the police." % Motors.name_of(g))
static func gone(i: int) -> bool: return i < GameState.garage.size() and GameState.garage[i].has("gone")
## At the police desk: one line for each vehicle that is missing.
func reports() -> Array:
	var o := []; for i in GameState.garage.size():
		var g: Dictionary = GameState.garage[i]; if g.has("gone") and not g.gone.told: o.append(["My %s was stolen" % Motors.name_of(g), func(): g.gone.told = true; g.gone["on"] = GameState.day; GameState.toast.emit("Report written", "Number %s. %s" % [g.get("st", {}).get("plate", "-"), "The tracker shows it: tomorrow you have it back." if g.get("st", {}).get("tracker", false) else "They will look for it. Come back or wait for a message."])])
	return o
func _search(i: int, g: Dictionary) -> void:
	if not g.gone.told: return
	var s: Dictionary = g.get("st", {}); var days: int = GameState.day - int(g.gone.get("on", GameState.day)); if days < 1: return
	if s.get("tracker", false) or randf() < 0.4: g.erase("gone"); s["body"] = maxf(20.0, float(s.get("body", 100)) - randf_range(5, 30)); s["dirt"] = 0.8; s["fuel"] = 0.1; Phone.msg("Police", "Your %s was found behind a godown. Call it from the garage in your phone." % Motors.name_of(g)); return
	if days >= 4 and int(s.get("insured", 0)) > int(g.gone.day): var n := int(Motors.worth(g) * 0.85); GameState.bank.balance += n; Phone.msg("Insurance", "Your %s was not found. ₹%s was paid into your bank." % [Motors.name_of(g), Store.money(n)]); main.motors._gone(i)
# --- doors locked from inside --------------------------------------------------------------------
var _grab := 40.0                     # seconds standing still until somebody tries the handle
var _knock := 0.0
var _hand: Npc = null
## Only what has doors and a roof can be locked: not a scooter, an auto or a tractor.
static func shuts(v: Vehicle) -> bool: return v != null and v.size.x > 1.2 and v.spec.has("seat") and not v.kind in ["auto", "tractor", "digger", "horse"] and not v is Boat and not v is Aeroplane
static func sealed(v: Vehicle) -> bool: return shuts(v) and v.has_meta("st") and bool(v.get_meta("st").get("inside", false))
func bolt(v: Vehicle) -> void:
	var s := st(v); s["inside"] = not s.get("inside", false); Sfx.at("lock", v.global_position, -2, 1.0 if s.inside else 1.2); GameState.toast.emit("Doors locked" if s.inside else "Doors open", "Nobody pulls you out, nobody gets in." if s.inside else "Anybody can open them now.")
## An officer beside a locked vehicle can knock and call, no more. After a while he lets the air out of a tyre.
func knock(by: Npc, dt: float) -> void:
	var v := player.vehicle; _knock += dt; if int(_knock / 5.0) != int((_knock - dt) / 5.0): by.bark(["Open the door! Slowly!", "Police! Unlock it!", "We have time. Do you have petrol?"][randi() % 3]); Sfx.at("hit", v.global_position, -8, 1.6)
	if _knock > 30.0: _knock = 0.0; main.garage.flat(v); GameState.toast.emit("They let the air out", "The doors hold, but the tyre does not.")
## Standing in the evening traffic with open doors: a hand reaches in for the bag on the seat. A locked door ends it.
func _tried(v: Vehicle, dt: float) -> void:
	if not shuts(v) or absf(v.speed) > 0.6 or main.traffic.law.stars() > 0 or not main.life.busy.is_empty(): _grab = maxf(_grab, 12.0); return
	if is_instance_valid(_hand) or int(GameState.more.get("grab", -9)) == GameState.day: return
	_grab -= dt * (1.0 if GameState.hour > 18.0 or GameState.hour < 5.0 else 0.25); if _grab <= 0.0: _grab = 40.0; GameState.more["grab"] = GameState.day; snatch(v)
func snatch(v: Vehicle) -> void:
	var b := Brain.make(randi() & 0xffffff, World.P.head.state, "labourer"); b.kind = 0.1; var p := v.to_global(Vector3(-(v.size.x / 2 + 0.8), 0, 0.2)); p.y = World.ground(p) + 0.1; _hand = main.force.step_out(b, p); var n := _hand; n.state = "stand"; n._t = 5.0; n.set_meta("keep", true); n.rig.act = "point"; Sfx.at("lock", p, -4, 0.8)
	if sealed(v): n.bark("Oh. Wrong car. Nice weather!"); GameState.toast.emit("Somebody tried your door", "It was locked. He looks at the sky and walks on."); GameState.count("door_held")
	else: var c := mini(250, int(GameState.coins * 0.1)); GameState.coins -= c; n.set_meta("took", c); GameState.toast.emit("A hand came in", "₹%d from the seat are gone. Doors can be locked from inside: [U]." % c); n._start("flee", player, p)
	get_tree().create_timer(4.0, false).timeout.connect(func(): if is_instance_valid(n): n.remove_meta("keep"); if n.state == "stand": n._resume())
