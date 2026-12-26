extends Node3D
## Boots the world, then switches between menu, play and pause.
enum { MENU, LOADING, PLAY, PAUSED }
var state := LOADING
var world := World.new()
var sky := DayNight.new()
var player := Player.new()
var cam := FollowCamera.new()
var missions := Missions.new()
var tasks := Tasks.new()
var traffic := Traffic.new()
var hud := Hud.new()
var race := Race.new()
var sky_dive := Skydive.new()
var fly := FlyView.new()
var weather := Weather.new()
var life := Life.new()
var hubs := Hubs.new()
var stands := BusStand.new()
var maker := Maker.new()
var pets := Pets.new()
var robot := Playtester.new()
var arms := Arms.new()
var force := Force.new()
var garage := Garage.new()
var kerb := Kerb.new()                  # vehicles that stand along every street
var holes := Potholes.new()
var stunts := Stunts.new()
var petrol := Petrol.new()
var arms_yellow := DiggerArms.new()   # shovel and arm of the yellow digger
var own := OwnPlaces.new()              # mall, park, garage hall and what else the game adds to a town
var garage_page := GaragePage.new()
var cabin := Cabin.new()
var body := Body.new()
var play := Play.new()
var journey := Journey.new()
var work := Career.new()
var heist := Heist.new()
var fair := Fair.new()
var reply := Reply.new()
var bag := BagUi.new()
var typing := Typing.new()
var helper := Helper.new()              # answers questions about the game
var dwell := Dwell.new()                # homes and hotels
var flagday := FlagDay.new()            # Independence Day and Republic Day in the street
var signposts := Signposts.new()        # street names, direction boards, road signs
var myplace := MyPlace.new()            # your real house or shop
var recorder := Recorder.new()          # films with sound, F9
var chatter := Chatter.new()            # passengers and people by the road talk
var broker := Broker.new()              # houses for sale
var shows := Shows.new()                # cinema
var motors := Motors.new()              # showroom, papers, exchange
var mirror := Mirror.new()
var spray: Spray
var sky_wheel := SkyWheel.new()
var vault := Vault.new()                # the bank from inside
var identity := Identity.new()          # what only this city has
var rounds := Rounds.new()              # rubbish vehicle, gas delivery, recycling yard
var whispers := Whispers.new()          # tea stall talk, hidden places, offices, letters, the street cup
var shoot := Shoot.new()                # a film is made in the town
var forest := Forest.new()              # a day with the forest guard
var haul := Haul.new()                  # night lorry with a dhaba
var wild := Wild.new()                  # dolphins, turtles, butterflies, crocodile
var storm := Storm.new()                # lightning, thunder, rainbow, dust wind
var monsoon := Monsoon.new()            # frogs, tin roofs, paper boats, hot bajji
var ventures := Ventures.new()          # food cart, the old motorbike, animals in the flood
var fight := Fight.new()                # the opponent you look at, heavy blows, grabs, throws, the red edge
var scenes := Scenes.new()            # quarrels, a proposal with a slipper, street dances, the function at the college
var aid := Aid.new()                    # who calls the ambulance and how the hurt are carried away
var around := Around.new()              # faces above heads, footprints, palm climbing, the plaza, basketball
var customs := Customs.new()            # what each state is known for, share autos, a day as traffic police
var politics := Politics.new()          # invented parties: posters, meetings, marches, a vote
var feed := Feed.new()                  # Paaru, the photo and video app
var times := Times.new()                # timetable and announcements
var herald := Herald.new()              # parcels, warnings, news
var seen := Seen.new()                  # the collection
var growth := Growth.new()              # prices, crowds, public works, children who grow
var film := Film.new()                  # shots, faces while talking, music that fits
var season := Season.new()              # the year, decorations
var street := Street.new()              # bargaining, gates, tins, interruptions
var town := Town.new()                  # shops that change, a building site
var kin := Kin.new()                    # family
var civic := Trades.new()              # what the town builds for everybody, and the trades of the footpath
var kids := Kids.new()                  # children in the street
var learn := Learn.new()                # courses, college, IT work
var trade := Trade.new()                # prices, trolley, tailor, own shops
var board := Board.new()                # pages of cards
var house := House.new()                # switches, bell, keys, water, bills, repairs
var living := Living.new()              # needs, wounds, bathroom, kitchen
var rate := Rate.new()                  # stars both ways
var petcare := PetCare.new()            # the pet key, its corner at home
var sealife := SeaLife.new()            # fish to see, catch, grill and sell
var morning := Morning.new()            # exercise in the open
var busrun := BusRun.new()              # passengers of the bus you drive
var feast := Feast.new()                # the wedding meal
var culture := Culture.new()            # calls, meetings, temples, restaurants (systems/culture)
var nav := Compass.new()                # leads the way, finds places
var way := PackedVector3Array()          # directions somebody gave you, drawn on the map
var partner: Npc = null                  # who you are talking with
var _ask: Array = []                     # the places on offer after "Which way to..."
var menu := Menu.new()
var menu_cam := Camera3D.new()
var focus := Node3D.new()
var vehicles: Array[Vehicle] = []
var _t := 0.0
var _autosave := 0.0
var _after_load := Callable()
var _near: Node = null
var _eye := Vector3.ZERO
var _look := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; DisplayServer.window_set_min_size(Vector2i(960, 540)) if DisplayServer.get_name() != "headless" else null
	for n in [sky, world, player, cam, traffic, missions, focus]: n.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sky); add_child(world); add_child(focus); add_child(menu_cam); menu_cam.far = 5000; menu_cam.fov = 55; menu_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.add_to_group("player"); add_child(player); cam.target = player; player.cam = cam; add_child(cam)
	missions.player = player; add_child(missions); tasks.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(tasks); tasks.setup(self); traffic.player = player; add_child(traffic); for n in [race, sky_dive, fly]: n.player = player; n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	life.main = self; life.player = player; stands.main = self; for n in [life, hubs, stands]: n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	pets.main = self; pets.player = player; pets.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(pets); robot.main = self; add_child(robot); robot.said.connect(func(t): hud.robot(t)); robot.done.connect(func(): hud.toast("Test robot", robot.line))
	arms.main = self; arms.player = player; force.main = self; force.player = player; garage.main = self; garage.player = player; cabin.main = self; cabin.player = player; body.main = self; body.player = player
	for n in [play, journey, work, heist, fair, civic, dwell, shows, trade, motors, mirror, learn, kin, kids, vault, town, identity, season, street, broker, flagday, chatter, signposts, myplace, recorder, board]: n.main = self
	for n in [civic, dwell, shows, trade, motors, mirror, learn, kin, kids, vault, town, identity, season, street, broker, flagday, chatter, signposts, myplace]: n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	add_child(board); add_child(photo); add_child(recorder); dive.main = self; dive.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(dive)
	for n in [feed, times, herald, seen, shade, pairs, buddy, rounds, politics, whispers, customs, around, fight, aid, scenes, ventures, wild, monsoon, storm, shoot, forest, haul]: n.main = self; n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	outdoors.main = self; outdoors.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(outdoors); sport.main = self; add_child(sport); contest.main = self; add_child(contest); social.main = self; add_child(social); firms.main = self; add_child(firms); tutor.main = self; add_child(tutor); film.main = self; add_child(film); growth.main = self; add_child(growth)
	living.main = self; living.process_mode = Node.PROCESS_MODE_PAUSABLE; player.living = living; add_child(living); house.main = self; house.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(house)
	for n in [arms, force, garage, cabin, body, play, journey, work, heist, fair]: n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	for n in [kerb, holes, stunts, arms_yellow, petrol]: n.main = self; n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	own.main = self; own.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(own); garage_page.main = self; add_child(garage_page)
	arrive.main = self; guide.main = self; warm.main = self; arrive.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(arrive); add_child(guide); add_child(warm)
	add_child(reply); bag.main = self; typing.main = self; add_child(bag); add_child(typing); Profiles.use()
	var pict := Picture.new(); pict.main = self; add_child(pict); var air_ := Air.new(); air_.main = self; sky_wheel.main = self; add_child(sky_wheel); air_.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(air_); var spr := Spray.new(); spr.main = self; spr.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(spr); spray = spr; add_child(maker); player.sky = sky_dive; var ls := Loose.new(self); ls.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(ls); player.loose = ls; wreck = Wreck.new(self); wreck.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(wreck); weather.sky = sky; add_child(weather)
	hud.main = self; menu.main = self; add_child(hud); add_child(menu); for n in [rate, petcare, sealife, morning, feast, busrun]: n.main = self; n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
	culture.main = self; add_child(culture); nav.main = self; nav.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(nav); store.main = self; phone.main = self; add_child(store); add_child(phone); touch.main = self; add_child(touch); helper.main = self; add_child(helper); helper.ui = HelperUi.new(helper); add_child(helper.ui)
	Settings.picked.connect(func(p): hud.toast("Graphics: " + p.capitalize(), "Chosen by itself for this computer. Settings, Graphics can switch that off.")); missions.objective.connect(hud.set_objective); missions.dialogue.connect(hud.set_dialogue); missions.dialogue.connect(_speak); missions.completed.connect(hud.mission_done); GameState.toast.connect(hud.toast)
	traffic.law.changed.connect(hud.set_stars); if GameState.has_save(): GameState.load_game()
	maker.finished.connect(menu.built)
	var link := Web.wish(); if link != "": (GameState.set("position", Vector3.ZERO) if GameState.has_save() else GameState.reset()); GameState.place = link; _load_then(_play)
	else: _load_then(_open_film if Settings.v.opening and Settings.persist and not Web.on() else open_menu)
	var args := OS.get_cmdline_user_args()
	for a in args: if a.begins_with("--script="): var s: Node = load("res://tests/%s.gd" % a.get_slice("=", 1)).new(); s.set("main", self); add_child(s)

