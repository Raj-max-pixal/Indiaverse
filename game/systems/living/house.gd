class_name House extends Node
## Living in the house: light switches, fans, air conditioner, curtains and windows that open; the doorbell and who stands outside;
## keys, locks and the camera at the door; washing on the rack, ironing, bedsheets; water tank, water cuts and bills;
## things that break and the people who come to mend them; pots with plants beside the front door.
## Everything here belongs to the home you live in. It is kept in GameState.more.house. Nothing works in the background while you are far away except the clock.
const KEEP := {"homes": {}, "tank": 1000.0, "kwh": 0.0, "litres": 0.0, "bill_day": -1, "owe": 0, "owe_day": 0, "off": false, "up": {}, "fault": {}, "key": true, "spare": false, "locked": true, "log": [], "wet": 0, "hung": 0, "dry_at": 0.0, "iron": {}, "sheet": 0, "sheet_day": 0, "pots": {}, "water_told": -1, "at": -1.0}
const UNIT := 6.5                       # rupees for a unit of electricity
const LITRE := 0.035                    # rupees for a litre of water
const BETTER := {
	"cam": ["Camera at the door", 2400, "See who rings, and who came while you were out"],
	"smart": ["Door lock with a number code", 3200, "No key to lose any more"],
	"ac": ["Air conditioner", 18000, "24 degrees on the hottest day"],
	"solar": ["Solar panels on the roof", 42000, "The electricity bill falls by two thirds"],
	"inverter": ["Battery for power cuts", 9000, "Lamps, fans and TV go on when the street is dark"],
	"tank2": ["Second water tank", 6500, "2000 litres instead of 1000"]}
const FAULTS := {"tap": ["The kitchen tap drips", "plumber", 350, 60], "light": ["A lamp flickers", "electrician", 250, 40], "fan": ["The fan does not turn", "electrician", 300, 70], "ac": ["The air conditioner blows warm air", "AC mechanic", 900, 200]}
const NEXT_DOOR := [["Lakshmi from next door", "woman_sari"], ["Basheer from upstairs", "man_shirt"], ["Old Murugan from the corner house", "man_veshti"], ["Rosy, the teacher", "woman_kurta"], ["Mr Das from the back house", "man_formal"]]
const HELLO := ["I was passing and saw your light.", "I made too much payasam. Do you have a minute?", "Do you also have no water, or is it only us?", "I only came to sit for five minutes.", "Your music is good. Your singing, we have to talk about."]
const CHAT := ["The corner shop has a new owner. He counts the change twice.", "My son wants to be a pilot. Last month it was a tiger.", "They dig up our street again. Third time for the same pipe!", "You keep the house well. My place looks like a bus stand.", "Did you hear the drums yesterday? I danced. Do not tell anybody."]
const SELLERS := [["Broom seller", "man_shirt", "Brooms, mats, mops! Clean house, clean mind.", "phenyl", 70], ["Flower seller", "woman_elder", "Fresh jasmine, picked at four in the morning.", "jasmine", 30], ["Vegetable woman", "woman_sari", "Spinach, brinjal, straight from the field.", "greens", 20]]
static var glow := 1.0                  # how bright the light without a direction is in rooms: systems/world/day_night.gd reads it
var main: Node
var L: Life
var warm := 28.0                        # degrees inside
var bell := {}                          # who stands at the door: {who, look, kind, t, fig}
var guests: Array = []                  # people inside: {p, who, kind, way, seat, t, state}
var _room: Interior = null
var _rid := 0                           # a freed room equals null, so its number is compared
var _kit := {}
var _lids: Array = []                   # covers over lamps that are off
var _shades: Array = []                 # [left half, right half, leaf, shown, wanted] for each window
var _things := {}                       # what is drawn: rack, cover, drip, ac
var _day := -1
var _hour := -1
var _quiet := 20.0
var _slow := 0.0
var _hot_said := -1
var _flick := 0.0
var _hum := AudioStreamPlayer.new()
var _street := AudioStreamPlayer.new()
var _call_t := -1.0                     # seconds until the worker rings
var _slept := false
var _pots: Node3D = null
var _pots_for := ""
var _was := false                       # the player was inside
var _view: DoorView

static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("house", {})
	for k in KEEP: if not B.has(k): B[k] = KEEP[k].duplicate(true) if KEEP[k] is Dictionary or KEEP[k] is Array else KEEP[k]
	GameState.more["house"] = B; return B
static func has_up(k: String) -> bool: return bool(book().up.get(k, false))
## The state of one home: lamps, fans, curtains and windows.
static func of(f: Dictionary) -> Dictionary:
	var H: Dictionary = book().homes; var k := Dwell.key(f); if not H.has(k): H[k] = {}
	for q in [["dark", {}], ["fan", {}], ["ac", false], ["shut", {}], ["open", {}]]: if not H[k].has(q[0]): H[k][q[0]] = q[1]
	return H[k]
## Degrees in the shade outside, the same number that the phone shows.
static func outside() -> float:
	var hill: bool = World.P != null and World.P.head.kind == "hill"; return (17.0 if hill else 26.0) + 6.5 * sin((GameState.hour - 8.5) / 24.0 * TAU) - 3.0 * Weather.rain
func _ready() -> void:
	L = main.life; for q in [[_hum, "wind"], [_street, "city"]]: add_child(q[0]); q[0].stream = Sfx.stream(q[1]); q[0].volume_db = -60.0
	_view = DoorView.new(); _view.house = self; add_child(_view)
func home() -> bool: return _room != null and is_instance_valid(_room) and L.room == _room
func mine() -> bool: return home() and L.is_mine(_room.f)
func f_mine() -> Dictionary:
	for h in L.homes(): if L.is_mine(h): return h
	return {}
func power() -> bool: return not book().off and (not main.fair.cut or has_up("inverter"))
func full() -> float: return 2000.0 if has_up("tank2") else 1000.0
static func clock() -> float: return GameState.day * 24.0 + GameState.hour
func fault(k: String) -> bool: return book().fault.get("k", "") == k
func log_(t: String) -> void: var B: Array = book().log; B.push_front([GameState.day, GameState.hour, t]); while B.size() > 14: B.pop_back()

# --- every moment ------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	var id := L.room.get_instance_id() if L.room != null else 0; if id != _rid: _rid = id; _moved()
	_time(); _slow -= dt; if _slow <= 0.0: _slow = 0.3; TvMore.soon = main.weather.target; _tick()
	if home():
		_windows(dt); _people(dt); _flicker(dt); if mine() and Settings.persist: _process_bell(dt)
		if bell.size() > 0:
			var b4: float = bell.t; bell.t -= dt
			if int(b4 / 9.0) != int(bell.t / 9.0) and bell.t > 0: _ding()
			if bell.t <= 0: _gone_away()
	if _call_t > 0: _call_t -= dt; if _call_t <= 0: _worker_rings()
	_sound(_hum, -31.0 if home() and power() and (_room.fan_any or bool(of(_room.f).ac)) else -60.0, dt)
	_sound(_street, linear_to_db(0.02 + 0.10 * _open_share()) if home() and _open_share() > 0 else -60.0, dt)
func _sound(p: AudioStreamPlayer, db: float, dt: float) -> void:
	p.volume_db = move_toward(p.volume_db, db + linear_to_db(maxf(0.01, float(Settings.v.volume))), dt * 40.0)
	if p.volume_db > -55 and not p.playing: p.play()
	elif p.volume_db <= -59 and p.playing: p.stop()
func _open_share() -> float: return clampf(of(_room.f).open.size() / 2.0, 0.0, 1.0) if home() else 0.0
## The player went through a door: furnish the new room, or look back at the house he left.
func _moved() -> void:
	var was := _was; _drop(); _room = null
	if L.room != null and L.room.f.t == "home" and HouseKit.KIT.has(L.room.kind): _room = L.room; _dress()
	_was = mine()
	if _was and not was: _quiet = randf_range(14, 40)
	if was and not _was: book()["left"] = clock(); glow = 1.0; if L.room == null: _going()
	if L.room and L.room.f.t == "hospital" and L._wake > 0 and book().key and not has_up("smart") and randf() < 0.3: book().key = false
func _drop() -> void:
	if bell.size() > 0 and is_instance_valid(bell.fig): bell.fig.queue_free()
	bell = {}; guests = []; _lids = []; _shades = []; _things = {}; _view.close(); glow = 1.0
