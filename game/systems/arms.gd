class_name Arms extends Node3D
## Guns, sticks and armour. A gun has to be bought and loaded; sound carries, and people remember who fired.
const GUNS := {
	"pistol": {"dmg": 36.0, "gap": 0.30, "mag": 12, "ammo": "ammo_9", "spread": 0.010, "reach": 80.0, "rays": 1, "auto": false, "two": false, "snd": "shot", "kick": 0.014},
	"revolver": {"dmg": 55.0, "gap": 0.55, "mag": 6, "ammo": "ammo_9", "spread": 0.008, "reach": 85.0, "rays": 1, "auto": false, "two": false, "snd": "shot", "kick": 0.026},
	"smg": {"dmg": 19.0, "gap": 0.09, "mag": 30, "ammo": "ammo_9", "spread": 0.024, "reach": 70.0, "rays": 1, "auto": true, "two": true, "snd": "shot", "kick": 0.007},
	"shotgun": {"dmg": 15.0, "gap": 0.95, "mag": 5, "ammo": "ammo_12", "spread": 0.055, "reach": 32.0, "rays": 8, "auto": false, "two": true, "snd": "shot_big", "kick": 0.05},
	"rifle": {"dmg": 70.0, "gap": 1.1, "mag": 5, "ammo": "ammo_303", "spread": 0.003, "reach": 220.0, "rays": 1, "auto": false, "two": true, "snd": "shot_big", "kick": 0.035},
	"sniper": {"dmg": 120.0, "gap": 1.9, "mag": 4, "ammo": "ammo_sn", "spread": 0.0008, "reach": 420.0, "rays": 1, "auto": false, "two": true, "snd": "shot_big", "kick": 0.05, "zoom": 22.0},
	"country": {"dmg": 30.0, "gap": 1.3, "mag": 1, "ammo": "ammo_12", "spread": 0.03, "reach": 40.0, "rays": 1, "auto": false, "two": false, "snd": "shot_big", "kick": 0.03}}
const CLUBS := {"lathi": 1.6, "bat": 1.8, "rod": 1.9, "golf": 1.7, "chair": 2.2}
var main: Node
var player: Player
var id := ""                       # what is in the hand
var aiming := false
var reload := 0.0
var _cd := 0.0
var _show := 0.0                   # keeps the gun up for a moment after a shot
var _loud := 0.0
var _seen := 0.0
var shots := 0
var _hud := Control.new()
var _flash := OmniLight3D.new()
var _hitmark := 0.0

func _ready() -> void:
	var L := CanvasLayer.new(); L.layer = 1; add_child(L); L.add_child(_hud); _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud.draw.connect(_draw_hud)
	_flash.omni_range = 9; _flash.light_color = Color(1, 0.8, 0.45); _flash.light_energy = 0; add_child(_flash)
static func book() -> Dictionary:      # loaded rounds and armour, saved with the game
	if not GameState.more.has("arms"): GameState.more["arms"] = {"mag": {}, "armour": 0.0, "id": ""}
	return GameState.more.arms
func drawn() -> bool: return GUNS.has(id)
func club() -> float: return CLUBS.get(id, 1.0) * (1.25 if Goods.worn("gloves") else 1.0)
func mag() -> int: return int(book().mag.get(id, 0))
func can_use() -> bool: return player.vehicle == null and not player.air and player._swim < 0.5 and not main.life.room and not main.race.active() and main.life.busy.is_empty()
## Takes something in the hand, or puts it away with "".
func take(what: String) -> void:
	if what != "" and Goods.count(what) <= 0: what = ""
	id = what; book()["id"] = id; reload = 0; aiming = false; player.rig.hold(id); Sfx.play("click", -8, 0.7)
	if id == "": player._stance = 0
## A plastic chair does not last: after four hits it is only pieces.
func used() -> void:
	if id != "chair": return
	var B := book(); B["chair"] = int(B.get("chair", 0)) + 1; if B.chair < 4: return
	B["chair"] = 0; Goods.take("chair"); take(""); Sfx.play("hit", 0, 0.5); GameState.toast.emit("The chair is gone", "Only the legs are left in your hand.")
func list() -> Array: return (GUNS.keys() + CLUBS.keys()).filter(func(k): return Goods.count(k) > 0)
func next() -> void:
	var l := [""] + list(); take(l[(l.find(id) + 1) % l.size()])
	if l.size() == 1: GameState.toast.emit("Nothing to draw", "Sticks and licensed guns are sold in sports shops.")
