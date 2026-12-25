class_name TvMore
## More programmes for the television (systems/world/tv.gd): the weather of the town you are in, a cooking show, morning exercise.
static var soon := 0.0                  # how much it is going to rain, 0 to 1: House keeps it up to date
const DISH := [["Lemon rice", ["Cook the rice and let it cool", "Mustard seeds in hot oil until they jump", "Peanuts, green chilli, curry leaves", "Turmeric, then the juice of two lemons", "Fold in the rice. Do not crush it!"]], ["Tomato rasam", ["Boil two soft tomatoes and peel them", "Crush pepper, cumin and garlic", "Tamarind water, salt, a little turmeric", "When it foams, take it from the fire", "Coriander leaves on top"]], ["Vegetable upma", ["Roast the semolina until it smells nice", "Onion, chilli and ginger in the pan", "Carrots and beans, then hot water", "Rain in the semolina and keep stirring", "Cover it for three minutes"]]]
const MOVES := [["Arms up, and breathe in", "wave"], ["Clap over your head", "clap"], ["Bend, touch your toes", "bow"], ["Dance on the spot!", "dance"]]
static func make(t: TvSet) -> void:
	var b := MeshBuilder.new()
	match t.channel:
		4:
			b.box("room_light", Vector3(0, 1.6, -1.6), Vector3(7, 4, 0.1), Color(0.10, 0.34, 0.52), "f"); t._mesh(b); t._person("woman_kurta", Vector3(-1.05, 0, 0), 0.25, "talk", {"top": Color(0.9, 0.55, 0.15), "bottom": Color(0.95, 0.92, 0.85), "accent": Color(0.75, 0.15, 0.2)}); t._sound("song_night", -24)
		5:
			b.box("paint", Vector3(0, 1.5, -1.5), Vector3(7, 3.6, 0.1), Color(0.93, 0.80, 0.55), "f"); b.box("wood", Vector3(0, 0.45, 0.75), Vector3(3.4, 0.9, 0.7), Color(0.45, 0.28, 0.16)); b.box("gloss", Vector3(0, 0.92, 0.75), Vector3(3.5, 0.05, 0.8), Color(0.92, 0.92, 0.90)); b.box("wood", Vector3(0.9, 1.95, -1.35), Vector3(2.2, 0.05, 0.3), Color(0.45, 0.28, 0.16))
			for i in 6: b.lathe("gloss", Vector3(0.05 + i * 0.34, 1.98, -1.35), [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.10, 0.2), Vector2(0.06, 0.24), Vector2(0, 0.25)], 10, Color.from_hsv(0.04 + i * 0.05, 0.75, 0.75))
			b.lathe("rail", Vector3(0.45, 0.95, 0.75), [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.24, 0.13), Vector2(0.22, 0.13), Vector2(0.16, 0.03), Vector2(0, 0.03)], 18, Color(0.55, 0.56, 0.58)); for i in 4: b.lathe("gloss", Vector3(-1.0 + i * 0.17, 0.95, 0.85), [Vector2(0, 0), Vector2(0.06, 0.04), Vector2(0.06, 0.09), Vector2(0, 0.12)], 10, [Color(0.85, 0.15, 0.08), Color(0.95, 0.75, 0.1), Color(0.3, 0.55, 0.15), Color(0.5, 0.15, 0.4)][i])
			t._mesh(b); t._person("woman_sari", Vector3(0.1, 0.05, -0.05), 0.0, "wipe", {"top": Color(0.2, 0.5, 0.35), "bottom": Color(0.8, 0.25, 0.2), "accent": Color(0.9, 0.7, 0.2)}); t._sound("song_flute", -14)
		6:
			b.box("grass", Vector3(0, -0.05, 0), Vector3(14, 0.1, 9), Color(0.35, 0.55, 0.22), "t"); b.box("room_light", Vector3(0, 3, -4.5), Vector3(16, 8, 0.1), Color(0.98, 0.72, 0.45), "f"); b.lathe("room_light", Vector3(2.2, 1.5, -4.4), [Vector2(0, 0), Vector2(0.7, 0.4), Vector2(0.7, 1.0), Vector2(0, 1.4)], 20, Color(1, 0.93, 0.7)); t._mesh(b)
			for i in 3: t._person(["man_tee", "woman_tee", "man_shirt"][i], Vector3([0, -1.2, 1.2][i], 0, [0.4, -0.5, -0.5][i]), 0, "", {"top": [Color(0.9, 0.3, 0.1), Color(0.1, 0.5, 0.6), Color(0.9, 0.9, 0.9)][i]})
			t._sound("song_beat", -14)
	t._spot(Vector3(0, 2.8, 3), Color(1, 0.95, 0.85), 2.0)
