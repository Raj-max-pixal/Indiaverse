class_name TempleSite extends Node3D
## A temple you walk into: slippers on the rack, the yard with the flag post, the hall of pillars, the bells, the line for darshan and the shrine with its priest.
## One stands in every city. The shape is worked out beside the game when you come near, so nothing stops while it is made.
const FAMOUS := ["chennai", "madurai", "kanchipuram", "thanjavur", "tirupati", "varanasi", "rameswaram", "tiruvannamalai", "tiruchirappalli", "udupi", "guruvayur", "srirangam", "palani", "mysuru", "puri"]
const GODS := {"ganesha": 0, "devi": 1, "shiva": 2}
## [god, name in the script of the state, name in English]
const NAMES := {
	"Tamil Nadu": [["ganesha", "அருள்மிகு செல்வ விநாயகர் திருக்கோயில்", "Selva Vinayagar Temple"], ["devi", "அருள்மிகு பூங்குழலி அம்மன் திருக்கோயில்", "Poonguzhali Amman Temple"], ["shiva", "அருள்மிகு மலைநாதர் திருக்கோயில்", "Malainathar Temple"]],
	"Puducherry": [["ganesha", "அருள்மிகு கடலோர விநாயகர் திருக்கோயில்", "Kadalora Vinayagar Temple"]],
	"Kerala": [["devi", "ശ്രീ പൂങ്കാവ് ഭഗവതി ക്ഷേത്രം", "Poonkavu Bhagavathi Temple"], ["shiva", "ശ്രീ പുഴയോരം മഹാദേവ ക്ഷേത്രം", "Puzhayoram Mahadeva Temple"]],
	"Karnataka": [["ganesha", "ಶ್ರೀ ಸಿರಿ ಗಣಪತಿ ದೇವಸ್ಥಾನ", "Siri Ganapathi Temple"], ["shiva", "ಶ್ರೀ ಬೆಟ್ಟದ ಈಶ್ವರ ದೇವಸ್ಥಾನ", "Bettada Eshwara Temple"]],
	"Andhra Pradesh": [["devi", "శ్రీ వెన్నెల అమ్మవారి ఆలయం", "Vennela Ammavari Temple"], ["ganesha", "శ్రీ సిరి వినాయక ఆలయం", "Siri Vinayaka Temple"]],
	"Telangana": [["devi", "శ్రీ బంగారు అమ్మవారి ఆలయం", "Bangaru Ammavari Temple"]],
	"Maharashtra": [["ganesha", "श्री आनंद गणेश मंदिर", "Anand Ganesh Mandir"]],
	"": [["shiva", "श्री शांति महादेव मंदिर", "Shanti Mahadev Mandir"], ["devi", "श्री ज्योति देवी मंदिर", "Jyoti Devi Mandir"], ["ganesha", "श्री मंगल गणेश मंदिर", "Mangal Ganesh Mandir"]]}
const LAYER := 1 << 9               # what stands under the roof: the sun does not reach it
const GAP := 0.62                   # metres from one person in the line to the next
const HH := 4.5                     # height of the hall
static var _stills: Array = []
var F: Fair
var s: Fair.Site
var main: Node
var kit: TempleKit
var god := "ganesha"
var name_ := ""
var local := ""
var famous := false
var yaw := 0.0
var top := 0.0                      # floor above the middle of the site
var down := 1.0                     # how far the ground lies under the floor at the gate
var stage := 0                      # 0 far, 1 being worked out, 2 stands
var line: Array = []                # [group, index] of everybody who waits, first one first
var groups: Array = []              # MultiMesh of each kind of body
var shift := 0.0
var joined := -1                    # your place in the line, -1 when you do not wait
var priest: Interior.Person
var leaver: Interior.Person
var bells: Array = []
var turns := 0.0                    # walked round the shrine, in full rounds
var prayed := 0
var _job := -1
var _t := 0.0
var _aarti := 12.0
var _ang := INF
var _rack: MeshInstance3D
var _bar := CollisionShape3D.new()
var _plate := Node3D.new()
var _snd := AudioStreamPlayer3D.new()
var _bellsnd := AudioStreamPlayer3D.new()
var _told := 0.0

static func book() -> Dictionary: return GameState.more.get_or_add("temple", {"bare": false, "day": -1, "gave": 0, "prasad": -1, "rounds": -1})
static func bare() -> bool: return GameState.more.has("temple") and bool(GameState.more.temple.get("bare", false))
static func make(F_: Fair, s_: Fair.Site) -> void: var c := TempleSite.new(); c.F = F_; c.s = s_; c.main = F_.main; c.name = "temple"; s_.add_child(c); c._plan()
## The temple of this place, or null.
static func here(m: Node) -> TempleSite: var q: Fair.Site = m.fair.site("temple"); return q.get_node_or_null("temple") if q else null
func at(x: float, z: float, y := 0.0) -> Vector3: return global_transform * Vector3(x, y, z)
func face(a: float) -> float: return wrapf(global_rotation.y + a, -PI, PI)
func inside(p: Vector3) -> bool: var q := global_transform.affine_inverse() * p; return absf(q.x) < 9.8 and q.z > -13.9 and q.z < 12.6 and q.y > -3.0 and q.y < 12.0

func _plan() -> void:
	var P := World.P; var id: String = P.id; var L: Array = NAMES.get(P.head.state, NAMES[""]); var q: Array = L[absi(hash(id)) % L.size()]; god = q[0]; local = q[1]; name_ = q[2]; famous = FAMOUS.any(func(n): return n in id.to_lower() or n in String(P.head.name).to_lower())
	var o := s.position; var e := P.nearest(o, 8, 3); if e[0] >= 0: var a: Array = P.along(e[0], e[1]); yaw = atan2(a[0].x - o.x, a[0].z - o.z)
	rotation.y = yaw; var B := Basis(Vector3.UP, yaw); var hi := -INF; for x in range(-10, 11, 2): for z in range(-14, 15, 2): var v := B * Vector3(x, 0, z); hi = maxf(hi, P.height(o.x + v.x, o.z + v.z) - o.y)
	top = hi + 0.16; position.y = top; var g := INF; for x in [-3.0, 0.0, 3.0]: var v := B * Vector3(x, 0, 16.0); g = minf(g, P.height(o.x + v.x, o.z + v.z) - o.y)
	down = maxf(0.16, top - g); s.name_ = name_
	kit = TempleKit.new(); kit.style = TempleKit.style_of(P.head.state); kit.r.seed = hash(id) + 5; var k: int = absi(hash(id + "c")) % 3
	match kit.style:
		"kerala": kit.pal = [Color(0.93, 0.91, 0.85), Color(0.80, 0.62, 0.36), Color(0.60, 0.30, 0.16)]
		"north": kit.pal = [[Color(0.88, 0.62, 0.44), Color(0.94, 0.78, 0.60), Color(0.80, 0.40, 0.25)], [Color(0.92, 0.88, 0.80), Color(0.97, 0.94, 0.88), Color(0.86, 0.60, 0.30)], [Color(0.86, 0.52, 0.38), Color(0.95, 0.84, 0.70), Color(0.78, 0.34, 0.22)]][k]
		_: kit.pal = [[Color(0.74, 0.20, 0.13), Color(0.96, 0.82, 0.52), Color(0.95, 0.60, 0.22)], [Color(0.26, 0.50, 0.62), Color(0.97, 0.86, 0.62), Color(0.90, 0.42, 0.30)], [Color(0.80, 0.42, 0.18), Color(0.98, 0.90, 0.68), Color(0.34, 0.58, 0.50)]][k]
	_snd.unit_size = 7.0; _snd.max_distance = 95.0; _snd.position = Vector3(0, 5.0, 3.0); add_child(_snd); _bellsnd.unit_size = 6.0; _bellsnd.max_distance = 60.0; _bellsnd.position = Vector3(0, 2.6, 2.0); add_child(_bellsnd)

