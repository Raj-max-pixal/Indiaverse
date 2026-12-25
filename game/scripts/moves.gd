class_name Moves
## Movements of the whole body as numbers: blows, throws, wounds, loads and dances. Each answer is a small table that CharacterRig blends in:
## r / l: [upper arm, forearm, fist], legs: [thigh L, shin L, thigh R, shin R], twist and hip: turning of the trunk and the hips, bend, side, crouch, head, fwd: weight carried forward in metres, w: how much it counts.
static func _e(a: float, b: float, u: float) -> float: return smoothstep(a, b, u)
static func _arms(sx: float, out: Vector3, fo: Vector3) -> Array: return [Vector3(sx * out.x, out.y, out.z), Vector3(sx * fo.x, fo.y, fo.z), 1.0]
const UP := Vector3(0.26, -0.62, 0.62)      # the arm that guards the chin
const FO := Vector3(-0.28, 0.92, 0.34)
## One blow, u from 0 to 1; it lands at 0.35 to 0.4. side is the hand that strikes.
static func blow(kind: String, side: String, u: float) -> Dictionary:
	var sx := 1.0 if side == "L" else -1.0; var back := _e(0.0, 0.13, u) * (1.0 - _e(0.13, 0.30, u)); var k := _e(0.13, 0.37, u) * (1.0 - _e(0.46, 1.0, u)); var w := _e(0.0, 0.10, u) * (1.0 - _e(0.72, 1.0, u)); var a := side.to_lower(); var o := "r" if a == "l" else "l"
	var G := {"w": w, o: _arms(-sx, UP, FO), "hip": -sx * (0.34 * k - 0.14 * back), "twist": -sx * (0.24 * k - 0.18 * back), "bend": 0.10 + 0.12 * k, "head": Vector2(sx * 0.55 * k, 0.06), "fwd": 0.13 * k - 0.03 * back, "legs": [0.30 + 0.16 * k, 0.42 + 0.14 * k, -0.24 - 0.22 * k, 0.40 - 0.22 * k]}
	match kind:
		"hook": G[a] = [UP * Vector3(sx, 1, 1), FO * Vector3(sx, 1, 1), 1.0]; G[a] = [Vector3(sx * 0.95, -0.08, 0.15 - 0.4 * back).lerp(Vector3(sx * 0.15, 0.02, 1.0), k), Vector3(-sx * 0.15, 0.1, 1.0).lerp(Vector3(-sx * 1.0, 0.06, 0.25), k), 1.0]; G.hip *= 1.35; G.twist *= 1.3
		"upper": G[a] = [Vector3(sx * 0.25, -0.95, 0.05 - 0.4 * back).lerp(Vector3(-sx * 0.05, -0.20, 1.0), k), Vector3(-sx * 0.05, 0.2, 0.95).lerp(Vector3(-sx * 0.05, 1.0, 0.18), k), 1.0]; G["crouch"] = 0.30 * back + 0.18 * (1.0 - k) * w; G.bend = 0.24 * back - 0.14 * k
		"heavy": G[a] = [Vector3(sx * 0.62, -0.30, -0.62).lerp(Vector3(-sx * 0.08, 0.06, 1.0), k), Vector3(sx * 0.05, 0.45, 0.85).lerp(Vector3(-sx * 0.10, 0.02, 1.0), k), 1.0]; G.hip = -sx * lerpf(-0.30, 0.45, k); G.twist = -sx * lerpf(-0.32, 0.30, k); G.bend = 0.10 + 0.26 * k; G.fwd = 0.26 * k; G.legs = [0.30 + 0.34 * k, 0.42 + 0.34 * k, -0.24 - 0.36 * k, 0.42 - 0.30 * k]
		"swing": var up := Vector3(sx * 0.72, 0.42, -0.30); var hit := Vector3(-sx * 0.40, -0.18, 0.92); G[a] = [up.lerp(hit, k), Vector3(sx * 0.10, 0.92, -0.30).lerp(Vector3(-sx * 0.70, -0.30, 0.66), k), 1.0]; G[o] = [Vector3(-sx * 0.10, 0.10, 0.75).lerp(Vector3(-sx * 0.55, -0.45, 0.60), k), Vector3(sx * 0.80, 0.55, 0.10).lerp(Vector3(-sx * 0.20, -0.2, 0.95), k), 1.0]; G.hip = -sx * lerpf(-0.35, 0.45, k); G.twist = -sx * lerpf(-0.40, 0.38, k); G.bend = 0.05 + 0.26 * k; G.fwd = 0.18 * k
		"knee": G[a] = _arms(sx, Vector3(0.2, -0.30, 0.85), Vector3(-0.2, 0.2, 0.95)); G[o] = _arms(-sx, Vector3(0.2, -0.30, 0.85), Vector3(-0.2, 0.2, 0.95)); G.legs = [0.10, 0.25, 0.10 + 1.55 * k, 0.35 + 1.5 * k]; G.hip = 0.0; G.twist = 0.0; G.bend = 0.15 - 0.30 * k; G.fwd = 0.10 * k
		_: G[a] = [Vector3(sx * 0.30, -0.62, 0.45 - 0.5 * back).lerp(Vector3(-sx * 0.06, 0.05, 1.0), k), Vector3(-sx * 0.20, 0.85, 0.55).lerp(Vector3(-sx * 0.10, 0.04, 1.0), k), 1.0]
	var y := Basis(Vector3.UP, -(float(G.hip) + 1.6 * float(G.twist))) * Basis(Vector3.RIGHT, -0.85 * float(G.bend)); for q in ["l", "r"]: G[q] = [y * G[q][0], y * G[q][1], G[q][2]]      # the trunk turns, the fist still goes straight ahead
	return G