func _going() -> void:
	var B := book(); if B.locked: Sfx.play("lock", -8)
	if fault("tap"): GameState.toast.emit("The tap still drips", "The tank gets empty while you are out.")
	if _ac_left: GameState.toast.emit("Something is still on", "The air conditioner goes on counting on the meter.")
var _ac_left := false

# --- the clock: meters, water, sleep, the bell ----------------------------------------------------------------
func _time() -> void:
	var B := book(); if GameState.home.is_empty() and main.dwell.book().props.is_empty(): B.at = clock(); _day = GameState.day; return
	if float(B.at) < 0 or float(B.at) > clock() + 1.0: B.at = clock()
	if int(B.bill_day) < 0: B.bill_day = GameState.day
	if _day < 0: _day = GameState.day
	var h := clock() - float(B.at); if h > 0.02: B.at = clock(); _hours(minf(h, 30.0))
	if GameState.day != _day: _day = GameState.day; _morning()
	if int(GameState.hour) != _hour: _hour = int(GameState.hour); _on_the_hour()
func _hours(h: float) -> void:
	var B := book(); var f := _room.f if mine() else f_mine(); if f.is_empty(): return
	var S := of(f); var K: Dictionary = HouseKit.KIT.get(f.get("rk", "home"), HouseKit.KIT.home); if power():
		var w := 0.06; for i in K.lamps.size(): w += 0.0 if S.dark.get(str(i), false) else 0.035
		for r in K.fans: w += 0.03 * float(S.fan.get(r, 0))
		if S.ac: w += 1.4
		if mine() and L.busy.has("tv"): w += 0.12
		B.kwh = float(B.kwh) + w * h * (0.34 if has_up("solar") else 1.0)
	if fault("tap"): use_water(9.0 * h, true)
	use_water(2.5 * h, true)
	if mine():
		var t := outside() + 1.5; if S.open.size() > 0: t = outside() - (1.0 if World.night > 0.5 else 0.0)
		if S.ac and power() and not fault("ac"): t = 24.0
		warm = lerpf(warm, t, 1.0 - exp(-h * (4.0 if S.ac or S.open.size() > 0 else 1.5)))
		if S.open.size() > 0 and Weather.rain > 0.5: Living.book().floor = maxf(0.0, float(Living.book().floor) - 0.25 * h); if _hot_said != GameState.day * 2 + 1: _hot_said = GameState.day * 2 + 1; GameState.toast.emit("It rains in", "Shut the window before the floor is wet.")
		if feels() > 31.0: GameState.energy = maxf(0.0, GameState.energy - 0.02 * h)
func use_water(n: float, quiet := false) -> void:
	var B := book(); var was: float = B.tank; B.tank = maxf(0.0, float(B.tank) - n); B.litres = float(B.litres) + minf(n, was)
	if was > full() * 0.2 and float(B.tank) <= full() * 0.2 and not quiet: GameState.toast.emit("The water tank is nearly empty", "%d litres left. Order a tanker from the house book, or wait for the morning supply." % int(B.tank))
## No water from the town on this day.
static func dry_day(d: int) -> bool: return d > 2 and absi(hash("%s%d" % [World.P.id if World.P else "", d])) % 7 == 3
func _morning() -> void:
	var B := book(); if dry_day(GameState.day): GameState.toast.emit("No water today", "The town supply is shut for one day. The tank holds %d litres." % int(B.tank))
	elif not B.off: B.tank = full()
	if _slept: _slept = false; _woke()
	if GameState.day - int(B.bill_day) >= 7: _bill()
	if int(B.owe) > 0 and not B.off and GameState.day - int(B.owe_day) > 3: B.off = true; Phone.msg("Electricity and water office", "Your bill of ₹%d is late. The house has no power until it is paid." % int(B.owe)); GameState.toast.emit("The power is cut off", "The bill of ₹%d was not paid." % int(B.owe))
	if B.fault.is_empty() and GameState.day > 1 and randf() < 0.22: break_(["tap", "light", "fan", "ac", "tap"].pick_random())
	for p in B.pots.values(): for q in p: if q.k != "": _grow(q)
	_pots_for = ""
func _bill() -> void:
	var B := book(); var e := int(roundf(float(B.kwh) * UNIT)); var w := int(roundf(float(B.litres) * LITRE)); B.bill_day = GameState.day; B.kwh = 0.0; B.litres = 0.0; if e + w < 1: return
	if int(B.owe) == 0: B.owe_day = GameState.day
	B.owe = int(B.owe) + e + w; Phone.msg("Electricity and water office", "Bill for seven days: electricity ₹%d, water ₹%d. Please pay ₹%d within three days." % [e, w, int(B.owe)]); GameState.toast.emit("Electricity and water bill", "₹%d. Pay it in the house book, by the door." % int(B.owe))
func pay_bill() -> bool:
	var B := book(); var n := int(B.owe) + (50 if B.off else 0); if int(B.owe) <= 0 or not L.pay(n, "Electricity and water"): return false
	B.owe = 0; if B.off: B.off = false; GameState.toast.emit("The power is back", "₹50 were added for switching it on again.")
	else: GameState.toast.emit("Bill paid", "Thank you. The office wishes you a bright evening.")
	GameState.count("bill"); return true
func _woke() -> void:
	var B := book(); var bad := []; if GameState.day - int(B.sheet_day) > 8: bad.append("the sheets need a wash")
	if feels() > 30.5: bad.append("it was too hot")
	elif feels() < 17.0: bad.append("it was cold")
	if bad.is_empty():
		if GameState.day - int(B.sheet_day) < 3: GameState.toast.emit("You slept well", "Clean sheets and good air.")
	else: GameState.energy = minf(GameState.energy, 0.82); GameState.toast.emit("You turned all night", " and ".join(bad).capitalize() + ".")
func feels() -> float:
	var v := warm; if mine() and power() and not fault("fan"): v -= 1.4 * float(of(_room.f).fan.get(HouseKit.KIT[_room.kind].lamps[_near_lamp()], 0))
	return v
func _on_the_hour() -> void:
	var B := book(); var h := int(GameState.hour)
	if h == 19 and dry_day(GameState.day + 1) and int(B.water_told) != GameState.day: B.water_told = GameState.day; Phone.msg("Water office", "Repair at the main pipe: no water tomorrow, the whole day. Please fill your tank and use little."); GameState.toast.emit("Water cut tomorrow", "Use little: the tank is not filled in the morning.")
	if mine(): return
	if B.locked == false and GameState.home.size() > 0 and clock() - float(B.get("left", clock())) > 2.0 and randf() < 0.10: _thief()
	elif not f_mine().is_empty() and h > 8 and h < 21 and randf() < 0.10: var q: Array = NEXT_DOOR.pick_random(); log_("%s rang and left" % q[0]); if has_up("cam"): GameState.toast.emit("Somebody at your door", "%s. The door camera saw it." % q[0])
func _thief() -> void:
	var F: Dictionary = Living.book().cupboard; var G: Dictionary = Living.book().fridge; var n: int = F.size() + G.size(); F.clear(); G.clear(); book().locked = true
	if has_up("cam"): log_("A stranger opened the door and carried bags out"); var back := 200 + 40 * n; GameState.bank.balance += back; L.note("From the thief", back); GameState.toast.emit("A thief was in your house", "The door camera saw the face. The police made him pay ₹%d." % back)
	else: log_("The door stood open"); GameState.toast.emit("A thief was in your house", "The door was not locked. The kitchen is empty." if n > 0 else "The door was not locked. You were lucky: nothing was worth taking.")
	Phone.msg("Neighbour", "Your door stands open! I shut it for you. Lock it, please, this is a city.")