# --- shape ---------------------------------------------------------------------------------------------------
func _geometry() -> void:
	var k := kit; var b := k.b; var h := k.h; var N := k.style == "north"; var c: Color = k.pal[0].lerp(Color(0.8, 0.72, 0.6), 0.4) if N else TempleKit.STONE; var mat := "templestone" if N else "templestone"; var Z1 := 14.6
	# floor, laid in slabs, on a low wall that takes up the slope
	for i in 13: for j in 19:
		var x := -9.9 + i * 1.523; var z := -13.9 + j * 1.5; if z > 10.0 and absf(x + 0.76) > 5.4: continue
		var hall := absf(x + 0.76) < 6.2 and z > -7.0 and z < 3.0; var m := h if hall else b; var q := c.lightened(0.10 + 0.05 * k.r.randf()); if hall: q = q.darkened(0.22)
		m.quad(mat, Vector3(x, 0, z + 1.5), Vector3(x + 1.523, 0, z + 1.5), Vector3(x + 1.523, 0, z), Vector3(x, 0, z), q)
	b.box(mat, Vector3(0, -1.76, -1.9), Vector3(19.9, 3.5, 24.0), c.darkened(0.12), "fblr"); b.box(mat, Vector3(0, -1.76, 12.3), Vector3(10.7, 3.5, 4.6), c.darkened(0.08), "flr"); k.solid(Vector3(0, -1.75, -1.9), Vector3(19.9, 3.5, 24.0)); k.solid(Vector3(0, -1.75, 12.3), Vector3(10.7, 3.5, 4.6))
	var n := int(ceil(down / 0.16)); for i in n: b.box(mat, Vector3(0, -0.16 * (i + 1) - 0.6, Z1 + 0.32 * (i + 0.5)), Vector3(6.4, 1.2, 0.32), c.lightened(0.12 if i % 2 else 0.05), "flrt")
	for sx in [-1.0, 1.0]: b.box(mat, Vector3(sx * 3.4, -0.55 - down / 2, Z1 + 0.16 * n), Vector3(0.4, down + 1.3, 0.32 * n + 0.1), c, "flrt")
	# wall round it, in the red and white bands of the south
	for q in [[0.0, -13.75, 19.8, 0.4], [-9.7, -1.7, 0.4, 24.5], [9.7, -1.7, 0.4, 24.5], [-6.95, 10.4, 5.5, 0.4], [6.95, 10.4, 5.5, 0.4]]:
		var p := Vector3(q[0], 1.25, q[1]); var z := Vector3(q[2], 2.5, q[3]); k.solid(p, z)
		if k.style == "south":
			var along: bool = q[2] > q[3]; var l: float = maxf(q[2], q[3]); var m := int(l / 0.6); for i in m: var u := (i + 0.5) * l / m - l / 2; b.box("plaster", p + (Vector3(u, 0, 0) if along else Vector3(0, 0, u)), Vector3(l / m if along else q[2], 2.5, q[3] if along else l / m), Color(0.72, 0.16, 0.12) if i % 2 else Color(0.95, 0.92, 0.86), "fb" if along else "lr", true)
			b.box("plaster", p, z, Color(0.95, 0.92, 0.86), "lr" if along else "fb")
		else: b.box("plaster" if not N else "templestone", p, z, Color(0.92, 0.89, 0.82) if not N else k.pal[0], "fblr", true)
		b.box(mat, p + Vector3(0, 1.32, 0), Vector3(z.x + 0.14, 0.16, z.z + 0.14), c.lightened(0.1), "fblrtd")
	k.gate(10.8); for sx in [-1.0, 1.0]: k.guardian(Vector3(sx * 2.35, 0, 13.55), 1.0)
	for sx in [-1.0, 1.0]:      # banana plants tied to the gate, a sign of a good day
		var p := Vector3(sx * 1.55, 0, 13.25); b.lathe("flat", p, [Vector2(0.09, 0), Vector2(0.075, 1.0), Vector2(0.05, 2.1)], 8, Color(0.48, 0.60, 0.26)); for i in 6: var a: float = i * 1.05 + sx; var d := Vector3(cos(a), 0, sin(a)); var w := Vector3(-d.z, 0, d.x) * 0.15; var o := p + Vector3(0, 2.0, 0); b.quad("wire", o - w * 0.3, o + w * 0.3, o + d * 0.55 + w + Vector3(0, 0.55, 0), o + d * 0.55 - w + Vector3(0, 0.55, 0), Color(0.24, 0.46, 0.14)); b.quad("wire", o + d * 0.55 - w + Vector3(0, 0.55, 0), o + d * 0.55 + w + Vector3(0, 0.55, 0), o + d * 1.1 + w * 0.3 + Vector3(0, 0.25, 0), o + d * 1.1 - w * 0.3 + Vector3(0, 0.25, 0), Color(0.30, 0.52, 0.17))
	# the board over the gate
	b.box("signpaint", Vector3(0, 5.15, 13.06), Vector3(5.6, 1.35, 0.08), Color(0.05, 0.16, 0.46), "fblrtd"); b.box("gold", Vector3(0, 5.15, 13.04), Vector3(5.76, 1.5, 0.05), Color.WHITE, "flrtd"); k.swag(Vector3(-2.9, 5.98, 13.15), Vector3(0, 5.98, 13.15), 0.25, 26); k.swag(Vector3(0, 5.98, 13.15), Vector3(2.9, 5.98, 13.15), 0.25, 26)
	# rack for slippers
	b.xf = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(4.6, 0, 13.4)); for i in 4: b.box("wood", Vector3(0, 0.15 + i * 0.34, 0), Vector3(1.9, 0.04, 0.38), Color(0.46, 0.30, 0.17), "fblrtd")
	for x in [-0.95, 0.95]: b.box("wood", Vector3(x, 0.62, 0), Vector3(0.05, 1.24, 0.38), Color(0.40, 0.26, 0.15), "fblrt")
	for i in 4: for j in 7: if k.r.randf() < 0.8 and not (i == 2 and j == 3): _pair(b, Vector3(-0.78 + j * 0.26, 0.175 + i * 0.34, 0.02), [Color(0.12, 0.10, 0.09), Color(0.45, 0.25, 0.12), Color(0.12, 0.25, 0.60), Color(0.72, 0.12, 0.14), Color(0.70, 0.60, 0.45)][k.r.randi() % 5])
	b.xf = Transform3D(); k.solid(Vector3(4.6, 0.6, 13.4), Vector3(0.45, 1.3, 1.95)); for i in 9: _pair(b, Vector3(3.6 + k.r.randf() * 0.7, 0.01, 12.75 + i * 0.2), Color(0.2, 0.15, 0.12).lightened(k.r.randf() * 0.5))
	# yard: flower pattern, flag post, altar, brass vessel, tulsi, money box, notice
	_rangoli(b, Vector3(0.75, 0.012, 7.6), 0.85); _flag(b, Vector3(3.4, 0, 6.2)); k.solid(Vector3(3.4, 1, 6.2), Vector3(1.1, 2, 1.1))
	b.lathe("gold", Vector3(-4.6, 0, 7.6), [Vector2(0.28, 0), Vector2(0.20, 0.12), Vector2(0.52, 0.34), Vector2(0.60, 0.58), Vector2(0.50, 0.80), Vector2(0.56, 0.88), Vector2(0.58, 0.90), Vector2(0.48, 0.84)], 20, Color.WHITE); b.lathe("glass", Vector3(-4.6, 0.80, 7.6), [Vector2(0.49, 0), Vector2(0, 0.001)], 18, Color(0.2, 0.35, 0.4)); for i in 16: k.flower(Vector3(-4.6 + cos(i * 2.4) * 0.09 * sqrt(i) , 0.83, 7.6 + sin(i * 2.4) * 0.09 * sqrt(i)), 0.05)
	k.solid(Vector3(-4.6, 0.5, 7.6), Vector3(1.0, 1.0, 1.0))
	b.box("plaster", Vector3(-7.6, 0.5, 6.6), Vector3(0.9, 1.0, 0.9), Color(0.90, 0.42, 0.22), "fblrt", true); b.box("plaster", Vector3(-7.6, 1.04, 6.6), Vector3(1.05, 0.12, 1.05), Color(0.97, 0.90, 0.72), "fblrtd"); for i in 40: var a := k.r.randf() * TAU; var q := Vector3(-7.6 + cos(a) * k.r.randf() * 0.35, 1.2 + k.r.randf() * 0.6, 6.6 + sin(a) * k.r.randf() * 0.35); b.quad("wire", q, q + Vector3(0.10, 0.02, 0.04), q + Vector3(0.12, 0.14, 0.02), q + Vector3(0.0, 0.12, 0), Color(0.18, 0.36, 0.12).lightened(k.r.randf() * 0.15))
	k.solid(Vector3(-7.6, 0.8, 6.6), Vector3(1.05, 1.6, 1.05))
	h.box("paint", Vector3(3.0, 0.55, 3.2), Vector3(0.62, 1.1, 0.55), Color(0.62, 0.10, 0.08), "fblrt"); h.box("gold", Vector3(3.0, 1.12, 3.2), Vector3(0.68, 0.06, 0.61), Color.WHITE, "fblrtd"); h.box("flat", Vector3(3.0, 1.155, 3.2), Vector3(0.30, 0.012, 0.05), Color(0.03, 0.02, 0.02), "t"); k.solid(Vector3(3.0, 0.6, 3.2), Vector3(0.65, 1.2, 0.6))
	b.box("wood", Vector3(6.4, 1.45, 10.12), Vector3(1.7, 1.15, 0.08), Color(0.34, 0.20, 0.10), "fblrtd"); b.box("signpaint", Vector3(6.4, 1.45, 10.07), Vector3(1.55, 1.0, 0.02), Color(0.96, 0.93, 0.80), "b")
	# small hall with the animal that looks at the shrine
	for sx in [-1.0, 1.0]: for sz in [-1.0, 1.0]: b.box("templecarve", Vector3(sx * 0.82, 1.15, 5.1 + sz * 0.8), Vector3(0.24, 2.3, 0.24), c.lightened(0.06), "fblr", true)
	b.box(mat, Vector3(0, 0.18, 5.1), Vector3(1.9, 0.36, 1.9), c.lightened(0.05), "fblrt"); b.box(mat, Vector3(0, 2.42, 5.1), Vector3(2.3, 0.26, 2.3), c.lightened(0.12), "fblrtd"); b.taper("plaster", 2.55, 3.3, 1.5, 1.5, 0.7, 0.7, k.pal[0]) if false else b.box("plaster", Vector3(0, 2.75, 5.1), Vector3(1.6, 0.4, 1.6), k.pal[0], "fblrt"); k._pot(b, Vector3(0, 2.95, 5.1), 1.0); k.mount(god, Vector3(0, 0.36, 5.1)); k.solid(Vector3(0, 1.3, 5.1), Vector3(1.9, 2.6, 1.9))
	_hall(c, mat)
