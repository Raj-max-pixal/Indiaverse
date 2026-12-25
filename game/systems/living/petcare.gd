class_name PetCare extends Node
## A key of its own for the pet, and a corner of its own in every rented or owned house: a bed, two bowls and a name board.
## Pets that do not walk with you wait there. Pet food comes from the grocery.
var main: Node
var _room: Interior
var _wait := 0
var _food: MeshInstance3D
var _tries := 0
static func bowl() -> float: return float(GameState.more.get("petbowl", 0.0))
func key() -> void:
	var W: Pets = main.pets; var p: Vector3 = main.player.global_position; var L: Life = main.life; if L.asking(): return
	if W.mine and (W.mine.ride or W.mine.visible and W.mine.global_position.distance_to(p) < 6.0): W.menu(W.mine); return
	var near: Pets.Beast = null; var bd := 3.0; for b in W.strays: var d := b.global_position.distance_to(p); if d < bd and b.visible and b.own.is_empty() and Pets.FOOD.has(b.kind): bd = d; near = b
	if near and main.player.vehicle == null: W.menu(near); return
	if W.mine: W.whistle(); GameState.toast.emit(W.mine.own.name, "Coming!"); return
	if GameState.pets.size() > 0: L._list("Your pets", "Who comes along?", GameState.pets.map(func(d): return [String(d.name), W.take.bind(GameState.pets.find(d))])); return
	GameState.toast.emit("No pet yet", "Go close to a street dog, a cat or a goat, press this key and feed it. When it trusts you, it comes home with you.")
func _process(_dt: float) -> void:
	var r: Interior = main.life.room; if r != _room: _room = r; _wait = 3 if r and r.f.t == "home" and main.life.is_mine(r.f) else 0; _tries = 0
	if _wait > 0: _wait -= 1; if _wait == 0: _build.call_deferred()
## A free place at a wall in the first room, away from doors and furniture.
func _place() -> Array:
	var r := _room; var sz: Vector3 = Interior.SIZE[r.kind]; var sp := r.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.7, 0.9, 0.95); q.shape = x; q.collision_mask = 17 | 1; var best := []; var bd := INF
	for i in range(1, int(sz.x / 0.4)):
		for j in range(1, int(sz.z / 0.4)):
			var c := Vector3(-sz.x / 2 + i * 0.4, 0.62, -sz.z / 2 + j * 0.4); var d := Vector2(c.x - r.enter.x, c.z - r.enter.z).length(); if d < 1.7 or d >= bd: continue
			if r.spots.any(func(s): return absf(s[0].y) < 1.7 and Vector2(s[0].x - c.x, s[0].z - c.z).length() < 1.15): continue
			for yaw in [0.0, PI / 2]:
				q.transform = Transform3D(Basis(Vector3.UP, yaw), r.position + c); if not sp.intersect_shape(q, 1).is_empty(): continue
				var o := r.position + r.enter + Vector3.UP * 0.9; var to := r.position + c + Vector3.UP * 0.5; if sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, to, 17)).size() > 0: continue
				var wall := false; for s in [1.0, -1.0]: var n := Basis(Vector3.UP, yaw) * Vector3(0, 0, s); if sp.intersect_ray(PhysicsRayQueryParameters3D.create(r.position + c, r.position + c + n * 0.95, 17)).size() > 0: wall = true; if s > 0: yaw += PI
				if not wall and d < bd - 100.0: continue
				if not wall: d += 3.0; if d >= bd: continue
				best = [c * Vector3(1, 0, 1), yaw]; bd = d; break
	return best