## Moves that run once from 0 to 1.
static func once(n: String, u: float) -> Dictionary:
	var w := _e(0.0, 0.14, u) * (1.0 - _e(0.74, 1.0, u)); var c := sin(u * 22.0)
	match n:
		"stagger": var k := _e(0.0, 0.18, u) * (1.0 - _e(0.35, 1.0, u)); return {"w": w, "r": [Vector3(-0.85, -0.25, -0.15 + 0.35 * c), Vector3(-0.55, 0.25, 0.65), 0.1], "l": [Vector3(0.80, -0.40, 0.20 - 0.35 * c), Vector3(0.35, 0.45, 0.70), 0.1], "bend": -0.42 * k, "side": 0.16 * c * (1.0 - u), "head": Vector2(0.45 * k, -0.35 * k), "crouch": 0.16 * k}
		"doubled": var k := _e(0.0, 0.2, u) * (1.0 - _e(0.6, 1.0, u)); return {"w": w, "r": [Vector3(-0.22, -0.70, 0.45), Vector3(0.75, -0.05, 0.45), 0.8], "l": [Vector3(0.22, -0.70, 0.45), Vector3(-0.75, -0.15, 0.45), 0.8], "bend": 0.95 * k, "crouch": 0.30 * k, "head": Vector2(0, 0.35 * k), "fwd": -0.10 * k}
		"reel": var k := _e(0.0, 0.15, u) * (1.0 - _e(0.4, 1.0, u)); return {"w": w, "l": [Vector3(0.55, -0.55, 0.35), Vector3(-0.2, 0.8, 0.5), 0.3], "r": [Vector3(-0.35, -0.35, 0.55), Vector3(0.45, 0.85, 0.1), 0.2], "twist": 0.75 * k, "hip": 0.25 * k, "bend": -0.10 * k, "head": Vector2(0.75 * k, 0.1)}
		"throw": var k := _e(0.18, 0.60, u); return {"w": w, "r": [Vector3(-0.15, -0.20, 0.95).lerp(Vector3(0.25, -0.75, 0.60), k), Vector3(0.15, 0.25, 0.95).lerp(Vector3(0.70, -0.45, 0.55), k), 1.0], "l": [Vector3(0.20, -0.15, 0.95).lerp(Vector3(0.75, -0.62, 0.15), k), Vector3(-0.15, 0.25, 0.95).lerp(Vector3(0.45, -0.72, 0.52), k), 1.0], "hip": lerpf(-0.35, 0.70, k), "twist": lerpf(-0.30, 0.85, k), "bend": 0.15 + 0.55 * k, "crouch": 0.35 * sin(k * PI) + 0.15 * k, "legs": [0.45, 0.62, -0.35, 0.40]}
		"shove": var k := _e(0.12, 0.35, u) * (1.0 - _e(0.5, 1.0, u)); return {"w": w, "r": [Vector3(-0.30, -0.65, 0.40).lerp(Vector3(-0.05, 0.02, 1), k), Vector3(0.0, 0.8, 0.6).lerp(Vector3(-0.05, 0.12, 1), k), 0.0], "l": [Vector3(0.30, -0.65, 0.40).lerp(Vector3(0.05, 0.02, 1), k), Vector3(0.0, 0.8, 0.6).lerp(Vector3(0.05, 0.12, 1), k), 0.0], "bend": 0.30 * k, "fwd": 0.22 * k, "legs": [0.55 * k + 0.2, 0.62 * k + 0.2, -0.5 * k - 0.1, 0.15]}
	return {}