func pose() -> String:
	if not drawn(): return ""
	return ("aim2" if GUNS[id].two else "aim") if aiming or _show > 0 else ("ready" if reload <= 0 else "reload")
func absorb(n: float) -> float:
	if shield and from_front: n *= 0.25; Sfx.play("hit", -8, 0.6)
	var B := book(); var a: float = B.armour; if a <= 0: return n
	var took := minf(n * 0.65, a); B.armour = maxf(0, a - n * 0.8); if B.armour <= 0: GameState.toast.emit("Armour broken", "The vest is finished. Buy another one.")
	return n - took
# --- care, parts, shield, locker ----------------------------------------------------------------
var shield := false
var from_front := true
const PARTS := ["part_sight", "part_mag", "part_grip"]
func has_part(p: String) -> bool: return p in book().get("parts", {}).get(id, [])
func size_() -> int: return int(GUNS[id].mag * (1.5 if has_part("part_mag") and int(GUNS[id].mag) > 1 else 1.0))
func grime() -> float: return float(book().get("grime", {}).get(id, 0.0))
func soil() -> void: var B := book(); var g: Dictionary = B.get("grime", {}); g[id] = minf(1.0, float(g.get(id, 0.0)) + 0.008); B["grime"] = g
func _zoom(on: bool) -> void: player.cam.scope = GUNS[id].zoom if on and drawn() and GUNS[id].has("zoom") else 0.0
## Shield, cleaning kit and parts out of the bag. Says what happened.
func gear(what: String) -> String:
	if Goods.count(what) <= 0: return ""
	if what == "shield":
		shield = not shield; if shield: take("")
		player.rig.hold("shield" if shield else ""); return "Raised. It covers the front only." if shield else "On your back."
	if not drawn(): return "Take the gun in your hand first."
	var B := book()
	if what == "cleankit":
		if grime() < 0.05: return "It is clean."
		Goods.take(what); B.grime[id] = 0.0; Sfx.play("reload", -8); return "Clean and oiled. It shoots straight again."
	var Q: Dictionary = B.get("parts", {}); var l: Array = Q.get(id, []); if what in l: return "This gun has one already."
	Goods.take(what); l.append(what); Q[id] = l; B["parts"] = Q; Sfx.play("reload", -6, 0.8); return "%s is fitted to the %s." % [Goods.info(what).n, str(Goods.info(id).n).to_lower()]
## The steel cupboard at home: what lies in it, the police do not take from your pockets.
func locker() -> void:
	var L: Life = main.life; var B := book(); var K: Dictionary = B.get("locker", {}); B["locker"] = K; var o := []
	for i in GameState.bag.keys(): if Goods.info(i).get("slot", "") in ["weapon", "ammo", "gear"]: o.append(["Put in: %s x%d" % [Goods.info(i).n, Goods.count(i)], _lock_in.bind(i)])
	for i in K.keys(): o.append(["Take: %s x%d" % [Goods.info(i).n, int(K[i])], _lock_out.bind(i)])
	o.append(["Close", L.close]); L._list("Steel cupboard", "Everything counted, everything locked.", o)
func _lock_in(i: String) -> void:
	if id == i: take("")
	book().locker[i] = int(book().locker.get(i, 0)) + Goods.count(i); GameState.bag.erase(i); locker()
func _lock_out(i: String) -> void: GameState.bag[i] = Goods.count(i) + int(book().locker[i]); book().locker.erase(i); locker()
func start_reload() -> void:
	if not drawn() or reload > 0: return
	var G: Dictionary = GUNS[id]; if mag() >= size_(): return
	if Goods.count(G.ammo) <= 0: GameState.toast.emit("No ammunition", "%s: buy more at a licensed counter." % Goods.info(G.ammo).n); Sfx.play("click", -6, 0.5); return
	reload = 1.5 if not G.two else 2.0; Sfx.play("reload", -6)
func _loaded() -> void:
	var G: Dictionary = GUNS[id]; var n := mini(size_() - mag(), Goods.count(G.ammo)); Goods.take(G.ammo, n); book().mag[id] = mag() + n
func _process(dt: float) -> void:
	_hud.visible = main.state == main.PLAY and drawn() and can_use(); if _hud.visible: _hud.queue_redraw()
	_flash.light_energy = move_toward(_flash.light_energy, 0, dt * 60); _hitmark -= dt