# --- furnishing ------------------------------------------------------------------------------------------------
func _dress() -> void:
	_kit = HouseKit.KIT[_room.kind]; var S := of(_room.f); warm = outside() + 1.5
	for i in _kit.sw.size():
		var q: Array = _kit.sw[i]; var m := HouseKit.board(2 + q[0].size()); m.position = q[1]; m.rotation.y = q[2]; _room.add_child(m); _add(q[3], "h_light", "Switches: " + _kit.lamps[q[0][0]].to_lower(), q[0])
	for l in _room.lamps:
		var m := MeshInstance3D.new(); var b := MeshBuilder.new(); b.box("paint", Vector3.ZERO, Vector3(0.62, 0.02, 0.62), Color(0.62, 0.62, 0.60), "fblrd"); m.mesh = b.commit(); m.position = l.position + Vector3(0, 0.452, 0); _room.add_child(m); m.hide(); _lids.append(m)
	var W: Array = _room.wins.duplicate(); for q in HouseKit.EXTRA.get(_room.kind, []): W.append([Transform3D(Basis(Vector3.UP, q[3]), q[0]), q[1], q[2], true])
	var cols := [Color(0.76, 0.52, 0.24), Color(0.20, 0.38, 0.44), Color(0.52, 0.22, 0.20), Color(0.36, 0.44, 0.28)]
	for i in W.size():
		var q: Array = W[i]; var T: Transform3D = q[0]; var w: float = q[1]; var h: float = q[2]; var n := Node3D.new(); n.transform = T; _room.add_child(n); n.add_child(HouseKit.rail(w, h + 0.2)); var half: Array = []
		for s in 2:
			var c := HouseKit.curtain(w / 2 + 0.16, h + 0.22, cols[i % 4]); c.position = Vector3((-1 if s == 0 else 1) * (w / 2 + 0.16), 0, 0); half.append(c); n.add_child(c)
			if s: c.rotation.y = PI; c.position.z = 0.27
		var lf: MeshInstance3D = null; if q.size() < 4: lf = HouseKit.leaf(w / 2, h); lf.position = Vector3(-w / 2, 0, 0.06); lf.set_meta("far", 1.25 if w < 1.5 else asin(minf(1.0, 1.0 / w))); n.add_child(lf)
		var k := 1.0 if S.shut.get(str(i), false) else 0.0; _shades.append([half[0], half[1], lf, k, k, 0.0]); var at := T * Vector3(0, 0, 0.95); _add(Vector3(at.x, floorf((at.y) / 3.0) * 3.0 if _room.kind == "villa" else 0.0, at.z), "h_win", "Window and curtains", i)
	if _kit.ac != Vector3.INF and has_up("ac"): var m := HouseKit.ac_box(); m.position = _kit.ac; m.rotation.y = _kit.ac_yaw; _room.add_child(m)
	var led := Label3D.new(); led.font_size = 40; led.pixel_size = 0.0016; led.modulate = Color(0.45, 1.0, 0.6); led.position = (_kit.ac if _kit.ac != Vector3.INF else Vector3(-4.35, 2.45, -5.08)) + Basis(Vector3.UP, _kit.ac_yaw) * Vector3(0.30, 0.02, 0.118); led.rotation.y = _kit.ac_yaw; _room.add_child(led); _things["led"] = led; led.hide()
	var ib := HouseKit.iron_board(); ib.position = _kit.iron[0]; ib.rotation.y = _kit.iron[1]; _room.add_child(ib); _add(_kit.iron[0] + (Vector3(0, 0, 0.6) if absf(_kit.iron[1]) < 0.1 and _kit.iron[0].z < -3 else (Vector3(0, 0, -0.6) if absf(_kit.iron[1]) < 0.1 else Vector3(-0.6 if _room.kind == "pent" else 0.6, 0, 0))), "h_iron", "Iron your clothes")
	var rk := Node3D.new(); rk.position = _kit.rack[0]; rk.rotation.y = _kit.rack[1]; _room.add_child(rk); _things["rack"] = rk; _add(_kit.rack[0] + Vector3(-0.2, 0, 0.7 if _kit.rack[0].z < 1.0 else -0.7), "h_rack", "Drying rack")
	_add(_room.bed + Vector3(0.95, -0.63, 0.95), "h_sheet", "Change the bedsheet")
	var ky := HouseKit.keys(); ky.position = Vector3(-0.85, 1.45, Interior.SIZE[_room.kind].z / 2 - 0.03); ky.rotation.y = PI; _room.add_child(ky); _things["keys"] = ky
	var drip := CPUParticles3D.new(); drip.amount = 3; drip.lifetime = 0.32; drip.position = _kit.tap; drip.direction = Vector3.DOWN; drip.spread = 0; drip.initial_velocity_min = 0.2; drip.initial_velocity_max = 0.3; var sm := SphereMesh.new(); sm.radius = 0.009; sm.height = 0.024; sm.radial_segments = 6; sm.rings = 3; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.75, 0.90, 1.0); mt.roughness = 0.1; sm.material = mt; drip.mesh = sm; drip.emitting = false; _room.add_child(drip); _things["drip"] = drip
	var bn := HouseKit.bin(int(Rounds.book().trash)); bn.position = Vector3(0.95, 0, Interior.SIZE[_room.kind].z / 2 - 0.3); _room.add_child(bn); _things["bin"] = bn; _add(bn.position + Vector3(0, 0, -0.4), "h_bin", "Take the rubbish out")
	_add(_kit.by_tap + Vector3(0, 0, 0.35), "h_fix", ""); _rack(); _cover(); _tick()
func _add(p: Vector3, what: String, label: String, more = null) -> void: _room.spots.append([p, what, label, more, 0.0])
func _rack() -> void:
	var R: Node3D = _things.get("rack"); if R == null: return
	for c in R.get_children(): c.queue_free()
	R.add_child(HouseKit.rack(int(book().hung), int(book().hung) > 0 and clock() < float(book().dry_at)))
func _cover() -> void:
	if _things.has("cover"): _things.cover.queue_free()
	var B := book(); var q: Array = _kit.cover; var c: Color = HouseKit.SHEETS[int(B.sheet)][1]; var old := clampf((GameState.day - int(B.sheet_day)) / 10.0, 0.0, 1.0); c = c.lerp(Color(0.62, 0.58, 0.50), old * 0.45); var b := MeshBuilder.new(); var o := Vector3(_room.bed.x - 0.42, _room.bed.y - 0.63 + q[1], _room.bed.z + 0.28)
	b.box("linen", o, Vector3(q[0] + 0.012, q[2] + 0.012, 1.46), c, "fblrt", true); b.box("linen", o + Vector3(0, 0.012, -0.56), Vector3(q[0] + 0.016, q[2], 0.24), c.lightened(0.35), "fblrt"); for i in int(old * 9.0): b.box("linen", o + Vector3((i % 5 - 2) * 0.28, q[2] / 2 + 0.008, 0.1 * (i % 4) - 0.1), Vector3(0.20, 0.014, 0.03), c * 0.85, "fblrt")
	var m := HouseKit.node(b); _room.add_child(m); _things["cover"] = m

# --- light, air and windows ----------------------------------------------------------------------------------------
func _near_lamp() -> int:
	var best := 0; var bd := INF; var p: Vector3 = main.player.global_position - _room.position; for i in _room.lamps.size(): var q: Vector3 = _room.lamps[i].position; var d := Vector2(q.x - p.x, q.z - p.z).length() + (20.0 if _room.kind == "villa" and (q.y > 3.2) != (p.y > 2.4) and i > 0 else 0.0); if d < bd: bd = d; best = i
	return best
func lit(i: int) -> bool: return power() and not of(_room.f).dark.get(str(i), false)
func _tick() -> void:
	_garden()
	if not home(): return
	var S := of(_room.f); var n := 0; var near := _near_lamp()
	for i in _room.lamps.size(): var on := lit(i); _room.lamps[i].visible = on; _lids[i].visible = not on; n += int(on)
	var share := 0.55 * float(lit(near)) + 0.45 * n / maxf(1.0, _room.lamps.size()); var shut := 0.0; for q in _shades: shut += q[4]
	var day := (1.0 - World.night) * (1.0 - shut / maxf(1.0, _shades.size()) * 0.85); glow = clampf(maxf(0.13 + 0.87 * share, 0.13 + 0.55 * day), 0.0, 1.0)
	_room.fan_any = false
	for i in _room._fans.size():
		var v: float = float(S.fan.get(_kit.fans[i], 0)) if i < _kit.fans.size() else 1.0
		if not power() or fault("fan"): v = 0.0
		_room._fans[i].set_meta("v", v * 0.62); _room.fan_any = _room.fan_any or v > 0
	var led: Label3D = _things.led; led.visible = bool(S.ac) and power(); led.text = "%d°" % (24 if not fault("ac") else roundi(warm))
	_things.drip.emitting = fault("tap") and float(book().tank) > 0; _things.keys.visible = bool(book().key)
	for q in _room.spots: if q[1] == "h_fix": q[2] = "The tap drips" if fault("tap") else ""
	if not power() and _room.tvs.size() > 0 and _room.tvs[0].channel >= 0: _room.tvs[0].off(); if L.busy.has("tv"): L.busy.left = 0.0
	_ac_left = bool(S.ac); if mine():
		if feels() > 31.0 and _hot_said != GameState.day * 2: _hot_said = GameState.day * 2; GameState.toast.emit("It is %d degrees in here" % roundi(warm), "Fan, open window or air conditioner: the switches are on the wall.")
		if feels() > 31.0 and L.busy.is_empty() and main.player._emote == "" and main.player.pace() < 0.1 and randf() < 0.02: _gesture("wipe")
	if int(book().hung) > 0 and clock() >= float(book().dry_at) and not _things.get("dry", false): _things["dry"] = true; _rack()
