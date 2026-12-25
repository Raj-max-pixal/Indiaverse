class_name Sport extends CanvasLayer
## Games with real rules, drawn flat over the picture so that they cost a weak PC nothing:
## chess against somebody who thinks, pool and carrom with rolling pieces, bowling, archery, and rallies over a net.
const LIST := {"chess": ["Chess", 0, 150], "pool": ["Pool", 40, 160], "carrom": ["Carrom", 10, 60], "bowling": ["Bowling", 60, 180], "archery": ["Archery", 30, 140],
	"badminton": ["Badminton", 20, 120], "tabletennis": ["Table tennis", 10, 100], "volleyball": ["Volleyball", 0, 100]}
const KEYS := {"chess": "Click a piece, then a square.", "pool": "Mouse aims, hold the left button for strength.", "carrom": "Mouse aims, A and D move the striker, hold the left button for strength.", "bowling": "A and D: place, mouse aims, hold the left button for strength, W and S: spin.",
	"archery": "Mouse aims. Hold the left button to draw, let go to shoot. Mind the wind.", "badminton": "A and D run, Space jumps, left click hits: the mouse chooses where.", "tabletennis": "A and D move, left click hits after the ball has bounced.", "volleyball": "A and D run, Space jumps, left click plays the ball: up to three touches."}
var main: Node
var on := false
var id := ""
var g: Game = null
var who := "Selvam"
var skill := 0.5
var _done := Callable()
var _c := Control.new()
var _end := 0.0
var _was := false
func _ready() -> void: layer = 7; add_child(_c); _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_STOP; _c.draw.connect(_draw); _c.hide()
## Starts a game. done gets 1.0 for a win, 0.5 for a draw, 0 for a loss; -1 if you walk away.
func begin(k: String, rival := "Selvam", level := 0.5, done := Callable()) -> void:
	if on or not LIST.has(k): return
	if int(LIST[k][1]) > 0 and not done.is_valid() and not main.life.pay(int(LIST[k][1]), LIST[k][0]): return
	on = true; id = k; who = rival; skill = level; _done = done; _end = 0.0; _was = true
	match k:
		"chess": g = Chess.new()
		"pool", "carrom": g = Discs.new(); g.carrom = k == "carrom"
		"bowling": g = Bowls.new()
		"archery": g = Bow.new()
		_: g = Rally.new(); g.kind = k
	g.s = self; g.skill = level; g.start(); _c.show(); main.busy(true)
func quit() -> void: _close(-1.0)
func _close(r: float) -> void:
	if not on: return
	on = false; _c.hide(); g = null; main.busy(false); var f := _done; _done = Callable()
	if r >= 0.0: GameState.count("play"); GameState.count("sport"); if r > 0.9: GameState.count("won"); main.body.train(0.01 if id in ["badminton", "tabletennis", "volleyball"] else 0.0)
	if f.is_valid(): f.call(r); return
	if r > 0.9: var w := int(LIST[id][2]); GameState.coins += w; main.life.note(LIST[id][0], w); GameState.toast.emit("You won", "%s pays: ₹%d. \"Tomorrow again!\"" % [who, w])
	elif r >= 0.0: GameState.toast.emit("A draw" if r > 0.4 else "%s wins" % who, "Good game. Tea?")
func _process(dt: float) -> void:
	if not on: return
	if Input.is_action_just_pressed("pause") or Input.is_key_pressed(KEY_F): quit(); return
	var S := _c.size; var o := _origin(); var z := _zoom(); var m := (_c.get_local_mouse_position() - o) / z; var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_ENTER)
	var i := {"m": m, "down": down, "hit": down and not _was, "up": _was and not down, "x": float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), "y": float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)), "jump": Input.is_key_pressed(KEY_SPACE)}
	_was = down; if S.x > 0: advance(minf(dt, 0.05), i)
## One moment of the game; the tests call this too.
func advance(dt: float, i: Dictionary) -> void:
	if not on: return
	if g.over:
		_end += dt; if _end > 2.2: _close(g.result)
	else: g.step(dt, i)
	_c.queue_redraw()