## Opens the saved place if it is not the current one, then runs f when the streets around the player are ready.
func _load_then(f: Callable) -> void:
	state = LOADING; _after_load = Callable(); menu.show_loading(true, Place.index()[GameState.place]); get_tree().paused = false; GameInput.enabled = false; hud.hide(); kids.clear(); town.clear(); season.clear(); street.clear(); race.stop(); sky_dive.stop(); fly.stop(); end_talk(); way = PackedVector3Array(); nav.leave_place(); life.leave_place(); pets.clear(); player.leave_vehicle(); player.set_physics_process(false)
	if Web.on(): menu.add_note("Building the streets. The first time can take a minute: please wait.")
	await get_tree().process_frame; await get_tree().process_frame
	if Web.on() and (not World.P or World.P.id != GameState.place):
		var bad := await Web.fetch(GameState.place, self, func(f): menu.set_loading(f * 0.7)); if bad != "":
			menu.trouble(bad); await get_tree().create_timer(4.0).timeout
			if World.P: GameState.place = World.P.id; GameState.position = Vector3.ZERO
			_load_then(open_menu); return
	if not World.P or World.P.id != GameState.place:
		for v in vehicles: if is_instance_valid(v): v.queue_free()
		tasks.leave(); vehicles.clear(); traffic.clear(); force.clear(); world.open(GameState.place); Venues.add(World.P, life); Shops.find(World.P); hubs.open(World.P); fair.open(World.P); kerb.arrive(); holes.arrive(); petrol.arrive(); own.open(World.P); identity.open(World.P); morning.open(World.P); haul.open(World.P); stands.open(World.P); traffic.settle(World.P); _park(); missions.people_here()
	life.arrive(); town.arrive(); season.arrive(); street.arrive(); civic.arrive(); flagday.arrive(); growth.arrive(); outdoors.arrive(); shade.arrive(); pairs.arrive(); buddy.arrive(); rounds.arrive(); politics.arrive(); whispers.arrive(); customs.arrive(); around.arrive(); ventures.arrive(); wild.arrive(); forest.stop(); culture.arrive(); if go_to != Vector2.INF: _at_pin()
	if GameState.position == Vector3.ZERO: GameState.position = spawn_point(); GameState.yaw = PI - deg_to_rad(World.P.head.look)
	player.respawn = spawn_point(); player.teleport(GameState.position, GameState.yaw); focus.position = GameState.position; world.focus = focus; _t = 0; traffic.fresh = 2.5; _after_load = f