func _gesture(g: String) -> void: main.player._emote = g; get_tree().create_timer(2.2, false).timeout.connect(func(): if main.player._emote == g: main.player._emote = "")
func _flicker(dt: float) -> void:
	if not fault("light"): return
	_flick -= dt; if _flick > 0: return
	_flick = randf_range(0.05, 1.4); var i := clampi(int(book().fault.get("n", 0)), 0, _room.lamps.size() - 1); if lit(i): _room.lamps[i].visible = not _room.lamps[i].visible; _lids[i].visible = not _room.lamps[i].visible
func _windows(dt: float) -> void:
	var S := of(_room.f); for i in _shades.size():
		var q: Array = _shades[i]; q[3] = move_toward(q[3], q[4], dt * 0.9); var o: bool = S.open.get(str(i), false); q[5] = move_toward(q[5], 1.0 if o else 0.0, dt * 1.4); var k := lerpf(0.24, 1.0, smoothstep(0, 1, q[3])); var blow: float = 0.05 * q[5] * sin(Time.get_ticks_msec() * 0.0017 + i)
		for s in 2: q[s].scale = Vector3(k * (1.0 + blow), 1, 1.0 + 6.0 * absf(blow)); q[s].rotation.x = blow * 1.2 * (-1 if s else 1)
		if q[2]: q[2].rotation.y = -float(q[2].get_meta("far")) * smoothstep(0, 1, q[5]); q[2].visible = q[5] > 0.01
func _switches(lamps: Array) -> void:
	var S := of(_room.f); var r: String = _kit.lamps[lamps[0]]; var on := lamps.any(func(i): return not S.dark.get(str(i), false)); var o := [["Light %s" % ("off" if on else "on"), func(): _light(lamps, not on)]]
	var fans: Array = lamps.map(func(i): return _kit.lamps[i]).filter(func(n): return n in _kit.fans); if fans.size() > 0: var v := int(S.fan.get(fans[0], 0)); o.append(["Fan: %s" % ["off, make it slow", "slow, make it faster", "medium, make it fast", "fast, switch it off"][v], func(): S.fan[fans[0]] = (v + 1) % 4; Sfx.play("click", -10, 0.9); _tick(); _switches(lamps)])
	if has_ac(): o.append(["Air conditioner %s" % ("off" if S.ac else "on"), func(): S.ac = not S.ac; Sfx.play("beep", -16, 1.6); _tick(); _switches(lamps)])
	o.append(["Everything off", func(): _all_off(S)]); o.append(["Done", L.close]); L.ask(r, ("%d degrees in here, %d outside.%s" % [roundi(warm), roundi(outside()), "" if power() else " There is no electricity."]), o)
func has_ac() -> bool: return _room.kind == "home" or has_up("ac")
func _light(lamps: Array, on: bool) -> void:
	var S := of(_room.f)
	for i in lamps:
		if on: S.dark.erase(str(i))
		else: S.dark[str(i)] = true
	Sfx.play("click", -8, 1.5 if on else 1.1); _tick()
func _all_off(S: Dictionary) -> void:
	for i in _kit.lamps.size(): S.dark[str(i)] = true
	S.fan.clear(); S.ac = false; Sfx.play("click", -8, 0.9); _tick()
func _window_menu(i: int) -> void:
	var S := of(_room.f); var k := str(i); var shut: bool = S.shut.get(k, false); var o := [["Open the curtains" if shut else "Close the curtains", func(): shade(i, not shut)]]
	if _shades[i][2]: var op: bool = S.open.get(k, false); o.append(["Shut the window" if op else "Open the window", func(): (S.open.erase(k) if op else S.open.set(k, true)); Sfx.play("lock", -14, 1.4); GameState.toast.emit("", "Fresh air comes in, and the noise of the street." if not op else "Quiet again."); _tick()])
	o.append(["All curtains %s" % ("open" if shut else "closed"), func(): for j in _shades.size(): shade(j, not shut)]); o.append(["Look out", func(): _view.look(_room.f, "What happens in front of the house", 2.6); L.ask("Window", ["You see the street in front of the house."].pick_random(), [["That is enough", L.close]])]); o.append(["Done", L.close]); L.ask("Window", "%d degrees outside, %s." % [roundi(outside()), "rain" if Weather.rain > 0.3 else ("dark" if World.night > 0.5 else "dry and bright")], o)
func shade(i: int, shut: bool) -> void:
	var S := of(_room.f); if shut: S.shut[str(i)] = true
	else: S.shut.erase(str(i))
	_shades[i][4] = 1.0 if shut else 0.0; Sfx.play("swing", -16, 0.7); _tick()

# --- everything you can use -------------------------------------------------------------------------------------------
## Life asks here first, for each spot of a room. true: it is done, nobody else has to look at it.
func use(q: Array) -> bool:
	if not home(): return false
	var own := mine(); match q[1]:
		"exit": if bell.size() > 0: _at_the_door(); return true
		"h_light": _switches(q[3]); return true
		"h_win": _window_menu(q[3]); return true
	if q[1].begins_with("h_") and not own: GameState.toast.emit("Not your house", "First rent or buy it."); return true
	if not own: return false
	match q[1]:
		"h_bin": main.rounds.take_out(); return true
		"h_iron": _iron(q); return true
		"h_rack": _drying(q); return true
		"h_sheet": _sheets(q); return true
		"h_fix": if fault("tap"): _mend_menu(q[0]); return true
		"h_guest": _guest_menu(q[3]); return true
		"house": page(); return true
		"sleep": _slept = true; return false
		"bath": return _need(45.0, "a bath")
		"wash": return _need(4.0, "washing")
		"toilet": return _need(8.0, "the toilet")
		"stove": return _need(3.0, "cooking")
		"mop": return _need(10.0, "cleaning")
		"tv": if not power(): GameState.toast.emit("No electricity", "The television stays black."); return true
		"micro": if not power(): GameState.toast.emit("No electricity", "The microwave stays cold."); return true
		"laundry": return _laundry()
	return false
func _need(n: float, what: String) -> bool:
	if float(book().tank) < n: GameState.toast.emit("No water for %s" % what, "The tank is empty. Order a tanker from the house book, by the door."); Sfx.play("fail", -12); return true
	use_water(n); return false

# --- washing, drying, ironing, sheets -------------------------------------------------------------------------------------
func _laundry() -> bool:
	var R: Dictionary = Living.book().ready; var B := book()
	if R.has("wash") and Living.clock() >= float(R.wash):
		R.erase("wash"); use_water(50.0); B.wet = maxi(2, main.living.dirty() * 2); B["wet_sheet"] = 0; main.player.rig.hold("load")
		L._do("sweep", 1.6, func(): main.player.rig.hold(""); GameState.toast.emit("Wet washing", "Hang it on the drying rack."), Vector3.INF, INF, "Taking the washing out"); return true
	if R.has("wash"): return false
	if int(B.wet) > 0: GameState.toast.emit("The basket is full", "First hang up the wet washing."); return true
	if main.living.dirty() == 0: return false
	if not power(): GameState.toast.emit("No electricity", "The machine does not turn."); return true
	if float(B.tank) < 50.0: GameState.toast.emit("Not enough water", "The machine needs 50 litres. Order a tanker from the house book, by the door."); return true
	return false
func dry_time() -> float:
	var h := 3.0; if mine() and of(_room.f).open.size() > 0 and Weather.rain < 0.3: h -= 1.0
	if warm > 30: h -= 0.5
	return h + 2.0 * Weather.rain