## The arm drawn back while the button is held: w grows with the charge.
static func wind(u: float, club: bool) -> Dictionary: var G := blow("swing" if club else "heavy", "R", 0.13); G["w"] = _e(0.0, 0.5, u); G["side"] = 0.02 * sin(u * 60.0) * u; return G

## Held poses and endless movements, by name. t is the clock of the rig.
static func gesture(n: String, t: float) -> Dictionary:
	var a := sin(t * 2.0); var b := sin(t * 5.0); var c := sin(t * 9.0)
	match n:
		"wounded": return {"r": [Vector3(-0.30, -0.82, 0.10), Vector3(0.80, -0.15, 0.55), 0.3], "l": [Vector3(0.50, -0.78, 0.10 + 0.10 * a), Vector3(0.10, -0.80, 0.45), 0.2], "bend": 0.40 + 0.03 * b, "side": -0.18, "head": Vector2(0.15 * a, 0.18)}
		"wounded_sit": return {"r": [Vector3(-0.25, -0.75, 0.40), Vector3(0.80, -0.35, 0.40), 0.4], "l": [Vector3(0.75, -0.62, -0.35), Vector3(0.20, -0.95, -0.10), 0.0], "bend": 0.06 + 0.04 * a, "side": 0.14, "head": Vector2(0.2 * a, 0.22)}
		"wounded_call": return {"r": [Vector3(-0.25, -0.75, 0.40), Vector3(0.80, -0.35, 0.40), 0.4], "l": [Vector3(0.45, 0.35 + 0.1 * b, 0.80), Vector3(0.10 + 0.25 * b, 0.80, 0.55), 0.0], "bend": 0.02, "side": 0.10, "head": Vector2(0.15 * a, -0.18)}
		"crawl": return {"r": [Vector3(-0.35, 0.75 + 0.35 * a, 0.35 - 0.30 * a), Vector3(0.05, 0.95, 0.30), 0.5], "l": [Vector3(0.35, 0.75 - 0.35 * a, 0.35 + 0.30 * a), Vector3(-0.05, 0.95, 0.30), 0.5], "legs": [0.20 + 0.55 * maxf(0, -a), 0.15 + 0.9 * maxf(0, -a), 0.20 + 0.55 * maxf(0, a), 0.15 + 0.9 * maxf(0, a)], "side": 0.12 * a, "bend": -0.22, "head": Vector2(0, -0.45)}
		"stretcher": return {"r": [Vector3(-0.16, -0.96, 0.18), Vector3(-0.05, -0.92, 0.32), 1.0], "l": [Vector3(0.16, -0.96, 0.18), Vector3(0.05, -0.92, 0.32), 1.0], "bend": 0.12}
		"clinch": return {"r": _arms(-1.0, Vector3(0.22, -0.30, 0.90), Vector3(-0.10, 0.28, 0.95)), "l": _arms(1.0, Vector3(0.22, -0.30, 0.90), Vector3(-0.10, 0.28, 0.95)), "bend": 0.16 + 0.05 * b, "twist": 0.12 * a, "legs": [0.40, 0.55, -0.35, 0.40]}
		"held": return {"r": _arms(-1.0, Vector3(0.45, -0.35, 0.75), Vector3(-0.45, 0.35 + 0.2 * b, 0.75)), "l": _arms(1.0, Vector3(0.45, -0.35, 0.75), Vector3(-0.45, 0.35 - 0.2 * b, 0.75)), "bend": -0.14 + 0.05 * c, "side": 0.10 * b, "head": Vector2(0.3 * a, -0.18), "crouch": 0.10}
		"pin": return {"r": _arms(-1.0, Vector3(0.10, -0.62, 0.78), Vector3(-0.05, -0.80, 0.60)), "l": _arms(1.0, Vector3(0.10, -0.62, 0.78), Vector3(-0.05, -0.80, 0.60)), "crouch": 1.0, "bend": 0.62 + 0.03 * b, "head": Vector2(0, -0.10)}
		"giveup": return {"r": _arms(-1.0, Vector3(0.45, -0.35, 0.65), Vector3(0.10, 0.95, 0.25)), "l": _arms(1.0, Vector3(0.45, -0.35, 0.65), Vector3(0.10, 0.95, 0.25)), "bend": -0.06, "head": Vector2(0.25 * b, 0.12)}
		"slipper": return {"r": [Vector3(-0.35, 0.65 + 0.2 * c, 0.35), Vector3(0.10, 0.90 - 0.5 * maxf(0, c), 0.30 + 0.6 * maxf(0, c)), 1.0], "l": [Vector3(0.45, -0.50, 0.55), Vector3(0.0, 0.25, 0.95), 0.2], "bend": 0.18}
		"propose": return {"r": [Vector3(-0.12, -0.25, 0.92), Vector3(0.10, 0.45, 0.90), 0.6], "l": [Vector3(0.25, -0.82, 0.30), Vector3(-0.75, 0.25, 0.50), 0.0], "crouch": 0.0, "legs": [1.50, 1.62, -0.02, 1.52], "bend": -0.04, "head": Vector2(0, -0.22), "low": 1.0}
		"shy": return {"r": [Vector3(-0.22, -0.55, 0.60), Vector3(0.35, 0.92, 0.10), 0.1], "l": [Vector3(0.22, -0.55, 0.60), Vector3(-0.35, 0.92, 0.10), 0.1], "bend": 0.04 * b, "side": 0.08 * a, "head": Vector2(0.18 * a, 0.10)}
		# things carried
		"onhead": return {"r": [Vector3(-0.62, 0.62, 0.08), Vector3(0.48, 0.88, 0.0), 0.3], "l": [Vector3(0.30, -0.92, 0.05 + 0.15 * b), Vector3(0.10, -0.95, 0.20), 0.3], "bend": -0.03}
		"onhead2": return {"r": [Vector3(-0.62, 0.62, 0.08), Vector3(0.48, 0.88, 0.0), 0.3], "l": [Vector3(0.62, 0.62, 0.08), Vector3(-0.48, 0.88, 0.0), 0.3], "bend": -0.02}
		"onshoulder": return {"r": [Vector3(-0.42, 0.10, 0.72), Vector3(0.30, 0.90, -0.10), 0.5], "l": [Vector3(0.35, -0.85, 0.30), Vector3(-0.2, -0.5, 0.75), 0.4], "side": 0.10, "bend": 0.14, "head": Vector2(0.18, 0.05)}
		"onhip": return {"r": [Vector3(-0.42, -0.80, -0.05), Vector3(0.45, -0.35, 0.72), 0.5], "l": [Vector3(0.25, -0.95, 0.0), Vector3(0.10, -0.95, 0.15), 0.2], "side": -0.12}
		"pull": return {"r": [Vector3(-0.22, -0.88, -0.32), Vector3(-0.05, -0.95, -0.12), 1.0], "bend": 0.08}
		"lean_ride": return {"r": _arms(-1.0, Vector3(0.24, -0.45, 0.80), Vector3(-0.10, -0.10, 1.0)), "l": _arms(1.0, Vector3(0.24, -0.45, 0.80), Vector3(-0.10, -0.10, 1.0)), "bend": 0.16, "head": Vector2(0, -0.10)}
	if n.begins_with("dance"): return dance(n, t)
	return {}

