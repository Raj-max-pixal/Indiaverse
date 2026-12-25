class_name Cast
## People made for one scene: always the same clothes for the same name.
static func person(parent: Node, main: Node, look: String, at: Vector3, yaw := 0.0, act := "", name_ := "", tint := {}) -> Interior.Person:
	var r := RandomNumberGenerator.new(); r.seed = hash(name_ if name_ != "" else "%s%.1f%.1f" % [look, at.x, at.z]); var t := {"skin": Npc.SKINS[r.randi() % 4]}
	for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][r.randi() % Npc.LOOKS[look][k].size()]
	t.merge(tint, true); var q := Interior.Person.new(); q.rig = CharacterRig.make(look, t); q.add_child(q.rig); q.yaw = yaw; q.act = act; q.player = main.player; q.who = name_; q.set_meta("woman", woman(look)); parent.add_child(q); q.global_position = at; q.rotation.y = yaw; return q
static func woman(look: String) -> bool: return look.begins_with("woman")
static func ground(p: Vector3) -> Vector3: return Vector3(p.x, World.P.height(p.x, p.z) + 0.02, p.z)