func _drying(q: Array) -> void:
	var B := book(); if int(B.wet) > 0:
		L._do("wipe", 4.0, func(): main.player.rig.hold(""); B.hung = int(B.wet); B.wet = 0; B.dry_at = clock() + dry_time(); _things["dry"] = false; _rack(); GameState.toast.emit("Hung up", "Dry in about %d hours. An open window helps, rain does not." % ceili(dry_time())), q[0], INF, "Hanging up the washing"); return
	if int(B.hung) == 0: GameState.toast.emit("Drying rack", "Empty. Wet washing from the machine goes here."); return
	if clock() < float(B.dry_at): GameState.toast.emit("Still wet", "About %d minutes more." % ceili((float(B.dry_at) - clock()) * 60)); return
	L._do("sweep", 2.6, func(): B.hung = 0; Living.book().clothes = {}; main.body.wash_clothes(); GameState.count("laundry"); _rack(); GameState.toast.emit("Clean clothes", "Dry, folded and in the wardrobe. The iron stands ready."), q[0], INF, "Folding")
func _iron(q: Array) -> void:
	if not power(): GameState.toast.emit("No electricity", "The iron stays cold."); return
	var o := []; for i in GameState.wardrobe: var n: String = Goods.OUTFITS[int(i)][0]; var crisp := ironed(int(i)); o.append([n + ("  (ironed)" if crisp else ""), _iron_it.bind(int(i), q)])
	o.sort_custom(func(a, b): return a[0].contains(Goods.OUTFITS[GameState.outfit][0]) and not b[0].contains(Goods.OUTFITS[GameState.outfit][0])); L._list("Ironing board", "Ironed clothes last two days. At work people notice, and pay a little better.", o)
func _iron_it(i: int, q: Array) -> void: L._do("wipe", 4.5, func(): book().iron[str(i)] = GameState.day + 1; book().kwh = float(book().kwh) + 0.3; GameState.count("iron"); GameState.toast.emit("Not one crease", "%s: sharp until tomorrow night." % Goods.OUTFITS[i][0]), q[0], INF, "Ironing")
static func ironed(i: int) -> bool: return int(book().iron.get(str(i), -1)) >= GameState.day
## Clean and ironed clothes: a tenth more at work.
static func smart() -> float: return 1.1 if GameState.more.has("house") and ironed(GameState.outfit) and Body.book().dirt < 0.3 else 1.0
func _sheets(q: Array) -> void:
	var o := []; for i in HouseKit.SHEETS.size(): o.append([HouseKit.SHEETS[i][0], func(): L._do("wipe", 4.0, func(): book().sheet = i; book().sheet_day = GameState.day; book()["wet_sheet"] = 1; _cover(); GameState.count("sheet"); GameState.toast.emit("A fresh bed", "The old sheet waits at the washing machine."), q[0], INF, "Making the bed")])
	var d := GameState.day - int(book().sheet_day); L._list("Bed", "The sheet is %s." % ("fresh" if d < 3 else ("%d days old" % d)), o)

# --- the bell and the door ------------------------------------------------------------------------------------------------------
func _ding() -> void: Sfx.play("beep", -7, 1.9); get_tree().create_timer(0.32, false).timeout.connect(func(): Sfx.play("beep", -8, 1.5))
func _figure(look: String, parent: Node, p: Vector3, yaw: float) -> Interior.Person:
	var q := Interior.Person.new(); var t := {"skin": Npc.SKINS[randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][randi() % Npc.LOOKS[look][k].size()]
	q.rig = CharacterRig.make(look, t); q.add_child(q.rig); q.yaw = yaw; q.rotation.y = yaw; q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; parent.add_child(q); q.position = p; return q
## Somebody rings. They really stand in front of the house, and wait.
func ring(who: String, look: String, kind: String, more := {}) -> void:
	if not mine() or bell.size() > 0: return
	var f: Dictionary = _room.f; bell = {"who": who, "look": look, "kind": kind, "t": 46.0, "more": more, "fig": _figure(look, main, Life.front(f, 1.1), float(f.yaw) + PI)}; bell.fig.act = "look"
	_ding(); log_("%s rang the bell" % who); GameState.toast.emit("The bell rings", "The camera shows %s." % who if has_up("cam") else "Somebody is at the door.")
	for q in _room.spots: if q[1] == "exit": q[2] = "Go to the door: the bell rings"
func _no_bell() -> void:
	if bell.size() > 0 and is_instance_valid(bell.fig): bell.fig.queue_free()
	bell = {}; if _room: for q in _room.spots: if q[1] == "exit": q[2] = "Go out"
func _gone_away() -> void:
	var b := bell; _no_bell(); if _view.on: _view.close(); L.close()
	GameState.toast.emit("Nobody rings any more", "Whoever it was has gone."); match b.kind:
		"friend", "festival": Phone.msg(b.who, "I was at your door. You did not open. Sleeping?"); Kin.warm(b.who, -0.02)
		"worker": Phone.msg(b.who, "I rang, nobody opened. Call me again."); book().erase("coming")
		"order": main.herald.not_opened()
		"sugar": Phone.msg(b.who, "I only wanted a cup of %s. Never mind, I drink it without." % NEEDS[b.more.k][0]); Kin.warm(b.who, -0.01)
func _at_the_door() -> void: L.ask("At the door", "The bell. Somebody waits outside." if not has_up("cam") else "The little screen shows %s." % bell.who, [["Open the door", open_door], ["Look through the peephole", _peep], ["Do not open", func(): L.close(); GameState.toast.emit("You keep quiet", "Slippers walk up and down outside.")], ["Go out by yourself", func(): _no_bell(); L.go_out()]])
func _peep() -> void: _view.look(_room.f, bell.who if has_up("cam") else "", 1.75); L.ask("Peephole", "%s stands there and looks at the door." % bell.who, [["Open the door", open_door], ["Do not open", func(): L.close(); GameState.toast.emit("You keep quiet", "They wait a little longer.")]])
func _say(who: String, t: String, o: Array) -> void: L.ask(who, t, o); Voice.say(t, absi(hash(who)) % 97, String(bell.get("look", "man")).begins_with("woman"), 1.0, true)
func open_door() -> void:
	if bell.is_empty(): L.close(); return
	_view.close(); Sfx.play("lock", -8, 1.2); bell.t = 60.0; var w: String = bell.who
	match bell.kind:
		"gas": main.rounds.handover(_say, _no_bell)
		"worker": var b := bell; _no_bell(); _come_in(b); _say(w, "Good day. Where does it hurt?", [["This way, please", L.close]])
		"seller":
			var s: Array = bell.more.s; var buys := func():
				if L.pay(s[4], w): Goods.give(s[3]); GameState.toast.emit(Goods.info(s[3]).n, "God bless this house, says %s." % w)
				_no_bell()
			_say(w, s[2], [["Give me some · ₹%d" % s[4], buys], ["Not today, thank you", _no_bell]])
		"parcel": _say(w, "Your neighbour is not at home. Can you keep this parcel until the evening?", [["Of course", func(): _no_bell(); book()["parcel"] = GameState.day; GameState.toast.emit("A parcel for next door", "They will come and thank you.")], ["Sorry, no", _no_bell]])
		"festival": _say(w, "%s! This is for you, open it later." % ("Happy " + main.fair.today() if main.fair.today() != "" else "A small thing for you"), [["Come in, come in!", _with_gift], ["Thank you! I am in a hurry", func(): _gift(); _no_bell()]])
		"order": _say(w, "%s for you. Sign here with your finger, any scribble will do." % ("One parcel" if int(bell.more.get("n", 1)) == 1 else "%d parcels" % int(bell.more.n)), [["Thank you!", func(): _no_bell(); main.herald.take(["bell"])], ["Leave it at the door", func(): _no_bell(); main.herald.not_opened()]])
		"sugar": _borrow_ask(w)
		"back": var b := bell; _say(w, "The %s from last time, and a little more for the waiting." % NEEDS[b.more.k][0], [["You are too good", func(): _no_bell(); _cup(str(b.more.k), 2); Goods.give("laddu"); GameState.toast.emit(Goods.info(str(b.more.k)).n, "And a box of laddu. Neighbours like this are gold."); Kin.warm(w, 0.02)], ["Come in, sit down", func(): _no_bell(); _cup(str(b.more.k), 2); Goods.give("laddu"); _come_in(b)]])
		"thanks": _say(w, "You kept my parcel! These are for you, still warm.", [["You are welcome", func(): Goods.give("laddu"); book().erase("parcel"); _no_bell(); GameState.toast.emit("A box of laddu", "It lies in your bag.")]])
		_: _say(w, HELLO[absi(hash(w) + GameState.day) % HELLO.size()], [["Come in, sit down", func(): var b := bell; _no_bell(); _come_in(b)], ["Let us talk here", func(): var t: String = CHAT[randi() % CHAT.size()]; _say(w, t, [["Ha! Good night then", func(): Kin.warm(w, 0.03); _no_bell()]])], ["I have no time now", func(): Kin.warm(w, -0.02); _no_bell()]])
func _gift() -> void:
	var id: String = ["sweets", "laddu", "marigold", "crackers"][absi(hash(bell.who + str(GameState.day))) % 4]; Goods.give(id); GameState.count("gift_got"); GameState.toast.emit("A gift: " + Goods.info(id).n, "From %s. It lies in your bag." % bell.who)
func _with_gift() -> void: _gift(); var b := bell; _no_bell(); _come_in(b)
## Through the door, along a free way, and down on the sofa. Workers go to what is broken.
func _come_in(b: Dictionary) -> void:
	L.close(); var p := _figure(b.look, _room, _room.enter + Vector3(0, -0.05, 0.3), PI); p.player = main.player; p.who = b.who; p.pace = 1.15; var way: Array = []; var seat := []
	if b.kind == "worker":
		way = _kit.way.get(b.more.get("room", ""), []).duplicate()
		if b.more.get("room", "") == _kit.tap_room and b.more.k == "tap": way.append(_kit.by_tap)
	else:
		for s in _kit.seats: if not guests.any(func(g): return g.seat.size() > 0 and g.seat[0] == s[0]): seat = s; break
		way = _kit.to_seat.duplicate(); if seat.is_empty(): way = [_kit.to_seat[0]]
		else: way.append(seat[0])
	guests.append({"p": p, "who": b.who, "kind": b.kind, "look": b.look, "way": way, "back": way.duplicate(), "seat": seat, "t": 110.0, "state": "in", "more": b.more})
func _people(dt: float) -> void:
	for g in guests.duplicate():
		var p: Interior.Person = g.p; if not is_instance_valid(p): guests.erase(g); continue
		if g.state in ["in", "out"]:
			if p.go != Vector3.INF: continue
			if g.way.size() > 0: p.go = g.way.pop_front(); continue
			if g.state == "out": Sfx.play("lock", -12); p.queue_free(); guests.erase(g); _room.spots = _room.spots.filter(func(s): return s[1] != "h_guest" or s[3] != g.who); continue
			if g.kind == "worker": g.state = "work"; g.t = 7.0; p.player = null; p.act = "kneel" if g.more.k == "tap" else "wipe"; p.rig.hold("rod"); p.yaw = PI / 2 if g.more.k == "tap" else p.rotation.y
			else:
				g.state = "here"; if g.seat.size() > 0: p.position = g.seat[0]; p.yaw = g.seat[1]; p.rotation.y = g.seat[1]; p.sit = 1.0
				_room.spots.append([p.position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, 0.95), "h_guest", "Talk to " + String(g.who).get_slice(",", 0), g.who, 0.0])
		else:
			g.t -= dt; if g.t <= 0:
				if g.state == "work": _mended(g)
				else: GameState.toast.emit(g.who, "I must go. Next time at my place!"); _see_off(g)
