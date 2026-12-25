class_name Seats
## Who sits where in a vehicle. On two wheels: one behind the rider, a child or a pet in front. In a car: the seat beside the driver first, then the back.
## A place is taken as long as somebody with that number is a child of the vehicle, so nothing has to be counted.
const HIDDEN := -1                    # inside a closed body, nobody sees them
const FRONT := 9
const BEHIND := {"scooter": Vector3(0, 0.02, -0.80), "moped": Vector3(0, 0.02, -0.80), "vandi": Vector3(0, 0.02, -0.74), "escooter": Vector3(0, 0.01, -0.78), "bike": Vector3(0, 0.12, -0.78), "police_bike": Vector3(0, 0.12, -0.78), "streetbike": Vector3(0, 0.13, -0.76), "racer": Vector3(0, 0.12, -0.76), "cruiser": Vector3(0, 0.08, -0.74), "cycle": Vector3(0, 0.02, -0.68)}
const BENCH := [Vector3(0.18, -0.12, -0.92), Vector3(-0.34, -0.12, -0.92), Vector3(0.46, -0.12, -0.92)]      # the back of an auto
static func open(v: Node3D) -> bool: return v is Vehicle and not v is Boat and not v is Aeroplane and not v is Horse and not v.kind in ["digger", "tractor"]
static func rides(v: Node3D) -> bool: return open(v) and Vehicle.SPECS[v.kind].seat != null
static func two(v: Vehicle) -> bool: return v.size.x < 1.0
static func used(v: Vehicle) -> Array: return v.get_children().filter(func(c): return c.has_meta("seat") and not c.is_queued_for_deletion()).map(func(c): return int(c.get_meta("seat")))
## The first free place, HIDDEN where there is none to see.
static func free_(v: Vehicle, small := false) -> int:
	if not rides(v): return HIDDEN
	var u := used(v)
	for i in (([FRONT, 0] if small else [0]) if two(v) else [0, 1, 2]): if not i in u: return i
	return HIDDEN
static func xf(v: Vehicle, i: int, animal := false) -> Transform3D:
	var k := v.kind; var s: Vector3 = Vehicle.SPECS[k].seat
	if two(v):
		if i == FRONT: return Transform3D(Basis(), s + (Vector3(0, 0.60, 0.42) if k in ["scooter", "moped", "escooter", "vandi"] else Vector3(0, 0.90, 0.44)) if animal else s + Vector3(0, 0.10, 0.26))
		return Transform3D(Basis(), BEHIND.get(k, s + Vector3(0, 0.06, -0.42)))
	if k == "auto": return Transform3D(Basis(), BENCH[i] + (Vector3(0, 0.80, 0.02) if animal else Vector3.ZERO))
	var x := Vehicle.seat_xf(k); var hip := s; hip.x = -s.x if i < 2 else s.x
	if animal: return Transform3D(Basis(), hip + Vector3(0, -0.10, -0.02 if i == 0 else -0.84))
	x.origin.x = -x.origin.x if i < 2 else x.origin.x; if i > 0: x.origin.z -= 0.80
	return x
## Puts somebody into the vehicle. They are its child until they are taken off again.
static func put(v: Vehicle, n: Node3D, small := false, animal := false) -> int:
	var i := free_(v, small); if n.get_parent(): n.reparent(v, false)
	else: v.add_child(n)
	n.set_meta("seat", i); n.visible = i != HIDDEN; var keep := n.scale; n.transform = xf(v, i, animal) if i != HIDDEN else Transform3D(); if small or animal: n.scale = keep
	if n is CharacterRig: n.act = ""; n.speed = 0.0; n.sit = 1.0; n.animate(0.25)
	return i
static func off(n: Node3D, to: Node) -> void: n.remove_meta("seat"); n.reparent(to, false); n.transform = Transform3D(Basis().scaled(n.scale), Vector3.ZERO); n.visible = true
## A child on two wheels wears a helmet.
static func helmet(r: CharacterRig, on: bool) -> void:
	var h := r.skel.get_node_or_null("lid"); if h: h.visible = on; return
	if not on: return
	var a := BoneAttachment3D.new(); a.name = "lid"; a.bone_name = "head"; r.skel.add_child(a); var m := MeshInstance3D.new(); var b := MeshBuilder.new(); b.lathe("gloss", Vector3.ZERO, [Vector2(0.125, 0.0), Vector2(0.135, 0.05), Vector2(0.125, 0.12), Vector2(0.085, 0.17), Vector2(0.0, 0.19)], 16, Color(0.95, 0.55, 0.08)); m.mesh = b.commit(); m.position = Vector3(0, 0.075, 0.01); a.add_child(m)