static func _pair(b: MeshBuilder, p: Vector3, c: Color) -> void:
	for x in [-0.05, 0.05]: b.box("flat", p + Vector3(x, 0.012, 0), Vector3(0.082, 0.024, 0.25), c, "fblrt"); b.quad("wire", p + Vector3(x - 0.04, 0.02, -0.01), p + Vector3(x, 0.05, 0.03), p + Vector3(x, 0.05, 0.05), p + Vector3(x - 0.04, 0.02, 0.02), c.lightened(0.25)); b.quad("wire", p + Vector3(x + 0.04, 0.02, -0.01), p + Vector3(x, 0.05, 0.03), p + Vector3(x, 0.05, 0.05), p + Vector3(x + 0.04, 0.02, 0.02), c.lightened(0.25))
func _hall(c: Color, mat: String) -> void:
	var k := kit; var b := k.b; var h := k.h; var ic := c.darkened(0.10); if k.style == "kerala": ic = Color(0.55, 0.42, 0.30)
	for x in [-5.4, -2.3, 2.3, 5.4]: for z in [2.2, -0.55, -3.3, -6.0]: k.pillar(h, Vector3(x, 0, z), HH, ic)
	for x in [-5.4, -2.3, 2.3, 5.4]: h.box(mat, Vector3(x, HH - 0.02, -1.9), Vector3(0.5, 0.34, 9.6), ic, "fblrd")
	for z in [2.2, -0.55, -3.3, -6.0]: h.box(mat, Vector3(0, HH + 0.12, z), Vector3(12.0, 0.30, 0.5), ic, "fbd")
	for i in 8: for j in 6: h.quad(mat, Vector3(-6.2 + i * 1.55, HH + 0.28, -7.0 + j * 1.68), Vector3(-6.2 + (i + 1) * 1.55, HH + 0.28, -7.0 + j * 1.68), Vector3(-6.2 + (i + 1) * 1.55, HH + 0.28, -7.0 + (j + 1) * 1.68), Vector3(-6.2 + i * 1.55, HH + 0.28, -7.0 + (j + 1) * 1.68), ic.darkened(0.15 * ((i + j) % 2)))
	h.lathe("signpaint", Vector3(0, HH + 0.16, -1.9), [Vector2(0.0, 0.0), Vector2(0.45, 0.05), Vector2(0.75, 0.0), Vector2(1.0, 0.06), Vector2(1.25, 0.0)], 16, Color(0.86, 0.22, 0.14), Color(0.98, 0.80, 0.25), 1)      # painted lotus on the ceiling
	# roof, eaves and the row of figures on it
	k.solid(Vector3(0, HH + 0.45, -1.95), Vector3(13.2, 0.4, 11.0)); if k.style == "kerala": k._hip(HH + 0.35, -1.9, 14.4, 12.2, 8.6, 0.12, 2.5); for i in 3: k._pot(b, Vector3((i - 1) * 3.6, HH + 2.8, -1.9), 0.9)
	if k.style != "kerala":
		b.box(mat, Vector3(0, HH + 0.45, -1.95), Vector3(13.2, 0.34, 11.0), c.lightened(0.12), "fblrtd"); b.box("plaster", Vector3(0, HH + 0.95, 3.2), Vector3(12.4, 0.70, 0.3), k.pal[0], "fblrt"); for sx in [-1.0, 1.0]: b.box("plaster", Vector3(sx * 6.2, HH + 0.95, -1.9), Vector3(0.3, 0.70, 10.0), k.pal[0], "fblrt")
		b.box("plaster", Vector3(0, HH + 1.35, 3.2), Vector3(12.7, 0.12, 0.5), k.pal[1], "fblrtd"); for i in 11: k.fig(Vector3((i - 5) * 1.12, HH + 0.62, 3.42), 0.72 if i != 5 else 1.0, 0.0, 3 if i % 2 == 1 or i == 5 else -1)
		for i in 4: for sx in [-1.0, 1.0]: k.fig(Vector3(sx * 6.42, HH + 0.62, 1.0 - i * 2.2), 0.7, sx * PI / 2)
		_vaultlet(Vector3(0, HH + 1.4, 3.1), 1.9)
	# flowers between the pillars
	for z in [2.2, -0.55, -3.3, -6.0]:
		for q in [[-5.0, -2.7], [-1.9, 0.0], [0.0, 1.9], [2.7, 5.0]]: k.swag(Vector3(q[0], HH - 0.45, z + 0.30), Vector3(q[1], HH - 0.45, z + 0.30), 0.42, 26)
		for x in [-1.9, -1.0, 0.0, 1.0, 1.9]: k.cord(Vector3(x, HH - 0.45, z + 0.30), 0.55 if x == 0 or absf(x) > 1.5 else 0.85, 0.05)
	for x in [-5.4, -2.3, 2.3, 5.4]: for i in 22: var a := TAU * i / 22; k.flower(Vector3(x + cos(a) * 0.42, 1.30 - 0.0, 2.2 + sin(a) * 0.42), 0.05)
	k.leaves(h, Vector3(-1.9, HH - 0.40, 2.58), Vector3(1.9, HH - 0.40, 2.58), 40)
	# bells on a bar, big one is a node of its own; tall lamps; brass rails for the line
	h.box("rail", Vector3(0, 3.36, 2.2), Vector3(3.9, 0.05, 0.05), Color(0.8, 0.62, 0.3), "fblrtd"); for x in [-1.35, -0.9, 0.95, 1.4]: _bell(h, Vector3(x, 3.32, 2.2), 0.5)
	for z in [1.0, -4.6]: for sx in [-1.0, 1.0]: TempleKit.lamp(h, Vector3(sx * 1.75 if z < 0 else sx * 3.7, 0, z), 1.25); k.solid(Vector3(sx * 1.75 if z < 0 else sx * 3.7, 0.7, z), Vector3(0.4, 1.6, 0.4))
	for x in [-1.05]: for i in 5: h.lathe("gold", Vector3(x, 0, 1.4 - i * 1.35), [Vector2(0.10, 0), Vector2(0.09, 0.04), Vector2(0.025, 0.08), Vector2(0.025, 0.90), Vector2(0.05, 0.93), Vector2(0.045, 1.0), Vector2(0, 1.03)], 8, Color.WHITE); if i < 4: for y in [0.45, 0.85]: h.box("gold", Vector3(x, y, 1.4 - (i + 0.5) * 1.35), Vector3(0.03, 0.035, 1.35), Color.WHITE, "lrtd")
	k.solid(Vector3(-1.05, 0.5, -1.3), Vector3(0.08, 1.0, 5.5))
	var g0 := RandomNumberGenerator.new(); g0.seed = 77
	# innermost room: dark, small, one door
	var d := Color(0.30, 0.26, 0.23); var z0 := -6.7; var z1 := -12.3
	h.quad("templestone", Vector3(-2.4, 0, z0), Vector3(-2.4, 0, z1), Vector3(-2.4, 3.6, z1), Vector3(-2.4, 3.6, z0), d, d.darkened(0.3)) if false else h.box("templestone", Vector3(-2.5, 1.8, -9.5), Vector3(0.2, 3.6, 5.6), d, "r"); h.box("templestone", Vector3(2.5, 1.8, -9.5), Vector3(0.2, 3.6, 5.6), d, "l"); h.box("templestone", Vector3(0, 1.8, -12.4), Vector3(5.0, 3.6, 0.2), d.lerp(Color(0.5, 0.1, 0.06), 0.4), "f"); h.box("templestone", Vector3(0, 3.7, -9.5), Vector3(5.0, 0.2, 5.6), d.darkened(0.2), "d"); h.box("templestone", Vector3(0, -0.05, -9.5), Vector3(5.0, 0.12, 5.6), d, "t")
	for sx in [-1.0, 1.0]: h.box("templecarve", Vector3(sx * 1.95, 1.9, -6.75), Vector3(1.9, 3.8, 0.5), ic, "fblr", true); h.box("gold", Vector3(sx * 0.94, 1.45, -6.47), Vector3(0.20, 2.9, 0.12), Color.WHITE, "fblr"); h.box("gold", Vector3(sx * 1.16, 1.45, -6.49), Vector3(0.10, 3.0, 0.06), Color.WHITE, "flr"); for i in 6: TempleKit._ball(h, Vector3(sx * 0.94, 0.35 + i * 0.48, -6.40), Vector3(0.055, 0.055, 0.03), Color.WHITE, 8, "gold"); k.cord(Vector3(sx * 0.76, 2.85, -6.42), 1.6, 0.05)
	h.box("templecarve", Vector3(0, 3.55, -6.75), Vector3(5.8, 1.1, 0.5), ic, "fbd"); h.box("gold", Vector3(0, 3.0, -6.47), Vector3(2.4, 0.22, 0.14), Color.WHITE, "fblrtd"); k.fig(Vector3(0, 3.18, -6.42), 0.55, 0.0, 3); k.swag(Vector3(-0.85, 2.88, -6.38), Vector3(0, 2.88, -6.38), 0.26, 14); k.swag(Vector3(0, 2.88, -6.38), Vector3(0.85, 2.88, -6.38), 0.26, 14)
	for sx in [-1.0, 1.0]: h.box("room_light", Vector3(sx * 1.55, 2.0, -6.47), Vector3(0.10, 0.16, 0.05), Color(1, 0.72, 0.3), "flrt")
	k.solid(Vector3(-1.95, 2, -6.75), Vector3(2.0, 4, 0.55)); k.solid(Vector3(1.95, 2, -6.75), Vector3(2.0, 4, 0.55)); k.solid(Vector3(0, 0.5, -6.75), Vector3(2.0, 1.0, 0.3)); h.box("gold", Vector3(0, 0.80, -6.55), Vector3(1.7, 0.05, 0.05), Color.WHITE, "fblrtd"); h.box("gold", Vector3(0, 0.45, -6.55), Vector3(1.7, 0.03, 0.03), Color.WHITE, "fblrtd")
	b.box(mat if k.style != "kerala" else "plaster", Vector3(0, 1.85, -9.6), Vector3(5.6, 3.7, 5.9), c.lightened(0.06) if k.style != "kerala" else Color(0.93, 0.91, 0.85), "blr", true); b.box(mat, Vector3(0, 3.55, -9.6), Vector3(5.9, 0.20, 6.2), c.lightened(0.14), "blrt")
	for y in [0.25, 0.75]: for sx in [-1.0, 1.0]: b.box(mat, Vector3(sx * 2.875, y, -9.6), Vector3(0.15, 0.20, 6.2), c.lightened(0.14), "blrtd")
	for y in [0.25, 0.75]: b.box(mat, Vector3(0, y, -12.62), Vector3(5.6, 0.20, 0.15), c.lightened(0.14), "btd")
	# what people brought: heaps of flowers, coconuts and fruit on brass plates, silk at the sides, steps of light
	for i in 90: var a := g0.randf() * TAU; var q := sqrt(g0.randf()); k.flower(Vector3(cos(a) * q * 0.75, 0.05 + 0.13 * (1.0 - q), -9.72 + sin(a) * q * 0.26), 0.055)
	for sx in [-1.0, 1.0]:
		h.lathe("gold", Vector3(sx * 1.25, 0.0, -9.75), [Vector2(0.10, 0), Vector2(0.06, 0.10), Vector2(0.30, 0.16), Vector2(0.31, 0.19), Vector2(0, 0.17)], 18, Color.WHITE); for i in 5: TempleKit._ball(h, Vector3(sx * 1.25 + cos(i * 1.26) * 0.15, 0.25, -9.75 + sin(i * 1.26) * 0.15), Vector3(0.08, 0.075, 0.08), [Color(0.42, 0.27, 0.14), Color(0.95, 0.72, 0.10), Color(0.85, 0.20, 0.08), Color(0.42, 0.27, 0.14), Color(0.55, 0.70, 0.20)][i], 9)
		for i in 7: h.box("cloth", Vector3(sx * (2.32 - i * 0.12), 1.75, -11.95 + 0.05 * (i % 2)), Vector3(0.13, 3.3, 0.05), Color(0.78, 0.10, 0.14) if i % 2 else Color(0.90, 0.58, 0.08), "f")
		for i in 3: h.box("templestone", Vector3(sx * (2.1 - i * 0.02), 0.12 + i * 0.22, -11.0), Vector3(0.50 - i * 0.13, 0.22, 1.5), Color(0.34, 0.30, 0.27), "flrt"); for j in 4: h.lathe("gold", Vector3(sx * (1.93 + i * 0.045), 0.23 + i * 0.22, -10.45 - j * 0.35), [Vector2(0.02, 0), Vector2(0.05, 0.03), Vector2(0.045, 0.035), Vector2(0, 0.03)], 8, Color.WHITE); TempleKit.flame(h, Vector3(sx * (1.93 + i * 0.045), 0.255 + i * 0.22, -10.45 - j * 0.35), 0.8)
	for f in [-1.0, 1.0]: for i in 3: b.box("templecarve", Vector3(f * 2.84, 2.0, -7.9 - i * 1.7), Vector3(0.12, 1.7, 0.8), c, "fblrtd")
	k.solid(Vector3(0, 1.9, -9.9), Vector3(5.7, 3.8, 5.6)); k.deity(god, 0.0, -10.9); k.spire(3.75, -9.6)
	for m in h.surfs: if m != "room_light": var S: MeshBuilder.Surf = h.surfs[m]; var f := 0.85 if m != "gold" else 1.0; for i in S.c.size(): S.c[i] = Color(S.c[i].r * f, S.c[i].g * f * 0.97, S.c[i].b * f * 0.92, S.c[i].a)