func _see_off(g: Dictionary) -> void:
	var p: Interior.Person = g.p; g.state = "out"; p.sit = 0.0; p.act = ""; p.rig.hold(""); p.rig.position.y = 0; var w: Array = g.back.duplicate(); w.reverse(); if w.size() > 0: w.pop_front()
	w.append(_room.enter + Vector3(0, -0.05, 0.4)); g.way = w; _room.spots = _room.spots.filter(func(s): return s[1] != "h_guest" or s[3] != g.who)
func _guest_menu(who: String) -> void:
	var G := guests.filter(func(g): return g.who == who); if G.is_empty(): return
	var g: Dictionary = G[0]; var o := []; if not g.get("fed", false): o.append(["Make tea for both", _tea.bind(g)])
	o.append(["What is new?", func(): g.t = maxf(g.t, 40.0); g.p.act = "talk"; Kin.warm(who, 0.02); _speak(g, CHAT[randi() % CHAT.size()], [["Ha ha!", _guest_menu.bind(who)]])]); o.append(["Watch TV together", func(): L.close(); g.t = maxf(g.t, 80.0); L._watch(false)]); o.append(["It is late, good night", func(): L.close(); _see_off(g)]); o.append(["Sit a little longer", L.close])
	_speak(g, "You have made it nice here." if not g.get("fed", false) else "This tea alone is worth the way.", o)
func _speak(g: Dictionary, t: String, o: Array) -> void: L.ask(g.who, t, o); Voice.say(t, absi(hash(g.who)) % 97, String(g.look).begins_with("woman"), 1.0, true)
func _tea(g: Dictionary) -> void:
	var good := Living.amount("teap") > 0 and Living.amount("milk") > 0; if good: Living.use_up("teap"); Living.use_up("milk")
	use_water(1.0); main.player.rig.hold("glass"); L._do("sweep", 3.0, func(): main.player.rig.hold(""); g["fed"] = true; g.p.rig.hold("glass"); g.p.act = "drink"; g.t = maxf(g.t, 60.0); Kin.warm(g.who, 0.08 if good else 0.03); GameState.count("tea_guest"); GameState.toast.emit("Tea for two" if good else "Black tea", "%s blows on it and smiles." % g.who if good else "There is no milk or tea powder in the house. Lemon and water, then."), Vector3.INF, INF, "Making tea")
## Who might come now, about once in one or two minutes at home.
func _process_bell(dt: float) -> void:
	_quiet -= dt; if _quiet > 0 or bell.size() > 0 or guests.size() > 1 or GameState.hour < 7.5 or GameState.hour > 22.5 or L.busy.size() > 0 or L.asking() or main.board.on or main.phone.on: return
	_quiet = randf_range(70, 160); someone()
func someone() -> void:
	var feast: String = main.fair.today(); var K: Array = Kin.MEET.filter(func(q): return q[0] != Kin.mate().get("n", "")); var q: Array = K[randi() % K.size()]
	var lent: Array = book().get("lent", []).filter(func(l): return int(l[2]) < GameState.day); var next: Array = NEXT_DOOR.pick_random()
	if book().has("parcel") and int(book().parcel) <= GameState.day and randf() < 0.6: ring(NEXT_DOOR[2][0], NEXT_DOOR[2][1], "thanks")
	elif lent.size() > 0 and randf() < 0.6: book().lent.erase(lent[0]); ring(str(lent[0][0]), _look_of(str(lent[0][0])), "back", {"k": lent[0][1]})
	elif feast != "" and randf() < 0.8:
		if randf() < 0.5: ring(next[0], next[1], "festival")
		else: ring(q[0], q[1], "festival")
	elif int(book().get("asked", -1)) != GameState.day and randf() < 0.3: book()["asked"] = GameState.day; borrow(next)
	else:
		var r := randf(); if r < 0.35: ring(q[0], q[1], "friend")
		elif r < 0.65: var n: Array = NEXT_DOOR.pick_random(); ring(n[0], n[1], "friend")
		elif r < 0.85: var s: Array = SELLERS.pick_random(); ring(s[0], s[1], "seller", {"s": s})
		else: ring("Delivery rider", "man_tee", "parcel")

# --- a cup of sugar -------------------------------------------------------------------------------------------------------------
const NEEDS := {"sugar": ["sugar", "The payasam is on the fire and the sugar box is empty."], "milk": ["milk", "Guests are sitting already, and the milk has turned."], "teap": ["tea powder", "No tea in the house. My husband has stopped talking."], "onion": ["onions", "I cut one onion and it was the last one. Now I cry twice."]}
## Not a whole packet: enough for n times of cooking.
static func _cup(k: String, n: int) -> void: GameState.bag[k] = Goods.count(k) + n
static func _look_of(who: String) -> String:
	for q in NEXT_DOOR: if q[0] == who: return q[1]
	return "woman_sari"
