extends Node3D
## Boots the world, then switches between menu, play and pause.
enum { MENU, LOADING, PLAY, PAUSED }
var state := LOADING
var world := World.new()
var sky := DayNight.new()
var player := Player.new()
var cam := FollowCamera.new()
var missions := Missions.new()
var traffic := Traffic.new()
var hud := Hud.new()
var menu := Menu.new()
var menu_cam := Camera3D.new()
var focus := Node3D.new()
var vehicles: Array[Vehicle] = []
var _t := 0.0
var _autosave := 0.0
var _after_load := Callable()
var _near: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; DisplayServer.window_set_min_size(Vector2i(960, 540)) if DisplayServer.get_name() != "headless" else null
	for n in [sky, world, player, cam, traffic, missions, focus]: n.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sky); add_child(world); add_child(focus); add_child(menu_cam); menu_cam.far = 900; menu_cam.fov = 55; menu_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.add_to_group("player"); add_child(player); cam.target = player; player.cam = cam; add_child(cam)
	for q in [["auto", 47.0, 4.3, PI / 2, Color.WHITE], ["auto", 53.5, 4.3, PI / 2, Color.WHITE], ["scooter", 32.0, 4.4, PI / 2 + 0.4, Color(0.75, 0.08, 0.08)], ["car", 104.0, -4.15, -PI / 2, Color(0.92, 0.92, 0.9)], ["bus", 200.0, 4.2, PI / 2, Color.WHITE], ["scooter", 324.0, 20.0, 0.0, Color(0.1, 0.45, 0.42)], ["car", 324.2, -96.0, PI, Color(0.55, 0.06, 0.07)], ["auto", 60.0, -84.3, PI / 2, Color.WHITE]]:
		var v := Vehicle.make(q[0], Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[1], 0, q[2])), q[4]); v.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(v); vehicles.append(v)
	missions.player = player; add_child(missions); traffic.player = player; add_child(traffic)
	for s in [ShopSpot.make(Vector3(26, 0, 7.4), "Filter coffee", 10, 40, "Strong, sweet and boiling hot. You feel better."), ShopSpot.make(Vector3(13.3, 0, 7.4), "Beach ice cream", 15, 50, "Mango. Obviously mango."), ShopSpot.make(Vector3(56, 0, 7.4), "Egg puff", 12, 45, "Still warm from the oven."), ShopSpot.make(Vector3(109, 0, 7.4), "Veg meals", 40, 100, "Rice, sambar, rasam, curd. Full recovery.")]: add_child(s)
	hud.main = self; menu.main = self; add_child(hud); add_child(menu)
	missions.objective.connect(hud.set_objective); missions.dialogue.connect(hud.set_dialogue); missions.completed.connect(hud.mission_done); GameState.toast.connect(hud.toast)
	player.teleport(GameState.position, GameState.yaw); focus.position = Vector3(40, 0, 0); world.focus = focus; _load_then(open_menu)
	var args := OS.get_cmdline_user_args()
	for a in args: if a.begins_with("--script="): var s: Node = load("res://tests/%s.gd" % a.get_slice("=", 1)).new(); s.set("main", self); add_child(s)

func _load_then(f: Callable) -> void: state = LOADING; _after_load = f; menu.show_loading(true); get_tree().paused = false; GameInput.enabled = false
func open_menu() -> void:
	state = MENU; GameState.health = 100.0; player.leave_vehicle(); cam.active = false; menu_cam.current = true; world.focus = focus; sky.running = false; GameState.hour = 17.1; sky.update(); GameInput.enabled = false; hud.hide(); menu.open("main"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; traffic.player = player; player.teleport(Vector3(38, 0.3, 6.6)); player.rig.visible = false; get_tree().paused = false
func new_game() -> void: GameState.reset(); _enter()
func continue_game() -> void:
	if GameState.load_game(): _enter()
	else: hud.toast("Save file unreadable", "Starting a new game instead."); new_game()
func _enter() -> void:
	if player.vehicle: player.leave_vehicle()
	for v in vehicles: v.global_transform = v.home; v.speed = 0; v.reset_physics_interpolation()
	player.teleport(GameState.position, GameState.yaw); player.rig.visible = true; world.focus = player; sky.running = true; _load_then(_play)
func _play() -> void:
	state = PLAY; cam.active = true; cam.cam.current = true; menu.close(); hud.show(); missions.begin(); player.teleport(GameState.position, GameState.yaw); _resume_input()
	if GameInput.mode() != GameInput.Mode.KEYBOARD: BodySync.start()
func _resume_input() -> void: get_tree().paused = false; state = PLAY; GameInput.enabled = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func pause() -> void: state = PAUSED; get_tree().paused = true; GameInput.enabled = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menu.open("pause")
func resume() -> void: menu.close(); _resume_input()
func save() -> bool: return missions.save()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and state in [PLAY, PAUSED]: save()
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and state == PLAY and Settings.persist: pause()

func _process(dt: float) -> void:
	_t += dt; var pl := state == PLAY
	Sfx.bed("theme", 0.55 * Settings.v.music if state == MENU else 0.0); var sea := smoothstep(230, 345, player.global_position.x); Sfx.bed("city", (0.5 * (1 - sea * 0.6) * (1 - 0.5 * World.night)) if pl else (0.12 if state == MENU else 0.0)); Sfx.bed("waves", sea * 0.6 if pl else 0.0); Sfx.bed("night", World.night * 0.22 if pl else 0.0)
	match state:
		LOADING:
			var need := 0; var c := world.chunk_of(world.focus.global_position)
			for x in range(-1, 2): for z in range(-1, 2): var k := c + Vector2i(x, z); if World.LIMIT.has_point(k) and not world.chunks.has(k): need += 1
			menu.set_loading(1 - need / 9.0); if need == 0 and _t > 0.5: menu.show_loading(false); _after_load.call()
		MENU: var a := _t * 0.035; menu_cam.global_transform = Transform3D(Basis(), Vector3(8 + 9 * sin(a), 3.1, 2.6)).looking_at(Vector3(50, 4.4, 3.5 + 1.5 * sin(a * 1.7)))
		PLAY:
			GameState.playtime += dt; _autosave += dt; if _autosave > 60 and player.is_on_floor(): _autosave = 0; save()
			if Input.is_action_just_pressed("pause"): pause(); return
			_interact()
func _interact() -> void:
	if missions.talking():
		_near = null; hud.set_prompt("Continue")
		if GameInput.just("interact") or GameInput.just("punch"): missions.advance()
	elif player.vehicle: hud.set_prompt("")
	else:
		var best := 2.3; _near = null; var p := player.global_position
		for n in get_tree().get_nodes_in_group("interactable"): var d: float = n.global_position.distance_to(p); if d < best and n.prompt() != "": best = d; _near = n
		var veh: Vehicle = null; var vb := 1.7
		for v in vehicles: var q := v.global_transform.affine_inverse() * p; var d := Vector2(maxf(absf(q.x) - v.size.x / 2, 0), maxf(absf(q.z) - v.size.z / 2, 0)).length(); if d < vb and absf(q.y) < 2: vb = d; veh = v
		hud.set_prompt(_near.prompt() if _near else "", ("Drive " if veh.kind != "scooter" else "Ride ") + veh.spec.name if veh else "")
		if veh and (GameInput.just("vehicle") or (not _near and GameInput.just("interact"))): player.enter_vehicle(veh)
		elif _near and GameInput.just("interact"): _near.interact(player)