func _vaultlet(p: Vector3, w: float) -> void: kit.b.box("plaster", p + Vector3(0, 0.35, 0), Vector3(w, 0.7, 0.5), kit.pal[1], "fblrt"); kit.fig(p + Vector3(0, 0.1, 0.36), 0.95, 0.0, 3); kit._arch(p + Vector3(0, 0.70, 0.26), 0.8, 1.0); for x in [-0.6, 0.0, 0.6]: kit._pot(kit.b, p + Vector3(x, 0.7, 0), 0.5)
static func _bell(m: MeshBuilder, p: Vector3, z: float) -> void: m.box("rail", p - Vector3(0, 0.10, 0) * z, Vector3(0.02, 0.24, 0.02), Color(0.7, 0.55, 0.3), "fblr"); m.lathe("gold", p - Vector3(0, 0.62, 0) * z, [Vector2(0.20, 0) * z, Vector2(0.215, 0.03) * z, Vector2(0.15, 0.14) * z, Vector2(0.125, 0.30) * z, Vector2(0.08, 0.38) * z, Vector2(0, 0.42) * z], 14, Color.WHITE); m.lathe("gold", p - Vector3(0, 0.70, 0) * z, [Vector2(0, 0), Vector2(0.045, 0.04) * z, Vector2(0.01, 0.10) * z, Vector2(0.01, 0.3) * z], 7, Color.WHITE)
func _rangoli(b: MeshBuilder, p: Vector3, R: float) -> void:
	var C := [Color(1.0, 0.52, 0.04), Color(1.0, 0.95, 0.86), Color(0.86, 0.10, 0.24), Color(1.0, 0.80, 0.08), Color(0.24, 0.52, 0.14), Color(0.62, 0.12, 0.42)]
	var w := func(a: float, u: float) -> Vector3: return p + Vector3(cos(a), 0, sin(a)) * u * (1.0 + 0.10 * cos(a * 8.0))
	for q in 6: var r1 := R * (1.0 - q / 6.0); var r0 := R * (1.0 - (q + 1) / 6.0); for i in 32: var a0 := TAU * i / 32; var a1 := TAU * (i + 1) / 32; b.quad("cloth", w.call(a1, r0), w.call(a0, r0), w.call(a0, r1), w.call(a1, r1), C[q] if (i / 2 + q) % 4 else C[(q + 3) % 6])
	for i in 60: var a := TAU * i / 60; kit.flower(p + Vector3(cos(a), 0.01, sin(a)) * R * (1.04 + 0.10 * cos(a * 8.0)), 0.045)