func borrow(q: Array, k := "") -> void: ring(q[0], q[1], "sugar", {"k": k if k != "" else NEEDS.keys().pick_random()})
func _borrow_ask(w: String) -> void:
	var k: String = bell.more.k; var o := []; if Living.amount(k) > 0: o.append(["Take it, no need to bring it back", _lend.bind(w, k, false)]); o.append(["Here, bring it back when you can", _lend.bind(w, k, true)])
	else: o.append(["I have none myself, sorry", func(): _no_bell(); GameState.toast.emit(w, "\"Then we both need a shop!\" You laugh together."); Kin.warm(w, 0.01)])
	o.append(["Come in first, sit down", func(): var b := bell; _no_bell(); _come_in(b)]); o.append(["Not now", func(): Kin.warm(w, -0.02); _no_bell()]); _say(w, "Sorry to disturb! Do you have a little %s? %s" % NEEDS[k], o)
func _lend(w: String, k: String, back: bool) -> void:
	if not Living.use_up(k): _no_bell(); return
	_no_bell(); Kin.warm(w, 0.05 if back else 0.09); Deeds.add(1); GameState.count("lent"); if back: var L_: Array = book().get("lent", []); L_.append([w, k, GameState.day]); book()["lent"] = L_.slice(-4)
	log_("%s borrowed %s" % [w, NEEDS[k][0]]); GameState.toast.emit("%s smiles" % w.get_slice(" from", 0), "The %s goes next door." % NEEDS[k][0])
## You ring next door yourself, once a day.
func ask_next_door(k: String) -> bool:
	if int(book().get("got_day", -1)) == GameState.day: GameState.toast.emit("Once a day is enough", "They have to cook too."); return false
	book()["got_day"] = GameState.day; var q: Array = NEXT_DOOR[(GameState.day * 3 + 1) % NEXT_DOOR.size()]
	if randf() < 0.1: GameState.toast.emit(q[0], "\"Ours is empty too! Come, we go to the shop together some day.\""); return false
	_cup(k, 2); GameState.count("borrowed"); GameState.toast.emit(q[0], "\"Take, take! And bring the box back, not like last time.\""); return true
func _next_door() -> void: L._list("Next door", "What do you need? They give once a day.", NEEDS.keys().map(func(k): return [Goods.info(k).n, func(): L.close(); ask_next_door(k)]))

# --- keys -------------------------------------------------------------------------------------------------------------------------
## In front of the own door. true: it does not open now.
func outside_door(f: Dictionary) -> bool:
	var B := book(); if B.key or has_up("smart") or not B.locked: Sfx.play("lock", -6, 1.1); return false
	var o := [["Call a locksmith · ₹300", func(): if L.pay(300, "Locksmith"): _new_key(f)]]; if B.spare: o.push_front(["Ring next door for the spare key", func(): GameState.toast.emit("The spare key", "\"Again?\" says Lakshmi, and laughs."); _new_key(f)])
	o.append(["Not now", L.close]); L.ask("Locked", "Your key is gone. You must have lost it when you were taken to hospital.", o); return true
func _new_key(f: Dictionary) -> void: book().key = true; book().locked = true; Sfx.play("lock", -4, 1.2); L.go_in(f)

# --- repairs -------------------------------------------------------------------------------------------------------------------------
func break_(k: String) -> void:
	var f := f_mine(); if k == "ac" and not has_up("ac") and f.get("rk", "") != "home" or k == "fan" and HouseKit.KIT.get(f.get("rk", "home"), HouseKit.KIT.home).fans.is_empty(): k = "tap"
	book().fault = {"k": k, "n": 0, "day": GameState.day}; GameState.toast.emit(FAULTS[k][0], "Mend it yourself or call the %s: house book, by the door." % FAULTS[k][1]); if home(): _tick()
func _mend_menu(at := Vector3.INF) -> void:
	var k: String = book().fault.get("k", ""); if k == "": return
	var q: Array = FAULTS[k]; L.ask(q[0], "What now?", [["Mend it yourself · ₹%d for parts" % q[3], _self.bind(k, at)], ["Call the %s · ₹%d" % [q[1], q[2]], call_worker], ["Later", L.close]])
func _self(k: String, at: Vector3) -> void:
	if not L.pay(FAULTS[k][3], "Parts"): return
	var end := func():
		main.player.rig.hold("")
		if randf() < 0.6 + 0.05 * mini(6, int(book().get("skill", 0))): book()["skill"] = int(book().get("skill", 0)) + 1; book().fault = {}; GameState.count("mended"); GameState.toast.emit("Mended", "With your own hands. You get better at it."); _tick()
		else: GameState.toast.emit("Not yet", "One screw is left over, and it is still broken. Try again or call somebody.")
	main.player.rig.hold("rod"); L._do("kneel" if k == "tap" else "wipe", 6.0, end, at if at != Vector3.INF else Vector3.INF, PI / 2 if k == "tap" else INF, "Mending")
func call_worker() -> void:
	var k: String = book().fault.get("k", ""); if k == "" or not mine(): GameState.toast.emit("Be at home first", "Somebody has to open the door."); return
	if _call_t > 0 or bell.get("kind", "") == "worker" or guests.any(func(g): return g.kind == "worker"): GameState.toast.emit("On the way", "The %s is coming." % FAULTS[k][1]); return
	_call_t = 14.0; GameState.toast.emit("Called", "The %s comes in a moment. Open when it rings." % FAULTS[k][1])
func _worker_rings() -> void:
	var k: String = book().fault.get("k", ""); if k == "" or not mine(): return
	if bell.size() > 0: _call_t = 5.0; return
	ring("Selvam, the " + FAULTS[k][1], "man_shirt", "worker", {"k": k, "room": _kit.tap_room if k == "tap" else (_kit.fans[0] if k == "fan" else _kit.lamps[0])})
func _mended(g: Dictionary) -> void:
	var q: Array = FAULTS[g.more.k]; book().fault = {}; GameState.count("worker"); _tick(); if L.pay(q[2], "The " + q[1]): GameState.toast.emit("Done, sir", "Like new. ₹%d, as we said." % q[2])
	else: book().owe = int(book().owe) + q[2]; GameState.toast.emit("Done", "You have no money now, so it goes on the next bill.")
	_see_off(g)

# --- the house book: all in one page ----------------------------------------------------------------------------------------------------
func page() -> void:
	var B := book(); var S := of(_room.f) if home() else {}; var rows := []; var k: String = B.fault.get("k", "")
	if k != "": rows.append({"n": FAULTS[k][0], "c": Style.VERM, "d": "Mend it yourself for ₹%d or call the %s for ₹%d" % [FAULTS[k][3], FAULTS[k][1], FAULTS[k][2]], "f": func(): main.board.close(); _mend_menu()})
	var bill := {"n": "Electricity and water bill", "p": "₹%d" % int(B.owe), "d": "This week so far: %.1f units and %d litres, about ₹%d.%s" % [float(B.kwh), int(B.litres), int(float(B.kwh) * UNIT + float(B.litres) * LITRE), "\nThe power is cut off until this is paid" if B.off else ""], "f": func(): pay_bill(); page()}; if int(B.owe) <= 0: bill["off"] = "Next bill on day %d" % (int(B.bill_day) + 8)
	rows.append(bill)
	var tank := {"n": "Water tank", "p": "₹350", "d": "%d of %d litres.%s\nA tanker fills it to the top" % [int(B.tank), int(full()), " No town water today." if dry_day(GameState.day) else ""], "f": func(): if L.pay(350, "Water tanker"): B.tank = full(); GameState.toast.emit("The tank is full", "The tanker needed five minutes and half the street."); page()}; if float(B.tank) > full() * 0.9: tank["off"] = "It is full"
	rows.append(tank)
	var G := Rounds.book(); var gas := {"n": "Gas cylinder", "p": "₹%d" % Rounds.GAS, "d": "%d %% left, about %d dishes" % [roundi(float(G.gas) * 100), int(float(G.gas) / Rounds.COOKS)], "f": func(): main.board.close(); main.rounds.order()}; if G.has("gas_at"): gas["off"] = "On its way"
	rows.append(gas)
	var rub := {"n": "Rubbish", "p": "Carry it out", "d": "%d bag%s. The vehicle with the tune comes between seven and eleven" % [int(G.trash), "" if int(G.trash) == 1 else "s"], "f": func(): main.board.close(); main.rounds.take_out()}; if int(G.trash) == 0: rub["off"] = "The bin is empty"
	rows.append(rub)
	rows.append({"n": "Front door", "d": "It locks when you go out" if B.locked else "It stays open when you go out. Thieves like that", "p": "Lock it" if not B.locked else "Leave open", "f": func(): B.locked = not B.locked; Sfx.play("lock", -8); page()})
	if not B.spare: rows.append({"n": "Spare key for next door", "p": "₹60", "d": "Lakshmi keeps it, in case you lose yours", "f": func(): if L.pay(60, "Spare key"): B.spare = true; page()})
	if mine(): rows.append({"n": "Borrow something next door", "d": "Sugar, milk, tea or onions, once a day", "p": "free", "f": func(): main.board.close(); _next_door()})
	if B.log.size() > 0: rows.append({"n": "Who was at the door", "d": "\n".join(B.log.slice(0, 4).map(func(q): return "Day %d, %02d:%02d  %s" % [int(q[0]) + 1, int(q[1]), int(fmod(q[1], 1) * 60), q[2]]))})
	rows.append({"n": "Colours, floor and furniture", "d": "Walls, tiles, sofa, upkeep", "c": Style.MARI, "f": main.dwell.change}); rows.append({"head": true, "n": "Make the house better"})
	for u in BETTER:
		var q := {"n": BETTER[u][0], "p": "₹" + Store.money(BETTER[u][1]), "d": BETTER[u][2], "f": buy.bind(u)}
		if has_up(u) or u == "ac" and home() and _room.kind == "home": q["off"] = "You have it"
		rows.append(q)
	main.board.open("House book", "%d degrees inside. %s" % [roundi(warm), "Everything works." if k == "" else FAULTS[k][0] + "."], rows)