static func step(t: TvSet) -> void:
	match t.channel:
		4: t._cam.transform = Transform3D(Basis(), Vector3(0, 1.35, 3.6)).looking_at(Vector3(0, 1.15, 0))
		5: var near: bool = int(t._t / 6) % 3 == 2; t._cam.transform = Transform3D(Basis(), Vector3(0.45, 1.75, 2.1) if near else Vector3(0.2 * sin(t._t * 0.3), 1.55, 3.6)).looking_at(Vector3(0.4, 1.0, 0.7) if near else Vector3(0, 1.15, 0)); t._who[0].act = "talk" if int(t._t / 6) % 2 else "wipe"
		6: t._cam.transform = Transform3D(Basis(), Vector3(1.0 * sin(t._t * 0.2), 1.4, 5.0)).looking_at(Vector3(0, 0.95, 0)); for q in t._who: q.act = MOVES[int(t._t / 8) % 4][1]
static func paint(t: TvSet) -> void:
	var c := t._over; var s := c.size; var f := Style.font(false, 700)
	match t.channel:
		4:
			var x := s.x * 0.44; c.draw_rect(Rect2(x, 34, s.x - x - 18, s.y - 84), Color(0.02, 0.06, 0.14, 0.86)); _t(c, f, Vector2(x + 14, 62), (World.P.head.name if World.P else "Your town").to_upper(), 19, Color(1, 0.78, 0.2)); _t(c, f, Vector2(x + 14, 116), "%d°" % roundi(House.outside()), 46, Color.WHITE)
			_t(c, f, Vector2(x + 110, 108), "Rain" if Weather.rain > 0.3 else ("Clear night" if World.night > 0.5 else "Sunny"), 19, Color(0.75, 0.88, 1)); var L := notices(); for i in L.size(): _t(c, f, Vector2(x + 14, 146 + i * 24), L[i], 14, Color(0.92, 0.95, 1))
			_bar(c, f, s, "WEATHER", "Take an umbrella today" if Weather.rain > 0.3 or soon > 0.3 else "Drink water, and walk in the shade")
		5: var d: Array = DISH[GameState.day % DISH.size()]; var i: int = int(t._t / 12) % int(d[1].size()); _bar(c, f, s, "KITCHEN", "%s, step %d: %s" % [d[0], i + 1, d[1][i]])
		6: _bar(c, f, s, "GET UP!", MOVES[int(t._t / 8) % 4][0])
## What is really true in this town today and tomorrow.
static func notices() -> Array:
	var o := ["Town water: %s today" % ("shut" if House.dry_day(GameState.day) else "running"), "Tomorrow: %s" % ("no town water, fill up" if House.dry_day(GameState.day + 1) else "water as always")]; var a := Fair.festival(GameState.day); var b := Fair.festival(GameState.day + 1)
	if a != "": o.append("Today: " + a)
	elif b != "": o.append("Tomorrow: " + b)
	if soon > Weather.rain + 0.2: o.append("Warning: rain is coming")
	elif Weather.rain > 0.6: o.append("Warning: water on low streets")
	return o
static func _t(c: Control, f: Font, p: Vector2, t: String, n: int, col: Color) -> void: c.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, c.size.x - p.x - 6, n, col)
static func _bar(c: Control, f: Font, s: Vector2, a: String, t: String) -> void: c.draw_rect(Rect2(0, s.y - 40, s.x, 40), Color(0.03, 0.05, 0.12, 0.92)); c.draw_rect(Rect2(0, s.y - 40, 92, 40), Color(1, 0.72, 0.12)); _t(c, f, Vector2(10, s.y - 14), a, 15, Color(0.1, 0.05, 0.1)); _t(c, f, Vector2(102, s.y - 14), t, 15, Color.WHITE)