const W := Vector2(1000, 600)            # every game thinks in this space
func _zoom() -> float: return minf(_c.size.x / (W.x + 60), _c.size.y / (W.y + 150))
func _origin() -> Vector2: return (_c.size - W * _zoom()) / 2 + Vector2(0, 26 * _zoom())
func _draw() -> void:
	if not on: return
	var z := _zoom(); var F := Style.font(true, 800); _c.draw_rect(Rect2(Vector2.ZERO, _c.size), Color(Style.INK, 0.94)); _c.draw_set_transform(_origin(), 0, Vector2(z, z)); g.draw(_c)
	_c.draw_string(F, Vector2(0, -34), LIST[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Style.MARI); _c.draw_string(F, Vector2(300, -36), g.line, HORIZONTAL_ALIGNMENT_RIGHT, 700, 22, Style.CREAM)
	_c.draw_string(Style.font(), Vector2(0, W.y + 34), KEYS[id] + "   Esc or F: stop.", HORIZONTAL_ALIGNMENT_LEFT, 1000, 19, Style.DIM)
	if g.over: _c.draw_style_box(Style.box(Color(Style.PLUM, 0.96), 10, 0), Rect2(280, 240, 440, 110)); _c.draw_string(F, Vector2(280, 310), "You win!" if g.result > 0.9 else ("A draw" if g.result > 0.4 else "%s wins" % who), HORIZONTAL_ALIGNMENT_CENTER, 440, 42, Style.MARI)
	_c.draw_set_transform(Vector2.ZERO)

class Game extends RefCounted:
	var s: Sport; var skill := 0.5; var over := false; var result := 0.0; var line := ""
	func start() -> void: pass
	func step(_dt: float, _i: Dictionary) -> void: pass
	func draw(_c: Control) -> void: pass
	func end(r: float) -> void: over = true; result = r; Sfx.play("complete" if r > 0.9 else "fail", -8)

## Chess with the full rules except taking in passing. You have white. The other side looks two or three moves ahead, one of its moves a frame.
class Chess extends Game:
	const VAL := {"p": 100, "n": 310, "b": 325, "r": 500, "q": 900, "k": 20000}
	const SIGN := {"k": "♚", "q": "♛", "r": "♜", "b": "♝", "n": "♞", "p": "♟"}
	const KN := [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]]
	const DG := [[1, 1], [1, -1], [-1, 1], [-1, -1]]
	const ST := [[1, 0], [-1, 0], [0, 1], [0, -1]]
	var b: Array = []; var white := true; var pick := -1; var may: Array = []; var last: Array = [-1, -1]; var moved := {}; var todo: Array = []; var best := []; var bs := -INF; var plies := 0; var quiet := 0; var wait := 0.0
	func start() -> void:
		b.resize(64); b.fill(""); var back := "rnbqkbnr"; for x in 8: b[x] = back[x]; b[8 + x] = "p"; b[48 + x] = "P"; b[56 + x] = back[x].to_upper()
		line = "Your move"
	static func side(q: String) -> int: return 0 if q == "" else (1 if q == q.to_upper() else -1)
	func moves(B: Array, w: bool, only_hits := false) -> Array:
		var o := []; var me := 1 if w else -1
		for i in 64:
			var q: String = B[i]; if side(q) != me: continue
			var x := i % 8; var y := i / 8
			match q.to_lower():
				"p":
					var d := -me; var y1 := y + d; if y1 < 0 or y1 > 7: continue
					if not only_hits and B[y1 * 8 + x] == "": o.append([i, y1 * 8 + x]); if y == (6 if w else 1) and B[(y + 2 * d) * 8 + x] == "": o.append([i, (y + 2 * d) * 8 + x])
					for dx in [-1, 1]: if x + dx >= 0 and x + dx < 8 and side(B[y1 * 8 + x + dx]) == -me: o.append([i, y1 * 8 + x + dx])
				"n", "k":
					for d in (KN if q.to_lower() == "n" else DG + ST):
						var a: int = x + d[0]; var c: int = y + d[1]; if a < 0 or a > 7 or c < 0 or c > 7: continue
						var t := side(B[c * 8 + a]); if t == -me or t == 0 and not only_hits: o.append([i, c * 8 + a])
				_:
					for d in (DG if q.to_lower() == "b" else (ST if q.to_lower() == "r" else DG + ST)):
						var a: int = x + d[0]; var c: int = y + d[1]
						while a >= 0 and a < 8 and c >= 0 and c < 8:
							var t := side(B[c * 8 + a]); if t != me and (t != 0 or not only_hits): o.append([i, c * 8 + a])
							if t != 0: break
							a += d[0]; c += d[1]
		return o
	static func play(B: Array, m: Array) -> Array:
		var N := B.duplicate(); var q: String = N[m[0]]; N[m[1]] = q; N[m[0]] = ""
		if q == "P" and m[1] < 8: N[m[1]] = "Q"
		elif q == "p" and m[1] > 55: N[m[1]] = "q"
		if q.to_lower() == "k" and absi(m[1] - m[0]) == 2: var r: int = (m[1] + 1) if m[1] > m[0] else (m[1] - 2); N[(m[0] + m[1]) / 2] = N[r]; N[r] = ""
		return N
	## Is square k attacked by white (w) or black?
	static func hit_by(B: Array, k: int, w: bool) -> bool:
		var me := 1 if w else -1; var x := k % 8; var y := k / 8
		for d in KN: var a: int = x + d[0]; var c: int = y + d[1]; if a >= 0 and a < 8 and c >= 0 and c < 8 and B[c * 8 + a] == ("N" if w else "n"): return true
		for dx in [-1, 1]: var c := y + me; if x + dx >= 0 and x + dx < 8 and c >= 0 and c < 8 and B[c * 8 + x + dx] == ("P" if w else "p"): return true
		for set_ in [[DG, "b"], [ST, "r"]]:
			for d in set_[0]:
				var a: int = x + d[0]; var c: int = y + d[1]; var n := 1
				while a >= 0 and a < 8 and c >= 0 and c < 8:
					var q: String = B[c * 8 + a]; if q != "":
						if side(q) == me and (q.to_lower() == set_[1] or q.to_lower() == "q" or n == 1 and q.to_lower() == "k"): return true
						break
					a += d[0]; c += d[1]; n += 1
		return false
	static func check(B: Array, w: bool) -> bool: return hit_by(B, B.find("K" if w else "k"), not w)
	func legal(w: bool) -> Array:
		var o := moves(b, w).filter(func(m): return not check(play(b, m), w)); var k := 60 if w else 4; if moved.has(k) or b[k] != ("K" if w else "k") or check(b, w): return o
		for r in [[k + 3, [k + 1, k + 2]], [k - 4, [k - 1, k - 2, k - 3]]]:
			if moved.has(r[0]) or b[r[0]] != ("R" if w else "r") or r[1].any(func(q): return b[q] != "") or hit_by(b, r[1][0], not w) or hit_by(b, r[1][1], not w): continue
			o.append([k, r[1][1]])
		return o
	static func worth(B: Array) -> int:
		var v := 0
		for i in 64:
			var q: String = B[i]; if q == "": continue
			var x := i % 8; var y := i / 8; var l := q.to_lower(); var me := side(q); var c := 14 - int(absf(x - 3.5) + absf(y - 3.5)) * 3; var a: int = VAL[l]
			match l:
				"p": a += (6 - y if me > 0 else y - 1) * 8 + (c if x in [3, 4] else 0)
				"n", "b": a += c * 2
				"k": a -= c * 2
				"q": a += c / 3
			v += a * me
		return v
	func look(B: Array, w: bool, deep: int, lo: int, hi: int) -> int:
		if deep <= 0: return worth(B) * (1 if w else -1)
		var L := moves(B, w, deep == 1 and skill < 0.35); L.sort_custom(func(p, q): return VAL.get(str(B[p[1]]).to_lower(), 0) > VAL.get(str(B[q[1]]).to_lower(), 0)); var top := -99999; if L.is_empty(): return worth(B) * (1 if w else -1)
		for m in L:
			if str(B[m[1]]).to_lower() == "k": return 15000 + deep
			var v := -look(play(B, m), not w, deep - 1, -hi, -lo); top = maxi(top, v); lo = maxi(lo, v); if lo >= hi: break
		return top
	func go(m: Array) -> void:
		var hit_: bool = b[m[1]] != ""; quiet = 0 if hit_ or str(b[m[0]]).to_lower() == "p" else quiet + 1; b = play(b, m); moved[m[0]] = true; moved[m[1]] = true; last = m; white = not white; pick = -1; may = []; plies += 1; Sfx.play("coin" if hit_ else "click", -10)
		var L := legal(white); var ch := check(b, white); line = ("Check! " if ch else "") + ("Your move" if white else "%s thinks..." % s.who)
		if L.is_empty(): line = "Checkmate" if ch else "Stalemate"; end((0.0 if white else 1.0) if ch else 0.5); return
		if quiet >= 100 or b.filter(func(q): return q != "").size() == 2: line = "Nobody can win"; end(0.5); return
		if not white: todo = L; todo.shuffle(); best = []; bs = -INF; wait = 0.5
	func step(dt: float, i: Dictionary) -> void:
		if white:
			if not i.hit: return
			var q := Vector2i(((i.m as Vector2) - Vector2(200, 0)) / 75.0); if q.x < 0 or q.y < 0 or q.x > 7 or q.y > 7 or i.m.x < 200 or i.m.y < 0: return
			var k := q.y * 8 + q.x; for m in may: if m[1] == k: go(m); return
			pick = k if side(b[k]) == 1 else -1; may = legal(true).filter(func(m): return m[0] == pick); return
		wait -= dt; if todo.size() > 0:
			var m: Array = todo.pop_back(); var v := float(-look(play(b, m), true, 1 if skill < 0.6 else 2, -99999, 99999)) + randf() * lerpf(140.0, 6.0, skill); if v > bs: bs = v; best = m
		elif wait <= 0: go(best)
	func draw(c: Control) -> void:
		var F := Style.font(); var ch := -1; if check(b, white): ch = b.find("K" if white else "k")
		for k in 64:
			var r := Rect2(200 + (k % 8) * 75, (k / 8) * 75, 75, 75); c.draw_rect(r, Color(0.86, 0.76, 0.58) if (k % 8 + k / 8) % 2 == 0 else Color(0.48, 0.31, 0.20)); if k in last: c.draw_rect(r, Color(0.95, 0.75, 0.15, 0.35))
			if k == pick: c.draw_rect(r, Color(0.2, 0.7, 0.6, 0.55))
			if k == ch: c.draw_rect(r, Color(0.9, 0.15, 0.1, 0.5))
			if b[k] != "": _piece(c, r.position + Vector2(37.5, 40), b[k])
		for m in may: c.draw_circle(Vector2(200 + (m[1] % 8) * 75 + 37.5, (m[1] / 8) * 75 + 37.5), 10, Color(0.1, 0.55, 0.45, 0.85))
		for x in 8: c.draw_string(F, Vector2(200 + x * 75 + 4, 596), "abcdefgh"[x], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 0.12, 0.08)); c.draw_string(F, Vector2(204, x * 75 + 16), str(8 - x), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 0.12, 0.08))
	## The pieces are drawn from simple shapes, so no font has to hold them.
	func _piece(c: Control, o: Vector2, q: String) -> void:
		var w := side(q) == 1; var a := Color(0.97, 0.95, 0.88) if w else Color(0.13, 0.11, 0.12); var e := Color(0.25, 0.18, 0.12) if w else Color(0.70, 0.62, 0.50); var P := func(L: Array) -> void: var v := PackedVector2Array(L.map(func(t): return o + Vector2(t[0], t[1]))); c.draw_colored_polygon(v, a); v.append(v[0]); c.draw_polyline(v, e, 2.0, true)
		var ball := func(x: float, y: float, r: float) -> void: c.draw_circle(o + Vector2(x, y), r, a); c.draw_arc(o + Vector2(x, y), r, 0, TAU, 20, e, 2.0, true)
		match q.to_lower():
			"p": P.call([[-13, 24], [-6, 2], [6, 2], [13, 24]]); ball.call(0, -6, 9)
			"r": P.call([[-17, 24], [-12, -8], [-16, -8], [-16, -22], [-9, -22], [-9, -16], [-4, -16], [-4, -22], [4, -22], [4, -16], [9, -16], [9, -22], [16, -22], [16, -8], [12, -8], [17, 24]])
			"n": P.call([[-15, 24], [-10, 4], [-3, -4], [-15, 2], [-19, -6], [-6, -20], [0, -28], [4, -20], [14, -10], [17, 24]]); c.draw_circle(o + Vector2(-3, -13), 2.2, e)
			"b": P.call([[-15, 24], [-6, 8], [-11, -6], [0, -26], [11, -6], [6, 8], [15, 24]]); ball.call(0, -27, 4); c.draw_line(o + Vector2(0, -16), o + Vector2(0, -2), e, 2.0)
			"q": P.call([[-16, 24], [-21, -16], [-9, 0], [0, -24], [9, 0], [21, -16], [16, 24]]); for t in [[-21, -18], [0, -26], [21, -18]]: ball.call(t[0], t[1], 4)
			"k": P.call([[-16, 24], [-20, -4], [-8, -12], [0, -6], [8, -12], [20, -4], [16, 24]]); c.draw_line(o + Vector2(0, -30), o + Vector2(0, -8), a, 7); c.draw_line(o + Vector2(-8, -23), o + Vector2(8, -23), a, 7); c.draw_line(o + Vector2(0, -29), o + Vector2(0, -9), e, 2); c.draw_line(o + Vector2(-7, -23), o + Vector2(7, -23), e, 2)