func _physics_process(dt: float) -> void:
	_cd -= dt; _show -= dt; _loud -= dt; _seen -= dt
	if main.state != main.PLAY or not World.P: return
	if GameInput.just("weapon") and can_use(): next()
	if id != "" and Goods.count(id) <= 0: take("")
	if shield and (id != "" or Goods.count("shield") <= 0): shield = false
	if shield and can_use() and player._emote == "" and player.rig._held_n != "shield": player.rig.hold("shield")
	if not can_use(): if aiming: aiming = false; _zoom(false); player.cam.side = 0.42; player.cam._want = 3.4
	if id == "" or not can_use(): return
	if player._emote == "" and not player.rig.rag and player.rig._held_n != id: player.rig.hold(id)
	if not drawn() or main.partner or main.bag.on or player.rig.rag: aiming = false; return
	var G: Dictionary = GUNS[id]; var was := aiming; aiming = GameInput.held("aim") and reload <= 0
	if aiming != was: _zoom(aiming); player.cam._want = 1.9 if aiming else 3.4; player.cam.side = 0.55 if aiming else 0.42
	player.rig.aim = player.cam.pitch
	if aiming or _show > 0: player._stance = maxf(player._stance, 0.2)
	if reload > 0: reload -= dt; if reload <= 0: _loaded()
	if GameInput.just("dodge_right"): start_reload()
	if _seen <= 0:      # an officer who sees a gun in the hand without a licence
		_seen = 2.0; if Goods.count("licence") == 0 and main.traffic.law.stars() == 0: for o in main.traffic.people: if o.brain.job == "police" and o.global_position.distance_to(player.global_position) < 18 and o.state != "down": main.traffic.crime("arms", player, player.global_position); break
	var pull := not Colony.hands and (GameInput.held("punch") if G.auto else GameInput.just("punch"))
	if pull and _cd <= 0 and reload <= 0 and not main.store.on and not main.phone.on: fire()
func fire() -> bool:
	var G: Dictionary = GUNS[id]
	if mag() <= 0: Sfx.play("click", -4, 0.5); start_reload(); _cd = 0.3; return false
	book().mag[id] = mag() - 1; _cd = G.gap; _show = 0.7; shots += 1; player._stance = 0.8; player.heading = lerp_angle(player.heading, player.cam.yaw + PI, 0.8)
	var c := player.cam.cam.global_transform; var o := c.origin; var f := -c.basis.z; var skip := maxf(0.0, (player.global_position + Vector3.UP * 1.4 - o).dot(f)) + 0.35; var from := muzzle(player.rig)
	var spread: float = G.spread * (1.0 if aiming else 2.6) * (1.0 + player.pace() * 0.25) * (0.6 if has_part("part_sight") else 1.0) * (1.0 + 1.4 * grime()); soil()
	for i in G.rays:
		var d := (f + c.basis.x * randfn(0, spread) + c.basis.y * randfn(0, spread)).normalized(); var r := ray(o + f * skip, d, G.reach); var hit: Vector3 = r.get("position", o + d * G.reach)
		if r.is_empty() or not r.collider is Npc: var n := _assist(o + f * skip, d, G.reach); if n: r = {"collider": n, "position": n.global_position + Vector3.UP * 1.2}; hit = r.position
		var beast: Pets.Beast = main.pets.in_line(o + f * skip, d, (o + f * skip).distance_to(hit)) if r.is_empty() or not r.collider is Npc else null
		if beast: hit = beast.global_position + Vector3.UP * minf(beast.rig.k.look * 0.7, 1.7); tracer(from, hit); _hitmark = 0.2; puff(hit, Color(0.55, 0.12, 0.10), 0.22); beast.hurt(player, G.dmg); continue
		tracer(from, hit); if not r.is_empty(): _hit(r, d, G.dmg * (1.0 if hit.distance_to(from) < G.reach * 0.5 else 0.7))
	flash(from); Sfx.play(G.snd, -3, randf_range(0.94, 1.06)); player.cam.pitch = minf(0.5, player.cam.pitch + G.kick * (0.55 if has_part("part_grip") else 1.0)); GameState.count("shot"); main.pets.noise(player.global_position)
	main.traffic.event("shot", player.global_position, player); if _loud <= 0: _loud = 3.0; main.traffic.crime("shots", player, player.global_position)
	return true