var touch := Touch.new()
var store := Store.new()                # a shop counter
var phone := Phone.new()
var arrive := Arrive.new()              # sets you down on the street and gets you out of walls
var wreck: Wreck
var guide := Guide.new()                # name boards and floating names
var warm := Warm.new()
var go_to := Vector2.INF                 # lat, lon to arrive at
var fly_in: Dictionary = {}              # arriving in the air: {k, speed}
func _at_pin() -> void:
	var p := World.clamp_pos(World.P.from_latlon(go_to)); go_to = Vector2.INF; p.y = World.P.height(p.x, p.z)
	var s := Arrive.street(World.P, p, Arrive.door(life, p)); GameState.position = s[0]; GameState.yaw = s[1]
func spawn_point() -> Vector3: var q: Array = World.P.head.spawn; return Vector3(q[0], World.P.height(q[0], q[2]) + 0.25, q[2])
## Leaves an auto, a scooter, a car and a bus of yours beside real streets near the start.
func _park() -> void:
	var P := World.P; var c := spawn_point(); var used: Array[Vector3] = []
	for q in [["hatch", 18.0, Color(0.70, 0.05, 0.05)], ["moped", 9.0, Color(0.10, 0.22, 0.45)], ["suv", 60.0, Color(0.10, 0.10, 0.11)], ["auto", 10.0, Color.WHITE], ["scooter", 6.0, Color(0.55, 0.05, 0.05)], ["car", 26.0, Color(0.86, 0.86, 0.84)], ["auto", 45.0, Color.WHITE], ["bus", 70.0, Color.WHITE], ["scooter", 120.0, Color(0.08, 0.32, 0.30)], ["car", 160.0, Color(0.45, 0.05, 0.06)], ["bike", 14.0, Color(0.05, 0.05, 0.06)], ["sport", 34.0, Color(0.62, 0.02, 0.02)], ["digger", 90.0, Color.WHITE]]:
		for i in 72:
			var wide := i < 24; var a: float = i * TAU / 24 + q[1]; var b := P.nearest(c + Vector3(cos(a), 0, sin(a)) * (q[1] + (0.0 if wide else 40.0 * (i / 24))), (5 if wide else 8) if q[0] != "bus" else 3, 3); if b[0] < 0 or P.ebridge(b[0]) or P.elen[b[0]] < 14 or P.ewidth(b[0]) < ((5.0 if wide else 3.9) if q[0] != "bus" else 7.0): continue
			var at := P.along(b[0], clampf(b[1], 6, P.elen[b[0]] - 6)); var t: Vector3 = at[1]; var sz: Vector3 = Vehicle.SPECS[q[0]].size; var p: Vector3 = at[0] + Vector3.UP.cross(t).normalized() * (P.ewidth(b[0]) / 2 - sz.x / 2 - 0.35); p.y = P.height(p.x, p.z) + 0.05
			if used.any(func(u): return u.distance_to(p) < 9) or p.distance_to(c) > 330 or p.distance_to(c) < 3: continue
			used.append(p); var v := Vehicle.make(q[0], Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), p), q[2]); v.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(v); vehicles.append(v); break
	for l in P.head.landmarks:
		if l.type == "bus_stand":
			for i in 3: var p := Vector3(l.p[0] - 15 + i * 13, 0, l.p[2] + 17); p.y = P.height(p.x, p.z) + 0.05; var v := Vehicle.make("bus", Transform3D(Basis(Vector3.UP, 0.12), p), Color.WHITE); v.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(v); vehicles.append(v)
	for q in Aeroplane.park(P): var v := Aeroplane.make_plane(q[0], q[1]); v.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(v); vehicles.append(v)
	for b in Fleet.place(self): vehicles.append(b)