## Round things on a flat board: pool on cloth, carrom on powdered wood. They push each other by their weight and speed.
class Discs extends Game:
	var carrom := false; var R := Rect2(60, 60, 880, 480); var L: Array = []; var holes: Array = []; var hr := 26.0; var me := true; var aim := 0.0; var pow_ := 0.0; var pulling := false; var rolling := false; var pot: Array = []; var foul := false; var sx := 0.5; var think := 0.0; var mine := {true: 1, false: 2}; var drag := 0.55
	func start() -> void:
		if carrom:
			R = Rect2(230, 30, 540, 540); hr = 24; drag = 0.75; for x in [0, 1]: for y in [0, 1]: holes.append(R.position + Vector2(20 + x * 500, 20 + y * 500))
			var c := R.get_center(); _add(c, 13, 3); for k in 6: _add(c + Vector2.from_angle(k * TAU / 6) * 27.5, 13, 1 + k % 2); _add(c + Vector2.from_angle(k * TAU / 6 + 0.52) * 49, 13, 2 - k % 2)
			L.push_front({"p": Vector2.ZERO, "v": Vector2.ZERO, "r": 17.0, "k": 0, "m": 1.8}); _place()
		else:
			for x in [0.0, 0.5, 1.0]: for y in [0.0, 1.0]: holes.append(R.position + Vector2(x * R.size.x, y * R.size.y) + Vector2((0.5 - x) * 10, (0.5 - y) * (10 if x != 0.5 else -8)))
			_add(R.position + Vector2(220, 240), 13, 0); var n := 0; var kinds := [1, 2, 1, 1, 3, 2, 2, 1, 2, 1, 2, 1, 2, 2, 1]
			for a in 5: for k in a + 1: _add(R.position + Vector2(620 + a * 23.2, 240 + (k - a / 2.0) * 26.8), 13, kinds[n]); n += 1
		line = "You: %s.  Your turn" % ("white" if carrom else "red")
	func _add(p: Vector2, r: float, k: int) -> void: L.append({"p": p, "v": Vector2.ZERO, "r": r, "k": k, "m": 1.0})
	func _place() -> void:
		var y := R.end.y - 82 if me else R.position.y + 82
		for i in 40:
			L[0].p = Vector2(lerpf(R.position.x + 95, R.end.x - 95, sx), y); if L.slice(1).all(func(b): return b.p.distance_to(L[0].p) > b.r + 17.5): return
			sx = fposmod(sx + 0.05, 1.0)
	func shoot(d: Vector2, p: float) -> void: L[0].v = d.normalized() * lerpf(120, 1500 if not carrom else 1300, p); rolling = true; pot = []; foul = false; Sfx.play("ball", -10)
	func physics(dt: float) -> bool:
		var any := false; var n := maxi(1, ceili(dt / 0.004)); var h := dt / n
		for t in n:
			for b in L:
				if b.v == Vector2.ZERO: continue
				b.p += b.v * h; var sp: float = b.v.length(); sp = maxf(0.0, sp - (70.0 + sp * drag) * h); b.v = b.v.normalized() * sp if sp > 4.0 else Vector2.ZERO; any = any or b.v != Vector2.ZERO
				var gone := false; for q in holes: if b.p.distance_to(q) < hr - (3 if b.k == 0 else 0): gone = true
				if gone: pot.append(b); continue
				for a in [0, 1]:
					if b.p[a] < R.position[a] + b.r: b.p[a] = R.position[a] + b.r; b.v[a] = absf(b.v[a]) * 0.82
					elif b.p[a] > R.end[a] - b.r: b.p[a] = R.end[a] - b.r; b.v[a] = -absf(b.v[a]) * 0.82
			for b in pot: if b in L: L.erase(b); Sfx.play("coin", -12)
			for i in L.size(): for j in range(i + 1, L.size()):
				var a: Dictionary = L[i]; var b: Dictionary = L[j]; var d: Vector2 = b.p - a.p; var l := d.length(); if l >= a.r + b.r or l < 0.01: continue
				var u := d / l; var over_: float = (a.r + b.r - l); var ms: float = a.m + b.m; a.p -= u * over_ * b.m / ms; b.p += u * over_ * a.m / ms; var vn: float = (a.v - b.v).dot(u); if vn <= 0: continue
				var im: float = 1.94 * vn / (1.0 / a.m + 1.0 / b.m); a.v -= u * im / a.m; b.v += u * im / b.m; any = true
		return any
	func left(k: int) -> int: return L.filter(func(b): return b.k == k).size()
	func after() -> void:
		rolling = false; var own: int = mine[me]; var good := pot.any(func(b): return b.k == own); foul = pot.any(func(b): return b.k == 0); var black := pot.any(func(b): return b.k == 3)
		if foul: L.push_front({"p": R.position + Vector2(220, 240), "v": Vector2.ZERO, "r": 17.0 if carrom else 13.0, "k": 0, "m": 1.8 if carrom else 1.0})
		if foul and not carrom:
			for i in 60:
				if L.slice(1).all(func(b): return b.p.distance_to(L[0].p) > 27): break
				L[0].p = R.position + Vector2(randf_range(60, 300), randf_range(60, 420))
		if black and not carrom: end((1.0 if me else 0.0) if left(own) == 0 and not foul else (0.0 if me else 1.0)); line = "The black is down"; return
		if carrom and (left(1) == 0 or left(2) == 0): end(1.0 if left(1) == 0 else 0.0); line = "The board is clear"; return
		if carrom and black and not good and not foul: good = true
		if not good or foul: me = not me
		if carrom: sx = 0.5; _place()
		pow_ = 0; think = randf_range(0.7, 1.3); line = ("Foul! " if foul else "") + "%s.  You %d, %s %d left" % ["Your turn" if me else s.who + "'s turn", left(1), s.who, left(2)]
	## The best shot: a piece, a pocket behind it, and nothing in between.
	func plan() -> Array:
		var own: int = mine[me]; var best := []; var bv := -INF; var all := L.slice(1).filter(func(b): return b.k == own or b.k == 3 and (carrom or left(own) == 0)); var spots: Array = [L[0].p]; if carrom: spots = []; for i in 9: spots.append(Vector2(lerpf(R.position.x + 95, R.end.x - 95, i / 8.0), L[0].p.y))
		for c0: Vector2 in spots:
			if carrom and L.slice(1).any(func(b): return b.p.distance_to(c0) < b.r + 18): continue
			for b in all: for q: Vector2 in holes:
				var to: Vector2 = (q - b.p).normalized(); var ghost: Vector2 = b.p - to * (b.r + L[0].r); var d := ghost - c0; var cut := d.normalized().dot(to); if cut < 0.25: continue
				var v: float = cut * 2.0 - d.length() / 900.0 - b.p.distance_to(q) / 700.0; if _blocked(c0, ghost, L[0].r, b) or _blocked(b.p, q, b.r, b): v -= 2.0
				if v > bv: bv = v; best = [d.normalized(), clampf((d.length() + b.p.distance_to(q) * 1.6 / maxf(0.35, cut)) / 1500.0 + 0.16, 0.2, 0.9), c0]
		return best
	func _blocked(a: Vector2, b: Vector2, r: float, but: Dictionary) -> bool: return L.slice(1).any(func(q): return q != but and Geometry2D.get_closest_point_to_segment(q.p, a, b).distance_to(q.p) < q.r + r - 2)
	func step(dt: float, i: Dictionary) -> void:
		if rolling:
			if not physics(dt): after()
			return
		if me:
			if carrom and not pulling and i.x != 0: sx = clampf(sx + i.x * dt * 0.6, 0, 1); _place()
			if not pulling: aim = (i.m - L[0].p).angle()
			if i.hit: pulling = true; pow_ = 0.0
			if pulling and i.down: pow_ = minf(1.0, pow_ + dt * 0.8)
			if pulling and not i.down: pulling = false; shoot(Vector2.from_angle(aim), maxf(0.05, pow_))
			return
		think -= dt; if think > 0: return
		var q := plan(); if q.is_empty(): shoot(Vector2.from_angle(randf() * TAU), 0.5); return
		if carrom: L[0].p = q[2]
		shoot((q[0] as Vector2).rotated(randfn(0, lerpf(0.055, 0.006, skill))), q[1])
	func draw(c: Control) -> void:
		c.draw_style_box(Style.box(Color(0.34, 0.19, 0.10), 14, 0), R.grow(26)); c.draw_rect(R, Color(0.90, 0.76, 0.52) if carrom else Color(0.06, 0.38, 0.26)); for q in holes: c.draw_circle(q, hr, Color(0.03, 0.03, 0.03))
		if carrom:
			var o := R.get_center(); c.draw_arc(o, 66, 0, TAU, 50, Color(0.35, 0.1, 0.08), 2, true); for y in [R.position.y + 82, R.end.y - 82]: for d in [-17, 17]: c.draw_line(Vector2(R.position.x + 95, y + d), Vector2(R.end.x - 95, y + d), Color(0.35, 0.1, 0.08), 1.5)
		var C := [Color(0.98, 0.97, 0.92), Color(0.80, 0.10, 0.10), Color(0.95, 0.75, 0.10), Color(0.05, 0.05, 0.06)] if not carrom else [Color(0.93, 0.93, 0.98), Color(0.96, 0.92, 0.80), Color(0.12, 0.11, 0.11), Color(0.80, 0.08, 0.14)]
		for b in L: c.draw_circle(b.p + Vector2(2, 3), b.r, Color(0, 0, 0, 0.3)); c.draw_circle(b.p, b.r, C[b.k]); c.draw_circle(b.p - Vector2(4, 4), b.r * 0.28, Color(1, 1, 1, 0.35)); if carrom: c.draw_arc(b.p, b.r * 0.6, 0, TAU, 20, Color(0.4, 0.3, 0.2, 0.6), 1.5, true)
		if me and not rolling:
			var d := Vector2.from_angle(aim); var p: Vector2 = L[0].p; c.draw_dashed_line(p + d * 20, p + d * 420, Color(1, 1, 1, 0.55), 1.5, 8); if not carrom: c.draw_line(p - d * (22 + pow_ * 70), p - d * (300 + pow_ * 70), Color(0.75, 0.55, 0.30), 6)
			c.draw_rect(Rect2(20, 540 - 480 * pow_, 14, 480 * pow_), Style.MARI if pow_ < 0.8 else Style.VERM); c.draw_rect(Rect2(20, 60, 14, 480), Style.DIM, false, 1)