static func ray(o: Vector3, d: Vector3, L: float, mask := 29) -> Dictionary: return Life.current.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * L, mask))
## A shot that passes a hand's width beside somebody still counts: thumbs and touchpads are not rifles.
func _assist(o: Vector3, d: Vector3, L: float) -> Npc:
	var best: Npc = null; var ba := 0.045 if aiming else 0.03
	for n in main.traffic.people:
		if n.dead or n.state == "down": continue
		var q: Vector3 = n.global_position + Vector3.UP * 1.1 - o; if q.length() > L or q.length() < 0.5: continue
		var a := q.normalized().angle_to(d); if a < ba + 0.25 / q.length() * 0.5 and ray(o, q.normalized(), q.length() - 0.4, 17).is_empty(): best = n; ba = a
	return best
func _hit(r: Dictionary, d: Vector3, dmg: float) -> void:
	var c: Object = r.collider
	if c is Npc: _hitmark = 0.2; puff(r.position, Color(0.55, 0.12, 0.10), 0.25); c.on_shot(player, dmg * (1.6 if r.position.y - c.global_position.y > 1.45 else 1.0), d); return
	puff(r.position, Color(0.75, 0.70, 0.62), 0.5)
	if c.has_method("on_shot"): _hitmark = 0.2; c.on_shot(player, dmg, d)
	elif c is TrafficCar: c.bumped(player, 1.0); main.traffic.crime("assault", player, c.global_position)
	elif c is Vehicle: main.garage.dent(c, dmg * 0.25)
	elif c.get_parent() is Pets.Beast: c.get_parent().hurt(player, dmg)
func npc_fire(n: Npc, at: Node3D, chance: float, dmg: float) -> void:
	var from := muzzle(n.rig); var to := at.global_position + Vector3.UP * 1.2; var ok := randf() < chance; if not ok: to += Vector3(randf_range(-1.2, 1.2), randf_range(-0.6, 0.9), randf_range(-1.2, 1.2))
	n._show_aim(); flash(from); tracer(from, to + (to - from).normalized() * (0.0 if ok else 14.0)); Sfx.at("shot", from, 4, randf_range(0.92, 1.04)); if not ok: return
	if at is Player: at._hurt = minf(at._hurt, 4.0); at.damage(dmg * (0.5 if at.vehicle else 1.0))
	elif at is Npc: at.on_shot(n, dmg * 3, (to - from).normalized())