func _flag(b: MeshBuilder, p: Vector3) -> void:
	b.box("templestone", p + Vector3(0, 0.25, 0), Vector3(1.1, 0.5, 1.1), TempleKit.STONE.lightened(0.1), "fblrt"); b.lathe("gold", p + Vector3(0, 0.5, 0), [Vector2(0.42, 0), Vector2(0.44, 0.10), Vector2(0.24, 0.22), Vector2(0.18, 0.4)], 14, Color.WHITE); for i in 9: b.lathe("gold", p + Vector3(0, 0.9 + i * 0.95, 0), [Vector2(0.135, 0), Vector2(0.13, 0.80), Vector2(0.19, 0.84), Vector2(0.19, 0.91), Vector2(0.135, 0.95)], 10, Color.WHITE)
	for i in 3: b.box("gold", p + Vector3(0.45, 9.0 - i * 0.32, 0), Vector3(1.1 - i * 0.12, 0.07, 0.24), Color.WHITE, "fblrtd"); for j in 4: b.lathe("gold", p + Vector3(0.2 + j * 0.24, 8.83 - i * 0.32, 0), [Vector2(0.045, 0), Vector2(0.02, 0.1)], 6, Color.WHITE)
	kit._pot(b, p + Vector3(0, 9.4, 0), 0.9); b.quad("wire", p + Vector3(0.1, 7.4, 0.02), p + Vector3(0.9, 7.55, 0.15), p + Vector3(0.9, 8.15, 0.15), p + Vector3(0.1, 8.2, 0.02), Color(0.93, 0.45, 0.05)); for i in 40: var a := i * 0.8; kit.flower(p + Vector3(cos(a) * 0.17, 0.9 + i * 0.055, sin(a) * 0.17), 0.05)