func _build() -> void:
	if not is_instance_valid(_room) or main.life.room != _room: return
	var at := _place(); if at.is_empty(): _tries += 1; _wait = 20 if _tries < 3 else 0; return
	var n := Node3D.new(); n.name = "PetCorner"; n.position = at[0]; n.rotation.y = at[1]; _room.add_child(n); var b := MeshBuilder.new(); var red := Color(0.62, 0.16, 0.14)
	b.box("cloth", Vector3(0, 0.012, 0.05), Vector3(1.66, 0.02, 0.92), Color(0.22, 0.36, 0.44), "t"); b.lathe("cloth", Vector3(-0.42, 0.02, 0), [Vector2(0.0, 0.07), Vector2(0.27, 0.07), Vector2(0.31, 0.17), Vector2(0.38, 0.16), Vector2(0.40, 0.04), Vector2(0.38, 0)], 22, Color(0.72, 0.46, 0.22)); b.lathe("cloth", Vector3(-0.42, 0.095, 0), [Vector2(0.28, 0), Vector2(0.2, 0.035), Vector2(0, 0.04)], 18, Color(0.92, 0.86, 0.74))
	for q in [[0.28, Color(0.75, 0.77, 0.80)], [0.62, Color(0.16, 0.42, 0.70)]]: b.lathe("metal" if q[0] < 0.5 else "gloss", Vector3(q[0], 0.022, 0.12), [Vector2(0.13, 0.0), Vector2(0.115, 0.07), Vector2(0.10, 0.07), Vector2(0.085, 0.015), Vector2(0, 0.015)], 18, q[1])
	b.lathe("pool", Vector3(0.62, 0.07, 0.12), [Vector2(0.10, 0), Vector2(0, 0.001)], 16, Color(0.35, 0.62, 0.72)); b.lathe("gloss", Vector3(0.45, 0.02, -0.25), [Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.06, 0.06), Vector2(0.05, 0.10), Vector2(0, 0.12)], 12, red); b.box("signpaint", Vector3(0.1, 0.78, -0.42), Vector3(0.9, 0.24, 0.02), Color(0.95, 0.90, 0.74), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); var L := Label3D.new(); L.font = Style.font(false, 800); L.font_size = 64; L.outline_size = 0; L.modulate = Color(0.40, 0.14, 0.08); L.double_sided = false; L.position = Vector3(0.1, 0.78, -0.405); L.text = String(GameState.pets[maxi(GameState.pet, 0)].name) if GameState.pets.size() > 0 else "Pet corner"; L.pixel_size = minf(0.0026, 0.82 / maxf(1.0, L.font.get_string_size(L.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)); n.add_child(L)
	var f := MeshBuilder.new(); f.lathe("dirt", Vector3(0.28, 0.05, 0.12), [Vector2(0.098, 0), Vector2(0.06, 0.03), Vector2(0, 0.04)], 12, Color(0.48, 0.27, 0.12)); _food = MeshInstance3D.new(); _food.mesh = f.commit(); _food.visible = bowl() > 0.05; n.add_child(_food)
	var i := 0
	for k in GameState.pets.size():      # the ones that stay at home
		if k == GameState.pet or i > 2 or GameState.pets[k].kind == "parrot": continue
		var a := Animal.make(GameState.pets[k].kind, GameState.pets[k].coat); a.act = "lie" if i % 2 == 0 else "sit"; a.position = [Vector3(-0.42, 0.10, 0), Vector3(0.3, 0.02, 0.62), Vector3(-0.35, 0.02, 0.75)][i]; a.rotation.y = 0.5 * i; n.add_child(a); a.animate(0.3); i += 1
	_room.spots.append([n.transform * Vector3(0.2, 0, 0.72), "pet_corner", "Pet corner: food, water, rest"])
func at_spot(q: Array) -> bool:
	if q[1] != "pet_corner": return false
	var W: Pets = main.pets; var L: Life = main.life; var n := Goods.count("petfood"); var o := [["Fill the bowl · pet food, %d left" % n, fill]]
	if W.mine: o.append(["%s, rest here" % W.mine.own.name, func(): W.take(-1); _again(); GameState.toast.emit("Good night", "It turns around three times and lies down.")])
	for i in GameState.pets.size(): if i != GameState.pet and o.size() < 4: o.append(["%s, come along" % GameState.pets[i].name, func(): W.take(i); _again()])
	o.append(["Close", L.close]); L.ask("Pet corner", "A soft bed, food and water. " + ("The bowl is full." if bowl() > 0.6 else ("Some food is left." if bowl() > 0.05 else "The food bowl is empty.")), o); return true
func _again() -> void:
	var n := _room.get_node_or_null("PetCorner") if _room else null; if n: n.name = "old"; n.queue_free(); _room.spots = _room.spots.filter(func(s): return s[1] != "pet_corner"); _wait = 2
func fill() -> void:
	if Goods.count("petfood") <= 0: GameState.toast.emit("No pet food", "The grocery has it: dry pet food, eight meals in a bag."); return
	Goods.take("petfood"); GameState.more["petbowl"] = 1.0; for d in GameState.pets: d.fed = 1.0; d.love = minf(1.0, d.love + 0.05)
	Sfx.play("click", -6); if is_instance_valid(_food): _food.show()
	GameState.toast.emit("The bowl is full", "They come running at the sound." if GameState.pets.size() > 0 else "Now somebody has to move in.")
func hours(h: float) -> void:
	if bowl() <= 0: return
	GameState.more["petbowl"] = maxf(0.0, bowl() - h * 0.045); if bowl() > 0: for i in GameState.pets.size(): if i != GameState.pet: GameState.pets[i].fed = 1.0