const DANCES := {"dance": "Street dance", "dance_kuthu": "Kuthu", "dance_bhangra": "Bhangra", "dance_garba": "Garba", "dance_classic": "Temple dance", "dance_gana": "Gana step", "dance_robot": "Robot", "dance_wave": "Arm wave", "dance_shuffle": "Shuffle", "dance_hop": "Hip hop bounce", "dance_filmy": "Filmy hero step", "dance_slow": "Slow dance"}
## Dance steps of our own: 120 beats a minute, legs, hips and arms together. ph counts beats.
static func dance(n: String, t: float) -> Dictionary:
	var B := t * 2.0; var ph := B * PI; var s := sin(ph); var s2 := sin(ph * 0.5); var c2 := cos(ph * 0.5); var hop := absf(sin(ph)); var bar := int(B / 8.0) % 2; var q := int(B) % 4; var sg := 1.0 if int(B / 2.0) % 2 == 0 else -1.0
	match n:
		"dance_kuthu":      # deep knees, elbows out, chest pumping, a turn of the wrist over the head
			var up := bar == 1; return {"r": [Vector3(-0.75, 0.55 if up else 0.05, 0.35), Vector3(0.10 if up else 0.55, 0.85, 0.35 + 0.4 * s), 0.7], "l": [Vector3(0.75, 0.05 if up else 0.55, 0.35), Vector3(-0.55 if up else -0.10, 0.85, 0.35 - 0.4 * s), 0.7], "legs": [0.62 + 0.55 * maxf(0, s2), 1.05 + 0.7 * maxf(0, s2), 0.62 + 0.55 * maxf(0, -s2), 1.05 + 0.7 * maxf(0, -s2)], "splay": 0.34, "bend": 0.16 + 0.16 * hop, "side": 0.22 * s2, "hip": 0.22 * s, "twist": -0.30 * s, "head": Vector2(0.2 * s2, 0.14 * s), "w": 1.0}
		"dance_bhangra":      # arms high, shoulders bouncing, one leg lifted on every second beat
			return {"r": [Vector3(-0.60, 0.80, 0.12), Vector3(0.05 + 0.25 * s, 1.0, 0.1), 0.0], "l": [Vector3(0.60, 0.80, 0.12), Vector3(-0.05 + 0.25 * s, 1.0, 0.1), 0.0], "legs": [0.25 + 1.0 * maxf(0, s2), 0.45 + 1.1 * maxf(0, s2), 0.25 + 1.0 * maxf(0, -s2), 0.45 + 1.1 * maxf(0, -s2)], "splay": 0.16, "bend": -0.04, "side": 0.16 * s2, "twist": 0.18 * s, "head": Vector2(0.15 * s2, -0.10 * hop), "bob": 0.05 * hop, "w": 1.0}
		"dance_garba":      # circling steps, a clap low to the side and one high
			var k := _e(-0.2, 0.9, s2); return {"r": [Vector3(-0.35, -0.45, 0.65).lerp(Vector3(0.10, 0.25, 0.85), k), Vector3(0.45 - 0.6 * k, 0.2 + 0.7 * k, 0.75), 0.0], "l": [Vector3(0.35, -0.45, 0.65).lerp(Vector3(-0.05 + 0.4, 0.25, 0.85), k), Vector3(-0.45, 0.2 + 0.7 * k, 0.75), 0.0], "legs": [0.18 + 0.45 * maxf(0, s2), 0.30 + 0.5 * maxf(0, s2), 0.18 + 0.45 * maxf(0, -s2), 0.30 + 0.5 * maxf(0, -s2)], "bend": 0.18 * (1.0 - k), "twist": 0.55 * s2, "hip": 0.25 * s2, "side": 0.14 * c2, "head": Vector2(0.35 * s2, 0.05), "w": 1.0}
		"dance_classic":      # half sitting, knees out, one arm stretched and one at the chest, the eyes follow the hand
			return {"r": [Vector3(-0.95, 0.05, 0.25) if sg > 0 else Vector3(-0.55, -0.15, 0.60), Vector3(-0.90, 0.10, 0.35) if sg > 0 else Vector3(0.85, 0.25, 0.30), 0.0], "l": [Vector3(0.95, 0.05, 0.25) if sg < 0 else Vector3(0.55, -0.15, 0.60), Vector3(0.90, 0.10, 0.35) if sg < 0 else Vector3(-0.85, 0.25, 0.30), 0.0], "legs": [0.72 + 0.3 * maxf(0, s), 1.25 + 0.45 * maxf(0, s), 0.72 + 0.3 * maxf(0, -s), 1.25 + 0.45 * maxf(0, -s)], "splay": 0.62, "bend": -0.05, "side": -0.10 * sg, "head": Vector2(-0.45 * sg, 0.02), "w": 1.0}
		"dance_gana":      # rolling shoulders, loose wrists, a slide to one side and back
			return {"r": [Vector3(-0.45, -0.20 + 0.35 * s, 0.70), Vector3(0.20 + 0.5 * s2, 0.55, 0.65), 0.3], "l": [Vector3(0.45, -0.20 - 0.35 * s, 0.70), Vector3(-0.20 + 0.5 * s2, 0.55, 0.65), 0.3], "legs": [0.40 + 0.25 * s, 0.70 + 0.3 * hop, 0.40 - 0.25 * s, 0.70 + 0.3 * hop], "splay": 0.22 + 0.10 * s2, "bend": 0.10 + 0.10 * s, "side": 0.30 * s2, "hip": 0.30 * s2, "twist": -0.35 * s2, "head": Vector2(0.25 * s2, 0.10 * s), "w": 1.0}
		"dance_robot":      # everything moves in steps, one piece at a time
			var z := [Vector3(-0.35, -0.90, 0.20), Vector3(-0.90, 0.0, 0.20), Vector3(-0.30, -0.85, 0.30), Vector3(-0.90, 0.0, 0.20)]; var y := [Vector3(0.0, 0.05, 1.0), Vector3(0.0, 1.0, 0.05), Vector3(0.05, 0.10, 1.0), Vector3(0.0, -1.0, 0.05)]; var m: Vector3 = z[(q + 2) % 4]; var o: Vector3 = y[(q + 2) % 4]
			return {"r": [z[q], y[q], 0.0], "l": [Vector3(-m.x, m.y, m.z), Vector3(-o.x, o.y, o.z), 0.0], "legs": [0.10 + 0.2 * float(q % 2), 0.15 + 0.3 * float(q % 2), 0.10, 0.15], "twist": [-0.35, 0.0, 0.35, 0.0][q], "bend": [0.0, 0.18, 0.0, -0.04][q], "head": Vector2([0.5, 0.0, -0.5, 0.0][q], 0.0), "w": 1.0}
		"dance_wave":      # a wave runs from one hand through the shoulders to the other
			var f := func(d: float) -> float: return 0.42 * sin(ph * 0.7 - d)
			return {"r": [Vector3(-0.92, f.call(1.2), 0.15), Vector3(-0.92, f.call(0.0) - 0.2 * f.call(1.2), 0.20), 0.0], "l": [Vector3(0.92, f.call(3.0), 0.15), Vector3(0.92, f.call(4.2) - 0.2 * f.call(3.0), 0.20), 0.0], "legs": [0.16 + 0.08 * s, 0.30 + 0.1 * s, 0.16 - 0.08 * s, 0.30 - 0.1 * s], "splay": 0.10, "side": 0.16 * sin(ph * 0.7 - 2.1), "bend": 0.05 * s, "head": Vector2(0.4 * sin(ph * 0.35), 0), "w": 1.0}
		"dance_shuffle":      # running on the spot, heels sliding
			return {"r": [Vector3(-0.30, -0.70, 0.45 * s), Vector3(0.05, 0.35, 0.90), 0.6], "l": [Vector3(0.30, -0.70, -0.45 * s), Vector3(-0.05, 0.35, 0.90), 0.6], "legs": [0.55 * s, 0.45 + 0.75 * maxf(0, -s), -0.55 * s, 0.45 + 0.75 * maxf(0, s)], "bend": 0.12, "hip": 0.18 * s, "twist": -0.25 * s, "bob": 0.045 * absf(cos(ph)), "head": Vector2(0, 0.06 * c2), "w": 1.0}
		"dance_hop":      # bounce, crossed arms open on the count of four
			var k := _e(0.5, 1.0, absf(s2)) if q >= 2 else 0.0; return {"r": [Vector3(-0.22, -0.55, 0.65).lerp(Vector3(-0.95, 0.10, 0.25), k), Vector3(0.90, 0.35, 0.30).lerp(Vector3(-0.70, 0.55, 0.40), k), 0.5], "l": [Vector3(0.22, -0.55, 0.65).lerp(Vector3(0.95, 0.10, 0.25), k), Vector3(-0.90, 0.20, 0.35).lerp(Vector3(0.70, 0.55, 0.40), k), 0.5], "legs": [0.45 + 0.20 * hop, 0.85 + 0.35 * hop, 0.45 + 0.20 * hop, 0.85 + 0.35 * hop], "splay": 0.24, "bend": 0.14 + 0.14 * hop, "side": 0.14 * s2, "head": Vector2(0, 0.18 * hop), "w": 1.0}
		"dance_filmy":      # collar up, one arm to the sky, a slow turn of the hips
			return {"r": [Vector3(-0.35, 0.90, 0.25) if sg > 0 else Vector3(-0.60, -0.72, 0.10), Vector3(-0.15, 1.0, 0.20) if sg > 0 else Vector3(0.65, -0.40, 0.45), 0.1], "l": [Vector3(0.60, -0.72, 0.10) if sg > 0 else Vector3(0.35, 0.90, 0.25), Vector3(-0.65, -0.40, 0.45) if sg > 0 else Vector3(0.15, 1.0, 0.20), 0.1], "legs": [0.10 + 0.30 * maxf(0, sg), 0.20 + 0.5 * maxf(0, sg), 0.10 + 0.30 * maxf(0, -sg), 0.20 + 0.5 * maxf(0, -sg)], "splay": 0.16, "side": 0.24 * s, "hip": 0.20 * s2, "twist": -0.15 * sg, "head": Vector2(0.3 * sg, -0.14), "w": 1.0}
		"dance_slow": return {"r": [Vector3(-0.40, -0.30, 0.80), Vector3(0.20, 0.15, 0.95), 0.2], "l": [Vector3(0.75, 0.10, 0.60), Vector3(0.20, 0.35, 0.90), 0.2], "legs": [0.06 + 0.16 * maxf(0, a_(t)), 0.10 + 0.3 * maxf(0, a_(t)), 0.06 + 0.16 * maxf(0, -a_(t)), 0.10 + 0.3 * maxf(0, -a_(t))], "side": 0.10 * a_(t), "twist": 0.10 * a_(t), "w": 1.0}
	return {}
static func a_(t: float) -> float: return sin(t * 2.4)
