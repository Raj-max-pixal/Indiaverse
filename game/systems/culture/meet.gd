class_name Meet extends Node3D
## Somebody asked you to come: they stand at a real place, the way is drawn, the talk is a scene, and it changes something.
const PLACES := {"tea": ["tea", "food"], "shop": ["market", "grocery", "mall"], "bus": ["bus"], "park": ["park"], "food": ["food"], "film": ["cinema"], "temple": ["temple"]}
var main: Node
var man: Interior.Person
var who := {}
var want := ""                     # a thing of the bag they asked for
var talk := Callable()             # (Meet) -> lines of the scene
var done := Callable()
var at := Vector3.INF
var where := ""
var left := 0.0
var _spot: Fair.Spot
var _mark := Label3D.new()
func on() -> bool: return at != Vector3.INF
func _ready() -> void: _mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _mark.font = Style.font(true, 800); _mark.font_size = 48; _mark.pixel_size = 0.006; _mark.modulate = Style.MARI; _mark.outline_modulate = Style.INK; _mark.outline_size = 14; _mark.hide(); add_child(_mark)
func arrive() -> void: _clear()
## A place of that kind within a walk or a short ride: [where, name]. Empty when there is none.
func find(kind: String) -> Array:
	var p: Vector3 = main.life.out_at if main.life.room and main.life.out_at is Vector3 else main.player.global_position; var L: Array = []
	if kind == "temple": var T := TempleSite.here(main); if T: var g := Pairs.room_at(T.at(2.6, 17.5)); return [g if g != Vector3.INF else Cast.ground(T.at(2.6, 17.5)), T.name_]
	for t in PLACES.get(kind, ["food"]): for f in main.life.facilities(t): var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d > 45 and d < 1500: L.append([d, f])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for q in L.slice(0, 6): var s := Pairs.room_at(Life.front(q[1], 2.6)); if s != Vector3.INF: return [s, Life.title(q[1])]
	for i in 12: var a := i * 2.4; var s := Pairs.room_at(World.P.roadside(p + Vector3(cos(a), 0, sin(a)) * (110.0 + i * 12.0), 1.0, 1.2)); if s != Vector3.INF: return [s, World.place_name(s)]
	return []
## c: caller, as in PhoneCalls. talk gives the lines when you stand there. True when a place was found.
func ask(c: Dictionary, spot: Array, talk_: Callable, done_ := Callable(), want_ := "", hours := 5.0) -> bool:
	if spot.is_empty(): return false
	_clear(); who = c; at = spot[0]; where = spot[1]; talk = talk_; done = done_; want = want_; left = hours * 60.0
	man = Cast.person(self, main, c.look, at, 0.0, "look", c.n); man.rig.until(70.0); _spot = Fair.Spot.new(); _spot.label = "Talk to %s" % c.n; _spot.f = _start; add_child(_spot); _spot.global_position = at
	_mark.text = c.n; _mark.global_position = at + Vector3.UP * 2.15; _mark.visibility_range_end = 60; _mark.show(); main.nav.go(at, "%s, %s" % [c.n, where]); return true
func _start() -> void:
	if TalkScene.on or not is_instance_valid(man): return
	TalkScene.play(main, {who.n: man}, talk.call(self), _after)
func _after() -> void:
	var f := done; done = Callable(); if f.is_valid(): f.call()
	_leave()
func _leave() -> void:      # they walk off, and are gone when nobody looks
	if is_instance_valid(_spot): _spot.queue_free()
	_mark.hide(); at = Vector3.INF; want = ""; if not is_instance_valid(man): return
	var m := man; man = null; m.player = null; m.act = ""; var a := World.P.roadside(m.position + Vector3(randf_range(-22, 22), 0, randf_range(-22, 22)), 1.0); a.y = m.position.y; m.go = a; m.pace = 1.2
	get_tree().create_timer(14.0, false).timeout.connect(func(): if is_instance_valid(m): m.queue_free())
func _clear() -> void:
	if is_instance_valid(man): man.queue_free()
	if is_instance_valid(_spot): _spot.queue_free()
	man = null; at = Vector3.INF; want = ""; _mark.hide()
func has_it() -> bool: return want != "" and Goods.count(want) > 0
func _process(dt: float) -> void:
	if is_instance_valid(man) and man.go == Vector3.INF: man.position.y = World.P.height(man.position.x, man.position.z) + 0.02
	if not on() or main.state != main.PLAY or TalkScene.on: return
	left -= dt; if left > 0: return
	var c := who; _clear(); PhoneCalls.love(c, -0.06); Phone.msg(c.n, "I waited a long time. Tell me next time if you cannot come."); GameState.toast.emit(c.n + " went home", "You did not come. A call or a visit will help.")