static func muzzle(rig: CharacterRig) -> Vector3: return rig.skel.global_transform * rig.skel.get_bone_global_pose(rig.skel.find_bone("hand_R")).origin + rig.global_basis.z * 0.35
func flash(p: Vector3) -> void: _flash.global_position = p; _flash.light_energy = 4.0; puff(p, Color(1.0, 0.75, 0.35), 0.22)
func tracer(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 1.5: return
	var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(0.012, 0.012, a.distance_to(b)); m.mesh = x; m.material_override = _tm(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = (a + b) / 2; if absf((b - a).normalized().y) < 0.99: m.look_at(b)
	get_tree().create_timer(0.05).timeout.connect(m.queue_free)
static var _tmat: StandardMaterial3D
static func _tm() -> StandardMaterial3D:
	if not _tmat: _tmat = StandardMaterial3D.new(); _tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _tmat.albedo_color = Color(1, 0.85, 0.5, 0.6); _tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _tmat
func puff(p: Vector3, c: Color, size := 0.4) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * size; m.mesh = q; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(c, 0.75); s.albedo_texture = _dot(); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p
	var t := m.create_tween(); t.set_parallel(); t.tween_property(m, "scale", Vector3.ONE * 2.0, 0.35); t.tween_property(s, "albedo_color:a", 0.0, 0.35); t.chain().tween_callback(m.queue_free)
static var _dt: GradientTexture2D
static func _dot() -> Texture2D:
	if not _dt: var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); _dt = GradientTexture2D.new(); _dt.gradient = g; _dt.fill = GradientTexture2D.FILL_RADIAL; _dt.fill_from = Vector2(0.5, 0.5); _dt.fill_to = Vector2(0.5, 0.0); _dt.width = 32; _dt.height = 32
	return _dt
func _draw_hud() -> void:
	if not GUNS.has(id): return
	var c := _hud.size / 2; var G: Dictionary = GUNS[id]; var g := 5.0 + 140.0 * float(G.spread) * (1.0 if aiming else 2.2) + player.pace() * 1.5; var col := Style.CREAM if _hitmark <= 0 else Style.VERM
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: _hud.draw_line(c + d * g, c + d * (g + 9), Color(0, 0, 0, 0.6), 4.0); _hud.draw_line(c + d * g, c + d * (g + 9), col, 2.0)
	_hud.draw_circle(c, 1.6, col); var t := "%s   %s / %d" % [Goods.info(id).n, "loading" if reload > 0 else str(mag()), Goods.count(G.ammo)]; var a: float = book().armour; if a > 0: t += "    vest %d%%" % a
	if grime() > 0.35: t += "    dirty"
	var F := Style.font(false, 700); var w := F.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x; var p := Vector2(_hud.size.x - w - 26, _hud.size.y - 98); _hud.draw_string_outline(F, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Style.INK); _hud.draw_string(F, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Style.MARI)
## Shapes for the hand: barrel along -Z, +Y is up when the arm points forward.
static func shape(b: MeshBuilder, n: String) -> void:
	var K := Color(0.07, 0.07, 0.08); var W := Color(0.36, 0.20, 0.10); var S := Color(0.45, 0.46, 0.48)
	match n:
		"pistol": b.box("metal", Vector3(0, 0.045, -0.075), Vector3(0.028, 0.036, 0.19), K); b.box("flat", Vector3(0, -0.005, -0.005), Vector3(0.027, 0.105, 0.045), K.lightened(0.06)); b.box("metal", Vector3(0, 0.018, -0.055), Vector3(0.008, 0.022, 0.05), K)
		"revolver": b.box("metal", Vector3(0, 0.055, -0.12), Vector3(0.018, 0.020, 0.17), S); b.lathe("metal", Vector3(0, 0.025, -0.03), [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.045), Vector2(0, 0.045)], 8, S); b.box("flat", Vector3(0, -0.005, 0.02), Vector3(0.027, 0.095, 0.042), W)
		"country": b.box("metal", Vector3(0, 0.05, -0.13), Vector3(0.026, 0.026, 0.24), S.darkened(0.4)); b.box("flat", Vector3(0, 0.0, 0.01), Vector3(0.032, 0.09, 0.05), W)
		"smg": b.box("metal", Vector3(0, 0.05, -0.12), Vector3(0.045, 0.065, 0.34), K); b.box("metal", Vector3(0, 0.055, -0.34), Vector3(0.018, 0.018, 0.12), K); b.box("flat", Vector3(0, -0.10, -0.10), Vector3(0.026, 0.22, 0.036), K); b.box("flat", Vector3(0, -0.005, 0.0), Vector3(0.030, 0.10, 0.045), K); b.box("metal", Vector3(0, 0.05, 0.13), Vector3(0.02, 0.03, 0.18), K)
		"shield": b.box("gloss", Vector3(0, 0.0, -0.10), Vector3(0.52, 0.95, 0.025), Color(0.08, 0.10, 0.14)); b.box("carglass", Vector3(0, 0.26, -0.115), Vector3(0.34, 0.20, 0.01), Color(0.5, 0.6, 0.7)); b.box("signpaint", Vector3(0, -0.08, -0.116), Vector3(0.36, 0.09, 0.004), Color(0.85, 0.85, 0.80))
		"shotgun", "rifle", "sniper":
			var L := {"shotgun": 0.62, "rifle": 0.78, "sniper": 1.0}[n] as float; b.box("metal", Vector3(0, 0.06, -0.10 - L / 2), Vector3(0.022, 0.026, L), K); b.box("flat", Vector3(0, 0.035, -0.32), Vector3(0.036, 0.036, 0.34), W); b.box("metal", Vector3(0, 0.05, -0.04), Vector3(0.036, 0.056, 0.22), K); b.box("flat", Vector3(0, 0.005, 0.20), Vector3(0.034, 0.09, 0.30), W); if n == "sniper": b.lathe("metal", Vector3(0, 0.105, -0.12), [Vector2(0.0, 0), Vector2(0.024, 0), Vector2(0.024, 0.02), Vector2(0, 0.02)], 10, K); b.box("metal", Vector3(0, 0.12, -0.08), Vector3(0.036, 0.036, 0.30), K); b.box("metal", Vector3(0.05, 0.0, -0.62), Vector3(0.012, 0.16, 0.012), S); b.box("metal", Vector3(-0.05, 0.0, -0.62), Vector3(0.012, 0.16, 0.012), S)
			if n == "rifle": b.box("metal", Vector3(0, 0.115, -0.05), Vector3(0.030, 0.030, 0.20), K)
		"bat": b.box("flat", Vector3(0, 0.12, 0), Vector3(0.030, 0.30, 0.030), Color(0.75, 0.10, 0.08)); b.box("flat", Vector3(0, 0.52, 0), Vector3(0.105, 0.54, 0.045), Color(0.82, 0.66, 0.42))
		"golf": b.lathe("metal", Vector3(0, -0.10, 0), [Vector2(0.013, 0), Vector2(0.014, 0.28), Vector2(0.007, 0.30), Vector2(0.006, 0.98)], 7, S); b.lathe("flat", Vector3(0, -0.11, 0), [Vector2(0.015, 0), Vector2(0.014, 0.26)], 7, K); b.box("metal", Vector3(0, 0.90, -0.045), Vector3(0.030, 0.055, 0.115), S.lightened(0.2), "fblrtd", true)
		"chair":
			var c := Color(0.70, 0.10, 0.08); b.xf = Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 0.30, -0.10)); b.box("gloss", Vector3(0, 0, 0), Vector3(0.42, 0.03, 0.42), c, "fblrtd"); for x in [-0.19, 0.19]: for z in [-0.18, 0.18]: b.box("gloss", Vector3(x, 0.21, z), Vector3(0.035, 0.42, 0.035), c, "fblrtd")
			for k in 4: b.box("gloss", Vector3(0, -0.10 - k * 0.10, 0.20), Vector3(0.42, 0.055, 0.025), c, "fblrtd")
			for x in [-0.20, 0.20]: b.box("gloss", Vector3(x, -0.22, 0.20), Vector3(0.03, 0.44, 0.035), c, "fblrtd")
			b.xf = Transform3D()
		"rod": b.box("metal", Vector3(0, 0.22, 0), Vector3(0.022, 0.75, 0.022), S.darkened(0.3))
		"book": b.box("flat", Vector3(0, 0.05, 0), Vector3(0.18, 0.24, 0.03), Color(0.15, 0.30, 0.50))
		"bottle": b.lathe("glass", Vector3(0, -0.08, 0), [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.13), Vector2(0.012, 0.17), Vector2(0.012, 0.20), Vector2(0, 0.20)], 10, Color(0.6, 0.8, 0.9))
		"food": b.lathe("gloss", Vector3(0, -0.02, 0), [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.115, 0.02), Vector2(0, 0.02)], 14, Color(0.18, 0.44, 0.13)); b.lathe("cloth", Vector3(0, 0.0, 0), [Vector2(0.07, 0), Vector2(0.05, 0.035), Vector2(0, 0.045)], 10, Color(0.95, 0.88, 0.70))
		"rodline": b.box("flat", Vector3(0, 0.55, 0), Vector3(0.018, 1.35, 0.018), Color(0.50, 0.34, 0.16)); b.box("wire", Vector3(0, 0.2, -0.03), Vector3(0.05, 0.05, 0.03), K)
		"brush": b.box("gloss", Vector3(0, 0.04, 0), Vector3(0.012, 0.17, 0.010), Color(0.20, 0.55, 0.85)); b.box("cloth", Vector3(0, 0.115, 0.012), Vector3(0.012, 0.03, 0.014), Color.WHITE)
		"mic": b.lathe("metal", Vector3(0, 0.0, 0), [Vector2(0, 0), Vector2(0.014, 0), Vector2(0.018, 0.12), Vector2(0.028, 0.14), Vector2(0.026, 0.18), Vector2(0, 0.19)], 10, K)
		"extinguisher": b.lathe("gloss", Vector3(0, -0.3, 0), [Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.34), Vector2(0.02, 0.40), Vector2(0, 0.40)], 12, Color(0.75, 0.05, 0.04))
		"dumbbell":
			b.box("metal", Vector3(0, 0, 0), Vector3(0.03, 0.26, 0.03), S); for s in [-1, 1]: b.lathe("metal", Vector3(0, s * 0.12 - 0.03, 0), [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.06), Vector2(0, 0.06)], 10, K)