func open_menu() -> void:
	state = MENU; GameState.health = 100.0; cam.active = false; menu_cam.current = true; world.focus = focus; sky.running = false; GameState.hour = 0.55; sky.update(); GameInput.enabled = false; hud.hide(); menu.open("main"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; player.teleport(spawn_point()); player.rig.visible = false; player.set_physics_process(true); get_tree().paused = false
	_eye = spawn_point() + Vector3(0, 2.6, 0); _look = -deg_to_rad(World.P.head.look)
## The film each time the game starts, and again from the credits.
func _open_film() -> void: open_menu(); show_film()
func show_film() -> void:
	if not World.P: return
	menu.close(); var o := Opening.new(); add_child(o); o.finished.connect(func(): menu.open("main")); o.play(World.P); opening = o
var opening: Opening
var photo := PhotoMode.new()
var dive := Dive.new()
var tutor := Tutor.new()
var firms := Firms.new()
var social := Social.new()
var outdoors := Outdoors.new()
var pairs := Pairs.new()                # couples in the street
var buddy := Buddy.new()                # the one you love, walking with you
var shade := Shade.new()                # hideouts, the dealer in old things, lost gold
var sport := Sport.new()
var contest := Contest.new()
var teach := false
## Saves what is being played and closes the game.
func quit_game() -> void:
	if state != MENU: save()
	get_tree().quit()
func to_menu() -> void: save(); _load_then(open_menu)
func new_game(at := "chennai") -> void:
	if Saves.ok(GameState.PATH): DirAccess.copy_absolute(GameState.PATH, GameState.PATH + ".bak2")
	if not Settings.v.taught and Settings.persist: teach = true
	GameState.reset(); GameState.place = at; _enter()
func continue_game() -> void:
	if Saves.rescue(): hud.toast("Your saved game was broken", "The game went back to its own copy from a little earlier.")
	if GameState.load_game(): _enter()
	else: hud.toast("Save file unreadable", "Starting a new game instead."); new_game()
## To any mark on the map: into the built place that holds it, exactly there.
func travel_pin(ll: Vector2) -> bool:
	var id := Place.at_latlon(ll); if id == "": return false
	go_to = ll; travel(id); return true
func travel(id: String) -> void:
	if state == MENU: if not GameState.load_game(): GameState.reset()
	if player.vehicle: player.leave_vehicle()
	GameState.place = id; GameState.position = Vector3.ZERO; GameState.health = maxf(GameState.health, minf(100.0, living.cap())); GameState.more.erase("where"); menu.close(); _enter()
func _enter() -> void: _load_then(_play)
func _play() -> void:
	state = PLAY; player.rig.visible = true; player.set_physics_process(true); world.focus = player; sky.running = true; cam.active = true; cam.cam.current = true; menu.close(); hud.show(); missions.begin(); player.teleport(GameState.position, GameState.yaw); arrive.soon(); life.wear(GameState.outfit); _resume_input(); var h: Dictionary = World.P.head; if not World.P.id in GameState.visited: GameState.visited.append(World.P.id); GameState.count("place")
	if fly_in.size() > 0: _arrive_flying()
	hud.arrive(h.name, "%s, %s" % [h.area, h.state])
	if teach: teach = false; tutor.start()
	living.back_in(); pets.arrive(); if Settings.v.dive and Settings.persist and not Web.on() and life.room == null and player.vehicle == null: dive.begin()
	if GameInput.mode() != GameInput.Mode.KEYBOARD: BodySync.start()
## The end of a flight: on the approach to the runway, or 380 m above the mark where there is none.
func _arrive_flying() -> void:
	var k: String = fly_in.k; var s := Aeroplane.strip(World.P); fly_in = {}; var p := Aeroplane.make_plane(k, Transform3D()); life._add(p); var v: float = p.d.vr * 1.25
	if s.is_empty() or GameState.pin_name != "" and _pin_far(s): var c := GameState.position; p.launch_at(Vector3(c.x, World.ground(c) + 380, c.z), 0.0, v)
	else: var d := minf(3800.0, Aeroplane.limit() * 0.8); p.launch_at(s[0] - s[2] * d + Vector3.UP * (d * 0.0524 + 14), s[1], v, 0.02); p.launch_at(Vector3(p.global_position.x, maxf(p.global_position.y, Aeroplane.ground(p.global_position) + 90), p.global_position.z), s[1], v, 0.02)
	p.home = Transform3D(Basis(), spawn_point() + Vector3(0, -900, 0)); player.global_position = p.global_position; world._tick = 0; player.enter_vehicle(p); cam.yaw = p.rotation.y + PI; cam.snap()
func _pin_far(s: Array) -> bool: var q := World.P.from_latlon(GameState.pin) if GameState.pin != Vector2.INF else Vector3.INF; return q != Vector3.INF and maxf(absf(q.x), absf(q.z)) < World.P.R and q.distance_to(s[0]) > 4500
func _plane_line(p: Aeroplane) -> void:
	var to := ""; if GameState.pin != Vector2.INF and Place.at_latlon(GameState.pin) != "" and Place.at_latlon(GameState.pin) != World.P.id: to = GameState.pin_name
	if to != "" and p.flying and p.height() > 250:
		hud.say_prompt("[E]  Fly on to %s        %s" % [to, p.hint]); if GameInput.just("interact"): fly_in = {"k": p.kind}; go_to = GameState.pin; var h: float = Geo.dist(GameState.pin, World.P.latlon(p.global_position)) / (p.d.top * 3.6 * 1.6); life.skip(h); travel(Place.at_latlon(GameState.pin))
	else: hud.say_prompt(p.hint if p.hint != "" else ("[W] [S] nose   [A] [D] turn   [SHIFT] [CTRL] power" if p.flying else ("[F]  Get out" if absf(p.speed) < 2 else "")))
	hud.air_plane(p); if (GameInput.just("vehicle") or GameInput.just("interact")) and not p.flying and absf(p.speed) < 6: player.want_out = true
func _resume_input() -> void:
	get_tree().paused = false; state = PLAY; GameInput.enabled = true; if not Touch.on: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_held = false
var _held := false
var _handed := -9          # the picture in which a menu, the bag or the phone was opened or closed: its key is used up
## A browser gives the mouse only after a click, and takes it back with Esc without telling the game.
func _web_mouse() -> void:
	if Touch.on: return
	if store.on or phone.on or bag.on or typing.on or helper.ui.on or garage_page.on or sky_wheel.on: _held = false; return      # these free the mouse themselves: that is not Esc
	var c := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if c: _held = true
	elif _held: _held = false; pause()
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not hud.on_phone_icon(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func can_phone() -> bool: return state == PLAY and not (store.on or board.on or garage_page.on or sky_wheel.on or sport.on or phone.on or bag.on or typing.on or helper.ui.on or race.active() or fly.on or player.air or life.busy.size() > 0 or missions.talking() or partner or life.asking())
func pause() -> void: state = PAUSED; get_tree().paused = true; GameInput.enabled = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menu.open("pause")
## A shop or the phone takes the keys and shows the mouse; the street goes on.
func busy(yes: bool) -> void: _handed = Engine.get_process_frames(); GameInput.enabled = not yes; if not Touch.on: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if yes else Input.MOUSE_MODE_CAPTURED
func resume() -> void: _handed = Engine.get_process_frames(); menu.close(); _resume_input()
func save() -> bool: _kept = 0.0; return missions.save()
var _kept := 0.0
## Every five minutes, when nothing is going on.
func _keep(dt: float) -> void:
	var d := player.pace() * dt if player.vehicle == null else absf(player.vehicle.speed) * dt; if life.room == null and d < 5.0 and d > 0.001: var k := "wheels" if player.vehicle else "foot"; GameState.tally[k] = float(GameState.tally.get(k, 0.0)) + d
	_kept += dt; if _kept > 300.0 and Settings.persist and player.air == null and not race.active() and GameState.health > 20 and traffic.law.stars() == 0 and not life.asking() and not player.vehicle: save()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and state in [PLAY, PAUSED]: save()
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and state == PLAY and Settings.persist and not (garage_page.on or sky_wheel.on or store.on or phone.on or bag.on or typing.on or helper.ui.on): pause()

func _process(dt: float) -> void:
	_t += dt; var pl := state == PLAY; if pl: _keep(dt)
	world.sea.want_big = pl and player.vehicle != null and player.vehicle.kind == "surf"
	Sfx.bed("theme", 0.55 * Settings.v.music if state == MENU else 0.0); var sea := _sea_near(dt); Sfx.bed("city", float(Settings.v.vol_city) * (0.12 if life.room else 0.5 * (1 - sea * 0.6) * (1 - 0.5 * World.night)) if pl else (0.12 if state == MENU else 0.0)); Sfx.bed("waves", sea * (0.6 if not life.room else 0.05) if pl else 0.0); Sfx.bed("night", World.night * 0.22 * (1 - Weather.rain) if pl else 0.0); Sfx.bed("rain", Weather.rain * (0.7 if not DayNight.under and not life.room else 0.1) if pl else 0.0); Sfx.bed("under", 0.8 if pl and DayNight.under else 0.0)
	Sfx.bed("wind", clampf((player.velocity.length() - 4) / 45.0, 0.06, 1.0) if pl and player.air else 0.0)
	match state:
		LOADING:
			var f := world.loading() if world.focus else 0.0; menu.set_loading(f * 0.6 + warm.share() * 0.4)
			if f >= 1 and _t > 0.4 and warm.left() == 0 and _after_load.is_valid():
				var g := _after_load; _after_load = Callable(); await warm.show_all(get_viewport().get_camera_3d().global_transform if get_viewport().get_camera_3d() else Transform3D()); menu.show_loading(false); g.call()
		MENU: menu_cam.global_transform = Transform3D(Basis.from_euler(Vector3(0.05, _look + 0.22 * sin(_t * 0.05), 0)), _eye + Vector3(0, 0.3 * sin(_t * 0.07), 0))
		PLAY:
			if Web.on(): _web_mouse(); if state != PLAY: return
			GameState.playtime += dt; _autosave += dt; if _autosave > 60 and player.is_on_floor() and not race.active() and not player.air and not fly.on: _autosave = 0; save()
			var vv := player.vehicle; hud.rush(0.0 if not vv or vv is Aeroplane else clampf((absf(vv.speed) - 20) / 22.0, 0, 1) * 0.8 + vv.boost * 0.6, race.boost if race.state in [Race.RUN, Race.COUNT] else -1.0)
			if store.on or phone.on or bag.on or typing.on or helper.ui.on or garage_page.on or sky_wheel.on or dive.t >= 0 or TalkScene.on: hud.set_prompt(""); return
			if Engine.get_process_frames() - _handed < 2: return
			if Input.is_action_just_pressed("pause"): pause(); return
			if GameInput.just("phone"):
				if can_phone(): phone.open(); return
				hud.toast("Phone stays in your pocket", "Finish what you are doing first.")
			if Input.is_action_just_pressed("travel"): pause(); menu.open("travel"); return
			if Input.is_action_just_pressed("events") and not fly.on: pause(); menu.open("events"); return
			if GameInput.just("map"): pause(); menu.open("map"); return
			if GameInput.just("fly"): toggle_fly(); return
			if GameInput.just("whistle"): pets.whistle()
			if GameInput.just("pet"): petcare.key()
			if GameInput.just("watch"): body.watch()
			if GameInput.just("radio") and player.vehicle: phone.radio()
			_interact()
func _interact() -> void:
	if missions.talking():
		_near = null; hud.set_prompt("Continue")
		if GameInput.just("interact") or GameInput.just("punch"): missions.advance()
	elif fly.on:
		hud.set_prompt("Step out here", ""); if GameInput.just("interact") or GameInput.just("vehicle"): land()
	elif partner: _talk()
	elif player.air: hud.set_prompt("", ""); _air_prompt()
	elif race.active(): hud.set_prompt("")
	elif life.flight or player.vehicle is Aeroplane and player.vehicle.auto != "": hud.say_prompt("Flight to %s" % (life.flight.get_meta("to") if life.flight else ""))
	elif customs.tick() or around.tick() or fight.tick(): pass
	elif life.tick(): pass
	elif player.vehicle is Aeroplane: _plane_line(player.vehicle)
	elif player.vehicle:
		hud.set_prompt("", "Get out" if absf(player.vehicle.speed) < 6 else ""); if GameInput.body_live() and not player.vehicle is Boat: hud.say_prompt("REVERSING   lower your hands to go forward" if BodySync.drive < 0 and player.vehicle.speed < 0 else ("Hands forward: go    Tilt them: steer    Both hands up: brake, reverse    Right hand high: get out")); if player.vehicle.kind == "surf": _surf_line(player.vehicle)
		if GameInput.just("vehicle") or GameInput.just("interact"): player.want_out = true
	else:
		var best := 2.0; _near = null; var p := player.global_position; var offer := {}
		for n in get_tree().get_nodes_in_group("interactable"): var d: float = n.global_position.distance_to(p); if d < best and n.prompt() != "": best = d; _near = n
		if not _near: offer = petrol.offer(); if offer.is_empty(): offer = sealife.offer()
		if not _near and offer.is_empty():
			for q in World.spots: if q[0] in ["tea", "stall", "shop", "trade", "bench"] and q[1].distance_to(p) < 1.7: offer = _offer(q); break
			if offer.is_empty(): offer = monsoon.offer()
		var veh: Vehicle = null; var vb := 2.6; var jack: TrafficCar = null
		for v in vehicles: if is_instance_valid(v): var d := _gap(v, p); if d < vb: vb = d; veh = v
		if not veh: for c in traffic.cars: if c.speed < 7: var d := _gap(c, p); if d < vb: vb = d; jack = c
		var say := ""
		if veh: say = ({"scooter": "Ride ", "moped": "Ride ", "vandi": "Ride ", "bike": "Ride ", "police_bike": "Ride ", "surf": "Take the ", "jetski": "Ride ", "cycle": "Ride ", "horse": "Ride ", "escooter": "Ride ", "cruiser": "Ride ", "streetbike": "Ride ", "racer": "Ride "}.get(veh.kind, "Drive ")) + veh.spec.name
		elif jack: say = "Take the " + jack.prompt_name()
		if say == "" and not _near and offer.is_empty() and pets.mine and pets.mine.visible and pets.mine.global_position.distance_to(p) < 1.6 and player.pace() < 0.3: say = "[N]  " + String(pets.mine.own.name)
		if say.begins_with("[N]"): hud.set_prompt(""); hud.say_prompt(say)
		else: hud.set_prompt(_near.prompt() if _near else offer.get("label", ""), say)
		if player.resting.size() > 0: hud.set_prompt("")
		if GameInput.just("vehicle") and (veh or jack):
			if jack: veh = traffic.hijack(jack); vehicles.append(veh)
			player.enter_vehicle(veh)
		elif GameInput.just("interact"):
			if _near: _near.interact(player)
			elif offer.has("bench"): player.resting = offer.bench
			elif not offer.is_empty(): _buy(offer)
			elif veh: player.enter_vehicle(veh)
func _gap(v: Node3D, p: Vector3) -> float: var q := v.global_transform.affine_inverse() * p; return Vector2(maxf(absf(q.x) - v.size.x / 2, 0), maxf(absf(q.z) - v.size.z / 2, 0)).length() if absf(q.y) < 2 else 99.0
const FOOD := {"Puducherry": ["Filter coffee", "Baguette"], "Tamil Nadu": ["Filter coffee", "Sundal"], "Kerala": ["Chaya", "Pazham pori"], "Karnataka": ["Filter kaapi", "Mysuru bonda"], "Telangana": ["Irani chai", "Mirchi bajji"], "Andhra Pradesh": ["Chai", "Punugulu"]}
func _offer(q: Array) -> Dictionary:
	var f: Array = FOOD.get(World.P.head.state, ["Masala chai", "Samosa"])
	match q[0]:
		"bench": return {"label": "Sit down", "bench": q}
		"tea": return {"label": "%s · ₹10" % f[0], "price": 10, "wet": 0.4, "heal": 40, "name": f[0], "reply": "Strong, sweet and boiling hot. You feel better.", "tea": true}
		"stall": return Monsoon.stall({"label": "%s · ₹20" % f[1], "price": 20, "heal": 55, "name": f[1], "reply": "Straight from the pan, with a glass of water.", "wet": 0.15})
		"shop", "trade": if q.size() > 3 and COUNTERS.has(q[3]): return {"label": COUNTERS[q[3]][0], "store": COUNTERS[q[3]][1], "price": 0}
	return {"label": "Cold drink · ₹25", "price": 25, "wet": 0.5, "heal": 60, "name": "Cold drink", "reply": "Ice cold. Exactly what you needed."}
## The shops along the street sell over the counter, each its own things.
const COUNTERS := {"tea": ["Tea shop: tea, coffee, snacks", ["tea", "drink"]], "mess": ["Mess: tiffin, rice, curry", ["tiffin", "rice", "curry", "drink"]], "grocery": ["Buy groceries", ["grocery"]], "books": ["Buy books", ["books"]], "medical": ["Buy medicine", ["pharmacy"]], "icecream": ["Ice cream and cold drinks", ["snacks", "drink"]], "silks": ["Buy clothes", ["clothes"]], "mobile": ["Look at the phones", ["mobile"]], "cycle": ["Sports and cycle things", ["sports"]], "flower": ["Buy flowers", ["flower"]], "bakery": ["Buy bread and cakes", ["bakery"]], "tailor": ["Buy clothes", ["clothes"]], "xerox": ["Books and paper", ["books"]], "hardware": ["Lamps and electric things", ["electric"]], "rice": ["Buy rice, dal and spices", ["spices", "grocery"]], "fish": ["Buy fresh fish", ["fishshop"]], "vegetables": ["Buy vegetables and fruit", ["vegetables"]], "jewel": ["Look at the jewellery", ["jewel"]], "salon": ["Hair colour and salon", ["salon"]], "electronics": ["Look at the electronics", ["electric"]], "footwear": ["Try on shoes", ["shoes"]], "sweets": ["Buy sweets", ["sweet"]], "toys": ["Toys and gifts", ["gift"]], "juice": ["Fresh juice and cold drinks", ["drink"]], "vessels": ["Things for the house", ["gift", "electric"]], "chicken": ["Buy meat and eggs", ["meat"]], "sports": ["Buy sports things", ["sports"]], "computers": ["Look at the laptops", ["laptops"]], "readymade": ["Try on clothes", ["clothes"]], "bags": ["Bags, caps and glasses", ["access"]], "coffee": ["Coffee and snacks", ["coffee"]], "fastfood": ["Burger, pizza, momos", ["burger", "pizza", "momo"]]}
func _buy(o: Dictionary) -> void:
	if o.has("call"): o.call.call(); return
	if o.has("store"): store.open(o.store, String(o.label)); return
	if GameState.coins < o.price: GameState.toast.emit("Not enough money", "You need ₹%d. Finish a mission to earn more." % o.price); Sfx.play("fail", -10); return
	GameState.coins -= o.price; life.eat(0.12 if o.price < 20 else 0.3, o.heal); living.drink(o.get("wet", 0.0)); Sfx.play("coin", -6); GameState.toast.emit(o.name, o.reply); rate.after("food", String(o.name) + " stall", "The seller"); Seen.add("food", o.name)
	if o.get("tea", false): whispers.tea(player.global_position)
func _air_prompt() -> void:
	var h := sky_dive.height(); hud.air_line(h, -player.velocity.y if sky_dive.state != Skydive.PLANE else 0.0, Vector2(player.global_position.x - sky_dive.target.x, player.global_position.z - sky_dive.target.z).length() if sky_dive.target != Vector3.INF else -1.0)
	hud.say_prompt({Skydive.PLANE: "[SPACE]  Jump out", Skydive.FALL: "[SPACE]  Open the parachute" if h < 500 or sky_dive.target == Vector3.INF else "[W] dive   [S] slow down   [A] [D] turn", Skydive.CHUTE: "[S]  Pull both brakes now for a soft landing     [F]  Let go" if h < 14 else "[A] [D] steer   [W] faster   [S] brake   [F] let go of the parachute"}.get(sky_dive.state, ""))
## Gives up a jump: back to the start of the place, safe on the ground.
func quit_dive() -> void: if player.air: sky_dive.stop(); player.teleport(spawn_point())
func _surf_line(b: Boat) -> void:
	if b.riding: hud.say_prompt("%d points   %d km/h     [A] [D] carve   [SPACE] jump" % [b.points, b.speed * 3.6])
	else: hud.say_prompt("Point at the beach and hold [W] when a wave comes     [F] get off" if Sea.shore(b.global_position) > 45 else "[W] paddle out to the waves     [F] get off")
## Straight onto the water: a surfboard behind the breakers, or the nearest boat.
func to_sea(k: String) -> void:
	var b: Boat = null; for v in vehicles: if is_instance_valid(v) and v is Boat and v.kind == k and v.route.is_empty(): b = v; break
	if not b: GameState.toast.emit("No %s here" % Vehicle.SPECS[k].name, "Travel to a place by the sea."); return
	player.leave_vehicle(); var p := Fleet.berth(115, 150, 1.2, 9, [], 1.0, 0.6) if k == "surf" else b.global_position; if p == Vector3.INF: p = b.global_position
	var o := Sea.out(p); p.y = Sea.height(p); b.global_position = p; b.moored = p; b.rotation.y = atan2(-o.x, -o.z) if k == "surf" else b.rotation.y; b.speed = 0; b.reset_physics_interpolation(); player.global_position = p; world._tick = 0; player.enter_vehicle(b); cam.yaw = b.rotation.y + PI; cam.snap(); if k == "surf": world.sea.want_big = true; Sea.big = maxf(Sea.big, 0.6)
## Closes the menu and starts a race or a skydive in this place.
func begin_event(k: String) -> void:
	resume(); if missions.talking(): return
	life.go_out(); fly.stop(); end_talk()
	race.stop(); sky_dive.stop()
	if k == "skydive": sky_dive.start()
	elif k in ["plane", "airliner"]: life.fly_from_here(k)
	elif k in ["surf", "jetski", "boat", "houseboat"]: to_sea(k)
	else: race.start(k)
# --- talking -------------------------------------------------------------------
func converse(n: Npc) -> void:
	GameState.count("talk")
	if partner and partner != n: end_talk()
	player.cam.side = 1.15; player.cam._want = 2.7; partner = n; _ask = []; Sfx.play("talk", -6, 1.0); var b := n.brain; var hi: String = Brain.HELLO.get(World.P.head.state, "Namaste")
	var first := social.opening(n); _said(first if first != "" else b.line() if absf(b.opinion) > 0.5 else "%s! I'm %s." % [hi, b.name]); _choices()
## Midnight has passed.
func new_day() -> void: Ageing.new_day(player); force.morning(); cabin.morning(); firms.morning(); social.morning(); fair.new_day(); dwell.morning(); trade.morning(); kin.morning(); vault.morning(); town.morning(); growth.morning(); rounds.morning(); politics.morning(); whispers.morning(); season.morning(); ventures.new_day(); feast.new_day(); Deeds.new_day()
## The story is spoken, each person with one voice, while two black bars close in.
func _speak(who: String, t: String) -> void: hud.film(t != ""); if t != "": var n: Npc = missions.people.get(who); Voice.say(t, absi(hash(who.get_slice(",", 0))) % 97, n.brain.look.begins_with("woman") if n else who.begins_with("Lakshmi"), 1.0, true)
func _said(t: String) -> void: hud.set_dialogue("%s, %s" % [partner.brain.full if partner.brain.full != "" else partner.brain.name, partner.brain.job], t); film.chat(partner, t); Voice.say(t, partner.brain.id, partner.brain.look.begins_with("woman"), 1.0, true)
func _choices() -> void:
	var o: Array[String] = []; for q in (_ask if not _ask.is_empty() else _asks(partner)): o.append(q[0] if not _ask.is_empty() else q[1])
	var g := _gift(); if _ask.is_empty() and g != "": o.append("Give: " + Goods.info(g).n)
	hud.set_choices(o)
func _gift() -> String:
	for id in GameState.bag: if Goods.info(id).get("slot", "") == "gift" and Goods.count(id) > 0: return id
	return ""
func _give(n: Npc) -> void:
	var id := _gift(); var q := Goods.info(id); Goods.take(id); var b := n.brain; var was := b.opinion; b.opinion = minf(1.0, b.opinion + q.love); n.rig.act = "greet"; Sfx.play("objective", -9)
	_said("For me? After everything? All right. Let us forget it." if was < -0.3 else ("%s! You remembered. Thank you, my friend." if b.opinion > 0.6 else "%s? For me? Nobody has done that in a long time. Thank you.") % q.n)
func _talk() -> void:
	hud.set_prompt("Goodbye"); var n := partner
	if not is_instance_valid(n) or n.state != "talk" or n.global_position.distance_to(player.global_position) > 4.5 or player.vehicle: end_talk(); return
	n._t = 20.0
	if GameInput.just("interact"): end_talk(); return
	var L := _ask if not _ask.is_empty() else _asks(n)
	if _ask.is_empty() and _gift() != "" and GameInput.just("opt%d" % (L.size() + 1)): hud.you("This is for you."); _give(n); _choices(); return
	for i in L.size():
		if not GameInput.just("opt%d" % (i + 1)): continue
		Sfx.play("click", -12); if L[i][0] == "type": typing.open(func(t): tell(t)); return
		if _ask.is_empty(): hud.you({"friend": "Shall we be friends? I am %s." % (Reply.my_name() if Reply.my_name() != "" else "new here"), "number": "Can I have your phone number?", "flirt": PRAISE[randi() % PRAISE.size()]}.get(L[i][0], L[i][1]))
		else: hud.you("How do I get to %s?" % _ask[i][0])
		if not _ask.is_empty(): var r := Talk.directions(player.global_position, _ask[i][1], _ask[i][0]); way = r[1]; n.rig.act = "point"; _ask = []; _said(r[0])
		elif L[i][0] == "way":
			if n.brain.opinion < -0.3: _said("Find it yourself.")
			else: _ask = Talk.places_near(player.global_position); _said("Where do you want to go?" if not _ask.is_empty() else "I only know this street."); n.rig.act = "talk"
		elif L[i][0] == "pair": _comment(n); return
		elif L[i][0] == "story": social.told[n.brain.id] = GameState.day; var tale := whispers.tell(n.brain.id); _said(tale if tale != "" else "I told you everything I know. Now you tell me something."); _choices(); return
		elif L[i][0] in ["sorry", "promise", "keep"]: _reply(n, social.said(n, L[i][0])); return
		elif L[i][0] in ["friend", "number", "flirt"]:
			_reply(n, {"friend": Reply.befriend, "number": Reply.number, "flirt": Reply.flirt}[L[i][0]].call(n.brain))
			if int(Reply.memory(n.brain).get("fond", 0)) > 0: kin.fond(n.brain)
			return
		else: _said(Talk.reply(n.brain, L[i][0])); n.rig.act = {"rude": "argue", "kind": "greet"}.get(L[i][0], "talk")
		if L[i][0] == "rude": Reply.memory(n.brain)["quarrel"] = GameState.day
		if L[i][0] == "rude" and _angry(n): return
		_choices(); return
const PRAISE := ["That colour looks made for you.", "You have a very nice smile.", "I took the long way round just to say hello.", "Is the whole street this bright, or only where you stand?"]
func _asks(n: Npc) -> Array:
	var m := Reply.memory(n.brain); var o: Array = Talk.ASK.duplicate(); o.append(["number", "Can I have your number?"] if m.get("friend", false) and not m.get("phone", false) else ["friend", "Let us be friends"]); o.append(["type", "Say something of my own..."]); if Reply.can_flirt(n.brain): o.append(["flirt", "Pay a compliment"])
	var x := social.option(n); if x.size() > 0: o[5] = x
	if _pair(n): o[0] = ["pair", "You two look good together!" if Reply.woman(n.brain) != Reply.woman(n.mate.brain) else "What are you two talking about?"]
	return o
func _pair(n: Npc) -> bool: return is_instance_valid(n.mate) and not n.mate.dead and n.mate.global_position.distance_to(n.global_position) < 6.0
## You put your word into a chat of two people. Both have an opinion about that.
func _comment(n: Npc) -> void:
	var o := n.mate; n.mate = null; var a := n.brain; var b := o.brain; var mixed := Reply.woman(a) != Reply.woman(b)
	var cross := a.temper > 0.6 and a.opinion < 0.3; var t := ""; o.rig.act = "argue" if b.temper > 0.6 else "laugh"
	if cross: t = Reply.pick(a, ["Did anybody ask you? Go, go.", "We are talking here. Two people. Count them.", "Mind your own road, please."])
	elif mixed: t = Reply.pick(a, ["Aiyo! We are only talking about the bus.", "%s, did you hear that? Now the whole street will say it." % b.name, "Ha! Tell that to our mothers, not to us."])
	else: t = Reply.pick(a, ["The price of tomatoes. What else is there?", "%s says it will rain. I say %s is wrong, as always." % [b.name, b.name], "Cricket. Sit, this will take an hour."])
	o.bark(Reply.pick(b, ["Leave it, let us go.", "Who is this one now?"]) if b.temper > 0.6 else Reply.pick(b, ["Ha ha! Good one.", "You have sharp eyes, friend.", "See? Even strangers know."]))
	for q in [a, b]: q.opinion = clampf(q.opinion + (-0.12 if q.temper > 0.6 else 0.08), -1, 1)
	n.rig.act = "argue" if cross else "laugh"; _said(t); _choices()
func _angry(n: Npc) -> bool:
	if n.brain.opinion >= -0.6: return false
	var k := "fight" if n.brain.temper * n.brain.brave > 0.3 else "shout"; n.say(k); end_talk(); n._start(k, player, player.global_position); return true
## You typed something. The answer comes from who this person is.
func tell(t: String) -> void:
	var n := partner; if not is_instance_valid(n): return
	hud.you(t); Voice.me(t, player.look.begins_with("woman")); n._t = 20.0; reply.ask(n.brain, t, func(a: Array): if partner == n and is_instance_valid(n): _reply(n, a))
func _reply(n: Npc, a: Array) -> void:
	var b := n.brain; b.opinion = clampf(b.opinion + a[1], -1, 1); GameState.people[str(b.id)] = b.opinion; _said(a[0]); var act: String = a[2]
	match act:
		"bye": n.rig.act = "greet"; get_tree().create_timer(1.6, false).timeout.connect(func(): if partner == n: end_talk()); return
		"gift": GameState.coins += 20; GameState.more["gift_day"] = GameState.day; Sfx.play("coin", -8); act = "greet"
		"threat": n.rig.act = "cower"; traffic.crime("assault", player, player.global_position); if b.brave < 0.75: end_talk(); n._start("flee", player, player.global_position); return
	n.rig.act = act; Around.mood(n, "heart" if act == "greet" and b.opinion > 0.7 else Around.of(act)); if act == "argue" and _angry(n): return
	_choices()
func end_talk() -> void:
	if partner: player.cam.side = 0.42; player.cam._want = 3.4
	_end_talk()
func _end_talk() -> void:
	film.chat_end()
	if partner == null: return
	if is_instance_valid(partner) and partner.state == "talk": partner._t = 0
	partner = null; _ask = []; hud.set_dialogue("", ""); hud.set_choices([]); hud.you("")
# --- from the air ----------------------------------------------------------------
func toggle_fly(at := Vector3.INF) -> void:
	if fly.on: land(); return
	if missions.talking() or race.active() or player.air or life.room: GameState.toast.emit("Not now", "Finish this first."); return
	end_talk(); if player.vehicle: player.leave_vehicle()
	fly.start(at); GameState.toast.emit("Sky view", "WASD glide, SPACE and C or the wheel for height, E to step out at the pin.")
func land() -> void: var p := fly.spot; fly.stop(); player.teleport(p, fly.yaw + PI); traffic.fresh = 2.5
var _wave := 0.0
func _sea_near(dt: float) -> float:
	var want := 0.0; var P := World.P
	if P and P.sea and player: var p := player.global_position; for i in 8: for r in [25.0, 70.0]: if P.height(p.x + cos(i * 0.785) * r, p.z + sin(i * 0.785) * r) < -0.2: want = maxf(want, 1.0 if r < 30 else 0.45)
	_wave = move_toward(_wave, want, dt * 0.5); return _wave