# --- it stands -------------------------------------------------------------------------------------------------
func _raise() -> void:
	var o := kit.b.commit(); _show(o, 1); await get_tree().process_frame; if not is_inside_tree(): return
	_show(kit.h.commit(), LAYER); await get_tree().process_frame; if not is_inside_tree(): return
	var F_ := TempleKit.figures(); for v in 6: var L := kit.figs.filter(func(q): return q[0] == v).map(func(q): return [q[1], q[2]]); if L.size() > 0: _multi(kit.many(L, F_[v], true), 1, 120.0)
	for inn in [true, false]: var L := kit.flowers.filter(func(q): return (q[0].z < 3.0 and q[0].y < HH + 0.1) == inn).map(func(q): return [Transform3D(Basis(Vector3.UP, q[0].x * 9.0).scaled(Vector3.ONE * q[1] * 0.62), q[0]), q[2] * (0.8 if inn else 1.0)]); _multi(kit.many(L, TempleKit.flower_mesh(), true), LAYER if inn else 1, 55.0)
	var rock := StaticBody3D.new(); rock.collision_layer = 16; rock.collision_mask = 0; add_child(rock); for q in kit.solids: var cs := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; cs.shape = x; cs.position = q[0]; rock.add_child(cs)
	var n: float = ceil(down / 0.16) * 0.32; var ramp := CollisionShape3D.new(); var rb := BoxShape3D.new(); rb.size = Vector3(6.8, 0.3, Vector2(n, down).length() + 0.3); ramp.shape = rb; var a := atan2(down, n); ramp.rotation.x = a; ramp.position = Vector3(0, -down / 2, 14.6 + n / 2) - Vector3(0, cos(a), sin(a)) * 0.15; rock.add_child(ramp)
	var st := StaticBody3D.new(); st.collision_layer = 16; st.collision_mask = 0; var bx := BoxShape3D.new(); bx.size = Vector3(2.7, 2.2, 0.2); _bar.shape = bx; _bar.position = Vector3(0, 1.1, 11.4); st.add_child(_bar); add_child(st)
	for q in [[Vector3(0, 3.0, 0.6), 10.0, 2.6], [Vector3(0, 3.0, -4.4), 10.0, 3.0], [Vector3(0, 2.2, -8.6), 6.5, 2.4]]: var l := OmniLight3D.new(); l.position = q[0]; l.omni_range = q[1]; l.light_energy = q[2]; l.light_color = Color(1.0, 0.74, 0.40); l.distance_fade_enabled = true; l.distance_fade_begin = 45; l.distance_fade_length = 15; add_child(l)
	for q in [[local, 5.42, 5.2, 0.42], [name_, 4.82, 5.0, 0.30]]: var l := Label3D.new(); l.text = q[0]; l.font = Style.font(false, 700); l.font_size = 72; var w := l.font.get_string_size(q[0], 0, -1, 72).x; l.pixel_size = minf(q[3] / 72.0, q[2] / maxf(1.0, w)); l.position = Vector3(0, q[1], 13.12); l.outline_size = 0; l.modulate = Color(1.0, 0.93, 0.62); l.double_sided = false; l.visibility_range_end = 90; add_child(l)
	var nt := Label3D.new(); nt.text = "Temple festival\nThe car is pulled every 7th day.\nSlippers off. No pictures of the shrine.\nFood for all at noon."; nt.font = Style.font(false, 600); nt.font_size = 40; nt.pixel_size = 0.0021; nt.modulate = Color(0.25, 0.05, 0.03); nt.outline_size = 0; nt.position = Vector3(6.4, 1.45, 10.05); nt.rotation.y = PI; nt.visibility_range_end = 25; add_child(nt)
	var bb := MeshBuilder.new(); _bell(bb, Vector3.ZERO, 1.15); var bm := bb.commit(); for x in [0.0]: var m := MeshInstance3D.new(); m.mesh = bm; m.layers = LAYER; m.position = Vector3(x, 3.34, 2.2); add_child(m); bells.append(m)
	var pb := MeshBuilder.new(); pb.lathe("gold", Vector3.ZERO, [Vector2(0.02, -0.02), Vector2(0.12, 0), Vector2(0.14, 0.03), Vector2(0.02, 0.015)], 14, Color.WHITE); for i in 3: TempleKit.flame(pb, Vector3((i - 1) * 0.05, 0.02, 0), 1.2)
	var pm := MeshInstance3D.new(); pm.mesh = pb.commit(); _plate.add_child(pm); _plate.position = Vector3(0, 1.1, -9.4); add_child(_plate)
	_rack = MeshInstance3D.new(); _rack.position = Vector3(4.58, 0.855, 13.4); _rack.rotation.y = -PI / 2; add_child(_rack); _mine()
	await get_tree().process_frame; if not is_inside_tree(): return
	_folk(); _spots(); stage = 2; kit = null
func _show(m: Mesh, layer: int) -> void: var q := MeshInstance3D.new(); q.mesh = m; q.layers = layer; q.visibility_range_end = 170 if layer == 1 else 80; add_child(q)
func _multi(m: MultiMesh, layer: int, far: float) -> MultiMeshInstance3D: var q := MultiMeshInstance3D.new(); q.multimesh = m; q.layers = layer; q.visibility_range_end = far; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); return q
## Your own pair stands in the empty place of the rack.
func _mine() -> void:
	if not is_instance_valid(_rack): return
	_rack.visible = bare(); if not bare(): return
	var b := MeshBuilder.new(); _pair(b, Vector3.ZERO, Goods.info(GameState.worn.get("shoes", "sneaker")).get("c", Color.WHITE)); _rack.mesh = b.commit()

# --- people ----------------------------------------------------------------------------------------------------
## Still bodies for the line and for those who sit: [mesh, sits]. Made once.
static func stills() -> Array:
	if _stills.size() > 0: return _stills
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.9; var g := RandomNumberGenerator.new(); g.seed = 41
	for q in [["man_veshti", "", 0], ["woman_sari", "greet", 0], ["man_shirt", "", 0], ["woman_elder", "greet", 0], ["woman_salwar", "", 0], ["man_kurta", "greet", 0], ["woman_sari", "greet", 1], ["man_veshti", "", 1], ["woman_kurta", "", 1]]:
		var t := {"skin": Npc.SKINS[g.randi() % 4]}; for k in Npc.LOOKS[q[0]]: t[k] = Npc.LOOKS[q[0]][k][g.randi() % Npc.LOOKS[q[0]][k].size()]
		var r := CharacterRig.make(q[0], t); r.act = q[1]; r.sit = q[2]; r.cross = q[2]; Engine.get_main_loop().root.add_child(r); for f in 30: r.animate(0.05)
		_stills.append([Chariot._freeze(r, m), q[2] == 1]); r.free()
	return _stills