## Ten pins, five frames. The ball curves by its spin; pins push pins.
class Bowls extends Game:
	var x := 0.0; var aim := 0.0; var pw := 0.0; var spin := 0.0; var ball := {}; var pins: Array = []; var rolls: Array = [[], []]; var me := true; var frame := 0; var t := 0.0; var pulling := false; var think := 1.0; var first := 10
	func start() -> void: _rack(); line = "Frame 1 of 5.  Your ball"
	func _rack() -> void:
		pins = []; for a in 4: for k in a + 1: pins.append({"p": Vector2(790 + a * 42, 300 + (k - a / 2.0) * 48), "v": Vector2.ZERO, "up": true})
		first = 10
	func throw(at: float, a: float, p: float, sp: float) -> void: ball = {"p": Vector2(60, 300 + at * 90), "v": Vector2.from_angle(a) * lerpf(330, 760, p), "s": sp * 130.0}; t = 0; Sfx.play("ball", -8)
	func roll(dt: float) -> bool:
		t += dt; var n := 4; var h := dt / n
		for q in n:
			if ball.size() > 0:
				ball.v.y += ball.s * h * (1.0 if absf(ball.p.y - 300) < 118 else 0.0); ball.p += ball.v * h; if absf(ball.p.y - 300) > 118: ball.v.y = 0; ball.p.y = 300 + signf(ball.p.y - 300) * 132; ball.s = 0.0      # in the gutter
				for p in pins: var d: Vector2 = p.p - ball.p; if p.up and absf(ball.p.y - 300) < 122 and d.length() < 34: var u := d.normalized(); p.up = false; p.v = u * ball.v.length() * 0.95; ball.v -= u * ball.v.length() * 0.10; Sfx.play("hit", -12)
			for p in pins:
				if p.v == Vector2.ZERO: continue
				p.p += p.v * h; p.v *= 1.0 - 2.2 * h; if p.v.length() < 12: p.v = Vector2.ZERO
				for o in pins: if o != p and o.up and o.p.distance_to(p.p) < 25: var u: Vector2 = (o.p - p.p).normalized(); o.up = false; o.v = u * p.v.length() * 0.8; p.v = p.v.bounce(u) * 0.5; Sfx.play("hit", -14)
		return t < 1.0 or ball.p.x < 1040 and ball.v.length() > 60 and t < 5.0 or pins.any(func(p): return p.v.length() > 60) and t < 6.0
	static func score(L: Array) -> int:
		var s := 0; var i := 0
		for f in 5:
			if i >= L.size(): break
			if L[i] == 10: s += 10 + _g(L, i + 1) + _g(L, i + 2); i += 1
			elif _g(L, i) + _g(L, i + 1) == 10: s += 10 + _g(L, i + 2); i += 2
			else: s += _g(L, i) + _g(L, i + 1); i += 2
		return s
	static func _g(L: Array, i: int) -> int: return int(L[i]) if i < L.size() else 0
	func fell() -> void:
		var up := pins.filter(func(p): return p.up).size(); var n := first - up; first = up; var R: Array = rolls[0 if me else 1]; R.append(n); ball = {}; pins = pins.filter(func(p): return p.up); second = not second; var strike := second and n == 10
		if strike and frame < 4: second = false
		var done := not second; if frame == 4: extra += 1; var a := R.slice(R.size() - extra); done = extra >= 3 or extra == 2 and a[0] + a[1] < 10; if not done and up == 0: _rack()
		var word := "STRIKE! " if n == 10 and first == 0 else ("Spare! " if up == 0 else "%d pins. " % n)
		if done:
			second = false; extra = 0; _rack(); if not me: frame += 1
			me = not me; if frame > 4: line = "You %d, %s %d" % [score(rolls[0]), s.who, score(rolls[1])]; end(1.0 if score(rolls[0]) > score(rolls[1]) else (0.5 if score(rolls[0]) == score(rolls[1]) else 0.0)); return
		line = word + "Frame %d of 5.  %s   You %d, %s %d" % [frame + 1, "Your ball" if me else s.who, score(rolls[0]), s.who, score(rolls[1])]; think = 1.2; pw = 0
	var second := false; var extra := 0
	func step(dt: float, i: Dictionary) -> void:
		if ball.size() > 0:
			if not roll(dt): fell()
			return
		if me:
			if not pulling: x = clampf(x + i.x * dt * 1.2, -1, 1); aim = clampf((i.m - Vector2(60, 300 + x * 90)).angle(), -0.22, 0.22)
			spin = clampf(spin + i.y * dt * 1.5, -1, 1); if i.hit: pulling = true; pw = 0
			if pulling and i.down: pw = minf(1, pw + dt * 0.9)
			if pulling and not i.down: pulling = false; throw(x, aim, pw, spin)
			return
		think -= dt; if think <= 0:
			var q := pins.filter(func(p): return p.up); var to: Vector2 = Vector2(790, 312) if q.size() == 10 else q[0].p; var from := Vector2(60, 300); throw(0, (to - from).angle() + randfn(0, lerpf(0.05, 0.008, skill)), 0.8, 0)
	func draw(c: Control) -> void:
		c.draw_rect(Rect2(40, 160, 960, 280), Color(0.16, 0.13, 0.12)); c.draw_rect(Rect2(40, 182, 960, 236), Color(0.80, 0.60, 0.36)); for k in 12: c.draw_line(Vector2(40, 182 + k * 19.7), Vector2(1000, 182 + k * 19.7), Color(0.62, 0.44, 0.25, 0.5), 1); for n in 5: c.draw_colored_polygon(PackedVector2Array([Vector2(330, 250 + n * 25), Vector2(316, 244 + n * 25), Vector2(316, 256 + n * 25)]), Color(0.3, 0.15, 0.1))
		for p in pins:
			if p.up: c.draw_circle(p.p + Vector2(3, 4), 13, Color(0, 0, 0, 0.3)); c.draw_circle(p.p, 13, Color(0.97, 0.96, 0.92)); c.draw_arc(p.p, 8, 0, TAU, 18, Color(0.8, 0.1, 0.1), 2.5, true)
			elif p.v != Vector2.ZERO: var d: Vector2 = p.v.normalized(); c.draw_line(p.p - d * 14, p.p + d * 14, Color(0.97, 0.96, 0.92), 13)
		if ball.size() > 0: c.draw_circle(ball.p, 21, Color(0.10, 0.16, 0.45)); c.draw_circle(ball.p - Vector2(6, 6), 5, Color(1, 1, 1, 0.3))
		elif me:
			var o := Vector2(60, 300 + x * 90); c.draw_circle(o, 21, Color(0.10, 0.16, 0.45)); c.draw_dashed_line(o, o + Vector2.from_angle(aim) * 380, Color(1, 1, 1, 0.7), 2, 10); c.draw_rect(Rect2(40, 480, 300 * pw, 14), Style.MARI); c.draw_rect(Rect2(40, 480, 300, 14), Style.DIM, false, 1); c.draw_string(Style.font(), Vector2(40, 530), "Spin %+.1f" % spin, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.CREAM)
		for k in 2: c.draw_string(Style.font(), Vector2(40, 60 + k * 34), "%s:  %s   = %d" % ["You" if k == 0 else s.who, "  ".join(rolls[k].map(func(n): return "X" if n == 10 else str(n))), score(rolls[k])], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.CREAM)