func buy(u: String) -> void:
	if has_up(u) or not L.pay(BETTER[u][1], BETTER[u][0]): return
	book().up[u] = true; GameState.count("decor"); GameState.toast.emit(BETTER[u][0], "Fitted while you made tea."); if home(): main.board.close(); main.dwell.refresh()

# --- pots beside the front door ------------------------------------------------------------------------------------------------------------
class Pot extends Node3D:
	var house: House; var i := 0; var q: Dictionary
	func _ready() -> void: add_to_group("interactable")
	func prompt() -> String:
		if house.main.life.room: return ""
		if q.k == "": return "Plant something in this pot"
		return ("Pick: " if float(q.g) >= 1.0 else "Water: " if int(q.wet) < GameState.day else "Look at: ") + String(HouseKit.PLANTS[q.k][0]).to_lower()
	func interact(_p: Player) -> void: house.pot(self)
func _garden() -> void:
	var f := f_mine(); if f.is_empty() or L.room != null and not mine(): _no_pots(); return
	var near: bool = Vector2(f.p[0] - main.player.global_position.x, f.p[2] - main.player.global_position.z).length() < 90.0; if not near: _no_pots(); return
	var k := Dwell.key(f); if _pots and is_instance_valid(_pots) and _pots_for == k: return
	_no_pots(); _pots_for = k; _pots = Node3D.new(); main.add_child(_pots); var P: Dictionary = book().pots; if not P.has(k): P[k] = []
	while P[k].size() < 6: P[k].append({"k": "", "g": 0.0, "wet": -1, "day": 0})
	var side := Vector3(cos(f.yaw), 0, -sin(f.yaw)); var out := Vector3(sin(f.yaw), 0, cos(f.yaw))
	for i in 6:
		var p := Vector3(f.p[0], 0, f.p[2]) + side * (1.05 + 0.55 * (i / 2)) * (1 if i % 2 else -1) - out * 0.15; p.y = World.ground(Vector3(p.x, f.p[1] + 1.0, p.z)); if absf(p.y - f.p[1]) > 0.7 or World.P.on_road(p, 0.0): continue
		var n := Pot.new(); n.house = self; n.i = i; n.q = P[k][i]; n.position = p; _pots.add_child(n); _draw_pot(n)
func _no_pots() -> void:
	if _pots and is_instance_valid(_pots): _pots.queue_free()
	_pots = null; _pots_for = ""
func _draw_pot(n: Pot) -> void:
	for c in n.get_children(): c.queue_free()
	n.add_child(HouseKit.pot(n.q.k, float(n.q.g), int(n.q.wet) < GameState.day - 1 and n.q.k != ""))
func _grow(q: Dictionary) -> void:
	if int(q.wet) >= GameState.day - 1 or Weather.rain > 0.4: q.g = minf(1.0, float(q.g) + 1.0 / HouseKit.PLANTS[q.k][1])
	elif int(q.wet) < GameState.day - 4: q.k = ""; q.g = 0.0
func pot(n: Pot) -> void:
	var q := n.q; if q.k == "":
		L._list("Empty pot", "What shall grow here? Seeds cost ₹15.", HouseKit.PLANTS.keys().map(func(k): return ["%s, %d days" % [HouseKit.PLANTS[k][0], HouseKit.PLANTS[k][1]], func(): if L.pay(15, "Seeds"): L._do("kneel", 3.0, func(): q.k = k; q.g = 0.0; q.wet = GameState.day; q.day = GameState.day; _draw_pot(n); GameState.count("plant"); GameState.toast.emit("Planted", "Water it every day."), Vector3.INF, INF, "Planting")])); return
	if float(q.g) >= 1.0: L._do("kneel", 2.4, func(): Goods.give(HouseKit.PLANTS[q.k][2]); q.g = 0.45; _draw_pot(n); GameState.count("harvest"); GameState.toast.emit(HouseKit.PLANTS[q.k][0], HouseKit.PLANTS[q.k][4] + ". In your bag."), Vector3.INF, INF, "Picking"); return
	if int(q.wet) >= GameState.day: GameState.toast.emit(HouseKit.PLANTS[q.k][0], "Wet earth, and %d%% grown." % int(float(q.g) * 100)); return
	if float(book().tank) < 3: GameState.toast.emit("No water", "The tank is empty."); return
	use_water(3.0); L._do("spray", 2.2, func(): q.wet = GameState.day; _draw_pot(n); GameState.toast.emit("Watered", "%d%% grown." % int(float(q.g) * 100)), Vector3.INF, INF, "Watering")

# --- the picture of the door camera ------------------------------------------------------------------------------------------------------------
class DoorView extends CanvasLayer:
	var house: House; var on := false; var _vp := SubViewport.new(); var _cam := Camera3D.new(); var _pic := TextureRect.new(); var _cap := Style.label("", 17, Style.CREAM, false, 700); var _box := PanelContainer.new(); var _t := 0.0
	func _ready() -> void:
		layer = 3; _vp.size = Vector2i(400, 250); _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_vp); _vp.add_child(_cam); _cam.fov = 92; _cam.far = 70; _cam.near = 0.05; var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.62, 0.72, 0.82); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.95, 0.96, 1.0); e.ambient_light_energy = 0.95; _cam.environment = e
		_box.add_theme_stylebox_override("panel", Style.box(Color(0.03, 0.03, 0.04, 0.95), 14, 10, Color(0.55, 0.42, 0.25), 3)); add_child(_box); _box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); _box.offset_left = -470; _box.offset_right = -40; _box.offset_top = -190; _box.offset_bottom = 110; var v := VBoxContainer.new(); _box.add_child(v); _pic.texture = _vp.get_texture(); _pic.custom_minimum_size = Vector2(400, 250); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; v.add_child(_pic); v.add_child(_cap); _box.hide()
	func aim(f: Dictionary, h: float) -> void:
		var d := Life.front(f, 0.35); var n := World.night; _cam.environment.ambient_light_energy = lerpf(0.95, 0.35, n); _cam.environment.background_color = Color(0.62, 0.72, 0.82).lerp(Color(0.05, 0.06, 0.12), n); _cam.global_transform = Transform3D(Basis(Vector3.UP, float(f.yaw) + PI) * Basis(Vector3.RIGHT, -0.20), Vector3(d.x, d.y + h, d.z))
	func look(f: Dictionary, cap: String, h: float) -> void: on = true; aim(f, h); _cap.text = cap; _box.show(); _t = 0.0
	func close() -> void: on = false; _box.hide()
	func shot(f: Dictionary) -> Texture2D: aim(f, 1.9); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; return _vp.get_texture()
	func _process(dt: float) -> void:
		if not on: return
		if not house.L.asking(): close(); return
		_t -= dt; if _t <= 0: _t = 0.12; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