func waiting() -> int: return (24 if famous else 6) if GameState.hour > 5.0 and GameState.hour < 21.5 else 2
## Where somebody stands who is d metres behind the front of the line: [place, turn].
static func way(d: float) -> Array:
	var W := [Vector2(-0.25, -5.75), Vector2(-1.45, -4.9), Vector2(-1.45, 7.4), Vector2(-0.8, 9.0), Vector2(-0.8, 13.6), Vector2(-0.8, 40.0)]
	for i in W.size() - 1:
		var l: float = W[i].distance_to(W[i + 1]); if d <= l: var p: Vector2 = W[i].lerp(W[i + 1], d / l); var f: Vector2 = W[i] - W[i + 1]; return [Vector3(p.x, 0, p.y), atan2(f.x, f.y)]
		d -= l
	return [Vector3(-0.8, 0, 40), PI]
func _folk() -> void:
	var S := stills(); var g := RandomNumberGenerator.new(); g.seed = hash(World.P.id) + 9; var kinds := []; for i in 26: kinds.append(g.randi() % 6)
	for v in 6: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = S[v][0]; mm.instance_count = kinds.count(v); groups.append(mm); var q := _multi(mm, LAYER, 70.0); q.custom_aabb = AABB(Vector3(-4, -3, -8), Vector3(8, 6, 26))
	var used := [0, 0, 0, 0, 0, 0]; for v in kinds: line.append([v, used[v]]); used[v] += 1
	var L := [[], [], []]; for q in [[-4.0, 1.0, 0.4], [-3.7, -0.4, 0.2], [-4.4, -2.0, 0.5], [-3.8, -4.6, 0.6], [3.8, -1.2, -0.3], [4.5, -2.2, -0.4], [3.7, -4.5, -0.6], [-3.4, 1.5, 2.8], [4.6, 0.7, -0.5]]: L[g.randi() % 3].append(Transform3D(Basis(Vector3.UP, PI + q[2]), Vector3(q[0], -0.80, q[1])))
	for v in 3:
		if L[v].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = S[6 + v][0]; mm.instance_count = L[v].size(); _multi(mm, LAYER, 60.0); for i in L[v].size(): mm.set_instance_transform(i, L[v][i])
	priest = _man("man_veshti", 0.72, -9.2, 0.0, "", "Priest", {"top": Color(0.60, 0.42, 0.30), "bottom": Color(0.96, 0.94, 0.88)}); leaver = _man("woman_sari", 7.4, 5.0, PI, "", "leaver"); _man("man_shirt", 5.3, 13.4, -PI / 2, "", "Rack keeper"); _man("woman_elder", -4.0, 14.0, 0.0, "", "Flower seller")
	_man("man_veshti", 5.6, 5.4, -PI / 2, "greet", "visitor 1"); _man("woman_salwar", 1.3, 7.0, PI, "", "visitor 2"); _place()
func _man(look: String, x: float, z: float, a: float, act: String, n: String, tint := {}) -> Interior.Person: var q := Cast.person(self, main, look, at(x, z), a, act, n, tint); q.position = Vector3(x, 0, z); q.rotation.y = a; s.folk.append(q); return q
func _place() -> void:
	var n := waiting(); for i in line.size():
		var q: Array = line[i]; var k := i + (1 if joined >= 0 and i >= joined else 0); var w := way((k + shift) * GAP); groups[q[0]].set_instance_transform(q[1], Transform3D(Basis(Vector3.UP, w[1] + 0.12 * sin(i * 7.0)), w[0] + Vector3(0.05 * sin(i * 3.0), 0 if i < n else -900, 0)))

# --- what you can do ---------------------------------------------------------------------------------------------
func _spot(x: float, z: float, label: String, f: Callable) -> Fair.Spot: var q := Fair.Spot.new(); q.label = label; q.f = f; q.position = Vector3(x, 0, z); add_child(q); return q
func _spots() -> void:
	_shoe = _spot(3.7, 13.4, "", shoes); _spot(0.45, 2.0, "Ring the bell", ring); _join = _spot(0.0, 8.6, "", queue); _spot(0.55, -5.3, "Fold your hands before the shrine", pray); _spot(3.0, 3.9, "Give money to the temple", give); _spot(6.4, 9.3, "Read the notice", notice); _spot(3.4, -4.6, "Sit down in the hall", rest); _spot(-3.4, 14.0, "Buy flowers", flowers); _spot(-4.6, 8.4, "Take water from the brass vessel", water)
var _shoe: Fair.Spot
var _join: Fair.Spot
## Slippers off, or on again.
func shoes() -> void:
	if main.life.busy.size() > 0: return
	var on := bare(); main.life._do("load", 1.4, func(): wear(on); Sfx.play("cloth" if ResourceLoader.exists("res://assets/audio/cloth.wav") else "click", -14); GameState.toast.emit("Slippers on again" if on else "Barefoot", "\"Come again tomorrow!\"" if on else "The stone is warm. Your pair waits on the rack."), Vector3.INF, face(PI / 2))
func wear(on: bool) -> void: book().bare = not on; Goods.dress(main.player); _mine(); _bar.set_deferred("disabled", not on)
func ring() -> void:
	_bellsnd.stream = Sfx.stream("temple_bell"); _bellsnd.play(); GameState.count("bell"); if bells.is_empty(): return
	var t := create_tween(); for k in 6: t.tween_property(bells[0], "rotation:x", 0.45 * pow(-0.7, k), 0.30)
	t.tween_property(bells[0], "rotation:x", 0.0, 0.2)
func queue() -> void:
	if joined >= 0: return
	var o: Array = [["Stand in line (%d people)" % waiting(), join]]; if famous: o.append(["Special ticket, ₹100: go to the front", func(): if main.life.pay(100, "Darshan ticket"): main.player.teleport(at(0.35, -5.0, 0.05), face(PI)); pray()])
	o.append(["Not now", main.life.close]); main.life.ask("Darshan", "The line goes to the shrine. " + ("It is long today, as every day." if famous else "It is short."), o)
func join() -> void: joined = waiting(); shift = 0.0; _place(); var w := way(joined * GAP); main.life._do("", 9999.0, func(): joined = -1, Vector3.INF, face(w[1]), "[F]  Leave the line"); _follow()
func _follow() -> void: var w := way((joined + shift) * GAP); var L: Dictionary = main.life.busy; L.at = global_transform * (w[0] + Vector3.UP * 0.02); L.yaw = face(w[1]); main.player.global_position = L.at; main.player.heading = L.yaw
func leave() -> void: joined = -1; main.life._stop_busy()
func pray() -> void:
	if main.life.busy.size() > 0 and joined < 0: return
	joined = -1; if main.life.busy.size() > 0: main.life._stop_busy()
	main.player.teleport(at(0.35, -5.55, 0.03), face(PI)); _start_aarti(); main.life._do("greet", 7.0, _prayed, Vector3.INF, face(PI))
func _prayed() -> void:
	var B := book(); prayed += 1; GameState.count("pray"); GameState.energy = minf(1.0, GameState.energy + 0.10); main.living.heal(15); var had := ""; for id in ["lotus", "marigold", "jasmine"]: if Goods.count(id) > 0: had = id
	if int(B.day) != GameState.day: B.day = GameState.day; Deeds.add(1)
	if had != "": Goods.take(had); GameState.toast.emit("The priest lays your flowers before the lamp", "He gives you a little red powder and a kind word."); return
	if int(B.prasad) == GameState.day: GameState.toast.emit("It is quiet inside you", "The flame goes round once more."); return
	B.prasad = GameState.day
	match (GameState.day * 7 + absi(hash(World.P.id))) % 3:
		0: main.life.eat(0.25, 10); GameState.toast.emit("Sweet pongal on a leaf", "Rice, jaggery, ghee and one whole cashew.")
		1: Goods.give("marigold"); GameState.toast.emit("The priest gives you a garland", "It hung before the shrine this morning.")
		_: GameState.toast.emit("Ash and red powder on your forehead", "The priest nods. \"All will be well.\"")