## Six arrows each. The arm sways, the wind pushes, a long hold tires.
class Bow extends Game:
	var a := Vector2(500, 300); var hold_ := 0.0; var drawn := false; var wind := 0.0; var shots: Array = [[], []]; var me := true; var think := 1.0; var t := 0.0; var fly := 0.0; var pend := Vector2.ZERO; var marks: Array = []
	func start() -> void: _wind(); line = "Six arrows each.  Your turn"
	func _wind() -> void: wind = randf_range(-1, 1)
	static func points(p: Vector2) -> int: var d := p.distance_to(Vector2(500, 300)); return 0 if d > 230 else 10 - int(d / 23.0)
	func loose(p: Vector2, pull: float) -> void: pend = p + Vector2(wind * 60.0, (1.0 - pull) * 110.0); fly = 0.45; Sfx.play("jump", -8)
	func step(dt: float, i: Dictionary) -> void:
		t += dt
		if fly > 0:
			fly -= dt; if fly > 0: return
			var n := points(pend); shots[0 if me else 1].append(n); marks.append([pend, me]); Sfx.play("hit" if n > 0 else "fail", -10); me = not me; _wind(); think = 1.3; var sum := func(k: int) -> int: return shots[k].reduce(func(x, y): return x + y, 0)
			line = "%d points.  You %d, %s %d.  Wind %s %d" % [n, sum.call(0), s.who, sum.call(1), "from the left" if wind > 0 else "from the right", int(absf(wind) * 10)]
			if shots[1].size() >= 6: end(1.0 if sum.call(0) > sum.call(1) else (0.5 if sum.call(0) == sum.call(1) else 0.0))
			return
		if me:
			hold_ = hold_ + dt if i.down else 0.0; var sw := lerpf(26, 7, clampf(hold_ / 1.2, 0, 1)) + maxf(0, hold_ - 3.0) * 14.0; a = a.lerp(i.m, minf(1, dt * 6)) + Vector2(sin(t * 2.1) + sin(t * 5.3) * 0.5, cos(t * 1.7) + sin(t * 4.1) * 0.5) * sw * dt * 3.0
			if i.down: drawn = true; pull_ = clampf(hold_ / 1.2, 0, 1)
			elif drawn: drawn = false; loose(a, pull_)
			return
		think -= dt; if think <= 0: loose(Vector2(500 - wind * 60.0, 300) + Vector2(randfn(0, 1), randfn(0, 1)) * lerpf(75, 18, skill), 1.0)
	var pull_ := 0.0
	func draw(c: Control) -> void:
		var C := [Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.13), Color(0.15, 0.45, 0.75), Color(0.80, 0.12, 0.10), Color(0.96, 0.80, 0.15)]; c.draw_rect(Rect2(0, 0, 1000, 600), Color(0.45, 0.62, 0.40)); c.draw_rect(Rect2(0, 0, 1000, 210), Color(0.65, 0.80, 0.92)); for x in [350, 650]: c.draw_line(Vector2(x, 560), Vector2(500, 90), Color(0.35, 0.22, 0.12), 12)
		for k in 10: c.draw_circle(Vector2(500, 300), 230 - k * 23, C[k / 2]); c.draw_arc(Vector2(500, 300), 230 - k * 23, 0, TAU, 60, Color(0.4, 0.4, 0.4, 0.6), 1, true)
		for m in marks: c.draw_circle(m[0], 6, Color(0.1, 0.8, 0.3) if m[1] else Color(0.9, 0.5, 0.1)); c.draw_arc(m[0], 6, 0, TAU, 12, Color.BLACK, 1.5)
		c.draw_line(Vector2(500, 40), Vector2(500 + wind * 120, 40), Style.VERM, 6); c.draw_circle(Vector2(500 + wind * 120, 40), 9, Style.VERM)
		if me and fly <= 0: c.draw_arc(a, 16, 0, TAU, 24, Color.WHITE, 3, true); c.draw_line(a - Vector2(24, 0), a + Vector2(24, 0), Color.WHITE, 1.5); c.draw_line(a - Vector2(0, 24), a + Vector2(0, 24), Color.WHITE, 1.5); c.draw_arc(a, 24, -PI / 2, -PI / 2 + TAU * pull_ * float(drawn), 30, Style.MARI, 4, true)