func give() -> void: main.life.ask("Money box", "For the lamp, the flowers and the free meal.", [10, 50, 100, 500].map(func(n): return ["₹%d" % n, _gave.bind(n)]))
func _gave(n: int) -> void:
	if not main.life.pay(n, name_): return
	book().gave = int(book().gave) + n; if n >= 50: Deeds.add(1)
	GameState.toast.emit("It falls into the box", "The money feeds everybody who comes at noon.")
func notice() -> void:
	var left := (7 - GameState.day % 7) % 7; if GameState.day % 7 != 0 or GameState.day == 0:
		main.life.ask("Notice", "The temple car is pulled every seventh day. Next time: %s. Everybody may hold the rope." % ("tomorrow" if left == 1 else "in %d days" % (left if left > 0 else 7)), [["Good", main.life.close]]); return
	main.life.ask("Notice", "Today the temple car is pulled through the streets! Two ropes, hundreds of hands.", [["Go and pull with them", festival], ["Later", main.life.close]])
func festival() -> bool:
	if not F.start_parade(true): GameState.toast.emit("The car waits", "The street is not free yet. Come back a little later."); return false
	wear(true); main.nav.go(F.parade.car.global_position, "Temple car"); return true
func rest() -> void:
	main.life._do("", 9999.0, func(): GameState.energy = minf(1.0, GameState.energy + 0.05), Vector3.INF, face(PI), "[F]  Stand up"); main.life.busy.sit = 1.0; main.life.busy.cross = true
func flowers() -> void: main.life.ask("Flower seller", "\"Fresh, from this morning! For the god or for your hair?\"", [["Marigold garland, ₹40", _buy.bind("marigold", 40)], ["Jasmine string, ₹30", _buy.bind("jasmine", 30)], ["Lotus, ₹20", _buy.bind("lotus", 20)], ["No, thank you", main.life.close]])
func _buy(id: String, n: int) -> void: if main.life.pay(n, Goods.info(id).n): Goods.give(id); GameState.toast.emit(Goods.info(id).n, "In your bag. Give it to the priest, or to somebody you like.")
func water() -> void: main.living.drink(0.3); GameState.toast.emit("Cool water", "With a leaf of tulsi in it.")
func _start_aarti() -> void: _aarti = -7.0; _bellsnd.stream = Sfx.stream("aarti"); _bellsnd.play(); Sfx.at("conch", at(0, -9.5, 1.4), -9.0)

func _process(dt: float) -> void:
	if not is_inside_tree() or main.player == null: return
	var P: Player = main.player; var d := P.global_position.distance_to(global_position)
	if bare() and (d > 45 or main.life.room) and stage != 1: wear(true); if d < 400: GameState.toast.emit("\"Your slippers!\"", "A boy from the temple ran after you with them.")
	if stage == 0: if d < 240 and not main.life.room: stage = 1; TempleKit.figures(); TempleKit.flower_mesh(); _job = WorkerThreadPool.add_task(_geometry)
	if stage == 1: if _job >= 0 and WorkerThreadPool.is_task_completed(_job): WorkerThreadPool.wait_for_task_completion(_job); _job = -1; _raise()
	if stage != 2: return
	_sound(d); if d > 70 or main.life.room: return
	_bar.disabled = bare(); _shoe.label = "Put your slippers on" if bare() else "Leave your slippers on the rack"; _join.label = "Stand in line for darshan (%d people)" % waiting() if joined < 0 else ""
	var q := global_transform.affine_inverse() * P.global_position; _told -= dt; if not bare() and absf(q.x) < 1.6 and q.z > 11.3 and q.z < 12.2 and absf(q.y) < 1.5 and _told < 0: _told = 8.0; GameState.toast.emit("\"Slippers, please!\"", "Leave them on the rack beside the gate. Everybody goes in barefoot.")
	_queue(dt); _flame(dt); _round(q)
	if joined >= 0 or main.life.busy.get("line", "").begins_with("[F]  Stand up"): if GameInput.just("vehicle") or GameInput.just("jump"): leave()
func _queue(dt: float) -> void:
	_t += dt; if _t > 2.2:
		_t = 0.0; shift = 1.0; if joined == 0: shift = 0.0; pray(); return
		if joined > 0: joined -= 1
		line.append(line.pop_front()); if leaver.go == Vector3.INF: leaver.position = way(0)[0]; leaver.go = Vector3(4.0, 0, -4.65); leaver.pace = 1.2
	elif shift <= 0.0 and joined < 0: _leave_walk(); return
	shift = maxf(0.0, shift - dt * 1.4); _place(); _leave_walk(); if joined >= 0 and main.life.busy.size() > 0: main.life.busy["pace"] = 0.8 if shift > 0.0 else 0.0; _follow()
	elif joined >= 0: joined = -1
func _leave_walk() -> void:
	if leaver.go != Vector3.INF: return
	if leaver.position.z < -4.4 and leaver.position.x > 3.8 and leaver.position.x < 5.0: leaver.go = Vector3(7.6, 0, -4.65)
	elif leaver.position.x > 7.4 and leaver.position.z < 0: leaver.go = Vector3(7.6, 0, 7.5)
func _flame(dt: float) -> void:      # the priest turns the plate with the flame in slow circles, then goes back to his flowers
	var was := _aarti; _aarti += dt; if _aarti > 45.0: _start_aarti()
	var on := _aarti < 0.0; priest.act = "serve_flame" if on else ""; priest.player = null; priest.yaw = PI if on else 0.0; var a := _aarti * 2.4; var p := Vector3(0.35 + cos(a) * 0.22, 1.30 + sin(a) * 0.22, -9.70) if on else Vector3(0.0, 0.70, -10.32); _plate.position = _plate.position.lerp(p, 1.0 - exp(-7.0 * dt)); if was < 0.0 and not on: _bellsnd.stop()
## Three times round the shrine, always with it on the right hand.
func _round(q: Vector3) -> void:
	if not bare() or q.z > 5.5 or q.z < -13.6: _ang = INF; turns = 0.0; return
	if absf(q.x) < 3.0 and q.z > -12.4: return
	var a := atan2(q.x, q.z + 5.0); if _ang != INF: turns -= wrapf(a - _ang, -PI, PI) / TAU
	_ang = a; if turns >= 3.0 and int(book().rounds) != GameState.day: book().rounds = GameState.day; GameState.energy = minf(1.0, GameState.energy + 0.15); Deeds.add(1); GameState.toast.emit("Three times round", "Always with the shrine on your right. Your head is clear.")
func _sound(d: float) -> void:
	var h := GameState.hour; var w := "temple_chant" if h > 4.6 and h < 9.0 else "temple_music" if h > 17.0 and h < 20.5 or F.today() == "Temple car festival" else ""; if d > 100 or main.life.room: w = ""
	if w == "":
		if _snd.playing: _snd.stop()
	elif not _snd.playing or _snd.stream != Sfx.stream(w): _snd.stream = Sfx.stream(w); _snd.volume_db = -5.0; _snd.play()
func _exit_tree() -> void:
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	if joined >= 0: joined = -1