## Two people and a net, seen from the side: badminton, table tennis, volleyball. First to seven.
class Rally extends Game:
	const K := {"badminton": {"g": 520.0, "drag": 1.5, "net": 150.0, "top": 640.0, "reach": 78.0, "run": 330.0, "left": 110.0}, "tabletennis": {"g": 900.0, "drag": 0.12, "net": 30.0, "top": 620.0, "reach": 90.0, "run": 420.0, "left": 210.0, "table": 78.0}, "volleyball": {"g": 560.0, "drag": 0.18, "net": 210.0, "top": 640.0, "reach": 74.0, "run": 300.0, "left": 60.0}}
	const FLOOR := 540.0
	var kind := "badminton"; var q := {}; var p := [Vector2(250, 0), Vector2(750, 0)]; var vy := [0.0, 0.0]; var ball := Vector2.ZERO; var v := Vector2.ZERO; var pts := [0, 0]; var serve := 0; var live := false; var pause := 0.8; var bounced := 0; var last := 0; var touch := 0; var swing := [0.0, 0.0]; var miss := 0.0; var gap := 0.0
	func start() -> void: q = K[kind]; _ready_()
	func base() -> float: return FLOOR - float(q.get("table", 0.0))
	func _ready_() -> void: live = false; pause = 0.9; bounced = 0; touch = 0; p[0] = Vector2(250 if kind != "tabletennis" else 190, 0); p[1] = Vector2(750 if kind != "tabletennis" else 810, 0); v = Vector2.ZERO; ball = Vector2(p[serve].x + (30 if serve == 0 else -30), FLOOR - 120 if kind != "tabletennis" else base() - 70); line = "You %d, %s %d.  %s" % [pts[0], s.who, pts[1], "Your serve: click" if serve == 0 else ""]
	## Where will it come down, and when? Followed step by step, like the ball itself.
	func lands(at: Vector2, w: Vector2, y: float) -> Vector2:
		var t := 0.0; while t < 3.0: w.y += q.g * 0.02; w -= w * q.drag * 0.02; at += w * 0.02; t += 0.02; if at.y >= y and w.y > 0: return Vector2(at.x, t)
		return Vector2(at.x, t)
	## Sends the ball to x so that it clears the net by some height.
	func strike(side_: int, x: float, high: float) -> void:
		var dir := 1.0 if side_ == 0 else -1.0; var y0 := ball.y; var top := minf(y0 - 20.0, base() - q.net - high); var bestv := Vector2(dir * 300, -300); var be := INF
		for up in range(4, 60, 2):
			var vy_ := -float(up) * 28.0 + 250.0
			for fx in range(2, 34):
				var w := Vector2(dir * fx * 42.0, vy_); var r := _try(ball, w); if r.x < 0: continue
				var e := absf(r.x - x) + absf(r.y - top) * 0.6; if e < be: be = e; bestv = w
		v = bestv; last = side_; bounced = 0; swing[side_] = 0.25; live = true; line = "You %d, %s %d" % [pts[0], s.who, pts[1]]; Sfx.play("bat" if kind != "volleyball" else "ball", -10, 1.3 if kind == "tabletennis" else 1.0)
	func _try(at: Vector2, w: Vector2) -> Vector2:      # [landing x, highest y] or -1 if the net stops it
		var hi := at.y; var t := 0.0; while t < 3.0:
			var was := at.x; w.y += q.g * 0.03; w -= w * q.drag * 0.03; at += w * 0.03; t += 0.03; hi = minf(hi, at.y); if (was - 500.0) * (at.x - 500.0) <= 0 and at.y > base() - q.net - 10: return Vector2(-1, 0)
			if at.y >= base() and w.y > 0: return Vector2(at.x, hi)
		return Vector2(-1, 0)
	func can(side_: int) -> bool:
		if not live or (last == side_ and (kind != "volleyball" or touch >= 3)) or (ball.x > 505) == (side_ == 0) or gap > 0: return false
		if kind == "tabletennis" and bounced < 1: return false
		return ball.distance_to(Vector2(p[side_].x, FLOOR - (95 if kind != "tabletennis" else 135) + p[side_].y)) < q.reach + (20 if kind == "volleyball" else 0)
	func hit(side_: int, aim: Vector2) -> void:
		gap = 0.22; if kind == "volleyball": touch = touch + 1 if last == side_ else 1; if touch < 3 and aim.y < 230 or touch < 3 and (aim.x < 500) == (side_ == 0): last = side_; v = Vector2(clampf((aim.x - ball.x) * 0.55, -220, 220), -560); swing[side_] = 0.25; live = true; Sfx.play("ball", -10); return
		var low: float = 560.0 if side_ == 0 else 60.0; var x := clampf(aim.x, low, low + 380.0); if kind == "tabletennis": x = clampf(x, 540.0 if side_ == 0 else 235.0, 765.0 if side_ == 0 else 460.0)
		strike(side_, x, clampf((400.0 - aim.y) * 0.5, 4, 190) if kind != "tabletennis" else clampf((400.0 - aim.y) * 0.2, 8, 60))
	func point(w: int) -> void:
		pts[w] += 1; serve = w; Sfx.play("coin" if w == 0 else "fail", -10); if pts[w] >= 7: line = "%d to %d" % [pts[0], pts[1]]; end(1.0 if w == 0 else 0.0); return
		_ready_()
	func step(dt: float, i: Dictionary) -> void:
		gap -= dt; for k in 2: swing[k] = maxf(0, swing[k] - dt); vy[k] += 1500 * dt; p[k].y = minf(0, p[k].y + vy[k] * dt); if p[k].y >= 0: vy[k] = 0
		var L0: float = q.left; p[0].x = clampf(p[0].x + i.x * q.run * dt, L0 - 60, 470 if kind != "tabletennis" else 235); if i.jump and p[0].y >= 0 and kind != "tabletennis": vy[0] = -520
		if not live:
			pause -= dt; ball.x = p[serve].x + (30 if serve == 0 else -30)
			if serve == 0 and i.hit and pause < 0.6: last = 1; strike(0, clampf(i.m.x, 640, 900) if kind != "tabletennis" else 680.0, 60 if kind != "tabletennis" else 30); touch = 0; miss = randf()
			elif serve == 1 and pause <= 0: strike(1, randf_range(120, 380) if kind != "tabletennis" else randf_range(260, 420), 70 if kind != "tabletennis" else 30); miss = randf(); touch = 0
			return
		if i.hit and can(0): hit(0, i.m); miss = randf()
		_rival(dt); var was := ball; v.y += q.g * dt; v -= v * q.drag * dt; ball += v * dt
		if (was.x - 500.0) * (ball.x - 500.0) <= 0 and ball.y > base() - q.net: point(1 - last); return
		if kind == "tabletennis":
			if ball.y >= base() - 5 and v.y > 0 and ball.x > 210 and ball.x < 790: var sd: int = 0 if ball.x < 500 else 1; ball.y = base() - 5; v.y = -absf(v.y) * 0.86; bounced += 1; Sfx.play("click", -12); if sd == last or bounced > 1: point(1 - last if sd == last else last); return
			if ball.y > FLOOR or ball.x < -40 or ball.x > 1040: point(last if bounced > 0 else 1 - last); return
		elif ball.y >= FLOOR - 6: var in_: bool = ball.x > q.left - 50 and ball.x < 1000 - q.left + 50; var sd: int = 0 if ball.x < 500 else 1; point((1 - sd) if in_ else 1 - last); return
		if ball.x < -80 or ball.x > 1080: point(1 - last)
	func _rival(dt: float) -> void:
		var home := 740.0 if kind != "tabletennis" else 830.0; var to := home; if (last == 0 or kind == "volleyball" and ball.x > 500) and ball.x + v.x > 420:
			var y := FLOOR - 100 if kind != "tabletennis" else base() - 40; var z := lands(ball, v, y); to = z.x + 12
			if kind == "tabletennis": to = 830.0
		var sp: float = q.run * lerpf(0.62, 1.05, skill); p[1].x = clampf(move_toward(p[1].x, to, sp * dt), 530 if kind != "tabletennis" else 765, 1000 - q.left + 60)
		if can(1) and (ball.y > FLOOR - 190 or kind == "tabletennis") and miss > lerpf(0.30, 0.05, skill):
			if kind == "volleyball" and touch < 2 or kind == "volleyball" and last == 0: hit(1, Vector2(randf_range(600, 760), 100) if last == 0 else Vector2(randf_range(80, 420), 420)); return
			hit(1, Vector2(randf_range(80, 440), randf_range(60, 420))); miss = 1.0
	func draw(c: Control) -> void:
		c.draw_rect(Rect2(-40, 0, 1080, 600), Color(0.55, 0.74, 0.90) if kind == "volleyball" else Color(0.13, 0.27, 0.26)); c.draw_rect(Rect2(-40, FLOOR, 1080, 60), Color(0.86, 0.74, 0.50) if kind == "volleyball" else Color(0.12, 0.42, 0.30))
		if kind == "tabletennis": c.draw_rect(Rect2(210, base(), 580, 12), Color(0.10, 0.28, 0.60)); c.draw_line(Vector2(210, base()), Vector2(790, base()), Color.WHITE, 3); for x in [260, 740]: c.draw_line(Vector2(x, base() + 12), Vector2(x, FLOOR), Color(0.2, 0.2, 0.22), 8)
		c.draw_line(Vector2(500, base()), Vector2(500, base() - q.net), Color(0.95, 0.95, 0.95), 4); for k in int(q.net / 14): c.draw_line(Vector2(496, base() - k * 14), Vector2(504, base() - k * 14), Color(1, 1, 1, 0.5), 1)
		for k in 2: _man(c, Vector2(p[k].x, FLOOR + p[k].y), k)
		c.draw_circle(Vector2(ball.x, base() - 2 if ball.x > 210 and ball.x < 790 else FLOOR - 2), 5, Color(0, 0, 0, 0.35))
		if kind == "badminton": var d := v.normalized() if v != Vector2.ZERO else Vector2.DOWN; var n := d.orthogonal(); c.draw_colored_polygon(PackedVector2Array([ball + d * 3, ball - d * 16 + n * 9, ball - d * 16 - n * 9]), Color(0.97, 0.97, 0.97)); c.draw_circle(ball + d * 4, 5, Color(0.9, 0.3, 0.2))
		else: c.draw_circle(ball, 6 if kind == "tabletennis" else 15, Color(1, 0.98, 0.9)); if kind == "volleyball": c.draw_arc(ball, 9, 0.4, 3.0, 12, Color(0.2, 0.3, 0.7), 3)
	func _man(c: Control, f: Vector2, k: int) -> void:
		var d := 1.0 if k == 0 else -1.0; var A := Color(0.95, 0.55, 0.12) if k == 0 else Color(0.20, 0.55, 0.85); var sk := Color(0.56, 0.37, 0.24); var hip := f + Vector2(0, -58); var ch := f + Vector2(4 * d, -104); var w: float = swing[k] / 0.25; var st := sin(f.x * 0.09) * 14
		c.draw_line(hip, f + Vector2(-9 + st, 0), Color(0.16, 0.17, 0.22), 11); c.draw_line(hip, f + Vector2(9 - st, 0), Color(0.16, 0.17, 0.22), 11); c.draw_line(hip, ch, A, 22); c.draw_circle(f + Vector2(5 * d, -128), 14, sk); c.draw_arc(f + Vector2(5 * d, -131), 13, PI, TAU, 14, Color(0.07, 0.06, 0.06), 7)
		var hand := ch + Vector2(d * 24, 12).lerp(Vector2(d * 16, -44), w); c.draw_line(ch + Vector2(0, -6), hand, sk, 8); if kind != "volleyball": c.draw_line(hand, hand + Vector2(d * 8, -16), Color(0.5, 0.3, 0.15), 4); c.draw_arc(hand + Vector2(d * 13, -30), 14 if kind == "badminton" else 11, 0, TAU, 20, Color(0.9, 0.9, 0.9) if kind == "badminton" else Color(0.8, 0.12, 0.1), 3 if kind == "badminton" else 11, true)
